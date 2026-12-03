#!/usr/bin/env bash
#
# infrastructure の中で I/O を持ってよい場所(隣の `io-places.sh` の `io_places`)のファイルが、公開 API に許可表(下の
# `exposable_spellings`)に無い型を出していないかの検査(`rules/architecture.md`「依存方向のルール（必須要件）」の表)。
# driver の外は、driver から受け取った I/O の値(`ReadDir`・`File`・`impl Iterator` など)の I/O のメソッドを、型名を
# 書かずに呼べる。`io-outside-driver.sh` はそのうち `crates/domain` の clippy の一覧に並ぶメソッドだけを落とし、残るもの
# (その「見ない形」)は `folder-deps.sh` も見ないので、driver の公開 API に出せる型を許可表の綴りに絞る。
#
# 使い方: bash harness/githooks/lib/driver-public-api.sh [<workspace の根>]   (<workspace の根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に違反の行を並べ替えて出し、exit 1。<ファイル> は根からのパス(`crates/…`)。違反の行は次の形。
#   <ファイル>:<行>: <綴り>
#     許可表に無い綴り。`impl <綴り>` / `dyn <綴り>`、`async` の行の `impl Future`、fn ポインタの `fn` を含む
#   <ファイル>:<行>: 許可表と違うパスへ結んだ名前 <名前>
#     許可表の綴りの最初の段の名前を、許可表の結ぶものと違うパスへ結んだ use の行
#   <ファイル>:<行>: 許可表の名前を定義した項目 <名前>
#     許可表の綴りの最初の段の名前を定義した項目(結ぶものが `driver` の名前を除く)の行
#   <ファイル>:<行>: 型引数 <名前>
#     照らす項目が宣言した、ライフタイムでない型引数・const 引数
#   <ファイル>:<行>: cfg(test) の無い、テストのパスに当たる mod
#   <ファイル>:<行>: 読めない形(<形>)
#     形は 項目の位置のマクロ / 項目でない字句 <字句> / 項目の並びの外の impl / 閉じない括弧 / 閉じない文字列かコメント / 文字
# 検査できないときは、理由を `driver-public-api: <理由>` で標準エラーへ出して exit 2。理由は次のとおり。
#   隣の `test-file-path.sh` / `io-places.sh` / `rust-lexical.sh` を読み込めない / 根を 2 つ以上受け取った / 根が空 /
#   根に移れない / `io_places` の行が根の下に無い(`/` で終わる行はディレクトリ、それ以外はファイルとして探す) /
#   `exposable_spellings` の行が `<綴り> <結ぶもの>` の形でない / `exposable_spellings` の同じ最初の段に違う結ぶものが 2 つある /
#   走査(find か awk)か sort に失敗した
#
# 照らすファイル: `<根>/crates` の下の `.rs` のうち、根からのパスが `io_places` に当たり、`test-file-path.sh` の
# `is_test_file_path` に当たらないもの。
#
# 照らす範囲
# - pub / pub(..) の fn のシグネチャ全体(型引数・境界・`where`・引数・戻り値)
# - pub な struct / union の見出しと pub なフィールド。pub な enum の見出しと、すべてのバリアントのフィールド
# - pub な trait の見出しと、中の項目のシグネチャ・関連型
# - pub な const / static の型
# - `pub use` の葉(`*`・`{…}` の中の名前・モジュールの名前を含む)。結んだ名前が許可表の綴りでなければ葉の名前を出す
# - `type` の右辺(可視性によらない)
# - impl(可視性によらない): 型引数と境界、self の型、`where`、中のすべての fn のシグネチャ・関連型・関連 const の型。
#   trait のパス(任意の `!`、`::` でつないだ名前の並び、その直後の `<…>`)の後ろに `for` があれば trait の impl で、trait の
#   パスは `<…>` の中だけを照らし、`for` の後ろから `where` か `{` までを self の型として照らす。`for` が無ければ、型引数の
#   後ろから `{` までを丸ごと照らす。impl の本体は、`<…>` と `(…)`・`[…]` の外で最初の `{`
# - 照らす fn(上の pub な fn と、trait / impl の中の fn)に付いた `async` は、`impl Future` として出す
#
# 綴りで照らす: 照らす範囲の名前を `::` でつないだパス全体の綴りにし、許可表の綴りと完全一致しなければ出す。前が `::` の段は
# `::` から綴り、`crate::` / `self::` / `super::` で始まるパスはその段から綴る。`impl` / `dyn` は後ろのパス全体を綴りにして
# `impl <綴り>` / `dyn <綴り>` で照らす。
#
# 最初の段を結ぶもの: 照らすファイルのすべての項目の並び(ファイルと inline の mod。`#[cfg(test)]` の mod を含み、impl・
# trait の中を除く)で、可視性によらず次を出す。名前は `r#` を外して比べる。照らす名前は、許可表の綴りの最初の段と、
# 結ぶものに書いたパスの最初の段(`std` など)。
# - use: 結んだ名前(`as` の後ろの名前か、`self` なら前の段か、葉の名前。`as _` は何も結ばない)が照らす名前で、use の
#   パス(先頭の `::` を外し、`{}` を開いた全体)が許可表の結ぶものと一致しないもの
# - glob の use(`*`)
# - 照らす名前を定義した mod・struct・enum・union・type・trait。結ぶものが `driver` の名前なら出さず、struct / union の
#   フィールドを可視性によらず照らす
#
# 型引数: 照らす項目(pub な fn・pub な trait と impl の中の fn・pub な struct / union / enum / trait・impl・`type`)が宣言した
# ライフタイムでない型引数・const 引数を出す(`<…>` の中の `(…)`・`[…]`・`{…}` は飛ばして読む)。宣言した名前は、その項目の
# 中では名前として照らさない。impl・trait の型引数は中の項目から見え、項目を読み終えたら外す。
#
# mod: inline の mod は中を読む。mod のパスは、このファイルの段(ファイルのパスから `.rs` を除いたもの。mod.rs・lib.rs・
# main.rs なら、そのディレクトリ)に、外側の inline の mod の名前と自身の名前(`r#` を外す)を `/` でつないだもの。
# `<mod のパス>.rs` か `<mod のパス>/` が `is_test_file_path` に当たり、自身と外側の inline の mod のどれにも `#[cfg(test)]` が
# 無ければ出す。`#[cfg(test)]` は外側の属性でちょうどその綴りのときだけ数える(`cfg(any(test, …))`・`cfg(not(test))`・
# `cfg_attr` の中・`#![cfg(test)]` は数えない)。
#
# 項目の並びの外の impl: 項目の並びとして読む波括弧(ファイル・inline の mod・impl・trait の本体)の外の波括弧の中にある
# `impl` の字句は、読めない形として出す(fn の本体・const / static の初期化式・struct / enum の中の式)。
#
# 名前として照らさない字句: キーワード(`rust-lexical.sh` の `is_keyword`。`r#` の付かないもの。`crate` / `self` / `super` は
# 後ろに `::` が続けば綴りの最初の段)・ライフタイム・数のリテラル・1 段の名前で `:` が続くもの(引数・フィールドの名前)・
# `<>` の中(あいだに `(`・`[`・`{` を挟まない)の 1 段の名前で `=` が続くもの(関連型の束縛)・`Self::` の次の名前・
# 宣言した型引数・項目名とバリアント名。
#
# 字句: rustc が空白とみなす字(`rust-lexical.sh` の `rustc_whitespace_pattern`)を空白 1 つに置き換えてから読む。`//` と
# 入れ子の `/* */` を読み飛ばし、文字列・raw 文字列・バイト文字列・C 文字列・文字を 1 字句、数字で始まる字句を数の
# リテラルとして 1 字句にし、複数行にまたがるものは次の行へ持ち越す。生の識別子 `r#<語>` は、`rust-lexical.sh` の
# `raw_ident_token` の 1 字句にする。awk は `LC_ALL=C` で走らせる。
#
# 落とす側へ倒した代償と、避け方
# - impl の中の pub でない fn・引数のパターン(`(a, b): (T, U)` の `a`)・`pub use` の葉・境界の trait の名前(`T: Read`)・
#   `#[cfg]` で外れた項目も照らす → 許可表の綴りで書く
# - fn の本体の中の入れ子の fn の `impl Trait` と、`const _`(静的な表明を含む)の中の impl を、項目の並びの外の impl として
#   出す → 項目の位置へ出すか、driver に置かない
# - trait impl の中の `async fn` も `impl Future` を出す → driver に `async` を置かない
# - `#[cfg(test)]` の無い inline の `mod tests { … }` は、中身を照らしたうえで mod の行も出す → `#[cfg(test)] mod tests;` に
#   する(`rules/testing.md`「段をまたぐテストと単体のテストを分ける」)
# - `impl 'a + Trait` と、`::` で始まるパスの `impl ::std::io::Read` は、`impl a` / `impl ::` と後ろの綴りの 2 行を出す
#   → `impl` の後ろはパスから書き始める(`impl Trait + 'a`)
# - 許可表と違う綴り(`std::path::PathBuf`・`dyn std::error::Error`・`::std::io::Result`・`self::Path`)を出す → 許可表の綴りで
#   書くか、許可表に行を足す
# - 型引数・const 引数を宣言した照らす項目を出す → driver の公開 API を型引数で開かない
# - 照らす名前と同じ名前の mod・型・trait の定義(`mod io`・`struct Error`)、照らす名前を別のパスへ結ぶ use
#   (`use std::io::Error;`・`use super::io;`)、`driver` の名前を use で結ぶ形(`use super::filesystem::CodebaseError;`)を出す
#   → 名前を変えるか、許可表の結ぶものに合わせる
# - glob の use(`#[cfg(test)]` の inline の mod の中の `use super::*;` を含む)を出す → 名前を並べて use する
#
# 見ない形
# - `Path` のメソッドの I/O(`io-outside-driver.sh` が `crates/domain` の clippy の一覧で見る)
# - `Self::<名前>`
# - シンボリックリンク・`#[path]`・`include!`・`extern crate`(`pub extern crate std as stdlib;` を含む。`folder-deps.sh` が
#   落とす)
# - マクロの展開先(crate の src の `macro_rules` は `macro-rules.sh` が落とす)
# - std の derive が足す impl(形が trait で決まり、I/O の値を返さない)
# - `io_places` の外
# - テストのパスに当たるファイル(`#[cfg(test)]` を付けた mod からしか取り込めない。test のビルドでは、pub なら adapter の
#   テストからも使える)
# - 外部 crate の名前と同じ最初の段(`io` という crate を依存に足すと、`io::Result` がその crate を指す。依存は
#   `crate-deps.sh` の許可表が縛る)
# - 許可表の型に、型を消して入れた値(`io::Error::other` に渡した値・`dyn Error` / `dyn Any` の中身)。取り出すメソッド
#   (`io::Error::into_inner` / `get_ref` / `get_mut`、`downcast*`)を driver の外で止めるのは、`crates/domain/clippy.toml` の
#   一覧で照らす `io-outside-driver.sh` の側
#
# 隣の lib の一覧を使い回す理由は、それぞれの冒頭の Why(`io_places` は `io-places.sh`、`rust_keyword` と
# `rustc_whitespace_pattern` は `rust-lexical.sh`、`is_test_file_path` は `test-file-path.sh`)。
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'driver-public-api: %s\n' "$1" >&2
  exit 2
}

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"
. "$here/io-places.sh" || exit_unavailable "$here/io-places.sh を読み込めません"
. "$here/rust-lexical.sh" || exit_unavailable "$here/rust-lexical.sh を読み込めません"

[ "$#" -le 1 ] || exit_unavailable "根は 1 つだけ渡してください(受け取った数: $#)"
root_argument="${1-.}"
[ -n "$root_argument" ] || exit_unavailable "根が空です"
root="$(CDPATH= cd -- "$root_argument" 2>/dev/null && pwd -P)" || exit_unavailable "根 $root_argument に移れません"

# driver の公開 API に出してよい型(許可表)。1 行 `<綴り> <結ぶもの>` で、最後の空白の後ろが結ぶもの、前が綴り。
# - 綴り: 型を書いた形。`::` でつないだパスで、前に `dyn ` / `impl ` を付けてよい
# - 最初の段: 綴りから `dyn ` / `impl ` を除き、最初の `::` の前までを取ったもの
# - 結ぶもの: 照らすファイルの中で、最初の段の名前を何が結ぶか。`prelude`(std の prelude の名前。use でも定義でも
#   結ばない)/ `driver`(io_places のファイルで定義する。use では結ばない)/ `::` を含むパス(その use だけが結ぶ)
# 行を足してよいのは、綴りの型が「足さない型」に当たらず、結ぶものごとの条件を満たすときだけ。
# - 足さない型: メソッドを呼ぶと std の中で I/O が走る型(`File`・`ReadDir` など)と、中身を任意の型で運べる型(`io::Error`・
#   `dyn Error`・`Box<dyn Any>` など。今ある `io::Error` / `dyn Error` は例外で、入れた値は冒頭の「見ない形」)
# - 結ぶものが `::` を含むパス: そのパスが std のパスで、綴りの最初の段をそのパスに置き換えたもの(`io::Error std::io` なら
#   `std::io::Error`)が、綴りの型の std のパス
# - 結ぶものが `prelude`: 最初の段が std の prelude の名前
# - 結ぶものが `driver`: 最初の段が io_places の中で定義する型
# 許可表は許す側の表なので、今の driver が使わない綴りを残さない(`driver-public-api-cases.sh` の C1 が照らす)。
# 綴りが正しくても最初の段の名前が別のものを指せば中身は変わるので、名前を結ぶ経路(use・glob・定義・型引数)をすべて
# 照らし、許可表の綴りが許可表の型を指すことを保つ。
exposable_spellings="$(cat <<'exposable_spellings'
CodebaseError driver
Option prelude
Result prelude
String prelude
Vec prelude
Path std::path::Path
PathBuf std::path::PathBuf
io::Error std::io
io::Result std::io
fmt::Formatter std::fmt
fmt::Result std::fmt
dyn Error std::error::Error
exposable_spellings
)"

heading='infrastructure の driver の公開 API に出せない形があります(出してよい型は harness/githooks/lib/driver-public-api.sh の exposable_spellings、照らす場所は harness/githooks/lib/io-places.sh の io_places)'

missing_place="$(first_missing_io_place_of "$root")"
[ -z "$missing_place" ] || exit_unavailable "io_places の行($missing_place)が根の下にありません"

# 結ぶものの綴りか(`prelude` / `driver` / `::` を含むパス)。
#
# $1 結ぶもの
is_binder() {
  case "$1" in
    prelude | driver | *::*) return 0 ;;
    *) return 1 ;;
  esac
}

# 綴りか結ぶものの最初の段(`dyn ` / `impl ` を除き、最初の `::` の前まで)を出す。
#
# $1 綴りか結ぶもの
first_segment_of() {
  local spelling="${1#dyn }"
  spelling="${spelling#impl }"
  printf '%s\n' "${spelling%%::*}"
}

# 読み終えた行(1 行 `<綴り><タブ><結ぶもの><タブ><最初の段><タブ><結ぶものの最初の段>`)のうち、最初の段が $1 の行の
# 結ぶものを 1 行 1 件で出す。
#
# $1 最初の段
# $2 読み終えた行
binders_of_first_segment() {
  local spelling binder first binder_first
  while IFS=$'\t' read -r spelling binder first binder_first; do
    [ "$first" = "$1" ] && printf '%s\n' "$binder"
  done <<<"$2"
  return 0
}

exposable_table=''
while IFS= read -r row; do
  [ -n "$row" ] || continue
  binder="${row##* }"
  spelling="${row% *}"
  row_has_binder=no
  [ -n "$spelling" ] && [ "$spelling" != "$row" ] && is_binder "$binder" && row_has_binder=yes
  [ "$row_has_binder" = yes ] || exit_unavailable "exposable_spellings の行($row)が <綴り> <結ぶもの> の形ではありません"
  first="$(first_segment_of "$spelling")"
  other_binders="$(binders_of_first_segment "$first" "$exposable_table" | grep -vxF -- "$binder")"
  [ -z "$other_binders" ] || exit_unavailable "exposable_spellings の最初の段($first)に結ぶものが 2 つあります"
  binder_first=''
  case "$binder" in
    *::*) binder_first="$(first_segment_of "$binder")" ;;
  esac
  exposable_table="$exposable_table$spelling"$'\t'"$binder"$'\t'"$first"$'\t'"$binder_first"$'\n'
done <<<"$exposable_spellings"

# 照らすファイルの字句を読み、公開 API を許可表と照らして、違反の行を `<ファイル>:<行>: <文>` で 1 件 1 行に出す awk。
# ファイルごとに字句を溜め、次のファイルを読み始める前か最後(`end_file`)にまとめて読む。許可表は環境変数
# `DRIVER_PUBLIC_API_EXPOSABLE`(1 行 `<綴り><タブ><結ぶもの><タブ><最初の段><タブ><結ぶものの最初の段>`。結ぶものの最初の段は、
# 結ぶものが `::` を含まなければ空)、空白とみなす字の式は `DRIVER_PUBLIC_API_WHITESPACE`、照らす場所は `IO_PLACES` で
# 受け取る(`-v` で渡すと awk がエスケープを読み替える)。
violations_awk='
BEGIN {
  whitespace_pattern = ENVIRON["DRIVER_PUBLIC_API_WHITESPACE"]
  row_count = split(ENVIRON["DRIVER_PUBLIC_API_EXPOSABLE"], rows, "\n")
  for (r = 1; r <= row_count; r++) add_exposable_row(rows[r])
}
function add_exposable_row(row,   fields) {
  if (row == "") return
  split(row, fields, "\t")
  exposable[fields[1]] = 1
  watched_name[fields[3]] = 1
  binder[fields[3], fields[2]] = 1
  if (fields[4] != "") watched_name[fields[4]] = 1
}
function report(ln, message) { print path ":" ln ": " message }
function report_unreadable(ln, form) { report(ln, "読めない形(" form ")") }
function emit(t, kind) { ntok++; tok[ntok] = t; tkind[ntok] = kind; tline[ntok] = FNR }
function bare_name_of(t) { sub(/^r#/, "", t); return t }
function string_end(line, i,   n, c) {
  n = length(line)
  for (; i <= n; i++) {
    c = substr(line, i, 1)
    if (c == "\\") { i++; continue }
    if (c == "\"") return i + 1
  }
  return 0
}
function string_token_end(line, i) {
  i = string_end(line, i)
  if (i) return i
  in_string = 1
  return length(line) + 1
}
function raw_closer_of(hashes,   closer) {
  closer = "\""
  for (; hashes > 0; hashes--) closer = closer "#"
  return closer
}
function raw_end(line, i,   at) {
  at = index(substr(line, i), raw_closer)
  if (!at) return 0
  return i + at - 1 + length(raw_closer)
}
function block_comment_end(line, i,   n, two) {
  n = length(line)
  for (; i <= n; i++) {
    two = substr(line, i, 2)
    if (two == "/*") { block_depth++; i++; continue }
    if (two != "*/") continue
    block_depth--
    i++
    if (block_depth == 0) return i + 1
  }
  return 0
}
function block_comment_token_end(line, i) {
  block_depth = 1
  i = block_comment_end(line, i)
  if (i) return i
  return length(line) + 1
}
function escaped_char_end(line, i,   k) {
  k = index(substr(line, i + 3), "\047")
  if (!k) { report_unreadable(FNR, "文字"); return length(line) + 1 }
  emit("CHAR", "S")
  return i + 3 + k
}
function quoted_word_end(line, i,   k) {
  k = ident_end(line, i + 1)
  if (substr(line, k, 1) == "\047") { emit("CHAR", "S"); return k + 1 }
  emit(substr(line, i + 1, k - i - 1), "L")
  return k
}
function quote_end(line, i,   c) {
  c = substr(line, i + 1, 1)
  if (c == "\\") return escaped_char_end(line, i)
  if (is_ident_char(c)) return quoted_word_end(line, i)
  if (substr(line, i + 2, 1) == "\047") { emit("CHAR", "S"); return i + 3 }
  report_unreadable(FNR, "文字")
  return length(line) + 1
}
function hashes_end(line, j) {
  while (substr(line, j, 1) == "#") j++
  return j
}
function opens_raw_string(line, w, j,   raw_prefix) {
  raw_prefix = w == "r" || w == "br" || w == "cr"
  if (!raw_prefix) return 0
  return substr(line, hashes_end(line, j), 1) == "\""
}
function raw_string_end(line, j,   h, i) {
  h = hashes_end(line, j)
  raw_closer = raw_closer_of(h - j)
  emit("STR", "S")
  i = raw_end(line, h + 1)
  if (i) return i
  in_raw = 1
  return length(line) + 1
}
function raw_ident_end(line, j,   k) {
  k = ident_end(line, j + 1)
  emit(raw_ident_token(substr(line, j + 1, k - j - 1)), "I")
  return k
}
function opens_prefixed_string(line, w, j,   string_prefix) {
  string_prefix = w == "b" || w == "c"
  if (!string_prefix) return 0
  return substr(line, j, 1) == "\""
}
function opens_byte_char(line, w, j) {
  if (w != "b") return 0
  return substr(line, j, 1) == "\047"
}
function word_end(line, i,   j, w) {
  j = ident_end(line, i)
  w = substr(line, i, j - i)
  if (opens_raw_string(line, w, j)) return raw_string_end(line, j)
  if (opens_raw_ident(line, w, j)) return raw_ident_end(line, j)
  if (opens_prefixed_string(line, w, j)) { emit("STR", "S"); return string_token_end(line, j + 1) }
  if (opens_byte_char(line, w, j)) return quote_end(line, j)
  emit(w, "I")
  return j
}
function token_end(line, i,   c, two, joined_punctuation, j) {
  c = substr(line, i, 1)
  two = substr(line, i, 2)
  if (two == "//") return length(line) + 1
  if (two == "/*") return block_comment_token_end(line, i + 2)
  if (c == "\"") { emit("STR", "S"); return string_token_end(line, i + 1) }
  if (c == "\047") return quote_end(line, i)
  if (c ~ /[0-9]/) { j = ident_end(line, i); emit(substr(line, i, j - i), "N"); return j }
  if (is_ident_char(c)) return word_end(line, i)
  joined_punctuation = two == "::" || two == "->"
  if (joined_punctuation) { emit(two, "P"); return i + 2 }
  if (c == " ") return i + 1
  emit(c, "P")
  return i + 1
}
function resume_at(line,   i) {
  if (block_depth > 0) return block_comment_end(line, 1)
  if (in_string) { i = string_end(line, 1); if (i) in_string = 0; return i }
  if (in_raw) { i = raw_end(line, 1); if (i) in_raw = 0; return i }
  return 1
}
function lex_line(line,   n, i) {
  gsub(whitespace_pattern, " ", line)
  n = length(line)
  i = resume_at(line)
  if (!i) return
  while (i <= n) i = token_end(line, i)
}
function is_opener(t) { return t == "(" || t == "[" || t == "{" }
function is_closer(t) { return t == ")" || t == "]" || t == "}" }
function group_end(k,   depth) {
  depth = 0
  for (; k <= ntok; k++) {
    if (is_opener(tok[k])) depth++
    if (!is_closer(tok[k])) continue
    depth--
    if (depth == 0) return k
  }
  report_unreadable(tline[ntok], "閉じない括弧")
  return ntok + 1
}
function stop_at(k, stops,   t) {
  for (; k <= ntok; k++) {
    t = tok[k]
    if (index(stops, " " t " ")) return k
    if (is_opener(t)) k = group_end(k)
  }
  return ntok + 1
}
function angle_end(k,   depth) {
  depth = 0
  for (; k <= ntok; k++) {
    if (is_opener(tok[k])) { k = group_end(k); continue }
    if (tok[k] == "<") depth++
    if (tok[k] != ">") continue
    depth--
    if (depth == 0) return k
  }
  return ntok + 1
}
function field_end(k) {
  k = stop_at(k, " , < ")
  while (tok[k] == "<") k = stop_at(angle_end(k) + 1, " , < ")
  return k
}
function impl_header_end(k,   t) {
  for (; k <= ntok; k++) {
    t = tok[k]
    if (t == "{") return k
    if (t == "<") { k = angle_end(k); continue }
    if (is_opener(t)) k = group_end(k)
  }
  return ntok + 1
}
function continues_path(j) { return tok[j + 1] == "::" && tkind[j + 2] == "I" }
function path_last(j) {
  while (continues_path(j)) j += 2
  return j
}
function spelling_of(j, last,   spelling, m) {
  spelling = ""
  if (tok[j - 1] == "::") spelling = "::"
  for (m = j; m <= last; m++) spelling = spelling tok[m]
  return spelling
}
function is_unchecked_single_name(j, angle_depth,   binds_associated_type) {
  if (tok[j + 1] == ":") return 1
  binds_associated_type = angle_depth > 0 && tok[j + 1] == "="
  if (binds_associated_type) return 1
  return tok[j] in generic
}
function check_path(j, angle_depth,   t, last, spelling, starts_relative_path, skipped_keyword, follows_self, unchecked_name) {
  if (tkind[j] != "I") return j
  t = tok[j]
  starts_relative_path = is_relative_path_root(t) && tok[j + 1] == "::"
  skipped_keyword = is_keyword(t) && !starts_relative_path
  if (skipped_keyword) return j
  follows_self = tok[j - 1] == "::" && tok[j - 2] == "Self"
  if (follows_self) return path_last(j)
  last = path_last(j)
  unchecked_name = last == j && is_unchecked_single_name(j, angle_depth)
  if (unchecked_name) return j
  spelling = spelling_of(j, last)
  if (!(spelling in exposable)) report(tline[j], spelling)
  return last
}
function check_opaque(j,   names_path, last, spelling) {
  names_path = tkind[j + 1] == "I" && !is_keyword(tok[j + 1])
  last = j
  spelling = tok[j] " " tok[j + 1]
  if (names_path) { last = path_last(j + 1); spelling = tok[j] " " spelling_of(j + 1, last) }
  if (!(spelling in exposable)) report(tline[j], spelling)
  return last
}
function check_region(a, b,   j, t, angle_depth, group_depth, outer_angle_depth, closes_group, opens_opaque) {
  angle_depth = 0
  group_depth = 0
  for (j = a; j < b; j++) {
    t = tok[j]
    if (is_opener(t)) { group_depth++; outer_angle_depth[group_depth] = angle_depth; angle_depth = 0 }
    closes_group = is_closer(t) && group_depth > 0
    if (closes_group) { angle_depth = outer_angle_depth[group_depth]; group_depth-- }
    if (t == "<") angle_depth++
    if (t == ">") angle_depth--
    opens_opaque = t == "impl" || t == "dyn"
    if (opens_opaque) { j = check_opaque(j); continue }
    if (t == "fn") { report(tline[j], "fn"); continue }
    j = check_path(j, angle_depth)
  }
}
function declare_generic(k, checked) {
  if (checked) report(tline[k], "型引数 " tok[k])
  generic[tok[k]]++
  generic_count++
  generic_stack[generic_count] = tok[k]
}
function forget_generic(name) {
  generic[name]--
  if (generic[name] <= 0) delete generic[name]
}
function declare_generics(k, checked,   depth, expects_name, separates_parameter) {
  if (tok[k] != "<") return k - 1
  depth = 0
  expects_name = 1
  for (; k <= ntok; k++) {
    if (tok[k] == "<") { depth++; if (depth == 1) continue }
    if (tok[k] == ">") { depth--; if (depth == 0) return k }
    separates_parameter = depth == 1 && tok[k] == ","
    if (separates_parameter) { expects_name = 1; continue }
    if (is_opener(tok[k])) { expects_name = 0; k = group_end(k); continue }
    if (!expects_name) continue
    expects_name = 0
    if (tok[k] == "const") { declare_generic(k + 1, checked); continue }
    if (tkind[k] == "I") declare_generic(k, checked)
  }
  return ntok
}
function is_cfg_test_at(k) {
  return tok[k] == "#" && tok[k + 1] == "[" && tok[k + 2] == "cfg" && tok[k + 3] == "(" && tok[k + 4] == "test" && tok[k + 5] == ")" && tok[k + 6] == "]"
}
function skip_attributes(k) {
  while (tok[k] == "#") {
    if (is_cfg_test_at(k)) has_cfg_test = 1
    if (tok[k + 1] == "!") k++
    k = group_end(k + 1) + 1
  }
  return k
}
function opens_visibility_scope(k,   names_scope) {
  if (tok[k] != "(") return 0
  if (tok[k + 1] == "in") return 1
  names_scope = tok[k + 1] == "crate" || tok[k + 1] == "self" || tok[k + 1] == "super"
  return names_scope && tok[k + 2] == ")"
}
function skip_visibility(k) {
  if (tok[k] != "pub") return k
  is_pub = 1
  k++
  if (opens_visibility_scope(k)) k = group_end(k) + 1
  return k
}
function is_plain_qualifier(t) { return t == "unsafe" || t == "safe" || t == "default" }
function is_const_qualifier(k,   next_word) {
  if (tok[k] != "const") return 0
  next_word = tok[k + 1]
  return next_word == "fn" || next_word == "unsafe" || next_word == "async" || next_word == "extern"
}
function is_extern_qualifier(k) {
  if (tok[k] != "extern") return 0
  return tkind[k + 1] == "S" || tok[k + 1] == "fn"
}
function skip_qualifiers(k) {
  while (1) {
    if (tok[k] == "async") { async_line = tline[k]; k++; continue }
    if (is_plain_qualifier(tok[k])) { k++; continue }
    if (is_const_qualifier(k)) { k++; continue }
    if (!is_extern_qualifier(k)) return k
    k++
    if (tkind[k] == "S") k++
  }
}
function parse_header(k, checked, stops,   g, e) {
  g = declare_generics(k + 2, checked)
  e = stop_at(g + 1, stops)
  if (checked) check_region(k + 2, e)
  return e
}
function parse_fn(k, checked,   e, reports_future) {
  reports_future = checked && async_line
  if (reports_future) report(async_line, "impl Future")
  e = parse_header(k, checked, " { ; ")
  if (tok[e] == "{") return group_end(e)
  return e
}
function parse_fields(k, pub_only,   e, f, fe, field_pub, restricted, checks_field) {
  e = group_end(k)
  for (f = k + 1; f < e; f = fe + 1) {
    f = skip_attributes(f)
    field_pub = tok[f] == "pub"
    if (field_pub) f++
    restricted = field_pub && opens_visibility_scope(f)
    if (restricted) f = group_end(f) + 1
    fe = field_end(f)
    if (fe > e) fe = e
    checks_field = field_pub || !pub_only
    if (checks_field) check_region(f, fe)
  }
  return e
}
function parse_tuple_fields(e, checked,   w) {
  if (checked) e = parse_fields(e, !all_fields)
  if (!checked) e = group_end(e)
  w = stop_at(e + 1, " ; ")
  if (checked) check_region(e + 1, w)
  return w
}
function parse_struct(k, checked,   e, w) {
  e = parse_header(k, checked, " { ( ; where ")
  if (tok[e] == "where") { w = stop_at(e, " { ; "); if (checked) check_region(e + 1, w); e = w }
  if (tok[e] == ";") return e
  if (tok[e] == "(") return parse_tuple_fields(e, checked)
  if (checked) return parse_fields(e, !all_fields)
  return group_end(e)
}
function parse_enum(k, checked,   e, b, v, ve, has_fields) {
  e = parse_header(k, checked, " { ")
  if (!checked) return group_end(e)
  b = group_end(e)
  for (v = e + 1; v < b; v = ve + 1) {
    v = skip_attributes(v)
    ve = stop_at(v, " , ")
    if (ve > b) ve = b
    has_fields = tok[v + 1] == "(" || tok[v + 1] == "{"
    if (has_fields) parse_fields(v + 1, 0)
  }
  return b
}
function parse_items_in(k, checked, scope,   b, saved_scope) {
  item_list[k] = 1
  saved_scope = definition_scope
  definition_scope = scope
  b = group_end(k)
  for (k = k + 1; k < b; k++) k = parse_item(k, checked)
  definition_scope = saved_scope
  return b
}
function parse_trait(k, checked,   e) {
  e = parse_header(k, checked, " { ")
  return parse_items_in(e, checked, 0)
}
function parse_impl(k,   g, e, path_start, path_end, header_end, is_trait_impl) {
  g = declare_generics(k + 1, 1)
  e = impl_header_end(g + 1)
  check_region(k + 1, g + 1)
  path_start = g + 1
  if (tok[path_start] == "!") path_start++
  if (tok[path_start] == "::") path_start++
  path_end = 0
  if (tkind[path_start] == "I") path_end = path_last(path_start) + 1
  header_end = path_end
  if (tok[header_end] == "<") header_end = angle_end(header_end) + 1
  is_trait_impl = path_end > 0 && tok[header_end] == "for"
  if (is_trait_impl) { check_region(path_end, header_end); check_region(header_end + 1, e) }
  if (!is_trait_impl) check_region(g + 1, e)
  return parse_items_in(e, 1, 0)
}
function joined_path(prefix, name) {
  if (prefix == "") return name
  return prefix "::" name
}
function last_segment_of(p) { sub(/.*::/, "", p); return p }
function check_use_leaf(ln, leaf, bound, use_path, checked,   rebinds, reexports_unlisted) {
  rebinds = (bound in watched_name) && !((bound, use_path) in binder)
  if (rebinds) { report(ln, "許可表と違うパスへ結んだ名前 " bound); return }
  if (!checked) return
  reexports_unlisted = leaf == "self" || !(bound in exposable)
  if (reexports_unlisted) report(ln, leaf)
}
function parse_use(k, checked,   e, j, t, prefix, depth, prefixes, leaf, use_path, bound) {
  e = stop_at(k, " ; ")
  prefix = ""
  depth = 0
  j = k + 1
  if (tok[j] == "::") j++
  for (; j < e; j++) {
    t = tok[j]
    if (t == "{") { depth++; prefixes[depth] = prefix; continue }
    if (t == "}") { prefix = prefixes[depth]; depth--; continue }
    if (t == ",") { prefix = (depth > 0) ? prefixes[depth] : ""; continue }
    if (t == "*") { report(tline[j], "*"); continue }
    if (tkind[j] != "I") continue
    if (tok[j + 1] == "::") { prefix = joined_path(prefix, t); continue }
    leaf = t
    use_path = joined_path(prefix, t)
    bound = t
    if (t == "self") { use_path = prefix; bound = last_segment_of(prefix) }
    if (tok[j + 1] == "as") { bound = tok[j + 2]; j += 2 }
    if (bound == "_") continue
    check_use_leaf(tline[j], leaf, bare_name_of(bound), use_path, checked)
  }
  return e
}
function parse_const(k, checked,   e, colon) {
  e = stop_at(k, " ; ")
  if (!checked) return e
  colon = stop_at(k, " : ")
  if (colon < e) check_region(colon + 1, stop_at(colon, " = ; "))
  return e
}
function parse_type_alias(k) { return parse_header(k, 1, " ; ") }
function parse_mod(k,   name, mod_path, guarded, names_test_path, unguarded_test_mod, saved_prefix, saved_depth, b) {
  name = bare_name_of(tok[k + 1])
  mod_path = mod_prefix name
  guarded = has_cfg_test || cfg_test_depth > 0
  names_test_path = is_test_file_path(mod_path ".rs") || is_test_file_path(mod_path "/")
  unguarded_test_mod = !guarded && names_test_path
  if (unguarded_test_mod) report(tline[k], "cfg(test) の無い、テストのパスに当たる mod")
  if (tok[k + 2] != "{") return stop_at(k, " ; ")
  saved_prefix = mod_prefix
  saved_depth = cfg_test_depth
  mod_prefix = mod_path "/"
  if (has_cfg_test) cfg_test_depth++
  b = parse_items_in(k + 2, 0, 1)
  mod_prefix = saved_prefix
  cfg_test_depth = saved_depth
  return b
}
function report_definition(k,   name) {
  if (!definition_scope) return
  name = bare_name_of(tok[k + 1])
  if (!(name in watched_name)) return
  if ((name, "driver") in binder) { all_fields = 1; return }
  report(tline[k], "許可表の名前を定義した項目 " name)
}
function starts_struct(k,   names_union) {
  if (tok[k] == "struct") return 1
  names_union = tok[k] == "union" && tkind[k + 1] == "I"
  return names_union
}
function starts_extern_crate(k) { return tok[k] == "extern" && tok[k + 1] == "crate" }
function starts_item_macro(k) { return tkind[k] == "I" && tok[k + 1] == "!" }
function item_macro_end(k,   e) {
  report_unreadable(tline[k], "項目の位置のマクロ")
  e = stop_at(k, " ; { ")
  if (tok[e] == "{") return group_end(e)
  return e
}
function parse_item_body(k, inside_checked,   t, checked) {
  has_cfg_test = 0
  async_line = 0
  all_fields = 0
  is_pub = 0
  k = skip_attributes(k)
  k = skip_visibility(k)
  k = skip_qualifiers(k)
  checked = is_pub || inside_checked
  t = tok[k]
  if (t == ";") return k
  if (t == "fn") return parse_fn(k, checked)
  if (starts_struct(k)) { report_definition(k); return parse_struct(k, checked || all_fields) }
  if (t == "enum") { report_definition(k); return parse_enum(k, checked || all_fields) }
  if (t == "trait") { report_definition(k); return parse_trait(k, checked) }
  if (t == "type") { report_definition(k); return parse_type_alias(k) }
  if (t == "const") return parse_const(k, checked)
  if (t == "static") return parse_const(k, checked)
  if (t == "use") return parse_use(k, checked)
  if (t == "mod") { report_definition(k); return parse_mod(k) }
  if (t == "impl") return parse_impl(k)
  if (starts_extern_crate(k)) return stop_at(k, " ; ")
  if (starts_item_macro(k)) return item_macro_end(k)
  report_unreadable(tline[k], "項目でない字句 " t)
  if (is_opener(t)) return group_end(k)
  return k
}
function parse_item(k, inside_checked,   saved, last) {
  saved = generic_count
  last = parse_item_body(k, inside_checked)
  for (; generic_count > saved; generic_count--) forget_generic(generic_stack[generic_count])
  return last
}
function report_nested_impls(   k, depth, sp, outside, pops_brace, nested_impl) {
  depth = 0
  sp = 0
  for (k = 1; k <= ntok; k++) {
    if (tok[k] == "{") { sp++; outside[sp] = !(k in item_list); depth += outside[sp]; continue }
    pops_brace = tok[k] == "}" && sp > 0
    if (pops_brace) { depth -= outside[sp]; sp--; continue }
    nested_impl = tok[k] == "impl" && tkind[k] == "I" && depth > 0
    if (nested_impl) report_unreadable(tline[k], "項目の並びの外の impl")
  }
}
function begin_file() {
  path = "crates/" relative_path_of(FILENAME)
  in_scope = is_io_place(path) && !is_test_file_path(path)
  ntok = 0
  split("", tok); split("", tkind); split("", tline)
  split("", item_list); split("", generic)
  generic_count = 0
  cfg_test_depth = 0
  in_string = 0; in_raw = 0; block_depth = 0
}
function end_file(   k, left_open) {
  left_open = in_string || in_raw || block_depth > 0
  if (left_open) report_unreadable(last_line, "閉じない文字列かコメント")
  mod_prefix = path
  sub(/\.rs$/, "/", mod_prefix)
  if (mod_prefix ~ /(^|\/)(mod|lib|main)\/$/) sub(/[^\/]+\/$/, "", mod_prefix)
  definition_scope = 1
  for (k = 1; k <= ntok; k++) k = parse_item(k, 0)
  report_nested_impls()
}
FNR == 1 { if (in_scope) end_file(); begin_file() }
!in_scope { next }
{ last_line = FNR; lex_line($0) }
END { if (in_scope) end_file() }
'

scan="$(IO_PLACES="$io_places" DRIVER_PUBLIC_API_EXPOSABLE="$exposable_table" \
  DRIVER_PUBLIC_API_WHITESPACE="$rustc_whitespace_pattern" LC_ALL=C \
  awk_rs_files_under "$root/crates" "$test_file_path_awk$io_place_awk$rust_lexical_awk$violations_awk")"
scan_status=$?
[ "$scan_status" -eq 0 ] || exit_unavailable "$root/crates の走査に失敗しました(終了コード $scan_status)"

violations="$(printf '%s' "$scan" | LC_ALL=C sort)" || exit_unavailable "違反の行を並べ替えられませんでした"

[ -z "$violations" ] && exit 0
printf '%s\n' "$heading" "$violations"
exit 1
