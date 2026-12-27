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
## @deftypefn  {Function File} {@var{k} =} schurrc (@var{r})
## @deftypefnx {Function File} {[@var{k}, @var{e}] =} schurrc (@var{r})
##
## Compute reflection coefficients @var{k} from autocorrelation sequence
## @var{r} using the Schur algorithm.
##
## If @var{r} is a matrix, @code{schurrc} operates independently on each
## column.  Optional output @var{e} returns the final prediction error
## variance for each column.
##
## Example:
## @example
## r = [4; 2; 1; 0.5];
## [k, e] = schurrc (r)
## @end example
##
## @seealso{levinson, poly2rc, rc2poly, ac2rc}
## @end deftypefn

function [k, e] = schurrc (R)

  if (nargin != 1)
    print_usage ();
  endif

  if (! isnumeric (R) || isempty (R))
    error ("schurrc: R must be a non-empty numeric vector or matrix");
  endif

  if (isvector (R))
    R = R(:);
  endif

  [N, M] = size (R);
  p = N - 1;
  k = zeros (p, M);
  e = zeros (1, M);

  for m = 1:M
    r = R(:, m);
    if (r(1) == 0)
      error ("schurrc: zero-lag autocorrelation R(1) must be non-zero");
    endif
    ## Initialize Schur generator matrix G (2 x N).
    G = [r.'; 0, r(1:(N - 1)).'];
    for stage = 1:p
      km = -G(1, stage + 1) / G(2, stage + 1);
      k(stage, m) = km;
      idx = (stage + 1):N;
      g1 = G(1, idx) + km * G(2, idx);
      g2 = conj (km) * G(1, idx) + G(2, idx);
      G(1, idx) = g1;
      G(2, idx) = g2;
      if (stage < p)
        G(2, (stage + 2):N) = G(2, (stage + 1):(N - 1));
      endif
    endfor
    e(m) = real (G(2, N));
  endfor

  if (M == 1)
    e = e(1);
  endif

endfunction

%!demo
%! r = [4; 2; 1; 0.5];
%! [k, e] = schurrc (r)

%!error schurrc ()
%!error schurrc (1, 2)
%!error schurrc ([])
%!error schurrc ([0 1])

%!test
%! ## Matches levinson reflection coefficients and final prediction error.
%! r = [4; 2; 1; 0.5; 0.25];
%! [~, e_lev, k_lev] = levinson (r);
%! [k, e] = schurrc (r);
%! assert (k, k_lev, 1e-12);
%! assert (e, e_lev, 1e-12);
