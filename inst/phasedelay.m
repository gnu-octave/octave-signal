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
## @deftypefn  {Function File} {[@var{phi}, @var{w}] =} phasedelay (@var{b})
## @deftypefnx {Function File} {[@var{phi}, @var{w}] =} phasedelay (@var{b}, @var{a})
## @deftypefnx {Function File} {[@var{phi}, @var{w}] =} phasedelay (@var{b}, @var{a}, @var{n})
## @deftypefnx {Function File} {[@var{phi}, @var{w}] =} phasedelay (@var{sos}, @dots{})
## @deftypefnx {Function File} {[@var{phi}, @var{w}] =} phasedelay (@dots{}, "whole")
## @deftypefnx {Function File} {[@var{phi}, @var{w}] =} phasedelay (@dots{}, @var{fs})
## @deftypefnx {Function File} {} phasedelay (@dots{})
##
## Compute the phase delay of a digital filter defined either by its
## numerator and denominator coefficients (@var{b} and @var{a}) or by its
## second-order sections matrix @var{sos}.
##
## The phase delay is defined as @code{-phi(w) / w}, where @code{phi(w)} is
## the unwrapped phase response in radians.  At @var{w} = 0, when
## @code{phi(0) = 0}, the phase delay equals the group delay.
##
## If @var{a} is omitted, the denominator is assumed to be 1.  If @var{n} is
## omitted, a value of 512 is assumed.  If @var{fs} is supplied, @var{w} is
## returned in Hz and the phase delay is expressed in seconds.
##
## With no output arguments, the phase delay is plotted.
##
## Example:
## @example
## [b, a] = butter (4, 0.4);
## phasedelay (b, a);
## @end example
##
## @seealso{phasez, grpdelay, freqz, zerophase}
## @end deftypefn

function [phi_out, w_out] = phasedelay (b, a = 1, n = 512, region = [], fs = [])

  if (nargin < 1 || nargin > 5)
    print_usage ();
  endif

  is_sos = (! isvector (b) && ismatrix (b) && columns (b) == 6);

  if (is_sos)
    ## Shift arguments since SOS takes no separate 'a'.
    if (nargin == 5)
      print_usage ();
    endif
    if (nargin >= 4)
      fs = region;
    endif
    if (nargin >= 3)
      region = n;
    else
      region = [];
    endif
    if (nargin >= 2)
      n = a;
    else
      n = 512;
    endif
    [b, a] = sos2tf (b);
  else
    if (! isvector (b))
      error ("phasedelay: B must be a vector or an SOS matrix");
    endif
    if (isempty (a))
      a = 1;
    elseif (! isvector (a))
      error ("phasedelay: A must be a vector");
    endif
  endif

  ## Disambiguate optional n, region ("whole"/"half"), and fs.
  if (nargin >= 3 && ! is_sos)
    if (ischar (n))
      if (nargin == 4)
        fs = region;
      elseif (nargin == 5)
        print_usage ();
      endif
      region = n;
      n = 512;
    elseif (nargin == 4 && ! ischar (region))
      fs = region;
      region = [];
    endif
  elseif (is_sos && nargin >= 2)
    if (ischar (n))
      if (nargin == 3)
        fs = region;
      elseif (nargin == 4)
        print_usage ();
      endif
      region = n;
      n = 512;
    elseif (nargin == 3 && ! ischar (region))
      fs = region;
      region = [];
    endif
  endif

  if (! isempty (region) && (! ischar (region) || ! any (strcmpi (region, {"whole", "half"}))))
    error ("phasedelay: REGION must be 'whole' or 'half'");
  endif

  if (! isempty (fs) && (! isscalar (fs) || ! isreal (fs) || fs <= 0))
    error ("phasedelay: FS must be a positive real scalar");
  endif

  if (isempty (fs))
    if (isempty (region))
      [h, w] = freqz (b, a, n);
    else
      [h, w] = freqz (b, a, n, region);
    endif
    omega = w;
  else
    if (isempty (region))
      [h, w] = freqz (b, a, n, fs);
    else
      [h, w] = freqz (b, a, n, region, fs);
    endif
    omega = 2 * pi * w;
  endif

  phi = unwrap (angle (h));
  pd = zeros (size (omega));

  nonzero = (omega != 0);
  pd(nonzero) = -phi(nonzero) ./ omega(nonzero);

  zero_idx = find (! nonzero);
  if (! isempty (zero_idx))
    ## At w = 0, if phi(0) == 0, phase delay equals group delay by L'Hopital.
    for k = zero_idx(:).'
      if (abs (phi(k)) < 1e-12)
        b_row = b(:).';
        a_row = a(:).';
        kb = 0:(length (b_row) - 1);
        ka = 0:(length (a_row) - 1);
        sb = sum (b_row);
        sa = sum (a_row);
        if (sb != 0 && sa != 0)
          pd_samples = real (sum (kb .* b_row) / sb - sum (ka .* a_row) / sa);
          if (isempty (fs))
            pd(k) = pd_samples;
          else
            pd(k) = pd_samples / fs;
          endif
        else
          pd(k) = NaN;
        endif
      else
        pd(k) = -sign (phi(k)) * Inf;
      endif
    endfor
  endif

  if (nargout == 0)
    if (isempty (fs))
      plot (w / pi, pd);
      xlabel ("Normalized Frequency (\\times\\pi rad/sample)");
      ylabel ("Phase delay (samples)");
    else
      plot (w, pd);
      xlabel ("Frequency (Hz)");
      ylabel ("Phase delay (s)");
    endif
    title ("Phase Delay");
    grid ("on");
  else
    phi_out = pd;
    w_out = w;
  endif

endfunction

%!demo
%! [b, a] = butter (4, 0.4);
%! phasedelay (b, a);

## Test input validation
%!error phasedelay ()
%!error phasedelay (1, 1, 512, "whole", 1000, 1)
%!error phasedelay (ones (2, 2))
%!error phasedelay (1, ones (2, 2))
%!error phasedelay (1, 1, 128, "invalid")
%!error phasedelay (1, 1, 128, "whole", -10)

%!test
%! ## Linear-phase FIR filter of order M has constant phase delay M/2.
%! b = fir1 (10, 0.5);
%! [pd, w] = phasedelay (b, 1, 256);
%! passband = (w < 0.4 * pi);
%! assert (pd(passband), 5 * ones (sum (passband), 1), 1e-10);

%!test
%! ## Pure delay z^-3 has phase delay 3 everywhere, including w = 0.
%! [pd, w] = phasedelay ([0 0 0 1], 1, 64);
%! assert (pd, 3 * ones (64, 1), 1e-12);
%! assert (w(1), 0);

%!test
%! ## SOS input matches tf input.
%! [b, a] = butter (4, 0.4);
%! sos = tf2sos (b, a);
%! [pd1, w1] = phasedelay (b, a, 128);
%! [pd2, w2] = phasedelay (sos, 128);
%! assert (pd1, pd2, 1e-10);
%! assert (w1, w2, 1e-12);

%!test
%! ## Frequency vector with Fs returns phase delay in seconds.
%! [pd, f] = phasedelay ([0 1], 1, 64, 1000);
%! assert (pd, 0.001 * ones (64, 1), 1e-12);
%! assert (f(end) < 500);

%!test
%! ## Evaluate at specific frequency vector w and f.
%! [pd1, w1] = phasedelay ([0 0 1], 1, [0 pi/4 pi/2]);
%! assert (w1, [0 pi/4 pi/2], 1e-12);
%! assert (pd1, [2 2 2], 1e-12);
%! [pd2, f2] = phasedelay ([0 0 1], 1, [0 100 200], 1000);
%! assert (f2, [0 100 200], 1e-12);
%! assert (pd2, 0.002 * ones (1, 3), 1e-12);
