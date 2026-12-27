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
## @deftypefn  {Function File} {@var{x} =} demod (@var{y}, @var{fc}, @var{fs})
## @deftypefnx {Function File} {@var{x} =} demod (@var{y}, @var{fc}, @var{fs}, @var{method})
## @deftypefnx {Function File} {@var{x} =} demod (@var{y}, @var{fc}, @var{fs}, @var{method}, @var{opt})
## @deftypefnx {Function File} {[@var{x1}, @var{x2}] =} demod (@var{y}, @var{fc}, @var{fs}, "qam")
##
## Demodulate a carrier-modulated signal @var{y} with carrier frequency
## @var{fc} (in Hz) and sample rate @var{fs} (in Hz).
##
## Supported @var{method} strings match @code{modulate}: @qcode{"am"} /
## @qcode{"amdsb-sc"} (default), @qcode{"amdsb-tc"}, @qcode{"amssb"},
## @qcode{"fm"}, @qcode{"pm"}, and @qcode{"qam"}.
##
## Example:
## @example
## fs = 8000;
## t = (0:799)' / fs;
## s = cos (2 * pi * 100 * t);
## y = modulate (s, 1000, fs, "fm", 0.2);
## x = demod (y, 1000, fs, "fm", 0.2);
## @end example
##
## @seealso{modulate, butter, filtfilt}
## @end deftypefn

function [x, x2] = demod (y, fc, fs, method = "am", opt = [])

  if (nargin < 3 || nargin > 5)
    print_usage ();
  endif

  if (! isnumeric (y) || ! isreal (y) || isempty (y))
    error ("demod: Y must be a non-empty real vector or matrix");
  endif
  if (! isscalar (fc) || ! isreal (fc) || fc <= 0)
    error ("demod: FC must be a positive real scalar");
  endif
  if (! isscalar (fs) || ! isreal (fs) || fs <= 0 || fs < 2 * fc)
    error ("demod: FS must be at least 2 * FC");
  endif
  if (! ischar (method))
    error ("demod: METHOD must be a string");
  endif

  is_row_vec = isrow (y);
  if (is_row_vec)
    y = y(:);
  endif
  N = rows (y);
  t = (0:(N - 1))' / fs;

  [b_lp, a_lp] = butter (5, min (0.99, (fc * 2) / fs));

  method = lower (method);
  x2_val = [];

  switch (method)
    case {"am", "amdsb-sc", "amssb"}
      z = 2 * y .* cos (2 * pi * fc * t);
      x = filtfilt (b_lp, a_lp, z);
    case "amdsb-tc"
      if (isempty (opt))
        opt = 0;
      endif
      z = 2 * y .* cos (2 * pi * fc * t);
      x = filtfilt (b_lp, a_lp, z) - opt;
    case "fm"
      if (isempty (opt))
        opt = 1;
      endif
      ## Quadrature baseband downconversion followed by phase differentiation.
      zq = y .* exp (-1i * 2 * pi * fc * t);
      zq = filtfilt (b_lp, a_lp, real (zq)) + 1i * filtfilt (b_lp, a_lp, imag (zq));
      ph = unwrap (angle (zq));
      x = [0; diff(ph, 1, 1)] / opt;
    case "pm"
      if (isempty (opt))
        opt = 1;
      endif
      zq = y .* exp (-1i * 2 * pi * fc * t);
      zq = filtfilt (b_lp, a_lp, real (zq)) + 1i * filtfilt (b_lp, a_lp, imag (zq));
      x = unwrap (angle (zq)) / opt;
    case "qam"
      zi = 2 * y .* cos (2 * pi * fc * t);
      zq = 2 * y .* sin (2 * pi * fc * t);
      x = filtfilt (b_lp, a_lp, zi);
      x2_val = filtfilt (b_lp, a_lp, zq);
    otherwise
      error ("demod: unknown method '%s'", method);
  endswitch

  if (is_row_vec)
    x = x.';
    if (! isempty (x2_val))
      x2_val = x2_val.';
    endif
  endif
  x2 = x2_val;

endfunction

%!demo
%! fs = 8000;
%! t = (0:799)' / fs;
%! s = cos (2 * pi * 100 * t);
%! y = modulate (s, 1000, fs, "fm", 0.2);
%! x = demod (y, 1000, fs, "fm", 0.2);

%!error demod ()
%!error demod (1:10, 100)
%!error demod (1:10, 100, 150)
%!error demod (1:10, 100, 1000, "unknown")

%!test
%! ## AM round-trip.
%! fs = 8000;
%! t = (0:799)' / fs;
%! s = cos (2 * pi * 100 * t);
%! y = modulate (s, 1000, fs, "am");
%! x = demod (y, 1000, fs, "am");
%! assert (x(100:700), s(100:700), 0.05);

%!test
%! ## FM round-trip.
%! fs = 8000;
%! t = (0:799)' / fs;
%! s = cos (2 * pi * 100 * t);
%! y = modulate (s, 1500, fs, "fm", 0.2);
%! x = demod (y, 1500, fs, "fm", 0.2);
%! assert (x(100:700), s(100:700), 0.05);
