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
## @deftypefn {Function File} {@var{b} =} polyscale (@var{a}, @var{alpha})
##
## Scale the roots of polynomial @var{a} in the z-plane by factor @var{alpha},
## returning @code{b(k) = a(k) * alpha^(k - 1)}.
##
## If @var{a} has roots @var{r}, then @var{b} has roots @code{@var{alpha} * @var{r}}.
##
## Example:
## @example
## a = poly ([0.8, -0.5]);
## b = polyscale (a, 0.5);
## roots (b)
## @end example
##
## @seealso{polystab, poly, roots}
## @end deftypefn

function b = polyscale (a, alpha)

  if (nargin != 2)
    print_usage ();
  endif

  if (! isnumeric (a) || ! isvector (a) || isempty (a))
    error ("polyscale: A must be a non-empty numeric vector");
  endif
  if (! isscalar (alpha) || ! isnumeric (alpha))
    error ("polyscale: ALPHA must be a numeric scalar");
  endif

  pows = alpha .^ (0:(length (a) - 1));
  if (iscolumn (a))
    pows = pows(:);
  endif
  b = a .* pows;

endfunction

%!demo
%! a = poly ([0.8, -0.5]);
%! b = polyscale (a, 0.5);
%! roots (b)

%!error polyscale ()
%!error polyscale (1)
%!error polyscale (1, 2, 3)
%!error polyscale ([], 0.5)
%!error polyscale (1:3, [1 2])

%!test
%! r = [0.8; -0.5];
%! a = poly (r);
%! b = polyscale (a, 0.5);
%! assert (sort (roots (b)), sort (0.5 * r), 1e-12);

%!test
%! ## Preserves column orientation.
%! a = [1; 2; 3];
%! b = polyscale (a, 0.5);
%! assert (b, [1; 1; 0.75], 1e-12);
