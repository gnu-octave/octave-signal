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
## @deftypefn  {Function File} {@var{S} =} peig (@var{x}, @var{p})
## @deftypefnx {Function File} {[@var{S}, @var{w}] =} peig (@var{x}, @var{p}, @var{nfft})
## @deftypefnx {Function File} {[@var{S}, @var{f}] =} peig (@var{x}, @var{p}, @var{nfft}, @var{fs})
## @deftypefnx {Function File} {[@dots{}] =} peig (@dots{}, @var{range})
## @deftypefnx {Function File} {} peig (@dots{})
##
## Estimate the pseudospectrum @var{S} of signal @var{x} using the
## eigenvector (EV) subspace method with signal subspace dimension @var{p}.
##
## Unlike @code{pmusic}, each noise-subspace eigenvector is weighted by the
## inverse of its corresponding eigenvalue.  @var{nfft} defaults to @code{256}.
##
## With no output arguments, the pseudospectrum is plotted in dB.
##
## Example:
## @example
## fs = 1000;
## t = (0:127)' / fs;
## x = cos (2 * pi * 150 * t) + 0.05 * randn (size (t));
## [S, f] = peig (x, 2, 512, fs);
## @end example
##
## @seealso{rooteig, pmusic, rootmusic, corrmtx}
## @end deftypefn

function [S_out, w_out] = peig (x, p, varargin)

  if (nargin < 2 || nargin > 5)
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("peig: X must be a non-empty numeric vector or matrix");
  endif
  if (! isscalar (p) || ! isreal (p) || p < 1 || p != fix (p))
    error ("peig: P must be a positive integer");
  endif

  nfft = 256;
  fs = [];
  range = "";
  num_args = {};

  for k = 1:numel (varargin)
    arg = varargin{k};
    if (ischar (arg))
      range = lower (arg);
    else
      num_args{end + 1} = arg;
    endif
  endfor

  if (numel (num_args) >= 1 && ! isempty (num_args{1}))
    nfft = num_args{1};
  endif
  if (numel (num_args) >= 2 && ! isempty (num_args{2}))
    fs = num_args{2};
    if (! isscalar (fs) || ! isreal (fs) || fs <= 0)
      error ("peig: FS must be a positive real scalar");
    endif
  endif

  if (isempty (range))
    if (isreal (x))
      range = "onesided";
    else
      range = "twosided";
    endif
  elseif (strcmp (range, "half"))
    range = "onesided";
  elseif (strcmp (range, "whole"))
    range = "twosided";
  elseif (! any (strcmp (range, {"onesided", "twosided"})))
    error ("peig: invalid RANGE '%s'", range);
  endif

  if (isvector (x))
    x = x(:);
    N = length (x);
    m = max (p + 2, min (floor (N / 2), 2 * p + 4));
    if (m >= N)
      error ("peig: signal too short for subspace order P");
    endif
    X = corrmtx (x, m - 1, "modified");
    R = X' * X;
  else
    R = x' * x;
    m = rows (R);
    if (p >= m)
      error ("peig: P must be less than matrix order");
    endif
  endif

  [V, D] = eig (R);
  [d_sorted, ord] = sort (real (diag (D)), "descend");
  Vn = V(:, ord((p + 1):end));
  d_noise = max (d_sorted((p + 1):end), eps);
  weights = 1 ./ d_noise(:);

  V_fft2 = abs (fft (Vn, nfft, 1)) .^ 2;
  denom = V_fft2 * weights;
  S_full = 1 ./ max (denom, eps);

  if (strcmp (range, "onesided"))
    if (mod (nfft, 2) == 0)
      n_keep = nfft / 2 + 1;
    else
      n_keep = (nfft + 1) / 2;
    endif
    S = S_full(1:n_keep);
  else
    n_keep = nfft;
    S = S_full;
  endif

  if (isempty (fs))
    w_vec = 2 * pi * (0:(n_keep - 1))' / nfft;
  else
    w_vec = fs * (0:(n_keep - 1))' / nfft;
  endif

  if (nargout == 0)
    plot (w_vec, 10 * log10 (S));
    if (isempty (fs))
      xlabel ("Normalized Frequency (rad/sample)");
    else
      xlabel ("Frequency (Hz)");
    endif
    ylabel ("Pseudospectrum (dB)");
    title ("Eigenvector (EV) Pseudospectrum");
    grid ("on");
  else
    S_out = S;
    w_out = w_vec;
  endif

endfunction

%!demo
%! fs = 1000;
%! t = (0:127)' / fs;
%! x = cos (2 * pi * 150 * t) + 0.05 * randn (size (t));
%! peig (x, 2, 512, fs);

%!error peig ()
%!error peig (1:10)
%!error peig (1:10, 0)
%!error peig (1:10, 2, 64, -1)

%!test
%! fs = 1000;
%! t = (0:127)' / fs;
%! x = cos (2 * pi * 150 * t) + 0.01 * randn (size (t));
%! [S, f] = peig (x, 2, 512, fs);
%! [~, idx] = max (S);
%! assert (f(idx), 150, 3);
