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
## @deftypefn  {Function File} {[@var{yupper}, @var{ylower}] =} envelope (@var{x})
## @deftypefnx {Function File} {[@var{yupper}, @var{ylower}] =} envelope (@var{x}, @var{np}, @var{method})
## @deftypefnx {Function File} {} envelope (@dots{})
##
## Compute the upper and lower envelopes of signal @var{x}.
##
## If @var{x} is a matrix, @code{envelope} operates independently along each
## column.
##
## @var{method} selects the envelope computation algorithm:
## @table @asis
## @item @qcode{"analytic"} (default)
## Uses the magnitude of the analytic signal computed via @code{hilbert}.
## When @var{np} is omitted or empty, the full-length FFT-based Hilbert
## transform is used; when @var{np} is a positive integer, an @var{np}-tap
## Hilbert FIR filter is used.
## @item @qcode{"rms"}
## Computes the centered moving root-mean-square envelope over a window of
## length @var{np}.
## @item @qcode{"peak"}
## Interpolates local maxima and minima separated by at least @var{np}
## samples using cubic spline interpolation.
## @end table
##
## With no output arguments, the signal and its envelopes are plotted.
##
## Example:
## @example
## t = (0:200)' / 200;
## x = (1 + 0.5 * cos (2 * pi * 2 * t)) .* sin (2 * pi * 20 * t);
## [up, lo] = envelope (x);
## @end example
##
## @seealso{hilbert, findpeaks}
## @end deftypefn

function [yupper, ylower] = envelope (x, np = [], method = "analytic")

  if (nargin < 1 || nargin > 3)
    print_usage ();
  endif

  if (! isnumeric (x) || ! isreal (x) || isempty (x))
    error ("envelope: X must be a non-empty real numeric array");
  endif

  if (nargin == 2 && ischar (np))
    method = np;
    np = [];
  endif

  if (! ischar (method))
    error ("envelope: METHOD must be a string");
  endif
  method = lower (method);
  if (! any (strcmp (method, {"analytic", "rms", "peak"})))
    error ("envelope: unknown METHOD '%s'", method);
  endif

  if (any (strcmp (method, {"rms", "peak"})) && isempty (np))
    error ("envelope: NP must be specified for '%s' method", method);
  endif

  if (! isempty (np) && (! isscalar (np) || ! isreal (np) || np < 1 || np != fix (np)))
    error ("envelope: NP must be a positive integer");
  endif

  is_row_vec = isrow (x);
  if (is_row_vec)
    x_col = x(:);
  else
    x_col = x;
  endif

  [N, M] = size (x_col);
  up = zeros (N, M);
  lo = zeros (N, M);

  switch (method)
    case "analytic"
      if (isempty (np))
        env = abs (hilbert (x_col));
      else
        ## Odd-order Hilbert FIR filter of length np (or np + 1 if even).
        ord = np - mod (np + 1, 2);
        if (ord < 2)
          ord = 2;
        endif
        h = firpm (ord, [0.1 0.9], [1 1], "hilbert");
        delay = ord / 2;
        xh = filter (h, 1, [x_col; zeros(delay, M)]);
        xh = xh((delay + 1):end, :);
        env = hypot (x_col, xh);
      endif
      up = env;
      lo = -env;

    case "rms"
      x_mean = mean (x_col, 1);
      xc = x_col - x_mean;
      sq = xc .^ 2;
      ## Centered moving average of length np (truncated at boundaries).
      half_lo = floor ((np - 1) / 2);
      half_hi = np - 1 - half_lo;
      cs = [zeros(1, M); cumsum(sq, 1)];
      idx_lo = max (1, (1:N)' - half_lo);
      idx_hi = min (N, (1:N)' + half_hi);
      cnt = idx_hi - idx_lo + 1;
      env = sqrt ((cs(idx_hi + 1, :) - cs(idx_lo, :)) ./ cnt);
      up = x_mean + env;
      lo = x_mean - env;

    case "peak"
      t = (1:N)';
      for m = 1:M
        col = x_col(:, m);
        [~, pks_hi] = findpeaks (col, "MinPeakDistance", np);
        [~, pks_lo] = findpeaks (-col, "MinPeakDistance", np);

        idx_hi = unique ([1; pks_hi(:); N]);
        idx_lo = unique ([1; pks_lo(:); N]);

        if (numel (idx_hi) >= 2)
          up(:, m) = interp1 (idx_hi, col(idx_hi), t, "spline");
        else
          up(:, m) = col;
        endif
        if (numel (idx_lo) >= 2)
          lo(:, m) = interp1 (idx_lo, col(idx_lo), t, "spline");
        else
          lo(:, m) = col;
        endif
      endfor
  endswitch

  if (is_row_vec)
    up = up.';
    lo = lo.';
  endif

  if (nargout == 0)
    plot (x);
    hold ("on");
    plot (up, "r");
    plot (lo, "r");
    hold ("off");
    grid ("on");
  else
    yupper = up;
    ylower = lo;
  endif

endfunction

%!demo
%! t = (0:400)' / 400;
%! x = (1 + 0.5 * cos (2 * pi * 2 * t)) .* sin (2 * pi * 25 * t);
%! envelope (x);

## Test input validation
%!error envelope ()
%!error envelope (1, 1, "analytic", 1)
%!error envelope ([])
%!error envelope ([1 1i])
%!error envelope (1:10, "unknown")
%!error envelope (1:10, "rms")
%!error envelope (1:10, 0, "rms")

%!test
%! ## Analytic envelope of constant-amplitude sinusoid is ~1.
%! t = (0:255)' / 256;
%! x = cos (2 * pi * 16 * t);
%! [up, lo] = envelope (x);
%! assert (size (up), size (x));
%! assert (up(20:230), ones (211, 1), 0.05);
%! assert (lo(20:230), -ones (211, 1), 0.05);

%!test
%! ## Row vector preserves orientation.
%! x = cos (2 * pi * 8 * (0:127) / 128);
%! [up, lo] = envelope (x);
%! assert (isrow (up));
%! assert (isrow (lo));

%!test
%! ## RMS envelope of constant signal equals 0 around mean.
%! x = 3 * ones (50, 1);
%! [up, lo] = envelope (x, 5, "rms");
%! assert (up, x, 1e-12);
%! assert (lo, x, 1e-12);

%!test
%! ## Peak envelope bounds a modulated sine wave.
%! t = (0:400)' / 400;
%! env_true = 1 + 0.4 * sin (2 * pi * 1.5 * t);
%! x = env_true .* sin (2 * pi * 30 * t);
%! [up, lo] = envelope (x, 8, "peak");
%! assert (up(30:370), env_true(30:370), 0.1);
%! assert (lo(30:370), -env_true(30:370), 0.1);
