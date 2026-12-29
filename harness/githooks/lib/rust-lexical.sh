# shellcheck shell=bash
#
# Rust の字句のうち、言語仕様だけで決まるもの(識別子の字・キーワード・生の識別子・属性の始まり・1 行目の BOM と shebang・
# rustc が空白とみなす字)の定義。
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
# - `opens_attribute(k)`: 使う側の字句の列 `tok` の k から、属性の始まり(字句 `#` `[` か `#` `!` `[` の並び)か。呼ぶ使う側は、
#   字句の列を大域の配列 `tok`(添字は 1 からの字句の位置)に置き、`#`・`!`・`[` をそれぞれ 1 つの字句にしておく
# - `without_bom(line)`: ファイルの 1 行目 line から、先頭の BOM を 1 つ外したもの。1 行目かは使う側が見る(rustc が外すのは
#   ファイルの先頭の 1 つだけ)
# - `has_shebang_spelling(line)`: ファイルの 1 行目 line が shebang(BOM を外して `#!` で始まり、その後ろの ASCII の空白を飛ばした
#   字が `[` でない行)か。1 行だけで決める近似で、`#!` と `[` の間に改行かコメントを挟んだもの(rustc は内側の属性と読む)も
#   当たる。呼ぶ使う側は下の一覧の 1 つだけ(その項)で、`rust-tokens.sh` の `rust_tokens_awk` はこれを呼ばず、後ろの行まで見て
#   rustc と同じに決める(その冒頭の読み方)。1 行目かは使う側が見る。ASCII 以外の空白を空白と読ませる使う側は、空白 1 つに
#   置き換えてから渡す
#
# 使う側(どれも source する。awk は、使う側の awk のプログラムの前に連結して渡す)
# - folder-deps.sh: `rust_lexical_awk` と `rustc_whitespace_pattern`。`rust_keyword` は、その語の後ろの段をパスの途中の段と
#   読まないのに使う(一覧からキーワードが漏れると、漏れた語の後ろの段をパスの途中の段と読み、見逃しへ倒れる)。生の識別子は
#   自分で `raw_ident_token` を呼んで読む。自前の関数 `emit(t, ln)` を定義するので、`rust-tokens.sh` の `rust_tokens_awk` を
#   連結しない(awk は同じ名前の関数を 2 度定義したプログラムを読まない)。`rustc_whitespace_pattern` に当たる字は、自前の字句分けと
#   `has_shebang_spelling` に渡す前に空白 1 つに置き換える。自前の字句の列で `opens_attribute` を呼び、属性の中の `path =` を探す。
#   1 行目は `without_bom` に通してから読み、`has_shebang_spelling` で照らして、shebang を読めない参照の形として落とす。
#   `rust-tokens.sh` の字句分けを使う検査と違い、`#!` と `[` の間に改行かコメントを挟んだ内側の属性(`#!<改行>[…]`)のファイルも
#   shebang と読んで落とす。1 行目を丸ごと飛ばすが、読めない参照の形を出してそのファイルを落とすので、見逃しへは倒れない
# - driver-public-api.sh: `rust_lexical_awk` と `rustc_whitespace_pattern`。自分で呼ぶのは `is_keyword`(名前として照らさない
#   語。一覧から漏れた語を名前として照らし、誤検知へ倒れる。漏れた語の後ろに `!` と開き括弧が続けば、型の位置のマクロと出して
#   括弧の中の名前を照らさず、出す行は残り、落とす側へ倒れる。一覧から `if` が漏れたとすれば、配列の長さの
#   `-> [u8; if !(A) { 1 } else { 0 }]` は `A` を出さずに型の位置のマクロを出す。型引数の名前と読まない語にも使い、一覧から
#   漏れた語は `型引数 <語>` を出して落とす側へ倒れる。型・式・パターンを読む関数では、式の被演算子の位置とパターンの位置
#   (括弧の中を含む)で、式・パターンを始めないキーワードを余分な字句と読むのに使い、一覧から漏れた語は被演算子・パターンの語と
#   読んで、見逃しへ倒れる。fn の本体と初期化式を読むとき(driver-public-api.sh の冒頭の違反の行の fn の本体と初期化式の読み)は、被演算子・パターンの語と読んだ
#   漏れた語の直後を拒む位置と読み、直後の外側の doc コメント・外側の属性を出す(rustc が受ける形なら誤検知へ倒れる)。ライフタイムの字句(ラベルを含む)の綴りがキーワードかを見て 読めない形(キーワードの名前のライフタイム)
#   を出すのにも使い、ここは名前として照らさない使い道(落とす側へ倒れる)と倒れ方が逆で、一覧から漏れた語のライフタイムは出さず、見逃しへ倒れる。
#   冒頭の違反の行の前後の字句の決まりと if の本体の `{` を探す走査(driver-public-api.sh の `mark_if_body`)で、当たらない識別子を
#   被演算子の終わりと読むのにも使い、一覧から漏れた語の直後の外側の doc コメント・外側の属性を出し、一覧から漏れた語が `{` の
#   直前に来ればその `{` を if の本体と読んで先頭の内側の属性・内側の doc コメントを出して、どちらも誤検知へ倒れる)と
#   `is_relative_path_root`(パスの最初の段)と `is_path_keyword`(型・式・パターンを読む関数で、式・
#   パターンを始めるキーワードに数える語。`r#` の後ろがこの語の綴りの字句を、型引数の名前に取らない識別子と、読めない形(キーワードの
#   名前のライフタイム)を出す生のライフタイムと読むのにも使い、一覧から漏れた語の生の識別子は型引数と読んで `型引数 <綴り>` を出して
#   落とす側へ倒れ、生のライフタイムは出さずに見逃しへ倒れる)と `opens_attribute`(項目の前と名前の位置の属性を飛ばす・型引数の名前の
#   位置と引数・文・腕・構造体の式とパターンのフィールドの頭(driver-public-api.sh の冒頭の「照らさない頭の属性」)の属性を飛ばして、後ろの字句を要素の頭と読み、属性の中を
#   名前として照らさない・名前の後ろの字句を照らす位置(`<…>`・`(…)` の後ろと `extern crate` の `as` の
#   後ろの名前の後ろを含む)の属性の始まりを見分けて、名前の後ろの余分な字句と読まない・型・式・パターンを読む関数の中で、
#   属性の始まりで読むのを止め(括弧の中を読むときは、何も出さずにその括弧を読むのをやめ、属性は doc コメント・属性を探す走査に
#   任せる)、式の被演算子の後ろの属性を余分な字句と読み、演算子の後ろの属性を飛ばす(fn の本体と初期化式を読むときは、拒む位置の属性を
#   飛ばして読み続ける)・項目の並びの外と項目の見出しの
#   中の属性を飛ばして、内側の属性を見分ける・項目の可視性の括弧の中の属性と、項目の並びにじかに並ぶ項目の見出しの中・可視性の
#   直後・可視性の括弧の中・閉じ括弧の直前の外側の属性を見分けて、読めない形を出す・属性の中の属性の始まりを見分けて、場違いな
#   並びとして読めない形を出し、属性を始めない `#` を項目でない字句と出す・if の本体を探す走査で、条件の中の属性と属性の直後のブロックを
#   飛ばす)。`rust-tokens.sh` の `opens_macro_call` と `is_callable_name` を通って `rust_keyword` を読む(使い道は `rust-tokens.sh` の冒頭の使う側の一覧の driver-public-api.sh の項。`is_callable_name` では、一覧から漏れた語をブロックの中の union の名前と読み、前後の字句の決まりで漏れた語の後ろの `!` をマクロの呼び出しと読んで直後の外側の doc コメント・外側の属性を出し、どちらも誤検知へ倒れる。`opens_macro_call` では、一覧から漏れた語の
#   `!` の後ろの括弧をマクロの呼び出しの括弧と読む。照らす範囲の終わりを探す走査と `impl` / `dyn` の後ろのパスでは、出す行は
#   残り、落とす側へ倒れる。一覧から `mut` が漏れたとすれば、`-> &'static mut ! { … }`(stable の rustc は受け付けない)は
#   `{ … }` を飛ばして照らす範囲を後ろの項目まで延ばし、`-> impl m::mut!(…)` は `impl m::mut` で照らさずに型の位置のマクロと
#   出して括弧の中の名前を照らさない。項目の並びの外と項目の見出しの中の内側の属性・内側の doc コメントを探す走査
#   (driver-public-api.sh の `opens_macro_body`)では、その括弧の中を読まず、見逃しへ倒れる。一覧から `if` が漏れたとすれば、
#   fn の本体の中の `if !(` の次の行に `//! d`、その次の行に `true) {}` を置いたものを出さない。その走査でブロックの中の項目の見出しの
#   終わりを探すときは、その括弧の `{` を見出しの終わりと読まずに見出しを後ろへ延ばし、誤検知へ倒れる。一覧から `mut` が漏れた
#   とすれば、fn の本体の中の `fn g() -> &'static mut ! { loop {} }`(stable の rustc は受け付けない)の次の行に `/// d`、その次の
#   行に `let _x = 1;` を置いたものを出す。マクロの括弧の見分けが漏れた
#   ときに誤検知へ倒れることは `opens_macro_body` の doc)
# - pair-brackets-check.sh: `rust_lexical_awk` と `rustc_whitespace_pattern`。自分では関数も一覧も呼ばず、
#   `show_pair_brackets_check_violations` を呼ぶ検査が渡した awk が読む。検査ごとの倒れ方は次のとおり
#   - chained-conditions.sh: 自分では一覧を読まず、`rust-tokens.sh` の `is_callable_name` と `opens_macro_call` を通って
#     `rust_keyword` を読む(`(` が呼び出しの括弧か。一覧から漏れた語の直後の `(`(`if (a && b) && c`)と `!(`
#     (`if !(a && b) && c`)を呼び出しの括弧と読んで中を別の式に数え、見逃しへ倒れる)
#   - nested-value-if.sh: 自分では関数も一覧も呼ばない(一覧から `if` が漏れると、生の識別子 `r#if` から `r#` が外れて
#     キーワードの `if` と読み、誤検知へ倒れる)。`rust-tokens.sh` の `opens_macro_call` を通って `rust_keyword` を読む(戻り値の
#     型の位置の括弧を本体と読まないか。マクロの外で stable の rustc が受け付ける形には、そこで漏れた語の `!` に開き括弧が
#     続くものが無い。never 型を戻り値の外に置く `-> &'static mut ! { … }` では、`mut` が漏れると `{ … }` を本体と読まず、
#     見逃しへ倒れる)
# - comment-style.sh: `rust_lexical_awk` と `rustc_whitespace_pattern`。自分では関数も一覧も呼ばず、`rust-tokens.sh` の
#   `rust_tokens_awk` に連結して渡すだけ。字句の列を読まないので、一覧からキーワードが漏れても出す行は変わらない
# - lint-level-attributes.sh: `rustc_whitespace_pattern` だけ。自分の式に組み込んで、rustc が空白と読む字を照らす
# `rust-tokens.sh` の `rust_tokens_awk` も `rust_lexical_awk` の関数を呼び、`rust_keyword` を読む関数(`is_callable_name`・
# `opens_macro_call`)を持つ(呼ぶ関数と連結の順は `rust-tokens.sh` の冒頭の約束)。
# その awk を連結する使う側(どれが当たるかは `rust-tokens.sh` の一覧)は、生の識別子をその awk が呼ぶ `raw_ident_token` で読み、
# `rustc_whitespace_pattern` をその awk へ渡す。
#
# Why(`rust_keyword` と生の識別子の読み方を、一覧から漏れたときの倒れ方が違う使う側で使い回す。`rules/coding.md`「同じ一覧を、
# 安全な倒れ方が違う 2 箇所で使い回さない」から外れる): 一覧を読む道は 3 つある。一覧(`rust_keyword` か `is_keyword`)を自分で
# 読む道、`raw_ident_token` を通る道、`rust-tokens.sh` の `is_callable_name` か `opens_macro_call` を通る道(どの使う側がどの
# 道を通るかは上の一覧の項)。生の識別子は、`rust_lexical_awk` を連結するどの使う側も `raw_ident_token` で読み
# (自分で呼ぶものは上の一覧の項、`rust-tokens.sh` の awk が呼ぶものは一覧の下の文)、`is_keyword` に当たる語だけ `r#` を
# 残す。キーワードが漏れたときの倒れ方は使う側ごと・道ごとに違う(上の一覧の項)。それでも、一覧を読むどの使う側も「この語は
# Rust のキーワードか」を問うていて、一覧を直す先は言語仕様の 1 つしかなく、片方の検査のために足し引きする語は無い。生の識別子
# に `r#` を残すかも、同じ一覧で決める。
# Why(`rustc_whitespace_pattern` を使う側と `rust-tokens.sh` の awk で使い回す): どれも「rustc がこの字を空白と読むか」を
# 問うていて、直す先は言語仕様の 1 つしかない。
# Why(字句の列を自分では埋めず、使う側が大域の `tok` に置いた字句を読むだけのこの awk に `opens_attribute` を置く): 属性の
# 始まりを字句の列で読む使う側は 2 つあり、どちらも「この字句の並びは属性を開くか」を問うていて、直す先は言語仕様の 1 つしか
# ない。片方は `rust-tokens.sh` の `rust_tokens_awk` を連結できない(上の一覧の項)ので、2 つが共に連結する lib はこの awk だけ
# になる。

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
function opens_attribute(k) {
  if (tok[k] != "#") return 0
  if (tok[k + 1] == "[") return 1
  return tok[k + 1] == "!" && tok[k + 2] == "["
}
function without_bom(line) {
  if (substr(line, 1, 3) == "\357\273\277") return substr(line, 4)
  return line
}
function has_shebang_spelling(line) {
  line = without_bom(line)
  if (substr(line, 1, 2) != "#!") return 0
  return substr(line, 3) !~ /^[[:space:]]*[[]/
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
