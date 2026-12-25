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
## @deftypefn  {Function File} {@var{dft} =} goertzel (@var{data})
## @deftypefnx {Function File} {@var{dft} =} goertzel (@var{data}, @var{findx})
## @deftypefnx {Function File} {@var{dft} =} goertzel (@var{data}, @var{findx}, @var{dim})
##
## Compute the discrete Fourier transform (DFT) of @var{data} using the
## second-order Goertzel algorithm.
##
## @var{findx} is a vector of 1-based frequency indices (which may be integer
## or non-integer) at which to evaluate the DTFT, where index @code{k}
## corresponds to angular frequency @code{2 * pi * (k - 1) / N} and @var{N}
## is the length of @var{data} along dimension @var{dim}.  If @var{findx} is
## omitted or empty, all @code{1:N} indices are evaluated.
##
## If @var{dim} is omitted, the transform is computed along the first
## non-singleton dimension of @var{data}.
##
## Example:
## @example
## x = cos (2 * pi * 3 * (0:31) / 32);
## y = goertzel (x, [4 10]);
## @end example
##
## @seealso{fft}
## @end deftypefn

function dft = goertzel (data, findx = [], dim = [])

  if (nargin < 1 || nargin > 3)
    print_usage ();
  endif

  if (! isnumeric (data))
    error ("goertzel: DATA must be numeric");
  endif

  if (isempty (data))
    dft = data;
    return;
  endif

  sz = size (data);
  if (isempty (dim))
    dim = find (sz > 1, 1, "first");
    if (isempty (dim))
      dim = 1;
    endif
  elseif (! isscalar (dim) || ! isreal (dim) || dim < 1 || dim != fix (dim))
    error ("goertzel: DIM must be a positive integer");
  endif

  N = size (data, dim);

  if (isempty (findx))
    findx = 1:N;
  elseif (! isnumeric (findx) || ! isreal (findx) || ! isvector (findx))
    error ("goertzel: FINDX must be a real vector");
  endif

  ## Permute target dimension to dim 1 and reshape to 2-D matrix (N x M).
  nd = max (ndims (data), dim);
  perm = [dim, 1:(dim - 1), (dim + 1):nd];
  x = permute (data, perm);
  x_sz = size (x);
  M = prod (x_sz(2:end));
  x = reshape (x, N, M);

  K = numel (findx);
  dft_2d = zeros (K, M);

  for m = 1:K
    omega = 2 * pi * (findx(m) - 1) / N;
    coeff = 2 * cos (omega);
    s1 = zeros (1, M);
    s2 = zeros (1, M);
    for n = 1:N
      s0 = x(n, :) + coeff * s1 - s2;
      s2 = s1;
      s1 = s0;
    endfor
    dft_2d(m, :) = (s1 - exp (-1i * omega) * s2) * exp (-1i * omega * (N - 1));
  endfor

  out_sz = x_sz;
  out_sz(1) = K;
  dft = reshape (dft_2d, out_sz);
  dft = ipermute (dft, perm);

endfunction

%!demo
%! fs = 8000;
%! t = 0:1/fs:0.05;
%! x = sin (2 * pi * 697 * t) + sin (2 * pi * 1209 * t);
%! N = length (x);
%! idx = round ([697 1209] * N / fs) + 1;
%! abs (goertzel (x, idx))

## Test input validation
%!error goertzel ()
%!error goertzel (1, 1, 1, 1)
%!error goertzel ("abc")
%!error goertzel (1:4, 1i)
%!error goertzel (1:4, 1, 0)

%!test
%! ## Exact match with fft for real and complex vectors.
%! x = randn (16, 1) + 1i * randn (16, 1);
%! assert (goertzel (x), fft (x), 1e-10);
%! assert (goertzel (x.'), fft (x.'), 1e-10);

%!test
%! ## Subset of indices and matrix along dim 2.
%! X = randn (4, 12);
%! idx = [1 4 7 12];
%! F = fft (X, [], 2);
%! assert (goertzel (X, idx, 2), F(:, idx), 1e-10);

%!test
%! ## Non-integer frequency index matches direct DTFT.
%! x = [1 -2 3 0.5 -1 2];
%! N = length (x);
%! findx = 2.35;
%! omega = 2 * pi * (findx - 1) / N;
%! expected = sum (x .* exp (-1i * omega * (0:(N - 1))));
%! assert (goertzel (x, findx), expected, 1e-12);
