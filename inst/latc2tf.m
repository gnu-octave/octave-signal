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
## @deftypefn  {Function File} {[@var{b}, @var{a}] =} latc2tf (@var{k})
## @deftypefnx {Function File} {[@var{b}, @var{a}] =} latc2tf (@var{k}, @var{option})
## @deftypefnx {Function File} {[@var{b}, @var{a}] =} latc2tf (@var{k}, @var{v})
##
## Convert lattice or lattice-ladder filter coefficients (@var{k}, @var{v})
## to direct-form transfer function coefficients (@var{b}, @var{a}).
##
## @itemize @bullet
## @item @code{latc2tf (@var{k})} or @code{latc2tf (@var{k}, "fir")} or @code{latc2tf (@var{k}, "min")}: FIR lattice, @var{b} = @code{rc2poly (@var{k})}, @var{a} = 1.
## @item @code{latc2tf (@var{k}, "max")}: maximum-phase FIR lattice, @var{b} = @code{fliplr (conj (rc2poly (@var{k})))}, @var{a} = 1.
## @item @code{latc2tf (@var{k}, "allpole")}: all-pole IIR lattice, @var{b} = 1, @var{a} = @code{rc2poly (@var{k})}.
## @item @code{latc2tf (@var{k}, "allpass")}: allpass IIR lattice, @var{a} = @code{rc2poly (@var{k})}, @var{b} = @code{fliplr (conj (@var{a}))}.
## @item @code{latc2tf (@var{k}, @var{v})}: IIR lattice-ladder with ladder coefficients @var{v}.
## @end itemize
##
## Example:
## @example
## [b0, a0] = butter (3, 0.4);
## [k, v] = tf2latc (b0, a0);
## [b, a] = latc2tf (k, v);
## @end example
##
## @seealso{tf2latc, latcfilt, rc2poly, poly2rc}
## @end deftypefn

function [b, a] = latc2tf (k, v = [])

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  if (! isnumeric (k) || (! isempty (k) && ! isvector (k)))
    error ("latc2tf: K must be a numeric vector");
  endif

  k = k(:);
  M = length (k);

  if (nargin == 1 || isempty (v))
    b = rc2poly (k);
    a = 1;
    return;
  endif

  if (ischar (v))
    opt = lower (v);
    p = rc2poly (k);
    if (any (strcmp (opt, {"fir", "min"})))
      b = p;
      a = 1;
    elseif (strcmp (opt, "max"))
      b = fliplr (conj (p));
      a = 1;
    elseif (strcmp (opt, "allpole"))
      b = 1;
      a = p;
    elseif (strcmp (opt, "allpass"))
      a = p;
      b = fliplr (conj (a));
    else
      error ("latc2tf: unknown option '%s'", v);
    endif
    return;
  endif

  if (! isnumeric (v) || ! isvector (v))
    error ("latc2tf: V must be a numeric vector");
  endif
  v = v(:);
  if (length (v) != M + 1)
    error ("latc2tf: V must have length length (K) + 1");
  endif

  ## Build all-pole polynomials A_0 .. A_M and backward polynomials B_m = fliplr(conj(A_m)).
  a_curr = 1;
  b = zeros (1, M + 1);
  b(1) = v(1);
  for m = 1:M
    km = k(m);
    a_curr = [a_curr, 0] + km * [0, conj(fliplr (a_curr))];
    Bm = fliplr (conj (a_curr));
    b(1:(m + 1)) += v(m + 1) * Bm;
  endfor
  a = a_curr;

endfunction

%!demo
%! [b0, a0] = butter (3, 0.4);
%! [k, v] = tf2latc (b0, a0);
%! [b, a] = latc2tf (k, v)

%!error latc2tf ()
%!error latc2tf (1, 1, 1)
%!error latc2tf ([0.5 0.2], "unknown")
%!error latc2tf ([0.5 0.2], [1 2])

%!test
%! ## Round-trip with tf2latc for IIR filter.
%! [b0, a0] = butter (4, 0.4);
%! [k, v] = tf2latc (b0, a0);
%! [b, a] = latc2tf (k, v);
%! assert (b, b0, 1e-10);
%! assert (a, a0, 1e-10);

%!test
%! ## Allpass and FIR min/max lattice options.
%! k = [0.3; -0.4; 0.2];
%! [b, a] = latc2tf (k, "allpass");
%! assert (isallpass (b, a));
%! [b_min, a_min] = latc2tf (k, "min");
%! [b_max, a_max] = latc2tf (k, "max");
%! assert (a_min, 1);
%! assert (a_max, 1);
%! assert (b_max, fliplr (b_min), 1e-12);
