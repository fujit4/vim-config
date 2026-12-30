" ========================================
" Basic
" ========================================

let mapleader = " "      " Leaderキーをスペースにする

set nocompatible         " Vi互換モードを無効化してVimの機能を使う
set number               " 行番号を表示する

" ファイルの種類を拡張子などから判別し、種類別の設定と自動インデントを使う
" (下の TextIndent や netrw もこの判別を利用する)
filetype plugin indent on

" コードやMarkdownに色を付ける (配色を上書きしないよう colorscheme より前に書く)
syntax on

" 未保存のファイルがあっても、別のファイルを開けるようにする
" (スワップファイルを作らない設定なので、Vimが落ちると未保存の内容は失われる)
set hidden

" 挿入モードのBackspaceで、インデント・改行・入力済みの文字も消せるようにする
set backspace=indent,eol,start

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

" 上の設定では止まらないものも含めて、すべてのベルを鳴らさない
set belloff=all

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
" IME Control (gvim only)
" ========================================

" gvimはEscでIMEをOFFにするが、次の挿入モードで前回のONに戻す。
" 挿入モードを抜けるたびに記憶を消し、いつもOFFから始める
if has('gui_running')
    augroup ImeOff
        autocmd!
        autocmd InsertLeave * setlocal iminsert=0
    augroup END
endif

" ========================================
" Save
" ========================================

" Ctrl+Sで保存する
nnoremap <silent> <C-s> :write<CR>

" 挿入モードでもCtrl+Sで保存する
inoremap <silent> <C-s> <C-o>:write<CR>

" ========================================
" Search
" ========================================

" 使い方: /単語 で検索、n で次、N で前、* でカーソル下の単語を検索

" 入力中から、一致する場所へ移動して見せる
set incsearch

" 一致した場所をすべて強調する (強調を消すには :noh)
set hlsearch

" 小文字だけなら大文字・小文字を区別せず、大文字を含むときだけ区別する
" 例: /vim は Vim にも一致し、/Vim は Vim だけに一致する
set ignorecase smartcase

" ========================================
" Open Files
" ========================================

" コマンドラインのTab補完で、候補の一覧を表示する
set wildmenu

" 候補を縦のメニューで表示する (未対応の古いVimではエラーを出さず無視する)
silent! set wildoptions=pum

" :find や gf で探す場所
" .  : 編集中のファイルと同じフォルダ
" ** : Vimを起動したフォルダ (:pwd) とその下すべて
" ホームなど大きなフォルダで起動すると、検索に時間がかかる
set path=.,**

" Leader + f でファイルを名前で探して開く
" 使い方: 名前の一部を *memo のように入力し、Tabで候補を選んでEnter
nnoremap <Leader>f :find<Space>

" Leader + b で開いているファイルを切り替える
" 使い方: 一覧が出たら、番号か名前の一部を入力してEnter
nnoremap <Leader>b :ls<CR>:b<Space>

" gf と gF を入れ替え、よく使う gf で行番号まで飛べるようにする
" 使い方: file.txt:42 の上で gf を押すと、file.txt の42行目を開く
"         行番号がなければファイルを開くだけ。元の場所へは Ctrl+o で戻る
nnoremap gf gF
nnoremap gF gf

" ========================================
" File Explorer (netrw)
" ========================================

" Vim標準のファイラー netrw を、左側に出るツリーとして使う
"
" ツリー上での操作:
"   Enter : ファイルを開く / フォルダを開閉する
"   v, t  : 縦分割で開く / タブで開く
"   %     : ファイルを作る (:w で保存するとできる)
"           一番上のフォルダにできるので、中に作るなら memo/a.md のように入力する
"   d     : カーソルのあるフォルダの中に、フォルダを作る
"   R     : 名前を変える (別のフォルダのパスにすれば移動)
"   D     : 削除する (ゴミ箱には入らず、元に戻せないので注意)
"   F1    : ヘルプを開く
" 外で変えた内容が出ないときは、フォルダをEnterで閉じて開き直す
"
" まとめて移動・コピーする手順 (ツリーではなく一覧で行う):
"   1. :Explore フォルダ名 で開き、i を押して1フォルダだけの一覧にする
"   2. 移動先のフォルダで mt
"   3. 対象のファイルで mf (もう一度押すと解除)
"   4. mm で移動、mc でコピー

" 上部の説明文を表示しない
let g:netrw_banner = 0

" ツリー形式で表示する
let g:netrw_liststyle = 3

" ツリーの幅を画面の25%にする
let g:netrw_winsize = 25

" 開いたフォルダの履歴をファイルに保存しない (viminfo を保存しない方針に合わせる)
let g:netrw_dirhistmax = 0

" Leader + e でツリーを開閉する
nnoremap <silent> <Leader>e :Lexplore<CR>

" ========================================
" Daily Memo
" ========================================

" 今日の日付のメモ (~/memo/2026-01-31.md の形式) を開く
" フォルダがなければ作り、同じ日のメモがあれば続きから書ける
function! s:OpenMemo() abort
    let l:dir = expand('~/memo')
    call mkdir(l:dir, 'p')
    execute 'edit' fnameescape(l:dir . '/' . strftime('%Y-%m-%d') . '.md')
endfunction

" Leader + n で今日のメモを開く (n は note の n)
nnoremap <silent> <Leader>n :call <SID>OpenMemo()<CR>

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
" Paste Image (mintty / Cygwin / MSYS2 / Git Bash / Windows版gvim)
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

" パスをWindows形式 (C:\...) に変換できる環境かどうか
" (Windows版のVim/gvimはもともとWindows形式なので、cygpath は要らない)
function! s:CanWinPath() abort
    return has('win32') || executable('cygpath')
endfunction

" パスをWindows形式 (C:\...) に変換する
function! s:WinPath(path) abort
    if has('win32')
        return tr(fnamemodify(a:path, ':p'), '/', '\')
    endif
    return trim(system('cygpath -w ' . shellescape(a:path)))
endfunction

" PowerShellのスクリプトを実行し、終了コードを返す
function! s:RunPowerShell(exe, script) abort
    if !has('win32')
        call system(a:exe . ' -NoProfile -Sta -Command ' . shellescape(a:script))
        return v:shell_error
    endif

    " Git Bashから起動したgvimでは 'shell' がbashになり、$img が展開されて
    " 壊れるため、シェルを通さずに直接実行して終わるまで待つ
    let l:job = job_start([a:exe, '-NoProfile', '-Sta', '-Command', a:script],
          \ {'in_io': 'null', 'out_io': 'null', 'err_io': 'null'})
    while job_status(l:job) ==# 'run'
        sleep 20m
    endwhile
    return job_status(l:job) ==# 'fail' ? 1 : job_info(l:job).exitval
endfunction

function! s:PasteImage() abort
    let l:ps_exe = s:PowerShell()
    if l:ps_exe ==# '' || !s:CanWinPath()
        echoerr 'PasteImage: PowerShell または cygpath が見つかりません'
        return
    endif

    " 保存先フォルダを作り、日時からファイル名を決める
    let l:dir  = expand('%:p:h') . '/images'
    call mkdir(l:dir, 'p')
    let l:name = strftime('%Y%m%d-%H%M%S') . '.png'
    let l:path = l:dir . '/' . l:name

    " PowerShellに渡すため、パスをWindows形式 (C:\...) に変換する
    let l:winpath = s:WinPath(l:path)

    " クリップボードに画像があればPNGで保存し、なければ終了コード1で終わる
    let l:script = 'Add-Type -AssemblyName System.Windows.Forms,System.Drawing;'
          \ . '$img = [Windows.Forms.Clipboard]::GetImage();'
          \ . 'if ($img) {'
          \ . "  $img.Save('" . l:winpath . "', [Drawing.Imaging.ImageFormat]::Png)"
          \ . '} else { exit 1 }'

    " クリップボードの読み取りにはSTA (シングルスレッドアパートメント) が必要
    if s:RunPowerShell(l:ps_exe, l:script) != 0
        echoerr 'PasteImage: クリップボードに画像がありません'
        return
    endif

    " カーソル行の位置にMarkdownの画像リンクを挿入する
    call append(line('.') - 1, '![](images/' . l:name . ')')
endfunction

" Leader + p で画像を貼り付ける
nnoremap <silent> <Leader>p :call <SID>PasteImage()<CR>

" ========================================
" Open Image (mintty / Cygwin / MSYS2 / Git Bash / Windows版gvim)
" ========================================

" カーソル行の画像リンク ![](images/a.png) を、Windowsの画像ビューアで開く。
" Vimの中では画像を表示できないため、PNGなどの既定のアプリに任せる。
" 開く位置や大きさは、そのアプリ側の動作で決まる。
"
" 使い方: 画像リンクのある行で Leader + i を押す (行のどこにいてもよい)
"         1行に複数あるときは、最初の画像を開く
function! s:OpenImage() abort
    if !executable('explorer.exe') || !s:CanWinPath()
        echo 'OpenImage: explorer.exe または cygpath が見つかりません'
        return
    endif

    " ![説明](パス) のパスの部分を取り出す
    let l:link = matchstr(getline('.'), '!\[[^]]*\](\zs[^)]\+\ze)')
    if l:link ==# ''
        echo 'OpenImage: この行に画像リンクがありません'
        return
    endif

    " 相対パスは、編集中ファイルのあるフォルダを起点にする
    let l:path = l:link =~# '^\(/\|\a:[/\\]\)' ? l:link : expand('%:p:h') . '/' . l:link
    if !filereadable(l:path)
        echo 'OpenImage: 画像が見つかりません: ' . l:path
        return
    endif

    " パスをWindows形式 (C:\...) に変換し、既定のアプリで開く
    let l:winpath = s:WinPath(l:path)
    if has('win32')
        " :!start はWindows版Vimの機能で、終了を待たずに別のアプリを起動する
        silent execute '!start explorer.exe ' . shellescape(l:winpath, 1)
    else
        call job_start(['explorer.exe', l:winpath])
    endif
endfunction

" Leader + i で画像を開く (i は image の i)
nnoremap <silent> <Leader>i :call <SID>OpenImage()<CR>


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
