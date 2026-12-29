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
## @deftypefn  {Function File} {@var{w} =} rootmusic (@var{x}, @var{p})
## @deftypefnx {Function File} {[@var{w}, @var{pow}] =} rootmusic (@var{x}, @var{p})
## @deftypefnx {Function File} {[@var{f}, @var{pow}] =} rootmusic (@var{x}, @var{p}, @var{fs})
## @deftypefnx {Function File} {[@dots{}] =} rootmusic (@var{R}, @var{p}, @dots{}, "corr")
##
## Estimate frequencies @var{w} (in rad/sample, or @var{f} in Hz when
## @var{fs} is supplied) and optional powers @var{pow} of @var{p} complex
## sinusoids (or @var{p}/2 real sinusoids) in signal @var{x} using the
## Root-MUSIC subspace algorithm.  When @qcode{"corr"} is specified, the
## first argument is treated directly as a square correlation matrix @var{R}.
##
## Example:
## @example
## fs = 1000;
## t = (0:127)' / fs;
## x = cos (2 * pi * 150 * t) + 0.01 * randn (size (t));
## [f, pow] = rootmusic (x, 2, fs);
## @end example
##
## @seealso{pmusic, corrmtx, pcov}
## @end deftypefn

function [w_out, pow] = rootmusic (x, p, varargin)

  if (nargin < 2 || nargin > 4)
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("rootmusic: X must be a non-empty numeric vector or matrix");
  endif
  if (! isscalar (p) || ! isreal (p) || p < 1 || p != fix (p))
    error ("rootmusic: P must be a positive integer");
  endif

  fs = [];
  is_corr = false;
  for k = 1:numel (varargin)
    arg = varargin{k};
    if (ischar (arg))
      if (strcmpi (arg, "corr"))
        is_corr = true;
      else
        error ("rootmusic: unknown option '%s'", arg);
      endif
    else
      fs = arg;
    endif
  endfor

  if (! isempty (fs) && (! isscalar (fs) || ! isreal (fs) || fs <= 0))
    error ("rootmusic: FS must be a positive real scalar");
  endif

  if (is_corr)
    if (! ismatrix (x) || rows (x) != columns (x))
      error ("rootmusic: correlation matrix R must be square");
    endif
    R = x;
    m = rows (R);
  elseif (isvector (x))
    x = x(:);
    N = length (x);
    m = max (p + 2, min (floor (N / 2), 2 * p + 4));
    X = corrmtx (x, m - 1, "modified");
    R = X' * X;
  else
    R = x' * x;
    m = rows (R);
  endif

  [V, D] = eig (R);
  [d_sorted, ord] = sort (real (diag (D)), "descend");
  Vn = V(:, ord((p + 1):end));

  ## Form Root-MUSIC polynomial Q(z) = sum_k Vn_k(z) * conj(Vn_k(1/z)).
  Q = zeros (1, 2 * m - 1);
  for k = 1:columns (Vn)
    vk = Vn(:, k).';
    Q += conv (vk, conj (fliplr (vk)));
  endfor

  r = roots (Q);
  r_in = r(abs (r) <= 1 + 1e-6);
  [~, idx_dist] = sort (abs (abs (r_in) - 1), "ascend");
  r_sel = r_in(idx_dist(1:min (p, numel (r_in))));

  w_est = angle (r_sel);
  if (isreal (x))
    ## Order positive/negative pairs consistently, returning non-negative or sorted.
    w_est = sort (w_est);
  else
    w_est = mod (w_est, 2 * pi);
  endif

  if (nargout >= 2)
    ## Estimate sinusoidal powers from signal subspace eigenvalues.
    sigma2 = mean (d_sorted((p + 1):end));
    E_sig = exp (1i * (0:(m - 1))' * w_est.');
    S_sig = V(:, ord(1:p));
    R_sig = S_sig * diag (max (0, d_sorted(1:p) - sigma2)) * S_sig';
    ## Diagonal of pinv(E_sig) * R_sig * pinv(E_sig)'
    P_mat = pinv (E_sig) * R_sig * pinv (E_sig)';
    pow = real (diag (P_mat));
  endif

  if (isempty (fs))
    w_out = w_est;
  else
    w_out = w_est * fs / (2 * pi);
  endif

endfunction

%!demo
%! fs = 1000;
%! t = (0:127)' / fs;
%! x = cos (2 * pi * 150 * t) + 0.01 * randn (size (t));
%! [f, pow] = rootmusic (x, 2, fs)

%!error rootmusic ()
%!error rootmusic (1:10)
%!error rootmusic (1:10, 0)
%!error rootmusic (1:10, 2, -1)

%!test
%! fs = 1000;
%! t = (0:127)' / fs;
%! x = 2 * cos (2 * pi * 150 * t);
%! [f, pow] = rootmusic (x, 2, fs);
%! assert (sort (abs (f)), [150; 150], 0.5);
%! assert (sum (pow), 2, 0.2);

%!test
%! ## Correlation matrix ("corr") form.
%! fs = 1000;
%! t = (0:127)' / fs;
%! x = 2 * cos (2 * pi * 150 * t);
%! X = corrmtx (x, 10, "modified");
%! f = rootmusic (X' * X, 2, fs, "corr");
%! assert (sort (abs (f)), [150; 150], 0.5);
