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
## @deftypefn  {Function File} {@var{k} =} poly2rc (@var{a})
## @deftypefnx {Function File} {[@var{k}, @var{r0}] =} poly2rc (@var{a}, @var{efinal})
##
## Convert prediction filter polynomial @var{a} to reflection coefficients
## @var{k}.  Optional input @var{efinal} specifies the final prediction error
## power (default 1), and optional output @var{r0} returns the zero-lag
## autocorrelation.
##
## Example:
## @example
## a = [1.0000, 0.6149, 0.9899, 0.0000, 0.0031, -0.0082];
## k = poly2rc (a)
## @end example
##
## @seealso{rc2poly, rlevinson, ac2rc, poly2lsf}
## @end deftypefn

function [k, r0] = poly2rc (a, efinal = 1)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  if (! isnumeric (a) || ! isvector (a) || isempty (a) || a(1) == 0)
    error ("poly2rc: A must be a non-empty vector with A(1) != 0");
  endif
  if (! isscalar (efinal) || ! isreal (efinal) || efinal <= 0)
    error ("poly2rc: EFINAL must be a positive real scalar");
  endif

  a = a(:).' / a(1);
  p = length (a) - 1;
  k = zeros (p, 1);

  e = efinal;
  a_curr = a;
  for m = p:-1:1
    km = a_curr(m + 1);
    k(m) = km;
    denom = 1 - abs (km) ^ 2;
    if (denom == 0)
      error ("poly2rc: singular reflection coefficient |k| == 1");
    endif
    e = e / denom;
    a_curr = [1, (a_curr(2:m) - km * conj (fliplr (a_curr(2:m)))) / denom];
  endfor

  r0 = e;

endfunction

%!demo
%! a = [1.0000, 0.6149, 0.9899, 0.0000, 0.0031, -0.0082];
%! k = poly2rc (a)

## Test input validation
%!error poly2rc ()
%!error poly2rc (1, 1, 1)
%!error poly2rc ([0 1])
%!error poly2rc ([1 0.5], 0)

%!test
%! ## Round-trip with rc2poly.
%! a0 = [1, 0.6149, 0.9899, 0.0, 0.0031, -0.0082];
%! [k, r0] = poly2rc (a0, 0.5);
%! [a1, ef] = rc2poly (k, r0);
%! assert (a1, a0, 1e-10);
%! assert (ef, 0.5, 1e-10);

%!test
%! ## Minimum-phase filter has |k| < 1.
%! [~, a] = butter (4, 0.4);
%! k = poly2rc (a);
%! assert (all (abs (k) < 1));
