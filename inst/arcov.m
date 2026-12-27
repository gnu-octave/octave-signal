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
## @deftypefn  {Function File} {@var{a} =} arcov (@var{x}, @var{p})
## @deftypefnx {Function File} {[@var{a}, @var{e}] =} arcov (@var{x}, @var{p})
##
## Estimate autoregressive (AR) model parameters @var{a} of order @var{p}
## from signal @var{x} using the covariance method (minimizing forward
## prediction error).  If @var{x} is a matrix, each column is modeled
## independently and @var{a} has one row per column.
##
## Optional output @var{e} is the estimated white noise input variance.
##
## Example:
## @example
## [~, a0] = butter (3, 0.4);
## x = filter (1, a0, randn (256, 1));
## [a, e] = arcov (x, 3);
## @end example
##
## @seealso{armcov, arburg, aryule, pcov}
## @end deftypefn

function [a, e] = arcov (x, p)

  if (nargin != 2)
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("arcov: X must be a non-empty numeric vector or matrix");
  endif
  if (! isscalar (p) || ! isreal (p) || p < 1 || p != fix (p))
    error ("arcov: P must be a positive integer");
  endif

  if (isvector (x))
    x = x(:);
  endif
  [N, M] = size (x);
  if (p >= N)
    error ("arcov: P must be less than number of rows in X");
  endif

  a = zeros (M, p + 1);
  e = zeros (M, 1);

  for m = 1:M
    xm = x(:, m);
    Xf = zeros (N - p, p);
    for col = 1:p
      Xf(:, col) = xm((p + 1 - col):(N - col));
    endfor
    yf = xm((p + 1):N);

    a_tail = -Xf \ yf;
    a(m, :) = [1; a_tail].';
    ef = yf + Xf * a_tail;
    e(m) = sum (abs (ef) .^ 2) / (N - p);
  endfor

endfunction

%!demo
%! a0 = [1, -0.8, 0.3];
%! x = filter (1, a0, randn (500, 1));
%! [a, e] = arcov (x, 2)

%!error arcov ()
%!error arcov (1:10)
%!error arcov (1:10, 0)
%!error arcov (1:10, 10)

%!test
%! ## Exact noiseless AR(2) impulse response recovery.
%! a0 = [1, -0.7, 0.25];
%! x = impz (1, a0, 30);
%! [a, e] = arcov (x, 2);
%! assert (a, a0, 1e-10);
%! assert (e, 0, 1e-12);

%!test
%! ## Matrix input operates columnwise.
%! a0 = [1, -0.7, 0.25];
%! x = impz (1, a0, 30);
%! [a, e] = arcov ([x, x], 2);
%! assert (size (a), [2, 3]);
%! assert (a, [a0; a0], 1e-10);
%! assert (e, [0; 0], 1e-12);
