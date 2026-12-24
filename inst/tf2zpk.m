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
## @deftypefn  {Function File} {[@var{z}, @var{p}, @var{k}] =} tf2zpk (@var{b})
## @deftypefnx {Function File} {[@var{z}, @var{p}, @var{k}] =} tf2zpk (@var{b}, @var{a})
##
## Convert a discrete-time transfer function in negative powers of @var{z}
## (numerator @var{b} and denominator @var{a}) to zero-pole-gain form
## (@var{z}, @var{p}, @var{k}).
##
## If @var{a} is omitted or empty, it defaults to @code{1}.
##
## Example:
## @example
## [b, a] = butter (4, 0.4);
## [z, p, k] = tf2zpk (b, a);
## @end example
##
## @seealso{tf2zp, zp2tf, zp2sos, sos2tf}
## @end deftypefn

function [z, p, k] = tf2zpk (b, a = 1)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  if (! isnumeric (b) || ! isvector (b) || isempty (b))
    error ("tf2zpk: B must be a non-empty numeric vector");
  endif

  if (isempty (a))
    a = 1;
  elseif (! isnumeric (a) || ! isvector (a))
    error ("tf2zpk: A must be a numeric vector");
  endif

  b = b(:);
  a = a(:);

  ## Strip trailing zeros.
  b_last = find (b != 0, 1, "last");
  a_last = find (a != 0, 1, "last");

  if (isempty (a_last))
    error ("tf2zpk: denominator A must not be all zeros");
  endif

  if (isempty (b_last))
    z = [];
    p = roots (a(1:a_last));
    k = 0;
    return;
  endif

  b = b(1:b_last);
  a = a(1:a_last);

  ## Pad to equal length in z^-1 before finding roots in z.
  N = max (length (b), length (a));
  b_pad = [b; zeros(N - length (b), 1)];
  a_pad = [a; zeros(N - length (a), 1)];

  b_first = find (b != 0, 1, "first");
  a_first = find (a != 0, 1, "first");

  k = b(b_first) / a(a_first);
  z = roots (b_pad);
  p = roots (a_pad);

endfunction

%!demo
%! [b, a] = butter (4, 0.4);
%! [z, p, k] = tf2zpk (b, a)

## Test input validation
%!error tf2zpk ()
%!error tf2zpk (1, 1, 1)
%!error tf2zpk ([])
%!error tf2zpk (1, 0)
%!error tf2zpk (ones (2, 2), 1)

%!test
%! ## Round-trip with butterworth filter.
%! [b, a] = butter (4, 0.4);
%! [z, p, k] = tf2zpk (b, a);
%! [b2, a2] = zp2tf (z, p, k);
%! assert (b2, b, 1e-10);
%! assert (a2, a, 1e-10);

%!test
%! ## FIR filter with zero at z = 0.
%! [z, p, k] = tf2zpk ([2 0], [1 -0.5]);
%! assert (z, 0, 1e-12);
%! assert (p, 0.5, 1e-12);
%! assert (k, 2, 1e-12);

%!test
%! ## Pure delay z^-1 / (1 - 0.5 z^-1) has no finite zeros.
%! [z, p, k] = tf2zpk ([0 1], [1 -0.5]);
%! assert (isempty (z));
%! assert (p, 0.5, 1e-12);
%! assert (k, 1, 1e-12);
