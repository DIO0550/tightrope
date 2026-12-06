#!/usr/bin/env bash
#
# crates の Rust に、3 つ以上の条件を論理演算子(`&&` / `||`)でつないだ式が無いかの検査(`rules/naming.md`「条件を組んだ式に
# 名前を付ける」)。
#
# 直し方
# - 左の 2 つの条件が 1 つの部分式になる式(`a && b && c`・`a && b || c`)は、左から 2 つずつ束ねて名前を付けた変数に分ける
#   (`let ab = a && b; ab && c`)。評価の順と短絡は変わらない
# - 左の 2 つが部分式にならない式(`a && (b || c)`・`a || b && c`)で右の条件が前の条件に守られているもの
#   (`i < v.len() && (v[i] == 0 || v[i] == 1)`。前へ出して変数に分けると、守りの外で評価する)と、let chain で束縛した名前を
#   使う条件(束縛より前では名前が無い)は、関数・メソッド(`is_some_and` など)か `if` の入れ子へ出す
#
# 使い方: bash harness/githooks/lib/chained-conditions.sh [<workspace の根>]   (<workspace の根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に違反の行を並べ替えて(同じ行は 1 行にまとめて)出し、exit 1。<ファイル> は根からのパス
# (`crates/…`)。違反の行は次の形。
#   <ファイル>:<行>: 3 つ以上の条件をつないだ式
#     行は、その式の 1 つ目の二項の `&&` / `||` の行
#   <ファイル>:<行>: 読めない形(<形>)
#     形は 文字(文字にもライフタイムにも読めない `'` の行)/ 閉じない文字列かコメント(ファイルの最後の行)/
#     閉じない括弧(閉じていない開き括弧のうち一番外側のものの行)/ 余分な閉じ括弧(その閉じ括弧の行)
# 検査できないときは、理由を `chained-conditions: <理由>` で標準エラーへ出して exit 2。理由は
# 隣の `test-file-path.sh` / `rust-lexical.sh` / `rust-tokens.sh` を読み込めない / `<根>/crates` がディレクトリでない /
# 走査(find・awk・sort)に失敗した、のどれか。
#
# 照らすファイル: `<根>/crates` の下のすべての `.rs`(src・単体テスト・結合テスト・`build.rs` など。crate の一覧を持たない)の
# うち、`test-file-path.sh` の `is_crate_fixtures_path` に当たらないもの。字句は `rust-tokens.sh` の `rust_tokens_awk` で分ける
# (doc・コメント・文字列・raw 文字列の中は字句にならない)。
#
# 数え方
# - 式ごとに、二項の `&&` / `||` を数える。式を終えるときに 2 つ以上(条件が 3 つ以上)なら出す
# - `(` は、直前の字句が `)` / `]` / 呼べる名前(識別子で `rust-lexical.sh` の `rust_keyword` に無い語。`Self` と生の識別子を
#   含む)/ マクロの `!`(直前が呼べる名前の `!`)なら呼び出しの括弧で、中を別の式に数える。それ以外はグループの括弧で、
#   中の最初の字句が下の `own_expression_group_head` の字句(クロージャの頭の `|` / `||` / `move` と、条件を持つ式の `if` /
#   `match` / `while`)なら、呼び出しの括弧と同じく中を別の式に数える(`a && (|| b && c)()` と
#   `a && (if b && c { d } else { e })` は外も中も 2 つ)。それ以外は中を外と同じ式に数える(`a && (b || c)` と
#   `!(a && b) && c` は 3 つ)
# - `[` は中を別の式に数える。`{` は今の式を終え、中を別の式に数える(閉じた後の続きは、新しく始めた式に数える)
# - `,` / `;` / `=>` は今の式を終える(クロージャの本体は、呼び出しの括弧・クロージャの頭で始まるグループの括弧・`,`・`;`
#   で区切った範囲で数える)
# - `&&` / `||` は、直前がファイルの先頭・ライフタイム・下の `symbol_before_unary` の記号・下の `keyword_before_unary` の
#   キーワードなら単項(参照の `&&x`・型の `&&str`・引数の無いクロージャの `|| x`)として数えず、それ以外は二項として数える
#
# 漏れの倒れる向き
# - 単項の直前に置ける記号(`symbol_before_unary`)とキーワード(`keyword_before_unary`)の一覧は、漏れると単項を二項と読み、
#   落とす側へ倒れる(一覧を空にすると、ファイルの先頭とライフタイムの後ろを除くすべての `&&` / `||` を二項と読む)
# - 呼び出しの括弧は「`rust_keyword` に無い語」で決める(キーワードが漏れたときの倒れ方は `rust-lexical.sh` の冒頭の Why)。
#   呼ばれうる名前は列挙できないので、呼び出しの側を許可リストにはできない
# - 2 つの単項の一覧と `rust_keyword` は、倒れる向きが違うので使い回さない
# - 中を別の式に数えるグループの括弧の頭の一覧(`own_expression_group_head`)は、漏れるとその括弧の中を外と同じ式に数え、
#   落とす側へ倒れる(一覧を空にすると、すべてのグループの括弧の中を外と同じ式に数える)
#
# 落とす側へ倒した代償と、避け方
# - 比較の両辺に置いた 2 つの鎖(`(a && b) == (c && d)`)を 1 つの式と数えて出す → 片方を変数へ出す
# - ターボフィッシュの呼び出し(`f::<T>(a && b) && c`)の括弧をグループと読み、3 つと数えて出す → 引数を変数へ出す
# - `;` を置かない文の後ろの、引数の無いクロージャ(`if c {}` の次の行の `|| x && y`)の `||` を、`}` の後ろなので二項と読み、
#   3 つと数えて出す → クロージャを `let` で変数へ出す
# - 二項の `&&` / `||` を持つ式の中で、グループの括弧の頭以外に置いた条件を持つ式(`if` / `match` / `while`)の条件
#   (`x || if b && c { d } else { e }`・`a == (x || if b && c { d } else { e })` の `b && c`)を外と同じ式に数え、3 つと数えて
#   出す → その式を括弧で囲んでグループの頭に置く(`x || (if b && c { d } else { e })`)か、変数へ出す
#
# 見ない形
# - ブロック・構造体の式を被演算子に置いた式(`a && { b } && c`・`a && S { x: 1 } == s && c`)。`{` で式を終える
# - 型引数の中の `,`(`a && f::<A, B>() && c`)とグループの中の `,`(`a && (b, c) == t && d`)。`,` で式を終える
# - `>` の直後の `&&` / `||`(`a && b == PhantomData::<u8> && c`)。`a > &&b` の `&&` を参照と読むため、`>` を単項の直前の記号に
#   数える
# - `&` / `|` を 1 つずつ使った論理演算(`a & b & c`)。ビット演算と区別しない
# - 括弧の種類の食い違い(`(` を `]` で閉じる)。どの閉じ括弧も、一番内側の開き括弧を閉じたと読む
# - `<根>/crates` の外・`.rs` 以外のファイル・シンボリックリンク(`find -type f` は辿らない。`<根>/crates` の下のリンクは
#   `folder-deps.sh` が落とす)
# - crate の `tests/fixtures/` の下(結合テストが入力に使う置き場。直下の `main.rs` と `mod.rs` は `folder-deps.sh` が落とす)
# - doc のコードブロック(doctest)の中・マクロの展開先(crate の src の `macro_rules` は `macro-rules.sh` が落とす)
# - ハーネスの bash(`[[ a && b && c ]]`)
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'chained-conditions: %s\n' "$1" >&2
  exit 2
}

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"
. "$here/rust-lexical.sh" || exit_unavailable "$here/rust-lexical.sh を読み込めません"
. "$here/rust-tokens.sh" || exit_unavailable "$here/rust-tokens.sh を読み込めません"

root="${1:-.}"

heading='3 つ以上の条件を論理演算子(&& / ||)でつないだ式があります(左から 2 つずつ束ねて名前を付けた変数に分けます。前の条件に守られた条件や let chain のように左から束ねられない式は、関数・メソッドか if の入れ子へ出します。rules/naming.md「条件を組んだ式に名前を付ける」。直し方・数え方・見ない形は harness/githooks/lib/chained-conditions.sh の冒頭)'

# 照らすファイルを字句に分け、ファイルを読み終えたら(`end_file`)字句の列で式ごとに二項の `&&` / `||` を数えて、違反の行を
# `<ファイル>:<行>: <文>` で 1 件 1 行に出す awk。式は入れ子の段ごとに持ち(`expression_depth`)、括弧は開いた順に段ごとに持つ
# (`bracket_depth`)。空白とみなす字の式は `rust_tokens_awk` が `RUST_TOKENS_WHITESPACE` で受け取る。
violations_awk='
BEGIN {
  split("( [ { , ; : = ! & | < > + - * / % ^ @ . # $ ~ :: -> && ||", symbol_before_unary_words, " ")
  for (w in symbol_before_unary_words) symbol_before_unary[symbol_before_unary_words[w]] = 1
  split("as async become box break const for if in let match move mut return static where while yield", keyword_before_unary_words, " ")
  for (w in keyword_before_unary_words) keyword_before_unary[keyword_before_unary_words[w]] = 1
  split("| || move if match while", own_expression_group_head_words, " ")
  for (w in own_expression_group_head_words) own_expression_group_head[own_expression_group_head_words[w]] = 1
}
function report(ln, message) { print path ":" ln ": " message }
function report_unreadable(ln, form) { report(ln, "読めない形(" form ")") }
function open_expression() {
  expression_depth++
  binary_count[expression_depth] = 0
}
function end_expression() {
  if (binary_count[expression_depth] >= 2) report(first_binary_line[expression_depth], "3 つ以上の条件をつないだ式")
  binary_count[expression_depth] = 0
}
function close_expression() {
  end_expression()
  expression_depth--
}
function is_unary_position(k,   prev) {
  if (k == 1) return 1
  prev = k - 1
  if (tkind[prev] == "L") return 1
  if (tkind[prev] == "P") return tok[prev] in symbol_before_unary
  if (tkind[prev] == "I") return tok[prev] in keyword_before_unary
  return 0
}
function is_callable_name(j) {
  if (tkind[j] != "I") return 0
  return !(tok[j] in rust_keyword)
}
function opens_call(k,   prev) {
  prev = tok[k - 1]
  if (prev == ")") return 1
  if (prev == "]") return 1
  if (is_callable_name(k - 1)) return 1
  if (prev != "!") return 0
  return is_callable_name(k - 2)
}
function parenthesis_opens_expression(k) {
  if (opens_call(k)) return 1
  return tok[k + 1] in own_expression_group_head
}
function is_logical_operator_spelling(t) { return t == "&&" || t == "||" }
function count_if_binary(k) {
  if (is_unary_position(k)) return
  binary_count[expression_depth]++
  if (binary_count[expression_depth] == 1) first_binary_line[expression_depth] = tline[k]
}
function open_bracket(k, opens_expression) {
  bracket_depth++
  bracket_line[bracket_depth] = tline[k]
  bracket_opens_expression[bracket_depth] = opens_expression
  if (opens_expression) open_expression()
}
function close_bracket(k) {
  if (bracket_depth == 0) { report_unreadable(tline[k], "余分な閉じ括弧"); return }
  if (bracket_opens_expression[bracket_depth]) close_expression()
  bracket_depth--
}
function separates_expressions(k,   t) {
  t = tok[k]
  if (t == ",") return 1
  if (t == ";") return 1
  if (t != "=") return 0
  return tok[k + 1] == ">"
}
function read_token(k,   t) {
  t = tok[k]
  if (t == "(") { open_bracket(k, parenthesis_opens_expression(k)); return }
  if (t == "[") { open_bracket(k, 1); return }
  if (t == "{") { end_expression(); open_bracket(k, 1); return }
  if (is_closer(t)) { close_bracket(k); return }
  if (separates_expressions(k)) { end_expression(); return }
  if (is_logical_operator_spelling(t)) count_if_binary(k)
}
function begin_file() {
  path = "crates/" relative_path_of(FILENAME)
  in_scope = !is_crate_fixtures_path(path)
  reset_lexing()
}
function end_file(   k) {
  if (has_unclosed_string_or_comment()) report_unreadable(last_line, "閉じない文字列かコメント")
  expression_depth = 0
  bracket_depth = 0
  open_expression()
  for (k = 1; k <= ntok; k++) read_token(k)
  if (bracket_depth > 0) report_unreadable(bracket_line[1], "閉じない括弧")
  while (expression_depth > 0) close_expression()
}
FNR == 1 { if (in_scope) end_file(); begin_file() }
!in_scope { next }
{ last_line = FNR; lex_line($0) }
END { if (in_scope) end_file() }
'

if [ ! -d "$root/crates" ]; then
  exit_unavailable "$root/crates はディレクトリではありません"
fi

found="$(RUST_TOKENS_WHITESPACE="$rustc_whitespace_pattern" LC_ALL=C \
  awk_rs_files_under "$root/crates" "$test_file_path_awk$rust_lexical_awk$rust_tokens_awk$violations_awk" | LC_ALL=C sort -u)"
scan_status=$?
if [ "$scan_status" -ne 0 ]; then
  exit_unavailable "$root/crates の走査に失敗しました(終了コード $scan_status)"
fi

if [ -z "$found" ]; then
  exit 0
fi

printf '%s\n' "$heading" "$found"
exit 1
