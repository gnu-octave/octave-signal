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
## @deftypefn  {Function File} {@var{p} =} pulseperiod (@var{x})
## @deftypefnx {Function File} {@var{p} =} pulseperiod (@var{x}, @var{fs})
## @deftypefnx {Function File} {@var{p} =} pulseperiod (@var{x}, @var{t})
## @deftypefnx {Function File} {[@var{p}, @var{initcross}, @var{finalcross}, @var{nextcross}, @var{midlev}] =} pulseperiod (@dots{})
## @deftypefnx {Function File} {[@dots{}] =} pulseperiod (@dots{}, @var{name}, @var{value})
## @deftypefnx {Function File} {} pulseperiod (@dots{})
##
## Compute the pulse period @var{p} for each complete pulse in a bilevel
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
## p = pulseperiod (x, t)
## @end example
##
## @seealso{dutycycle, pulsewidth, pulsesep, statelevels}
## @end deftypefn

function [p, initcross, finalcross, nextcross, midlev] = pulseperiod (x, varargin)

  if (nargin < 1)
    print_usage ();
  endif

  [~, ic, fc, nc, mid] = dutycycle (x, varargin{:});
  p_val = nc - ic;

  if (nargout == 0)
    dutycycle (x, varargin{:});
    title ("Pulse Period");
  else
    p = p_val;
    initcross = ic;
    finalcross = fc;
    nextcross = nc;
    midlev = mid;
  endif

endfunction

%!demo
%! t = 0:0.001:1;
%! x = double (mod (t, 0.2) < 0.05);
%! pulseperiod (x, t);

%!error pulseperiod ()

%!test
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = double (mod (t, 0.2) < 0.05);
%! [p, ic, fc, nc, mid] = pulseperiod (x, fs);
%! assert (p, 0.2 * ones (size (p)), 0.002);
%! assert (mid, 0.5, 0.02);
