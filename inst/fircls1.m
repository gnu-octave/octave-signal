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
## @deftypefnx {Function File} {@var{b} =} fircls1 (@dots{}, "high")
## @deftypefnx {Function File} {@var{b} =} fircls1 (@dots{}, @var{display})
##
## Design a constrained least-squares linear-phase lowpass or highpass FIR
## filter of order @var{n} with normalized cutoff frequency @var{wo} in
## @code{(0, 1)}, maximum passband ripple @var{dp}, and maximum stopband
## ripple @var{ds}.
##
## Optional @qcode{"high"} designs a highpass filter.  Optional @var{display}
## (@qcode{"none"}, @qcode{"plot"}, or @qcode{"both"}) plots the response.
##
## Example:
## @example
## b = fircls1 (60, 0.4, 0.02, 0.01);
## @end example
##
## @seealso{fircls, firls, firpm, fir1}
## @end deftypefn

function b = fircls1 (n, wo, dp, ds, varargin)

  if (nargin < 4 || nargin > 7)
    print_usage ();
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

  for k = 1:numel (varargin)
    arg = varargin{k};
    if (ischar (arg))
      s = lower (arg);
      if (strcmp (s, "high"))
        is_high = true;
      elseif (any (strcmp (s, {"none", "plot", "both", "iter"})))
        display_opt = s;
      else
        error ("fircls1: unknown option '%s'", arg);
      endif
    endif
  endfor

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

endfunction

%!demo
%! b = fircls1 (60, 0.4, 0.02, 0.01, "plot");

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
%! b = fircls1 (60, 0.6, 0.02, 0.01, "high");
%! assert (length (b), 61);
%! [h, w] = freqz (b, 1, 512);
%! mag = abs (h);
%! assert (all (mag(w <= 0.56 * pi) <= 0.01 + 1e-4));
%! assert (all (mag(w >= 0.64 * pi) >= 0.98 - 1e-4));
