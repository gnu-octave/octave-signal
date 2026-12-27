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
## @deftypefn  {Function File} {@var{r} =} risetime (@var{x})
## @deftypefnx {Function File} {@var{r} =} risetime (@var{x}, @var{fs})
## @deftypefnx {Function File} {@var{r} =} risetime (@var{x}, @var{t})
## @deftypefnx {Function File} {[@var{r}, @var{lt}, @var{ut}, @var{ll}, @var{ul}] =} risetime (@dots{})
## @deftypefnx {Function File} {[@dots{}] =} risetime (@dots{}, @var{name}, @var{value})
## @deftypefnx {Function File} {} risetime (@dots{})
##
## Compute the rise time @var{r} for each positive-going transition of a
## bilevel waveform @var{x}, defined as the time to transition from the
## lower reference level @var{ll} to the upper reference level @var{ul}.
##
## Optional @var{lt} and @var{ut} return the lower and upper reference level
## crossing instants.  Name-Value pairs:
## @table @asis
## @item @qcode{"PercentReferenceLevels"}
## Two-element vector @code{[@var{low_pct}, @var{high_pct}]} (default
## @code{[10, 90]}).
## @item @qcode{"StateLevels"}
## Two-element vector @code{[@var{low}, @var{high}]} (defaults to
## @code{statelevels (@var{x})}).
## @item @qcode{"Tolerance"}
## State-level tolerance percentage (default 2).
## @end table
##
## Example:
## @example
## t = (0:200)' / 200;
## x = 0.5 * (1 + tanh (25 * (t - 0.5)));
## r = risetime (x, t)
## @end example
##
## @seealso{falltime, slewrate, statelevels, midcross}
## @end deftypefn

function [r, lt, ut, ll, ul] = risetime (x, varargin)

  if (nargin < 1)
    print_usage ();
  endif

  if ((! isnumeric (x) && ! islogical (x)) || ! isreal (x) || ! isvector (x) || isempty (x))
    error ("risetime: X must be a non-empty real vector");
  endif

  x = double (x(:));
  N = length (x);
  t = (0:(N - 1))';
  levels = [];
  pct = [10, 90];

  idx = 1;
  if (numel (varargin) >= 1 && isnumeric (varargin{1}))
    arg1 = varargin{1};
    if (isscalar (arg1))
      if (! isreal (arg1) || arg1 <= 0)
        error ("risetime: FS must be a positive real scalar");
      endif
      t = (0:(N - 1))' / arg1;
    elseif (isvector (arg1) && numel (arg1) == N)
      t = arg1(:);
    else
      error ("risetime: T must be a vector of the same length as X");
    endif
    idx = 2;
  endif

  while (idx <= numel (varargin))
    if (idx + 1 > numel (varargin) || ! ischar (varargin{idx}))
      error ("risetime: expected Name-Value argument pairs");
    endif
    pname = lower (varargin{idx});
    pval = varargin{idx + 1};
    switch (pname)
      case "percentreferencelevels"
        if (! isnumeric (pval) || numel (pval) != 2 || pval(1) >= pval(2) ...
            || any (pval < 0) || any (pval > 100))
          error ("risetime: PercentReferenceLevels must be [low, high] in [0, 100]");
        endif
        pct = pval(:).';
      case "statelevels"
        if (! isnumeric (pval) || numel (pval) != 2 || pval(1) >= pval(2))
          error ("risetime: StateLevels must be [low, high] with low < high");
        endif
        levels = pval(:).';
      case "tolerance"
        if (! isscalar (pval) || pval <= 0 || pval >= 50)
          error ("risetime: Tolerance must be in (0, 50)");
        endif
      otherwise
        error ("risetime: unknown parameter '%s'", varargin{idx});
    endswitch
    idx += 2;
  endwhile

  if (isempty (levels))
    levels = statelevels (x);
  endif

  span = levels(2) - levels(1);
  mid = mean (levels);
  l_ref = levels(1) + (pct(1) / 100) * span;
  u_ref = levels(1) + (pct(2) / 100) * span;

  ## Helper to find crossings of a threshold.
  xm = x - mid;
  up_m = find (xm(1:(end - 1)) < 0 & xm(2:end) >= 0);
  dn_m = find (xm(1:(end - 1)) > 0 & xm(2:end) <= 0);
  all_m = sort ([t(up_m) - xm(up_m) .* (t(up_m + 1) - t(up_m)) ./ (xm(up_m + 1) - xm(up_m)); ...
                 t(dn_m) - xm(dn_m) .* (t(dn_m + 1) - t(dn_m)) ./ (xm(dn_m + 1) - xm(dn_m))]);
  up_t = t(up_m) - xm(up_m) .* (t(up_m + 1) - t(up_m)) ./ (xm(up_m + 1) - xm(up_m));

  xl = x - l_ref;
  l_idx = find ((xl(1:(end - 1)) < 0 & xl(2:end) >= 0) ...
                | (xl(1:(end - 1)) > 0 & xl(2:end) <= 0));
  l_cross = t(l_idx) - xl(l_idx) .* (t(l_idx + 1) - t(l_idx)) ./ (xl(l_idx + 1) - xl(l_idx));

  xu = x - u_ref;
  u_idx = find ((xu(1:(end - 1)) < 0 & xu(2:end) >= 0) ...
                | (xu(1:(end - 1)) > 0 & xu(2:end) <= 0));
  u_cross = t(u_idx) - xu(u_idx) .* (t(u_idx + 1) - t(u_idx)) ./ (xu(u_idx + 1) - xu(u_idx));

  lt_val = [];
  ut_val = [];
  for k = 1:numel (up_t)
    tc = up_t(k);
    prev_m = all_m(all_m < tc);
    if (isempty (prev_m))
      t_lo_bound = t(1);
    else
      t_lo_bound = prev_m(end);
    endif
    next_m = all_m(all_m > tc);
    if (isempty (next_m))
      t_hi_bound = t(end);
    else
      t_hi_bound = next_m(1);
    endif

    lc = l_cross(l_cross >= t_lo_bound & l_cross <= tc);
    uc = u_cross(u_cross >= tc & u_cross <= t_hi_bound);
    if (! isempty (lc) && ! isempty (uc))
      lt_val(end + 1, 1) = lc(end);
      ut_val(end + 1, 1) = uc(1);
    endif
  endfor

  r_val = ut_val - lt_val;

  if (nargout == 0)
    plot (t, x);
    hold ("on");
    plot ([t(1); t(end)], [l_ref; l_ref], "g--");
    plot ([t(1); t(end)], [u_ref; u_ref], "r--");
    plot (lt_val, l_ref * ones (size (lt_val)), "go", "markersize", 6);
    plot (ut_val, u_ref * ones (size (ut_val)), "ro", "markersize", 6);
    hold ("off");
    xlabel ("Time");
    ylabel ("Amplitude");
    title ("Rise Time");
    grid ("on");
  else
    r = r_val;
    lt = lt_val;
    ut = ut_val;
    ll = l_ref;
    ul = u_ref;
  endif

endfunction

%!demo
%! t = (0:200)' / 200;
%! x = 0.5 * (1 + tanh (25 * (t - 0.5)));
%! risetime (x, t);

%!error risetime ()
%!error risetime ([])
%!error risetime (1:10, "PercentReferenceLevels", [90 10])

%!test
%! ## Linear ramp from 0 to 1 over 1.0 s has 10%-90% rise time of 0.8 s.
%! t = (0:100)' / 100;
%! x = [zeros(20, 1); linspace(0, 1, 101)'; ones(20, 1)];
%! t_full = (0:(length (x) - 1))' / 100;
%! [r, lt, ut, ll, ul] = risetime (x, t_full, "StateLevels", [0, 1]);
%! assert (r, 0.8, 0.01);
%! assert (ll, 0.1, 1e-12);
%! assert (ul, 0.9, 1e-12);
