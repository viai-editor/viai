" Load the dirlist.vim package.

if &cp || exists("g:loaded_dirlist")
  finish
endif

packadd dirlist.vim

" vim:ts=8 sts=2 sw=2 et
