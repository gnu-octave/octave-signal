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
## @deftypefn  {Function File} {@var{p} =} bandpower (@var{x})
## @deftypefnx {Function File} {@var{p} =} bandpower (@var{x}, @var{fs}, @var{freqrange})
## @deftypefnx {Function File} {@var{p} =} bandpower (@var{pxx}, @var{f}, "psd")
## @deftypefnx {Function File} {@var{p} =} bandpower (@var{pxx}, @var{f}, @var{freqrange}, "psd")
##
## Estimate the average power of a signal @var{x}, or of a power spectral
## density (PSD) estimate @var{pxx}, either across all frequencies or within
## the frequency band @var{freqrange} = @code{[@var{fmin}, @var{fmax}]}.
##
## When called with a single argument @var{x}, @code{bandpower} computes the
## time-domain average power @code{mean (abs (x).^2, 1)} (operating
## columnwise if @var{x} is a matrix).
##
## When @var{fs} and @var{freqrange} are provided, a modified periodogram
## using a Hamming window is computed and integrated over @var{freqrange}.
##
## When @qcode{"psd"} is specified, @var{pxx} is integrated over @var{f}
## (or @var{freqrange}) using the rectangle rule.
##
## Example:
## @example
## fs = 1000;
## t = (0:999)' / fs;
## x = cos (2 * pi * 100 * t);
## p_total = bandpower (x)
## p_band = bandpower (x, fs, [50 150])
## @end example
##
## @seealso{periodogram, pwelch, snr}
## @end deftypefn

function p = bandpower (x, varargin)

  if (nargin < 1 || nargin > 4)
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("bandpower: X must be a non-empty numeric array");
  endif

  if (nargin == 1)
    if (isvector (x))
      p = mean (abs (x(:)) .^ 2);
    else
      p = mean (abs (x) .^ 2, 1);
    endif
    return;
  endif

  is_psd = (ischar (varargin{end}) && strcmpi (varargin{end}, "psd"));

  if (is_psd)
    pxx = x;
    if (isvector (pxx))
      pxx = pxx(:);
    endif
    f = varargin{1}(:);
    if (rows (pxx) != numel (f))
      error ("bandpower: number of rows in PXX must match length of F");
    endif
    if (! isreal (pxx) || any (pxx(:) < 0))
      error ("bandpower: PXX must be non-negative real");
    endif
    if (numel (varargin) == 2)
      freqrange = [f(1), f(end)];
    elseif (numel (varargin) == 3)
      freqrange = varargin{2};
    else
      print_usage ();
    endif
  else
    if (nargin != 3)
      print_usage ();
    endif
    fs = varargin{1};
    freqrange = varargin{2};
    if (! isscalar (fs) || ! isreal (fs) || fs <= 0)
      error ("bandpower: FS must be a positive real scalar");
    endif
    if (isvector (x))
      x_col = x(:);
    else
      x_col = x;
    endif
    N = rows (x_col);
    win = hamming (N);
    nfft = max (256, 2 ^ nextpow2 (N));
    [pxx, f] = periodogram (x_col, win, nfft, fs);
  endif

  if (! isnumeric (freqrange) || ! isreal (freqrange) || ! ismatrix (freqrange) ...
      || columns (freqrange) != 2 || any (freqrange(:, 1) >= freqrange(:, 2)))
    error ("bandpower: FREQRANGE must be an M-by-2 matrix with fmin < fmax");
  endif

  ## Rectangle integration of PSD over each [fmin, fmax] row.
  n_f = numel (f);
  n_bands = rows (freqrange);
  p = zeros (n_bands, columns (pxx));
  if (n_f >= 2)
    edges = (f(1:(end - 1)) + f(2:end)) / 2;
    bin_lo = [f(1); edges];
    bin_hi = [edges; f(end)];
    for b_idx = 1:n_bands
      ov_lo = max (bin_lo, freqrange(b_idx, 1));
      ov_hi = min (bin_hi, freqrange(b_idx, 2));
      width = max (0, ov_hi - ov_lo);
      p(b_idx, :) = sum (pxx .* width, 1);
    endfor
  else
    p = repmat (sum (pxx, 1), n_bands, 1);
  endif

endfunction

%!demo
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = cos (2 * pi * 100 * t) + 0.1 * randn (size (t));
%! p_total = bandpower (x)
%! p_band = bandpower (x, fs, [80 120])

## Test input validation
%!error bandpower ()
%!error bandpower (1, 2)
%!error bandpower (1, 2, 3, 4, 5)
%!error bandpower ([])
%!error bandpower (1:10, -100, [10 20])
%!error bandpower (1:10, 100, [20 10])
%!error bandpower (ones (5, 2), 1:4, "psd")

%!test
%! ## Time-domain average power of unit-amplitude cosine is 0.5.
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = cos (2 * pi * 100 * t);
%! assert (bandpower (x), 0.5, 1e-12);

%!test
%! ## Matrix input operates columnwise.
%! X = [ones(10, 1), 2 * ones(10, 1)];
%! assert (bandpower (X), [1, 4], 1e-12);

%!test
%! ## Bandpower in passband captures ~0.5 for 100 Hz cosine.
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = cos (2 * pi * 100 * t);
%! assert (bandpower (x, fs, [50 150]), 0.5, 0.02);
%! assert (bandpower (x, fs, [200 400]), 0, 1e-4);

%!test
%! ## PSD input form matches Parseval total power.
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = cos (2 * pi * 100 * t);
%! [pxx, f] = periodogram (x, hamming (length (x)), [], fs);
%! assert (bandpower (pxx, f, "psd"), 0.5, 0.02);
%! assert (bandpower (pxx, f, [50 150], "psd"), 0.5, 0.02);

%!test
%! ## M-by-2 frequency range matrix returns M-by-C powers.
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = cos (2 * pi * 100 * t);
%! p_mat = bandpower (x, fs, [50 150; 200 400]);
%! assert (size (p_mat), [2, 1]);
%! assert (p_mat(1), 0.5, 0.02);
%! assert (p_mat(2), 0, 1e-4);
