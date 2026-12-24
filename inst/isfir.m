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
## @deftypefn  {Function File} {@var{flag} =} isfir (@var{b})
## @deftypefnx {Function File} {@var{flag} =} isfir (@var{b}, @var{a})
## @deftypefnx {Function File} {@var{flag} =} isfir (@var{sos})
##
## Determine whether a digital filter has a finite impulse response (FIR).
##
## The filter may be specified by its numerator coefficients @var{b} (with
## denominator assumed to be 1), by both numerator @var{b} and denominator
## @var{a} coefficients, or by a second-order sections matrix @var{sos}
## of size @var{M}-by-6.
##
## Example:
## @example
## isfir ([1 2 1], 1)
## @result{} 1
## [b, a] = butter (4, 0.5);
## isfir (b, a)
## @result{} 0
## @end example
##
## @seealso{isallpass, islinphase, ismaxphase, isminphase, isstable, filtord}
## @end deftypefn

function flag = isfir (b, a)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  if (nargin == 1)
    if (! isnumeric (b) || isempty (b))
      error ("isfir: input must be a non-empty numeric vector or SOS matrix");
    endif
    if (isvector (b))
      a = 1;
    elseif (ismatrix (b) && columns (b) == 6)
      [b, a] = sos2tf (b);
    else
      error ("isfir: SOS matrix must have 6 columns");
    endif
  else
    if (! isnumeric (b) || isempty (b) || ! isvector (b))
      error ("isfir: B must be a non-empty numeric vector");
    endif
    if (isempty (a))
      a = 1;
    elseif (! isnumeric (a) || ! isvector (a))
      error ("isfir: A must be a numeric vector");
    endif
  endif

  idx = find (a != 0, 1, "last");
  if (isempty (idx))
    error ("isfir: denominator A must not be all zeros");
  endif

  flag = (idx == 1);

endfunction

%!demo
%! b = fir1 (10, 0.5);
%! isfir (b)
%! [b, a] = butter (4, 0.5);
%! isfir (b, a)

## Test input validation
%!error isfir ()
%!error isfir (1, 1, 1)
%!error isfir ([])
%!error isfir ("abc")
%!error isfir (ones (3, 4))
%!error isfir (1, 0)
%!error isfir (ones (2, 2), 1)
%!error isfir (1, ones (2, 2))

%!test
%! assert (isfir ([1 2 1]), true);
%! assert (isfir ([1 2 1], 1), true);
%! assert (isfir ([1 2 1], [2 0 0]), true);
%! assert (isfir ([1 2 1], []), true);
%! assert (isfir ([1 2 1]'), true);

%!test
%! [b, a] = butter (4, 0.5);
%! assert (isfir (b, a), false);
%! sos = tf2sos (b, a);
%! assert (isfir (sos), false);

%!test
%! sos_fir = [1 2 1 1 0 0; 1 -1 0 2 0 0];
%! assert (isfir (sos_fir), true);
