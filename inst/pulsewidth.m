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
## @deftypefn  {Function File} {@var{w} =} pulsewidth (@var{x})
## @deftypefnx {Function File} {@var{w} =} pulsewidth (@var{x}, @var{fs})
## @deftypefnx {Function File} {@var{w} =} pulsewidth (@var{x}, @var{t})
## @deftypefnx {Function File} {[@var{w}, @var{initcross}, @var{finalcross}, @var{midlev}] =} pulsewidth (@dots{})
## @deftypefnx {Function File} {[@dots{}] =} pulsewidth (@dots{}, @var{name}, @var{value})
## @deftypefnx {Function File} {} pulsewidth (@dots{})
##
## Compute the pulse width @var{w} of each pulse in a bilevel waveform @var{x}.
##
## Optional @var{fs} specifies the sample rate in Hz, or @var{t} specifies
## a vector of sample instants.  Name-value pairs:
## @table @asis
## @item @qcode{"MidPercentReferenceLevel"}
## Mid-reference level as a percentage of state-level span (default 50).
## @item @qcode{"Polarity"}
## @qcode{"positive"} (default) or @qcode{"negative"}.
## @item @qcode{"StateLevels"}
## Two-element vector @code{[@var{low}, @var{high}]} (defaults to
## @code{statelevels (@var{x})}).
## @item @qcode{"Tolerance"}
## State-level tolerance percentage (default 2).
## @end table
##
## Example:
## @example
## t = 0:0.001:1;
## x = double (mod (t, 0.2) < 0.05);
## w = pulsewidth (x, t)
## @end example
##
## @seealso{dutycycle, statelevels}
## @end deftypefn

function [w, initcross, finalcross, midlev] = pulsewidth (x, varargin)

  if (nargin < 1)
    print_usage ();
  endif

  if ((! isnumeric (x) && ! islogical (x)) || ! isreal (x) || ! isvector (x) || isempty (x))
    error ("pulsewidth: X must be a non-empty real vector");
  endif

  x = double (x(:));
  N = length (x);
  t = (0:(N - 1))';
  polarity = "positive";
  levels = [];
  tol = 2;
  mid_pct = 50;

  idx = 1;
  if (numel (varargin) >= 1 && isnumeric (varargin{1}))
    arg1 = varargin{1};
    if (isscalar (arg1))
      if (! isreal (arg1) || arg1 <= 0)
        error ("pulsewidth: FS must be a positive real scalar");
      endif
      t = (0:(N - 1))' / arg1;
    elseif (isvector (arg1) && numel (arg1) == N)
      t = arg1(:);
    else
      error ("pulsewidth: T must be a vector of the same length as X");
    endif
    idx = 2;
  endif

  while (idx <= numel (varargin))
    if (idx + 1 > numel (varargin) || ! ischar (varargin{idx}))
      error ("pulsewidth: expected Name-Value argument pairs");
    endif
    pname = lower (varargin{idx});
    pval = varargin{idx + 1};
    switch (pname)
      case {"midpercentreferencelevel", "midreferencelevel"}
        if (! isscalar (pval) || ! isreal (pval) || pval <= 0 || pval >= 100)
          error ("pulsewidth: MidPercentReferenceLevel must be in (0, 100)");
        endif
        mid_pct = pval;
      case "polarity"
        polarity = lower (pval);
        if (! any (strcmp (polarity, {"positive", "negative"})))
          error ("pulsewidth: Polarity must be 'positive' or 'negative'");
        endif
      case "statelevels"
        if (! isnumeric (pval) || numel (pval) != 2 || pval(1) >= pval(2))
          error ("pulsewidth: StateLevels must be [low, high] with low < high");
        endif
        levels = pval(:).';
      case "tolerance"
        if (! isscalar (pval) || pval <= 0 || pval >= 50)
          error ("pulsewidth: Tolerance must be in (0, 50)");
        endif
        tol = pval;
      otherwise
        error ("pulsewidth: unknown parameter '%s'", varargin{idx});
    endswitch
    idx += 2;
  endwhile

  if (isempty (levels))
    levels = statelevels (x);
  endif

  mid = levels(1) + (mid_pct / 100) * (levels(2) - levels(1));

  xc = x - mid;
  up_idx = find (xc(1:(end - 1)) < 0 & xc(2:end) >= 0);
  dn_idx = find (xc(1:(end - 1)) > 0 & xc(2:end) <= 0);

  up_t = t(up_idx) - xc(up_idx) .* (t(up_idx + 1) - t(up_idx)) ./ (xc(up_idx + 1) - xc(up_idx));
  dn_t = t(dn_idx) - xc(dn_idx) .* (t(dn_idx + 1) - t(dn_idx)) ./ (xc(dn_idx + 1) - xc(dn_idx));

  if (strcmp (polarity, "positive"))
    starts = up_t;
    ends = dn_t;
  else
    starts = dn_t;
    ends = up_t;
  endif

  ic = [];
  fc = [];
  for k = 1:numel (starts)
    t_init = starts(k);
    after = ends(ends > t_init);
    if (! isempty (after))
      ic(end + 1, 1) = t_init;
      fc(end + 1, 1) = after(1);
    endif
  endfor

  w_val = fc - ic;

  if (nargout == 0)
    plot (t, x);
    hold ("on");
    plot ([t(1); t(end)], [mid; mid], "r--");
    plot ([t(1); t(end)], [levels(1); levels(1)], "k:");
    plot ([t(1); t(end)], [levels(2); levels(2)], "k:");
    hold ("off");
    xlabel ("Time");
    ylabel ("Amplitude");
    title ("Pulse Width");
    grid ("on");
  else
    w = w_val;
    initcross = ic;
    finalcross = fc;
    midlev = mid;
  endif

endfunction

%!demo
%! t = 0:0.001:1;
%! x = double (mod (t, 0.2) < 0.05);
%! pulsewidth (x, t);

## Test input validation
%!error pulsewidth ()
%!error pulsewidth ([])
%!error pulsewidth ([1 1i])
%!error pulsewidth (1:10, -1)
%!error pulsewidth (1:10, 1:5)
%!error pulsewidth (1:10, "Polarity", "invalid")

%!test
%! ## 0.05 s pulse width.
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = double (mod (t, 0.2) < 0.05);
%! [w, ic, fc, mid] = pulsewidth (x, t);
%! assert (w, 0.05 * ones (size (w)), 0.002);
%! assert (mid, 0.5, 0.02);

%!test
%! ## Negative polarity gives 0.15 s pulse width.
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = double (mod (t, 0.2) < 0.05);
%! w = pulsewidth (x, fs, "Polarity", "negative");
%! assert (w, 0.15 * ones (size (w)), 0.002);

%!test
%! ## Logical input and MidPercentReferenceLevel option.
%! t = 0:0.001:1;
%! x = (mod (t, 0.2) < 0.05);
%! [w, ~, ~, mid] = pulsewidth (x, t, "MidPercentReferenceLevel", 50, "StateLevels", [0, 1]);
%! assert (w, 0.05 * ones (size (w)), 0.002);
%! assert (mid, 0.5, 1e-12);
