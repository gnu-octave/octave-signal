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
## @deftypefn  {Function File} {@var{b} =} equiripple (@var{n}, @var{f}, @var{a})
## @deftypefnx {Function File} {@var{b} =} equiripple (@var{n}, @var{f}, @var{a}, @var{w})
## @deftypefnx {Function File} {@var{b} =} equiripple (@var{n}, @var{f}, @var{a}, @var{w}, @var{ftype})
## @deftypefnx {Function File} {@var{b} =} equiripple ("minorder", @var{f}, @var{a}, @var{dev})
## @deftypefnx {Function File} {[@var{b}, @var{err}] =} equiripple (@dots{})
##
## Design an optimal equiripple linear-phase FIR filter using the
## Parks-McClellan algorithm (@code{firpm} / @code{firgr}).
##
## Example:
## @example
## b = equiripple (20, [0 0.3 0.4 1], [1 1 0 0]);
## @end example
##
## @seealso{firpm, firgr, firpmord, kaiserwin, freqsamp}
## @end deftypefn

function [b, err] = equiripple (n, f, a, varargin)

  if (nargin < 3)
    print_usage ();
  endif

  [b, err] = firgr (n, f, a, varargin{:});

endfunction

%!demo
%! b = equiripple (20, [0 0.3 0.4 1], [1 1 0 0]);
%! freqz (b, 1);

%!error equiripple ()
%!error equiripple (20, [0 1])

%!test
%! [b1, e1] = equiripple (20, [0 0.3 0.4 1], [1 1 0 0]);
%! [b2, e2] = firpm (20, [0 0.3 0.4 1], [1 1 0 0]);
%! assert (b1, b2, 1e-12);
%! assert (e1, e2, 1e-12);
