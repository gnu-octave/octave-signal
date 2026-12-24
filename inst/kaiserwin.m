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
## @deftypefn  {Function File} {@var{b} =} kaiserwin (@var{n}, @var{wn})
## @deftypefnx {Function File} {@var{b} =} kaiserwin (@var{n}, @var{wn}, @var{beta})
## @deftypefnx {Function File} {@var{b} =} kaiserwin (@var{n}, @var{wn}, @var{beta}, @var{ftype})
##
## Design a linear-phase FIR filter of order @var{n} with normalized cutoff
## frequency @var{wn} (scalar or 2-element vector in @code{(0, 1)}) using
## a Kaiser window with shape parameter @var{beta} (default 0.5).
##
## Optional @var{ftype} may be @qcode{"low"}, @qcode{"high"},
## @qcode{"bandpass"}, or @qcode{"stop"} (passed to @code{fir1}).
##
## Example:
## @example
## b = kaiserwin (30, 0.4, 3.0);
## @end example
##
## @seealso{fir1, kaiser, kaiserord, equiripple}
## @end deftypefn

function b = kaiserwin (n, wn, beta = 0.5, ftype = "")

  if (nargin < 2 || nargin > 4)
    print_usage ();
  endif

  if (! isscalar (n) || ! isreal (n) || n < 0 || n != fix (n))
    error ("kaiserwin: N must be a non-negative integer");
  endif
  if (ischar (beta))
    ftype = beta;
    beta = 0.5;
  elseif (! isscalar (beta) || ! isreal (beta) || beta < 0)
    error ("kaiserwin: BETA must be a non-negative real scalar");
  endif

  win = kaiser (n + 1, beta);
  if (isempty (ftype))
    b = fir1 (n, wn, win);
  else
    b = fir1 (n, wn, ftype, win);
  endif

endfunction

%!demo
%! b = kaiserwin (30, 0.4, 3.0);
%! freqz (b, 1);

%!error kaiserwin ()
%!error kaiserwin (30)
%!error kaiserwin (-1, 0.4)
%!error kaiserwin (30, 0.4, -1)

%!test
%! b1 = kaiserwin (30, 0.4, 3.0);
%! b2 = fir1 (30, 0.4, kaiser (31, 3.0));
%! assert (b1, b2, 1e-12);

%!test
%! b = kaiserwin (30, 0.6, 2.5, "high");
%! assert (length (b), 31);
%! [h, w] = freqz (b, 1, 256);
%! assert (abs (h(end)), 1, 0.05);
