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
## @deftypefn  {Function File} {@var{b} =} intfilt (@var{l}, @var{p}, @var{alpha})
## @deftypefnx {Function File} {@var{b} =} intfilt (@var{l}, @var{n}, "Lagrange")
##
## Design a linear-phase FIR interpolation filter @var{b} for upsampling
## by factor @var{l}.
##
## In bandlimited mode (@code{intfilt (@var{l}, @var{p}, @var{alpha})}),
## @var{b} has length @code{2 * @var{l} * @var{p} - 1} and uses @code{firls}
## to approximate gain @var{l} in @code{[0, @var{alpha} / @var{l}]} and zero
## around the image bands @code{2*k/@var{l} +/- @var{alpha}/@var{l}}.
##
## In polynomial mode (@code{intfilt (@var{l}, @var{n}, "Lagrange")}),
## @var{b} performs @var{n}-th order Lagrange polynomial interpolation.
##
## Example:
## @example
## b = intfilt (4, 2, 0.5);
## @end example
##
## @seealso{interp, upfirdn, firls}
## @end deftypefn

function b = intfilt (l, p, arg3)

  if (nargin != 3)
    print_usage ();
  endif

  if (! isscalar (l) || ! isreal (l) || l < 1 || l != fix (l))
    error ("intfilt: L must be a positive integer");
  endif
  if (! isscalar (p) || ! isreal (p) || p < 1 || p != fix (p))
    error ("intfilt: P/N must be a positive integer");
  endif

  if (ischar (arg3))
    if (! strcmpi (arg3, "lagrange"))
      error ("intfilt: unknown method '%s'", arg3);
    endif
    n = p;
    if (l == 1)
      b = 1;
      return;
    endif
    ## Lagrange polynomial interpolation filter.
    if (mod (n, 2) == 1)
      len = l * (n + 1) - 1;
    else
      len = l * (n + 1);
    endif
    b = zeros (1, len);
    ## Evaluate Lagrange basis polynomials L_k(u) at fractional offsets u = m/l.
    k_grid = 0:n;
    center = floor (n / 2);
    for m = 0:(l - 1)
      u = m / l + center;
      for k = 0:n
        Lk = 1;
        for j = 0:n
          if (j != k)
            Lk *= (u - j) / (k - j);
          endif
        endfor
        idx = (n - k) * l + m;
        if (idx >= 1 && idx <= len)
          b(idx) = Lk;
        endif
      endfor
    endfor
  else
    alpha = arg3;
    if (! isscalar (alpha) || ! isreal (alpha) || alpha <= 0 || alpha >= 1)
      error ("intfilt: ALPHA must be a real scalar in (0, 1)");
    endif
    if (l == 1)
      b = 1;
      return;
    endif
    ord = 2 * l * p - 2;
    freq = [0, alpha / l];
    amp = [l, l];
    k_max = floor (l / 2);
    for k = 1:k_max
      f_lo = (2 * k - alpha) / l;
      f_hi = min (1, (2 * k + alpha) / l);
      if (f_lo < 1)
        freq = [freq, f_lo, f_hi];
        amp = [amp, 0, 0];
      endif
    endfor
    b = firls (ord, freq, amp);
  endif

endfunction

%!demo
%! b = intfilt (4, 2, 0.5);
%! freqz (b, 1);

%!error intfilt ()
%!error intfilt (4, 2)
%!error intfilt (0, 2, 0.5)
%!error intfilt (4, 2, 1.5)
%!error intfilt (4, 2, "unknown")

%!test
%! ## Bandlimited interpolation filter preserves DC gain L.
%! b = intfilt (4, 2, 0.5);
%! assert (length (b), 2 * 4 * 2 - 1);
%! assert (sum (b), 4, 0.05);
%! assert (b, fliplr (b), 1e-10);

%!test
%! ## Odd upsampling factor l = 7 matches MATLAB.
%! b = intfilt (7, 2, 0.5);
%! assert (length (b), 27);
%! assert (b(1:7), [-0.0347 -0.0653 -0.0868 -0.0948 -0.0850 -0.0542 0], 1e-4);
%! b = intfilt (4, 1, "Lagrange");
%! assert (b, [0.25 0.5 0.75 1 0.75 0.5 0.25], 1e-12);
