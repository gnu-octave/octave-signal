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
## @deftypefn  {Function File} {@var{r} =} sfdr (@var{x})
## @deftypefnx {Function File} {@var{r} =} sfdr (@var{x}, @var{fs})
## @deftypefnx {Function File} {@var{r} =} sfdr (@var{x}, @var{fs}, @var{msd})
## @deftypefnx {Function File} {@var{r} =} sfdr (@var{pxx}, @var{f}, "psd")
## @deftypefnx {Function File} {[@var{r}, @var{spur}, @var{frq}] =} sfdr (@dots{})
## @deftypefnx {Function File} {} sfdr (@dots{})
##
## Compute the spurious-free dynamic range (SFDR) in decibels (dB) of a
## real sinusoidal signal @var{x}, or of a one-sided power spectral density
## estimate @var{pxx} with frequency vector @var{f}.
##
## @var{r} is the ratio (in dB) of the power of the fundamental component to
## the power of the strongest spurious component (spur) outside the DC and
## fundamental mainlobes (and at least @var{msd} Hz away from the fundamental,
## default 0).  Optional outputs @var{spur} and @var{frq} return the spur
## power in dB and its frequency in Hz.
##
## Example:
## @example
## fs = 1000;
## t = (0:999)' / fs;
## x = sin (2 * pi * 100 * t) + 0.01 * sin (2 * pi * 250 * t);
## [r, spur, frq] = sfdr (x, fs)
## @end example
##
## @seealso{snr, bandpower, periodogram}
## @end deftypefn

function [r, spur_db, frq] = sfdr (x, varargin)

  if (nargin < 1 || nargin > 3)
    print_usage ();
  endif

  if (! isnumeric (x) || ! isreal (x) || ! isvector (x) || isempty (x))
    error ("sfdr: X must be a non-empty real vector");
  endif

  is_psd = (nargin >= 2 && ischar (varargin{end}));
  fs = 1;
  msd = 0;

  if (is_psd)
    if (! strcmpi (varargin{end}, "psd") || nargin != 3)
      error ("sfdr: expected sfdr (pxx, f, 'psd')");
    endif
    pxx = x(:);
    f = varargin{1}(:);
    if (numel (pxx) != numel (f) || any (pxx < 0))
      error ("sfdr: PXX and F must be matching non-negative real vectors");
    endif
  else
    if (nargin >= 2)
      fs = varargin{1};
      if (! isscalar (fs) || ! isreal (fs) || fs <= 0)
        error ("sfdr: FS must be a positive real scalar");
      endif
    endif
    if (nargin == 3)
      msd = varargin{2};
      if (! isscalar (msd) || ! isreal (msd) || msd < 0)
        error ("sfdr: MSD must be a non-negative real scalar");
      endif
    endif
    x = x(:);
    N = length (x);
    win = kaiser (N, 38);
    [pxx, f] = periodogram (x - mean (x), win, max (256, N), fs);
  endif

  df = median (diff (f));
  half_bw = 6 * df;

  ## Locate fundamental peak (excluding DC).
  dc_mask = (f <= half_bw);
  pxx_search = pxx;
  pxx_search(dc_mask) = 0;
  [~, idx_fund] = max (pxx_search);
  f_fund = f(idx_fund);

  fund_mask = (abs (f - f_fund) <= max (half_bw, msd));
  spur_mask = ! dc_mask & ! fund_mask;

  ## Integrate power over mainlobe around fundamental and strongest spur.
  p_fund = sum (pxx(fund_mask)) * df;

  pxx_spur = pxx;
  pxx_spur(! spur_mask) = 0;
  [~, idx_spur] = max (pxx_spur);
  f_spur = f(idx_spur);

  spur_lobe = spur_mask & (abs (f - f_spur) <= half_bw);
  p_spur = sum (pxx(spur_lobe)) * df;

  r_val = 10 * log10 (p_fund / p_spur);
  spur_val = 10 * log10 (p_spur);

  if (nargout == 0)
    plot (f, 10 * log10 (max (pxx * df, eps)));
    hold ("on");
    plot (f_fund, 10 * log10 (max (pxx(idx_fund) * df, eps)), "go", "markersize", 8);
    plot (f_spur, 10 * log10 (max (pxx(idx_spur) * df, eps)), "rx", "markersize", 8);
    hold ("off");
    xlabel ("Frequency (Hz)");
    ylabel ("Power (dB)");
    title (sprintf ("SFDR = %.2f dB (Spur at %.2f Hz)", r_val, f_spur));
    grid ("on");
  else
    r = r_val;
    spur_db = spur_val;
    frq = f_spur;
  endif

endfunction

%!demo
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = sin (2 * pi * 100 * t) + 0.01 * sin (2 * pi * 250 * t);
%! sfdr (x, fs);

## Test input validation
%!error sfdr ()
%!error sfdr (1, 1, 1, 1)
%!error sfdr ([])
%!error sfdr ([1 1i])
%!error sfdr (1:10, -1)
%!error sfdr (1:10, 1, -1)
%!error sfdr (1:10, 1:10, "unknown")

%!test
%! ## Spur at -40 dBc (amplitude 0.01 at 250 Hz vs 1.0 at 100 Hz).
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = sin (2 * pi * 100 * t) + 0.01 * sin (2 * pi * 250 * t);
%! [r, spur, frq] = sfdr (x, fs);
%! assert (r, 40, 0.5);
%! assert (frq, 250, 2);
%! assert (spur, 10 * log10 (0.5 * 0.01^2), 0.5);

%!test
%! ## PSD input form.
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = sin (2 * pi * 120 * t) + 0.1 * sin (2 * pi * 300 * t);
%! [pxx, f] = periodogram (x, kaiser (length (x), 38), [], fs);
%! [r, ~, frq] = sfdr (pxx, f, "psd");
%! assert (r, 20, 0.5);
%! assert (frq, 300, 2);
