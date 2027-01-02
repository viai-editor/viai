" Test for the dirlist.vim package being loaded by default

" Without ":try", which keeps ":edit {dir}" from triggering BufEnter on
" MS-Windows.
func Test_nocatch_load_dirlist()
  let save_rtp = &runtimepath
  call mkdir('Xdirlist/sub', 'pR')
  call writefile([], 'Xdirlist/file')

  runtime plugin/dirlist.vim
  edit Xdirlist
  call assert_equal('dirlist', &filetype)
  call assert_equal(['../', 'sub/', 'file'], getline(1, '$'))
  call assert_equal(2, exists(':Explore'))

  bwipe!
  autocmd! FileExplorer
  augroup! FileExplorer
  delcommand Explore
  let &runtimepath = save_rtp
endfunc

" vim: shiftwidth=2 sts=2 expandtab
