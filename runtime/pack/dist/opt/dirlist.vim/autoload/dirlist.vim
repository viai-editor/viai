vim9script

# The functions that list a directory and open what is selected
# Author: Hirohito Higashi <h.east.727@gmail.com>
# Created: 2027-01-02

const VERSION = '1.0.004'

const SEPARATOR = has('win32') ? '[\/]' : '/'
const PARENT = '../'
const NAME = 'dirlist.vim ' .. VERSION
# The first one that fits in the window is shown after "../".
const HINTS = [
  NAME .. ': O/o split, V/v vsplit, T/t tabpage, - up, g? help',
  NAME .. ': - up, g? help',
  NAME .. ': g? help',
  NAME,
]
const HINT_PADDING = 5
const DIRECTORY_TYPES = ['dir', 'linkd', 'junction']
const LINK_TYPES = ['link', 'linkd', 'junction']

def Error(msg: string)
  echohl ErrorMsg
  unsilent echomsg 'dirlist: ' .. msg
  echohl None
enddef

def WithSlash(dir: string): string
  if dir =~ SEPARATOR .. '$'
    return dir
  endif
  return dir .. (exists('+shellslash') && !&shellslash ? '\' : '/')
enddef

def WithoutSlash(dir: string): string
  return dir->substitute(SEPARATOR .. '\+$', '', '')
enddef

# The full path of "name", without resolving symbolic links, as Vim does in the
# full name of a directory.
def FullPath(name: string): string
  const path = simplify(isabsolutepath(name) ? name
    : WithSlash(getcwd()) .. name)
  # The parent of "link/.." is not "link".
  return path =~ '\.\.' ? name->fnamemodify(':p') : path
enddef

# The parent of "dir", empty when it has none
def Parent(dir: string): string
  const path = WithoutSlash(dir)
  const parent = path->fnamemodify(':h')
  return path == '' || parent == path || !isdirectory(parent) ? '' : parent
enddef

def SkipParentLine()
  if getline('.') == PARENT
    # Nothing happens when it is the only line.
    cursor(2, 1)
  endif
enddef

# Open "path", after splitting the window with "split_command" if given.
# The name is not put in a command, because it may contain any character.
def Open(path: string, split_command = '')
  const is_dir = isdirectory(path)
  const full = is_dir ? WithSlash(path) : path
  const relative = full->fnamemodify(':.')
  const nr = bufadd(relative == '' ? full : relative)
  execute split_command
  if is_dir
    # Without the message that it is a directory
    execute 'silent buffer' nr
    if exists('b:dirlist_dir')
      # A link and what it points to share a buffer, but not the parent.
      b:dirlist_dir = full
    endif
    SkipParentLine()
  else
    setbufvar(nr, '&buflisted', true)
    execute 'buffer' nr
  endif
enddef

def MoveTo(name: string): bool
  const lnum = getline(1, '$')->index(name) + 1
  if lnum > 0
    cursor(lnum, 1)
  endif
  return lnum > 0
enddef

# Open the list of "dir", with the cursor on "name" if it is not empty.
def OpenAt(dir: string, name: string, split_command = '')
  Open(dir, split_command)
  if name != '' && !MoveTo(name)
    # The list may be older than the file.
    Refresh()
    MoveTo(name)
  endif
enddef

# What is in "dir", as items with the "name" to show and "is_link".
def Entries(dir: string): list<dict<any>>
  var dirs: list<dict<any>>
  var files: list<dict<any>>
  for entry in readdirex(dir, '1', {sort: 'icase'})
    const is_link = LINK_TYPES->index(entry.type) >= 0
    if DIRECTORY_TYPES->index(entry.type) >= 0
      dirs->add({name: entry.name .. '/', is_link: is_link})
    else
      files->add({name: entry.name, is_link: is_link})
    endif
  endfor
  return dirs + files
enddef

def DefineLinkHighlight()
  # Vim uses an underline when t_Cs is empty, but for some terminals it is set
  # to the code for the cursor color.
  const style = &t_Cs == '' || &t_Cs =~ '\[4:3m' ? 'undercurl' : 'underline'
  execute 'highlight default dirlistLink term=underline gui=undercurl cterm='
    .. style
enddef

DefineLinkHighlight()
highlight default link dirlistKeys Comment
prop_type_add('dirlistLink', {highlight: 'dirlistLink'})
prop_type_add('dirlistKeys', {highlight: 'dirlistKeys'})

# Underline the links in the current buffer.
def MarkLinks(entries: list<dict<any>>)
  var places: list<list<number>>
  for [i, entry] in items(entries)
    if entry.is_link
      places->add([i + 1, 1, i + 1, len(entry.name) + 1])
    endif
  endfor
  prop_add_list({type: 'dirlistLink'}, places)
enddef

# Show the keys after "../", as virtual text.  All windows with the buffer show
# the same text, thus it must fit in the narrowest one.
def ShowKeys(buf: number)
  const widths = win_findbuf(buf)->mapnew((_, winid) => {
    const info = getwininfo(winid)[0]
    return info.width - info.textoff
  })
  const room = min(widths) - len(PARENT) - HINT_PADDING
  const hint = HINTS->copy()->filter((_, text) => len(text) <= room)
    ->get(0, NAME)

  prop_remove({type: 'dirlistKeys', bufnr: buf, all: true})
  if getbufline(buf, 1) == [PARENT]
    prop_add(1, 0, {type: 'dirlistKeys', bufnr: buf, text: hint,
      text_align: 'after', text_padding_left: HINT_PADDING,
      text_wrap: 'truncate'})
  endif
enddef

def ShowKeysInAllWindows()
  for buf in tabpagebuflist()->sort('n')->uniq()
    if getbufvar(buf, 'dirlist_dir') != ''
      ShowKeys(buf)
    endif
  endfor
enddef

augroup dirlist_list
  autocmd!
  autocmd WinResized * ShowKeysInAllWindows()
  autocmd OptionSet *number,numberwidth,signcolumn,foldcolumn
    \ ShowKeysInAllWindows()
  # ":colorscheme" clears it.
  autocmd ColorScheme * DefineLinkHighlight()
augroup END

def Refresh()
  const name = getline('.')
  const view = winsaveview()
  var entries: list<dict<any>>
  try
    entries = Entries(b:dirlist_dir)
  catch
    Error('Cannot read ' .. b:dirlist_dir)
  endtry

  if Parent(b:dirlist_dir) != ''
    entries->insert({name: PARENT, is_link: false})
  endif

  # 'readonly' is set by ":view", and on MS-Windows for every directory.
  setlocal modifiable noreadonly
  # Keep the marks, and the cursor in other windows.
  prop_clear(1, line('$'))
  lockmarks setline(1, entries->mapnew((_, entry) => entry.name))
  lockmarks deletebufline('', len(entries) + 1, '$')
  MarkLinks(entries)
  ShowKeys(bufnr())
  setlocal nomodifiable nomodified

  winrestview(view)
  MoveTo(name)
enddef

def OpenParent(split_command = '')
  const parent = Parent(b:dirlist_dir)
  if parent != ''
    OpenAt(parent, WithoutSlash(b:dirlist_dir)->fnamemodify(':t') .. '/',
      split_command)
  endif
enddef

def OpenEntry(split_command = '')
  const name = getline('.')
  if name == PARENT
    OpenParent(split_command)
  elseif name != ''
    Open(b:dirlist_dir .. WithoutSlash(name), split_command)
  endif
enddef

# Go back to the line the cursor was on when leaving the buffer.  Vim does this
# by line number, which is off by the number of lines that were added.
def RestoreCursor()
  const name = get(b:, 'dirlist_name', '')
  b:dirlist_name = ''
  if name == PARENT
    # Vim moves the cursor when it is at the start of the first line.
    cursor(1, 2)
  elseif name != ''
    MoveTo(name)
  endif
enddef

# Make the buffer name end in a slash, which is missing after ":edit dir".  On
# MS-Windows "dir" and "dir/" are different buffers.  Replace the one for
# "dir/", unless it is in a window.
def AddSlashToName(path: string)
  const name = bufname()
  if WithSlash(name) == name
    return
  endif
  # A "~" at the start would be expanded.
  const new_name = WithSlash(name[0] == '~' ? path : name)
  const other = bufexists(new_name) ? bufadd(new_name) : bufnr()
  if other != bufnr()
    if !win_findbuf(other)->empty()
      return
    endif
    b:dirlist_name = getbufvar(other, 'dirlist_name', '')
    execute 'bwipeout' other
  endif

  const last = bufnr('$')
  execute 'silent keepalt file' fnameescape(new_name)
  if bufnr('$') > last
    # ":file" made a buffer for the old name.
    execute 'bwipeout' bufnr('$')
  endif
enddef

# Fill the current buffer, which has the name of a directory.
export def Show(path: string)
  # Coming back to the list keeps it as it is.
  if exists('b:dirlist_dir') && (line('$') > 1 || getline(1) != '')
    ShowKeys(bufnr())
    return
  endif
  const first_time = !exists('b:dirlist_dir')
  if first_time
    const full = FullPath(bufname())
    b:dirlist_dir = WithSlash(isdirectory(full) ? full : path)
  endif
  # Before changing the name, which opens the swap file.
  setlocal noswapfile
  AddSlashToName(path)
  setlocal buftype=nofile nobuflisted undolevels=-1

  nnoremap <buffer> <nowait> <CR> <ScriptCmd>OpenEntry()<CR>
  nnoremap <buffer> <nowait> o <ScriptCmd>OpenEntry('belowright split')<CR>
  nnoremap <buffer> <nowait> O <ScriptCmd>OpenEntry('aboveleft split')<CR>
  nnoremap <buffer> <nowait> v <ScriptCmd>OpenEntry('belowright vsplit')<CR>
  nnoremap <buffer> <nowait> V <ScriptCmd>OpenEntry('aboveleft vsplit')<CR>
  nnoremap <buffer> <nowait> t <ScriptCmd>OpenEntry('tab split')<CR>
  nnoremap <buffer> <nowait> T <ScriptCmd>OpenEntry('-tab split')<CR>
  nnoremap <buffer> <nowait> - <ScriptCmd>OpenParent()<CR>
  nnoremap <buffer> <nowait> <C-L> <ScriptCmd>Refresh()<CR><C-L>
  nnoremap <buffer> <nowait> g? <Cmd>help dirlist-keys<CR>

  Refresh()
  if first_time
    # With "!" because ":bdelete" keeps the autocommand.
    autocmd! dirlist_list BufLeave <buffer> b:dirlist_name = getline('.')
    SkipParentLine()
  endif
  RestoreCursor()
  setlocal filetype=dirlist
  # An autocommand may have set 'number'.
  ShowKeys(bufnr())
enddef

# ":Explore [dir]"
export def Explore(arg: string)
  const file = &buftype == '' && bufname() != '' ? FullPath(bufname()) : ''
  var dir: string
  var name: string
  if arg != ''
    dir = isdirectory(arg) ? arg : expand(arg)
  elseif file != ''
    dir = file->fnamemodify(':h')
    name = file->fnamemodify(':t')
  else
    dir = get(b:, 'dirlist_dir', getcwd())
  endif
  if !isdirectory(dir)
    Error('Not a directory: ' .. dir)
    return
  endif

  # Like netrw: split the window when the buffer cannot be abandoned.
  OpenAt(FullPath(dir), name, &modified && !&hidden ? 'split' : '')
enddef
