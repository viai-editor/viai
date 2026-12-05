" Tests for has("patch-x.y.z") and :version with Vim patches that ViAI did not
" include.

func Test_has_patch_declined()
  " 9.2.1440 is declined, 9.2.1439 and 9.2.1441 are imported.
  call assert_equal(1, has('patch-9.2.1439'))
  call assert_equal(0, has('patch-9.2.1440'))
  call assert_equal(1, has('patch-9.2.1441'))
  call assert_equal(0, has('patch1440'))

  " Any patch of an older Vim version that ViAI did not decline.
  call assert_equal(1, has('patch-9.1.1440'))
  call assert_equal(1, has('patch-8.2.1'))
endfunc

" :version shows the number of Vim patches that are not included.
func Test_version_vim_patches_not_included()
  CheckEnglish
  let highest = v:versionlong % 10000
  let not_included = range(1, highest)->filter({_, n -> !has(printf(
        \ 'patch-%d.%d.%d', v:version / 100, v:version % 100, n))})->len()
  let out = execute('version')
  if highest == 0
    call assert_notmatch('\nIncluded Vim patches: ', out)
  else
    let line = 'Included Vim patches: ' .. (highest > 1 ? '1-' : '') .. highest
    if not_included > 0
      let line ..= ' (' .. not_included
            \ .. ' not included, see :help viai-vim-patches)'
    endif
    call assert_match('\n' .. line .. '\n', out)
  endif
endfunc

" vim: shiftwidth=2 sts=2 expandtab
