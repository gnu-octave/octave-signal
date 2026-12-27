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
## @deftypefn  {Function File} {@var{E} =} dpss (@var{n})
## @deftypefnx {Function File} {@var{E} =} dpss (@var{n}, @var{nw})
## @deftypefnx {Function File} {@var{E} =} dpss (@var{n}, @var{nw}, @var{k})
## @deftypefnx {Function File} {[@var{E}, @var{V}] =} dpss (@dots{})
##
## Compute the Discrete Prolate Spheroidal Sequences (Slepian sequences)
## of length @var{n} and time-halfbandwidth product @var{nw} (default 4).
##
## @var{E} is an @var{n}-by-@var{k} matrix whose columns are the first
## @var{k} orthonormal Slepian tapers (default @code{2 * @var{nw}}, capped at
## @var{n}).  Optional output @var{V} is a @var{k}-by-1 vector of spectral
## energy concentrations in the frequency band @code{[-nw/n, nw/n]}.
##
## Example:
## @example
## [E, V] = dpss (64, 3);
## @end example
##
## @seealso{pmtm, kaiser}
## @end deftypefn

function [E, V] = dpss (n, nw = 4, k = [])

  if (nargin < 1 || nargin > 3)
    print_usage ();
  endif

  if (! isscalar (n) || ! isreal (n) || n < 1 || n != fix (n))
    error ("dpss: N must be a positive integer");
  endif
  if (! isscalar (nw) || ! isreal (nw) || nw <= 0 || nw >= n / 2)
    error ("dpss: NW must be a real scalar in (0, N/2)");
  endif

  if (isempty (k))
    k = min (n, max (1, round (2 * nw)));
  elseif (! isscalar (k) || ! isreal (k) || k < 1 || k != fix (k) || k > n)
    error ("dpss: K must be an integer in [1, N]");
  endif

  if (n == 1)
    E = 1;
    V = 2 * nw;
    return;
  endif

  ## Slepian's symmetric tridiagonal matrix T (commutes with sinc kernel).
  W = nw / n;
  idx = (0:(n - 1))';
  diag_vals = (((n - 1) / 2 - idx) .^ 2) * cos (2 * pi * W);
  off_idx = (1:(n - 1))';
  off_vals = off_idx .* (n - off_idx) / 2;

  T = diag (diag_vals) + diag (off_vals, 1) + diag (off_vals, -1);
  [vecs, vals] = eig (T);
  [~, order] = sort (diag (vals), "descend");
  E = vecs(:, order(1:k));

  ## Enforce standard sign convention and unit l2 norm.
  ramp = ((n - 1) / 2 : -1 : -(n - 1) / 2)';
  for m = 1:k
    col = E(:, m) / norm (E(:, m));
    if (mod (m, 2) == 1)
      if (sum (col) < 0)
        col = -col;
      endif
    else
      if (dot (ramp, col) < 0)
        col = -col;
      endif
    endif
    E(:, m) = col;
  endfor

  if (nargout >= 2)
    ## Compute exact spectral concentrations via sinc kernel C.
    [I, J] = ndgrid (1:n, 1:n);
    diff_ij = I - J;
    C = 2 * W * sinc (2 * W * diff_ij);
    V = zeros (k, 1);
    for m = 1:k
      V(m) = real (E(:, m)' * C * E(:, m));
    endfor
  endif

endfunction

%!demo
%! [E, V] = dpss (64, 3);
%! plot (E);

## Test input validation
%!error dpss ()
%!error dpss (64, 3, 2, 1)
%!error dpss (0, 3)
%!error dpss (10, 5)
%!error dpss (10, 2, 11)

%!test
%! ## Orthonormality and energy concentration in (0, 1).
%! [E, V] = dpss (64, 3);
%! assert (size (E), [64, 6]);
%! assert (E' * E, eye (6), 1e-10);
%! assert (all (V > 0 & V < 1));
%! assert (issorted (flipud (V)));
%! assert (V(1) > 0.999);
