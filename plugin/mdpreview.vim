" mdpreview.vim - Markdownを一時HTMLにしてブラウザでプレビューする（外部依存なし）
"
" - HTMLはVimの一時フォルダ（tempname()）に作るので、リポジトリには何も残らない
"   （Vimを終了すると一時フォルダごと消える）
" - <base href> で元の.mdのフォルダを起点にするので、相対パスの画像もそのまま表示される
" - Markdownの変換はこのファイルに入っている素のJavaScriptで行う（ライブラリ・ネット接続不要）
"   対応: 見出し / 段落・改行 / 太字・斜体・取り消し線 / コード（インライン・ブロック）/ 引用
"         箇条書き・番号付き（入れ子）/ チェックボックス / リンク（参照形式含む）/ 画像 / 表 / 水平線 / HTMLタグ
"   未対応: 脚注、シンタックスハイライト、数式、Mermaid。細かい仕様の境界ケースはGitHubと違うことがある
" - .md同士のリンクは生の.mdが開く（割り切り）
" - 他人のファイルを開いても安全なように、二重に守っている:
"     1. Content-Security-Policy で、このファイルのスクリプト以外のJS・外部通信・フォーム・iframeを禁止
"     2. Markdown内のHTMLから <script> <iframe> <meta> <form> などのタグと onerror= などの属性を除去
"   画像はローカル（file:）だけ表示し、外部の画像（https://〜）は既定で読み込まない
"
" 使い方:
"   :MdPreview       ブラウザで開く（以後、保存するたびに更新）
"   :MdPreviewStop   更新をやめる
"
" 設定（任意）:
"   let g:mdpreview_live = 1          保存しなくても、ノーマルモードでの変更・挿入モードを抜けたときに更新
"   let g:mdpreview_breaks = 1        段落内の改行をそのまま改行として表示（GitHubは空白扱い）
"   let g:mdpreview_interval = 1000   変更を確かめる間隔(ms)。0で自動更新しない（F5で手動）
"   let g:mdpreview_open_cmd = ['firefox']   ブラウザを指定したい場合
"   let g:mdpreview_remote_images = 1   外部の画像も表示する（開いたことが画像のサーバーに伝わるので注意）

if exists('g:loaded_mdpreview')
  finish
endif
let g:loaded_mdpreview = 1

let g:mdpreview_remote_images = get(g:, 'mdpreview_remote_images', 0)
let g:mdpreview_live     = get(g:, 'mdpreview_live', 0)
let g:mdpreview_breaks   = get(g:, 'mdpreview_breaks', 0)
let g:mdpreview_interval = get(g:, 'mdpreview_interval', 1000)

" ---------------------------------------------------------------- CSS
let s:css =<< END
:root { color-scheme: light dark; --fg:#1f2328; --bg:#fff; --muted:#59636e; --border:#d1d9e0; --code:#f6f8fa; --link:#0969da; }
@media (prefers-color-scheme: dark) { :root { --fg:#e6edf3; --bg:#0d1117; --muted:#9198a1; --border:#3d444d; --code:#151b23; --link:#4493f8; } }
body { margin:0; background:var(--bg); color:var(--fg); font:16px/1.7 -apple-system,"Segoe UI","Noto Sans JP","Hiragino Sans","Yu Gothic UI",Meiryo,sans-serif; }
#out { max-width:900px; margin:0 auto; padding:2em 1em 4em; overflow-wrap:break-word; }
#out > :first-child { margin-top:0; }
h1, h2, h3, h4, h5, h6 { margin:1.5em 0 .6em; line-height:1.25; font-weight:600; }
h1 { font-size:2em; padding-bottom:.3em; border-bottom:1px solid var(--border); }
h2 { font-size:1.5em; padding-bottom:.3em; border-bottom:1px solid var(--border); }
h3 { font-size:1.25em; } h4 { font-size:1em; } h5 { font-size:.875em; } h6 { font-size:.85em; color:var(--muted); }
p, ul, ol, blockquote, pre, table { margin:0 0 1em; }
a { color:var(--link); text-decoration:none; } a:hover { text-decoration:underline; }
ul, ol { padding-left:2em; } li + li { margin-top:.25em; } li > ul, li > ol { margin:.25em 0 0; }
li.task { list-style:none; } li.task > input { margin:0 .4em 0 -1.4em; vertical-align:middle; }
blockquote { padding:0 1em; color:var(--muted); border-left:.25em solid var(--border); }
code { font-family:ui-monospace,SFMono-Regular,Consolas,"BIZ UDGothic",monospace; font-size:85%; background:var(--code); padding:.2em .4em; border-radius:6px; }
pre { background:var(--code); padding:1em; border-radius:6px; overflow:auto; line-height:1.45; }
pre code { padding:0; background:none; }
hr { height:.25em; padding:0; margin:1.5em 0; background:var(--border); border:0; }
table { border-collapse:collapse; display:block; width:max-content; max-width:100%; overflow:auto; }
th, td { padding:6px 13px; border:1px solid var(--border); } th { font-weight:600; }
tr:nth-child(2n) td { background:var(--code); }
img { max-width:100%; }
END

" ---------------------------------------------------------------- Markdown → HTML（素のJS）
let s:js =<< END
"use strict";
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const escText = s => s.replace(/&(?!#?\w+;)/g, '&amp;').replace(/</g, '&lt;');

const RE = {
  fence: /^ {0,3}(`{3,}|~{3,})\s*([^\s`]*)/,
  heading: /^ {0,3}(#{1,6})(?:[ \t]+(.*?))?(?:[ \t]+#+)?[ \t]*$/,
  hr: /^ {0,3}([-*_])(?:[ \t]*\1){2,}[ \t]*$/,
  quote: /^ {0,3}>/,
  list: /^( {0,3})([-*+]|\d{1,9}[.)])([ \t]+|$)/,
  html: /^ {0,3}<(?:[a-zA-Z][\w-]*|\/[a-zA-Z]|!--)/,
  blank: /^\s*$/,
  delim: /^\s*\|?\s*:?-+:?\s*(?:\|\s*:?-+:?\s*)*\|?\s*$/,
  refdef: /^ {0,3}\[([^\]]+)\]:\s*<?(\S+?)>?(?:\s+["'(]([^"')]*)["')])?\s*$/,
};
let refs = {}, slugs = new Set(), stash = [];
const put = h => '\uE000' + (stash.push(h) - 1) + '\uE001';

function parse(src) {
  refs = {}; slugs = new Set(); stash = [];
  // 参照リンクの定義 [id]: url を先に集める（コードブロックの中は除く）
  const lines = []; let fence = null;
  for (const l of src.replace(/\r\n?/g, '\n').replace(/\t/g, '    ').split('\n')) {
    const f = l.match(RE.fence);
    if (fence) {
      if (f && f[1][0] === fence[0] && f[1].length >= fence.length && !f[2]) fence = null;
    } else if (f) {
      fence = f[1];
    } else {
      const r = l.match(RE.refdef);
      if (r) { refs[r[1].toLowerCase()] = { url: r[2], title: r[3] }; continue; }
    }
    lines.push(l);
  }
  return blocks(lines, false);
}

function isTable(lines, i) {
  return lines[i].includes('|') && i + 1 < lines.length && lines[i + 1].includes('|') && RE.delim.test(lines[i + 1]);
}

function isBlockStart(lines, i) {
  const l = lines[i];
  return RE.fence.test(l) || RE.heading.test(l) || RE.hr.test(l) || RE.quote.test(l) || RE.list.test(l) || isTable(lines, i);
}

// tight: リストの詰めた項目の中なら段落を <p> で囲まない
function blocks(lines, tight) {
  const out = [];
  let i = 0, m;
  while (i < lines.length) {
    const l = lines[i];
    if (RE.blank.test(l)) { i++; continue; }

    if ((m = l.match(RE.fence))) {
      const ch = m[1][0], n = m[1].length, lang = m[2], buf = [];
      const strip = new RegExp('^ {0,' + l.match(/^ */)[0].length + '}');
      i++;
      while (i < lines.length) {
        const c = lines[i].match(/^ {0,3}(`{3,}|~{3,})\s*$/);
        if (c && c[1][0] === ch && c[1].length >= n) { i++; break; }
        buf.push(lines[i].replace(strip, ''));
        i++;
      }
      out.push('<pre><code' + (lang ? ' class="language-' + esc(lang) + '"' : '') + '>' + esc(buf.join('\n')) + '</code></pre>');
      continue;
    }

    if (/^ {4}/.test(l)) {
      const buf = [];
      while (i < lines.length && (/^ {4}/.test(lines[i]) || RE.blank.test(lines[i]))) buf.push(lines[i++].slice(4));
      while (buf.length && RE.blank.test(buf[buf.length - 1])) buf.pop();
      out.push('<pre><code>' + esc(buf.join('\n')) + '</code></pre>');
      continue;
    }

    if ((m = l.match(RE.heading))) { out.push(heading(m[1].length, m[2] || '')); i++; continue; }
    if (RE.hr.test(l)) { out.push('<hr>'); i++; continue; }

    if (RE.quote.test(l)) {
      const buf = [];
      while (i < lines.length && RE.quote.test(lines[i])) buf.push(lines[i++].replace(/^ {0,3}> ?/, ''));
      out.push('<blockquote>\n' + blocks(buf, false) + '\n</blockquote>');
      continue;
    }

    if (RE.list.test(l)) { const r = list(lines, i); out.push(r.html); i = r.i; continue; }
    if (isTable(lines, i)) { const r = table(lines, i); out.push(r.html); i = r.i; continue; }

    if (RE.html.test(l)) {
      const buf = [];
      while (i < lines.length && !RE.blank.test(lines[i])) buf.push(lines[i++]);
      out.push(buf.join('\n'));
      continue;
    }

    // 段落（下が === / --- なら見出し）
    const buf = [l.replace(/^\s+/, '')];
    let level = 0;
    i++;
    while (i < lines.length && !RE.blank.test(lines[i])) {
      if (/^ {0,3}=+\s*$/.test(lines[i])) { level = 1; i++; break; }
      if (/^ {0,3}-+\s*$/.test(lines[i])) { level = 2; i++; break; }
      if (isBlockStart(lines, i)) break;
      buf.push(lines[i++].replace(/^\s+/, ''));
    }
    const text = buf.join('\n');
    if (level) out.push(heading(level, text));
    else out.push(tight ? inline(text) : '<p>' + inline(text) + '</p>');
  }
  return out.join('\n');
}

function heading(lv, text) {
  // GitHub風のid（ページ内リンク #見出し 用）
  const base = text.replace(/!?\[([^\]]*)\]\([^)]*\)/g, '$1').replace(/<[^>]+>/g, '').replace(/[`*_~]/g, '')
    .trim().toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, '').replace(/\s/g, '-');
  let id = base, n = 0;
  while (slugs.has(id)) id = base + '-' + (++n);
  slugs.add(id);
  return '<h' + lv + ' id="' + esc(id) + '">' + inline(text) + '</h' + lv + '>';
}

function list(lines, i) {
  const first = lines[i].match(RE.list);
  const ordered = /\d/.test(first[2]);
  const start = ordered ? parseInt(first[2], 10) : 1;
  const items = [];
  let loose = false;
  while (i < lines.length) {
    const m = lines[i].match(RE.list);
    if (!m || /\d/.test(m[2]) !== ordered || RE.hr.test(lines[i])) break;
    const pad = m[3].length >= 1 && m[3].length <= 4 ? m[3].length : 1;
    const indent = m[1].length + m[2].length + pad;
    const buf = [lines[i].slice(indent)];
    let blank = false;
    i++;
    while (i < lines.length) {
      const ln = lines[i];
      if (RE.blank.test(ln)) { buf.push(''); blank = true; i++; continue; }
      if (ln.match(/^ */)[0].length >= indent) {
        if (blank) loose = true;
        buf.push(ln.slice(indent)); blank = false; i++;
        continue;
      }
      if (blank || RE.list.test(ln) || isBlockStart(lines, i)) break;
      buf.push(ln.replace(/^\s+/, '')); i++;   // 字下げなしの続きの行
    }
    while (buf.length && buf[buf.length - 1] === '') buf.pop();
    items.push(buf);
    if (blank) {
      const n = i < lines.length && lines[i].match(RE.list);
      if (n && /\d/.test(n[2]) === ordered && !RE.hr.test(lines[i])) loose = true;
      else break;
    }
  }
  const lis = items.map(buf => {
    let pre = '', cls = '';
    const t = buf[0].match(/^\[([ xX])\][ \t]+/);
    if (t) {
      buf = [buf[0].slice(t[0].length)].concat(buf.slice(1));
      pre = '<input type="checkbox" disabled' + (t[1] === ' ' ? '' : ' checked') + '> ';
      cls = ' class="task"';
    }
    return '<li' + cls + '>' + pre + blocks(buf, !loose) + '</li>';
  });
  const tag = ordered ? 'ol' : 'ul';
  return {
    html: '<' + tag + (ordered && start !== 1 ? ' start="' + start + '"' : '') + '>\n' + lis.join('\n') + '\n</' + tag + '>',
    i,
  };
}

function cells(s) {
  s = s.trim().replace(/^\|/, '').replace(/(^|[^\\])\|$/, '$1');
  return s.split(/(?<!\\)\|/).map(c => c.trim().replace(/\\\|/g, '|'));
}

function table(lines, i) {
  const head = cells(lines[i]);
  const align = cells(lines[i + 1]).map(c =>
    /^:-+:$/.test(c) ? 'center' : /^-+:$/.test(c) ? 'right' : /^:-+$/.test(c) ? 'left' : '');
  const cell = (tag, c, k) =>
    '<' + tag + (align[k] ? ' style="text-align:' + align[k] + '"' : '') + '>' + inline(c) + '</' + tag + '>';
  let html = '<table>\n<thead><tr>' + head.map((c, k) => cell('th', c, k)).join('') + '</tr></thead>\n<tbody>\n';
  i += 2;
  while (i < lines.length && !RE.blank.test(lines[i]) && lines[i].includes('|')) {
    const row = cells(lines[i++]);
    html += '<tr>' + head.map((_, k) => cell('td', row[k] || '', k)).join('') + '</tr>\n';
  }
  return { html: html + '</tbody>\n</table>', i };
}

const LINK = /\[((?:[^\[\]]|\[[^\[\]]*\])*)\]\(\s*<?([^\s<>)]*)>?(?:\s+["']([^"']*)["'])?\s*\)/g;
const img = (alt, u, t) =>
  '<img src="' + esc(u) + '" alt="' + esc(alt) + '"' + (t ? ' title="' + esc(t) + '"' : '') + '>';
const link = (txt, u, t) =>
  '<a href="' + esc(u) + '"' + (t ? ' title="' + esc(t) + '"' : '') + '>' + inline(txt) + '</a>';
const ref = (k) => refs[k.toLowerCase()];

// 変換済みの部分は put() で退避し、最後に戻す
function inline(s) {
  s = s.replace(/\\([!-\/:-@\[-`{-~])/g, (_, c) => put(esc(c)));
  s = s.replace(/(`+)(?!`)([\s\S]*?[^`])\1(?!`)/g,
    (_, t, c) => put('<code>' + esc(c.replace(/\n/g, ' ').replace(/^ (.*) $/, '$1')) + '</code>'));
  s = s.replace(/<((?:https?|ftp|mailto):[^\s<>]+)>/g, (_, u) => put('<a href="' + esc(u) + '">' + esc(u) + '</a>'));
  s = s.replace(new RegExp('!' + LINK.source, 'g'), (_, alt, u, t) => put(img(alt, u, t)));
  s = s.replace(/!\[([^\]]*)\]\[([^\]]*)\]/g, (m, alt, r) => { const d = ref(r || alt); return d ? put(img(alt, d.url, d.title)) : m; });
  s = s.replace(LINK, (_, txt, u, t) => put(link(txt, u, t)));
  s = s.replace(/\[([^\]]+)\]\[([^\]]*)\]/g, (m, txt, r) => { const d = ref(r || txt); return d ? put(link(txt, d.url, d.title)) : m; });
  s = s.replace(/\[([^\]]+)\](?![\[(])/g, (m, txt) => { const d = ref(txt); return d ? put(link(txt, d.url, d.title)) : m; });
  s = s.replace(/<!--[\s\S]*?-->|<\/?[a-zA-Z][\w-]*(?:\s[^<>]*)?\/?>/g, h => put(h));
  s = escText(s);
  s = s.replace(/\bhttps?:\/\/[^\s<"]*[^\s<".,:;'")\]!?]/g, u => put('<a href="' + u + '">' + u + '</a>'));
  s = s.replace(/\*\*(?=\S)([\s\S]*?\S)\*\*/g, '<strong>$1</strong>')
       .replace(/(^|[^\w])__(?=\S)([\s\S]*?\S)__(?!\w)/g, '$1<strong>$2</strong>')
       .replace(/\*(?=[^\s*])([\s\S]*?[^\s*])\*/g, '<em>$1</em>')
       .replace(/(^|[^\w])_(?=[^\s_])([\s\S]*?[^\s_])_(?!\w)/g, '$1<em>$2</em>')
       .replace(/~~(?=\S)([\s\S]*?\S)~~/g, '<del>$1</del>');
  s = OPT.breaks ? s.replace(/\\?\n/g, '<br>\n') : s.replace(/(?: {2,}|\\)\n/g, '<br>\n');
  while (/\uE000\d+\uE001/.test(s)) s = s.replace(/\uE000(\d+)\uE001/g, (_, n) => stash[n]);
  return s;
}

// ---------------------------------------------------------------- ページ側の処理
// Markdown内のHTMLから危険なタグ・属性を取り除く（CSPと二重の守り）
function sanitize(html) {
  const t = document.createElement('template');
  t.innerHTML = html;   // template の中身は実行も読み込みもされない
  t.content.querySelectorAll('script,meta,base,link,iframe,frame,frameset,object,embed,form,portal')
    .forEach(e => e.remove());
  for (const e of t.content.querySelectorAll('*')) {
    for (const a of [...e.attributes]) {
      const v = a.value.replace(/[\s\u0000-\u001f]/g, '').toLowerCase();
      if (a.name.startsWith('on') ||
          (/^(href|src|action|formaction|xlink:href)$/.test(a.name) && /^(javascript|vbscript|data:text)/.test(v))) {
        e.removeAttribute(a.name);
      }
    }
  }
  return t.content;
}

if (typeof document !== 'undefined') {
  const out = document.getElementById('out');
  const nonce = document.currentScript.nonce;
  // 前後から見て同じブロックは古い要素を残し、間の変わった部分だけ入れ替える
  // （触っていない画像は読み込み直さないので、ちらつかない）
  const patch = frag => {
    const olds = [...out.childNodes], news = [...frag.childNodes];
    let a = 0, b = 0;
    while (a < olds.length && a < news.length && olds[a].isEqualNode(news[a])) a++;
    while (b < olds.length - a && b < news.length - a &&
           olds[olds.length - 1 - b].isEqualNode(news[news.length - 1 - b])) b++;
    const ref = olds[olds.length - b] || null;
    for (let k = a; k < olds.length - b; k++) olds[k].remove();
    for (let k = a; k < news.length - b; k++) out.insertBefore(news[k], ref);
  };
  // 本文はVimが別ファイル（データ用のJS）に書き出す。中身が変わったときだけ描き直す
  let last = null;
  window.mdpreviewUpdate = src => {
    if (src === last) return;
    last = src;
    const y = window.scrollY;
    patch(sanitize(parse(src)));
    window.scrollTo(0, y);
  };
  // データ用のJSを読み直す（ページ自体は再読み込みしないのでちらつかない）
  const poll = () => {
    if (document.hidden) return;
    const s = document.createElement('script');
    s.nonce = nonce;
    s.src = OPT.data + '?t=' + Date.now();
    s.onload = s.onerror = () => s.remove();
    document.head.appendChild(s);
  };
  poll();
  if (OPT.interval > 0) setInterval(poll, OPT.interval);
  // <base> のせいでページ内リンク(#...)がずれるのを補正
  document.addEventListener('click', e => {
    const a = e.target.closest('a[href^="#"]');
    if (!a) return;
    e.preventDefault();
    const t = document.getElementById(decodeURIComponent(a.getAttribute('href').slice(1)));
    if (t) t.scrollIntoView();
  });
}
END

" ---------------------------------------------------------------- Vim側

" Git Bash(/c/...) や WSL(/mnt/c/...) のパスを C:/... 形式にする
function! s:winpath(path) abort
  for tool in ['cygpath', 'wslpath']
    if executable(tool)
      let r = trim(system(tool . ' -m ' . shellescape(a:path)))
      if !v:shell_error && r !=# ''
        return r
      endif
    endif
  endfor
  return substitute(a:path, '\\', '/', 'g')
endfunction

function! s:fileurl(path, isdir) abort
  let p = s:winpath(a:path)
  for [from, to] in [['%', '%25'], [' ', '%20'], ['#', '%23'], ['?', '%3F']]
    let p = substitute(p, from, to, 'g')
  endfor
  if a:isdir && p !~# '/$'
    let p .= '/'
  endif
  if p =~# '^//'          " UNC (\\wsl.localhost\... など)
    return 'file:' . p
  endif
  return 'file://' . (p =~# '^/' ? '' : '/') . p
endfunction

function! s:htmlescape(s) abort
  return substitute(substitute(substitute(a:s, '&', '\&amp;', 'g'), '<', '\&lt;', 'g'), '>', '\&gt;', 'g')
endfunction

" ページの枠（最初に1回だけ書き出す）
function! s:html() abort
  let opt = json_encode({
        \ 'breaks': g:mdpreview_breaks ? v:true : v:false,
        \ 'interval': g:mdpreview_interval,
        \ 'data': s:fileurl(b:mdpreview_data, 0),
        \ })
  " 開くたびに変わる合言葉（nonce）。これが付いた自分のスクリプトだけ実行を許す
  let nonce = printf('%08x%08x%08x', rand(), rand(), rand())
  let img = 'file: data: blob:' . (g:mdpreview_remote_images ? ' https:' : '')
  let csp = "default-src 'none'; script-src 'nonce-" . nonce . "'; style-src 'unsafe-inline'; img-src " . img . "; form-action 'none'"
  return [
        \ '<!DOCTYPE html>',
        \ '<html><head><meta charset="utf-8">',
        \ '<meta http-equiv="Content-Security-Policy" content="' . csp . '">',
        \ '<base href="' . s:fileurl(expand('%:p:h'), 1) . '">',
        \ '<title>' . s:htmlescape(expand('%:t')) . '</title>',
        \ '<style>',
        \ ] + s:css + [
        \ '</style>',
        \ '</head><body>',
        \ '<article id="out"></article>',
        \ '<script nonce="' . nonce . '">',
        \ 'const OPT = ' . opt . ';',
        \ ] + s:js + [
        \ '</script>',
        \ '</body></html>',
        \ ]
endfunction

" 本文（保存などのたびに書き出す）。ページ側がこれを読み直して描き直す
function! s:write() abort
  if exists('b:mdpreview_data')
    let src = join(getline(1, '$'), "\n")
    call writefile(['mdpreviewUpdate(' . json_encode(src) . ');'], b:mdpreview_data)
  endif
endfunction

function! s:open(path) abort
  let target = s:winpath(a:path)
  if exists('g:mdpreview_open_cmd')
    let cmd = g:mdpreview_open_cmd + [target]
  elseif has('win32')
    let cmd = ['cmd', '/c', 'start', '', target]
  elseif executable('explorer.exe')          " Git Bash / WSL
    let cmd = ['explorer.exe', substitute(target, '/', '\\', 'g')]
  elseif executable('xdg-open')
    let cmd = ['xdg-open', a:path]
  elseif executable('open')
    let cmd = ['open', a:path]
  else
    echohl ErrorMsg | echomsg 'mdpreview: ブラウザを開く方法が見つかりません: ' . target | echohl None
    return
  endif
  call job_start(cmd)
endfunction

function! s:preview() abort
  if !exists('b:mdpreview_html')
    let base = tempname()
    let b:mdpreview_html = base . '.html'
    let b:mdpreview_data = base . '.js'
  endif
  call s:write()
  call writefile(s:html(), b:mdpreview_html)
  call s:open(b:mdpreview_html)
  augroup mdpreview_buf
    autocmd! * <buffer>
    autocmd BufWritePost <buffer> call s:write()
    if g:mdpreview_live
      autocmd TextChanged,InsertLeave <buffer> call s:write()
    endif
  augroup END
endfunction

function! s:stop() abort
  silent! unlet b:mdpreview_html b:mdpreview_data
  silent! autocmd! mdpreview_buf * <buffer>
endfunction

command! MdPreview     call s:preview()
command! MdPreviewStop call s:stop()
