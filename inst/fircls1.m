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
## @deftypefn  {Function File} {@var{b} =} fircls1 (@var{n}, @var{wo}, @var{dp}, @var{ds})
## @deftypefnx {Function File} {@var{b} =} fircls1 (@var{n}, @var{wo}, @var{dp}, @var{ds}, @var{wt})
## @deftypefnx {Function File} {@var{b} =} fircls1 (@var{n}, @var{wo}, @var{dp}, @var{ds}, @var{wp}, @var{ws}, @var{k})
## @deftypefnx {Function File} {@var{b} =} fircls1 (@dots{}, "high")
## @deftypefnx {Function File} {@var{b} =} fircls1 (@dots{}, @var{display})
##
## Design a constrained least-squares linear-phase lowpass or highpass FIR
## filter of order @var{n} with normalized cutoff frequency @var{wo} in
## @code{(0, 1)}, maximum passband ripple @var{dp}, and maximum stopband
## ripple @var{ds}.
##
## Optional @var{wp}, @var{ws}, @var{k} specify weighted L2 error minimization
## over @code{[0, @var{wp}]} and @code{[@var{ws}, 1]} with passband-to-stopband
## error weighting ratio @var{k}.  Optional @qcode{"high"} designs a highpass
## filter, and @var{display} (@qcode{"none"}, @qcode{"plots"}, @qcode{"trace"},
## or @qcode{"both"}) controls textual/graphical output.
##
## Example:
## @example
## b = fircls1 (60, 0.4, 0.02, 0.01);
## @end example
##
## @seealso{fircls, firls, firpm, fir1}
## @end deftypefn

function b = fircls1 (n, wo, dp, ds, varargin)

  if (nargin < 4 || nargin > 9)
    print_usage ();
  endif

  if (! isscalar (n) || ! isreal (n) || n < 1 || n != fix (n))
    error ("fircls1: N must be a positive integer");
  endif
  if (! isscalar (wo) || ! isreal (wo) || wo <= 0 || wo >= 1)
    error ("fircls1: WO must be a real scalar in (0, 1)");
  endif
  if (! isscalar (dp) || ! isreal (dp) || dp <= 0)
    error ("fircls1: DP must be a positive real scalar");
  endif
  if (! isscalar (ds) || ! isreal (ds) || ds <= 0)
    error ("fircls1: DS must be a positive real scalar");
  endif

  is_high = false;
  display_opt = "none";
  num_args = {};

  for idx = 1:numel (varargin)
    arg = varargin{idx};
    if (ischar (arg))
      s = lower (arg);
      if (strcmp (s, "high"))
        is_high = true;
      elseif (strcmp (s, "plots"))
        display_opt = "plot";
      elseif (any (strcmp (s, {"none", "plot", "trace", "iter", "both"})))
        display_opt = s;
      else
        error ("fircls1: unknown option '%s'", arg);
      endif
    else
      num_args{end + 1} = arg;
    endif
  endfor

  ## Simple unweighted form delegates directly to fircls.
  if (numel (num_args) < 3)
    f = [0, wo, 1];
    if (is_high)
      amp = [0, 1];
      up = [ds, 1 + dp];
      lo = [-ds, 1 - dp];
    else
      amp = [1, 0];
      up = [1 + dp, ds];
      lo = [1 - dp, -ds];
    endif
    b = fircls (n, f, amp, up, lo, display_opt);
    return;
  endif

  ## Weighted L2 form: fircls1 (n, wo, dp, ds, wp, ws, k)
  wp = num_args{1};
  ws = num_args{2};
  k_ratio = num_args{3};
  if (! isscalar (wp) || ! isscalar (ws) || wp <= 0 || ws >= 1 || wp >= ws)
    error ("fircls1: WP and WS must satisfy 0 < WP < WS < 1");
  endif
  if (! isscalar (k_ratio) || ! isreal (k_ratio) || k_ratio <= 0)
    error ("fircls1: K must be a positive real scalar");
  endif

  if (mod (n, 2) == 1 && is_high)
    warning ("fircls1: odd order N incremented by 1 for highpass design");
    n += 1;
  endif

  M = max (512, 16 * n);
  w = linspace (0, pi, M)';
  if (is_high)
    d = double (w >= wo * pi);
    u = (1 + dp) * (w >= wo * pi) + ds * (w < wo * pi);
    l = (1 - dp) * (w >= wo * pi) - ds * (w < wo * pi);
    l2_wt = ones (M, 1);
    l2_wt(w >= ws * pi) = k_ratio;
  else
    d = double (w <= wo * pi);
    u = (1 + dp) * (w <= wo * pi) + ds * (w > wo * pi);
    l = (1 - dp) * (w <= wo * pi) - ds * (w > wo * pi);
    l2_wt = ones (M, 1);
    l2_wt(w <= wp * pi) = k_ratio;
  endif

  margin = 2 * pi / max (n, 4);
  keep = abs (w - wo * pi) > margin;

  if (mod (n, 2) == 0)
    K = n / 2;
    Phi = cos (w * (0:K));
  else
    K = (n - 1) / 2;
    Phi = cos (w * ((0:K) + 0.5));
  endif

  Phi_w = Phi .* sqrt (l2_wt);
  H = (Phi_w' * Phi_w) / M;
  q = -(Phi_w' * (d .* sqrt (l2_wt))) / M;
  c0 = H \ (-q);

  [c, ~, info] = qp (c0, H, q, [], [], [], [], l(keep), Phi(keep, :), u(keep));
  if (info.info == 6)
    error ("fircls1: constraints are infeasible for filter order N = %d", n);
  endif

  if (mod (n, 2) == 0)
    half = flipud (c(2:end)) / 2;
    b = [half; c(1); flipud(half)].';
  else
    half = flipud (c) / 2;
    b = [half; flipud(half)].';
  endif

  if (any (strcmpi (display_opt, {"trace", "iter", "both"})))
    A_res = Phi(keep, :) * c;
    printf ("fircls1: order=%d, max_err=%.6g\n", n, max (abs (A_res - d(keep))));
  endif
  if (any (strcmpi (display_opt, {"plot", "both"})))
    A = Phi * c;
    plot (w / pi, A, "b", w(keep) / pi, u(keep), "r--", w(keep) / pi, l(keep), "r--");
    xlabel ("Normalized Frequency (\\times\\pi rad/sample)");
    ylabel ("Amplitude");
    title ("Constrained Least-Squares FIR Filter");
    grid ("on");
  endif

endfunction

%!demo
%! b = fircls1 (60, 0.4, 0.02, 0.01, "plots");

%!error fircls1 ()
%!error fircls1 (60, 0.4, 0.02)
%!error fircls1 (60, 1.2, 0.02, 0.01)
%!error fircls1 (60, 0.4, -0.02, 0.01)

%!test
%! b = fircls1 (60, 0.4, 0.02, 0.01);
%! assert (length (b), 61);
%! [h, w] = freqz (b, 1, 512);
%! mag = abs (h);
%! assert (all (mag(w <= 0.36 * pi) <= 1.02 + 1e-4));
%! assert (all (mag(w >= 0.44 * pi) <= 0.01 + 1e-4));

%!test
%! ## Weighted L2 form fircls1 (n, wo, dp, ds, wp, ws, k).
%! b = fircls1 (60, 0.4, 0.02, 0.01, 0.35, 0.45, 5);
%! assert (length (b), 61);
%! [h, w] = freqz (b, 1, 512);
%! assert (all (abs (h(w <= 0.35 * pi)) <= 1.02 + 1e-4));
%! assert (all (abs (h(w >= 0.45 * pi)) <= 0.01 + 1e-4));

%!test
%! b = fircls1 (60, 0.6, 0.02, 0.01, "high");
%! assert (length (b), 61);
%! [h, w] = freqz (b, 1, 512);
%! mag = abs (h);
%! assert (all (mag(w <= 0.56 * pi) <= 0.01 + 1e-4));
%! assert (all (mag(w >= 0.64 * pi) >= 0.98 - 1e-4));
