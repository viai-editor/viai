vim9script noclear

# List the files in a directory, see |dirlist.txt|
# Author: Hirohito Higashi <h.east.727@gmail.com>
# Created: 2027-01-02

if exists('g:loaded_dirlist') || v:version < 902
  finish
endif
g:loaded_dirlist = 1

import autoload '../autoload/dirlist.vim'

def ListDirectory()
  if &buftype != '' && &filetype != 'dirlist'
    return
  endif
  const path = getbufinfo('%')[0].name
  if path != '' && isdirectory(path)
    dirlist.Show(path)
  endif
enddef

# Only the current window gets a BufEnter event on startup.
def ListInAllWindows()
  for win in getwininfo()
    win_execute(win.winid, 'ListDirectory()')
  endfor
enddef

# ":browse edit" checks for this group.  netrw uses it too, and replaces these
# autocommands when it is loaded later.
if !exists('#FileExplorer')
  augroup FileExplorer
    autocmd BufEnter * ListDirectory()
    autocmd VimEnter * ListInAllWindows()
  augroup END
endif

if exists(':Explore') != 2
  command -bar -nargs=? -complete=dir Explore dirlist.Explore(<q-args>)
endif
