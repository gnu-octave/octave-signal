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
## @deftypefn  {Function File} {@var{r} =} poly2ac (@var{a})
## @deftypefnx {Function File} {@var{r} =} poly2ac (@var{a}, @var{efinal})
##
## Convert prediction filter polynomial @var{a} and final prediction error
## power @var{efinal} (default 1) to autocorrelation sequence @var{r}.
##
## Example:
## @example
## r0 = [4; 2; 1; 0.5];
## [a, e] = levinson (r0);
## r = poly2ac (a, e)
## @end example
##
## @seealso{ac2poly, rlevinson, poly2rc, rc2ac}
## @end deftypefn

function r = poly2ac (a, efinal = 1)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  r = rlevinson (a, efinal);

endfunction

%!demo
%! r0 = [4; 2; 1; 0.5];
%! [a, e] = levinson (r0);
%! r = poly2ac (a, e)

%!error poly2ac ()
%!error poly2ac (1, 1, 1)

%!test
%! r0 = [4; 2; 1; 0.5; 0.25];
%! [a, e] = levinson (r0);
%! r = poly2ac (a, e);
%! assert (r, r0, 1e-10);
