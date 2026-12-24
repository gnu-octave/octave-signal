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
## @deftypefn  {Function File} {@var{sos} =} ss2sos (@var{A}, @var{B}, @var{C}, @var{D})
## @deftypefnx {Function File} {[@var{sos}, @var{g}] =} ss2sos (@var{A}, @var{B}, @var{C}, @var{D})
## @deftypefnx {Function File} {[@dots{}] =} ss2sos (@var{A}, @var{B}, @var{C}, @var{D}, @var{order})
## @deftypefnx {Function File} {[@dots{}] =} ss2sos (@var{A}, @var{B}, @var{C}, @var{D}, @var{order}, @var{scale})
##
## Convert a digital filter from state-space representation
## (@var{A}, @var{B}, @var{C}, @var{D}) to second-order sections matrix
## @var{sos} and overall gain @var{g}.
##
## Optional @var{order} (@qcode{"up"} or @qcode{"down"}) and @var{scale}
## (@qcode{"none"}, @qcode{"inf"}, or @qcode{"two"}) are passed to
## @code{zp2sos}.  When @var{g} is omitted, the overall gain is absorbed
## into the first section of @var{sos}.
##
## Example:
## @example
## [b, a] = butter (4, 0.4);
## [A, B, C, D] = tf2ss (b, a);
## [sos, g] = ss2sos (A, B, C, D);
## @end example
##
## @seealso{sos2ss, ss2tf, zp2sos, tf2zpk}
## @end deftypefn

function [sos, g] = ss2sos (A, B, C, D, varargin)

  if (nargin < 4 || nargin > 6)
    print_usage ();
  endif

  [b, a] = ss2tf (A, B, C, D);
  [z, p, k] = tf2zpk (b, a);

  if (nargout <= 1)
    sos = zp2sos (z, p, k, varargin{:});
  else
    [sos, g] = zp2sos (z, p, k, varargin{:});
  endif

endfunction

%!demo
%! [b, a] = butter (4, 0.4);
%! [A, B, C, D] = tf2ss (b, a);
%! [sos, g] = ss2sos (A, B, C, D)

## Test input validation
%!error ss2sos ()
%!error ss2sos (1, 1, 1)
%!error ss2sos (1, 1, 1, 1, "up", "none", 1)

%!test
%! ## Round-trip: tf -> ss -> sos -> tf.
%! [b, a] = butter (4, 0.4);
%! [A, B, C, D] = tf2ss (b, a);
%! [sos, g] = ss2sos (A, B, C, D);
%! [b2, a2] = sos2tf (sos, g);
%! assert (b2, b, 1e-10);
%! assert (a2, a, 1e-10);

%!test
%! ## Single output absorbs gain into first section.
%! [b, a] = butter (4, 0.4);
%! [A, B, C, D] = tf2ss (b, a);
%! sos = ss2sos (A, B, C, D);
%! [b2, a2] = sos2tf (sos);
%! assert (b2, b, 1e-10);
%! assert (a2, a, 1e-10);
