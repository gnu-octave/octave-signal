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
## @deftypefn  {Function File} {@var{p} =} seqperiod (@var{x})
## @deftypefnx {Function File} {@var{p} =} seqperiod (@var{x}, @var{tol})
## @deftypefnx {Function File} {[@var{p}, @var{num}] =} seqperiod (@dots{})
##
## Find the minimum-length repeating sequence in @var{x}.
##
## For a vector @var{x}, @var{p} is the smallest positive integer such that
## @code{x(1:p)} repeats throughout @var{x} within optional tolerance
## @var{tol} (default 0), allowing an incomplete repetition at the end.
## If @var{x} is not periodic, @var{p} equals @code{length (@var{x})}.
## Optional output @var{num} is @code{length (@var{x}) / @var{p}}, the
## number of repetitions.
##
## For a matrix or N-D array @var{x}, @code{seqperiod} operates along the
## first non-singleton dimension.
##
## Example:
## @example
## x = [4 0 1 6; 2 0 2 7; 4 0 1 5; 2 0 5 6];
## p = seqperiod (x)
## @result{} p = [2 1 4 3]
## @end example
##
## @end deftypefn

function [p, num] = seqperiod (x, tol = 0)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  if (! isnumeric (x) && ! islogical (x) && ! ischar (x))
    error ("seqperiod: X must be numeric, logical, or char");
  endif
  if (! isscalar (tol) || ! isreal (tol) || tol < 0)
    error ("seqperiod: TOL must be a non-negative real scalar");
  endif

  if (isempty (x))
    p = [];
    num = [];
    return;
  endif

  sz = size (x);
  dim = find (sz > 1, 1, "first");
  if (isempty (dim))
    p = 1;
    num = 1;
    return;
  endif

  N = sz(dim);
  nd = ndims (x);
  perm = [dim, 1:(dim - 1), (dim + 1):nd];
  xp = permute (x, perm);
  xp_sz = size (xp);
  M = prod (xp_sz(2:end));
  xp = reshape (xp, N, M);

  p_vec = N * ones (1, M);
  for m = 1:M
    col = xp(:, m);
    for period = 1:(N - 1)
      idx = mod (0:(N - 1), period) + 1;
      if (tol == 0)
        match = isequal (col, col(idx));
      else
        match = all (abs (col - col(idx)) <= tol);
      endif
      if (match)
        p_vec(m) = period;
        break;
      endif
    endfor
  endfor

  num_vec = N ./ p_vec;

  if (isvector (x))
    p = p_vec(1);
    num = num_vec(1);
  else
    out_sz = xp_sz;
    out_sz(1) = 1;
    p = ipermute (reshape (p_vec, out_sz), perm);
    num = ipermute (reshape (num_vec, out_sz), perm);
  endif

endfunction

%!demo
%! x = [4 0 1 6; 2 0 2 7; 4 0 1 5; 2 0 5 6];
%! [p, num] = seqperiod (x)

## Test input validation
%!error seqperiod ()
%!error seqperiod (1, 2, 3)
%!error seqperiod (1:4, -1)
%!error seqperiod ({1, 2})

%!test
%! ## Tolerance allows noisy repetition detection.
%! x = [1 2 1.01 1.99 1.005 2];
%! assert (seqperiod (x), 6);
%! assert (seqperiod (x, 0.02), 2);

%!test
%! ## MathWorks matrix example.
%! x = [4 0 1 6; 2 0 2 7; 4 0 1 5; 2 0 5 6];
%! [p, num] = seqperiod (x);
%! assert (p, [2 1 4 3]);
%! assert (num, [2 4 1 4/3], 1e-12);

%!test
%! ## Row vector and scalar.
%! assert (seqperiod ([1 2 3 1 2 3 1]), 3);
%! assert (seqperiod (42), 1);
%! [p, num] = seqperiod ([5 5 5 5]);
%! assert (p, 1);
%! assert (num, 4);
