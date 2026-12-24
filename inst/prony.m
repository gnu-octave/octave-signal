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
## @deftypefn {Function File} {[@var{b}, @var{a}] =} prony (@var{h}, @var{nb}, @var{na})
##
## Model a time-domain impulse response @var{h} as a rational IIR transfer
## function with numerator order @var{nb} and denominator order @var{na}
## using Prony's method.
##
## @var{b} has length @code{@var{nb} + 1} and @var{a} has length
## @code{@var{na} + 1} with @code{a(1) = 1}.
##
## Example:
## @example
## [b0, a0] = butter (3, 0.4);
## h = impz (b0, a0, 30);
## [b, a] = prony (h, 3, 3);
## @end example
##
## @seealso{lpc, impz, levinson}
## @end deftypefn

function [b, a] = prony (h, nb, na)

  if (nargin != 3)
    print_usage ();
  endif

  if (! isnumeric (h) || ! isvector (h) || isempty (h))
    error ("prony: H must be a non-empty numeric vector");
  endif
  if (! isscalar (nb) || ! isreal (nb) || nb < 0 || nb != fix (nb))
    error ("prony: NB must be a non-negative integer");
  endif
  if (! isscalar (na) || ! isreal (na) || na < 0 || na != fix (na))
    error ("prony: NA must be a non-negative integer");
  endif

  h = h(:);
  K = length (h) - 1;
  if (K < nb + na)
    h = [h; zeros(nb + na - K, 1)];
    K = nb + na;
  endif

  ## Build lower-triangular Toeplitz matrix H of size (K+1) x (na+1).
  c = h;
  r = [h(1); zeros(na, 1)];
  H = toeplitz (c, r);

  if (na == 0)
    a = 1;
    b = h(1:(nb + 1)).';
    return;
  endif

  H1 = H((nb + 2):end, :);
  a = [1; -H1(:, 2:end) \ H1(:, 1)];
  b = (H(1:(nb + 1), :) * a).';
  a = a.';

endfunction

%!demo
%! [b0, a0] = butter (3, 0.4);
%! h = impz (b0, a0, 30);
%! [b, a] = prony (h, 3, 3)

## Test input validation
%!error prony ()
%!error prony (1, 1)
%!error prony (1, 1, 1, 1)
%!error prony ([], 1, 1)
%!error prony (1:5, -1, 1)
%!error prony (1:5, 1, -1)

%!test
%! ## Exact recovery of an IIR filter from its impulse response.
%! [b0, a0] = butter (3, 0.4);
%! h = impz (b0, a0, 32);
%! [b, a] = prony (h, 3, 3);
%! assert (b, b0, 1e-10);
%! assert (a, a0, 1e-10);

%!test
%! ## FIR case (na = 0).
%! h = [1 2 3 4];
%! [b, a] = prony (h, 2, 0);
%! assert (b, [1 2 3]);
%! assert (a, 1);
