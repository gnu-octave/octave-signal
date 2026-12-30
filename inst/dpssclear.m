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
## @deftypefn  {Function File} {} dpssclear ()
## @deftypefnx {Function File} {} dpssclear (@var{n})
## @deftypefnx {Function File} {} dpssclear (@var{n}, @var{nw})
##
## Remove Discrete Prolate Spheroidal Sequences from the local DPSS database.
##
## Called with no arguments, the entire database is cleared.  With @var{n},
## all entries of length @var{n} are removed.  With both @var{n} and
## @var{nw}, only that specific entry is removed.
##
## @seealso{dpss, dpsssave, dpssload, dpssdir}
## @end deftypefn

function dpssclear (n = [], nw = [])

  if (nargin > 2)
    print_usage ();
  endif

  dbfile = fullfile (tempdir (), "dpss.mat");
  if (! exist (dbfile, "file"))
    return;
  endif

  if (nargin == 0)
    unlink (dbfile);
    return;
  endif

  db = load (dbfile);
  if (! isfield (db, "index") || isempty (db.index))
    return;
  endif

  n_idx = find ([db.index.N] == n, 1);
  if (isempty (n_idx))
    return;
  endif

  if (isempty (nw))
    for k = 1:numel (db.index(n_idx).wlist)
      key = db.index(n_idx).wlist(k).key;
      if (isfield (db, ["E_" key]))
        db = rmfield (db, ["E_" key]);
      endif
      if (isfield (db, ["V_" key]))
        db = rmfield (db, ["V_" key]);
      endif
    endfor
    db.index(n_idx) = [];
  else
    w_idx = find ([db.index(n_idx).wlist.NW] == nw, 1);
    if (! isempty (w_idx))
      key = db.index(n_idx).wlist(w_idx).key;
      if (isfield (db, ["E_" key]))
        db = rmfield (db, ["E_" key]);
      endif
      if (isfield (db, ["V_" key]))
        db = rmfield (db, ["V_" key]);
      endif
      db.index(n_idx).wlist(w_idx) = [];
      if (isempty (db.index(n_idx).wlist))
        db.index(n_idx) = [];
      endif
    endif
  endif

  save ("-binary", dbfile, "-struct", "db");

endfunction

%!error dpssclear (1, 2, 3)

%!test
%! [E, V] = dpss (16, 2);
%! dpsssave (2, E, V);
%! assert (! isempty (dpssdir (16, 2)));
%! dpssclear (16, 2);
%! assert (isempty (dpssdir (16, 2)));
