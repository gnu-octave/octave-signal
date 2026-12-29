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
## @deftypefn  {Function File} {[@var{f}, @var{g}] =} latcfilt (@var{k}, @var{x})
## @deftypefnx {Function File} {[@var{f}, @var{g}] =} latcfilt (@var{k}, @var{v}, @var{x})
## @deftypefnx {Function File} {[@var{f}, @var{g}, @var{zf}] =} latcfilt (@dots{}, "ic", @var{zi})
## @deftypefnx {Function File} {[@var{f}, @var{g}, @var{zf}] =} latcfilt (@dots{}, "ic", @var{zi}, @var{dim})
##
## Filter input signal @var{x} using a lattice (FIR) or lattice-ladder (IIR)
## filter structure defined by reflection coefficients @var{k} and optional
## ladder coefficients @var{v}.
##
## Optional @qcode{"ic"}, @var{zi} specifies initial filter states (of length
## @code{length (@var{k})}), and optional @var{dim} specifies the dimension
## along which to filter.  Optional third output @var{zf} returns the final
## filter states.
##
## Example:
## @example
## [b, a] = butter (3, 0.4);
## [k, v] = tf2latc (b, a);
## x = randn (100, 1);
## y = latcfilt (k, v, x);
## @end example
##
## @seealso{tf2latc, latc2tf, filter}
## @end deftypefn

function [f, g, zf] = latcfilt (k, varargin)

  if (nargin < 2 || nargin > 6)
    print_usage ();
  endif

  if (! isnumeric (k) || (! isempty (k) && ! isvector (k)))
    error ("latcfilt: K must be a numeric vector");
  endif
  k = k(:);
  M = length (k);

  zi = [];
  dim = [];

  ## Check for optional "ic", zi, [dim] at the end.
  args = varargin;
  ic_pos = [];
  for idx = 1:numel (args)
    if (ischar (args{idx}) && strcmpi (args{idx}, "ic"))
      ic_pos = idx;
      break;
    endif
  endfor

  if (! isempty (ic_pos))
    if (ic_pos + 1 > numel (args))
      error ("latcfilt: expected initial conditions ZI after 'ic'");
    endif
    zi = args{ic_pos + 1};
    if (ic_pos + 2 <= numel (args))
      dim = args{ic_pos + 2};
    endif
    args = args(1:(ic_pos - 1));
  endif

  if (numel (args) == 1)
    is_iir = false;
    x = args{1};
  elseif (numel (args) == 2)
    is_iir = true;
    v = args{1};
    x = args{2};
    if (! isnumeric (v) || ! isvector (v) || length (v) != M + 1)
      error ("latcfilt: V must be a numeric vector of length length (K) + 1");
    endif
    v = v(:);
  else
    print_usage ();
  endif

  if (! isnumeric (x) || isempty (x))
    error ("latcfilt: X must be a non-empty numeric vector or matrix");
  endif

  if (isempty (dim))
    if (isrow (x))
      dim = 2;
    else
      dim = 1;
    endif
  elseif (! isscalar (dim) || (dim != 1 && dim != 2))
    error ("latcfilt: DIM must be 1 or 2");
  endif

  if (dim == 2)
    x = x.';
  endif
  [N, C] = size (x);

  if (isempty (zi))
    zi_mat = zeros (M, C);
  elseif (isvector (zi) && numel (zi) == M)
    zi_mat = repmat (zi(:), 1, C);
  elseif (ismatrix (zi) && isequal (size (zi), [M, C]))
    zi_mat = zi;
  else
    error ("latcfilt: ZI must have length length (K)");
  endif

  f = zeros (N, C);
  g = zeros (N, C);
  zf = zeros (M, C);

  if (! is_iir)
    for col = 1:C
      state = [0; zi_mat(:, col)];
      for n = 1:N
        fg = x(n, col);
        gg = fg;
        prev_g = state(1);
        state(1) = gg;
        for m = 1:M
          f_next = fg + k(m) * prev_g;
          g_next = conj (k(m)) * fg + prev_g;
          prev_g = state(m + 1);
          state(m + 1) = g_next;
          fg = f_next;
          gg = g_next;
        endfor
        f(n, col) = fg;
        g(n, col) = gg;
      endfor
      zf(:, col) = state(2:(M + 1));
    endfor
  else
    for col = 1:C
      state = zi_mat(:, col);
      for n = 1:N
        f_m = x(n, col);
        g_m_out = 0;
        y_val = 0;
        for m = M:-1:1
          f_m = f_m - k(m) * state(m);
          g_next = state(m) + conj (k(m)) * f_m;
          if (m == M)
            g_m_out = g_next;
          endif
          y_val += v(m + 1) * g_next;
          if (m < M)
            state(m + 1) = g_next;
          endif
        endfor
        state(1) = f_m;
        y_val += v(1) * f_m;
        f(n, col) = y_val;
        g(n, col) = g_m_out;
      endfor
      zf(:, col) = state;
    endfor
  endif

  if (dim == 2)
    f = f.';
    g = g.';
  endif

endfunction

%!demo
%! [b, a] = butter (3, 0.4);
%! [k, v] = tf2latc (b, a);
%! x = randn (100, 1);
%! y = latcfilt (k, v, x);

%!error latcfilt ()
%!error latcfilt (0.5)
%!error latcfilt ([0.5 0.2], [1 2], 1:5)

%!test
%! ## FIR lattice output matches filter (b, 1, x).
%! b = [1, 0.5, -0.3, 0.2];
%! k = tf2latc (b);
%! x = randn (50, 1);
%! y_latc = latcfilt (k, x);
%! y_ref = filter (b, 1, x);
%! assert (y_latc, y_ref, 1e-12);

%!test
%! ## IIR lattice-ladder output and state continuation ("ic", zf).
%! [b, a] = butter (4, 0.4);
%! [k, v] = tf2latc (b, a);
%! x = randn (64, 1);
%! y_full = latcfilt (k, v, x);
%! [y1, ~, zf] = latcfilt (k, v, x(1:30));
%! [y2, ~] = latcfilt (k, v, x(31:64), "ic", zf);
%! assert ([y1; y2], y_full, 1e-12);
