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
## @deftypefn  {Function File} {@var{a} =} armcov (@var{x}, @var{p})
## @deftypefnx {Function File} {[@var{a}, @var{e}] =} armcov (@var{x}, @var{p})
##
## Estimate autoregressive (AR) model parameters @var{a} of order @var{p}
## from signal @var{x} using the modified covariance method (minimizing
## the sum of forward and backward prediction errors).  If @var{x} is a
## matrix, each column is modeled independently and @var{a} has one row
## per column.
##
## Optional output @var{e} is the estimated white noise input variance.
##
## Example:
## @example
## a0 = [1, -0.8, 0.3];
## x = filter (1, a0, randn (256, 1));
## [a, e] = armcov (x, 2);
## @end example
##
## @seealso{arcov, arburg, aryule, pmcov}
## @end deftypefn

function [a, e] = armcov (x, p)

  if (nargin != 2)
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("armcov: X must be a non-empty numeric vector or matrix");
  endif
  if (! isscalar (p) || ! isreal (p) || p < 1 || p != fix (p))
    error ("armcov: P must be a positive integer");
  endif

  if (isvector (x))
    x = x(:);
  endif
  [N, M] = size (x);
  if (p >= N)
    error ("armcov: P must be less than number of rows in X");
  endif

  a = zeros (M, p + 1);
  e = zeros (M, 1);

  for m = 1:M
    xm = x(:, m);
    Xf = zeros (N - p, p);
    Xb = zeros (N - p, p);
    for col = 1:p
      Xf(:, col) = xm((p + 1 - col):(N - col));
      Xb(:, col) = conj (xm((col + 1):(N - p + col)));
    endfor
    yf = xm((p + 1):N);
    yb = conj (xm(1:(N - p)));

    X_comb = [Xf; Xb];
    y_comb = [yf; yb];
    a_tail = -X_comb \ y_comb;
    a(m, :) = [1; a_tail].';
    err = y_comb + X_comb * a_tail;
    e(m) = sum (abs (err) .^ 2) / (2 * (N - p));
  endfor

endfunction

%!demo
%! a0 = [1, -0.8, 0.3];
%! x = filter (1, a0, randn (500, 1));
%! [a, e] = armcov (x, 2)

%!error armcov ()
%!error armcov (1:10)
%!error armcov (1:10, 0)
%!error armcov (1:10, 10)

%!test
%! ## Exact noiseless AR(2) recovery on a stationary-like segment.
%! a0 = [1, -0.7, 0.25];
%! randn ("state", 0);
%! x = filter (1, a0, randn (2000, 1));
%! [a, e] = armcov (x, 2);
%! assert (a, a0, 0.1);
%! assert (e, 1, 0.15);

%!test
%! ## Matrix input operates columnwise.
%! x = randn (100, 1);
%! [a1, e1] = armcov (x, 2);
%! [a, e] = armcov ([x, 2 * x], 2);
%! assert (size (a), [2, 3]);
%! assert (a, [a1; a1], 1e-10);
%! assert (e, [e1; 4 * e1], 1e-10);
