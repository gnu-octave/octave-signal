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
## @deftypefn  {Function File} {@var{S} =} pmusic (@var{x}, @var{p})
## @deftypefnx {Function File} {[@var{S}, @var{w}] =} pmusic (@var{x}, @var{p}, @var{nfft})
## @deftypefnx {Function File} {[@var{S}, @var{f}] =} pmusic (@var{x}, @var{p}, @var{nfft}, @var{fs})
## @deftypefnx {Function File} {[@var{S}, @var{f}] =} pmusic (@var{x}, @var{p}, @var{nfft}, @var{fs}, @var{nwin}, @var{noverlap})
## @deftypefnx {Function File} {[@dots{}] =} pmusic (@var{R}, @var{p}, @dots{}, "corr")
## @deftypefnx {Function File} {[@dots{}] =} pmusic (@dots{}, @var{range})
## @deftypefnx {Function File} {} pmusic (@dots{})
##
## Estimate the pseudospectrum @var{S} of signal @var{x} using the MUSIC
## (Multiple Signal Classification) subspace algorithm with signal subspace
## dimension @var{p}.
##
## Optional @var{nwin} and @var{noverlap} specify the segment length (or
## window) and overlap for averaging the correlation matrix across segments.
## When @qcode{"corr"} is specified, the first argument is treated directly
## as a square correlation matrix @var{R}.
##
## @var{nfft} defaults to @code{256}.  @var{range} may be @qcode{"half"} /
## @qcode{"onesided"} (default for real @var{x}) or @qcode{"whole"} /
## @qcode{"twosided"} (default for complex @var{x}).
##
## With no output arguments, the pseudospectrum is plotted in dB.
##
## Example:
## @example
## fs = 1000;
## t = (0:127)' / fs;
## x = cos (2 * pi * 100 * t) + cos (2 * pi * 250 * t) + 0.1 * randn (size (t));
## [S, f] = pmusic (x, 4, 512, fs);
## @end example
##
## @seealso{rootmusic, pcov, pmcov, corrmtx}
## @end deftypefn

function [S_out, w_out] = pmusic (x, p, varargin)

  if (nargin < 2 || nargin > 7)
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("pmusic: X must be a non-empty numeric vector or matrix");
  endif
  if (! isscalar (p) || ! isreal (p) || p < 1 || p != fix (p))
    error ("pmusic: P must be a positive integer");
  endif

  nfft = 256;
  fs = [];
  nwin = [];
  noverlap = [];
  range = "";
  is_corr = false;
  num_args = {};

  for k = 1:numel (varargin)
    arg = varargin{k};
    if (ischar (arg))
      s = lower (arg);
      if (strcmp (s, "corr"))
        is_corr = true;
      else
        range = s;
      endif
    else
      num_args{end + 1} = arg;
    endif
  endfor

  if (numel (num_args) >= 1 && ! isempty (num_args{1}))
    nfft = num_args{1};
  endif
  if (numel (num_args) >= 2 && ! isempty (num_args{2}))
    fs = num_args{2};
    if (! isscalar (fs) || ! isreal (fs) || fs <= 0)
      error ("pmusic: FS must be a positive real scalar");
    endif
  endif
  if (numel (num_args) >= 3 && ! isempty (num_args{3}))
    nwin = num_args{3};
  endif
  if (numel (num_args) >= 4 && ! isempty (num_args{4}))
    noverlap = num_args{4};
  endif

  if (isempty (range))
    if (isreal (x))
      range = "onesided";
    else
      range = "twosided";
    endif
  elseif (strcmp (range, "half"))
    range = "onesided";
  elseif (strcmp (range, "whole"))
    range = "twosided";
  elseif (! any (strcmp (range, {"onesided", "twosided"})))
    error ("pmusic: invalid RANGE '%s'", range);
  endif

  if (is_corr)
    if (! ismatrix (x) || rows (x) != columns (x))
      error ("pmusic: correlation matrix R must be square");
    endif
    R = x;
    m = rows (R);
    if (p >= m)
      error ("pmusic: P must be less than matrix order");
    endif
  elseif (isvector (x))
    x = x(:);
    N = length (x);
    if (! isempty (nwin))
      if (isscalar (nwin))
        wlen = nwin;
        win = ones (wlen, 1);
      else
        win = nwin(:);
        wlen = length (win);
      endif
      if (isempty (noverlap))
        noverlap = wlen - 1;
      endif
      hop = wlen - noverlap;
      n_segs = floor ((N - wlen) / hop) + 1;
      R = zeros (wlen, wlen);
      for s_i = 1:n_segs
        idx0 = (s_i - 1) * hop + 1;
        seg = x(idx0:(idx0 + wlen - 1)) .* win;
        R += seg * seg';
      endfor
      R /= n_segs;
      m = wlen;
    else
      m = max (p + 2, min (floor (N / 2), 2 * p + 4));
      if (m >= N)
        error ("pmusic: signal too short for subspace order P");
      endif
      X = corrmtx (x, m - 1, "modified");
      R = X' * X;
    endif
  else
    R = x' * x;
    m = rows (R);
    if (p >= m)
      error ("pmusic: P must be less than matrix order");
    endif
  endif

  [V, D] = eig (R);
  [~, ord] = sort (real (diag (D)), "descend");
  Vn = V(:, ord((p + 1):end));

  denom = sum (abs (fft (Vn, nfft, 1)) .^ 2, 2);
  S_full = 1 ./ max (denom, eps);

  if (strcmp (range, "onesided"))
    n_keep = ifelse (mod (nfft, 2) == 0, nfft / 2 + 1, (nfft + 1) / 2);
    S = S_full(1:n_keep);
  else
    n_keep = nfft;
    S = S_full;
  endif

  if (isempty (fs))
    w_vec = 2 * pi * (0:(n_keep - 1))' / nfft;
  else
    w_vec = fs * (0:(n_keep - 1))' / nfft;
  endif

  if (nargout == 0)
    plot (w_vec, 10 * log10 (S));
    if (isempty (fs))
      xlabel ("Normalized Frequency (rad/sample)");
    else
      xlabel ("Frequency (Hz)");
    endif
    ylabel ("Pseudospectrum (dB)");
    title ("MUSIC Pseudospectrum");
    grid ("on");
  else
    S_out = S;
    w_out = w_vec;
  endif

endfunction

%!demo
%! fs = 1000;
%! t = (0:127)' / fs;
%! x = cos (2 * pi * 100 * t) + cos (2 * pi * 250 * t) + 0.05 * randn (size (t));
%! pmusic (x, 4, 512, fs);

%!error pmusic ()
%!error pmusic (1:10)
%!error pmusic (1:10, 0)
%!error pmusic (1:10, 2, 64, -1)

%!test
%! fs = 1000;
%! t = (0:127)' / fs;
%! x = cos (2 * pi * 150 * t) + 0.01 * randn (size (t));
%! [S, f] = pmusic (x, 2, 512, fs);
%! [~, idx] = max (S);
%! assert (f(idx), 150, 3);

%!test
%! ## Correlation matrix ("corr") and nwin/noverlap forms.
%! fs = 1000;
%! t = (0:127)' / fs;
%! x = cos (2 * pi * 150 * t);
%! [S1, f1] = pmusic (x, 2, 512, fs, 16, 15);
%! [~, i1] = max (S1);
%! assert (f1(i1), 150, 3);
%! X = corrmtx (x, 10, "modified");
%! [S2, f2] = pmusic (X' * X, 2, 512, fs, "corr");
%! [~, i2] = max (S2);
%! assert (f2(i2), 150, 3);
