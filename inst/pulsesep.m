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
## @deftypefn  {Function File} {@var{s} =} pulsesep (@var{x})
## @deftypefnx {Function File} {@var{s} =} pulsesep (@var{x}, @var{fs})
## @deftypefnx {Function File} {@var{s} =} pulsesep (@var{x}, @var{t})
## @deftypefnx {Function File} {[@var{s}, @var{initcross}, @var{finalcross}, @var{nextcross}, @var{midlev}] =} pulsesep (@dots{})
## @deftypefnx {Function File} {[@dots{}] =} pulsesep (@dots{}, @var{name}, @var{value})
## @deftypefnx {Function File} {} pulsesep (@dots{})
##
## Compute the pulse separation @var{s} (time from the final transition of
## one pulse to the initial transition of the next pulse) in a bilevel
## waveform @var{x}.
##
## Optional @var{fs} specifies the sample rate in Hz, or @var{t} specifies
## a vector of sample instants.  Name-Value pairs: @qcode{"Polarity"}
## (@qcode{"positive"} or @qcode{"negative"}), @qcode{"StateLevels"}
## (@code{[@var{low}, @var{high}]}), and @qcode{"Tolerance"} (default 2).
##
## Example:
## @example
## t = 0:0.001:1;
## x = double (mod (t, 0.2) < 0.05);
## s = pulsesep (x, t)
## @end example
##
## @seealso{pulsewidth, pulseperiod, dutycycle, statelevels}
## @end deftypefn

function [s, initcross, finalcross, nextcross, midlev] = pulsesep (x, varargin)

  if (nargin < 1)
    print_usage ();
  endif

  [~, ic, fc, nc, mid] = dutycycle (x, varargin{:});
  s_val = nc - fc;

  if (nargout == 0)
    dutycycle (x, varargin{:});
    title ("Pulse Separation");
  else
    s = s_val;
    initcross = ic;
    finalcross = fc;
    nextcross = nc;
    midlev = mid;
  endif

endfunction

%!demo
%! t = 0:0.001:1;
%! x = double (mod (t, 0.2) < 0.05);
%! pulsesep (x, t);

%!error pulsesep ()

%!test
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = double (mod (t, 0.2) < 0.05);
%! s = pulsesep (x, fs);
%! assert (s, 0.15 * ones (size (s)), 0.002);
