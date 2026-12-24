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
##
## Filter input signal @var{x} using a lattice (FIR) or lattice-ladder (IIR)
## filter structure defined by reflection coefficients @var{k} and optional
## ladder coefficients @var{v}.
##
## For FIR lattice (@code{latcfilt (@var{k}, @var{x})}), @var{f} is the
## forward prediction output and @var{g} is the backward prediction output.
## For IIR lattice-ladder (@code{latcfilt (@var{k}, @var{v}, @var{x})}),
## @var{f} is the lattice-ladder output and @var{g} is the allpass output.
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

function [f, g] = latcfilt (k, varargin)

  if (nargin < 2 || nargin > 3)
    print_usage ();
  endif

  if (! isnumeric (k) || (! isempty (k) && ! isvector (k)))
    error ("latcfilt: K must be a numeric vector");
  endif
  k = k(:);
  M = length (k);

  if (nargin == 2)
    is_iir = false;
    x = varargin{1};
  else
    is_iir = true;
    v = varargin{1};
    x = varargin{2};
    if (! isnumeric (v) || ! isvector (v) || length (v) != M + 1)
      error ("latcfilt: V must be a numeric vector of length length (K) + 1");
    endif
    v = v(:);
  endif

  if (! isnumeric (x) || isempty (x))
    error ("latcfilt: X must be a non-empty numeric vector or matrix");
  endif

  is_row_vec = isrow (x);
  if (is_row_vec)
    x = x(:);
  endif
  [N, C] = size (x);

  f = zeros (N, C);
  g = zeros (N, C);

  if (! is_iir)
    ## FIR lattice filter.
    for col = 1:C
      state = zeros (M + 1, 1);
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
    endfor
  else
    ## IIR lattice-ladder filter.
    for col = 1:C
      state = zeros (M, 1);
      for n = 1:N
        f_val = x(n, col);
        for m = M:-1:1
          f_val = f_val - k(m) * state(m);
        endfor
        ## Compute backward states and ladder output.
        g_curr = f_val;
        y_val = v(1) * f_val;
        ## Update states from stage 1 to M.
        f_stage = f_val;
        state_new = zeros (M, 1);
        for m = 1:M
          ## f_{m-1} = f_m - k_m * g_{m-1}(n-1) -> forward was already computed:
        endfor
        ## Standard IIR lattice-ladder recursion (reverse stage sweep):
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
    endfor
  endif

  if (is_row_vec)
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
%! ## IIR lattice-ladder output matches filter (b, a, x).
%! [b, a] = butter (4, 0.4);
%! [k, v] = tf2latc (b, a);
%! x = randn (64, 1);
%! y_latc = latcfilt (k, v, x);
%! y_ref = filter (b, a, x);
%! assert (y_latc, y_ref, 1e-10);
