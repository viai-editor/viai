vim9script

# Highlight the directories in a list
# Author: Hirohito Higashi <h.east.727@gmail.com>
# Created: 2027-01-02

if exists('b:current_syntax')
  finish
endif

syntax match dirlistDirectory ".*/$"

highlight default link dirlistDirectory Directory

b:current_syntax = 'dirlist'
