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
## @deftypefn  {Function File} {@var{pxx} =} pcov (@var{x}, @var{order})
## @deftypefnx {Function File} {[@var{pxx}, @var{w}] =} pcov (@var{x}, @var{order}, @var{nfft})
## @deftypefnx {Function File} {[@var{pxx}, @var{f}] =} pcov (@var{x}, @var{order}, @var{nfft}, @var{fs})
## @deftypefnx {Function File} {[@dots{}] =} pcov (@dots{}, @var{range})
## @deftypefnx {Function File} {} pcov (@dots{})
##
## Estimate the power spectral density (PSD) of signal @var{x} using the
## autoregressive (AR) covariance method of model order @var{order}.
##
## If @var{x} is a matrix, @code{pcov} estimates the PSD independently for
## each column.  @var{nfft} defaults to @code{max (256, 2^nextpow2 (N))}.
## @var{range} may be @qcode{"onesided"} (default for real @var{x}) or
## @qcode{"twosided"} (default for complex @var{x}).
##
## With no output arguments, the PSD is plotted in dB.
##
## Example:
## @example
## t = (0:255)' / 1000;
## x = cos (2 * pi * 100 * t) + 0.1 * randn (size (t));
## [pxx, f] = pcov (x, 8, 512, 1000);
## @end example
##
## @seealso{pmcov, arburg, aryule, pwelch}
## @end deftypefn

function [pxx, w] = pcov (x, order, varargin)

  if (nargin < 2 || nargin > 5)
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("pcov: X must be a non-empty numeric vector or matrix");
  endif
  if (! isscalar (order) || ! isreal (order) || order < 1 || order != fix (order))
    error ("pcov: ORDER must be a positive integer");
  endif

  is_vec = isvector (x);
  if (is_vec)
    x = x(:);
  endif
  [N, M] = size (x);

  if (order >= N)
    error ("pcov: ORDER must be less than signal length");
  endif

  nfft = [];
  fs = [];
  range = "";
  num_args = {};

  for k = 1:numel (varargin)
    arg = varargin{k};
    if (ischar (arg))
      range = lower (arg);
    else
      num_args{end + 1} = arg;
    endif
  endfor

  if (numel (num_args) >= 1 && ! isempty (num_args{1}))
    nfft = num_args{1};
  else
    nfft = max (256, 2 ^ nextpow2 (N));
  endif

  if (numel (num_args) >= 2 && ! isempty (num_args{2}))
    fs = num_args{2};
    if (! isscalar (fs) || ! isreal (fs) || fs <= 0)
      error ("pcov: FS must be a positive real scalar");
    endif
  endif

  if (isempty (range))
    if (isreal (x))
      range = "onesided";
    else
      range = "twosided";
    endif
  elseif (! any (strcmp (range, {"onesided", "twosided"})))
    error ("pcov: RANGE must be 'onesided' or 'twosided'");
  endif

  psd_all = zeros (nfft, M);
  for m = 1:M
    xm = x(:, m);
    Xf = zeros (N - order, order);
    for col = 1:order
      Xf(:, col) = xm((order + 1 - col):(N - col));
    endfor
    yf = xm((order + 1):N);
    a_tail = -Xf \ yf;
    a = [1; a_tail];
    ef = yf + Xf * a_tail;
    sigma2 = sum (abs (ef) .^ 2) / (N - order);

    A_fft = fft (a, nfft);
    if (isempty (fs))
      psd_all(:, m) = sigma2 ./ (2 * pi * (abs (A_fft) .^ 2));
    else
      psd_all(:, m) = sigma2 ./ (fs * (abs (A_fft) .^ 2));
    endif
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
  else
    n_keep = nfft;
    psd_out = psd_all;
  endif

  if (isempty (fs))
    freq_vec = 2 * pi * (0:(n_keep - 1))' / nfft;
  else
    freq_vec = fs * (0:(n_keep - 1))' / nfft;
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
    title ("Covariance Method PSD Estimate");
    grid ("on");
  else
    pxx = psd_out;
    w = freq_vec;
  endif

endfunction

%!demo
%! t = (0:255)' / 1000;
%! x = cos (2 * pi * 100 * t) + 0.05 * randn (size (t));
%! pcov (x, 8, 512, 1000);

## Test input validation
%!error pcov ()
%!error pcov (1:10)
%!error pcov (1:10, 0)
%!error pcov (1:10, 10)
%!error pcov (1:10, 2, 64, -1)
%!error pcov (1:10, 2, 64, "invalid")

%!test
%! ## Peak frequency matches 100 Hz sinusoid.
%! randn ("state", 0);
%! fs = 1000;
%! t = (0:255)' / fs;
%! x = cos (2 * pi * 100 * t) + 0.05 * randn (size (t));
%! [pxx, f] = pcov (x, 6, 512, fs);
%! [~, idx] = max (pxx);
%! assert (f(idx), 100, 3);
%! assert (length (pxx), 257);

%!test
%! ## Two-sided complex PSD integrates to signal variance.
%! randn ("state", 1);
%! x = exp (1i * 0.4 * pi * (0:127)') + 0.1 * randn (128, 1);
%! [pxx, w] = pcov (x, 4, 256, "twosided");
%! assert (length (pxx), 256);
%! [~, idx] = max (pxx);
%! assert (w(idx), 0.4 * pi, 0.05);
