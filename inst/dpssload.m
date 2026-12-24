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
## @deftypefn  {Function File} {@var{E} =} dpssload (@var{n}, @var{nw})
## @deftypefnx {Function File} {[@var{E}, @var{V}] =} dpssload (@var{n}, @var{nw})
##
## Load Discrete Prolate Spheroidal Sequences @var{E} and their energy
## concentrations @var{V} for length @var{n} and time-halfbandwidth
## product @var{nw} from the local DPSS database.
##
## Example:
## @example
## [E, V] = dpss (64, 3);
## dpsssave (3, E, V);
## [E2, V2] = dpssload (64, 3);
## @end example
##
## @seealso{dpss, dpsssave, dpssdir, dpssclear}
## @end deftypefn

function [E, V] = dpssload (n, nw)

  if (nargin != 2)
    print_usage ();
  endif

  if (! isscalar (n) || ! isreal (n) || n < 1 || n != fix (n))
    error ("dpssload: N must be a positive integer");
  endif
  if (! isscalar (nw) || ! isreal (nw) || nw <= 0)
    error ("dpssload: NW must be a positive real scalar");
  endif

  dbfile = fullfile (tempdir (), "dpss.mat");
  if (! exist (dbfile, "file"))
    error ("dpssload: DPSS database does not exist");
  endif

  db = load (dbfile);
  if (! isfield (db, "index") || isempty (db.index))
    error ("dpssload: DPSS database is empty");
  endif

  n_idx = find ([db.index.N] == n, 1);
  if (isempty (n_idx))
    error ("dpssload: no entries found for N = %d", n);
  endif

  w_idx = find ([db.index(n_idx).wlist.NW] == nw, 1);
  if (isempty (w_idx))
    error ("dpssload: no entry found for N = %d, NW = %g", n, nw);
  endif

  key = db.index(n_idx).wlist(w_idx).key;
  E = db.(["E_" key]);
  V = db.(["V_" key]);

endfunction

%!error dpssload ()
%!error dpssload (32)
%!error dpssload (0, 2)

%!test
%! [E, V] = dpss (16, 2);
%! dpsssave (2, E, V);
%! [E2, V2] = dpssload (16, 2);
%! assert (E2, E, 1e-12);
%! assert (V2, V, 1e-12);
%! dpssclear (16, 2);
