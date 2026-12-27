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
## @deftypefn  {Function File} {@var{us} =} undershoot (@var{x})
## @deftypefnx {Function File} {@var{us} =} undershoot (@var{x}, @var{fs})
## @deftypefnx {Function File} {@var{us} =} undershoot (@var{x}, @var{t})
## @deftypefnx {Function File} {[@var{us}, @var{uslev}, @var{usinst}] =} undershoot (@dots{})
## @deftypefnx {Function File} {[@dots{}] =} undershoot (@dots{}, @var{name}, @var{value})
## @deftypefnx {Function File} {} undershoot (@dots{})
##
## Compute the percentage undershoot @var{us} for each transition in a
## bilevel waveform @var{x}, relative to the state-level span.
##
## Optional outputs @var{uslev} and @var{usinst} return the undershoot
## extremum amplitude and time instant for each transition.  Name-Value pairs:
## @qcode{"Region"} (@qcode{"preshoot"} or @qcode{"postshoot"}),
## @qcode{"SeekFactor"} (default 0.5), @qcode{"PercentReferenceLevels"}
## (default @code{[10, 50, 90]}), @qcode{"StateLevels"}, and
## @qcode{"Tolerance"}.
##
## Example:
## @example
## x = [zeros(10, 1); linspace(0, 1.2, 15)'; linspace(1.2, 0.9, 10)'; ones(30, 1)];
## us = undershoot (x, "StateLevels", [0, 1])
## @end example
##
## @seealso{overshoot, settlingtime, statelevels}
## @end deftypefn

function [us, uslev, usinst] = undershoot (x, varargin)

  if (nargin < 1)
    print_usage ();
  endif

  if ((! isnumeric (x) && ! islogical (x)) || ! isreal (x) || ! isvector (x) || isempty (x))
    error ("undershoot: X must be a non-empty real vector");
  endif

  x = double (x(:));
  N = length (x);
  t = (0:(N - 1))';
  levels = [];
  region = "preshoot";
  seek_factor = 0.5;
  pct_refs = [10, 50, 90];

  idx = 1;
  if (numel (varargin) >= 1 && isnumeric (varargin{1}))
    arg1 = varargin{1};
    if (isscalar (arg1))
      if (! isreal (arg1) || arg1 <= 0)
        error ("undershoot: FS must be a positive real scalar");
      endif
      t = (0:(N - 1))' / arg1;
    elseif (isvector (arg1) && numel (arg1) == N)
      t = arg1(:);
    else
      error ("undershoot: T must be a vector of the same length as X");
    endif
    idx = 2;
  endif

  while (idx <= numel (varargin))
    if (idx + 1 > numel (varargin) || ! ischar (varargin{idx}))
      error ("undershoot: expected Name-Value argument pairs");
    endif
    pname = lower (varargin{idx});
    pval = varargin{idx + 1};
    switch (pname)
      case "region"
        region = lower (pval);
        if (! any (strcmp (region, {"postshoot", "preshoot", "posttransition", "pretransition"})))
          error ("undershoot: Region must be 'postshoot' or 'preshoot'");
        endif
      case "seekfactor"
        if (! isscalar (pval) || ! isreal (pval) || pval < 0 || pval > 1)
          error ("undershoot: SeekFactor must be in [0, 1]");
        endif
        seek_factor = pval;
      case "percentreferencelevels"
        if (! isnumeric (pval) || ! isreal (pval) || numel (pval) != 3 ...
            || any (pval < 0) || any (pval > 100) || any (diff (pval) <= 0))
          error ("undershoot: PercentReferenceLevels must be an increasing 3-element vector in [0, 100]");
        endif
        pct_refs = pval(:).';
      case "statelevels"
        if (! isnumeric (pval) || numel (pval) != 2 || pval(1) >= pval(2))
          error ("undershoot: StateLevels must be [low, high] with low < high");
        endif
        levels = pval(:).';
      case "tolerance"
        if (! isscalar (pval) || pval <= 0 || pval >= 50)
          error ("undershoot: Tolerance must be in (0, 50)");
        endif
      otherwise
        error ("undershoot: unknown parameter '%s'", varargin{idx});
    endswitch
    idx += 2;
  endwhile

  if (isempty (levels))
    levels = statelevels (x);
  endif

  span = levels(2) - levels(1);
  mid = levels(1) + (pct_refs(2) / 100) * span;

  xm = x - mid;
  up_m = find (xm(1:(end - 1)) < 0 & xm(2:end) >= 0);
  dn_m = find (xm(1:(end - 1)) > 0 & xm(2:end) <= 0);
  up_t = t(up_m) - xm(up_m) .* (t(up_m + 1) - t(up_m)) ./ (xm(up_m + 1) - xm(up_m));
  dn_t = t(dn_m) - xm(dn_m) .* (t(dn_m + 1) - t(dn_m)) ./ (xm(dn_m + 1) - xm(dn_m));

  [all_t, ord] = sort ([up_t; dn_t]);
  is_up = [true(size (up_t)); false(size (dn_t))](ord);

  us_val = zeros (numel (all_t), 1);
  uslev_val = zeros (numel (all_t), 1);
  usinst_val = zeros (numel (all_t), 1);

  lo_ref = levels(1) + (pct_refs(1) / 100) * span;
  hi_ref = levels(1) + (pct_refs(3) / 100) * span;

  for k = 1:numel (all_t)
    if (any (strcmp (region, {"postshoot", "posttransition"})))
      t_start = all_t(k);
      if (k < numel (all_t))
        t_end = all_t(k + 1);
      else
        t_end = t(end);
      endif
      reg = find (t >= t_start & t <= t_end);
      if (is_up(k))
        first_hi = find (t >= t_start & t <= t_end & x >= hi_ref, 1, "first");
        if (! isempty (first_hi))
          reg = find (t >= t(first_hi) & t <= t_end);
        endif
        [pk, rel] = min (x(reg));
        us_val(k) = max (0, 100 * (levels(2) - pk) / span);
      else
        first_lo = find (t >= t_start & t <= t_end & x <= lo_ref, 1, "first");
        if (! isempty (first_lo))
          reg = find (t >= t(first_lo) & t <= t_end);
        endif
        [pk, rel] = max (x(reg));
        us_val(k) = max (0, 100 * (pk - levels(1)) / span);
      endif
    else
      if (k > 1)
        t_prev = all_t(k - 1);
      else
        t_prev = t(1);
      endif
      t_curr = all_t(k);
      reg = find (t >= t_prev & t <= t_curr);
      if (is_up(k))
        [pk, rel] = min (x(reg));
        us_val(k) = max (0, 100 * (levels(1) - pk) / span);
      else
        [pk, rel] = max (x(reg));
        us_val(k) = max (0, 100 * (pk - levels(2)) / span);
      endif
    endif
    uslev_val(k) = pk;
    usinst_val(k) = t(reg(rel));
  endfor

  if (nargout == 0)
    plot (t, x);
    hold ("on");
    plot ([t(1); t(end)], [levels(1); levels(1)], "k:");
    plot ([t(1); t(end)], [levels(2); levels(2)], "k:");
    plot (usinst_val, uslev_val, "ro", "markersize", 6);
    hold ("off");
    xlabel ("Time");
    ylabel ("Amplitude");
    title ("Undershoot");
    grid ("on");
  else
    us = us_val;
    uslev = uslev_val;
    usinst = usinst_val;
  endif

endfunction

%!demo
%! x = [zeros(10, 1); linspace(0, -0.15, 10)'; linspace(-0.15, 1, 15)'; ones(30, 1)];
%! undershoot (x, "StateLevels", [0, 1]);

%!error undershoot ()
%!error undershoot ([])

%!test
%! ## Pre-transition dip to -0.15 gives 15% undershoot.
%! x = [zeros(10, 1); linspace(0, -0.15, 10)'; linspace(-0.15, 1, 15)'; ones(30, 1)];
%! [us, lev] = undershoot (x, "StateLevels", [0, 1]);
%! assert (us, 15, 1e-12);
%! assert (lev, -0.15, 1e-12);

%!test
%! ## Postshoot region and logical input.
%! x = [zeros(10, 1); linspace(0, 1, 10)'; linspace(1, 0.85, 10)'; ones(20, 1)];
%! us_post = undershoot (x, "Region", "postshoot", "StateLevels", [0, 1]);
%! assert (us_post, 15, 1e-12);
%! assert (undershoot (x > 0.5, "StateLevels", [0, 1]), 0, 1e-12);
