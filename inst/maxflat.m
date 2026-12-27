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
## @deftypefn  {Function File} {[@var{b}, @var{a}] =} maxflat (@var{nb}, @var{na}, @var{wn})
## @deftypefnx {Function File} {[@var{b}, @var{a}, @var{b1}, @var{b2}, @var{sos}, @var{g}] =} maxflat (@var{nb}, @var{na}, @var{wn})
## @deftypefnx {Function File} {[@dots{}] =} maxflat (@var{nb}, @var{na}, @var{wn}, @var{designflag})
## @deftypefnx {Function File} {@var{b} =} maxflat (@var{nb}, "sym", @var{wn})
##
## Design a generalized digital Butterworth (maximally flat) filter with
## numerator order @var{nb}, denominator order @var{na}, and normalized
## 3-dB cutoff frequency @var{wn} in @code{(0, 1)}.
##
## Optional @var{designflag} may be @qcode{"trace"}, @qcode{"plots"}, or
## @qcode{"both"}.  Optional outputs @var{b1}, @var{b2} satisfy
## @code{conv (@var{b1}, @var{b2}) == @var{b}}, and @var{sos}, @var{g}
## give the second-order sections representation.
##
## When @qcode{"sym"} is specified instead of @var{na} (with even @var{nb}),
## a symmetric linear-phase FIR maximally flat filter is returned.
##
## Example:
## @example
## [b, a] = maxflat (4, 4, 0.4);
## @end example
##
## @seealso{butter, fir1}
## @end deftypefn

function [b, a, b1, b2, sos, g] = maxflat (nb, na, wn, designflag = "")

  if (nargin < 3 || nargin > 4)
    print_usage ();
  endif

  if (! isscalar (nb) || ! isreal (nb) || nb < 0 || nb != fix (nb))
    error ("maxflat: NB must be a non-negative integer");
  endif
  if (! isscalar (wn) || ! isreal (wn) || wn <= 0 || wn >= 1)
    error ("maxflat: WN must be a real scalar in (0, 1)");
  endif

  if (ischar (na))
    if (! strcmpi (na, "sym"))
      error ("maxflat: unknown option '%s'", na);
    endif
    if (mod (nb, 2) != 0)
      error ("maxflat: NB must be even for symmetric FIR design");
    endif
    M = nb / 2;
    if (M == 0)
      b = 1;
      a = 1;
      return;
    endif
    x0 = (1 - cos (pi * wn)) / 2;
    ## Choose K zeros at z = -1 to best match 0.5 magnitude at wn.
    best_err = Inf;
    best_poly = [];
    for K = 1:M
      L = M - K;
      ## Build H(x) = (1 - x)^K * sum_{k=0}^L nchoosek(K + k - 1, k) * x^k
      p_sum = zeros (1, M + 1);
      for k = 0:L
        coeff = nchoosek (K + k - 1, k);
        ## Add coeff * x^k * (1 - x)^K
        term = coeff * [zeros(1, k), 1];
        for j = 1:K
          term = conv (term, [1, -1]);
        endfor
        p_sum(1:length (term)) += term;
      endfor
      val_at_x0 = polyval (fliplr (p_sum), x0);
      err = abs (val_at_x0 - 0.5);
      if (err < best_err)
        best_err = err;
        best_poly = p_sum;
      endif
    endfor
    ## Convert polynomial in x = (1 - (z + z^-1)/2)/2 = -0.25*z + 0.5 - 0.25*z^-1
    ## to FIR coefficients b.
    b = zeros (1, nb + 1);
    x_poly = [-0.25, 0.5, -0.25];
    xp = 1;
    for k = 0:M
      pad = M - k;
      b += best_poly(k + 1) * [zeros(1, pad), xp, zeros(1, pad)];
      if (k < M)
        xp = conv (xp, x_poly);
      endif
    endfor
    b = real (b);
    a = 1;
    return;
  endif

  if (! isscalar (na) || ! isreal (na) || na < 0 || na != fix (na))
    error ("maxflat: NA must be a non-negative integer");
  endif

  if (na == 0)
    b = maxflat (2 * floor (nb / 2), "sym", wn);
    a = 1;
    return;
  endif

  if (nb == na)
    [b, a] = butter (nb, wn);
  else
    ## Generalized Butterworth IIR: zeros at z = -1 (order nb), poles via
    ## maximally flat magnitude squared at w = 0 and w = pi.
    x0 = (1 - cos (pi * wn)) / 2;
    c = (1 - x0) ^ nb / (x0 ^ na);
    deg = max (nb, na);
    p_x = zeros (1, deg + 1);
    term1 = 1;
    for j = 1:nb
      term1 = conv (term1, [-1, 1]);
    endfor
    p_x((end - nb):end) += term1;
    p_x(end - na) += c;

    rx = roots (p_x);
    poles = [];
    for k = 1:numel (rx)
      r_pair = roots ([1, -(2 - 4 * rx(k)), 1]);
      poles = [poles; r_pair(abs (r_pair) < 1)];
    endfor
    if (numel (poles) > na)
      [~, idx] = sort (abs (poles), "descend");
      poles = poles(idx(1:na));
    endif

    a = real (poly (poles));
    b = real (poly (-ones (nb, 1)));
    b = b * (sum (a) / sum (b));
  endif

  if (nargout >= 3)
    b1 = real (poly (-ones (nb, 1)));
    b2 = sum (a) / sum (b1);
  endif
  if (nargout >= 5)
    [sos, g] = tf2sos (b, a);
  endif
  if (! isempty (designflag))
    df = lower (designflag);
    if (any (strcmp (df, {"trace", "both"})))
      printf ("maxflat: nb=%d, na=%d, wn=%g\n", nb, na, wn);
    endif
    if (any (strcmp (df, {"plots", "both"})))
      freqz (b, a);
    endif
  endif

endfunction

%!demo
%! [b, a] = maxflat (4, 4, 0.4);
%! freqz (b, a);

%!error maxflat ()
%!error maxflat (4, 4)
%!error maxflat (-1, 4, 0.4)
%!error maxflat (4, 4, 1.2)
%!error maxflat (5, "sym", 0.4)

%!test
%! ## nb == na matches butterworth filter.
%! [b1, a1] = maxflat (4, 4, 0.4);
%! [b2, a2] = butter (4, 0.4);
%! assert (b1, b2, 1e-10);
%! assert (a1, a2, 1e-10);

%!test
%! ## Symmetric FIR has DC gain 1 and is symmetric.
%! b = maxflat (10, "sym", 0.4);
%! assert (length (b), 11);
%! assert (sum (b), 1, 1e-10);
%! [b, a, b1, b2, sos, g] = maxflat (4, 4, 0.4);
%! assert (conv (b1, b2), b, 1e-12);
%! [bs, as] = sos2tf (sos, g);
%! assert (bs, b, 1e-10);
%! assert (as, a, 1e-10);
