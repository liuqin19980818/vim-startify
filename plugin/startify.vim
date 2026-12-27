" vim: et sw=2 sts=2

" Plugin:      https://github.com/mhinz/vim-startify
" Description: A fancy start screen for Vim.
" Maintainer:  Marco Hinz <http://github.com/mhinz>

if exists('g:loaded_startify') || &cp
  finish
endif
let g:loaded_startify = 1
let g:startify_locked = 0

if !get(g:, 'startify_disable_at_vimenter') && (!has('nvim') || has('nvim-0.3.5'))
  " Only for Nvim v0.3.5+: https://github.com/neovim/neovim/issues/9885
  set shortmess+=I
endif

augroup startify
  autocmd VimEnter    * nested call s:on_vimenter()
  autocmd VimLeavePre * nested call s:on_vimleavepre()
  autocmd BufWritePost * call s:on_bufwritepost(expand('<afile>:p'))
  autocmd QuitPre     * nested call s:on_quitpre()
  autocmd TabClosed   * call s:on_tabclosed()
  autocmd QuickFixCmdPre  *vimgrep* let g:startify_locked = 1
  autocmd QuickFixCmdPost *vimgrep* let g:startify_locked = 0
augroup END

function! s:on_bufwritepost(file) abort
  if g:startify_locked || empty(a:file) || !&buflisted || &buftype !=# ''
    return
  endif
  if !filereadable(a:file)
    return
  endif
  call startify#update_recent(a:file)
endfunction

function! s:on_quitpre() abort
  if get(g:, 'startify_quitting', 0)
    let g:startify_quitting = 0
    return
  endif
  call startify#keep_alive()
endfunction

function! s:on_tabclosed() abort
  let l:updated = 0
  if exists('*getbufinfo')
    let l:bufnrs = map(getbufinfo({'buflisted': 1}), 'v:val.bufnr')
  else
    let l:bufnrs = filter(range(1, bufnr('$')), 'bufexists(v:val) && buflisted(v:val)')
  endif
  for l:bufnr in l:bufnrs
    if !getbufvar(l:bufnr, 'startify_opened_file', 0)
      continue
    endif
    let l:shown = 0
    for l:tab in range(1, tabpagenr('$'))
      if index(tabpagebuflist(l:tab), l:bufnr) != -1
        let l:shown = 1
        break
      endif
    endfor
    if !l:shown
      silent! execute 'bdelete' l:bufnr
      let l:updated = 1
    endif
  endfor
  if l:updated && exists('*lightline#update')
    call lightline#update()
  endif
endfunction

function! s:update_oldfiles(file)
  if g:startify_locked || !exists('v:oldfiles')
    return
  endif
  let idx = index(v:oldfiles, a:file)
  if idx != -1
    call remove(v:oldfiles, idx)
  endif
  call insert(v:oldfiles, a:file, 0)
endfunction

function! s:on_vimenter()
  if !argc() && line('$') == 1 && getline('.') == ''
    if get(g:, 'startify_session_autoload') && filereadable('Session.vim')
      source Session.vim
    elseif !get(g:, 'startify_disable_at_vimenter')
      call startify#insane_in_the_membrane(1)
    endif
  endif
  if get(g:, 'startify_update_oldfiles')
    call map(v:oldfiles, 'fnamemodify(v:val, ":p")')
    autocmd startify BufNewFile,BufRead,BufFilePre *
          \ call s:update_oldfiles(expand('<afile>:p'))
  endif
  autocmd! startify VimEnter
endfunction

function! s:on_vimleavepre()
  if get(g:, 'startify_session_persistence')
        \ && exists('v:this_session')
        \ && filewritable(v:this_session)
    call startify#session_write(fnameescape(v:this_session))
  endif
endfunction

command! -nargs=? -bar -bang -complete=customlist,startify#session_list SLoad   call startify#session_load(<bang>0, <f-args>)
command! -nargs=? -bar -bang -complete=customlist,startify#session_list SSave   call startify#session_save(<bang>0, <f-args>)
command! -nargs=? -bar -bang -complete=customlist,startify#session_list SDelete call startify#session_delete(<bang>0, <f-args>)
command! -nargs=0 -bar SClose call startify#session_close()
command! -nargs=0 -bar Startify call startify#insane_in_the_membrane(0)
command! -nargs=0 -bar StartifyDebug call startify#debug()

nnoremap <silent><plug>(startify-open-buffers) :<c-u>call startify#open_buffers()<cr>
