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
## @deftypefn  {Function File} {@var{r} =} rlevinson (@var{a}, @var{efinal})
## @deftypefnx {Function File} {[@var{r}, @var{u}] =} rlevinson (@var{a}, @var{efinal})
##
## Perform the reverse Levinson-Durbin recursion to compute the
## autocorrelation sequence @var{r} from the prediction filter polynomial
## @var{a} and final prediction error power @var{efinal}.
##
## Optional output @var{u} is an upper-triangular matrix whose @var{m}-th
## column contains the order-@code{m - 1} prediction filter coefficients.
##
## Example:
## @example
## r0 = [4; 2; 1; 0.5];
## [a, e] = levinson (r0);
## r = rlevinson (a, e)
## @end example
##
## @seealso{levinson, poly2rc, rc2poly}
## @end deftypefn

function [r, u] = rlevinson (a, efinal)

  if (nargin != 2)
    print_usage ();
  endif

  if (! isnumeric (a) || ! isvector (a) || isempty (a) || a(1) == 0)
    error ("rlevinson: A must be a non-empty vector with A(1) != 0");
  endif
  if (! isscalar (efinal) || ! isreal (efinal) || efinal <= 0)
    error ("rlevinson: EFINAL must be a positive real scalar");
  endif

  a = a(:).' / a(1);
  p = length (a) - 1;

  u = zeros (p + 1, p + 1);
  E = zeros (p + 1, 1);
  E(p + 1) = efinal;
  u(1:(p + 1), p + 1) = conj (fliplr (a)).';

  a_curr = a;
  for m = p:-1:1
    km = a_curr(m + 1);
    denom = 1 - abs (km) ^ 2;
    if (denom == 0)
      error ("rlevinson: singular reflection coefficient |k| == 1");
    endif
    E(m) = E(m + 1) / denom;
    a_prev = [1, (a_curr(2:m) - km * conj (fliplr (a_curr(2:m)))) / denom];
    u(1:m, m) = conj (fliplr (a_prev)).';
    a_curr = a_prev;
  endfor

  r = zeros (p + 1, 1);
  r(1) = E(1);
  for m = 1:p
    am = flipud (u(1:m, m + 1));
    r(m + 1) = -sum (am .* flipud (r(1:m)));
  endfor

endfunction

%!demo
%! r0 = [4; 2; 1; 0.5];
%! [a, e] = levinson (r0);
%! r = rlevinson (a, e)

## Test input validation
%!error rlevinson ()
%!error rlevinson (1)
%!error rlevinson (1, 1, 1)
%!error rlevinson ([0 1], 1)
%!error rlevinson ([1 0.5], 0)

%!test
%! ## Round-trip with levinson for real autocorrelation.
%! r0 = [4; 2; 1; 0.5; 0.25];
%! [a, e] = levinson (r0);
%! [r, u] = rlevinson (a, e);
%! assert (r, r0, 1e-10);
%! assert (u(1, 1), 1);
%! assert (u(:, end), fliplr (a).', 1e-12);
