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
  psd_full = [mag_half .^ 2; flipud(mag_half(2:(end - 1)) .^ 2)];
  r = real (ifft (psd_full));

  ## Solve modified Yule-Walker equations for denominator a (order n).
  ## R_mod * a(2:end) = -r(n+2 : 2*n+1)
  if (n == 1)
    a = [1, -r(3) / r(2)];
  else
    col = r((n + 1):(2 * n));
    row = flipud (r(2:(n + 1)));
    R_mat = toeplitz (col, row);
    rhs = -r((n + 2):(2 * n + 1));
    a_tail = R_mat \ rhs;
    a = [1; a_tail].';
  endif
  a = polystab (a);

  ## Compute numerator spectrum |B(w)|^2 = |D(w)|^2 * |A(w)|^2 and
  ## perform minimum-phase spectral factorization via cepstrum.
  A_fft = fft (a, nfft);
  B2_spec = psd_full .* (abs (A_fft(:)) .^ 2);
  floor_val = max (1e-12, 1e-4 * max (B2_spec));
  log_B2 = 0.5 * log (max (B2_spec, floor_val));
  cep = real (ifft (log_B2));
  ## Causal minimum-phase cepstrum window.
  cep_min = zeros (nfft, 1);
  cep_min(1) = cep(1);
  cep_min(2:(nfft / 2)) = 2 * cep(2:(nfft / 2));
  cep_min(nfft / 2 + 1) = cep(nfft / 2 + 1);
  b_full = real (ifft (exp (fft (cep_min))));
  b = b_full(1:(n + 1)).';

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
