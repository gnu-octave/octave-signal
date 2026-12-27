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
## @deftypefn  {Function File} {[@var{hr}, @var{w}] =} zerophase (@var{b})
## @deftypefnx {Function File} {[@var{hr}, @var{w}] =} zerophase (@var{b}, @var{a})
## @deftypefnx {Function File} {[@var{hr}, @var{w}] =} zerophase (@var{b}, @var{a}, @var{n})
## @deftypefnx {Function File} {[@var{hr}, @var{w}] =} zerophase (@var{sos}, @dots{})
## @deftypefnx {Function File} {[@var{hr}, @var{w}] =} zerophase (@dots{}, "whole")
## @deftypefnx {Function File} {[@var{hr}, @var{w}] =} zerophase (@dots{}, @var{fs})
## @deftypefnx {Function File} {[@var{hr}, @var{w}, @var{phi}] =} zerophase (@dots{})
## @deftypefnx {Function File} {} zerophase (@dots{})
##
## Compute the zero-phase response @var{hr} of a digital filter defined either
## by its numerator and denominator coefficients (@var{b} and @var{a}) or by its
## second-order sections matrix @var{sos}.
##
## The frequency response satisfies @code{H(w) = hr(w) * exp (j * phi(w))},
## where @var{hr} is real-valued and @var{phi} is the continuous phase response
## @iftex
## without @math{\pi} jumps at sign reversals.
## @math{\pi}
## @end iftex
## @ifnottex
## without π jumps at sign reversals.
## @end ifnottex
##
## If @var{a} is omitted, the denominator is assumed to be 1.  If @var{n} is
## omitted, a value of 512 is assumed.  If @var{fs} is supplied, @var{w} is
## returned in Hz.
##
## With no output arguments, the zero-phase response is plotted.
##
## Example:
## @example
## b = fir1 (10, 0.5);
## zerophase (b);
## @end example
##
## @seealso{freqz, phasez, phasedelay, grpdelay}
## @end deftypefn

function [hr_out, w_out, phi_out] = zerophase (b, a = 1, n = 512, region = [], fs = [])

  if (nargin < 1 || nargin > 5)
    print_usage ();
  endif

  is_sos = (! isvector (b) && ismatrix (b) && columns (b) == 6);

  if (is_sos)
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
      error ("zerophase: B must be a vector or an SOS matrix");
    endif
    if (isempty (a))
      a = 1;
    elseif (! isvector (a))
      error ("zerophase: A must be a vector");
    endif
  endif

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
    error ("zerophase: REGION must be 'whole' or 'half'");
  endif

  if (! isempty (fs) && (! isscalar (fs) || ! isreal (fs) || fs <= 0))
    error ("zerophase: FS must be a positive real scalar");
  endif

  if (isempty (fs))
    if (isempty (region))
      [h, w] = freqz (b, a, n);
    else
      [h, w] = freqz (b, a, n, region);
    endif
  else
    if (isempty (region))
      [h, w] = freqz (b, a, n, fs);
    else
      [h, w] = freqz (b, a, n, region, fs);
    endif
  endif

  ## Doubling the angle turns +/-pi sign-reversal jumps into +/-2*pi jumps
  ## so unwrap recovers the continuous phase without pi discontinuities.
  phi = unwrap (2 * angle (h)) / 2;

  ## Anchor phase at DC (w = 0) to 0 when H(0) is real negative.
  if (! isempty (w) && w(1) == 0 && abs (imag (h(1))) < 1e-12 && real (h(1)) < 0)
    phi = phi - pi;
  endif

  hr = real (h .* exp (-1i * phi));

  if (nargout == 0)
    if (isempty (fs))
      plot (w / pi, hr);
      xlabel ("Normalized Frequency (\\times\\pi rad/sample)");
    else
      plot (w, hr);
      xlabel ("Frequency (Hz)");
    endif
    ylabel ("Zero-phase response");
    title ("Zero-Phase Response");
    grid ("on");
  else
    hr_out = hr;
    w_out = w;
    phi_out = phi;
  endif

endfunction

%!demo
%! b = fir1 (16, 0.4);
%! zerophase (b);

## Test input validation
%!error zerophase ()
%!error zerophase (1, 1, 512, "whole", 1000, 1)
%!error zerophase (ones (2, 2))
%!error zerophase (1, ones (2, 2))
%!error zerophase (1, 1, 128, "invalid")
%!error zerophase (1, 1, 128, "whole", -10)

%!test
%! ## Symmetric Type 1 FIR: zero-phase response equals real(H * exp(j*M*w/2)).
%! b = fir1 (10, 0.5);
%! [hr, w, phi] = zerophase (b, 1, 256);
%! [h, ~] = freqz (b, 1, 256);
%! expected_hr = real (h .* exp (1i * 5 * w));
%! assert (hr, expected_hr, 1e-10);
%! assert (hr .* exp (1i * phi), h, 1e-10);

%!test
%! ## Negative DC gain keeps phi(1) = 0 and hr(1) < 0.
%! [hr, w, phi] = zerophase ([-1 -2 -1], 1, 64);
%! assert (hr(1), -4, 1e-12);
%! assert (phi(1), 0, 1e-12);

%!test
%! ## SOS input matches tf input.
%! [b, a] = butter (4, 0.4);
%! sos = tf2sos (b, a);
%! [hr1, w1] = zerophase (b, a, 128);
%! [hr2, w2] = zerophase (sos, 128);
%! assert (hr1, hr2, 1e-10);
%! assert (w1, w2, 1e-12);
