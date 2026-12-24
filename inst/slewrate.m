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
## @deftypefn  {Function File} {@var{s} =} slewrate (@var{x})
## @deftypefnx {Function File} {@var{s} =} slewrate (@var{x}, @var{fs})
## @deftypefnx {Function File} {@var{s} =} slewrate (@var{x}, @var{t})
## @deftypefnx {Function File} {[@var{s}, @var{lt}, @var{ut}, @var{ll}, @var{ul}] =} slewrate (@dots{})
## @deftypefnx {Function File} {[@dots{}] =} slewrate (@dots{}, @var{name}, @var{value})
## @deftypefnx {Function File} {} slewrate (@dots{})
##
## Compute the slew rate @var{s} (in amplitude units per unit time) of each
## transition in a bilevel waveform @var{x}.
##
## Positive values correspond to rising transitions and negative values
## correspond to falling transitions.  Name-Value pairs:
## @qcode{"PercentReferenceLevels"} (default @code{[10, 90]}),
## @qcode{"StateLevels"}, and @qcode{"Tolerance"}.
##
## Example:
## @example
## t = (0:200)' / 200;
## x = 0.5 * (1 + tanh (25 * (t - 0.5)));
## s = slewrate (x, t)
## @end example
##
## @seealso{risetime, falltime, statelevels}
## @end deftypefn

function [s, lt, ut, ll, ul] = slewrate (x, varargin)

  if (nargin < 1)
    print_usage ();
  endif

  [r, lt_r, ut_r, ll_val, ul_val] = risetime (x, varargin{:});
  [f, lt_f, ut_f] = falltime (x, varargin{:});

  sr_r = (ul_val - ll_val) ./ r;
  sr_f = (ll_val - ul_val) ./ f;

  all_lt = [lt_r; lt_f];
  all_ut = [ut_r; ut_f];
  all_sr = [sr_r; sr_f];

  [~, order] = sort (min (all_lt, all_ut));
  s_val = all_sr(order);
  lt_val = all_lt(order);
  ut_val = all_ut(order);

  if (nargout == 0)
    risetime (x, varargin{:});
    title ("Slew Rate");
  else
    s = s_val;
    lt = lt_val;
    ut = ut_val;
    ll = ll_val;
    ul = ul_val;
  endif

endfunction

%!demo
%! t = (0:200)' / 200;
%! x = 0.5 * (1 + tanh (25 * (t - 0.5)));
%! slewrate (x, t);

%!error slewrate ()

%!test
%! ## Unit ramp over 1 s has slew rate +1 and -1.
%! x = [zeros(20, 1); linspace(0, 1, 101)'; ones(20, 1); linspace(1, 0, 101)'; zeros(20, 1)];
%! t = (0:(length (x) - 1))' / 100;
%! s = slewrate (x, t, "StateLevels", [0, 1]);
%! assert (s, [1; -1], 0.02);
