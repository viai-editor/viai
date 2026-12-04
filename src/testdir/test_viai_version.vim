" Tests for has("patch-x.y.z") with Vim patches that ViAI declined.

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

" vim: shiftwidth=2 sts=2 expandtab
