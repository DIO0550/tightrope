#!/usr/bin/env bash
#
# Rust のコメントが doc だけになっているかの検査(`rules/coding.md`「コメントは doc だけにする」)。
#
# 使い方: bash harness/githooks/lib/comment-style.sh <根>...
# 外れた行を見出しの下に `<根>/<ファイル>:<行>: <行の中身>`(読めない形は `<根>/<ファイル>:<行>: 読めない形(<形>)`)で並べて exit 1。
# 無ければ何も出さずに exit 0。<根> を 1 つも渡さない・<根> がディレクトリでない・走査に失敗した・隣の
# `test-file-path.sh`・`rust-lexical.sh`・`rust-tokens.sh` を読み込めない・既定のシェルオプションへ戻せない(隣の
# `inherited-shell-state.sh` を読み込めないときを含む)ときは、理由を `comment-style: <理由>` で標準エラーへ出して exit 2。
#
# 拾う行。コメントは隣の `rust-tokens.sh` の字句分けで読むので、行のどこにあっても拾い、文字列の中の字は拾わない。
# doc と通常のコメントの見分け方も、その冒頭の「読み方」。1 行に当たるコメントが 2 つ以上あっても 1 件。読めない形は、同じ行の
# コメントとは別に 1 件出す。
# - 通常のコメントのある行。複数行のブロックは、かかる行をすべて出す
# - doc の中身が `Why:` / `Why not:` / `Why not（..）:` で始まる行。行コメントの doc でもブロックの doc でも、行頭の空白と `*` 1 つを
#   飛ばした後ろを見る。行コメントの doc でも `*` を飛ばすのは、`comment_text` が行コメントとブロックを区別しないため。
#   対の取れた括弧は入れ子も含めて中身ごと除いてから照らすので、行頭の括弧の後ろの Why(`/// (注) Why:`)も拾う
# - 読めない形。コメントを見分けられないので落とす
#   - 文字と読めない `'`
#   - ファイルの終わりまで閉じない文字列かコメント
#   - 1 行目の shebang(BOM を外して `#!` で始まり、その後ろの空白を飛ばした字が `[` でない行)。字句分けに渡さず、次の行から
#     読む。`#!` と `[` の間に改行かコメントを挟んだ内側の属性も、shebang と読んで落とす
#
# 見ない形・ずれ
# - 行頭の `-`・`#`・`**` の後ろの Why(`/// - Why:`・`/// **Why:**`)と、`#[doc = "Why: …"]`
# - ブロックの doc。`rules/coding.md` は行の形(`///` / `//!`)を求めるが、この検査はブロックの doc であることでは落とさない
# - `.rs` 以外のファイルと、<根> の下のシンボリックリンク(<根> 自身がリンクなら、リンク先を見る)
# - <根> の下の `fixtures/`(解析対象のサンプル)。<根> 自身の名前が `fixtures` でも、<根> の下は見る
#
# Why(`rust-tokens.sh` の骨組み `rust_token_check_awk` を連結しない): 骨組みは出すパスの頭が `crates/` に決まっていて、渡された
# <根> を出せず、この検査が見ない括弧の対の報告も出す。

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "comment-style: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'comment-style: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state comment-style || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'comment-style: %s\n' "$1" >&2
  exit 2
}

. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"
. "$here/rust-lexical.sh" || exit_unavailable "$here/rust-lexical.sh を読み込めません"
. "$here/rust-tokens.sh" || exit_unavailable "$here/rust-tokens.sh を読み込めません"

[ "$#" -gt 0 ] ||
  exit_unavailable '根に検査するディレクトリ(crates など)を 1 つ以上渡してください（受け取った根の数: 0）'

for root in "$@"; do
  [ -d "$root" ] || exit_unavailable "$root はディレクトリではありません"
done

violations_awk='
function report(ln, message) { print path ":" ln ": " message }
function report_unreadable(ln, form) { report(ln, "読めない形(" form ")") }
function has_shebang_spelling(line) {
  if (substr(line, 1, 3) == "\357\273\277") line = substr(line, 4)
  if (substr(line, 1, 2) != "#!") return 0
  line = substr(line, 3)
  gsub(ENVIRON["RUST_TOKENS_WHITESPACE"], " ", line)
  return line !~ /^ *[[]/
}
function starts_with_why(text) {
  gsub(/（/, "(", text)
  gsub(/）/, ")", text)
  gsub(/：/, ":", text)
  while (gsub(/[(][^()]*[)]/, "", text)) {}
  return text ~ /^ *([*] *)?Why( not)? *:/
}
function is_forbidden_comment(c) { return !comment_is_doc[c] || starts_with_why(comment_text[c]) }
function check_line(line,   is_shebang, c) {
  is_shebang = FNR == 1 && has_shebang_spelling(line)
  if (is_shebang) { report_unreadable(FNR, "shebang"); return }
  lex_line(line)
  for (c = 1; c <= comment_count; c++) {
    if (!is_forbidden_comment(c)) continue
    report(FNR, line)
    return
  }
}
function begin_file(   relative_path) {
  relative_path = relative_path_of(FILENAME)
  path = ENVIRON["COMMENT_STYLE_ROOT"] "/" relative_path
  in_scope = relative_path !~ /(^|\/)fixtures\//
  reset_lexing()
}
function end_file() {
  if (has_unclosed_string_or_comment()) report_unreadable(last_line, "閉じない文字列かコメント")
}
FNR == 1 { if (in_scope) end_file(); begin_file() }
!in_scope { next }
{ last_line = FNR; check_line($0) }
END { if (in_scope) end_file() }
'

found=""
for root in "$@"; do
  lines="$(COMMENT_STYLE_ROOT="${root%/}" RUST_TOKENS_WHITESPACE="$rustc_whitespace_pattern" LC_ALL=C \
    awk_rs_files_under "$root" "$test_file_path_awk$rust_lexical_awk$rust_tokens_awk$violations_awk")"
  scan_status=$?
  if [ "$scan_status" -ne 0 ]; then
    exit_unavailable "$root の走査に失敗しました(終了コード $scan_status)"
  fi
  if [ -n "$lines" ]; then
    found="${found}${lines}"$'\n'
  fi
done

if [ -z "$found" ]; then
  exit 0
fi

printf 'doc 以外のコメントがあります。コメントは doc(`///` / `//!`)だけにし、Why / Why not は Issue かコミットメッセージに書いてください(4 本以上の `/`・`/***`・`/**/` は doc ではなく通常のコメント。読めない形は、コメントを見分けられないので落とす):\n'
printf '%s' "$found"
exit 1
