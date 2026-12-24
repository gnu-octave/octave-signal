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
## @deftypefn {Function File} {@var{lsf} =} poly2lsf (@var{a})
##
## Convert prediction filter polynomial @var{a} to line spectral frequencies
## @var{lsf} (in radians in the interval @code{(0, pi)}).
##
## The polynomial @var{a} must be real and have all roots strictly inside
## the unit circle (minimum-phase).
##
## Example:
## @example
## a = [1.0000, 0.6149, 0.9899, 0.0000, 0.0031, -0.0082];
## lsf = poly2lsf (a)
## @end example
##
## @seealso{lsf2poly, poly2rc, rc2poly}
## @end deftypefn

function lsf = poly2lsf (a)

  if (nargin != 1)
    print_usage ();
  endif

  if (! isnumeric (a) || ! isreal (a) || ! isvector (a) || isempty (a) || a(1) == 0)
    error ("poly2lsf: A must be a non-empty real vector with A(1) != 0");
  endif

  a = a(:).' / a(1);
  p = length (a) - 1;

  if (p == 0)
    lsf = [];
    return;
  endif

  if (any (abs (roots (a)) >= 1))
    error ("poly2lsf: polynomial A must have all roots inside the unit circle");
  endif

  ## Form symmetric P(z) and antisymmetric Q(z).
  P = [a, 0] + [0, fliplr(a)];
  Q = [a, 0] - [0, fliplr(a)];

  ## Remove trivial roots at z = 1 and z = -1.
  if (mod (p, 2) == 0)
    P = deconv (P, [1, 1]);
    Q = deconv (Q, [1, -1]);
  else
    Q = deconv (Q, [1, 0, -1]);
  endif

  rp = roots (P);
  rq = roots (Q);

  ang_p = angle (rp(imag (rp) > 0));
  ang_q = angle (rq(imag (rq) > 0));

  lsf = sort ([ang_p(:); ang_q(:)]);

endfunction

%!demo
%! a = [1.0000, 0.6149, 0.9899, 0.0000, 0.0031, -0.0082];
%! lsf = poly2lsf (a)

## Test input validation
%!error poly2lsf ()
%!error poly2lsf (1, 2)
%!error poly2lsf ([1 1i])
%!error poly2lsf ([0 1])
%!error poly2lsf ([1 2])

%!test
%! ## MathWorks example round-trip (odd order p = 5).
%! a = [1.0000, 0.6149, 0.9899, 0.0000, 0.0031, -0.0082];
%! lsf = poly2lsf (a);
%! assert (length (lsf), 5);
%! assert (all (lsf > 0 & lsf < pi));
%! assert (issorted (lsf));
%! assert (lsf2poly (lsf), a, 1e-10);

%!test
%! ## Even order p = 4 round-trip.
%! [~, a] = butter (4, 0.4);
%! lsf = poly2lsf (a);
%! assert (length (lsf), 4);
%! assert (lsf2poly (lsf), a, 1e-10);
