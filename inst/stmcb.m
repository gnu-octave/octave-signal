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
## @deftypefn  {Function File} {[@var{b}, @var{a}] =} stmcb (@var{h}, @var{nb}, @var{na})
## @deftypefnx {Function File} {[@var{b}, @var{a}] =} stmcb (@var{y}, @var{x}, @var{nb}, @var{na})
## @deftypefnx {Function File} {[@var{b}, @var{a}] =} stmcb (@dots{}, @var{niter})
## @deftypefnx {Function File} {[@var{b}, @var{a}] =} stmcb (@dots{}, @var{niter}, @var{ai})
##
## Compute a linear IIR model (@var{b}, @var{a}) of numerator order @var{nb}
## and denominator order @var{na} using Steiglitz-McBride iteration.
##
## When called with an impulse response @var{h}, @code{stmcb} models the
## impulse response @var{h}.  When called with output @var{y} and input
## @var{x}, it identifies the system mapping @var{x} to @var{y}.
## Optional @var{niter} specifies the number of iterations (default 5),
## and @var{ai} specifies an initial denominator polynomial.
##
## Example:
## @example
## [b0, a0] = butter (6, 0.2);
## h = impz (b0, a0, 100);
## [b, a] = stmcb (h, 4, 4);
## @end example
##
## @seealso{prony, lpc, impz}
## @end deftypefn

function [b, a] = stmcb (u_in, varargin)

  if (nargin < 3 || nargin > 6)
    print_usage ();
  endif

  if (! isnumeric (u_in) || ! isvector (u_in) || isempty (u_in))
    error ("stmcb: input signal must be a non-empty numeric vector");
  endif
  u_in = u_in(:);
  N = length (u_in);

  ## Disambiguate stmcb(h, nb, na, ...) vs stmcb(y, x, nb, na, ...).
  if (isvector (varargin{1}) && length (varargin{1}) == N && nargin >= 4)
    y = u_in;
    x = varargin{1}(:);
    nb = varargin{2};
    na = varargin{3};
    rest = varargin(4:end);
  else
    y = u_in;
    x = [1; zeros(N - 1, 1)];
    nb = varargin{1};
    na = varargin{2};
    rest = varargin(3:end);
  endif

  if (! isscalar (nb) || ! isreal (nb) || nb < 0 || nb != fix (nb))
    error ("stmcb: NB must be a non-negative integer");
  endif
  if (! isscalar (na) || ! isreal (na) || na < 0 || na != fix (na))
    error ("stmcb: NA must be a non-negative integer");
  endif

  niter = 5;
  a = [];
  if (numel (rest) >= 1 && ! isempty (rest{1}))
    niter = rest{1};
    if (! isscalar (niter) || ! isreal (niter) || niter < 1 || niter != fix (niter))
      error ("stmcb: NITER must be a positive integer");
    endif
  endif
  if (numel (rest) >= 2 && ! isempty (rest{2}))
    a = rest{2}(:).';
  endif

  if (isempty (a))
    if (isequal (x, [1; zeros(N - 1, 1)]))
      [~, a] = prony (y, 0, na);
    else
      a = [1, zeros(1, na)];
    endif
  endif

  for iter = 1:niter
    yf = filter (1, a, y);
    xf = filter (1, a, x);

    ## Build regression matrix: [xf(n), ..., xf(n-nb), -yf(n-1), ..., -yf(n-na)]
    X_mat = zeros (N, nb + 1);
    for k = 0:nb
      if (k < N)
        X_mat((k + 1):N, k + 1) = xf(1:(N - k));
      endif
    endfor

    Y_mat = zeros (N, na);
    for k = 1:na
      if (k < N)
        Y_mat((k + 1):N, k) = -yf(1:(N - k));
      endif
    endfor

    theta = [X_mat, Y_mat] \ yf;
    b = theta(1:(nb + 1)).';
    if (na > 0)
      a = [1, theta((nb + 2):end).'];
    else
      a = 1;
    endif
  endfor

endfunction

%!demo
%! [b0, a0] = butter (6, 0.2);
%! h = impz (b0, a0, 100);
%! [b, a] = stmcb (h, 4, 4);

%!error stmcb ()
%!error stmcb (1:10, 2)
%!error stmcb ([], 2, 2)
%!error stmcb (1:10, -1, 2)

%!test
%! ## Exact recovery of an IIR filter from its impulse response.
%! [b0, a0] = butter (3, 0.4);
%! h = impz (b0, a0, 50);
%! [b, a] = stmcb (h, 3, 3);
%! assert (b, b0, 1e-8);
%! assert (a, a0, 1e-8);

%!test
%! ## System identification from input-output pair (y, x).
%! randn ("state", 0);
%! [b0, a0] = butter (2, 0.3);
%! x = randn (100, 1);
%! y = filter (b0, a0, x);
%! [b, a] = stmcb (y, x, 2, 2, 8);
%! assert (b, b0, 1e-6);
%! assert (a, a0, 1e-6);
