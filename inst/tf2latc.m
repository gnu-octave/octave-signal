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
## @deftypefn  {Function File} {@var{k} =} tf2latc (@var{b})
## @deftypefnx {Function File} {[@var{k}, @var{v}] =} tf2latc (@var{b}, @var{a})
##
## Convert direct-form transfer function coefficients (@var{b}, @var{a})
## to lattice coefficients @var{k} and (for IIR filters) ladder coefficients
## @var{v}.
##
## When @var{a} is omitted (or scalar 1), @var{b} is treated as an FIR
## filter and @var{k} = @code{poly2rc (@var{b} / @var{b}(1))}.
##
## Example:
## @example
## [b, a] = butter (3, 0.4);
## [k, v] = tf2latc (b, a);
## @end example
##
## @seealso{latc2tf, latcfilt, poly2rc, rc2poly}
## @end deftypefn

function [k, v] = tf2latc (b, a = 1)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  if (! isnumeric (b) || ! isvector (b) || isempty (b))
    error ("tf2latc: B must be a non-empty numeric vector");
  endif
  if (isempty (a))
    a = 1;
  elseif (! isnumeric (a) || ! isvector (a) || a(1) == 0)
    error ("tf2latc: A must be a non-empty numeric vector with A(1) != 0");
  endif

  b = b(:).';
  a = a(:).';

  if (nargin == 1 || length (a) == 1)
    k = poly2rc (b / b(1));
    v = [];
    return;
  endif

  b = b / a(1);
  a = a / a(1);

  nb = length (b);
  na = length (a);
  M = max (nb, na) - 1;
  b = [b, zeros(1, M + 1 - nb)];
  a = [a, zeros(1, M + 1 - na)];

  k = zeros (M, 1);
  v = zeros (M + 1, 1);

  ## Compute reflection coefficients k and intermediate polynomials A_m.
  A_mats = cell (M + 1, 1);
  a_curr = a;
  A_mats{M + 1} = a_curr;
  for m = M:-1:1
    km = a_curr(m + 1);
    k(m) = km;
    denom = 1 - abs (km) ^ 2;
    if (denom == 0)
      error ("tf2latc: singular reflection coefficient |k| == 1");
    endif
    a_curr = [1, (a_curr(2:m) - km * conj (fliplr (a_curr(2:m)))) / denom];
    A_mats{m} = a_curr;
  endfor

  ## Step down numerator b using backward polynomials B_m = fliplr(conj(A_m)).
  b_rem = b;
  for m = M:-1:0
    Bm = fliplr (conj (A_mats{m + 1}));
    vm = b_rem(m + 1);
    v(m + 1) = vm;
    b_rem(1:(m + 1)) -= vm * Bm;
  endfor

endfunction

%!demo
%! [b, a] = butter (3, 0.4);
%! [k, v] = tf2latc (b, a)

%!error tf2latc ()
%!error tf2latc (1, 1, 1)
%!error tf2latc ([])
%!error tf2latc (1, [0 1])

%!test
%! ## FIR lattice round-trip.
%! b = [1, 0.5, 0.25, 0.1];
%! k = tf2latc (b);
%! [b2, a2] = latc2tf (k);
%! assert (b2, b, 1e-10);
%! assert (a2, 1);

%!test
%! ## IIR lattice-ladder round-trip.
%! [b, a] = cheby1 (3, 1, 0.4);
%! [k, v] = tf2latc (b, a);
%! [b2, a2] = latc2tf (k, v);
%! assert (b2, b, 1e-10);
%! assert (a2, a, 1e-10);
