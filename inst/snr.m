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
## @deftypefn  {Function File} {@var{r} =} snr (@var{x}, @var{y})
## @deftypefnx {Function File} {[@var{r}, @var{noise}] =} snr (@var{x})
## @deftypefnx {Function File} {[@var{r}, @var{noise}] =} snr (@var{x}, @var{fs})
## @deftypefnx {Function File} {[@var{r}, @var{noise}] =} snr (@var{x}, @var{fs}, @var{n})
## @deftypefnx {Function File} {[@var{r}, @var{noise}] =} snr (@var{pxx}, @var{f}, "psd")
## @deftypefnx {Function File} {[@var{r}, @var{noise}] =} snr (@var{pxx}, @var{f}, @var{n}, "psd")
##
## Compute the signal-to-noise ratio (SNR) in decibels (dB).
##
## When called with two numeric vectors or arrays @var{x} and @var{y} of the
## same size, @code{snr} computes the ratio of signal power to noise power:
## @code{10 * log10 (sum (abs (x(:)).^2) / sum (abs (y(:)).^2))}.
##
## When called with a single time-domain signal @var{x} (and optional sample
## rate @var{fs} and number of harmonics @var{n}, default 6), @code{snr}
## computes the periodogram using a Kaiser window (@code{beta = 38}), finds
## the fundamental frequency, excludes DC and the first @var{n} harmonics,
## and returns @var{r} (in dB) and total noise power @var{noise} (in dB).
##
## When @qcode{"psd"} is specified, @var{pxx} is treated as a one-sided
## power spectral density estimate with corresponding frequency vector @var{f}.
##
## Example:
## @example
## s = sin (2 * pi * 50 * (0:999) / 1000);
## n = 0.01 * randn (size (s));
## r = snr (s, n)
## @end example
##
## @seealso{bandpower, periodogram}
## @end deftypefn

function [r, noise_db] = snr (x, varargin)

  if (nargin < 1 || nargin > 4)
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("snr: X must be a non-empty numeric array");
  endif

  ## Two-signal form: snr (x, y)
  if (nargin == 2 && isnumeric (varargin{1}) && ! isscalar (varargin{1}))
    y = varargin{1};
    if (! isequal (size (x), size (y)))
      error ("snr: X and Y must have the same size");
    endif
    p_sig = sum (abs (x(:)) .^ 2);
    p_noise = sum (abs (y(:)) .^ 2);
    r = 10 * log10 (p_sig / p_noise);
    noise_db = 10 * log10 (p_noise);
    return;
  endif

  ## Parse spectral / time-domain forms.
  is_psd = false;
  nharm = 6;
  fs = 1;

  if (nargin >= 2 && ischar (varargin{end}))
    fmt = lower (varargin{end});
    if (! strcmp (fmt, "psd"))
      error ("snr: unsupported format '%s'", varargin{end});
    endif
    is_psd = true;
    args = varargin(1:(end - 1));
    if (isempty (args))
      error ("snr: frequency vector F must be provided with 'psd'");
    endif
    f = args{1};
    if (numel (args) >= 2)
      nharm = args{2};
    endif
  else
    if (nargin >= 2)
      fs = varargin{1};
    endif
    if (nargin >= 3)
      nharm = varargin{2};
    endif
  endif

  if (! isscalar (nharm) || ! isreal (nharm) || nharm < 1 || nharm != fix (nharm))
    error ("snr: N must be a positive integer");
  endif

  if (is_psd)
    pxx = x(:);
    f = f(:);
    if (! isreal (pxx) || any (pxx < 0) || numel (pxx) != numel (f))
      error ("snr: PXX and F must be matching real vectors");
    endif
  else
    if (! isvector (x) || ! isreal (x))
      error ("snr: X must be a real vector");
    endif
    if (! isscalar (fs) || ! isreal (fs) || fs <= 0)
      error ("snr: FS must be a positive real scalar");
    endif
    x = x(:);
    N = length (x);
    win = kaiser (N, 38);
    [pxx, f] = periodogram (x - mean (x), win, max (256, N), fs);
  endif

  df = median (diff (f));
  ## Estimate mainlobe half-width in bins (kaiser(N, 38) has ~8-bin mainlobe).
  half_bw = 6 * df;

  ## Locate fundamental peak (excluding DC bin).
  dc_mask = (f <= half_bw);
  pxx_search = pxx;
  pxx_search(dc_mask) = 0;
  [~, idx_fund] = max (pxx_search);
  f_fund = f(idx_fund);

  fund_mask = (abs (f - f_fund) <= half_bw);

  ## Mask out DC, fundamental, and harmonics 2..nharm.
  noise_mask = ! dc_mask & ! fund_mask;
  for k = 2:nharm
    fk = k * f_fund;
    if (fk <= f(end))
      noise_mask &= (abs (f - fk) > half_bw);
    endif
  endfor

  p_sig = sum (pxx(fund_mask)) * df;
  p_noise = sum (pxx(noise_mask)) * df;

  r = 10 * log10 (p_sig / p_noise);
  noise_db = 10 * log10 (p_noise);

endfunction

%!demo
%! fs = 1000;
%! t = (0:999)' / fs;
%! s = sin (2 * pi * 50 * t);
%! n = 0.01 * randn (size (t));
%! r = snr (s, n)

## Test input validation
%!error snr ()
%!error snr (1, 1, 1, 1, 1)
%!error snr ([])
%!error snr (1:4, 1:3)
%!error snr (1:4, 0)
%!error snr (1:4, 1, 0)
%!error snr (1:4, "unknown")

%!test
%! ## Exact 20 dB when signal amplitude is 10x noise amplitude.
%! s = ones (100, 1);
%! n = 0.1 * ones (100, 1);
%! assert (snr (s, n), 20, 1e-12);

%!test
%! ## Single-input sinusoid + known noise level.
%! randn ("state", 42);
%! fs = 4000;
%! t = (0:3999)' / fs;
%! s = sin (2 * pi * 250 * t);
%! n = 0.01 * randn (size (t));
%! expected = snr (s, n);
%! [r, ndb] = snr (s + n, fs);
%! assert (r, expected, 1.5);
%! assert (ndb, 10 * log10 (var (n)), 1.5);

%!test
%! ## PSD input form.
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = sin (2 * pi * 100 * t) + 0.01 * sin (2 * pi * 200 * t);
%! [pxx, f] = periodogram (x, kaiser (length (x), 38), [], fs);
%! r = snr (pxx, f, "psd");
%! assert (r > 30);
