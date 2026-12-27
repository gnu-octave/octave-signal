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
## @deftypefn  {Function File} {@var{h} =} gaussfir (@var{bt})
## @deftypefnx {Function File} {@var{h} =} gaussfir (@var{bt}, @var{nt})
## @deftypefnx {Function File} {@var{h} =} gaussfir (@var{bt}, @var{nt}, @var{of})
##
## Design a lowpass Gaussian FIR pulse-shaping filter @var{h} with
## 3-dB bandwidth-symbol time product @var{bt}, half-span @var{nt} in
## symbol periods (default 3), and oversampling factor @var{of} (default 2).
##
## The returned filter @var{h} has length @code{2 * @var{nt} * @var{of} + 1}
## and is normalized to unit sum.
##
## Example:
## @example
## h = gaussfir (0.5, 3, 4);
## @end example
##
## @seealso{gaussdesign, rcosdesign}
## @end deftypefn

function h = gaussfir (bt, nt = 3, of = 2)

  if (nargin < 1 || nargin > 3)
    print_usage ();
  endif

  if (! isscalar (bt) || ! isreal (bt) || bt <= 0)
    error ("gaussfir: BT must be a positive real scalar");
  endif
  if (! isscalar (nt) || ! isreal (nt) || nt < 1 || nt != fix (nt))
    error ("gaussfir: NT must be a positive integer");
  endif
  if (! isscalar (of) || ! isreal (of) || of < 1 || of != fix (of))
    error ("gaussfir: OF must be a positive integer");
  endif

  h = gaussdesign (bt, 2 * nt, of);
  h = h / sum (h);

endfunction

%!demo
%! h = gaussfir (0.5, 3, 4);
%! stem (h);

%!error gaussfir ()
%!error gaussfir (0.5, 3, 2, 1)
%!error gaussfir (0)
%!error gaussfir (0.5, 0)
%!error gaussfir (0.5, 3, 0)

%!test
%! h = gaussfir (0.5, 3, 4);
%! assert (length (h), 2 * 3 * 4 + 1);
%! assert (sum (h), 1, 1e-12);
%! assert (h, fliplr (h), 1e-12);
