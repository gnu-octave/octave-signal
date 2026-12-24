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
## @deftypefn  {Function File} {@var{a} =} rc2poly (@var{k})
## @deftypefnx {Function File} {[@var{a}, @var{efinal}] =} rc2poly (@var{k}, @var{r0})
##
## Convert reflection coefficients @var{k} to prediction filter polynomial
## @var{a} (with @code{a(1) = 1}) using Levinson's recursion.
##
## Optional input @var{r0} specifies the zero-lag autocorrelation (default 1),
## and optional output @var{efinal} returns the final prediction error power.
##
## Example:
## @example
## k = [0.3090, 0.9800, 0.0031, 0.0082, -0.0082];
## a = rc2poly (k)
## @end example
##
## @seealso{poly2rc, rlevinson, levinson, ac2poly}
## @end deftypefn

function [a, efinal] = rc2poly (k, r0 = 1)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  if (! isnumeric (k) || ! isvector (k))
    error ("rc2poly: K must be a numeric vector");
  endif
  if (! isscalar (r0) || ! isreal (r0) || r0 <= 0)
    error ("rc2poly: R0 must be a positive real scalar");
  endif

  k = k(:);
  p = length (k);
  a = 1;
  e = r0;

  for m = 1:p
    km = k(m);
    a = [a, 0] + km * [0, conj(fliplr (a))];
    e = e * (1 - abs (km) ^ 2);
  endfor

  efinal = e;

endfunction

%!demo
%! k = [0.3090, 0.9800, 0.0031, 0.0082, -0.0082];
%! a = rc2poly (k)

## Test input validation
%!error rc2poly ()
%!error rc2poly (1, 1, 1)
%!error rc2poly (ones (2, 2))
%!error rc2poly (0.5, 0)

%!test
%! ## Round-trip with levinson.
%! r = [4; 2; 1; 0.5; 0.25];
%! [a0, e0, k0] = levinson (r);
%! [a1, e1] = rc2poly (k0, r(1));
%! assert (a1, a0, 1e-10);
%! assert (e1, e0, 1e-10);
