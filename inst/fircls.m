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
## @deftypefn  {Function File} {@var{b} =} fircls (@var{n}, @var{f}, @var{amp}, @var{up}, @var{lo})
## @deftypefnx {Function File} {@var{b} =} fircls (@var{n}, @var{f}, @var{amp}, @var{up}, @var{lo}, @var{display})
##
## Design a linear-phase symmetric FIR filter of order @var{n} using
## Constrained Least-Squares (CLS) optimization.
##
## @var{f} is a vector of increasing normalized frequency band edges starting
## at 0 and ending at 1 (where 1 corresponds to the Nyquist frequency).
## @var{amp} is a vector of desired piecewise-constant amplitudes for each band
## (length @code{length (@var{f}) - 1}), and @var{up} and @var{lo} specify the
## upper and lower amplitude bounds for each band.
##
## Optional @var{display} (@qcode{"none"}, @qcode{"plot"}, @qcode{"trace"},
## @qcode{"iter"}, or @qcode{"both"}) controls plotting and textual error
## display of the resulting frequency response.
##
## Example:
## @example
## b = fircls (60, [0 0.4 1], [1 0], [1.02 0.01], [0.98 -0.01]);
## @end example
##
## @seealso{firls, firpm, fir1}
## @end deftypefn

function b = fircls (n, f, amp, up, lo, display_opt = "none")

  if (nargin < 5 || nargin > 6)
    print_usage ();
  endif

  if (! isscalar (n) || ! isreal (n) || n < 1 || n != fix (n))
    error ("fircls: N must be a positive integer");
  endif

  if (! isnumeric (f) || ! isreal (f) || ! isvector (f) || numel (f) < 2 ...
      || f(1) != 0 || f(end) != 1 || any (diff (f) <= 0))
    error ("fircls: F must be strictly increasing from 0 to 1");
  endif

  nbands = numel (f) - 1;
  if (numel (amp) != nbands || numel (up) != nbands || numel (lo) != nbands)
    error ("fircls: AMP, UP, and LO must have length length (F) - 1");
  endif

  if (any (lo > up))
    error ("fircls: LO must not exceed UP");
  endif

  if (! ischar (display_opt))
    error ("fircls: DISPLAY must be a string");
  endif

  ## Type 2 (odd order) filters have a forced zero at Nyquist (w = pi).
  if (mod (n, 2) == 1 && amp(end) != 0)
    warning ("fircls: odd order N incremented by 1 for non-zero Nyquist response");
    n += 1;
  endif

  L = n + 1;
  M = max (512, 16 * n);
  w = linspace (0, pi, M)';
  wf = f * pi;

  ## Construct desired response and bound vectors across bands.
  d = zeros (M, 1);
  u = zeros (M, 1);
  l = zeros (M, 1);
  for k = 1:nbands
    if (k == nbands)
      in_band = (w >= wf(k) & w <= wf(k + 1));
    else
      in_band = (w >= wf(k) & w < wf(k + 1));
    endif
    d(in_band) = amp(k);
    u(in_band) = up(k);
    l(in_band) = lo(k);
  endfor

  ## Exclude narrow transition margin around internal band-edge discontinuities.
  keep = true (M, 1);
  margin = 2 * pi / max (n, 4);
  for k = 2:nbands
    if (amp(k) != amp(k - 1))
      keep &= (abs (w - wf(k)) > margin);
    endif
  endfor

  ## Cosine basis for symmetric linear-phase FIR:
  ##   Type 1 (even n): A(w) = sum_{k=0}^{n/2} c_k cos(k*w)
  ##   Type 2 (odd  n): A(w) = sum_{k=0}^{(n-1)/2} c_k cos((k + 0.5)*w)
  if (mod (n, 2) == 0)
    K = n / 2;
    Phi = cos (w * (0:K));
  else
    K = (n - 1) / 2;
    Phi = cos (w * ((0:K) + 0.5));
  endif

  H = (Phi' * Phi) / M;
  q = -(Phi' * d) / M;
  c0 = H \ (-q);

  A0 = Phi(keep, :) * c0;
  if (all (A0 >= l(keep) - 1e-12) && all (A0 <= u(keep) + 1e-12))
    c = c0;
    qp_iter = 0;
  else
    [c, ~, info] = qp (c0, H, q, [], [], [], [], l(keep), Phi(keep, :), u(keep));
    if (info.info == 6)
      error ("fircls: constraints are infeasible for filter order N = %d", n);
    endif
    qp_iter = info.solveiter;
  endif

  if (any (strcmpi (display_opt, {"trace", "iter", "both"})))
    A_res = Phi(keep, :) * c;
    err_uncon = max (abs (A0 - d(keep)));
    err_con = max (abs (A_res - d(keep)));
    l2_err = sqrt (mean ((A_res - d(keep)) .^ 2));
    printf ("fircls: order=%d, qp_iter=%d, unconstrained_max_err=%.6g, constrained_max_err=%.6g, L2_err=%.6g\n", ...
            n, qp_iter, err_uncon, err_con, l2_err);
  endif

  ## Recover impulse response b from cosine coefficients c.
  if (mod (n, 2) == 0)
    half = flipud (c(2:end)) / 2;
    b = [half; c(1); flipud(half)].';
  else
    half = flipud (c) / 2;
    b = [half; flipud(half)].';
  endif

  if (any (strcmpi (display_opt, {"plot", "both"})))
    A = Phi * c;
    plot (w / pi, A, "b");
    hold ("on");
    plot (w(keep) / pi, u(keep), "r--", w(keep) / pi, l(keep), "r--");
    hold ("off");
    xlabel ("Normalized Frequency (\\times\\pi rad/sample)");
    ylabel ("Amplitude");
    title ("Constrained Least-Squares FIR Filter");
    grid ("on");
  endif

endfunction

%!demo
%! b = fircls (60, [0 0.4 1], [1 0], [1.02 0.01], [0.98 -0.01], "plot");

## Test input validation
%!error fircls ()
%!error fircls (10, [0 0.5 1], [1 0], [1 0.1])
%!error fircls (0, [0 0.5 1], [1 0], [1.1 0.1], [0.9 -0.1])
%!error fircls (10, [0.1 0.5 1], [1 0], [1.1 0.1], [0.9 -0.1])
%!error fircls (10, [0 0.5 0.9], [1 0], [1.1 0.1], [0.9 -0.1])
%!error fircls (10, [0 0.5 1], [1 0], [0.9 0.1], [1.1 -0.1])

%!test
%! ## Lowpass filter satisfies passband and stopband bounds.
%! n = 60;
%! b = fircls (n, [0 0.4 1], [1 0], [1.02 0.01], [0.98 -0.01]);
%! assert (length (b), n + 1);
%! assert (b, fliplr (b), 1e-12);
%! [h, w] = freqz (b, 1, 512);
%! mag = abs (h);
%! pb = (w <= 0.36 * pi);
%! sb = (w >= 0.44 * pi);
%! assert (all (mag(pb) >= 0.98 - 1e-4 & mag(pb) <= 1.02 + 1e-4));
%! assert (all (mag(sb) <= 0.01 + 1e-4));

%!test
%! ## Odd-order lowpass filter (Type 2).
%! n = 51;
%! b = fircls (n, [0 0.4 1], [1 0], [1.03 0.02], [0.97 -0.02]);
%! assert (length (b), n + 1);
%! assert (b, fliplr (b), 1e-12);

%!test
%! ## Bandpass filter.
%! n = 80;
%! b = fircls (n, [0 0.25 0.55 1], [0 1 0], [0.02 1.03 0.02], [-0.02 0.97 -0.02]);
%! assert (length (b), n + 1);
%! [h, w] = freqz (b, 1, 512);
%! mag = abs (h);
%! bp = (w >= 0.28 * pi & w <= 0.52 * pi);
%! assert (all (mag(bp) >= 0.97 - 1e-4 & mag(bp) <= 1.03 + 1e-4));
