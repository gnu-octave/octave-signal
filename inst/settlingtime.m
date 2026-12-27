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
## @deftypefn  {Function File} {@var{s} =} settlingtime (@var{x})
## @deftypefnx {Function File} {@var{s} =} settlingtime (@var{x}, @var{d})
## @deftypefnx {Function File} {@var{s} =} settlingtime (@var{x}, @var{fs}, @var{d})
## @deftypefnx {Function File} {@var{s} =} settlingtime (@var{x}, @var{t}, @var{d})
## @deftypefnx {Function File} {[@var{s}, @var{slev}, @var{sinst}] =} settlingtime (@dots{})
## @deftypefnx {Function File} {[@dots{}] =} settlingtime (@dots{}, @var{name}, @var{value})
## @deftypefnx {Function File} {} settlingtime (@dots{})
##
## Compute the settling time @var{s} for each transition in a bilevel
## waveform @var{x}, defined as the time from the mid-reference crossing
## until the waveform enters and remains within the tolerance band
## (default 2% of state-level span) around the final state level.
##
## Optional @var{d} specifies the maximum post-transition search duration.
## Optional outputs @var{slev} and @var{sinst} return the signal level and
## time instant at settling.  Name-Value pairs:
## @qcode{"MidPercentReferenceLevel"} (default 50), @qcode{"StateLevels"},
## and @qcode{"Tolerance"} (default 2).
##
## Example:
## @example
## t = (0:500)' / 500;
## x = [zeros(50, 1); 1 - exp(-15 * t(1:451))];
## t_all = (0:500)' / 500;
## s = settlingtime (x, t_all, "StateLevels", [0, 1])
## @end example
##
## @seealso{overshoot, undershoot, risetime, statelevels}
## @end deftypefn

function [s, slev, sinst] = settlingtime (x, varargin)

  if (nargin < 1)
    print_usage ();
  endif

  if ((! isnumeric (x) && ! islogical (x)) || ! isreal (x) || ! isvector (x) || isempty (x))
    error ("settlingtime: X must be a non-empty real vector");
  endif

  x = double (x(:));
  N = length (x);
  t = (0:(N - 1))';
  d = Inf;
  levels = [];
  tol = 2;
  mid_pct = 50;

  idx = 1;
  if (numel (varargin) >= 1 && isnumeric (varargin{1}))
    arg1 = varargin{1};
    if (isscalar (arg1))
      if (! isreal (arg1) || arg1 <= 0)
        error ("settlingtime: FS/D must be a positive real scalar");
      endif
      if (numel (varargin) >= 2 && isnumeric (varargin{2}) && isscalar (varargin{2}))
        t = (0:(N - 1))' / arg1;
        d = varargin{2};
        idx = 3;
      else
        t = (0:(N - 1))' / arg1;
        idx = 2;
      endif
    elseif (isvector (arg1) && numel (arg1) == N)
      t = arg1(:);
      idx = 2;
      if (numel (varargin) >= 2 && isnumeric (varargin{2}) && isscalar (varargin{2}))
        d = varargin{2};
        idx = 3;
      endif
    else
      error ("settlingtime: invalid second argument");
    endif
  endif

  while (idx <= numel (varargin))
    if (idx + 1 > numel (varargin) || ! ischar (varargin{idx}))
      error ("settlingtime: expected Name-Value argument pairs");
    endif
    pname = lower (varargin{idx});
    pval = varargin{idx + 1};
    switch (pname)
      case {"midpercentreferencelevel", "midreferencelevel"}
        if (! isscalar (pval) || ! isreal (pval) || pval <= 0 || pval >= 100)
          error ("settlingtime: MidPercentReferenceLevel must be in (0, 100)");
        endif
        mid_pct = pval;
      case "statelevels"
        if (! isnumeric (pval) || numel (pval) != 2 || pval(1) >= pval(2))
          error ("settlingtime: StateLevels must be [low, high] with low < high");
        endif
        levels = pval(:).';
      case "tolerance"
        if (! isscalar (pval) || pval <= 0 || pval >= 50)
          error ("settlingtime: Tolerance must be in (0, 50)");
        endif
        tol = pval;
      otherwise
        error ("settlingtime: unknown parameter '%s'", varargin{idx});
    endswitch
    idx += 2;
  endwhile

  if (isempty (levels))
    levels = statelevels (x);
  endif

  span = levels(2) - levels(1);
  tol_band = (tol / 100) * span;
  mid = levels(1) + (mid_pct / 100) * (levels(2) - levels(1));

  xm = x - mid;
  up_m = find (xm(1:(end - 1)) < 0 & xm(2:end) >= 0);
  dn_m = find (xm(1:(end - 1)) > 0 & xm(2:end) <= 0);
  up_t = t(up_m) - xm(up_m) .* (t(up_m + 1) - t(up_m)) ./ (xm(up_m + 1) - xm(up_m));
  dn_t = t(dn_m) - xm(dn_m) .* (t(dn_m + 1) - t(dn_m)) ./ (xm(dn_m + 1) - xm(dn_m));

  [all_t, ord] = sort ([up_t; dn_t]);
  is_up = [true(size (up_t)); false(size (dn_t))](ord);

  s_val = NaN (numel (all_t), 1);
  slev_val = NaN (numel (all_t), 1);
  sinst_val = NaN (numel (all_t), 1);

  for k = 1:numel (all_t)
    t_start = all_t(k);
    if (k < numel (all_t))
      t_next = all_t(k + 1);
    else
      t_next = t(end);
    endif
    t_end = min (t_next, t_start + d);
    reg = find (t >= t_start & t <= t_end);
    if (is_up(k))
      target = levels(2);
    else
      target = levels(1);
    endif
    out = find (abs (x(reg) - target) > tol_band);
    if (isempty (out))
      settle_idx = reg(1);
    elseif (out(end) < numel (reg))
      settle_idx = reg(out(end) + 1);
    else
      continue;
    endif
    sinst_val(k) = t(settle_idx);
    slev_val(k) = x(settle_idx);
    s_val(k) = sinst_val(k) - t_start;
  endfor

  if (nargout == 0)
    plot (t, x);
    hold ("on");
    plot ([t(1); t(end)], [levels(2) + tol_band; levels(2) + tol_band], "k:");
    plot ([t(1); t(end)], [levels(2) - tol_band; levels(2) - tol_band], "k:");
    plot (sinst_val, slev_val, "ro", "markersize", 6);
    hold ("off");
    xlabel ("Time");
    ylabel ("Amplitude");
    title ("Settling Time");
    grid ("on");
  else
    s = s_val;
    slev = slev_val;
    sinst = sinst_val;
  endif

endfunction

%!demo
%! t = (0:500)' / 500;
%! x = [zeros(50, 1); 1 - exp(-15 * t(1:451))];
%! settlingtime (x, t, "StateLevels", [0, 1]);

%!error settlingtime ()
%!error settlingtime ([])

%!test
%! ## Exponential step 1 - exp(-t/tau) settles to within 2% at ~3.91*tau - t_mid.
%! fs = 1000;
%! t = (0:999)' / fs;
%! tau = 0.05;
%! x = [zeros(100, 1); 1 - exp(-t(1:900) / tau)];
%! [s, slev, sinst] = settlingtime (x, fs, "StateLevels", [0, 1]);
%! assert (abs (slev - 1) <= 0.02);
%! assert (s > 0.14 && s < 0.18);

%!test
%! ## Logical input and MidPercentReferenceLevel.
%! x = [false(20, 1); true(20, 1)];
%! s = settlingtime (x, "MidPercentReferenceLevel", 50, "StateLevels", [0, 1]);
%! assert (s >= 0 && s < 2);
