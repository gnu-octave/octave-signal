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
## @deftypefn {Function File} {[@var{b}, @var{a}] =} yulewalk (@var{n}, @var{f}, @var{m})
##
## Design a recursive IIR digital filter of order @var{n} whose magnitude
## frequency response approximates the piecewise-linear specification
## (@var{f}, @var{m}), where @var{f} is a vector of normalized frequencies
## in @code{[0, 1]} and @var{m} is the vector of desired magnitudes.
##
## Example:
## @example
## f = [0 0.3 0.4 1];
## m = [1 1 0 0];
## [b, a] = yulewalk (6, f, m);
## @end example
##
## @seealso{butter, cheby1, fir2, prony}
## @end deftypefn

function [b, a] = yulewalk (n, f, m)

  if (nargin != 3)
    print_usage ();
  endif

  if (! isscalar (n) || ! isreal (n) || n < 1 || n != fix (n))
    error ("yulewalk: N must be a positive integer");
  endif
  if (! isnumeric (f) || ! isreal (f) || ! isvector (f) || numel (f) < 2 ...
      || f(1) != 0 || f(end) != 1 || any (diff (f) < 0))
    error ("yulewalk: F must be non-decreasing from 0 to 1");
  endif
  if (! isnumeric (m) || ! isreal (m) || numel (m) != numel (f) || any (m < 0))
    error ("yulewalk: M must be a non-negative real vector matching F");
  endif

  if (all (m == 0))
    b = zeros (1, n + 1);
    a = [1, zeros(1, n)];
    return;
  endif

  ## Evaluate desired power spectrum |D(w)|^2 on dense uniform grid.
  nfft = 512;
  w_half = linspace (0, 1, nfft / 2 + 1)';
  ## Handle duplicate frequency points in f via small perturbation.
  f_u = f(:);
  for k = 2:numel (f_u)
    if (f_u(k) <= f_u(k - 1))
      f_u(k) = f_u(k - 1) + 1e-12;
    endif
  endfor
  f_u(end) = 1;

  mag_half = interp1 (f_u, m(:), w_half, "linear");
  mag_full = [mag_half; flipud(mag_half(2:(end - 1)))];
  psd_full = mag_full .^ 2;
  r = real (ifft (psd_full));

  ## Solve overdetermined modified Yule-Walker equations for denominator a.
  K = min (2 * n, floor (nfft / 4));
  if (n == 1)
    a = [1, -r(3) / r(2)];
  else
    col = r((n + 1):(n + K));
    row = flipud (r(2:(n + 1)));
    R_mat = toeplitz (col, row);
    rhs = -r((n + 2):(n + K + 1));
    a_tail = R_mat \ rhs;
    a = [1; a_tail].';
  endif
  a = polystab (a);

  ## Friedlander-Porat numerator estimation:
  ## S(z) = R^+(z) + R^+(1/z), C(z) = [A(z) R^+(z)]_{0..n}
  ## B(z) B(1/z) = C(z) A(1/z) + A(z) C(1/z)
  r_plus = [0.5 * r(1); r(2:(n + 1))];
  c_poly = conv (a, r_plus.');
  c_poly = c_poly(1:(n + 1));
  P = conv (c_poly, fliplr (a)) + conv (a, fliplr (c_poly));
  P_pad = circshift ([P(:); zeros(nfft - 2 * n - 1, 1)], -n);
  P_spec = real (fft (P_pad));
  if (min (P_spec) >= -1e-4 * max (P_spec))
    rp = roots (P);
    r_strict = rp(abs (rp) < 1 - 1e-5);
    r_uc = rp(abs (abs (rp) - 1) <= 1e-5);
    m_uc = n - numel (r_strict);
    r_uc_pos = r_uc(imag (r_uc) > 1e-7);
    [~, idx] = sort (angle (r_uc_pos));
    r_uc_pos = r_uc_pos(idx);
    r_uc_real = sort (real (r_uc(abs (imag (r_uc)) <= 1e-7)));

    n_pairs = min (floor (m_uc / 2), ceil (numel (r_uc_pos) / 2));
    r_uc_pos_keep = r_uc_pos(1:2:(2 * n_pairs - 1));
    n_real_need = m_uc - 2 * numel (r_uc_pos_keep);
    r_uc_real_keep = r_uc_real(1:2:min (end, 2 * n_real_need));
    r_in = [r_strict; r_uc_pos_keep; conj(r_uc_pos_keep); r_uc_real_keep(:)];

    b = real (poly (r_in));
    if (numel (b) < n + 1)
      b = [b, zeros(1, n + 1 - numel (b))];
    endif
    b = b * sqrt (max (0, P(n + 1)) / sum (b .^ 2));
  else
    ## Fall back to Steiglitz-McBride on the minimum-phase impulse response
    ## when P(e^{jw}) dips negative.
    log_mag = log (max (mag_full, 1e-6));
    cm = real (ifft (log_mag));
    cm_min = [cm(1); 2 * cm(2:(nfft / 2)); cm(nfft / 2 + 1); ...
              zeros(nfft / 2 - 1, 1)];
    h_des = real (ifft (exp (fft (cm_min))))(1:(nfft / 2));
    [b, a] = stmcb (h_des, n, n, 20);
    a = polystab (a);
  endif

endfunction

%!demo
%! f = [0 0.3 0.4 1];
%! m = [1 1 0 0];
%! [b, a] = yulewalk (6, f, m);
%! freqz (b, a);

%!error yulewalk ()
%!error yulewalk (4, [0 1])
%!error yulewalk (0, [0 1], [1 0])
%!error yulewalk (4, [0.1 1], [1 0])

%!test
%! ## Lowpass filter approximates passband ~1 and stopband ~0.
%! [b, a] = yulewalk (6, [0 0.3 0.4 1], [1 1 0 0]);
%! assert (length (b), 7);
%! assert (length (a), 7);
%! assert (all (abs (roots (a)) < 1));
%! [h, w] = freqz (b, a, 256);
%! assert (mean (abs (h(w <= 0.25 * pi))), 1, 0.1);
%! assert (max (abs (h(w >= 0.45 * pi))) < 0.15);

%!test
%! ## Sharp cutoff lowpass (no resonant spike at cutoff).
%! [b, a] = yulewalk (8, [0 0.6 0.6 1], [1 1 0 0]);
%! assert (length (b), 9);
%! assert (length (a), 9);
%! assert (all (abs (roots (a)) < 1));
%! [h, w] = freqz (b, a, 512);
%! assert (max (20 * log10 (abs (h) + eps)) < 1);
%! assert (mean (abs (h(w <= 0.55 * pi))), 1, 0.1);
%! assert (max (abs (h(w >= 0.70 * pi))) < 0.05);
