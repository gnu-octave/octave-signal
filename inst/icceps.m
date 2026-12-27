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
## @deftypefn  {Function File} {@var{x} =} icceps (@var{xhat})
## @deftypefnx {Function File} {@var{x} =} icceps (@var{xhat}, @var{nd})
##
## Compute the inverse complex cepstrum of the real sequence @var{xhat}.
##
## Optional @var{nd} specifies the integer number of samples of circular
## delay to restore (default 0).
##
## Example:
## @example
## x = [1 0.5 0.25 0.125];
## xhat = cceps (x);
## xr = icceps (xhat)
## @end example
##
## @seealso{cceps, rceps}
## @end deftypefn

function x = icceps (xhat, nd = 0)

  if (nargin < 1 || nargin > 2)
    print_usage ();
  endif

  if (! isnumeric (xhat) || ! isreal (xhat) || ! isvector (xhat) || isempty (xhat))
    error ("icceps: XHAT must be a non-empty real vector");
  endif

  if (! isscalar (nd) || ! isreal (nd) || nd != fix (nd))
    error ("icceps: ND must be an integer scalar");
  endif

  log_spec = fft (xhat);
  x = real (ifft (exp (log_spec)));

  if (nd != 0)
    if (isrow (x))
      x = circshift (x, [0, nd]);
    else
      x = circshift (x, [nd, 0]);
    endif
  endif

endfunction

%!demo
%! x = [1 0.5 0.25 0.125];
%! xhat = cceps (x);
%! xr = icceps (xhat)

## Test input validation
%!error icceps ()
%!error icceps (1, 0, 1)
%!error icceps ([])
%!error icceps ([1 1i])
%!error icceps (1:4, 0.5)

%!test
%! ## Round-trip with standard complex cepstrum for minimum-phase sequence.
%! x = [1 0.5 0.25 0.125 0.0625];
%! F = fft (x);
%! xhat = real (ifft (log (abs (F)) + 1i * unwrap (angle (F))));
%! assert (icceps (xhat), x, 1e-12);
%! assert (icceps (xhat.'), x.', 1e-12);

%!test
%! ## Non-zero delay restoration.
%! x = [1 0.4 0.16 0 0 0];
%! F = fft (x);
%! xhat = real (ifft (log (abs (F)) + 1i * unwrap (angle (F))));
%! assert (icceps (xhat, 2), [0 0 1 0.4 0.16 0], 1e-12);
%! assert (icceps (xhat.', 2), [0; 0; 1; 0.4; 0.16; 0], 1e-12);
