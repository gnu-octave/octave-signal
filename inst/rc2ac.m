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
## @deftypefn  {Function File} {@var{r} =} rc2ac (@var{k})
## @deftypefnx {Function File} {@var{r} =} rc2ac (@var{k}, @var{r0})
##
## Convert reflection coefficients @var{k} and zero-lag autocorrelation
## @var{r0} (default 1) to autocorrelation sequence @var{r}.
##
## Example:
## @example
## r0 = [4; 2; 1; 0.5];
## [~, ~, k] = levinson (r0);
## r = rc2ac (k, r0(1))
## @end example
##
## @seealso{ac2rc, rc2poly, poly2ac, rlevinson}
## @end deftypefn

function r = rc2ac (k, r0 = 1)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  [a, efinal] = rc2poly (k, r0);
  r = rlevinson (a, efinal);

endfunction

%!demo
%! r0 = [4; 2; 1; 0.5];
%! [~, ~, k] = levinson (r0);
%! r = rc2ac (k, r0(1))

%!error rc2ac ()
%!error rc2ac (1, 1, 1)

%!test
%! r0 = [4; 2; 1; 0.5; 0.25];
%! [~, ~, k] = levinson (r0);
%! r = rc2ac (k, r0(1));
%! assert (r, r0, 1e-10);
