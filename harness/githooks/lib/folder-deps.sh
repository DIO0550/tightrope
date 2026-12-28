#!/usr/bin/env bash
#
# crate の中のファイルが、許可表(下の `allowed_dependencies`)に無い相手を参照していないかの検査
# (`rules/architecture.md`「依存方向のルール（必須要件）」)。相手は同じ crate の役割フォルダ・別の crate の
# 役割フォルダ・`std` の下の I/O のモジュール(下の `non_io_modules` と `io_module_exceptions` の doc)・`serde`。
# 外部 crate を使ってよいかは crate 単位で `crate-deps.sh` が見る。
#
# 使い方: bash harness/githooks/lib/folder-deps.sh [<workspace の根>]   (<workspace の根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に違反の行を並べ替えて出し、exit 1。違反の行は次の形。
#   <ファイル>:<行>: <参照先>(許可表の行 <場所>|<参照してよい相手>)
#   <ファイル>:<行>: <参照先>(許可表の <crate>/src の行の和集合)
#   <場所>: 許可表に行が無い場所
#   <ファイル>[:<行>]: 読めない参照の形(<形>)
# 検査できないときは、理由を `folder-deps: <理由>` で標準エラーへ出して exit 2。理由は次のとおり。
#   隣の `root-directory.sh`・`cargo-metadata.sh`・`test-file-path.sh`・`rust-lexical.sh` のどれかを読み込めない /
#   <根>/crates がディレクトリでない / `<根>/crates/*/Cargo.toml` が 1 つも無い / crate のディレクトリ名に `-` がある /
#   cargo metadata からメンバーを読めない(cargo が Cargo.toml を拒むときを含む。理由は隣の `cargo-metadata.sh` の関数の doc) /
#   cargo metadata から作ったメンバーの行を 1 つも読めない /
#   `<根>/crates/*/Cargo.toml` が workspace のメンバーでない / メンバーが `<根>/crates` の直下の crate でない /
#   package の名前かライブラリの名前がディレクトリ名と違う / crate の本体(lib・bin・test・example・bench・build script)が、
#   cargo が `path =`・`build =` 無しで見つける場所(`src/lib.rs`・`src/main.rs`・`src/bin/<名前>.rs`・`src/bin/<名前>/main.rs`・
#   `tests`・`examples`・`benches` の下の `<名前>.rs`・`<名前>/main.rs`・`build.rs`)でない / メンバーの依存に別名(`package =`)がある /
#   表 `allowed_dependencies`・`non_io_modules`・`io_module_exceptions` を読めない / 許可表の行の相手を読めない /
#   `non_io_modules` が識別子でない行を持つ / `io_module_exceptions` に 3 段でない行か、モジュールが `non_io_modules` にある
#   行がある / 許可表の相手の `std::<モジュール>` のモジュールが `non_io_modules` にある /
#   `allowed_dependencies` か、空でない `non_io_modules`・`io_module_exceptions` から行を 1 つも読めない(空の
#   `allowed_dependencies` は空の 1 行として読むのでこれに当たらず、どの場所も許可表に行が無い場所として出す) /
#   走査(find・xargs・awk)に失敗した /
#   既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)。
# Cargo.toml は自分では読まず、`cargo metadata --no-deps` の答えで見る。根の `[workspace.dependencies]` の別名は、メンバーが
# 使っていればそのメンバーの依存の別名として出し、どのメンバーも使っていなければ落とさない。
# 参照に出る crate 名を `crates/` の下のディレクトリ名とみなし、crate の本体が `crates/` の下の決まった場所に
# あるとみなして照らすので、そうみなせない workspace は検査しない。
#
# ファイルの場所(`<根>/crates` からのパスで決める)
# - `<crate>/src/lib.rs` と `<crate>/src/main.rs` は、それぞれが 1 つの場所
# - `<crate>/src/<名前>.rs` と `<crate>/src/<名前>/` の下は `<crate>/src/<名前>`。単体テスト(`tests.rs` と
#   `tests/<観点>.rs`)もそのフォルダの場所。`<crate>/src/tests.rs` は `<crate>/src/tests`
# - `<crate>/tests/` の下(結合テスト)は、その crate の `<crate>/src/` の行の相手をすべて合わせたものに、
#   各フォルダ `<crate>::<フォルダ>` を足して照らす。`crate::` / `self::` / `super::` で始まる参照は照らさない。
#   `<crate>/tests/fixtures/` の下は見ない(`test-file-path.sh` の `is_crate_fixtures_path`)。ただしその直下の `main.rs` と `mod.rs` は
#   読めない参照の形として出す
# - それ以外は `<crate>/<最初の段>`(`build.rs` / `examples` など)。Cargo.toml の無いディレクトリも
#   `<ディレクトリ>/<最初の段>`
# - 許可表に行が無い場所は 1 行だけ出し、そこのファイルの参照は照らさない(読めない参照の形は出す)
#
# 拾う参照
# - 1 行目の先頭の BOM は外して読む。字句は rustc が空白とみなす字(`rust-lexical.sh` の `rustc_whitespace_pattern`)で区切る
# - 行頭の `//` を見分けるときの字下げは半角の空白とタブだけ。rustc が空白とみなすほかの字を字下げに含む `//` の行は、
#   ほかの行と同じに字句として読む(中身も参照に数える)
# - 行頭(字下げを除く)が `//` の行の中身は、参照として読まない(下の「切れ目になりうる字句」を決めるのに
#   だけ使う)。文字列・ブロックコメントの中は読み分けずに参照として数える
# - `use` の宣言(グループ・入れ子・`self`・`as` を展開する)と、式・型の中の `crate` / `self` / `super` /
#   `std` / crate 名で始まるパス。直前が `<識別子>::` の語は、その識別子が Rust のキーワードでなく、
#   `<識別子>` と `::` のどちらも切れ目になりうる字句(次の項)でなければパスの途中の段なので、根として読まない(`foo::std::fs`)。
#   式・型の中の根から読むパスは、途中の段が Rust のキーワードならその段までで終え、後ろの語は別に読む。
#   キーワードが無くても、照らすのに要る段数(`violations_awk` の doc の `path_segment_limit`)までで終える。`std::` の下は
#   I/O のモジュール(`non_io_modules` と `io_module_exceptions` の doc)への参照だけを照らす。`std` の直下のマクロの呼び出し
#   (`std::env!(…)`。`!` の次の字句が `(` / `[` / `{`)は、モジュールへの参照と読まない
# - 切れ目になりうる字句は次の 4 つ。文字列・コメントを読み分けないので、後ろの字句とつながるかを決めない。その字句から始まる
#   use とパスは他と同じに照らしたうえで、その字句を後ろのパスの前の段とは読まない。出す行が増える側へ倒れる
#   - 引用符に空白なしで続く語。引用符(`"` か `'`)か、`"` に続く `#`(raw 文字列の閉じ `"#` の綴り)のすぐ後ろの語と、そこに
#     続いた `r#` のすぐ後ろの語(`'r#a` の `a`)。リテラルの接尾辞(`"a"x`)・文字列か文字の中身の頭・ライフタイム(`'a` の
#     `a`)・`#` の後ろの別の語(`"a"#x`)のどれか。その語が `r` なら、後ろに `#` が続いても生の識別子の頭と読まない
#     (`"a"r#crate` は `r` と `#` と `crate`)。その語から始まるパスの次の段(文字列の `"self::domain::policy"` の `domain`)と、
#     その語から始まる use の木のグループの中の項(文字列の `"use foo::{std::fs, x};"` の `std::fs`)も、パスの根から始まると読む
#   - 10 進の数の指数部の、符号の後ろの語(`1e+_1` の `_1`。rustc は全体を 1 つの数と読む)
#   - `//` を含む行の最後の字句(行末のコメントの終わり。`//` を文字列の中に持つ行でも当たる)
#   - 行頭が `//` で `"` か `*/` を含む行の、直前の字句(その行が、前の行から続く文字列かブロックコメントを閉じうる)
# - `use` の木は、木に出ない字句(余った `}` を含む)か、`as` の後ろの識別子でない字句か、切れ目になりうる字句(`use` 自身を
#   除く)の次の字句に当たれば、読めない参照の形(use の木)として出し、その字句から読み直す(`;` の前にファイルが
#   終わっても出す)。出す行は読み直す字句の行なので、行末のコメントの中の use では後ろの行が出うる。`use` 自身が
#   切れ目になりうる字句なら、木を照らした後に `use` の次の字句から読み直す
# - 識別子 `serde` は、use の中か外か・パスのどの段かを問わず `serde` と数える
# - `super` はファイルの深さ(`src/` からの段の数。`mod.rs` は 1 段浅い)と比べ、根まで上がれば次の段を
#   フォルダとして照らす。自分のフォルダへの参照は照らさない。inline の `mod` は段に数えないので、その中の
#   `super` は根の側へずれ、誤検知の側に倒れる
#
# 読めない参照の形(行が無い場所・相手の列が `*` の場所でも出す)
#   `#[path]`(`cfg_attr` の中を含む)/ `include!`(`std::include!` のようにパスの付いた形を含む)/ `extern crate` /
#   根の別名(`use std;` / `use crate as x;` など) / 根の glob(`use crate::*;` など)/ 根より上の super / use の木(展開できない use)/
#   shebang(1 行目。読み方は `rust-lexical.sh` の `has_shebang_spelling`。その行の参照は拾わない)/
#   `::` の後ろが識別子でないパス(`std::/**/fs`。型引数の `::<` と、照らすのに要る段数より後ろは除く)/
#   I/O か serde の再エクスポート(`pub` の付いた use の葉が I/O のモジュール(`non_io_modules` と `io_module_exceptions` の doc)への参照か、段に `serde` を持つ)/
#   tests/fixtures の main.rs か mod.rs(Cargo が結合テストとして拾うか、`mod fixtures;` で取り込める)/
#   シンボリックリンク(`test-file-path.sh` の `crate_fixtures_pattern` の下は、直下の `main.rs` と `mod.rs` だけ)
#
# 見ない形
# - マクロの展開先(`$crate::` は定義した側で拾う。crate の src の `macro_rules` は `macro-rules.sh` が落とす)
# - 名前に出ない I/O(`Path::exists` などのメソッド、`pub type` を経由した I/O の型。infrastructure では、このうち
#   `crates/domain` の clippy の一覧に並ぶメソッドを `io-outside-driver.sh` が見る。`pub type` を経由した I/O の型は、
#   driver の公開 API に出るものを `driver-public-api.sh` が落とす)
# - `non_io_modules` に並ぶモジュールの下の名前(I/O を伴う名前でも。見逃す範囲はその doc)
# - `io_module_exceptions` が除く名前(I/O を伴う名前でも。除き方はその doc)
# - `pub` の付いた use が、I/O や serde に付けた別名を再エクスポートする形(`use std::fs as x; pub use self::x;`)
# - 行頭が `//` の行の中身(doc の例と、複数行の文字列・ブロックコメントの中で行頭が `//` になった行の
#   後ろのコードを含む)
# - 走らせる awk が BWK awk のとき、文字列かコメントの中に NUL を持つ行の、NUL から行末まで(BWK awk は行を NUL で切る)
# - 2 つ以上の字句で見分ける形の、字句の間にコメントを挟んだもの。コメントは、ブロックコメントのほか、行末のコメント
#   (`std // c` の次の行に `::fs::read`)と、rustc が空白とみなす字のうち半角の空白とタブでないものを字下げに含む `//` の行を
#   含む。形は次のとおり: 根(`super` を重ねた根の途中を含む)と `::` の間に挟んだ、
#   use の外のパス(`std/**/::fs::read` / `super::super/**/::policy::X`)/
#   `extern/**/crate` / `include/**/!(…)` / `#/**/[path = "…"]` と `#[path/**/= "…"]` / `pub/**/use` の再エクスポート
# - マクロの引数の中で、use の木の形をしていないのに `;` まで読める use の後ろの参照(`m!(use x as std::fs::File;)`)
# - 属性の中の文字列かコメントが `]` を含むときの、その後ろの `path =`
# - 空のファイルの場所に、許可表の行があるか(参照を持たないので、隠れる参照も無い)
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "folder-deps: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'folder-deps: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state folder-deps || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'folder-deps: %s\n' "$1" >&2
  exit 2
}

. "$here/root-directory.sh" || exit_unavailable "$here/root-directory.sh を読み込めません"
. "$here/cargo-metadata.sh" || exit_unavailable "$here/cargo-metadata.sh を読み込めません"
. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"
. "$here/rust-lexical.sh" || exit_unavailable "$here/rust-lexical.sh を読み込めません"

root="${1:-.}"

# 許可表。1 行 `<場所>|<参照してよい相手>`。場所は `crates/` からのパスで、完全一致で引く。相手は空白かタブで区切って
# 並べた `<crate>::<フォルダ>` / `<crate>::*`(その crate の下すべて)/ `std::<モジュール>`(`non_io_modules` に
# 無いモジュール)/ `std::*`(`std` の下すべて)/ `serde` / `*`(すべて)。空の列は何も許さない。I/O を許しうる相手
# (`std::` で始まる相手と `*`)は、I/O を持ってよい場所(`io-places.sh` の `io_places` と、
# `clippy-config-cases.sh` の `io_crates` のうち infrastructure 以外の crate)の行にだけ書く(`io-outside-driver-cases.sh` の
# C10 が照らす)。
allowed_dependencies="$(cat <<'allowed_dependencies'
domain/src/lib.rs|
domain/src/value_object|
domain/src/entity|domain::value_object
domain/src/policy|domain::value_object
domain/src/aggregate|domain::entity domain::value_object
domain/src/workflow|domain::policy domain::aggregate domain::entity domain::value_object
application/src/lib.rs|
application/src/dto|serde
application/src/port|application::dto
application/src/mapping|application::dto domain::*
application/src/usecase|application::port application::mapping application::dto application::error domain::*
application/src/error|application::dto
infrastructure/src/lib.rs|
infrastructure/src/driver|std::fs std::process std::os std::env std::net std::io
infrastructure/src/translation|application::dto
infrastructure/src/adapter|infrastructure::driver infrastructure::translation application::port application::dto
presentation/src/lib.rs|
presentation/src/controller|application::dto
presentation/src/view_model|
presentation/src/presenter|presentation::view_model application::dto application::error
presentation/src/view|presentation::view_model application::dto
tightrope/src/lib.rs|*
tightrope/src/main.rs|*
tightrope/src/composition|*
tightrope/src/sink|*
tightrope/src/exit_code|*
allowed_dependencies
)" || exit_unavailable '許可表 allowed_dependencies を読めません'

# I/O のモジュールと数えない `std` の直下のモジュール(許可リスト)。1 行 1 つ、`std::` の下の段の名前(識別子)だけを
# 書く。`std::` の直下の段がこの一覧に無いパスを I/O と数える(除く項目は `io_module_exceptions`)ので、std に後から
# 足されるモジュールと unstable のモジュールは誤検知の側に倒れる(空なら `std` の直下はすべて I/O)。並べたモジュールの
# 下の名前は照らさず clippy の一覧(infrastructure では `io-outside-driver.sh` が `crates/domain` の一覧で見る)に任せる
# ので、並べたモジュールの下にある I/O の項目のうち、その一覧に無いもの(既定のフックが環境変数 `RUST_BACKTRACE` を読んで
# 標準エラーへ書く `std::panic::panic_any`、stable でない項目と std に後から足される項目など)は見逃す。誤検知は、I/O を
# 伴わないモジュールをここへ足して直す(許可表の相手には書かない)。ただし `std` の直下のマクロを use で取り込む形
# (`use std::format;`)もここに無い名前として I/O と数えるので、マクロは足さず、呼び出しを `std::format!(…)`
# と書いて直す。識別子でない行があるか、許可表の相手の `std::<モジュール>` のモジュールがここにあれば検査できない。
non_io_modules="$(cat <<'non_io_modules'
alloc
any
arch
array
ascii
backtrace
borrow
boxed
cell
char
clone
cmp
collections
convert
default
error
f32
f64
ffi
fmt
future
hash
hint
i8
i16
i32
i64
i128
isize
iter
marker
mem
num
ops
option
panic
path
pin
prelude
primitive
ptr
range
rc
result
slice
str
string
sync
task
thread
time
u8
u16
u32
u64
u128
usize
vec
non_io_modules
)" || exit_unavailable 'I/O と数えないモジュールの表 non_io_modules を読めません'

# I/O のモジュールの下で I/O と数えない項目(許可リスト)。1 行 1 つ `std::<モジュール>::<項目>` の 3 段で書き、
# その項目とその下のパスを照らさない。一覧に無い項目(std に後から足されるものを含む)は I/O と数えるので、漏れは
# 誤検知の側に倒れる(空なら何も除かない)。`crates/domain/clippy.toml` の一覧の項目と重ねない(`folder-deps-cases.sh`
# が照らす)。3 段でない行と、2 段目が `non_io_modules` にある行があれば検査できない。3 段に限るのは、照らすときに
# `std::<モジュール>::<3 段目>` の形で引くので 3 段でない行は何も除かず、除いたつもりの行が効かないまま残るため
# (2 段の行を効かせるとモジュールを丸ごと除き、`non_io_modules` に行を足すのと同じになる)。`clippy-config-cases.sh` の
# T13 のプローブ(`io_free_std_items.rs`)は clippy が落とさないことを見る別の組で、この一覧とは照らし合わせない。
io_module_exceptions="$(cat <<'io_module_exceptions'
std::env::consts
std::io::Bytes
std::io::Chain
std::io::Cursor
std::io::Empty
std::io::Error
std::io::ErrorKind
std::io::IntoInnerError
std::io::IoSlice
std::io::IoSliceMut
std::io::Lines
std::io::Repeat
std::io::Result
std::io::SeekFrom
std::io::Sink
std::io::Split
std::io::Take
std::io::WriterPanicked
std::io::empty
std::io::repeat
std::io::sink
std::net::AddrParseError
std::net::IpAddr
std::net::Ipv4Addr
std::net::Ipv6Addr
std::net::SocketAddr
std::net::SocketAddrV4
std::net::SocketAddrV6
io_module_exceptions
)" || exit_unavailable 'I/O と数えない項目の表 io_module_exceptions を読めません'

heading='フォルダの依存が許可表にありません(許可表は harness/githooks/lib/folder-deps.sh の allowed_dependencies)'

# 見ない結合テストの置き場(`test-file-path.sh` の `crate_fixtures_pattern`)の中で、Cargo が結合テストとして拾うか
# `mod fixtures;` で取り込めるファイル。
fixtures_entry_pattern="${crate_fixtures_pattern}(main|mod)[.]rs\$"

# 参照を拾い、場所を決め、許可表と照らして、違反の行を 1 行 1 件で出す awk。ファイルごとに字句を溜め、
# 最後の行を読んだ後(`end_file`)にまとめて読む。許可表は環境変数 `FOLDER_DEPS_TABLE`、I/O と数えない
# モジュールと I/O の例外は改行区切りの `FOLDER_DEPS_NON_IO_MODULES` と `FOLDER_DEPS_IO_MODULE_EXCEPTIONS`、crate 名は
# 空白区切りの `FOLDER_DEPS_CRATES`、見ない置き場の中で出すファイルは `FOLDER_DEPS_FIXTURES_ENTRY`、rustc が空白とみなす字の式は
# `FOLDER_DEPS_WHITESPACE` で受け取る。見ない置き場は `test-file-path.sh` の `is_crate_fixtures_path`、識別子の字・キーワードの
# 一覧(`rust_keyword`)・生の識別子の読み方・属性の始まりの読み方(`opens_attribute`)・1 行目の BOM(`without_bom`)と shebang の
# 綴り(`has_shebang_spelling`)は `rust-lexical.sh` の `rust_lexical_awk` が持つ。`may_break_after[k]` は、字句の
# 列の k の字句が、切れ目になりうる字句(冒頭の「拾う参照」)か。
# `opening_paren[k]` は、字句の列の k の字句が `)` なら対になる `(` の位置で、対が無いか `)` でなければ 0。
# `record_opening_parens` が、`use` を読む前にファイルごとに書き直す。
# `path_segment_limit()` は、式・型の中のパスから読む段数と、use の葉のパスのうち照らす段数の上限で、`self` 1 つ・`super` `depth` + 1 個・
# 根の次の 2 段の和(`depth` + 4)。照らすのに要る段は先頭から `max(3, depth + 2)` 段(`std::<モジュール>::<項目>` の 3 段と、`self` と
# `depth` 個の `super` の後ろの 1 段)で、上限はそれ以上なので、上限より後ろの段は照らす結果を変えない(`serde` の段は除く)。
# `use_segment[i]` は、`parse_use` が読んでいる use の木の、いまの葉の i 段目の字句の位置で、`use_length` はその段の数、
# `use_first_serde` はそのうち最初の `serde` の段(無ければ 0)。`parse_use` が use ごとに書き直し、波括弧を開いても段を写さない。
# 同じ行は bash が `sort -u` でまとめる。
violations_awk='
function is_ident(t,   head) {
  if (t ~ /^r#/) return 1
  head = substr(t, 1, 1)
  if (head ~ /[0-9]/) return 0
  return is_ident_char(head)
}
function is_io_module(m) { return !(m in non_io_module) }
function is_io_module_exception(m, item) { return ("std::" m "::" item) in io_module_exception }
function is_serde(t) { return t == "serde" }
function is_path_root(t) {
  if (t == "std") return 1
  if (t in crate_names) return 1
  return is_relative_path_root(t)
}
function is_crate_root_name(name) { return name == "lib.rs" || name == "main.rs" }
function emit(t, ln) { ntok++; tok[ntok] = t; tline[ntok] = ln; may_break_after[ntok] = 0 }
function emit_word(t, ln, word_may_break_after) { emit(t, ln); may_break_after[ntok] = word_may_break_after }
function follows_quote_at(line, i) {
  if (substr(line, i - 2, 2) == "r#") i -= 2
  if (substr(line, i - 1, 1) == "\047") return 1
  while (i > 1 && substr(line, i - 1, 1) == "#") i--
  return substr(line, i - 1, 1) == "\""
}
function follows_exponent_sign() {
  if (tok[ntok] !~ /^[+-]$/) return 0
  return tok[ntok - 1] ~ /^[0-9][0-9_]*[eE]$/
}
function opens_dollar_crate(line, i) {
  if (substr(line, i, 6) != "$crate") return 0
  return !is_ident_char(substr(line, i + 6, 1))
}
function emit_word_at(line, i,   j, k, w, word_follows_quote, word_may_break_after, is_raw_ident) {
  j = ident_end(line, i)
  w = substr(line, i, j - i)
  word_follows_quote = follows_quote_at(line, i)
  word_may_break_after = word_follows_quote || follows_exponent_sign()
  is_raw_ident = opens_raw_ident(line, w, j) && !word_follows_quote
  if (!is_raw_ident) { emit_word(w, FNR, word_may_break_after); return j }
  k = ident_end(line, j + 1)
  emit(raw_ident_token(substr(line, j + 1, k - j - 1)), FNR)
  return k
}
function emit_token_at(line, i,   c) {
  c = substr(line, i, 1)
  if (is_ident_char(c)) return emit_word_at(line, i)
  if (opens_dollar_crate(line, i)) { emit("crate", FNR); return i + 6 }
  if (substr(line, i, 2) == "::") { emit("::", FNR); return i + 2 }
  if (c == " ") return i + 1
  emit(c, FNR)
  return i + 1
}
function with_plain_spaces(line) { gsub(whitespace_pattern, " ", line); return line }
function emit_tokens_of(line,   n, i) {
  line = with_plain_spaces(line)
  n = length(line)
  for (i = 1; i <= n; ) i = emit_token_at(line, i)
  if (index(line, "//")) may_break_after[ntok] = 1
}
function may_close_string_or_comment(line) {
  if (index(line, "\"")) return 1
  return index(line, "*/") > 0
}
function begin_file() {
  ntok = 0
  path = "crates/" relative_path_of(FILENAME)
  skipping = is_crate_fixtures_path(path)
  if (path ~ fixtures_entry_pattern) print path ": 読めない参照の形(tests/fixtures の main.rs か mod.rs)"
}
FNR == 1 { if (current != "") end_file(); current = FILENAME; begin_file() }
skipping { next }
FNR == 1 { $0 = without_bom($0) }
{ is_shebang = FNR == 1 && has_shebang_spelling(with_plain_spaces($0)) }
is_shebang { report_unreadable(FNR, "shebang"); next }
/^[ \t]*\/\// { if (may_close_string_or_comment($0)) may_break_after[ntok] = 1; next }
{ emit_tokens_of($0) }
END { if (current != "") end_file() }
function join(a, b) { if (a == "") return b; if (b == "") return a; return a "::" b }
function report(ln, msg) { print path ":" ln ": " msg }
function report_unreadable(ln, form) { report(ln, "読めない参照の形(" form ")") }
function locate(   rel, parts, np, first, names_crate_root) {
  rel = path; sub(/^crates\//, "", rel)
  np = split(rel, parts, "/")
  crate = parts[1]; kind = "other"; own = ""; depth = 0
  if (np == 1) { location = rel; return }
  if (!(crate in crate_names)) { location = crate "/" parts[2]; return }
  if (parts[2] == "tests") { location = crate "/tests"; kind = "integration"; return }
  if (parts[2] != "src") { location = crate "/" parts[2]; return }
  kind = "src"
  first = parts[3]
  names_crate_root = (np == 3 && is_crate_root_name(first))
  if (names_crate_root) { location = crate "/src/" first; return }
  sub(/\.rs$/, "", first)
  location = crate "/src/" first; own = crate "::" first
  depth = np - 2
  if (parts[np] == "mod.rs") depth--
}
function allowed_targets_of(loc,   r, prefix, union, name, found) {
  if (loc in table) return table[loc]
  if (kind != "integration") return "-"
  prefix = crate "/src/"
  union = ""; found = 0
  for (r in table) {
    if (index(r, prefix) != 1) continue
    found = 1
    union = union " " table[r]
    name = substr(r, length(prefix) + 1)
    if (is_crate_root_name(name)) continue
    union = union " " crate "::" name
  }
  if (!found) return "-"
  return union
}
function row_label(loc) {
  if (loc in table) return "許可表の行 " loc "|" table[loc]
  return "許可表の " crate "/src の行の和集合"
}
function pattern_allows(p, ref) {
  if (p == "*") return 1
  if (p == ref) return 1
  if (p !~ /::\*$/) return 0
  return index(ref, substr(p, 1, length(p) - 1)) == 1
}
function allows(allowed, ref,   pats, np, q) {
  np = split(allowed, pats, " ")
  for (q = 1; q <= np; q++) if (pattern_allows(pats[q], ref)) return 1
  return 0
}
function check(ref, ln) {
  if (ref == own) return
  if (allowed == "-") return
  if (allows(allowed, ref)) return
  report(ln, ref "(" row_label(location) ")")
}
function root_end_of(s, ns,   idx, ups) {
  if (s[1] == "std") { path_root = "std"; return 2 }
  if (s[1] in crate_names) { path_root = s[1]; return 2 }
  if (!is_relative_path_root(s[1])) return 0
  if (kind == "integration") return 0
  path_root = crate
  if (s[1] == "crate") return 2
  idx = 1
  if (s[1] == "self") idx = 2
  ups = 0
  for (; idx <= ns; idx++) { if (s[idx] != "super") break; ups++ }
  if (depth - ups >= 1) return 0
  if (depth - ups < 0) return -1
  return idx
}
function report_path_violations(p, in_use, is_pub, ln,   s, ns, at) {
  ns = split(p, s, "::")
  at = root_end_of(s, ns)
  if (at == 0) return
  if (at < 0) { report_unreadable(ln, "根より上の super"); return }
  if (at > ns) { if (in_use) report_unreadable(ln, "根の別名"); return }
  if (s[at] == "*") { report_unreadable(ln, "根の glob"); return }
  if (path_root != "std") { check(path_root "::" s[at], ln); return }
  if (!is_io_module(s[at])) return
  if (is_io_module_exception(s[at], s[at + 1])) return
  check("std::" s[at], ln)
  if (is_pub) report_unreadable(ln, reexport_form)
}
function push_use_segment(k,   is_first_serde) {
  use_length++
  use_segment[use_length] = k
  is_first_serde = (use_first_serde == 0 && is_serde(tok[k]))
  if (is_first_serde) use_first_serde = use_length
}
function truncate_use_path(n) {
  use_length = n
  if (use_first_serde > n) use_first_serde = 0
}
function use_path_head_of(n,   p, i) {
  if (n > path_segment_limit()) n = path_segment_limit()
  p = ""
  for (i = 1; i <= n; i++) p = join(p, tok[use_segment[i]])
  return p
}
function report_use_path(n, is_pub, ln,   reexports_serde) {
  reexports_serde = (is_pub && use_first_serde > 0)
  if (reexports_serde) report_unreadable(ln, reexport_form)
  report_path_violations(use_path_head_of(n), 1, is_pub, ln)
}
function is_self_leaf(prefix_length,   is_single) {
  is_single = (use_length == prefix_length + 1)
  return is_single && tok[use_segment[use_length]] == "self"
}
function parse_use(k, is_pub,   after_use, sp, prefix_length_at, leaf_line, t, closes_self, breaks_inside_tree) {
  after_use = k; sp = 1; prefix_length_at[1] = 0; use_length = 0; use_first_serde = 0
  for (; k <= ntok; k++) {
    t = tok[k]
    breaks_inside_tree = (k > after_use && may_break_after[k - 1])
    if (breaks_inside_tree) break
    if (tok[k - 1] == "as") { if (is_ident(t)) continue; break }
    if (t == ";") { if (use_length > prefix_length_at[sp]) report_use_path(use_length, is_pub, leaf_line); return k }
    if (t == "::") { if (use_length == prefix_length_at[sp]) leaf_line = tline[k]; continue }
    if (t == "{") { sp++; prefix_length_at[sp] = use_length; continue }
    if (t == "," || t == "}") {
      closes_self = (is_self_leaf(prefix_length_at[sp]) && prefix_length_at[sp] > 0)
      if (closes_self) report_use_path(prefix_length_at[sp], is_pub, leaf_line)
      else if (use_length > prefix_length_at[sp]) report_use_path(use_length, is_pub, leaf_line)
      if (t == ",") { truncate_use_path(prefix_length_at[sp]); continue }
      sp--
      if (sp < 1) break
      truncate_use_path(prefix_length_at[sp])
      continue
    }
    if (t == "as") continue
    if (t == "*") { if (use_length == prefix_length_at[sp]) leaf_line = tline[k]; push_use_segment(k); continue }
    if (is_ident(t)) { if (use_length == prefix_length_at[sp]) leaf_line = tline[k]; push_use_segment(k); continue }
    break
  }
  report_unreadable(tline[k], "use の木")
  return k - 1
}
function record_opening_parens(   k, unclosed, unclosed_count) {
  unclosed_count = 0
  for (k = 1; k <= ntok; k++) {
    opening_paren[k] = 0
    if (tok[k] == "(") { unclosed_count++; unclosed[unclosed_count] = k; continue }
    if (tok[k] != ")") continue
    if (unclosed_count == 0) continue
    opening_paren[k] = unclosed[unclosed_count]
    unclosed_count--
  }
}
function is_pub_before(k,   open) {
  if (k <= 1) return 0
  if (tok[k - 1] == "pub") return 1
  if (tok[k - 1] != ")") return 0
  open = opening_paren[k - 1]
  if (open <= 1) return 0
  return tok[open - 1] == "pub"
}
function sets_path(k) { if (tok[k] != "path") return 0; return tok[k + 1] == "=" }
function report_attribute_paths(   k, inside, bracket_depth) {
  inside = 0
  for (k = 1; k <= ntok; k++) {
    if (opens_attribute(k)) { inside = 1; bracket_depth = 0; continue }
    if (!inside) continue
    if (tok[k] == "[") bracket_depth++
    if (tok[k] == "]") { bracket_depth--; inside = (bracket_depth > 0) }
    if (sets_path(k)) report_unreadable(tline[k], "#[path]")
  }
}
function is_extern_crate(k) { if (tok[k] != "extern") return 0; return tok[k + 1] == "crate" }
function is_include_macro(k) { if (tok[k] != "include") return 0; return tok[k + 1] == "!" }
function opens_use_declaration(k) { if (tok[k] != "use") return 0; return tok[k + 1] != "<" }
function is_path_continuation(k,   before) {
  if (k <= 2) return 0
  if (tok[k - 1] != "::") return 0
  before = tok[k - 2]
  if (!is_ident(before)) return 0
  if (before in rust_keyword) return 0
  if (may_break_after[k - 1]) return 0
  return !may_break_after[k - 2]
}
function starts_path(k) { if (!is_path_root(tok[k])) return 0; return tok[k + 1] == "::" }
function continues_path(k,   segment) {
  if (tok[k + 1] != "::") return 0
  segment = tok[k + 2]
  if (segment == "*") return 1
  return is_ident(segment)
}
function opens_macro_arguments(t) { return t == "(" || t == "[" || t == "{" }
function invokes_std_root_macro(p, k) {
  if (p !~ /^std::[^:]+$/) return 0
  if (tok[k + 1] != "!") return 0
  return opens_macro_arguments(tok[k + 2])
}
function path_segment_limit() { return 1 + (depth + 1) + 2 }
function report_expression_path(k,   p, ln, cut, segments, limit) {
  p = tok[k]; ln = tline[k]; limit = path_segment_limit()
  for (segments = 1; segments < limit && continues_path(k); segments++) {
    if (tok[k] in rust_keyword) break
    p = p "::" tok[k + 2]
    k += 2
  }
  if (invokes_std_root_macro(p, k)) return
  cut = (tok[k + 1] == "::" && tok[k + 2] != "<" && !continues_path(k))
  if (cut) report_unreadable(ln, ":: の後ろが識別子でないパス")
  report_path_violations(p, 0, 0, ln)
}
function report_violations_at(k,   use_end) {
  if (is_extern_crate(k)) { report_unreadable(tline[k], "extern crate"); return k }
  if (is_include_macro(k)) { report_unreadable(tline[k], "include!"); return k }
  if (opens_use_declaration(k)) {
    use_end = parse_use(k + 1, is_pub_before(k))
    if (may_break_after[k]) return k
    return use_end
  }
  if (is_path_continuation(k)) return k
  if (starts_path(k)) report_expression_path(k)
  return k
}
function end_file(   k) {
  if (skipping) return
  tline[ntok + 1] = tline[ntok]; tok[ntok + 1] = ""; tok[ntok + 2] = ""; tok[ntok + 3] = ""
  locate()
  allowed = allowed_targets_of(location)
  if (allowed == "-") print location ": 許可表に行が無い場所"
  for (k = 1; k <= ntok; k++) if (is_serde(tok[k])) check("serde", tline[k])
  report_attribute_paths()
  record_opening_parens()
  for (k = 1; k <= ntok; k++) k = report_violations_at(k)
}
BEGIN {
  whitespace_pattern = ENVIRON["FOLDER_DEPS_WHITESPACE"]
  nrows = split(ENVIRON["FOLDER_DEPS_TABLE"], rows, "\n")
  for (r = 1; r <= nrows; r++) {
    if (rows[r] == "") continue
    bar = index(rows[r], "|")
    table[substr(rows[r], 1, bar - 1)] = substr(rows[r], bar + 1)
  }
  nc = split(ENVIRON["FOLDER_DEPS_CRATES"], names, " ")
  for (r = 1; r <= nc; r++) crate_names[names[r]] = 1
  fixtures_entry_pattern = ENVIRON["FOLDER_DEPS_FIXTURES_ENTRY"]
  reexport_form = "I/O か serde の再エクスポート"
  nm = split(ENVIRON["FOLDER_DEPS_NON_IO_MODULES"], modules, "\n")
  for (r = 1; r <= nm; r++) if (modules[r] != "") non_io_module[modules[r]] = 1
  ne = split(ENVIRON["FOLDER_DEPS_IO_MODULE_EXCEPTIONS"], exceptions, "\n")
  for (r = 1; r <= ne; r++) if (exceptions[r] != "") io_module_exception[exceptions[r]] = 1
}
'

# cargo metadata の出力から、workspace のメンバーごとに 1 行を出す jq のフィルタ。行は、参照に出る crate 名と crate の本体の
# 場所をディレクトリ名から決められれば `member<TAB><crate のディレクトリ名>`、決められなければ `unavailable<TAB><理由>`。
# `default_source` は、`targets` の 1 つから、本体の決まった場所(`place`。crate のディレクトリからの、`.rs` を除いたパスの正規表現)と、
# 理由に出す書き方(`spelling`)を引く。`kind` の 1 つ目が一覧に無いもの(`lib`・`proc-macro` など)は、ライブラリとして読む。
member_lines_filter='
  def default_source: {
    "bin": {spelling: "[bin] に path =", place: "src/(main|bin/[^/]+(/main)?)"},
    "test": {spelling: "[test] に path =", place: "tests/[^/]+(/main)?"},
    "example": {spelling: "[example] に path =", place: "examples/[^/]+(/main)?"},
    "bench": {spelling: "[bench] に path =", place: "benches/[^/]+(/main)?"},
    "custom-build": {spelling: "[package] に build =", place: "build"}
  }[.kind[0]] // {spelling: "[lib] に path =", place: "src/lib", is_library: true};
  "\(.workspace_root)/crates/" as $crates
  | workspace_member_packages[]
  | .manifest_path as $manifest
  | ($manifest | rtrimstr("Cargo.toml")) as $crate_path_prefix
  | ($crate_path_prefix | ltrimstr($crates) | rtrimstr("/")) as $crate_dir
  | first(
      (select($crate_dir | contains("/")) | "\($manifest) は \($crates) の直下の crate ではありません"),
      (select(.name != $crate_dir) | "\($manifest) の [package] の name(\(.name))がディレクトリ名(\($crate_dir))と違います"),
      (.targets[] | select(default_source.is_library) | select(.name != $crate_dir)
        | "\($manifest) の [lib] の name(\(.name))がディレクトリ名(\($crate_dir))と違います"),
      (.targets[] | default_source as $default_source
        | select(.src_path | ltrimstr($crate_path_prefix) | test("\\A\($default_source.place)\\.rs\\z") | not)
        | "\($manifest) の \($default_source.spelling) があります(\(.src_path) は crate の本体の決まった場所ではありません)"),
      (.dependencies[] | select(.rename != null) | "\($manifest) に依存の別名(package =)があります(\(.rename))"),
      null
    ) as $reason
  | (if $reason == null then ["member", $crate_dir] else ["unavailable", $reason] end)
  | @tsv
'

# Rust の識別子(ASCII だけ。`non_io_modules` の行と `io_module_exceptions` の段)の、アンカーを付けない正規表現。
identifier_fragment='[A-Za-z_][A-Za-z0-9_]*'
# `non_io_modules` の 1 行。
identifier_pattern="^${identifier_fragment}\$"
# `io_module_exceptions` の 1 行。1 つ目の組がモジュール。
io_module_exception_pattern="^std::(${identifier_fragment})::${identifier_fragment}\$"
# 許可表の相手の `std::<モジュール>`。1 つ目の組がモジュール。
std_partner_pattern="^std::(${identifier_fragment})\$"
# `non_io_modules` の行を改行で挟んだもの(`exit_if_non_io_module` が引く)。
non_io_modules_lines=$'\n'"$non_io_modules"$'\n'

# モジュールが `non_io_modules` にあれば、検査できないとして終える。
#
# $1 モジュール
# $2 検査できない理由の文の主語(`io_module_exceptions の行(<行>)` / `allowed_dependencies の相手(<相手>)`)
exit_if_non_io_module() {
  case "$non_io_modules_lines" in
    *$'\n'"$1"$'\n'*) exit_unavailable "$2のモジュールが non_io_modules にあります" ;;
  esac
  return 0
}

# `non_io_modules` が識別子でない行を持つか、`io_module_exceptions` が 3 段でないかモジュールが `non_io_modules` に
# ある行を持つか、空でないどちらかの一覧から行を 1 つも読めなければ、検査できないとして終える。
exit_if_io_module_lists_unreadable() {
  local module item read_module=no read_item=no
  if [ -n "$non_io_modules" ]; then
    while IFS= read -r module; do
      read_module=yes
      [[ "$module" =~ $identifier_pattern ]] ||
        exit_unavailable "non_io_modules の行($module)が std の下の段の名前ではありません"
    done <<<"$non_io_modules"
    [ "$read_module" = yes ] || exit_unavailable 'non_io_modules から I/O と数えないモジュールを 1 つも読めません'
  fi
  [ -n "$io_module_exceptions" ] || return 0
  while IFS= read -r item; do
    read_item=yes
    [[ "$item" =~ $io_module_exception_pattern ]] ||
      exit_unavailable "io_module_exceptions の行($item)が std::<モジュール>::<項目> の 3 段ではありません"
    exit_if_non_io_module "${BASH_REMATCH[1]}" "io_module_exceptions の行($item)"
  done <<<"$io_module_exceptions"
  [ "$read_item" = yes ] || exit_unavailable 'io_module_exceptions から除く項目を 1 つも読めません'
  return 0
}

# 許可表の相手の `std::<モジュール>` のモジュールが `non_io_modules` にあるか、許可表から行を 1 つも読めなければ(空の
# 許可表は空の 1 行として読む)、検査できないとして終える。相手は既定の
# IFS(空白・タブ・改行)で分ける(`violations_awk` の `allows` が相手を分ける `split(…, " ")` と同じ区切り)。
exit_if_table_allows_non_io_module() {
  local row partners i read_row=no
  while IFS= read -r row; do
    read_row=yes
    read -r -a partners <<<"${row#*|}" || exit_unavailable "allowed_dependencies の行($row)の相手を読めません"
    for ((i = 0; i < ${#partners[@]}; i++)); do
      [[ "${partners[i]}" =~ $std_partner_pattern ]] || continue
      exit_if_non_io_module "${BASH_REMATCH[1]}" "allowed_dependencies の相手(${partners[i]})"
    done
  done <<<"$allowed_dependencies"
  [ "$read_row" = yes ] || exit_unavailable 'allowed_dependencies から許可表の行を 1 つも読めません'
  return 0
}

exit_if_io_module_lists_unreadable
exit_if_table_allows_non_io_module

[ -d "$root/crates" ] || exit_unavailable "$root/crates はディレクトリではありません"

# 参照に出る crate 名とみなす、`crates/` の下のディレクトリ名(1 要素 1 つ)。空白・改行・glob の文字を含む名前も綴りのまま持つ。
crate_dirs=()
for manifest in "$root"/crates/*/Cargo.toml; do
  [ -f "$manifest" ] || continue
  crate_dir="${manifest%/Cargo.toml}"
  crate_dir="${crate_dir##*/}"
  case "$crate_dir" in
    *-*) exit_unavailable "$root/crates/$crate_dir の名前に - があります(参照に出る crate 名は _ になる)" ;;
  esac
  crate_dirs+=("$crate_dir")
done
[ "${#crate_dirs[@]}" -gt 0 ] || exit_unavailable "$root/crates/*/Cargo.toml が 1 つもありません"

metadata="$(cargo_metadata_of "$root" folder-deps)" || exit 2
member_lines="$(workspace_member_lines_of "$root" folder-deps "$member_lines_filter" <<<"$metadata")" || exit 2

# workspace のメンバーの crate のディレクトリ名(ディレクトリ名に入らない `/` で区切り、前後にも `/` を置く)。
member_names='/'
read_member=no
while IFS=$'\t' read -r line_kind crate_dir_or_reason; do
  read_member=yes
  [ "$line_kind" = member ] || exit_unavailable "$crate_dir_or_reason"
  member_names="$member_names$crate_dir_or_reason/"
done <<<"$member_lines"
[ "$read_member" = yes ] || exit_unavailable "$root/Cargo.toml の cargo metadata から作ったメンバーの行を 1 つも読めません"
for crate_dir in "${crate_dirs[@]}"; do
  case "$member_names" in
    *"/$crate_dir/"*) ;;
    *) exit_unavailable "$root/crates/$crate_dir/Cargo.toml が workspace のメンバーではありません" ;;
  esac
done

# `find -type f` はシンボリックリンクを辿らないので、リンクは読めない参照の形として別に出す。
symlinks="$(with_root_as_cwd "$root" find crates -type l)"
symlink_status=$?
[ "$symlink_status" -eq 0 ] ||
  exit_unavailable "$root/crates のシンボリックリンクの走査に失敗しました(終了コード $symlink_status)"

violations="$(FOLDER_DEPS_TABLE="$allowed_dependencies" FOLDER_DEPS_CRATES="${crate_dirs[*]}" \
  FOLDER_DEPS_NON_IO_MODULES="$non_io_modules" FOLDER_DEPS_IO_MODULE_EXCEPTIONS="$io_module_exceptions" \
  FOLDER_DEPS_FIXTURES_ENTRY="$fixtures_entry_pattern" FOLDER_DEPS_WHITESPACE="$rustc_whitespace_pattern" LC_ALL=C \
  awk_rs_files_under "$root/crates" "$test_file_path_awk$rust_lexical_awk$violations_awk")"
scan_status=$?
[ "$scan_status" -eq 0 ] || exit_unavailable "$root/crates の走査に失敗しました(終了コード $scan_status)"

symlink_violations="$(
  {
    printf '%s\n' "$symlinks" | grep -Ev -e '^$' -e "$crate_fixtures_pattern"
    printf '%s\n' "$symlinks" | grep -E -e "$fixtures_entry_pattern"
  } | sed 's/$/: 読めない参照の形(シンボリックリンク)/'
)"

found="$(printf '%s\n%s\n' "$violations" "$symlink_violations" | grep -v '^$' | LC_ALL=C sort -u)"
if [ -z "$found" ]; then
  exit 0
fi

echo "$heading"
printf '%s\n' "$found"
exit 1
