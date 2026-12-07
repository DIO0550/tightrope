# shellcheck shell=bash
#
# Rust の字句のうち、言語仕様だけで決まるもの(識別子の字・キーワード・生の識別子・rustc が空白とみなす字)の定義。
# awk の関数と一覧を持つ `rust_lexical_awk` と、bash の変数 `rustc_whitespace_pattern`。
#
# `rust_lexical_awk` が持つもの
# - `is_ident_char(c)`: 1 バイトの c が識別子の字か。ASCII の英数字と `_` と、ASCII 以外のすべてのバイト
# - `ident_end(line, i)`: line の i から続く識別子の字の、後ろの位置
# - `rust_keyword`: Rust のキーワードを添字に持つ配列(BEGIN で作る)。パスの最初の段に書けるキーワード
#   (`crate` / `self` / `super` / `Self`)は入れない
# - `is_relative_path_root(t)`: t が、今の crate か mod から辿るパスの最初の段(`crate` / `self` / `super`)か
# - `is_path_keyword(t)`: t が、パスの最初の段に書けるキーワード(`is_relative_path_root` の 3 つと `Self`)か
# - `is_keyword(t)`: t が Rust のキーワードか(`rust_keyword` と `is_path_keyword` のどちらか)
# - `opens_raw_ident(line, w, j)`: line の j の前で終わる語 w が、生の識別子 `r#<語>` の `r` か
# - `raw_ident_token(w)`: 生の識別子 `r#<w>` を読んだ字句。w が `is_keyword` なら `r#<w>`、それ以外は `<w>`
#   (`r#` を外すと別の字句になる語だけ `r#` を残す。`r#crate` などは rustc が受け付けないが、外すとパスの最初の段と
#   読めてしまうので残す)
#
# 使う側(どれも source する。awk は、使う側の awk のプログラムの前に連結して渡す)
# - folder-deps.sh: `rust_lexical_awk` だけ。`rust_keyword` は、その語の後ろの段をパスの途中の段と読まないのに使う
# - driver-public-api.sh: `rust_lexical_awk` と `rustc_whitespace_pattern`。自分で呼ぶのは `is_keyword`(名前として照らさない
#   語)と `is_relative_path_root`(パスの最初の段)。`rustc_whitespace_pattern` は `rust-tokens.sh` の awk へ渡す
# - chained-conditions.sh: `rust_lexical_awk` と `rustc_whitespace_pattern`。自分で読むのは `rust_keyword`(`(` の直前の語が
#   呼べる名前か)。`rustc_whitespace_pattern` は `rust-tokens.sh` の awk へ渡す
# - nested-value-if.sh: `rust_lexical_awk` と `rustc_whitespace_pattern`。自分では関数も一覧も呼ばず、生の識別子 `r#if` を
#   キーワードの `if` と分けるのは `rust-tokens.sh` の awk が呼ぶ `raw_ident_token`。`rustc_whitespace_pattern` は
#   `rust-tokens.sh` の awk へ渡す
# - lint-level-attributes.sh: `rustc_whitespace_pattern` だけ
# `rust-tokens.sh` の `rust_tokens_awk` も `rust_lexical_awk` の関数を呼ぶ(呼ぶ関数と連結の順は `rust-tokens.sh` の冒頭の約束)。
#
# Why(`rust_keyword` と生の識別子の読み方を folder-deps.sh と driver-public-api.sh と chained-conditions.sh と
# nested-value-if.sh で使い回す。`rules/coding.md`「同じ一覧を、安全な倒れ方が違う 2 箇所で使い回さない」から外れる): 一覧を
# 読む道は 2 つある。folder-deps.sh・driver-public-api.sh・chained-conditions.sh は一覧(`rust_keyword` か `is_keyword`)を
# 自分で読み、nested-value-if.sh は自分では読まない。生の識別子は 4 つとも `raw_ident_token` で読み、`is_keyword` に当たる語
# だけ `r#` を残す(folder-deps.sh は自分で呼び、後ろの 3 つは `rust-tokens.sh` の awk を連結して、その awk が呼ぶ)。一覧から
# キーワードが漏れたときの倒れ方は検査ごとに違う。自分で読む道では、folder-deps.sh は漏れた語の後ろの段をパスの途中の段と
# 読み、見逃しへ倒れる。driver-public-api.sh は漏れた語を名前として照らし、誤検知へ倒れる。chained-conditions.sh は漏れた語の
# 直後の `(` を呼び出しの括弧と読んで中を別の式に数え、見逃しへ倒れる。`raw_ident_token` の道だけを通る nested-value-if.sh は、
# `if` が漏れると `r#if` から `r#` が外れてキーワードの `if` と読み、誤検知へ倒れる。それでも、どの検査も「この語は Rust の
# キーワードか」を問うていて、一覧を直す先は言語仕様の 1 つしかなく、片方の検査のために足し引きする語は無い。生の識別子に
# `r#` を残すかも、同じ一覧で決める。
# Why(`rustc_whitespace_pattern` を lint-level-attributes.sh と `rust-tokens.sh` の awk で使い回す): どちらも「rustc が
# この字を空白と読むか」を問うていて、直す先は言語仕様の 1 つしかない。folder-deps.sh はこの式を使わない(空白の字が
# 識別子にくっついた語は、folder-deps.sh の「見ない形」)。

rust_lexical_awk='
function is_ident_char(c) { return c ~ /[A-Za-z0-9_]/ || c > "\177" }
function ident_end(line, i,   n) {
  n = length(line)
  for (; i <= n; i++) if (!is_ident_char(substr(line, i, 1))) return i
  return i
}
function is_relative_path_root(t) { return t == "crate" || t == "self" || t == "super" }
function is_path_keyword(t) { return is_relative_path_root(t) || t == "Self" }
function is_keyword(t) { return (t in rust_keyword) || is_path_keyword(t) }
function opens_raw_ident(line, w, j) {
  if (w != "r") return 0
  if (substr(line, j, 1) != "#") return 0
  return is_ident_char(substr(line, j + 1, 1))
}
function raw_ident_token(w) {
  if (is_keyword(w)) return "r#" w
  return w
}
BEGIN {
  rust_keyword_count = split("as break const continue else enum extern false fn for if impl in let loop match mod move mut pub ref return static struct trait true type unsafe use where while async await dyn abstract become box do final macro override priv typeof unsized virtual yield try gen", rust_keyword_words, " ")
  for (rust_keyword_index = 1; rust_keyword_index <= rust_keyword_count; rust_keyword_index++) rust_keyword[rust_keyword_words[rust_keyword_index]] = 1
}
'

# rustc が空白とみなす 1 文字(拡張正規表現)。ASCII の空白(`[[:space:]]`)か、rustc が空白とみなす ASCII 以外の文字
# (U+0085・U+200E・U+200F・U+2028・U+2029)の UTF-8 のバイト列。
# 使う側は awk を `LC_ALL=C` で走らせ、これらをバイト列で照らす(UTF-8 のロケールでは、gawk と BWK awk でバイト列の式が
# 当たらない)。
rustc_whitespace_pattern='[[:space:]]|'$'\302\205|\342\200[\216\217\250\251]'
