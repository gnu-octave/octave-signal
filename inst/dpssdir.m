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
## @deftypefn  {Function File} {@var{idx} =} dpssdir ()
## @deftypefnx {Function File} {@var{idx} =} dpssdir (@var{n})
## @deftypefnx {Function File} {@var{idx} =} dpssdir (@var{n}, @var{nw})
##
## List or return the index of Discrete Prolate Spheroidal Sequences stored
## in the local DPSS database.
##
## Optional @var{n} and @var{nw} filter the returned index entries.
##
## @seealso{dpss, dpsssave, dpssload, dpssclear}
## @end deftypefn

function idx_out = dpssdir (n = [], nw = [])

  if (nargin > 2)
    print_usage ();
  endif

  dbfile = fullfile (tempdir (), "dpss.mat");
  if (! exist (dbfile, "file"))
    idx = struct ("N", {}, "wlist", {});
  else
    db = load (dbfile);
    if (isfield (db, "index"))
      idx = db.index;
    else
      idx = struct ("N", {}, "wlist", {});
    endif
  endif

  if (! isempty (n))
    idx = idx([idx.N] == n);
    if (! isempty (nw) && ! isempty (idx))
      for k = 1:numel (idx)
        idx(k).wlist = idx(k).wlist([idx(k).wlist.NW] == nw);
      endfor
    endif
  endif

  if (nargout == 0)
    if (isempty (idx))
      disp ("DPSS database is empty.");
    else
      for k = 1:numel (idx)
        nws = [idx(k).wlist.NW];
        printf ("N = %4d : NW = [%s]\n", idx(k).N, num2str (nws));
      endfor
    endif
  else
    idx_out = idx;
  endif

endfunction

%!error dpssdir (1, 2, 3)

%!test
%! [E, V] = dpss (24, 2);
%! dpsssave (2, E, V);
%! idx = dpssdir (24, 2);
%! assert (! isempty (idx));
%! assert (idx(1).N, 24);
%! assert (idx(1).wlist(1).NW, 2);
%! dpssclear (24, 2);
