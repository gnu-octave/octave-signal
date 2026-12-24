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
## @deftypefn  {Function File} {@var{b} =} firgr (@var{n}, @var{f}, @var{a})
## @deftypefnx {Function File} {@var{b} =} firgr (@var{n}, @var{f}, @var{a}, @var{w})
## @deftypefnx {Function File} {@var{b} =} firgr (@var{n}, @var{f}, @var{a}, @var{w}, @var{ftype})
## @deftypefnx {Function File} {@var{b} =} firgr ("minorder", @var{f}, @var{a}, @var{dev})
## @deftypefnx {Function File} {[@var{b}, @var{err}, @var{res}] =} firgr (@dots{})
##
## Design an optimal equiripple linear-phase FIR filter using the
## generalized Parks-McClellan (Remez exchange) algorithm.
##
## When @var{n} is a non-negative integer, @code{firgr} designs an
## order-@var{n} filter via @code{firpm}.  When @var{n} is @qcode{"minorder"}
## (or @qcode{"mineven"} / @qcode{"minodd"}), @code{firgr} finds the minimum
## filter order meeting the band ripple tolerances @var{dev}.
##
## Example:
## @example
## b = firgr (20, [0 0.3 0.4 1], [1 1 0 0]);
## b_min = firgr ("minorder", [0 0.3 0.4 1], [1 1 0 0], [0.02 0.01]);
## @end example
##
## @seealso{firpm, firpmord, cfirpm, fircls}
## @end deftypefn

function [b, err, res] = firgr (n, f, a, varargin)

  if (nargin < 3)
    print_usage ();
  endif

  if (ischar (n))
    mode = lower (n);
    if (! any (strcmp (mode, {"minorder", "mineven", "minodd"})))
      error ("firgr: unknown order mode '%s'", n);
    endif
    if (nargin < 4)
      error ("firgr: DEV must be supplied for '%s'", n);
    endif
    dev = varargin{1};
    rest = varargin(2:end);
    nbands = numel (f) / 2;
    if (! isnumeric (dev) || ! isreal (dev) || numel (dev) != nbands || any (dev <= 0))
      error ("firgr: DEV must be a positive real vector of length length(F)/2");
    endif

    w = 1 ./ dev(:).';
    step = ifelse (strcmp (mode, "minorder"), 1, 2);
    n_start = 4;
    if (strcmp (mode, "minodd"))
      n_start = 5;
    endif

    ## Search for minimum order meeting all ripple tolerances.
    n_curr = n_start;
    b_best = [];
    err_best = Inf;
    for k = 1:100
      try
        [b_try, err_try] = firpm (n_curr, f, a, w, rest{:});
        if (err_try <= 1.0)
          b_best = b_try;
          err_best = err_try;
          break;
        endif
      catch
      end_try_catch
      n_curr += step;
    endfor
    if (isempty (b_best))
      error ("firgr: failed to converge for minimum order");
    endif
    b = b_best;
    err = err_best;
    res = struct ("order", n_curr);
    return;
  endif

  if (! isscalar (n) || ! isreal (n) || n < 0 || n != fix (n))
    error ("firgr: N must be a non-negative integer or 'minorder'");
  endif

  [b, err] = firpm (n, f, a, varargin{:});
  res = struct ("order", n);

endfunction

%!demo
%! b = firgr ("minorder", [0 0.3 0.4 1], [1 1 0 0], [0.02 0.01]);
%! freqz (b, 1);

%!error firgr ()
%!error firgr (10, [0 1])
%!error firgr ("unknown", [0 0.3 0.4 1], [1 1 0 0], [0.02 0.01])

%!test
%! ## Fixed-order matches firpm.
%! [b1, e1] = firgr (20, [0 0.3 0.4 1], [1 1 0 0]);
%! [b2, e2] = firpm (20, [0 0.3 0.4 1], [1 1 0 0]);
%! assert (b1, b2, 1e-12);
%! assert (e1, e2, 1e-12);

%!test
%! ## Minimum-order design meets passband and stopband ripple specs.
%! b = firgr ("minorder", [0 0.3 0.4 1], [1 1 0 0], [0.05 0.02]);
%! [h, w] = freqz (b, 1, 512);
%! mag = abs (h);
%! assert (all (abs (mag(w <= 0.3 * pi) - 1) <= 0.05 + 1e-3));
%! assert (all (mag(w >= 0.4 * pi) <= 0.02 + 1e-3));
