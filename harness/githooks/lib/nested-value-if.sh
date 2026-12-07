#!/usr/bin/env bash
#
# crates の Rust に、値として使う if(三項演算子に当たる式)の中の if と、値として使う if の else if の連鎖が無いかの検査。
#
# 直し方
# - else if の連鎖は、`match` か、早期 return で枝を並べた関数へ出す(ブロック式などの末尾へ移す形は、下の「見ない形」)
# - 枝の中の if(条件に置いた if を含む)は、名前を付けた変数か関数へ出す。外側の条件に守られた内側の if
#   (`if i < v.len() { if v[i] == 0 { 1 } else { 2 } } else { 3 }`。前へ出して変数に分けると、守りの外で評価する)は関数へ出す
# - 戻り値の型を書いた関数の本体の末尾の if は、外側の if を早期 return に反転させ、残った if を本体の末尾に置く
#   (`if a { if b { 1 } else { 2 } } else { 3 }` は `if !a { return 3; } if b { 1 } else { 2 }`、
#   `if a { 1 } else if b { 2 } else { 3 }` は `if a { return 1; } if b { 2 } else { 3 }`)。本体の末尾に else if の連鎖か
#   枝の中の if のまま残すと、検査は落とす
#
# 使い方: bash harness/githooks/lib/nested-value-if.sh [<workspace の根>]   (<workspace の根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に違反の行を並べ替えて(同じ行は 1 行にまとめて)出し、exit 1。<ファイル> は根からのパス
# (`crates/…`)。違反の行は次の形。
#   <ファイル>:<行>: 値として使う if の中の if
#   <ファイル>:<行>: 値として使う if の else if
#     行は、内側の if(else if なら、その if)の行
#   <ファイル>:<行>: 読めない形(<形>)
#     形は 文字(文字にもライフタイムにも読めない `'` の行)/ 閉じない文字列かコメント(ファイルの最後の行)/
#     閉じない括弧(閉じていない開き括弧のうち一番外側のものの行)/ 余分な閉じ括弧(その閉じ括弧の行)
# 検査できないときは、理由を `nested-value-if: <理由>` で標準エラーへ出して exit 2。理由は
# 隣の `test-file-path.sh` / `rust-lexical.sh` / `rust-tokens.sh` を読み込めない / `<根>/crates` がディレクトリでない /
# 走査(find・awk・sort)に失敗した、のどれか。
#
# 照らすファイル: `<根>/crates` の下のすべての `.rs`(src・単体テスト・結合テスト・`build.rs` など。crate の一覧を持たない)の
# うち、`test-file-path.sh` の `is_crate_fixtures_path` に当たらないもの。字句は `rust-tokens.sh` の `rust_tokens_awk` で分ける
# (doc・コメント・文字列・raw 文字列の中は字句にならない)。
#
# 値として使う if の読み方
# - キーワードの `if`(生の識別子 `r#if` は数えない)のうち、`else` の直後でないものから先を読む。`else` の直後の `if` は
#   前の if の連鎖の続きで、ここからは読まない
# - 読んだ if のうち、直前の字句が下の `statement_separator` の一覧(文の区切り)に無いもの(ファイルの先頭の `if` を含む)と、
#   直前が文の区切りでも戻り値の型を書いた関数の本体の末尾の if(下の範囲の終わりの次の字句が、その本体の閉じ `}`)を、値の
#   位置の if と読む
# - 値の位置の if のうち、範囲の終わり(`;` か、その if を囲む括弧の閉じ)より前に `else {` が来たものを、値として使う if と
#   読む。範囲は if から、その `else` のブロックの閉じまで。`else` の無い if は値を選ばないので見ない
# - 先を読む途中の開き括弧は、対の閉じまで飛ばす(括弧の対は、ファイルの字句を 1 回走査して作る表で決める)
# - `else` の直後の `if` は、連鎖の続きとして読み進め、読んでいる if の連鎖の if と記録する。それ以外の `if` が同じ段に
#   出たら(条件に置いた if など)、その if を同じ規則で読んだ終わりまで飛ばし(飛ばした中の `else` の直後の `if` は、
#   飛ばした if の連鎖の if)、その読みが `;` か閉じで終わったら外側もそこで終える
#
# 戻り値の型を書いた関数の本体の読み方
# - キーワードの `fn` の 2 つ後ろの字句(名前の後ろ)から、`<` で始まるなら対の `>` までを飛ばした先が `(` なら、それを引数の
#   括弧と読む。引数の `)` の直後の字句が `->` なら、戻り値の型を書いた関数と読む(ジェネリクス・引数・where 句の中の `->` は
#   見ない)
# - `->` の後ろから先を読み、最初に出た `{` を本体の開きと読み、その対の閉じ `}` を本体の閉じと読む。途中の `<` は対の `>`
#   まで(`angle_end`。中の括弧は対の閉じまで飛ばし、対の `>` より先に対の無い閉じ括弧(`<` を囲む括弧の閉じ)か括弧の外の `;`
#   が来たら対の `>` が無いと読む)を、ほかの開き括弧(`(`・`[`)は対の閉じまでを飛ばすので、`-> [u8; 2]` の `;` や
#   `-> Foo<{ 2 > 1 }>`・`where Foo<{ N > 1 }>: Sized` の `{ … }` は本体と読まない
# - 直前が `!` で、その前が識別子の `{`(型マクロ `-> ret! {}`・`-> m::ret! {}`)は対の `}` まで飛ばし、本体と読まない。`!` の
#   前が `->` の `{`(never 型 `-> ! { … }`)は本体と読む
# - 本体の開きより先に `;` が来たら、本体の無い宣言と読む。対の無い `>`・対の無い閉じ括弧(`fn` を囲む括弧の閉じ)・対の `>` の
#   無い `<` が来ても、本体を決めない(下の「漏れの倒れる向き」)
# - 修飾子(`pub`・`const`・`async`・`unsafe`・`extern "C"`)・関数の名前・戻り値の型の綴りは見ない
#
# 出す if(1 つの if は 1 回だけ出す)
# - 値として使う if の範囲の中の `if`(始まりの if を除く)。その値として使う if 自身の連鎖の if(範囲を読むときに連鎖の
#   続きとして通った if)は「else if」、それ以外(枝の中・条件の中。文の位置・クロージャ・入れ子の関数・match のガードを
#   問わず、条件に置いた if の連鎖の else if も含む)は「中の if」
# - 両方に当たる if(値として使う if の枝の中にあり、それ自身が別の値として使う if の連鎖の else if)は「中の if」で出す
#
# 漏れの倒れる向き
# - 文の区切りの一覧(`statement_separator`)は拒否リストで、漏れると文の if を値の位置の if と読み、落とす側へ倒れる(一覧を
#   空にすると、else を持つ文の if の else if と、枝の中の if をすべて出す)
# - 範囲の終わり(`;` と閉じ括弧。`ends_range`)は、漏れると範囲が延びて後ろの `else {` を拾い、落とす側へ倒れる
# - 2 つの一覧は中身が違う(`{` は文の区切りだけ、`)` は範囲の終わりだけ)ので使い回さない
# - 生の識別子を読むのは `rust-lexical.sh` の `raw_ident_token`(`rust_keyword` から `if` が漏れたときの倒れ方は
#   `rust-lexical.sh` の冒頭の Why)
# - 戻り値の型を書いた関数の本体の読み方の形に当たらない宣言(マクロの中の `fn $name`・`->` の後ろの `<` と `>` が釣り合わない
#   並び・`;` も本体も無いまま閉じ括弧で終わる宣言(`m! { fn f() -> u8 }`)。対の無い `>` と対の無い閉じ括弧はそこで読み終え、
#   対の無い `<` は、対の `>` より先に `<` を囲む括弧の閉じ・括弧の外の `;`・字句の終わりのどれかが来たら読み終える)は、
#   本体を決めず、その本体の末尾の if を文の if と読んで見逃しへ倒れる(落とす側へ倒すと、戻り値の型の無い unit の関数の末尾の
#   文の if を出す)
# - `,` では読み終えない(where 句の `T: A, U: B`)ので、マクロの中の `fn f() -> u8, { … }` は `{ … }` を本体と読み、落とす側へ倒れる
#
# 落とす側へ倒した代償と、避け方(避け方は、値を返さない unit の if にだけ使う。値を返す if は上の「直し方」で直す。値を返す
# if を `{ … }` で包む形は、下の「見ない形」)
# - match の腕の `=>` の後ろの、else を持つ文のような if(`0 => if a { if b { h() } } else { g() },`)を、値として使う if と
#   読んで出す → 腕の本体を `{ … }` で包む
# - クロージャの本体の、else を持つ文のような if(`|| if a { if b { h() } } else { g() }`)を、値として使う if と読んで出す
#   → 本体を `{ … }` で包む
# - 戻り値の型に `()` を書いた関数の本体の末尾の、unit の if(`fn o() -> () { if a { if b { h() } } else { g() } }`)を、値と
#   して使う if と読んで出す。戻り値の型の綴りは見ないので、unit になりうるほかの型(`-> impl Sized`・実体が `()` の
#   `-> Self`・`()` の型の別名)も同じ → `-> ()` は消す(clippy の `unused_unit` も落とす)。ほかの型は、末尾の if の
#   後ろに `;` を置く
#
# 見ない形
# - 戻り値の型の無い関数の本体の末尾の if。直前が文の区切りなので、文の if と読む
# - ブロック式・`=> {`・クロージャの本体(`|x| {`・戻り値の型を書いた `|x| -> u8 {`)の末尾の if。直前が文の区切りなので、
#   文の if と読む。値として使う if でも見ないので、値として使う if の入れ子や else if の連鎖をここへ移しても(値を返す if を
#   `{ … }` で包んでも)、直したことにはならない
# - `->` の後ろの `<` と `>` が釣り合わない宣言(マクロの中の `fn f() -> a > b { … }`・`fn f() -> a < b { … }` など)の後ろの
#   `{ … }` の末尾の if(上の「漏れの倒れる向き」)
# - 括弧の種類の食い違い(`(` を `]` で閉じる)。どの閉じ括弧も、一番内側の開き括弧を閉じたと読む
# - `<根>/crates` の外・`.rs` 以外のファイル・シンボリックリンク(`find -type f` は辿らない。`<根>/crates` の下のリンクは
#   `folder-deps.sh` が落とす)
# - crate の `tests/fixtures/` の下(結合テストが入力に使う置き場。直下の `main.rs` と `mod.rs` も照らさない。この 2 つは
#   `folder-deps.sh` が別に落とす)
# - doc のコードブロック(doctest)の中・マクロの展開先(crate の src の `macro_rules` は `macro-rules.sh` が落とす)
# - ハーネスの bash
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'nested-value-if: %s\n' "$1" >&2
  exit 2
}

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"
. "$here/rust-lexical.sh" || exit_unavailable "$here/rust-lexical.sh を読み込めません"
. "$here/rust-tokens.sh" || exit_unavailable "$here/rust-tokens.sh を読み込めません"

root="${1:-.}"

heading='値として使う if(三項演算子に当たる式)の中に if があります(else if の連鎖は match か関数へ、枝の中の if は名前を付けた変数か関数へ出し、戻り値の型を書いた関数の本体の末尾の if は外側の if を早期 return に反転させます。値と読む位置・直し方・見ない形は harness/githooks/lib/nested-value-if.sh の冒頭)'

# 照らすファイルを字句に分け、ファイルを読み終えたら(`end_file`)字句の列から括弧の対の表(`bracket_partner`)を作り、
# 連鎖の始まりの if(`else` の直後でない if)ごとの範囲の表を作り(`read_if_ranges`)、戻り値の型を書いた関数の本体の閉じ `}` の
# 位置の表(`typed_return_fn_body_close`)を作って(`read_typed_return_fn_bodies`)、値として使う if の範囲の中の if に出す文を決め
# (`nested_if_message`)、違反の行を `<ファイル>:<行>: <文>` で 1 件 1 行に出す awk。範囲の表は字句の位置 k ごとに、範囲の
# 終わりの字句(`range_end_at[k]`)と、その if が `else {` を持つか(値として使う if か。`selects_value_at[k]`)を持ち、範囲を
# 読むときに連鎖の続きとして通った if j に、その連鎖の始まりの if の位置(`chain_head_at[j]`)を置く。後ろの if から順に読むので、
# 範囲の中の同じ段に出た別の if は表を引くだけで飛ばせる。本体の末尾の if かは、範囲の終わりの次の字句を本体の閉じの表で
# 引いて決める(`is_typed_return_fn_tail_at`。if の終わりは範囲の表だけが決める)。`<` から対の `>` までを飛ばすのは、
# 引数の括弧の前(`params_open_of`)も本体の開きの前(`fn_body_open_after`)も `angle_end`(driver-public-api.sh の同じ名前の
# 関数の写しに、対の無い閉じ括弧と括弧の外の `;` で対の `>` が無いと読む判定を足したもの)。どちらの表も、ファイルを読み終える
# たびに空にして作り直す。
# 空白とみなす字の式は `rust_tokens_awk` が `RUST_TOKENS_WHITESPACE` で受け取る。
violations_awk='
BEGIN {
  split("; { } ]", statement_separator_words, " ")
  for (w in statement_separator_words) statement_separator[statement_separator_words[w]] = 1
}
function report(ln, message) { print path ":" ln ": " message }
function report_unreadable(ln, form) { report(ln, "読めない形(" form ")") }
function is_if_at(k) { return tok[k] == "if" }
function follows_else(k) { return tok[k - 1] == "else" }
function is_chain_head_at(k) {
  if (!is_if_at(k)) return 0
  return !follows_else(k)
}
function open_bracket(k) {
  bracket_depth++
  open_at[bracket_depth] = k
}
function close_bracket(k) {
  if (bracket_depth == 0) { report_unreadable(tline[k], "余分な閉じ括弧"); return }
  bracket_partner[open_at[bracket_depth]] = k
  bracket_depth--
}
function pair_brackets(   k) {
  split("", bracket_partner)
  bracket_depth = 0
  for (k = 1; k <= ntok; k++) {
    if (is_opener(tok[k])) open_bracket(k)
    else if (is_closer(tok[k])) close_bracket(k)
  }
  if (bracket_depth > 0) report_unreadable(tline[open_at[1]], "閉じない括弧")
}
function group_end(k) {
  if (k in bracket_partner) return bracket_partner[k]
  return ntok
}
function follows_statement_separator(k) { return tok[k - 1] in statement_separator }
function ends_range(j) {
  if (tok[j] == ";") return 1
  return is_closer(tok[j])
}
function opens_else_block(j) {
  if (tok[j] != "else") return 0
  return tok[j + 1] == "{"
}
function set_if_range(k, last, selects_value) {
  range_end_at[k] = last
  selects_value_at[k] = selects_value
}
function read_if_range(k,   j) {
  for (j = k + 1; j <= ntok; j++) {
    if (ends_range(j)) { set_if_range(k, j, 0); return }
    if (is_opener(tok[j])) { j = group_end(j); continue }
    if (opens_else_block(j)) { set_if_range(k, group_end(j + 1), 1); return }
    if (!is_if_at(j)) continue
    if (follows_else(j)) { chain_head_at[j] = k; continue }
    if (!selects_value_at[j]) { set_if_range(k, range_end_at[j], 0); return }
    j = range_end_at[j]
  }
  set_if_range(k, ntok, 0)
}
function read_if_ranges(   k) {
  split("", range_end_at)
  split("", selects_value_at)
  split("", chain_head_at)
  for (k = ntok; k >= 1; k--) {
    if (is_chain_head_at(k)) read_if_range(k)
  }
}
function angle_end(k,   depth) {
  depth = 0
  for (; k <= ntok; k++) {
    if (is_opener(tok[k])) { k = group_end(k); continue }
    if (is_closer(tok[k])) return ntok + 1
    if (tok[k] == ";") return ntok + 1
    if (tok[k] == "<") depth++
    if (tok[k] != ">") continue
    depth--
    if (depth == 0) return k
  }
  return ntok + 1
}
function params_open_of(k,   j) {
  j = k + 2
  if (tok[j] == "<") j = angle_end(j) + 1
  if (tok[j] != "(") return 0
  return j
}
function opens_type_macro_at(j) {
  if (tok[j] != "{") return 0
  if (tok[j - 1] != "!") return 0
  return tkind[j - 2] == "I"
}
function fn_body_open_after(j) {
  for (; j <= ntok; j++) {
    if (tok[j] == ";") return 0
    if (tok[j] == ">") return 0
    if (is_closer(tok[j])) return 0
    if (opens_type_macro_at(j)) { j = group_end(j); continue }
    if (tok[j] == "{") return j
    if (tok[j] == "<") { j = angle_end(j); continue }
    if (is_opener(tok[j])) j = group_end(j)
  }
  return 0
}
function read_typed_return_fn_body(k,   params_open, params_close, body_open) {
  params_open = params_open_of(k)
  if (!params_open) return
  params_close = group_end(params_open)
  if (tok[params_close + 1] != "->") return
  body_open = fn_body_open_after(params_close + 2)
  if (!body_open) return
  typed_return_fn_body_close[group_end(body_open)] = 1
}
function read_typed_return_fn_bodies(   k) {
  split("", typed_return_fn_body_close)
  for (k = 1; k <= ntok; k++) {
    if (tok[k] == "fn") read_typed_return_fn_body(k)
  }
}
function is_typed_return_fn_tail_at(k) { return (range_end_at[k] + 1) in typed_return_fn_body_close }
function is_value_if_at(k) {
  if (!(k in selects_value_at)) return 0
  if (!selects_value_at[k]) return 0
  if (!follows_statement_separator(k)) return 1
  return is_typed_return_fn_tail_at(k)
}
function is_chained_to(j, k) {
  if (!(j in chain_head_at)) return 0
  return chain_head_at[j] == k
}
function mark_inner_if(j) { nested_if_message[j] = "値として使う if の中の if" }
function mark_chained_if(j) {
  if (j in nested_if_message) return
  nested_if_message[j] = "値として使う if の else if"
}
function mark_ifs_in_value_if(k,   j) {
  if (!is_value_if_at(k)) return
  for (j = k + 1; j <= range_end_at[k]; j++) {
    if (!is_if_at(j)) continue
    if (is_chained_to(j, k)) mark_chained_if(j)
    else mark_inner_if(j)
  }
}
function begin_file() {
  path = "crates/" relative_path_of(FILENAME)
  in_scope = !is_crate_fixtures_path(path)
  reset_lexing()
}
function end_file(   k) {
  if (has_unclosed_string_or_comment()) report_unreadable(last_line, "閉じない文字列かコメント")
  pair_brackets()
  read_if_ranges()
  read_typed_return_fn_bodies()
  split("", nested_if_message)
  for (k = 1; k <= ntok; k++) mark_ifs_in_value_if(k)
  for (k in nested_if_message) report(tline[k], nested_if_message[k])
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
