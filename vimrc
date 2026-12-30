" ========================================
" Basic
" ========================================

let mapleader = " "      " Leaderキーをスペースにする

set nocompatible         " Vi互換モードを無効化してVimの機能を使う
set number               " 行番号を表示する

colorscheme morning

" 背景色を暖色系の白に変更
highlight Normal guibg=#F0EEE2 ctermbg=230

" ========================================
" Encoding
" ========================================

set encoding=utf-8                   " Vim内部の文字コードをUTF-8にする
set fileencoding=utf-8               " ファイル保存時の文字コードをUTF-8にする
set fileencodings=utf-8,sjis,euc-jp  " 読み込み時に試す文字コード
set fileformats=unix,dos             " LFとCRLFの改行形式に対応する
set nobomb                           " UTF-8 BOMを付けずに保存する

" ========================================
" Bell
" ========================================

set noerrorbells         " エラー時のビープ音を無効化する
set novisualbell         " エラー時の画面フラッシュを無効化する
set t_vb=                " 端末のビジュアルベルを無効化する

" ========================================
" Security / Privacy
" ========================================

set nomodeline           " ファイル内に記述されたVim設定を読み込まない
set noexrc               " カレントディレクトリの設定ファイルを読み込まない

set viminfo=             " 履歴やレジスタなどを終了後に保存しない
set noundofile           " 永続的なUndo履歴を保存しない
set noswapfile           " 未保存の編集内容を一時ファイルに保存しない


" ========================================
" Indentation
" ========================================

set tabstop=4            " タブ文字を画面上で4桁幅にする
set shiftwidth=4         " 自動インデントやシフトの幅を4桁にする

" ========================================
" Text / Markdown Indentation
" ========================================

augroup TextIndent
    autocmd!
    autocmd FileType text,markdown
        \ setlocal tabstop=2
        \ shiftwidth=2
        \ softtabstop=2
        \ expandtab
augroup END

" ========================================
" Display
" ========================================

set wrap                 " 長い行を画面内で折り返す
set linebreak            " 単語の途中で折り返さない

" ========================================
" Navigation
" ========================================

set whichwrap=b,s,<,>,[,] " 行頭・行末で左右移動を折り返す
set notimeout             " マッピングの入力待ち時間を無効化する

" J and gJ
" (mapコマンドは行末コメントも操作の一部として扱うため、コメントは別の行に書く)
" Jで改行を挿入せず行を連結する
nnoremap J gJ
" gJで空白を調整して行を連結する
nnoremap gJ J

" ========================================
" Cursor
" ========================================

" Normal: block
" Insert: vertical bar
" Replace: block
let &t_EI = "\e[2 q"
let &t_SI = "\e[6 q"
let &t_SR = "\e[2 q"


" ========================================
" IME Control (mintty only)
" ========================================

if exists('$TERM_PROGRAM') && $TERM_PROGRAM ==# 'mintty'

    " Insertモード終了時にIMEをOFFにする
    let &t_EI .= "\e[<0t"

endif

" ========================================
" Save
" ========================================

" Ctrl+Sで保存する
nnoremap <silent> <C-s> :write<CR>

" 挿入モードでもCtrl+Sで保存する
inoremap <silent> <C-s> <C-o>:write<CR>

" ========================================
" Clipboard
" ========================================

set clipboard=
" 'paste' 有効時は挿入/コマンドラインのマッピングが無効になるため、
" set paste を使わなくても済むよう、自動インデント等を適用せず文字どおり貼り付ける
" (<C-r><C-o> : インデントなしで挿入、<C-r><C-r> : 特殊文字も文字どおり挿入)
inoremap <C-v> <C-r><C-o>+
cnoremap <C-v> <C-r><C-r>+
vnoremap <C-c> "+y


" ========================================
" Paste Image (mintty / Cygwin / MSYS2 / Git Bash)
" ========================================

" Vimのクリップボードはテキストしか扱えないため、
" Windows側のPowerShellを呼び出してクリップボードの画像をPNGに保存する。
" 保存先は編集中ファイルと同じ場所の images/ フォルダで、
" 保存後にカーソル行の下へMarkdownの画像リンクを挿入する。

" 使うPowerShellを選ぶ
" Windows PowerShell 5.1 は非推奨になったため、PowerShell 7 (pwsh.exe) を優先し、
" 入っていない環境では 5.1 (powershell.exe) を使う
function! s:PowerShell() abort
    for l:exe in ['pwsh.exe', 'powershell.exe']
        if executable(l:exe)
            return l:exe
        endif
    endfor
    return ''
endfunction

function! s:PasteImage() abort
    let l:ps_exe = s:PowerShell()
    if l:ps_exe ==# '' || !executable('cygpath')
        echoerr 'PasteImage: PowerShell または cygpath が見つかりません'
        return
    endif

    " 保存先フォルダを作り、日時からファイル名を決める
    let l:dir  = expand('%:p:h') . '/images'
    call mkdir(l:dir, 'p')
    let l:name = strftime('%Y%m%d-%H%M%S') . '.png'
    let l:path = l:dir . '/' . l:name

    " PowerShellに渡すため、パスをWindows形式 (C:\...) に変換する
    let l:winpath = trim(system('cygpath -w ' . shellescape(l:path)))

    " クリップボードに画像があればPNGで保存し、なければ終了コード1で終わる
    let l:script = 'Add-Type -AssemblyName System.Windows.Forms,System.Drawing;'
          \ . '$img = [Windows.Forms.Clipboard]::GetImage();'
          \ . 'if ($img) {'
          \ . "  $img.Save('" . l:winpath . "', [Drawing.Imaging.ImageFormat]::Png)"
          \ . '} else { exit 1 }'

    " クリップボードの読み取りにはSTA (シングルスレッドアパートメント) が必要
    call system(l:ps_exe . ' -NoProfile -Sta -Command ' . shellescape(l:script))
    if v:shell_error
        echoerr 'PasteImage: クリップボードに画像がありません'
        return
    endif

    " カーソル行の位置にMarkdownの画像リンクを挿入する
    call append(line('.') - 1, '![](images/' . l:name . ')')
endfunction

" Leader + p で画像を貼り付ける
nnoremap <silent> <Leader>p :call <SID>PasteImage()<CR>


" ========================================
" Character width
" ========================================

" 指定した記号を全角幅（2桁）として扱う
" ========================================
" Character width
" ========================================

if exists('*setcellwidths')
    let s:cellwidths = []

    call add(s:cellwidths, [0x00B0, 0x00B1, 2]) " ° ±
    call add(s:cellwidths, [0x00D7, 0x00D7, 2]) " ×
    call add(s:cellwidths, [0x00F7, 0x00F7, 2]) " ÷
    call add(s:cellwidths, [0x03C0, 0x03C0, 2]) " π
    call add(s:cellwidths, [0x203B, 0x203B, 2]) " ※
    call add(s:cellwidths, [0x203C, 0x203C, 2]) " ‼
    call add(s:cellwidths, [0x2049, 0x2049, 2]) " ⁉
    call add(s:cellwidths, [0x2103, 0x2103, 2]) " ℃
    call add(s:cellwidths, [0x212B, 0x212B, 2]) " Å
    call add(s:cellwidths, [0x2190, 0x21FF, 2]) " 矢印
    call add(s:cellwidths, [0x2202, 0x2202, 2]) " ∂
    call add(s:cellwidths, [0x2205, 0x2208, 2]) " ∅～∈
    call add(s:cellwidths, [0x220B, 0x220B, 2]) " ∋
    call add(s:cellwidths, [0x220F, 0x2213, 2]) " ∏～∓
    call add(s:cellwidths, [0x221A, 0x221A, 2]) " √
    call add(s:cellwidths, [0x221E, 0x221E, 2]) " ∞
    call add(s:cellwidths, [0x2220, 0x2220, 2]) " ∠
    call add(s:cellwidths, [0x2225, 0x2225, 2]) " ∥
    call add(s:cellwidths, [0x2227, 0x222A, 2]) " ∧～∪
    call add(s:cellwidths, [0x222B, 0x222B, 2]) " ∫
    call add(s:cellwidths, [0x222E, 0x222E, 2]) " ∮
    call add(s:cellwidths, [0x2234, 0x2235, 2]) " ∴ ∵
    call add(s:cellwidths, [0x2248, 0x2248, 2]) " ≈
    call add(s:cellwidths, [0x2252, 0x2252, 2]) " ≒
    call add(s:cellwidths, [0x2260, 0x2267, 2]) " ≠～≧
    call add(s:cellwidths, [0x2282, 0x2287, 2]) " ⊂～⊇
    call add(s:cellwidths, [0x2460, 0x2473, 2]) " ①～⑳
    call add(s:cellwidths, [0x2474, 0x249B, 2]) " ⑴～⒛
    call add(s:cellwidths, [0x24EA, 0x24EA, 2]) " ⓪
    call add(s:cellwidths, [0x25A0, 0x25CF, 2]) " 図形・丸記号
    call add(s:cellwidths, [0x2605, 0x2606, 2]) " ★ ☆
    call add(s:cellwidths, [0x3251, 0x325F, 2]) " ㉑～㉟
    call add(s:cellwidths, [0x32B1, 0x32BF, 2]) " ㊱～㊿

    call setcellwidths(s:cellwidths)
endif


" ========================================
" Window Operation Mode
" ========================================

function! s:WindowMode() abort
    while 1
        let l:key = getcharstr()

        " 終了キー
        if index(["\<Esc>", 'q', "\<CR>"], l:key) >= 0
            redraw
            return
        endif

        " ウィンドウ操作
        if index(['+', '-', '>', '<', '=', 'h', 'j', 'k', 'l'], l:key) >= 0
            execute "normal! \<C-w>" . l:key
            redraw
        endif
    endwhile
endfunction

" Leader + w で開始
nnoremap <silent> <Leader>w :call <SID>WindowMode()<CR>
