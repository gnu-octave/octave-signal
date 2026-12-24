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
## @deftypefn  {Function File} {@var{type} =} firtype (@var{b})
## @deftypefnx {Function File} {@var{type} =} firtype (@var{b}, @var{tol})
##
## Determine the type (1, 2, 3, or 4) of a real linear-phase FIR filter
## defined by its numerator coefficients @var{b}.
##
## @itemize @bullet
## @item Type 1: symmetric impulse response, even order (odd length).
## @item Type 2: symmetric impulse response, odd order (even length).
## @item Type 3: antisymmetric impulse response, even order (odd length).
## @item Type 4: antisymmetric impulse response, odd order (even length).
## @end itemize
##
## Optional argument @var{tol} specifies the relative tolerance used to check
## symmetry (default: @code{eps^(2/3)}).  An error is raised if @var{b} is
## complex, all zeros, or not linear-phase.
##
## Example:
## @example
## firtype ([1 2 1])
## @result{} 1
## firtype ([1 -1])
## @result{} 4
## @end example
##
## @seealso{islinphase, isfir, filtord}
## @end deftypefn

function n = firtype (b, tol)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  if (! isnumeric (b) || ! isreal (b) || ! isvector (b) || isempty (b))
    error ("firtype: B must be a non-empty real vector");
  endif

  if (nargin < 2 || isempty (tol))
    tol = eps^(2/3);
  elseif (! isscalar (tol) || ! isreal (tol) || tol < 0)
    error ("firtype: TOL must be a non-negative real scalar");
  endif

  b = b(:).';

  ## Strip leading and trailing zeros.
  first = find (b != 0, 1, "first");
  if (isempty (first))
    error ("firtype: filter coefficients B must not be all zeros");
  endif
  last = find (b != 0, 1, "last");
  b = b(first:last);

  scale = max (abs (b));
  is_sym = max (abs (b - fliplr (b))) <= tol * scale;
  is_asym = max (abs (b + fliplr (b))) <= tol * scale;

  if (! is_sym && ! is_asym)
    error ("firtype: filter is not linear phase");
  endif

  is_odd_order = mod (length (b) - 1, 2) == 1;

  if (is_sym)
    if (is_odd_order)
      n = 2;
    else
      n = 1;
    endif
  else
    if (is_odd_order)
      n = 4;
    else
      n = 3;
    endif
  endif

endfunction

%!demo
%! b = fir1 (10, 0.5);
%! firtype (b)

## Test input validation
%!error firtype ()
%!error firtype (1, 1, 1)
%!error firtype ([])
%!error firtype (ones (2, 2))
%!error firtype ([1 1i])
%!error firtype ([0 0 0])
%!error firtype ([1 2 3])
%!error firtype ([1 2 1], -1)

%!test
%! assert (firtype ([1 2 1]), 1);
%! assert (firtype ([0 1 2 1 0]), 1);
%! assert (firtype ([1 2 2 1]), 2);
%! assert (firtype ([1 0 -1]), 3);
%! assert (firtype ([1 -1]), 4);
%! assert (firtype (5), 1);

%!test
%! assert (firtype (fir1 (10, 0.4)), 1);
%! assert (firtype (fir1 (11, 0.4)), 2);
