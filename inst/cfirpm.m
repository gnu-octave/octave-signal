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
## @deftypefn  {Function File} {@var{b} =} cfirpm (@var{n}, @var{f}, @var{a})
## @deftypefnx {Function File} {@var{b} =} cfirpm (@var{n}, @var{f}, @var{a}, @var{w})
## @deftypefnx {Function File} {@var{b} =} cfirpm (@var{n}, @var{f}, @var{a}, @var{w}, @var{sym})
## @deftypefnx {Function File} {[@var{b}, @var{delta}, @var{opt}] =} cfirpm (@dots{})
##
## Design a complex or nonlinear-phase equiripple FIR filter of order @var{n}
## using Chebyshev minimax approximation (Lawson's iterative reweighted
## least-squares algorithm).
##
## @var{f} is a vector of increasing normalized frequency band edges in
## @code{[-1, 1]} (or @code{[0, 1]}), @var{a} specifies the desired complex
## or real frequency response at the band edges, and @var{w} specifies
## positive band weights (default ones).
##
## Optional @var{sym} may be @qcode{"real"} (conjugate-symmetric spectrum,
## real coefficients) or @qcode{"complex"} / @qcode{"none"} (default when
## @var{f} includes negative frequencies or @var{a} is non-conjugate-symmetric).
##
## Example:
## @example
## b = cfirpm (30, [-1 -0.5 -0.4 0.4 0.5 1], [0 0 1 1 0 0]);
## @end example
##
## @seealso{firpm, firgr, firls}
## @end deftypefn

function [b, delta, opt] = cfirpm (n, f, a, w = [], sym = "")

  if (nargin < 3 || nargin > 5)
    print_usage ();
  endif

  if (! isscalar (n) || ! isreal (n) || n < 0 || n != fix (n))
    error ("cfirpm: N must be a non-negative integer");
  endif
  if (! isnumeric (f) || ! isreal (f) || ! isvector (f) || numel (f) < 2 ...
      || mod (numel (f), 2) != 0 || any (f < -1) || any (f > 1) || any (diff (f) < 0))
    error ("cfirpm: F must be a non-decreasing even-length vector in [-1, 1]");
  endif
  if (! isnumeric (a) || numel (a) != numel (f))
    error ("cfirpm: A must match the length of F");
  endif

  if (ischar (w))
    sym = w;
    w = [];
  endif

  nbands = numel (f) / 2;
  if (isempty (w))
    w = ones (1, nbands);
  elseif (! isnumeric (w) || ! isreal (w) || numel (w) != nbands || any (w <= 0))
    error ("cfirpm: W must be a positive real vector of length length(F)/2");
  endif

  if (isempty (sym))
    if (all (f >= 0) && isreal (a))
      sym = "real";
    else
      sym = "complex";
    endif
  elseif (! ischar (sym))
    error ("cfirpm: SYM must be a string");
  else
    sym = lower (sym);
  endif

  ## Fast path: standard real linear-phase filter on [0, 1].
  if (strcmp (sym, "real") && all (f >= 0) && isreal (a))
    [b, err_pm] = firpm (n, f, a, w);
    delta = err_pm;
    opt = struct ("fgrid", [], "des", [], "wt", [], "H", [], "error", []);
    return;
  endif

  ## Build dense frequency grid across [-1, 1] bands.
  L = n + 1;
  n_grid_total = max (256, 16 * L);
  fgrid = [];
  des = [];
  wt = [];

  total_bw = sum (f(2:2:end) - f(1:2:end));
  for k = 1:nbands
    f1 = f(2 * k - 1);
    f2 = f(2 * k);
    a1 = a(2 * k - 1);
    a2 = a(2 * k);
    n_pts = max (16, round (n_grid_total * (f2 - f1) / max (total_bw, eps)));
    fg = linspace (f1, f2, n_pts)';
    if (f2 > f1)
      dg = a1 + (a2 - a1) * (fg - f1) / (f2 - f1);
    else
      dg = a1 * ones (size (fg));
    endif
    fgrid = [fgrid; fg];
    des = [des; dg];
    wt = [wt; w(k) * ones(n_pts, 1)];
  endfor

  ## If real coefficients requested on [0, 1], mirror negative frequencies.
  if (strcmp (sym, "real") && all (f >= 0))
    pos_mask = (fgrid > 0 & fgrid < 1);
    fgrid = [fgrid; -fgrid(pos_mask)];
    des = [des; conj(des(pos_mask))];
    wt = [wt; wt(pos_mask)];
  endif

  omega = pi * fgrid;
  E = exp (-1i * omega * (0:n));
  des_target = des .* exp (-1i * omega * (n / 2));

  ## Lawson's IRLS algorithm for complex Chebyshev approximation.
  p_wt = wt .^ 2;
  b_col = zeros (L, 1);
  for iter = 1:35
    W_sqrt = sqrt (p_wt);
    Ew = E .* W_sqrt;
    dw = des_target .* W_sqrt;
    b_col = Ew \ dw;
    err = abs (E * b_col - des_target) .* wt;
    p_wt = p_wt .* (err + 1e-12);
    p_wt = p_wt / mean (p_wt);
  endfor

  if (strcmp (sym, "real"))
    b = real (b_col.');
  else
    b = b_col.';
  endif

  H = E * b.';
  err_vec = abs (H - des_target) .* wt;
  delta = max (err_vec);

  if (nargout >= 3)
    opt = struct ("fgrid", fgrid, "des", des, "wt", wt, "H", H, "error", err_vec);
  endif

endfunction

%!demo
%! b = cfirpm (30, [-1 -0.5 -0.4 0.4 0.5 1], [0 0 1 1 0 0]);
%! freqz (b, 1, 512, "whole");

%!error cfirpm ()
%!error cfirpm (10, [0 0.5])
%!error cfirpm (-1, [0 0.5 0.6 1], [1 1 0 0])
%!error cfirpm (10, [0 0.5 0.6], [1 1 0])

%!test
%! ## Real lowpass matches firpm.
%! b1 = cfirpm (20, [0 0.3 0.4 1], [1 1 0 0]);
%! b2 = firpm (20, [0 0.3 0.4 1], [1 1 0 0]);
%! assert (b1, b2, 1e-10);

%!test
%! ## Asymmetric complex bandpass passes positive frequencies and rejects negative.
%! b = cfirpm (30, [-1 -0.1 0.1 0.5 0.6 1], [0 0 1 1 0 0]);
%! assert (length (b), 31);
%! [h, w] = freqz (b, 1, 512, "whole");
%! f = w / pi;
%! f(f > 1) -= 2;
%! pb = (f >= 0.15 & f <= 0.45);
%! sb = (f <= -0.15 & f >= -0.95);
%! assert (mean (abs (h(pb))), 1, 0.08);
%! assert (max (abs (h(sb))) < 0.15);
