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
## @deftypefn  {Function File} {@var{s} =} spectrogram (@var{x})
## @deftypefnx {Function File} {[@var{s}, @var{w}, @var{t}] =} spectrogram (@var{x}, @var{window}, @var{noverlap}, @var{nfft})
## @deftypefnx {Function File} {[@var{s}, @var{f}, @var{t}] =} spectrogram (@var{x}, @var{window}, @var{noverlap}, @var{nfft}, @var{fs})
## @deftypefnx {Function File} {[@var{s}, @var{f}, @var{t}, @var{ps}] =} spectrogram (@dots{})
## @deftypefnx {Function File} {[@dots{}] =} spectrogram (@dots{}, @var{axis_opt})
## @deftypefnx {Function File} {} spectrogram (@dots{})
##
## Compute the short-time Fourier transform (STFT) spectrogram of signal @var{x}.
##
## @var{window} specifies the window vector or segment length (Hamming window
## of length @code{fix (length (x) / 4.5)} by default).  @var{noverlap} is the
## number of overlapping samples between adjacent segments (default 50% of
## window length).  @var{nfft} is the DFT length (default
## @code{max (256, 2^nextpow2 (win_len))}).  @var{fs} is the sample rate in Hz.
##
## Optional output @var{ps} is the one-sided (for real @var{x}) or two-sided
## (for complex @var{x}) power spectral density estimate for each segment.
##
## With no output arguments, the spectrogram is plotted in dB.
##
## Example:
## @example
## fs = 1000;
## t = (0:999)' / fs;
## x = chirp (t, 50, 1, 300);
## spectrogram (x, 128, 100, 256, fs, "yaxis");
## @end example
##
## @seealso{specgram, periodogram, pwelch}
## @end deftypefn

function [s_out, f_out, t_out, ps_out] = spectrogram (x, varargin)

  if (nargin < 1 || nargin > 6)
    print_usage ();
  endif

  if (! isnumeric (x) || ! isvector (x) || isempty (x))
    error ("spectrogram: X must be a non-empty numeric vector");
  endif

  x = x(:);
  N = length (x);

  yaxis = false;
  num_args = {};
  for k = 1:numel (varargin)
    arg = varargin{k};
    if (ischar (arg))
      s = lower (arg);
      if (strcmp (s, "yaxis"))
        yaxis = true;
      elseif (strcmp (s, "xaxis"))
        yaxis = false;
      else
        error ("spectrogram: unknown option '%s'", arg);
      endif
    else
      num_args{end + 1} = arg;
    endif
  endfor

  if (numel (num_args) >= 1 && ! isempty (num_args{1}))
    win = num_args{1};
    if (isscalar (win))
      if (! isreal (win) || win < 1 || win != fix (win))
        error ("spectrogram: WINDOW length must be a positive integer");
      endif
      win = hamming (win);
    elseif (isvector (win))
      win = win(:);
    else
      error ("spectrogram: WINDOW must be a positive integer or vector");
    endif
  else
    win_len = max (1, fix (N / 4.5));
    win = hamming (win_len);
  endif
  win_len = length (win);

  if (numel (num_args) >= 2 && ! isempty (num_args{2}))
    noverlap = num_args{2};
    if (! isscalar (noverlap) || ! isreal (noverlap) || noverlap < 0 ...
        || noverlap != fix (noverlap) || noverlap >= win_len)
      error ("spectrogram: NOVERLAP must be an integer in [0, length(WINDOW) - 1]");
    endif
  else
    noverlap = floor (0.5 * win_len);
  endif

  if (numel (num_args) >= 3 && ! isempty (num_args{3}))
    nfft = num_args{3};
    if (! isscalar (nfft) || ! isreal (nfft) || nfft < win_len || nfft != fix (nfft))
      error ("spectrogram: NFFT must be an integer >= length(WINDOW)");
    endif
  else
    nfft = max (256, 2 ^ nextpow2 (win_len));
  endif

  fs = [];
  if (numel (num_args) >= 4 && ! isempty (num_args{4}))
    fs = num_args{4};
    if (! isscalar (fs) || ! isreal (fs) || fs <= 0)
      error ("spectrogram: FS must be a positive real scalar");
    endif
  endif

  hop = win_len - noverlap;
  if (N < win_len)
    error ("spectrogram: signal length must be at least window length");
  endif
  n_segs = floor ((N - win_len) / hop) + 1;

  S_full = zeros (nfft, n_segs);
  for m = 1:n_segs
    idx0 = (m - 1) * hop + 1;
    seg = x(idx0:(idx0 + win_len - 1)) .* win;
    S_full(:, m) = fft (seg, nfft);
  endfor

  is_onesided = isreal (x);
  if (is_onesided)
    if (mod (nfft, 2) == 0)
      n_keep = nfft / 2 + 1;
    else
      n_keep = (nfft + 1) / 2;
    endif
    S = S_full(1:n_keep, :);
  else
    n_keep = nfft;
    S = S_full;
  endif

  win_pow = sum (abs (win) .^ 2);
  if (isempty (fs))
    f_vec = 2 * pi * (0:(n_keep - 1))' / nfft;
    t_vec = ((0:(n_segs - 1)) * hop + win_len / 2);
    scale = 1 / (2 * pi * win_pow);
  else
    f_vec = fs * (0:(n_keep - 1))' / nfft;
    t_vec = ((0:(n_segs - 1)) * hop + win_len / 2) / fs;
    scale = 1 / (fs * win_pow);
  endif

  ps = (abs (S) .^ 2) * scale;
  if (is_onesided)
    if (mod (nfft, 2) == 0)
      ps(2:(end - 1), :) *= 2;
    else
      ps(2:end, :) *= 2;
    endif
  endif

  if (nargout == 0)
    P_db = 10 * log10 (max (ps, eps));
    if (yaxis)
      imagesc (t_vec, f_vec, P_db);
      axis ("xy");
      if (isempty (fs))
        xlabel ("Time (samples)");
        ylabel ("Normalized Frequency (rad/sample)");
      else
        xlabel ("Time (s)");
        ylabel ("Frequency (Hz)");
      endif
    else
      imagesc (f_vec, t_vec, P_db.');
      axis ("xy");
      if (isempty (fs))
        xlabel ("Normalized Frequency (rad/sample)");
        ylabel ("Time (samples)");
      else
        xlabel ("Frequency (Hz)");
        ylabel ("Time (s)");
      endif
    endif
    colorbar ();
    title ("Spectrogram (dB)");
  else
    s_out = S;
    f_out = f_vec;
    t_out = t_vec;
    ps_out = ps;
  endif

endfunction

%!demo
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = chirp (t, 50, 1, 300);
%! spectrogram (x, 128, 100, 256, fs, "yaxis");

## Test input validation
%!error spectrogram ()
%!error spectrogram ([])
%!error spectrogram (1:10, 0)
%!error spectrogram (1:20, 8, 8)
%!error spectrogram (1:20, 8, 4, 4)
%!error spectrogram (1:20, 8, 4, 16, -1)
%!error spectrogram (1:20, "invalid")

%!test
%! ## Two-tone chirp/step frequency tracking.
%! fs = 1000;
%! t = (0:999)' / fs;
%! x = [sin(2*pi*100*t(1:500)); sin(2*pi*300*t(501:1000))];
%! [s, f, tt, ps] = spectrogram (x, 128, 64, 256, fs);
%! assert (size (s), [129, length(tt)]);
%! assert (size (ps), size (s));
%! [~, i1] = max (ps(:, 2));
%! [~, i2] = max (ps(:, end - 1));
%! assert (f(i1), 100, 5);
%! assert (f(i2), 300, 5);
