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
## @deftypefn  {Function File} {@var{dist} =} dtw (@var{x}, @var{y})
## @deftypefnx {Function File} {[@var{dist}, @var{ix}, @var{iy}] =} dtw (@var{x}, @var{y})
## @deftypefnx {Function File} {[@dots{}] =} dtw (@var{x}, @var{y}, @var{maxsamp})
## @deftypefnx {Function File} {[@dots{}] =} dtw (@dots{}, @var{metric})
## @deftypefnx {Function File} {} dtw (@dots{})
##
## Align two signals @var{x} and @var{y} using Dynamic Time Warping (DTW)
## and return the unnormalized alignment distance @var{dist} and optimal
## warping path indices @var{ix} and @var{iy} such that @code{x(ix)} and
## @code{y(iy)} are aligned.
##
## If @var{x} and @var{y} are matrices, they must have the same number of
## rows (features), and columns represent time instants.
##
## Optional @var{maxsamp} restricts the warping path to stay within
## @var{maxsamp} samples of the diagonal (@code{abs (i - j) <= maxsamp}).
##
## Optional @var{metric} specifies the local distance metric:
## @table @asis
## @item @qcode{"euclidean"} (default)
## Euclidean distance @code{norm (x(:, i) - y(:, j))}.
## @item @qcode{"squaredeuclidean"} or @qcode{"squared"}
## Squared Euclidean distance @code{sum ((x(:, i) - y(:, j)).^2)}.
## @item @qcode{"absolute"}
## Sum of absolute differences @code{sum (abs (x(:, i) - y(:, j)))}.
## @end table
##
## With no output arguments, the original and aligned signals are plotted.
##
## Example:
## @example
## x = [1 2 3 4 4 3 2 1];
## y = [1 1 2 3 4 3 2 1 1];
## [dist, ix, iy] = dtw (x, y);
## @end example
##
## @seealso{xcorr}
## @end deftypefn

function [dist, ix, iy] = dtw (x, y, varargin)

  if (nargin < 2 || nargin > 4)
    print_usage ();
  endif

  if (! isnumeric (x) || ! isnumeric (y) || isempty (x) || isempty (y))
    error ("dtw: X and Y must be non-empty numeric arrays");
  endif

  if (! ismatrix (x) || ! ismatrix (y))
    error ("dtw: X and Y must be vectors or 2-D matrices");
  endif

  maxsamp = Inf;
  metric = "euclidean";

  for k = 1:numel (varargin)
    arg = varargin{k};
    if (ischar (arg))
      metric = lower (arg);
    elseif (isnumeric (arg) && isscalar (arg))
      if (! isreal (arg) || arg < 0 || arg != fix (arg))
        error ("dtw: MAXSAMP must be a non-negative integer");
      endif
      maxsamp = arg;
    else
      error ("dtw: invalid optional argument");
    endif
  endfor

  if (! any (strcmp (metric, {"euclidean", "squaredeuclidean", "squared", "absolute"})))
    error ("dtw: unknown metric '%s'", metric);
  endif

  x_orig = x;
  y_orig = y;
  is_vec_x = isvector (x);
  is_vec_y = isvector (y);

  if (is_vec_x && is_vec_y)
    x = x(:).';
    y = y(:).';
  else
    if (rows (x) != rows (y))
      error ("dtw: matrix inputs X and Y must have the same number of rows");
    endif
  endif

  M = columns (x);
  N = columns (y);

  if (maxsamp < abs (M - N))
    error ("dtw: MAXSAMP must be at least abs (length (X) - length (Y))");
  endif

  ## Compute pairwise local distance matrix (M x N).
  switch (metric)
    case "euclidean"
      if (rows (x) == 1)
        dmat = abs (x.' - y);
      else
        dmat = zeros (M, N);
        for i = 1:M
          dmat(i, :) = sqrt (sum (abs (x(:, i) - y) .^ 2, 1));
        endfor
      endif
    case {"squaredeuclidean", "squared"}
      if (rows (x) == 1)
        dmat = abs (x.' - y) .^ 2;
      else
        dmat = zeros (M, N);
        for i = 1:M
          dmat(i, :) = sum (abs (x(:, i) - y) .^ 2, 1);
        endfor
      endif
    case "absolute"
      if (rows (x) == 1)
        dmat = abs (x.' - y);
      else
        dmat = zeros (M, N);
        for i = 1:M
          dmat(i, :) = sum (abs (x(:, i) - y), 1);
        endfor
      endif
  endswitch

  ## Dynamic programming accumulated cost matrix.
  D = Inf (M + 1, N + 1);
  D(1, 1) = 0;

  for i = 1:M
    j_min = max (1, i - maxsamp);
    j_max = min (N, i + maxsamp);
    for j = j_min:j_max
      D(i + 1, j + 1) = dmat(i, j) + min ([D(i, j), D(i + 1, j), D(i, j + 1)]);
    endfor
  endfor

  dist = D(M + 1, N + 1);

  ## Backtrack optimal warping path.
  i = M;
  j = N;
  px = zeros (M + N, 1);
  py = zeros (M + N, 1);
  len = 0;

  while (i > 0 && j > 0)
    len += 1;
    px(len) = i;
    py(len) = j;
    if (i == 1 && j == 1)
      break;
    endif
    [~, step] = min ([D(i, j), D(i + 1, j), D(i, j + 1)]);
    if (step == 1)
      i -= 1;
      j -= 1;
    elseif (step == 2)
      j -= 1;
    else
      i -= 1;
    endif
  endwhile

  ix_path = flipud (px(1:len));
  iy_path = flipud (py(1:len));

  if (nargout == 0)
    is_cplx = ! isreal (x) || ! isreal (y);
    if (is_cplx)
      subplot (2, 1, 1);
      plot3 (1:M, real (x(1, :)), imag (x(1, :)));
      hold ("on");
      plot3 (1:N, real (y(1, :)), imag (y(1, :)));
      hold ("off");
      xlabel ("Sample");
      ylabel ("Real");
      zlabel ("Imaginary");
      title ("Original Signals");
      grid ("on");
      subplot (2, 1, 2);
      t_al = 1:numel (ix_path);
      plot3 (t_al, real (x(1, ix_path)), imag (x(1, ix_path)));
      hold ("on");
      plot3 (t_al, real (y(1, iy_path)), imag (y(1, iy_path)));
      hold ("off");
      xlabel ("Sample");
      ylabel ("Real");
      zlabel ("Imaginary");
      title (sprintf ("Aligned Signals (Distance = %.4g)", dist));
      grid ("on");
    else
      subplot (2, 1, 1);
      plot (x_orig);
      hold ("on");
      plot (y_orig);
      hold ("off");
      title ("Original Signals");
      subplot (2, 1, 2);
      plot (x(:, ix_path).');
      hold ("on");
      plot (y(:, iy_path).');
      hold ("off");
      title (sprintf ("Aligned Signals (Distance = %.4g)", dist));
    endif
  else
    ix = ix_path;
    iy = iy_path;
  endif

endfunction

%!demo
%! t1 = 0:0.05:2*pi;
%! t2 = 0:0.04:2*pi;
%! x = sin (t1);
%! y = sin (t2 + 0.3);
%! dtw (x, y);

## Test input validation
%!error dtw ()
%!error dtw (1)
%!error dtw (1, 2, 3, 4, 5)
%!error dtw ([], 1:3)
%!error dtw (1:3, 1:5, 1)
%!error dtw (1:3, 1:3, -1)
%!error dtw (1:3, 1:3, "unknown")
%!error dtw (ones (2, 4), ones (3, 4))

%!test
%! ## Identical signals have zero distance and 1:N warping path.
%! x = [1 3 2 5 4];
%! [d, ix, iy] = dtw (x, x);
%! assert (d, 0);
%! assert (ix, (1:5)');
%! assert (iy, (1:5)');

%!test
%! ## Repeated sample aligns with zero distance.
%! x = [1 2 3 4];
%! y = [1 2 2 3 4];
%! [d, ix, iy] = dtw (x, y);
%! assert (d, 0);
%! assert (x(ix), y(iy));

%!test
%! ## Squared Euclidean and absolute metrics.
%! x = [0 2 0];
%! y = [0 0 0];
%! assert (dtw (x, y, "euclidean"), 2);
%! assert (dtw (x, y, "squaredeuclidean"), 4);
%! assert (dtw (x, y, "absolute"), 2);

%!test
%! ## Matrix input (2 features x time).
%! X = [0 1 2; 0 0 0];
%! Y = [0 1 1 2; 0 0 0 0];
%! [d, ix, iy] = dtw (X, Y);
%! assert (d, 0);
%! assert (X(:, ix), Y(:, iy));
