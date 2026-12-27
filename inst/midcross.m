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
## @deftypefn  {Function File} {@var{c} =} midcross (@var{x})
## @deftypefnx {Function File} {@var{c} =} midcross (@var{x}, @var{fs})
## @deftypefnx {Function File} {@var{c} =} midcross (@var{x}, @var{t})
## @deftypefnx {Function File} {[@var{c}, @var{midlev}] =} midcross (@dots{})
## @deftypefnx {Function File} {[@dots{}] =} midcross (@dots{}, @var{name}, @var{value})
## @deftypefnx {Function File} {} midcross (@dots{})
##
## Compute the mid-reference level crossing instants @var{c} of a bilevel
## waveform @var{x}.
##
## Optional @var{fs} specifies the sample rate in Hz, or @var{t} specifies
## a vector of sample instants.  Optional Name-Value pairs include
## @qcode{"MidPercentReferenceLevel"} (default 50),
## @qcode{"StateLevels"} (@code{[@var{low}, @var{high}]}), and
## @qcode{"Tolerance"} (default 2).
##
## With no output arguments, the waveform and crossings are plotted.
##
## Example:
## @example
## t = 0:0.001:1;
## x = double (mod (t, 0.2) < 0.05);
## c = midcross (x, t)
## @end example
##
## @seealso{dutycycle, pulsewidth, pulseperiod, statelevels}
## @end deftypefn

function [c, midlev] = midcross (x, varargin)

  if (nargin < 1)
    print_usage ();
  endif

  if ((! isnumeric (x) && ! islogical (x)) || ! isreal (x) || ! isvector (x) || isempty (x))
    error ("midcross: X must be a non-empty real vector");
  endif

  x = double (x(:));
  N = length (x);
  t = (0:(N - 1))';
  levels = [];
  mid_pct = 50;

  idx = 1;
  if (numel (varargin) >= 1 && isnumeric (varargin{1}))
    arg1 = varargin{1};
    if (isscalar (arg1))
      if (! isreal (arg1) || arg1 <= 0)
        error ("midcross: FS must be a positive real scalar");
      endif
      t = (0:(N - 1))' / arg1;
    elseif (isvector (arg1) && numel (arg1) == N)
      t = arg1(:);
    else
      error ("midcross: T must be a vector of the same length as X");
    endif
    idx = 2;
  endif

  while (idx <= numel (varargin))
    if (idx + 1 > numel (varargin) || ! ischar (varargin{idx}))
      error ("midcross: expected Name-Value argument pairs");
    endif
    pname = lower (varargin{idx});
    pval = varargin{idx + 1};
    switch (pname)
      case {"midpercentreferencelevel", "midreferencelevel"}
        if (! isscalar (pval) || ! isreal (pval) || pval <= 0 || pval >= 100)
          error ("midcross: MidPercentReferenceLevel must be in (0, 100)");
        endif
        mid_pct = pval;
      case "statelevels"
        if (! isnumeric (pval) || numel (pval) != 2 || pval(1) >= pval(2))
          error ("midcross: StateLevels must be [low, high] with low < high");
        endif
        levels = pval(:).';
      case "tolerance"
        if (! isscalar (pval) || pval <= 0 || pval >= 50)
          error ("midcross: Tolerance must be in (0, 50)");
        endif
      otherwise
        error ("midcross: unknown parameter '%s'", varargin{idx});
    endswitch
    idx += 2;
  endwhile

  if (isempty (levels))
    levels = statelevels (x);
  endif

  mid = levels(1) + (mid_pct / 100) * (levels(2) - levels(1));
  xc = x - mid;
  cross_idx = find ((xc(1:(end - 1)) < 0 & xc(2:end) >= 0) ...
                    | (xc(1:(end - 1)) > 0 & xc(2:end) <= 0));
  c_val = t(cross_idx) - xc(cross_idx) .* (t(cross_idx + 1) - t(cross_idx)) ...
          ./ (xc(cross_idx + 1) - xc(cross_idx));

  if (nargout == 0)
    plot (t, x);
    hold ("on");
    plot ([t(1); t(end)], [mid; mid], "r--");
    plot (c_val, mid * ones (size (c_val)), "ko", "markersize", 6);
    hold ("off");
    xlabel ("Time");
    ylabel ("Amplitude");
    title ("Mid-Reference Level Crossings");
    grid ("on");
  else
    c = c_val;
    midlev = mid;
  endif

endfunction

%!demo
%! t = 0:0.001:1;
%! x = double (mod (t, 0.2) < 0.05);
%! midcross (x, t);

## Test input validation
%!error midcross ()
%!error midcross ([])
%!error midcross ([1 1i])
%!error midcross (1:10, -1)
%!error midcross (1:10, 1:5)
%!error midcross (1:10, "Unknown", 1)

%!test
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = double (mod (t, 0.2) < 0.05);
%! [c, mid] = midcross (x, fs);
%! assert (mid, 0.5, 0.02);
%! assert (numel (c), 9);
%! assert (c(1), 0.05, 0.002);
%! assert (c(2), 0.20, 0.002);

%!test
%! ## Logical input and MidPercentReferenceLevel = 25.
%! x = [false(10, 1); true(10, 1); false(10, 1)];
%! [c, mid] = midcross (x, "MidPercentReferenceLevel", 25, "StateLevels", [0, 1]);
%! assert (mid, 0.25, 1e-12);
%! assert (numel (c), 2);
