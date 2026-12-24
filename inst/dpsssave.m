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
## @deftypefn {Function File} {@var{status} =} dpsssave (@var{nw}, @var{E}, @var{V})
##
## Save Discrete Prolate Spheroidal Sequences @var{E} and their energy
## concentrations @var{V} with time-halfbandwidth product @var{nw} into
## the local DPSS database (@file{dpss.mat} in @code{tempdir}).
##
## Returns @var{status} = 0 on success.
##
## Example:
## @example
## [E, V] = dpss (64, 3);
## dpsssave (3, E, V);
## @end example
##
## @seealso{dpss, dpssload, dpssdir, dpssclear}
## @end deftypefn

function status = dpsssave (nw, E, V)

  if (nargin != 3)
    print_usage ();
  endif

  if (! isscalar (nw) || ! isreal (nw) || nw <= 0)
    error ("dpsssave: NW must be a positive real scalar");
  endif
  if (! isnumeric (E) || isempty (E) || ! isnumeric (V) || numel (V) != columns (E))
    error ("dpsssave: E and V must have matching dimensions");
  endif

  N = rows (E);
  dbfile = fullfile (tempdir (), "dpss.mat");

  if (exist (dbfile, "file"))
    db = load (dbfile);
    if (! isfield (db, "index"))
      db.index = struct ("N", {}, "wlist", {});
    endif
  else
    db = struct ("index", struct ("N", {}, "wlist", {}));
  endif

  ## Find or create entry for sequence length N.
  n_idx = find ([db.index.N] == N, 1);
  if (isempty (n_idx))
    n_idx = numel (db.index) + 1;
    db.index(n_idx).N = N;
    db.index(n_idx).wlist = struct ("NW", {}, "key", {});
  endif

  w_idx = [];
  if (! isempty (db.index(n_idx).wlist))
    w_idx = find ([db.index(n_idx).wlist.NW] == nw, 1);
  endif

  if (isempty (w_idx))
    w_idx = numel (db.index(n_idx).wlist) + 1;
    key = sprintf ("%d_%d", N, round (nw * 1e6));
    db.index(n_idx).wlist(w_idx).NW = nw;
    db.index(n_idx).wlist(w_idx).key = key;
  else
    key = db.index(n_idx).wlist(w_idx).key;
  endif

  db.(["E_" key]) = E;
  db.(["V_" key]) = V(:);

  save ("-binary", dbfile, "-struct", "db");
  status = 0;

endfunction

%!error dpsssave ()
%!error dpsssave (3, ones (8, 2))
%!error dpsssave (-1, ones (8, 2), ones (2, 1))

%!test
%! [E, V] = dpss (32, 2.5);
%! st = dpsssave (2.5, E, V);
%! assert (st, 0);
%! [E2, V2] = dpssload (32, 2.5);
%! assert (E2, E, 1e-12);
%! assert (V2, V, 1e-12);
%! dpssclear (32, 2.5);
