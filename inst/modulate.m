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
## @deftypefn  {Function File} {@var{y} =} modulate (@var{x}, @var{fc}, @var{fs})
## @deftypefnx {Function File} {@var{y} =} modulate (@var{x}, @var{fc}, @var{fs}, @var{method})
## @deftypefnx {Function File} {@var{y} =} modulate (@var{x}, @var{fc}, @var{fs}, @var{method}, @var{opt})
## @deftypefnx {Function File} {[@var{y}, @var{t}] =} modulate (@dots{})
##
## Modulate real message signal @var{x} onto a carrier of frequency @var{fc}
## (in Hz) sampled at @var{fs} (in Hz).
##
## Supported @var{method} strings:
## @table @asis
## @item @qcode{"am"} or @qcode{"amdsb-sc"} (default)
## Double-sideband suppressed-carrier AM.
## @item @qcode{"amdsb-tc"}
## Double-sideband transmitted-carrier AM with optional offset @var{opt}
## (default @code{-min (x(:))}).
## @item @qcode{"amssb"}
## Single-sideband AM (using @code{hilbert}).
## @item @qcode{"fm"}
## Frequency modulation with optional modulation index @var{opt} (default 1).
## @item @qcode{"pm"}
## Phase modulation with optional deviation constant @var{opt} (default 1).
## @item @qcode{"qam"}
## Quadrature amplitude modulation with in-phase @var{x} and quadrature
## @var{opt}.
## @end table
##
## Example:
## @example
## fs = 8000;
## t = (0:799)' / fs;
## x = cos (2 * pi * 100 * t);
## y = modulate (x, 1000, fs, "fm", 0.2);
## @end example
##
## @seealso{demod, hilbert}
## @end deftypefn

function [y, t] = modulate (x, fc, fs, method = "am", opt = [])

  if (nargin < 3 || nargin > 5)
    print_usage ();
  endif

  if (! isnumeric (x) || ! isreal (x) || isempty (x))
    error ("modulate: X must be a non-empty real vector or matrix");
  endif
  if (! isscalar (fc) || ! isreal (fc) || fc <= 0)
    error ("modulate: FC must be a positive real scalar");
  endif
  if (! isscalar (fs) || ! isreal (fs) || fs <= 0 || fs < 2 * fc)
    error ("modulate: FS must be at least 2 * FC");
  endif
  if (! ischar (method))
    error ("modulate: METHOD must be a string");
  endif

  is_row_vec = isrow (x);
  if (is_row_vec)
    x = x(:);
  endif
  N = rows (x);
  t_vec = (0:(N - 1))' / fs;

  method = lower (method);
  switch (method)
    case {"am", "amdsb-sc"}
      y = x .* cos (2 * pi * fc * t_vec);
    case "amdsb-tc"
      if (isempty (opt))
        opt = -min (x(:));
      endif
      y = (x + opt) .* cos (2 * pi * fc * t_vec);
    case "amssb"
      xh = imag (hilbert (x));
      if (! isempty (opt) && strcmpi (opt, "upper"))
        y = x .* cos (2 * pi * fc * t_vec) - xh .* sin (2 * pi * fc * t_vec);
      else
        y = x .* cos (2 * pi * fc * t_vec) + xh .* sin (2 * pi * fc * t_vec);
      endif
    case "fm"
      if (isempty (opt))
        opt = 1;
      endif
      y = cos (2 * pi * fc * t_vec + opt * cumsum (x, 1));
    case "pm"
      if (isempty (opt))
        opt = 1;
      endif
      y = cos (2 * pi * fc * t_vec + opt * x);
    case "qam"
      if (isempty (opt))
        error ("modulate: QAM requires quadrature signal OPT");
      endif
      if (isrow (opt))
        opt = opt(:);
      endif
      if (! isequal (size (x), size (opt)))
        error ("modulate: X and OPT must have the same size for QAM");
      endif
      y = x .* cos (2 * pi * fc * t_vec) + opt .* sin (2 * pi * fc * t_vec);
    otherwise
      error ("modulate: unknown method '%s'", method);
  endswitch

  if (is_row_vec)
    y = y.';
    t_vec = t_vec.';
  endif
  t = t_vec;

endfunction

%!demo
%! fs = 8000;
%! t = (0:799)' / fs;
%! x = cos (2 * pi * 100 * t);
%! y = modulate (x, 1000, fs, "am");

%!error modulate ()
%!error modulate (1:10, 100)
%!error modulate (1:10, 100, 150)
%!error modulate (1:10, 100, 1000, "unknown")

%!test
%! fs = 8000;
%! t = (0:799)' / fs;
%! x = cos (2 * pi * 100 * t);
%! [y, tout] = modulate (x, 1000, fs, "am");
%! assert (tout, t, 1e-12);
%! assert (y, x .* cos (2 * pi * 1000 * t), 1e-12);
