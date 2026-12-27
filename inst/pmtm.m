## Copyright (C) 2026 Leonardo Araujo <leolca@gmail.com>
##
## This program is free software: you can redistribute it and/or modify
## it under the terms of the GNU General Public License as published by
## the Free Software Foundation, either version 3 of the License, or
## (at your option) any later version.
##
## This program is distributed in the hope that it will be useful,
## but WITHOUT ANY WARRANTY; without even the implied warranty of
## MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
## GNU General Public License for more details.
##
## You should have received a copy of the GNU General Public License
## along with this program.  If not, see <https://www.gnu.org/licenses/>.

## -*- texinfo -*-
## @deftypefn  {Function File} {@var{pxx} =} pmtm (@var{x})
## @deftypefnx {Function File} {@var{pxx} =} pmtm (@var{x}, @var{nw})
## @deftypefnx {Function File} {@var{pxx} =} pmtm (@var{x}, @var{e}, @var{v})
## @deftypefnx {Function File} {[@var{pxx}, @var{w}] =} pmtm (@dots{}, @var{nfft})
## @deftypefnx {Function File} {[@var{pxx}, @var{f}] =} pmtm (@dots{}, @var{nfft}, @var{fs})
## @deftypefnx {Function File} {[@var{pxx}, @var{f}, @var{pxxc}] =} pmtm (@dots{}, @var{method}, @var{range})
## @deftypefnx {Function File} {[@dots{}] =} pmtm (@dots{}, "Tapers", @var{taper_type}, "ConfidenceLevel", @var{p})
## @deftypefnx {Function File} {} pmtm (@dots{})
##
## Estimate the power spectral density (PSD) of signal @var{x} using
## Thomson's multitaper method (MTM).
##
## @var{nw} is the time-halfbandwidth product (default 4).  Alternatively,
## precomputed tapers @var{e} and concentration eigenvalues @var{v} from
## @code{dpss} may be supplied.  @var{nfft} defaults to
## @code{max (256, 2^nextpow2 (N))}.
##
## Optional string flags:
## @table @asis
## @item @var{method}
## @qcode{"adapt"} (default, Thomson adaptive weighting), @qcode{"unity"}
## (uniform weighting), or @qcode{"eigen"} (eigenvalue weighting).
## @item @var{range}
## @qcode{"onesided"} (default for real @var{x}), @qcode{"twosided"}
## (default for complex @var{x}), or @qcode{"centered"}.
## @end table
##
## Name-Value options:
## @table @asis
## @item @qcode{"Tapers"}
## @qcode{"slepian"} (default, DPSS tapers) or @qcode{"sine"} (sinusoidal
## tapers, where @var{nw} specifies the number of tapers @var{k}).
## @item @qcode{"ConfidenceLevel"}
## Confidence probability @var{p} in @code{(0, 1)} (default 0.95) for
## returning the lower and upper confidence bounds @var{pxxc}.
## @end table
##
## With no output arguments, the PSD is plotted in dB.
##
## Example:
## @example
## fs = 1000;
## t = (0:255)' / fs;
## x = cos (2 * pi * 100 * t) + 0.1 * randn (size (t));
## [pxx, f] = pmtm (x, 3, 512, fs);
## @end example
##
## @seealso{dpss, periodogram, pwelch, pcov}
## @end deftypefn

function [pxx, w, pxxc] = pmtm (x, varargin)

  if (nargin < 1)
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("pmtm: X must be a non-empty numeric vector or matrix");
  endif

  if (isvector (x))
    x = x(:);
  endif
  [N, M] = size (x);

  nw = 4;
  E = [];
  V = [];
  nfft = [];
  fs = [];
  range = "";
  method = "adapt";
  tapers = "slepian";
  conf_level = 0.95;

  ## Separate Name-Value pairs, standalone string flags, and numeric arguments.
  num_args = {};
  k = 1;
  while (k <= numel (varargin))
    arg = varargin{k};
    if (ischar (arg))
      s = lower (arg);
      if (any (strcmp (s, {"onesided", "twosided", "centered"})))
        range = s;
      elseif (any (strcmp (s, {"adapt", "unity", "eigen"})))
        method = s;
      elseif (strcmp (s, "tapers"))
        if (k + 1 > numel (varargin) || ! ischar (varargin{k + 1}))
          error ("pmtm: expected value after 'Tapers'");
        endif
        tapers = lower (varargin{k + 1});
        if (! any (strcmp (tapers, {"slepian", "sine"})))
          error ("pmtm: Tapers must be 'slepian' or 'sine'");
        endif
        k += 1;
      elseif (strcmp (s, "confidencelevel"))
        if (k + 1 > numel (varargin) || ! isscalar (varargin{k + 1}))
          error ("pmtm: expected scalar value after 'ConfidenceLevel'");
        endif
        conf_level = varargin{k + 1};
        if (! isreal (conf_level) || conf_level <= 0 || conf_level >= 1)
          error ("pmtm: ConfidenceLevel must be in (0, 1)");
        endif
        k += 1;
      else
        error ("pmtm: unknown option '%s'", arg);
      endif
    else
      num_args{end + 1} = arg;
    endif
    k += 1;
  endwhile

  idx = 1;
  if (numel (num_args) >= 1 && ! isempty (num_args{1}))
    if (isscalar (num_args{1}))
      nw = num_args{1};
      idx = 2;
    elseif (ismatrix (num_args{1}) && rows (num_args{1}) == N)
      E = num_args{1};
      if (numel (num_args) >= 2 && isvector (num_args{2}) && numel (num_args{2}) == columns (E))
        V = num_args{2}(:);
        idx = 3;
      else
        error ("pmtm: V must be a vector matching columns of E");
      endif
    else
      error ("pmtm: invalid NW or taper matrix E");
    endif
  elseif (numel (num_args) >= 1 && isempty (num_args{1}))
    idx = 2;
  endif

  if (numel (num_args) >= idx && ! isempty (num_args{idx}))
    nfft = num_args{idx};
  else
    nfft = max (256, 2 ^ nextpow2 (N));
  endif

  if (numel (num_args) >= idx + 1 && ! isempty (num_args{idx + 1}))
    fs = num_args{idx + 1};
    if (! isscalar (fs) || ! isreal (fs) || fs <= 0)
      error ("pmtm: FS must be a positive real scalar");
    endif
  endif

  if (isempty (E))
    if (strcmp (tapers, "sine"))
      k_tapers = min (N, max (1, fix (nw)));
      n_vec = (1:N)';
      k_vec = 1:k_tapers;
      E = sqrt (2 / (N + 1)) * sin (pi * n_vec * k_vec / (N + 1));
      V = ones (k_tapers, 1);
      if (strcmp (method, "adapt"))
        method = "unity";
      endif
    else
      k_tapers = min (N, max (1, floor (2 * nw) - 1));
      [E, V] = dpss (N, nw, k_tapers);
    endif
  endif
  K = columns (E);

  if (isempty (range))
    if (isreal (x))
      range = "onesided";
    else
      range = "twosided";
    endif
  endif

  scale = 1 / (2 * pi);
  if (! isempty (fs))
    scale = 1 / fs;
  endif

  psd_all = zeros (nfft, M);
  for m = 1:M
    xm = x(:, m);
    Sk = abs (fft (xm .* E, nfft, 1)) .^ 2 * scale;

    switch (method)
      case "unity"
        S = mean (Sk, 2);
      case "eigen"
        S = (Sk * V) / sum (V);
      case "adapt"
        sig2 = sum (abs (xm) .^ 2) / N;
        S = (Sk(:, 1) + Sk(:, min (2, K))) / 2;
        for iter = 1:5
          wt = zeros (nfft, K);
          for tk = 1:K
            d = sqrt (V(tk)) * S ./ (V(tk) * S + (1 - V(tk)) * sig2 * scale + eps);
            wt(:, tk) = d .^ 2;
          endfor
          S = sum (wt .* Sk, 2) ./ max (sum (wt, 2), eps);
        endfor
    endswitch
    psd_all(:, m) = S;
  endfor

  if (strcmp (range, "onesided"))
    if (mod (nfft, 2) == 0)
      n_keep = nfft / 2 + 1;
      psd_out = psd_all(1:n_keep, :);
      psd_out(2:(end - 1), :) *= 2;
    else
      n_keep = (nfft + 1) / 2;
      psd_out = psd_all(1:n_keep, :);
      psd_out(2:end, :) *= 2;
    endif
    if (isempty (fs))
      freq_vec = 2 * pi * (0:(n_keep - 1))' / nfft;
    else
      freq_vec = fs * (0:(n_keep - 1))' / nfft;
    endif
  elseif (strcmp (range, "centered"))
    n_keep = nfft;
    psd_out = fftshift (psd_all, 1);
    if (mod (nfft, 2) == 0)
      bins = (-nfft / 2):(nfft / 2 - 1);
    else
      bins = (-(nfft - 1) / 2):((nfft - 1) / 2);
    endif
    if (isempty (fs))
      freq_vec = 2 * pi * bins(:) / nfft;
    else
      freq_vec = fs * bins(:) / nfft;
    endif
  else
    n_keep = nfft;
    psd_out = psd_all;
    if (isempty (fs))
      freq_vec = 2 * pi * (0:(n_keep - 1))' / nfft;
    else
      freq_vec = fs * (0:(n_keep - 1))' / nfft;
    endif
  endif

  if (nargout >= 3)
    dof = 2 * K;
    alpha = 1 - conf_level;
    ## Chi-square confidence bounds using inverse gamma / gaminv (core Octave).
    c_hi = 2 * gammaincinv (1 - alpha / 2, dof / 2);
    c_lo = 2 * gammaincinv (alpha / 2, dof / 2);
    pxxc = [psd_out * dof / c_hi, psd_out * dof / c_lo];
  endif

  if (nargout == 0)
    plot (freq_vec, 10 * log10 (max (psd_out, eps)));
    if (isempty (fs))
      xlabel ("Normalized Frequency (rad/sample)");
      ylabel ("Power/frequency (dB/(rad/sample))");
    else
      xlabel ("Frequency (Hz)");
      ylabel ("Power/frequency (dB/Hz)");
    endif
    title ("Thomson Multitaper PSD Estimate");
    grid ("on");
  else
    pxx = psd_out;
    w = freq_vec;
  endif

endfunction

%!demo
%! fs = 1000;
%! t = (0:255)' / fs;
%! x = cos (2 * pi * 100 * t) + 0.05 * randn (size (t));
%! pmtm (x, 3, 512, fs);

## Test input validation
%!error pmtm ()
%!error pmtm (1:10, "unknown")
%!error pmtm (1:10, 3, 64, -1)
%!error pmtm (1:10, "Tapers", "invalid")
%!error pmtm (1:10, "ConfidenceLevel", 1.5)

%!test
%! ## Peak frequency matches 100 Hz sinusoid.
%! randn ("state", 0);
%! fs = 1000;
%! t = (0:255)' / fs;
%! x = cos (2 * pi * 100 * t) + 0.01 * randn (size (t));
%! [pxx, f] = pmtm (x, 3, 512, fs);
%! [~, idx] = max (pxx);
%! assert (f(idx), 100, 5);
%! assert (length (pxx), 257);

%!test
%! ## Precomputed tapers E, V match nw form.
%! x = cos (2 * pi * 0.2 * (0:63)');
%! [E, V] = dpss (64, 3, 5);
%! p1 = pmtm (x, 3, 128);
%! p2 = pmtm (x, E, V, 128);
%! assert (p1, p2, 1e-12);

%!test
%! ## Sine tapers and ConfidenceLevel output.
%! fs = 1000;
%! t = (0:255)' / fs;
%! x = cos (2 * pi * 100 * t) + 0.05 * randn (size (t));
%! [pxx, f, pxxc] = pmtm (x, 5, 256, fs, "Tapers", "sine", "ConfidenceLevel", 0.95);
%! assert (size (pxxc), [129, 2]);
%! assert (all (pxxc(:, 1) < pxx & pxx < pxxc(:, 2)));
