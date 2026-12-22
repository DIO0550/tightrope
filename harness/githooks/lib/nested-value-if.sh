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
# 照らすファイルと字句の分け方は `pair-brackets-check.sh` の冒頭、出力・終了コード・検査できない理由はその
# `show_pair_brackets_check_violations`(検査の名前は `nested-value-if`)。隣の `pair-brackets-check.sh` を読み込めない
# ときと、既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)ときも、
# そのことを同じ形で標準エラーへ出して exit 2。違反の行は次の形。
#   <ファイル>:<行>: 値として使う if の中の if
#   <ファイル>:<行>: 値として使う if の else if
#     行は、内側の if(else if なら、その if)の行
#   <ファイル>:<行>: 読めない形(<形>)
#     形は `pair-brackets-check.sh` の冒頭「読めない形」
#
# 値として使う if の読み方
# - キーワードの `if`(生の識別子 `r#if` は数えない)のうち、`else` の直後でないものから先を読む。`else` の直後の `if` は
#   前の if の連鎖の続きで、ここからは読まない
# - 読んだ if のうち、直前の字句が下の `statement_separator` の一覧(文の区切り)に無いもの(ファイルの先頭の `if` を含む)と、
#   直前が文の区切りでも戻り値の型を書いた関数の本体の末尾の if(下の範囲の終わりの次の字句が、その本体の閉じ `}`)を、値の
#   位置の if と読む
# - 値の位置の if のうち、範囲の終わり(`;` か、その if を囲む括弧の閉じ)より前に `else {` が来たものを、値として使う if と
#   読む。範囲は if から、その `else` のブロックの閉じまで。`else` の無い if は値を選ばないので見ない
# - 先を読む途中の開き括弧は、対の閉じまで飛ばす(括弧の対は `rust-tokens.sh` の `group_end` で決める。閉じない開き括弧からは
#   字句の終わりまでを飛ばす)
# - `else` の直後の `if` は、連鎖の続きとして読み進め、読んでいる if の連鎖の if と記録する。それ以外の `if` が同じ段に
#   出たら(条件に置いた if など)、その if を同じ規則で読んだ終わりまで飛ばし(飛ばした中の `else` の直後の `if` は、
#   飛ばした if の連鎖の if)、その読みが `;` か閉じで終わったら外側もそこで終える
#
# 戻り値の型を書いた関数の本体の読み方
# - キーワードの `fn` の 2 つ後ろの字句(名前の後ろ)から、`<` で始まるなら対の `>` までを飛ばした先が `(` なら、それを引数の
#   括弧と読む。引数の `)` の直後の字句が `->` なら、戻り値の型を書いた関数と読む(ジェネリクス・引数・where 句の中の `->` は
#   見ない)
# - `->` の後ろから先を読み、最初に出た `{` を本体の開きと読み、その対の閉じ `}` を本体の閉じと読む(閉じない `{` なら、字句の
#   終わりまでを本体と読む)。途中の `<` は対の `>` まで(`rust-tokens.sh` の `angle_end`。中の括弧は対の閉じまで飛ばし、対の `>`
#   より先に閉じ括弧(`<` を囲む括弧の閉じか、余分な閉じ括弧)・括弧の外の `;`・字句の終わりが来たら対の `>` が無いと読む)を、
#   ほかの開き括弧(`(`・`[`)は対の閉じまでを飛ばすので、`-> [u8; 2]` の `;` や `-> Foo<{ 2 > 1 }>`・
#   `where Foo<{ N > 1 }>: Sized` の `{ … }` は本体と読まない
# - 型の位置のマクロ(`-> ret! {}`・`-> m::ret! {}`・マクロの中の `-> $type! {}`)の括弧は対の閉じまで飛ばし、本体と読まない
#   (飛ばす括弧は `rust-tokens.sh` の `opens_macro_call` に当たるもの)。never 型の `-> ! { … }` の `{ … }` は本体と読む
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
# - 生の識別子を読むのは `rust-lexical.sh` の `raw_ident_token`、本体と読まない型の位置のマクロの括弧を決めるのは
#   `rust-tokens.sh` の `opens_macro_call` で、どちらも `rust-lexical.sh` の `rust_keyword` を読む(一覧からキーワードが漏れた
#   ときの倒れ方は `rust-lexical.sh` の冒頭の使う側の項)
# - 戻り値の型を書いた関数の本体の読み方の形に当たらない宣言(マクロの中の `fn $name`・`->` の後ろの `<` と `>` が釣り合わない
#   並び・`;` も本体も無いまま閉じ括弧で終わる宣言(`m! { fn f() -> u8 }`)。対の無い `>` と対の無い閉じ括弧はそこで読み終え、
#   対の無い `<` は、対の `>` より先に閉じ括弧(`<` を囲む括弧の閉じか、余分な閉じ括弧)・括弧の外の `;`・字句の終わりのどれかが
#   来たら読み終える)は、本体を決めず、その本体の末尾の if を文の if と読んで見逃しへ倒れる(落とす側へ倒すと、戻り値の型の
#   無い unit の関数の末尾の文の if を出す)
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
# - `pair-brackets-check.sh` の冒頭「見ない形」のもの
# - ハーネスの bash
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

check_name=nested-value-if

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "nested-value-if: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf '%s: %s を読み込めません\n' "$check_name" "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state nested-value-if || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf '%s: %s\n' "$check_name" "$1" >&2
  exit 2
}

. "$here/pair-brackets-check.sh" || exit_unavailable "$here/pair-brackets-check.sh を読み込めません"

heading='値として使う if(三項演算子に当たる式)の中に if があります(else if の連鎖は match か関数へ、枝の中の if は名前を付けた変数か関数へ出し、戻り値の型を書いた関数の本体の末尾の if は外側の if を早期 return に反転させます。値と読む位置・直し方・見ない形は harness/githooks/lib/nested-value-if.sh の冒頭)'

# 照らすファイル(`pair-brackets-check.sh` の冒頭)の字句の列から、ファイルを読み終えるたびに(`check_tokens`。括弧の対は
# `rust-tokens.sh` の `rust_token_check_awk` の `group_end` で引く)、連鎖の始まりの if(`else` の直後でない if)ごとの範囲の表を作り
# (`read_if_ranges`)、戻り値の型を書いた関数の本体の閉じ `}` の位置の表(`typed_return_fn_body_close`)を作って
# (`read_typed_return_fn_bodies`)、値として使う if の範囲の中の if に出す文を決め(`nested_if_message`)、違反の行を
# `<ファイル>:<行>: <文>` で 1 件 1 行に出す awk。範囲の表は字句の位置 k ごとに、範囲の終わりの字句(`range_end_at[k]`)と、
# その if が `else {` を持つか(値として使う if か。`selects_value_at[k]`)を持ち、範囲を読むときに連鎖の続きとして通った if j
# に、その連鎖の始まりの if の位置(`chain_head_at[j]`)を置く。後ろの if から順に読むので、範囲の中の同じ段に出た別の if は
# 表を引くだけで飛ばせる。本体の末尾の if かは、範囲の終わりの次の字句を本体の閉じの表で引いて決める
# (`is_typed_return_fn_tail_at`。if の終わりは範囲の表だけが決める)。`<` から対の `>` までを飛ばすのは、
# 引数の括弧の前(`params_open_of`)も本体の開きの前(`fn_body_open_after`)も `rust-tokens.sh` の `angle_end`。どちらの表も、
# ファイルを読み終えるたびに空にして作り直す。
# 空白とみなす字の式は `rust_tokens_awk` が `RUST_TOKENS_WHITESPACE` で受け取る。
violations_awk='
BEGIN {
  split("; { } ]", statement_separator_words, " ")
  for (w in statement_separator_words) statement_separator[statement_separator_words[w]] = 1
}
function is_if_at(k) { return tok[k] == "if" }
function follows_else(k) { return tok[k - 1] == "else" }
function is_chain_head_at(k) {
  if (!is_if_at(k)) return 0
  return !follows_else(k)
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
function params_open_of(k,   j) {
  j = k + 2
  if (tok[j] == "<") j = angle_end(j) + 1
  if (tok[j] != "(") return 0
  return j
}
function fn_body_open_after(j) {
  for (; j <= ntok; j++) {
    if (tok[j] == ";") return 0
    if (tok[j] == ">") return 0
    if (is_closer(tok[j])) return 0
    if (opens_macro_call(j)) { j = group_end(j); continue }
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
function check_tokens(   k) {
  read_if_ranges()
  read_typed_return_fn_bodies()
  split("", nested_if_message)
  for (k = 1; k <= ntok; k++) mark_ifs_in_value_if(k)
  for (k in nested_if_message) report(tline[k], nested_if_message[k])
}
'

show_pair_brackets_check_violations "$check_name" "$heading" "$violations_awk" "$@"
exit $?
