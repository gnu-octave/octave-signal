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
## @deftypefn  {Function File} {@var{b} =} freqsamp (@var{n}, @var{f}, @var{a})
## @deftypefnx {Function File} {@var{b} =} freqsamp (@var{n}, @var{f}, @var{a}, @var{win})
##
## Design a linear-phase FIR filter of order @var{n} using the frequency
## sampling method, matching desired magnitude @var{a} at normalized
## frequencies @var{f} in @code{[0, 1]} (or @code{[-1, 1]} for complex
## responses).
##
## Optional @var{win} specifies a window vector of length @code{@var{n} + 1}
## (defaults to rectangular window for real @var{a}, or @code{fir2} default
## when @var{win} is supplied).
##
## Example:
## @example
## b = freqsamp (30, [0 0.3 0.4 1], [1 1 0 0]);
## @end example
##
## @seealso{fir2, firls, firpm, equiripple}
## @end deftypefn

function b = freqsamp (n, f, a, win = [])

  if (nargin < 3 || nargin > 4)
    print_usage ();
  endif

  if (! isscalar (n) || ! isreal (n) || n < 0 || n != fix (n))
    error ("freqsamp: N must be a non-negative integer");
  endif
  if (! isnumeric (f) || ! isreal (f) || ! isvector (f) || numel (f) < 2)
    error ("freqsamp: F must be a real frequency vector");
  endif
  if (! isnumeric (a) || numel (a) != numel (f))
    error ("freqsamp: A must match the length of F");
  endif

  if (isempty (win))
    win = rectwin (n + 1);
  elseif (! isvector (win) || length (win) != n + 1)
    error ("freqsamp: WIN must be a vector of length N + 1");
  endif

  if (all (f >= 0) && isreal (a) && all (a >= 0))
    b = fir2 (n, f, a, win);
  else
    ## Complex frequency-sampling via uniform IDFT on [-1, 1].
    L = n + 1;
    fk = linspace (-1, 1 - 2 / L, L);
    ak = interp1 (f(:), a(:), fk, "linear", 0);
    H_shifted = ifftshift (ak .* exp (-1i * pi * fk * (n / 2)));
    b = ifft (H_shifted) .* win(:).';
  endif

endfunction

%!demo
%! b = freqsamp (30, [0 0.3 0.4 1], [1 1 0 0]);
%! freqz (b, 1);

%!error freqsamp ()
%!error freqsamp (10, [0 1])
%!error freqsamp (-1, [0 1], [1 0])
%!error freqsamp (10, [0 1], [1 0], ones (5, 1))

%!test
%! b = freqsamp (30, [0 0.3 0.4 1], [1 1 0 0]);
%! assert (length (b), 31);
%! [h, w] = freqz (b, 1, 256);
%! assert (mean (abs (h(w <= 0.25 * pi))), 1, 0.05);
%! assert (max (abs (h(w >= 0.45 * pi))) < 0.15);
