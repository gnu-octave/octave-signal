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
## @deftypefn {Function File} {@var{a} =} lsf2poly (@var{lsf})
##
## Convert line spectral frequencies @var{lsf} (in radians in @code{(0, pi)})
## to prediction filter polynomial @var{a} with @code{a(1) = 1}.
##
## Example:
## @example
## lsf = [0.7842; 1.5605; 1.8776; 1.8984; 2.3593];
## a = lsf2poly (lsf)
## @end example
##
## @seealso{poly2lsf, rc2poly, poly2rc}
## @end deftypefn

function a = lsf2poly (lsf)

  if (nargin != 1)
    print_usage ();
  endif

  if (! isnumeric (lsf) || ! isreal (lsf) || ! isvector (lsf) || isempty (lsf))
    error ("lsf2poly: LSF must be a non-empty real vector");
  endif

  if (any (lsf <= 0) || any (lsf >= pi))
    error ("lsf2poly: LSF values must lie strictly in (0, pi)");
  endif

  lsf = lsf(:);
  p = length (lsf);

  P = 1;
  Q = 1;
  for k = 1:2:p
    P = conv (P, [1, -2 * cos(lsf(k)), 1]);
  endfor
  for k = 2:2:p
    Q = conv (Q, [1, -2 * cos(lsf(k)), 1]);
  endfor

  ## Re-insert trivial roots at z = 1 and z = -1.
  if (mod (p, 2) == 0)
    P = conv (P, [1, 1]);
    Q = conv (Q, [1, -1]);
  else
    Q = conv (Q, [1, 0, -1]);
  endif

  a = 0.5 * (P + Q);
  a = a(1:(p + 1));

endfunction

%!demo
%! lsf = [0.7842; 1.5605; 1.8776; 1.8984; 2.3593];
%! a = lsf2poly (lsf)

## Test input validation
%!error lsf2poly ()
%!error lsf2poly (1, 2)
%!error lsf2poly ([])
%!error lsf2poly ([1 1i])
%!error lsf2poly ([0 1])
%!error lsf2poly ([1 pi])

%!test
%! ## MathWorks example round-trip.
%! lsf = [0.7842; 1.5605; 1.8776; 1.8984; 2.3593];
%! a = lsf2poly (lsf);
%! assert (a(1), 1, 1e-12);
%! assert (poly2lsf (a), lsf, 1e-10);
