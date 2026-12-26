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
#     許可表の綴りの最初の段の名前を、許可表の結ぶものと違うパスへ結んだ use の行。結ぶものが `prelude`・`driver` の
#     行は、どのパスへ結んでも一致しない(下の許可表の「結ぶもの」)
#   <ファイル>:<行>: 許可表の名前を定義した項目 <名前>
#     許可表の綴りの最初の段の名前を定義した項目(結ぶものが `driver` の名前を除く)の行
#   <ファイル>:<行>: 型引数 <名前>
#     照らす項目が宣言した、ライフタイムでない型引数・const 引数
#   <ファイル>:<行>: cfg(test) の無い、テストのパスに当たる mod
#   <ファイル>:<行>: 読めない形(<形>)
#     形は 項目の位置のマクロ / 型の位置のマクロ / 項目でない字句 <字句> / 項目の並びの外の impl / 閉じない < /
#     閉じない括弧 / 余分な閉じ括弧 / 閉じない文字列かコメント / 文字 / shebang / 終わらない項目 / 名前の無い const 引数 /
#     名前の無い型引数
#     閉じない括弧・余分な閉じ括弧・閉じない文字列かコメント・文字・shebang をどの行に出すかは `rust-tokens.sh` の冒頭の
#     `rust_tokens_awk` と `rust_token_check_awk`。項目の位置の閉じ括弧は、項目でない字句として重ねて出さない
#     項目でない字句 <字句>(<字句> が空でないもの)を出した後は、その次の字句から次の項目として読む。<字句> の前の属性・
#     可視性・修飾子は、次の項目に付かない(`pub x fn f() -> File {}` は x の 1 行)。<字句> が開き括弧(`(`・`[`・`{`)なら、
#     対の閉じ括弧(`rust-tokens.sh` の冒頭の `pair_brackets` の読み方。閉じない括弧なら字句の列の終わり)までの中を項目として
#     読まず、閉じ括弧の次の字句から読む(`(` の次の行に `pub fn x() -> File {}`、その次の行に `)` を置いたものは `(` の 1 行、
#     `extern b"C" { pub fn x() -> File; }` は extern・BSTR・`{` の 3 行)。読まない中の `impl` は、下の「項目の並びの外の
#     impl」の、項目の並びとして読む波括弧でない波括弧(<字句> の `{` を含む)に囲まれていればその読めない形で出し、囲まれて
#     いなければ出さない(`{ impl X {} }` は `{` と項目の並びの外の impl の 2 行、`( impl X {} )`・`mod m { ( impl X {} ) }` は
#     `(` の 1 行)
#     閉じない < は、下の「照らす範囲」の終わりを探す走査と、impl の trait のパスの後ろの `<…>` を探す走査で括弧の外に
#     出会った、対の `>` が無い `<` のうち、ファイルで最初のものの行に 1 回だけ出す
#     名前の無い const 引数・名前の無い型引数は、下の「型引数」の名前の位置の字句の読み方のとおりに出す
#     属性は `#[` か `#![` で始まるものだけを飛ばし、後ろが `[` でない `#`(1 行目の shebang でない `#!x` を含む)は項目でない
#     字句と読む。外側の doc コメント(綴りの決まりは `rust-tokens.sh` の冒頭の読み方)は字句でなく、外側の属性と同じく後ろの
#     項目に付くものと読む。内側の doc コメント(綴りの決まりは同じ読み方)も字句でなく、内側の属性と同じに読む
#     項目の並び(下の「照らす範囲」の冒頭)の先頭から内側の属性と内側の doc コメントだけが
#     並ぶ区間(最初の外側の属性・外側の doc コメント・項目で終わる)より後ろの内側の属性・内側の doc コメントは、属性・
#     可視性・修飾子を飛ばした後ろで項目の並びが終わらなければ、項目でない字句の <字句> を空にして出す。同じ位置の外側の
#     doc コメントより後ろの内側の doc コメントは、区間より後ろと読む。項目ごとに、その前の最初のもの 1 つの行に出し、行は
#     内側の属性なら `#` の行、内側の doc コメントならその始まりの行(同じ位置で外側の doc コメントを挟まずに続くものが
#     2 つ以上あれば、そのうち最後のもの)。たとえば、
#     `#[a]`・`/// d`・`fn f() {}` のどれかの次の行に `#![b]` か `//! e`、その次の行に `fn g() {}` を置いたもの・1 行の
#     `/** a */ /*! b */ fn g() {}` は出し、`#![a]` の次の行に `//! d`、その次の行に `#[b]`、その次の行に `fn f() {}` を
#     置いたもの・`//! d` の次の行に `/// a`、その次の行に `fn f() {}` を置いたものは出さない
#     属性を飛ばした後ろの最初の字句の次から項目のキーワードの位置まで(`pub(…)` の括弧の中を含む)の外側の doc コメントと
#     内側の doc コメントも、属性・可視性・修飾子を飛ばした後ろで項目の並びが終わらなければ、項目でない字句の <字句> を空に
#     して出す。上の区間より後ろの内側の属性・内側の doc コメントと合わせて、項目ごとに最初のもの 1 つの行に出し、行は
#     その位置の doc コメントのうち読んだ順で最初のものの始まりの行(同じ位置で外側か内側かの同じ種類が続けば、そのうち最後の
#     もの。`pub /// a`・`/// b`・`//! c` を 1 行ずつ置いた次の行に `fn f() {}` を置いたものは `/// b` の行、`pub //! a`・`/// b`・
#     `//! c` なら `//! a` の行)。たとえば、`pub /// d`・`unsafe //! d` の次の行に `fn f() {}`、
#     `pub(in /// d` の次の行に `crate) fn f() {}` を置いたものは出し、`#[a]` の次の行に `/// d`、その次の行に `pub fn f() {}` を
#     置いたものは出さない
#     属性・可視性・修飾子を飛ばした後ろで項目の並びが終わる(ファイルなら字句の列が終わる、ほかの項目の並びなら本体の
#     閉じ括弧に着く。下の終わらない項目の「項目の並びが終わる」も同じ)か、項目の後ろか並びの
#     始まりの直後に外側の doc コメントを置いたまま項目の並びが終わるか、項目の後ろに内側の doc コメントを置いたまま項目の
#     並びが終わると、項目でない字句の <字句> を空にして出す。行は、上の項目ごとに最初のもの 1 つの行に出す 2 つの段落の
#     項目のキーワードの位置を並びの終わりの位置と読み替えて、そこで場違いなもの(区間より後ろの内側の属性・内側の doc コメントと、
#     属性を飛ばした後ろの最初の字句の次から並びの終わりの位置までの doc コメント。属性の前と属性の後ろの外側の doc コメントは
#     場違いに数えない)があれば、最初の場違いなまとまりの、それらの段落と同じ決まりの行。無ければ並びの最後のものの行で、
#     並びの終わりの直前に外側の doc コメントがあればその始まりの行(2 つ以上あれば最後のもの)、無ければ並びの最後の字句の行。
#     たとえば、`fn f() {}` の次の行に `//! d`、その次の行に `/// a` か `#[a]` を置いて終わるファイルは `//! d` の行、`/// a` と
#     `//! d` の順なら `//! d` の行、`#[a]` と `#[b]` の順なら `#[b]` の行、`/// a` だけなら `/// a` の行。ただし
#     属性・可視性・修飾子を飛ばした後ろで終わり、飛ばしたものが並びの先頭から並ぶ内側の属性(`#![…]`。閉じないものは数えない)
#     だけで、どの属性の前にも並びの終わりの直前にも外側の doc コメントが無ければ出さない(`#![a]` だけのファイル・
#     `mod m { #![a] }`・内側の doc コメントの後ろの `#![a]` だけのファイルは出さず、`fn f() {} #![a]`・`mod m { #![a] #[b] }`・
#     外側の doc コメントの前か後ろに `#![a]` だけを置いたファイルは出す)。並びの始まりの直後の内側の doc コメントだけで
#     項目の並びが終わるときも出さない(`mod m {` の次の行に `//! d`、その次の行に `}` を置いたもの)
#     項目の並び(下の「照らす範囲」の冒頭)の外と項目の見出しの中(属性・可視性・修飾子を飛ばした後ろの項目のキーワードより
#     後ろ)の内側の属性・内側の doc コメントも、項目でない字句の <字句> を空にして出す。行は内側の属性なら `#` の行、内側の doc
#     コメントならその始まりの行(同じ位置に外側の doc コメントを挟まずに続くものが 2 つ以上あれば最後のもの)で、同じ位置に
#     両方あれば内側の doc コメントの行(下の決まりで内側の doc コメントと内側の属性の間に外側の doc コメントを挟むときは、両方の行)。
#     項目の並びの終わりの位置のもの(上の項目の並びの終わりの決まり)と、属性・可視性・修飾子を飛ばす前の位置から項目のキーワードの
#     位置までのもの(`pub(…)` の括弧の中を含む。上の、項目ごとに最初のもの 1 つの行に出す 2 つの段落)は、ここでは出さない。項目の並びでもフィールドの並び(項目として
#     読む struct / union / enum の本体の `{` と、項目として読む enum の本体の直下で直前が識別子かキーワードの `{`)でもない `{` の
#     先頭から内側の属性と内側の doc コメントだけが並ぶ区間(最初の外側の属性か、属性でない字句で終わる。同じ位置の外側の doc
#     コメントより後ろのものは区間より後ろと読む)のものは出さない。この区間は rustc が受け付ける fn の本体・文の位置のブロック・
#     loop・match の本体・文の位置の async / const / unsafe のブロック・fn の中の fn と mod の本体の先頭のほか、if と else の本体・
#     struct の式・closure の本体・式の位置の async / const / unsafe のブロック・match のアームのブロック・fn の本体の中の(項目として
#     読まない)struct / union のフィールドの並びと enum のバリアントの並び・use の `{` の先頭(rustc が受け付けない形)にも当たる。
#     `(`・`[` の中と、項目として読む struct / union / enum のフィールドの並びには区間を置かない。マクロの呼び出しの括弧(`rust-tokens.sh` の `opens_macro_call` に当たる
#     もの)と、`macro_rules` `!` 名前の直後の括弧の中は読まない。間に外側の属性・外側の doc コメント・属性でない字句を挟まずに
#     続く内側の属性・内側の doc コメントの並び 1 つにつき 1 件だけ出す(外側の属性か外側の doc コメントを挟めば 2 つの並び)。
#     行は並びの最初のものの、上の行の決まりの行(並びが内側の doc コメントで始まれば、同じ位置でそれに外側の doc コメントを
#     挟まずに続く内側の doc コメントのうち最後のものの始まりの行)。同じ位置の doc コメントは読んだ順に並べ、その位置の内側の
#     属性より前と読み、外側の doc コメントで並びを切る(`fn f() {` の次の行に `let _x = 1;`、その次の行に `//! i`、その次の行に `/// o`、その次の行に `//! j`、その次の行に
#     `#![a]`、その次の行に `}` を置いたものは、`//! i` を前の並び、`//! j` と `#![a]` を後ろの並びと読み、`//! i` の行と
#     `//! j` の行に出す)。
#     たとえば、`pub struct S {` の次の行に `//! d`、その次の行に `a: u8,`、その次の行に `}` を置いたもの・`fn f() #![a] {}`・
#     `fn f() {` の次の行に `let _x = 1;`、その次の行に `#![a]`、その次の行に `#![b]`、その次の行に `}` を置いたもの(`#![a]` の
#     1 行)・`fn f() {` の次の行に `let _x = 1;`、その次の行に `//! d`、その次の行に `/// a`、その次の行に `#![a]`、その次の行に
#     `}` を置いたもの(`//! d` の行と `#![a]` の行)は出し、`fn f() {` の次の行に `#![a]`、その次の行に `//! d`、その次の行に
#     `}` を置いたもの・fn の本体の中の `m!(a,` の次の行に `//! d`、その次の行に `);` を置いたものは出さない
#     終わらない項目は、項目(`extern crate` を含む)の終わり(本体の閉じか `;`)が無いまま項目の並びが終わると、属性・
#     可視性・修飾子を飛ばした後ろの項目のキーワードの行(`pub` と `struct` と `S` を 1 行ずつ置いたなら `struct` の行)に
#     出す。項目の終わりの字句は、その項目を囲む並びの終わりより先では探さない。
#     ファイルは字句分け・括弧の対・項目の順に読み、終わらない項目は項目を並びの終わり(閉じ括弧か字句の列の終わり)まで読んだ
#     ところで調べる。そこまでにそのファイルで読めない形を 1 つでも出していれば出さない(字句分けと括弧の対で後ろの行に出した
#     ものも数える)。そこより後ろで出す読めない形(後ろの項目の項目でない字句、項目を読み終えた後に出す項目の並びの外の impl と、
#     上の項目の並びの外と項目の見出しの中の内側の属性・内側の doc コメントなど)は縛らず重ねて出すので、どの終わらない項目を
#     出すかは読む順に依存する(同じファイルの 2 つ目の並びの終わらない項目は、1 つ目を出していれば出さない)
# 検査できないときは、理由を `driver-public-api: <理由>` で標準エラーへ出して exit 2。理由は次のとおり。
#   隣の `root-directory.sh` / `test-file-path.sh` / `io-places.sh` / `listed-place.sh` / `rust-lexical.sh` / `rust-tokens.sh` を読み込めない /
#   根を 2 つ以上受け取った / 根が空 / 根に移れない / `io_places` の行が根の下に無い(`/` で終わる行はディレクトリ、それ以外は
#   ファイルとして探す) / `io_places` から照らす場所を 1 つも読めない(空のとき) /
#   `exposable_spellings` の行が `<綴り> <結ぶもの>` の形でない / `exposable_spellings` の同じ最初の段に違う結ぶものが 2 つある /
#   `exposable_spellings` の読み終えた行を読めず、同じ最初の段に違う結ぶものがあるかを確かめられない(here-string を一時ファイルに
#   書けないときなど) / `exposable_spellings` から出してよい型を 1 つも読めない(空のときや、here-string を一時ファイルに書けないとき) /
#   走査(find・xargs・awk)か sort に失敗した /
#   既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)
#
# 照らすファイル: `<根>/crates` の下の `.rs` のうち、根からのパスが `io_places` に当たり、`test-file-path.sh` の
# `is_test_file_path` に当たらないもの。
#
# 照らす範囲
# この doc の項目の並びは、ファイルと、項目の並びに項目として読む inline の mod・impl・trait・extern のブロックの本体を指す(前の項目
# の本体やフィールドとして読む `{` は数えない。その形は、下の対の `>` が無い `<` の項と、下の「見ない形」の本体を持たない項目の項が
# 書く)。項目は、項目の並びにじかに並ぶもの(ファイルでは括弧の外、ほかの項目の並びでは本体の括弧が直に囲むもの)だけを指し、use の
# `{…}` は use という項目の一部(下の「最初の段を結ぶもの」の use の項はその中を読む)。照らす項目の中は、照らす項目の本体である項目の
# 並びを指す。ほかの括弧が直に囲む字句は、項目と同じ形でも項目として読まない。その字句のうち内側の属性・内側の doc コメントは、
# 照らす範囲の中でも外でも、冒頭の違反の行の、項目の並びの外の内側の属性・内側の doc コメントの決まりで出す(`pub fn f(x: u8,` の
# 次の行に `//! d`、その次の行に `y: u8) {}` を置いたものは `//! d` の行に出す)。その字句は、下の照らす項目の照らす範囲の中にあれば範囲
# の一部として読み(`pub struct S(pub [u8; { use super::*; 1 }]);` は `u8` に加えて `super` を出す)、外にあれば、項目と同じ形の字句は
# 項目として何も出さない(下の「項目の並びの外の impl」の `impl` の字句と、字句分け・括弧の対で出す読めない形と、上の 1 文の内側の
# 属性・内側の doc コメントは出す。`:` で型を書かな
# い const / static の `=` より後ろは、ここでは言い切らない)。マクロの呼び出しの括弧の中は、下の「型の位置のマクロ」・「項目の位置の
# マクロ」の節に従う。たとえば、`pub fn f() { trait I { struct S(pub std::fs::File); } }`・`fn f() { mod tests {} }`・
# `fn f() { type T<U> = X; }` は何も出さず、`struct S([u8; { impl X { pub fn g() -> File {} } 1 }]);` は項目の並びの外の
# impl だけを出す。
# - pub / pub(..) の fn のシグネチャ全体(型引数・境界・`where`・引数・戻り値)
# - pub な struct / union の見出しと pub なフィールド。pub な enum の見出しと、すべてのバリアントのフィールド(結ぶものが
#   `driver` の名前の struct / union / enum は、下の「最初の段を結ぶもの」)
# - pub か照らす項目の中にある trait の見出しと、中の項目のシグネチャ・関連型
# - pub な const / static の型
# - `pub use` の葉(`*`・`{…}` の中の名前・モジュールの名前を含む)。結んだ名前が許可表の綴りでなければ(`as` の後ろで
#   項目の並びが終わるものを含む)葉の名前を出す
# - `type` の右辺(可視性によらない)
# - impl(可視性によらない): 型引数と境界、self の型、`where`、中のすべての fn のシグネチャ・関連型・関連 const の型と、
#   下の項の struct / union / enum / static / use。trait のパス(任意の `!`、下の「パス」、その直後の `<…>`。対の `>` が無い
#   `<` なら `<` だけ)の後ろに `for` があれば trait の impl で、trait のパスは `<…>` の中だけを照らし、`for` の後ろから `{`
#   までを、self の型と `where` 節を分けない 1 つの範囲として照らす。`for` が無ければ、型引数の後ろから `{` までを丸ごと照らす
# - extern のブロックの中の項目は、ブロックの外と同じ規則で照らす。extern のブロックは、`extern` の直後か、ABI の文字列 1 つを
#   挟んだ後ろが `{` のもの。ABI の文字列は、`rust-tokens.sh` の字句の種類が S で綴りが STR のもの(文字・バイト文字の CHAR、
#   バイト文字列の BSTR、C 文字列の CSTR と、識別子の `STR`・`r#STR`、ライフタイムの `'STR` は含まない)。ブロックが pub /
#   pub(..) か、照らす項目の中にあれば、中の pub でない項目も照らす
# - impl の本体と、pub か照らす項目の中にある trait の本体の、項目の並び(中の fn の本体の中は含まない)にある struct / union /
#   enum / static / use は、pub でなくても上の pub な struct / union / enum・const / static・`pub use` の項と同じに照らす
#   (rustc はこの位置のこれらの項目を、pub の有無によらず受け付けない)。この位置は下の「最初の段を結ぶもの」の
#   impl・trait の中に当たる(効かない項はその節を見る)
# - 項目の位置の `extern`(属性・可視性・ほかの修飾子の後ろのものを含む)は、extern のブロックでなく後ろが上の ABI の文字列か
#   `fn` なら、修飾子として(ABI の文字列があればそれごと)飛ばす。飛ばさなかった `extern` は、後ろが `crate` なら
#   `extern crate`(下の「見ない形」)、extern のブロックならそのブロック、`extern` を最初の段にした下の「パス」(`extern`・
#   `extern::m`)の直後に `!` が続けば下の「項目の位置のマクロ」と読み(`extern!();`・`extern::m!();` は項目の位置のマクロの
#   1 行)、どれでもなければ(`extern` で項目の並びが終わるときを含む)、項目でない字句 `extern` として出し、次の字句から次の
#   項目として読む。`extern` の前の属性・可視性・修飾子は次の項目に付かない。次の項目の fn は、`extern` の後ろに pub / pub(..)
#   が無く、それを直に囲む項目の並びが impl の本体か、pub か照らす項目の中にある trait・extern のブロックの本体でもなければ、
#   シグネチャ(型引数・引数・`where`・戻り値と、`async` の `impl Future`)を照らさない。読み方の例(rustc は受けない形を含む):
#   `extern 'C' fn f() {}` は CHAR と extern の 2 行、`pub extern unsafe fn f() {}` は `unsafe` を次の項目の修飾子として
#   飛ばすので extern の 1 行、`extern pub fn f() -> std::fs::File {}` は extern と `std::fs::File` を出す
# - 照らす範囲の終わりは、`<…>`(`<` から、あいだの括弧の中を飛ばして数えた対の `>` まで。`rust-tokens.sh` の `angle_end`)と、
#   終わりの字句でない括弧(`(…)`・`[…]`・`{…}`)の中を飛ばして最初に出る終わりの字句。終わりの字句は、fn のシグネチャは
#   `{`・`;`、struct / union の見出しは `{`・`(`・`;`・`where`、その `where` の後ろは `{`・`;`、enum・trait の見出しと impl は
#   `{`、フィールドの型は `,`(並びの最後は閉じ括弧)、`type` の右辺は `;`、const / static の型は `=`・`;`。タプル struct の
#   `)` の後ろの `where` は、括弧の中だけを飛ばして最初の `;` まで。照らさない項目も、本体の開きを同じ終わりで探す。マクロの
#   呼び出しの括弧(`rust-tokens.sh` の `opens_macro_call` に当たるもの)は、終わりの字句でも対の閉じまで飛ばす
# - 対の `>` が無い `<`(対の `>` より先に閉じ括弧・括弧の外の `;`・字句の終わりが来るもの。`rust-tokens.sh` の `angle_end`)は
#   `<…>` と読まず、`<` の 1 字句だけを飛ばして同じ終わりの字句を探す。その終わりの字句より前にある後ろの項目の字句は、
#   項目として読まず、この項目の照らす範囲として照らす(`pub fn a() -> Foo<` の次の行の `pub fn b(x: u8) -> Bar;` は、
#   終わりの字句の `;` まで a のシグネチャとして読み、`b`・`fn`・`u8`・`Bar` を名前として出す)
# - 照らす fn(上の pub な fn と、impl の中と、pub か照らす項目の中にある trait・extern のブロックの中の fn)に付いた `async` は、
#   `impl Future` として出す
#
# 綴りで照らす: 照らす範囲の名前を `::` でつないだパス全体の綴りにし、許可表の綴りと完全一致しなければ出す。前が `::` の段は
# `::` から綴り、`crate::` / `self::` / `super::` で始まるパスはその段から綴る。`impl` / `dyn` は後ろの下の「パス」全体(先頭の
# `::` を含む。`Self`・`for`・`async` などのキーワードで始まるものも 1 つのパスとして読む)を綴りにして `impl <綴り>` /
# `dyn <綴り>` で照らし、`impl` / `dyn` の行に出す。後ろがパスでなければ、後ろの字句 1 つを綴りにする。`impl` / `dyn` が
# 照らす範囲の最後の字句なら(後ろが範囲の終わりの字句か、項目の並びの閉じ括弧か、字句の列の終わり)、後ろの字句を読まずに
# 綴りを空にする(`impl ` / `dyn `)。後ろのパスの直後に `!` とマクロの呼び出しの開き括弧(`rust-tokens.sh` の `opens_macro_call`
# に当たるもの)が続けば、`impl` / `dyn` は照らさず、後ろの字句から照らす範囲として読み続ける(下の「型の位置のマクロ」を出す。
# パスがキーワードで始まれば、そのキーワードも下の「パス」のとおりに読むので、`-> impl let::` の次の行に `m!() {}` を置いたものは
# `m` の行に型の位置のマクロだけを出し、`-> impl fn::m!()` は `fn` と型の位置のマクロを出す)。ただし、最後の段がキーワードの
# パス(`impl crate!()`・`dyn ::Self![]`・`impl Self::Self!()`)は型の位置のマクロと読まず、`impl crate` / `dyn ::Self` /
# `impl Self::Self` で照らし、括弧の中も照らす。
#
# パス: 任意の先頭の `::` と、`::` でつないだ名前の並び。どの段の名前もキーワードでよい(`m::fn`・`crate::fn`・`Self::m` と、
# rustc は受け付けない `let::m`)。ただし、上の「綴りで照らす」で名前を綴るパス(`impl` / `dyn` の直後のパスを除く)と下の
# 「型の位置のマクロ」のパスは、キーワードでない名前か、後ろに `::` が続く `crate` / `self` / `super` から始まる(項目の位置の
# マクロは下のその節のとおり)。それより前のキーワード(`Self` を含む)はそのパスの段に数えない(`impl`・`dyn`・`fn` は上の
# 「綴りで照らす」と冒頭の違反の行の綴りのとおりに出し、ほかは下の「名前として照らさない字句」)が、その後ろの `::` はパスの
# 先頭の `::` として綴りに残す(`-> let::X` は `::X`、`-> let::crate::X` は `::crate::X` で照らす。`-> Self::X` の `X` は
# 下の「名前として照らさない字句」)。字句の列は空白を持たず、`&mut ::m::T`・`where ::m::T` を `mut::m::T`・`where::m::T` と
# 見分けられないため。
#
# 修飾子: 項目の先頭の外側の属性(`#[…]`。いくつ並んでもよい。内側の属性 `#![…]` は上の「読めない形」の、項目の並びの先頭の
# 区間の項)と可視性(`pub` 1 つと、その直後の `(crate)`・`(self)`・`(super)`・`(in …)`)の後ろに、どの順にいくつ並んでもよい
# 次のもの。属性・可視性・修飾子はこの順にだけ飛ばす(`pub #[a] fn f() {}` は `#` と `[`、`async pub fn f() {}` は `pub` を
# 項目でない字句として出す)。`pub` は後ろが `::` でも飛ばす(`pub::m!();` は `m` の行に下の「項目の位置のマクロ」を出す)。
# - `async`: 後ろによらず飛ばす(`async::m!();` は `::m` をパスと読む)
# - `unsafe`・`default`・`safe`: 後ろに `::` が続かなければ飛ばし、続けばパスの最初の段と読む(`default::x! {}` は `default` を
#   最初の段にしたパス)
# - `const`: 後ろが `fn`・`unsafe`・`async`・`extern` のときだけ飛ばし、ほかは const の項目と読む(`const extern!();` は下の
#   「項目の位置のマクロ」を出し、`const!();`・`const::m!();` は出さない)
# - `extern`: 上の項目の位置の `extern` の項で、修飾子として飛ばすもの
# `unsafe!();`・`async!();` は、修飾子を飛ばした後ろの `!` と `(` を項目でない字句として出す。
#
# 型の位置のマクロ: 照らす範囲で、後ろに `!` と開き括弧(`(`・`[`・`{`)が続く上の「パス」(`ret! { … }`・`ret!(…)`・
# `ret![…]`・`m::ret! { … }`・`Self::ret! { … }`)は、最後の段がキーワードでも(`m::let!(…)`・`m::crate!(…)`・
# `Self::m::let!()`)、パスを名前として照らさず、パスの最初の段の行に「型の位置のマクロ」を 1 回出し、対の閉じまで中を読まない。
# 照らす範囲の終わりを探す走査がこの括弧を飛ばすのは `rust-tokens.sh` の `opens_macro_call` に当たるものだけで、最後の段が
# `rust-lexical.sh` の `rust_keyword` の語のマクロの括弧が終わりの字句の開き括弧(fn のシグネチャの `{`)なら、照らす範囲はその
# 括弧の前で終わる(`-> m::let! { … } { … }` は型の位置のマクロを出し、前の `{ … }` を本体と読んで、後ろの `{` を項目でない字句
# として出す)。最初の段より前のキーワードは上の「パス」のとおり段に数えないので、`-> Self::`・`-> let::` の次の行に `ret!() {}`
# を置いたものは `ret` の行に出し、`-> fn::m!()` は `fn` を許可表に無い綴りとして出したうえで型の位置のマクロを出す。
#
# 項目の位置のマクロ: 項目の並びで、属性・可視性・上の「修飾子」を飛ばした後ろの上の「パス」の直後に `!` が続けば、項目の
# 位置のマクロと読む。パスの最後の段がキーワードでも読む(`m::fn!();`・`crate!();`・`let!();`)。上の「型の位置のマクロ」と
# 違い、`!` の後ろが括弧かどうかは見ず(`macro_rules! m { … }` も項目の位置のマクロ)、1 段のキーワードのパスでも読む(型の
# 位置の `-> crate!()` は何も出さない)。ただし、飛ばした後ろの最初の字句が項目のキーワード(`fn`・`struct`・`enum`・`trait`・
# `type`・`const`・`static`・`use`・`mod`・`impl` と、後ろが識別子かキーワードか項目の並びの終わりの `union`)なら、`!` が
# 続いてもその項目と読む(`fn!();`・`mod::m!();` は項目の位置のマクロを出さず、`union!();` と、最初の字句が `::` の `::fn!();`
# は出す)。このとき `enum`・`trait`・`impl` は見出しを上の「照らす範囲」の終わりの `{` まで読むので、そのあいだの後ろの項目を
# 項目として読まない(`trait!();`・`enum::m!();` の次の行に `pub fn x() -> File {}` を置いたものは何も出さない)。`extern` は
# 上の項目の位置の `extern` の項。先頭の `::` を飛ばした、パスの最初の段の行(`Self::m!();` も `Self` の行)に「項目の位置の
# マクロ」を 1 回出し、パスから `(…)`・`[…]` の中を飛ばして最初に出る `;` まで(その前に `{` が出ればその対の `}` まで)を
# 読まずに、後ろの項目を読む。
#
# 最初の段を結ぶもの: 照らすファイルのすべての項目の並び(上の「照らす範囲」の冒頭。`#[cfg(test)]` の mod を含む)で、可視性によらず
# 次を出す。名前は `r#` を外して比べる。照らす名前は、許可表の綴りの最初の段と、結ぶものに書いたパスの最初の段(`std` など)。
# - use: 結んだ名前(`as` の後ろの名前か、`self` なら前の段か、葉の名前。`as _` は何も結ばない)が照らす名前で、use の
#   パス(先頭の `::` を外し、`{}` を開いた全体)が許可表の結ぶものと一致しないもの。結ぶものが `prelude`・`driver` の
#   行は、どのパスへ結んでも一致しない(下の許可表の「結ぶもの」)
# - glob の use(`*`)
# - 照らす名前を定義した mod・struct・enum・union・type・trait。結ぶものが `driver` の名前なら出さない。impl・trait の中
#   (impl・trait の本体と、そこに inline の mod を挟まずに入れ子になった extern のブロックの本体)では出さない
# 出すかどうかとは別に、impl・trait の中を除く項目の並びの、結ぶものが `driver` の名前の struct / union / enum は、pub で
# なくても照らす項目と読み(上の「照らす範囲」に足す)、見出しと、pub でないものを含むすべてのフィールド(enum はバリアントの
# フィールド)を照らす(impl・trait の中のものは、上の「照らす範囲」のとおりに照らす)。
#
# 型引数: 照らす項目(pub か照らす項目の中にある fn・struct / union / enum / trait・extern のブロックと、impl・`type`、結ぶものが
# `driver` の名前の struct / union / enum(impl・trait の中を除き、可視性によらない。上の「最初の段を結ぶもの」))が宣言した
# ライフタイムでない型引数・const 引数を出す(`<…>` は「照らす範囲」の終わりの項目の `<…>` と同じに読む。対の `>` が無い
# `<` は型引数を宣言せず、`<` の後ろの名前を照らす範囲の名前として照らす)。宣言した名前は、その項目の中では名前として照らさない
# (前が `::` のものは、`Self::` の次を除いて照らす。下の「名前として照らさない字句」)。名前の位置は、型引数の並びの各引数の先頭
# の字句(`<` の直後と、括弧の外の深さ 1 の `,` の直後。並びを閉じる `>` は数えないので、`<>`・`<T,>`・`<'a,>` の `>` は
# 名前の位置でない)。名前の位置の字句は次のとおり読む。
# - キーワード(`rust-lexical.sh` の `is_keyword`。`r#` の付かないもの)でない識別子: 型引数を宣言する
# - ライフタイム・属性の始まり(`rust-lexical.sh` の `opens_attribute`): 何もしない
# - `const`: 後ろの字句がキーワードでない識別子なら const 引数を宣言し、そうでなければ(`<const>`・`<const, T>`・`<const 'a>`・
#   `<const 1>`・`<const "x">`・`<const const>`・`<const Self>`)、照らす項目なら上の読めない形(名前の無い const 引数)を `const`
#   の行に出す
# - それ以外(キーワード(`<fn>`・`<Self>`・`<crate>`・`<where>`)・数・文字列・記号・括弧・空の引数の `,`(`<,>`・`<'a,,>`)・
#   属性の始まりでない `#`(`<#>`・`<#!x T>`)): 型引数を宣言せず、照らす項目なら上の読めない形(名前の無い型引数)を、その字句の
#   行に字句ごとに出す
# impl・trait の型引数は中の項目から見え、項目を読み終えたら外す。
#
# mod: inline の mod は中を読む。mod のパスは、このファイルの段(ファイルのパスから `.rs` を除いたもの。mod.rs・lib.rs・
# main.rs なら、そのディレクトリ)に、外側の inline の mod の名前と自身の名前(`r#` を外す)を `/` でつないだもの。
# `<mod のパス>.rs` か `<mod のパス>/` が `is_test_file_path` に当たり、自身と外側の inline の mod のどれにも `#[cfg(test)]` が
# 無ければ出す。`#[cfg(test)]` は外側の属性でちょうどその綴りのときだけ数える(`cfg(any(test, …))`・`cfg(not(test))`・
# `cfg_attr` の中・`#![cfg(test)]` は数えない)。
#
# 項目の並びの外の impl: 項目の並び(上の「照らす範囲」の冒頭)として読まない波括弧の中にある `impl` の字句は、
# 読めない形として出す(fn の本体・const / static の初期化式・struct / enum の中の式など)。
#
# 名前として照らさない字句: キーワード(`rust-lexical.sh` の `is_keyword`。`r#` の付かないもの。`crate` / `self` / `super` は
# 後ろに `::` が続けば綴りの最初の段)・ライフタイム・数のリテラル・前が `::` でない 1 段の名前(`:` が続くもの(引数・
# フィールドの名前)と、`<>` の中(あいだに `(`・`[`・`{` を挟まない)で `=` が続くもの(関連型の束縛)と、宣言した型引数)・
# `Self::` の次の名前(前が `::` でも照らさない。`impl` / `dyn` の直後のパス(`impl Self::X`)を除く)・項目名とバリアント名・
# マクロの呼び出しのパスと括弧の中(上の「型の位置のマクロ」)。前が `::` の名前(先頭の `::`・上の「パス」で段に数えない
# キーワードの後ろの `::`・`<u8 as Tr>::` の後ろ)は(`Self::` の次の名前と、`impl` / `dyn` の直後のパスを除く)、1 段でも
# 上の「綴りで照らす」のとおり `::` から綴って照らす(`where ::X: Sized`・`where let::X: Sized`・`where <u8 as Tr>::X: Sized`・
# `-> Foo<::X = u8>` は `::X`、型引数 T を宣言した項目の `-> ::T` は `::T`)。
#
# 字句: `rust-tokens.sh` の `rust_tokens_awk` で、照らすファイルを字句の列に分けて読む(読み方は `rust-tokens.sh` の冒頭)。
# 外側の doc コメントは字句でなく、その位置と行を `rust-tokens.sh` の `outer_doc_line` で受け取る。内側の doc コメントも字句でない。
# 外側と内側の doc コメントの、同じ位置の読んだ順の並び(内側か外側かと始まりの行)は `doc_count`・`doc_is_inner`・`doc_start_line`
# で受け取る。
#
# 落とす側へ倒した代償と、避け方
# - impl の中の pub でない fn・引数のパターン(`(a, b): (T, U)` の `a`)・`pub use` の葉・境界の trait の名前(`T: Read`)・
#   `#[cfg]` で外れた項目も照らす → 許可表の綴りで書く
# - fn の本体の中の入れ子の fn の `impl Trait` と、`const _`(静的な表明を含む)の中の impl を、項目の並びの外の impl として
#   出す → 項目の位置へ出すか、driver に置かない
# - trait impl の中の `async fn` も `impl Future` を出す → driver に `async` を置かない
# - `#[cfg(test)]` の無い inline の `mod tests { … }` は、中身を照らしたうえで mod の行も出す → `#[cfg(test)] mod tests;` に
#   する(`rules/testing.md`「段をまたぐテストと単体のテストを分ける」)
# - `impl 'a + Trait` は、`impl a` と後ろの綴りの 2 行を出す → `impl` の後ろはパスから書き始める(`impl Trait + 'a`)
# - 許可表と違う綴り(`std::path::PathBuf`・`std::io::ErrorKind`・`::std::fmt::Result`・`self::Path`)を出す → 許可表の綴りで
#   書くか、許可表に行を足す
# - 型引数・const 引数を宣言した照らす項目を出す → driver の公開 API を型引数で開かない
# - 照らす名前と同じ名前の mod・型・trait の定義(`mod io`・`struct Result`)、照らす名前を別のパスへ結ぶ use
#   (`use std::io::Result;`・`use super::io;`)、`driver` の名前を use で結ぶ形(`use super::filesystem::CodebaseError;`)を出す
#   → 名前を変えるか、許可表の結ぶものに合わせる
# - glob の use(`#[cfg(test)]` の inline の mod の中の `use super::*;` を含む)を出す → 名前を並べて use する
# - 照らす範囲の中の式の位置のマクロ(配列の長さの `[u8; m!()]`・`Foo<{ m!() }>`)も「型の位置のマクロ」で出す → driver の
#   公開 API の型にマクロを書かない
# - 引数のパターンの位置のマクロ(`pub fn f(m!(x): u8)`)も「型の位置のマクロ」で出す → driver の公開 API の引数のパターンに
#   マクロを書かない
# - マクロの括弧の中の `impl`(`-> ret! { impl X for Y {} }`)は、型の位置のマクロに加えて、項目の並びの外の impl も出す
#   → driver の公開 API の型にマクロを書かない
#
# 見ない形
# - `Path` のメソッドの I/O(`io-outside-driver.sh` が `crates/domain` の clippy の一覧で見る)
# - `Self::<名前>`(`impl` / `dyn` の直後のパス(`impl Self::X`)を除く)
# - シンボリックリンク・`#[path]`・`include!`・`extern crate`(`pub extern crate std as stdlib;` を含む。`folder-deps.sh` が
#   落とす。終わらないものは上の読めない形(終わらない項目))
# - マクロの展開先(crate の src の `macro_rules` は `macro-rules.sh` が落とす)
# - std の derive が足す impl(形が trait で決まり、I/O の値を返さない)
# - `io_places` の外
# - テストのパスに当たるファイル(`#[cfg(test)]` を付けた mod からしか取り込めない。test のビルドでは、pub なら adapter の
#   テストからも使える)
# - 外部 crate の名前と同じ最初の段(`io` という crate を依存に足すと、`io::ErrorKind` がその crate を指す。依存は
#   `crate-deps.sh` の許可表が縛る)
# - 型引数の並びの名前の位置(上の「型引数」)の後ろの、名前でない字句の並び(`<'a 'b>`・`<'a 1>`)。中の識別子は名前として照らす
# - 括弧の種類の食い違い(`(` を `]` で閉じる。括弧の読み方は `rust-tokens.sh` の冒頭の `rust_token_check_awk`)
# - 項目の並び(上の「照らす範囲」の冒頭)の途中の、本体を持たない項目(`pub struct S`・
#   `pub enum E`・`pub union U`・`pub trait T`・`impl X` など。rustc が受け付けない形)。本体が無いことを読めない形として出さず、
#   見出しの終わりの字句を同じ並びの後ろの項目の中に探し、それより前の後ろの項目の字句を見出しとして照らす(`pub struct S<X>` の
#   次の行が `pub fn g() …` なら、`fn` と `g` を名前として出す)。見出しの名前と型引数は照らす。並びの終わりまで見出しの
#   終わりの字句が無い項目は、見出しを照らし、上の読めない形(終わらない項目)に当たる
# - 項目の並びでもフィールドの並びでもない `{` の先頭の区間(冒頭の違反の行の、項目の並びの外の内側の属性・内側の doc コメントの
#   決まり)にある内側の属性・内側の doc コメントのうち、rustc が受け付けないもの(`if true {` の次の行に `#![a]`、その次の行に `}` を
#   置いたもの・fn の本体の中の `struct S {` の次の行に `//! d` を置いたもの・`use std::{` の次の行に `//! d`、その次の行に `fs};` を
#   置いたものなど)と、マクロの呼び出しの括弧と `macro_rules` の本体の中の内側の属性・内側の doc コメント
# - 項目の見出しの中(キーワードより後ろ)と構造体のフィールドの可視性の後ろの外側の doc コメント(`fn /// d` の次の行に
#   `f() {}` を置いたもの・`pub struct S {` の次の行に `pub /// d`、その次の行に `a: String,`、その次の行に `}` を置いたもの。
#   rustc が受け付けない形)
# - 可視性の `pub(…)` の括弧の中の、doc コメントでない字句(内側・外側の属性を含む。`pub(in #![a] crate) fn f() {}`・
#   `pub(in #[a] crate) fn f() {}`。rustc が受け付けない形)
# - 接尾辞の付いた ABI の文字列(`extern "C"x fn f() {}`。rustc が受け付けない形)。`rust-tokens.sh` が `"C"x` を綴り `STR` の
#   1 字句と読むので、ABI の文字列として飛ばし、`x` を出さない
#
# 隣の lib の一覧と awk を使い回す理由は、それぞれの冒頭の Why(`io_places` は `io-places.sh`、`rust_keyword`・`opens_attribute`・
# `rustc_whitespace_pattern` は `rust-lexical.sh`、`rust_tokens_awk` と `rust_token_check_awk` は `rust-tokens.sh`、
# `is_test_file_path` は `test-file-path.sh`)。`listed_place_awk` を `io_places` と別のファイルに置く理由は、`listed-place.sh` の
# 冒頭の Why。
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "driver-public-api: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'driver-public-api: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state driver-public-api || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'driver-public-api: %s\n' "$1" >&2
  exit 2
}

. "$here/root-directory.sh" || exit_unavailable "$here/root-directory.sh を読み込めません"
. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"
. "$here/io-places.sh" || exit_unavailable "$here/io-places.sh を読み込めません"
. "$here/listed-place.sh" || exit_unavailable "$here/listed-place.sh を読み込めません"
. "$here/rust-lexical.sh" || exit_unavailable "$here/rust-lexical.sh を読み込めません"
. "$here/rust-tokens.sh" || exit_unavailable "$here/rust-tokens.sh を読み込めません"

[ "$#" -le 1 ] || exit_unavailable "根は 1 つだけ渡してください(受け取った数: $#)"
root_argument="${1-.}"
[ -n "$root_argument" ] || exit_unavailable "根が空です"
root="$(with_root_as_cwd "$root_argument" pwd -P 2>/dev/null)" || exit_unavailable "根 $root_argument に移れません"

# driver の公開 API に出してよい型(許可表)。1 行 `<綴り> <結ぶもの>` で、最後の空白の後ろが結ぶもの、前が綴り。
# - 綴り: 型を書いた形。`::` でつないだパスで、前に `dyn ` / `impl ` を付けてよい
# - 最初の段: 綴りから `dyn ` / `impl ` を除き、最初の `::` の前までを取ったもの
# - 結ぶもの: 照らすファイルの中で、最初の段の名前を何が結ぶか。`prelude`(std の prelude の名前。use でも定義でも
#   結ばない)/ `driver`(io_places のファイルで定義する。use では結ばない)/ `::` を含むパス(その use だけが結ぶ)
# 行を足してよいのは、綴りの型が「足さない型」に当たらず、結ぶものごとの条件を満たすときだけ。
# - 足さない型: メソッドを呼ぶと std の中で I/O が走る型(`File`・`ReadDir` など)と、中身を任意の型で運べる型(`io::Error`・
#   `dyn Error`・`Box<dyn Any>` など)
# - 結ぶものが `::` を含むパス: そのパスが std のパスで、綴りの最初の段をそのパスに置き換えたもの(`io::ErrorKind std::io` なら
#   `std::io::ErrorKind`)が、綴りの型の std のパス
# - 結ぶものが `prelude`: 最初の段が std の prelude の名前
# - 結ぶものが `driver`: 最初の段が io_places の中で定義する型
# 許可表は許す側の表なので、今の driver が使わない綴りを残さない(`driver-public-api-cases.sh` の C1 が照らす)。
# 綴りが正しくても最初の段の名前が別のものを指せば中身は変わるので、名前を結ぶ経路(use・glob・定義・型引数)をすべて
# 照らし、許可表の綴りが許可表の型を指すことを保つ。
exposable_spellings="$(cat <<'exposable_spellings'
CodebaseError driver
ConfigFileError driver
ThreadError driver
Option prelude
Result prelude
String prelude
Vec prelude
Send prelude
impl FnOnce prelude
Path std::path::Path
PathBuf std::path::PathBuf
io::ErrorKind std::io
fmt::Formatter std::fmt
fmt::Result std::fmt
exposable_spellings
)"

heading='infrastructure の driver の公開 API に出せない形があります(出してよい型は harness/githooks/lib/driver-public-api.sh の exposable_spellings、照らす場所は harness/githooks/lib/io-places.sh の io_places)'

missing_place="$(first_missing_io_place_of "$root")" || exit_unavailable "io_places から照らす場所を 1 つも読めません"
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

# 読み終えた行(1 行 `<綴り><タブ><結ぶもの><タブ><最初の段><タブ><結ぶものの最初の段>`)のうち、最初の段が $1 で結ぶものが
# $2 と違う行の結ぶものを 1 行 1 件で出す。読み終えた行の here-string を読めなければ(一時ファイルに書けないときなど)、
# 何も出さずに 1 を返す。
#
# $1 最初の段
# $2 今の行の結ぶもの
# $3 読み終えた行(まだ無ければ空。空は空の 1 行として読む)
other_binders_of_first_segment() {
  local spelling binder first binder_first read_row=no other_binder
  while IFS=$'\t' read -r spelling binder first binder_first; do
    read_row=yes
    other_binder=no
    [ "$first" = "$1" ] && [ "$binder" != "$2" ] && other_binder=yes
    [ "$other_binder" = yes ] && printf '%s\n' "$binder"
  done <<<"$3"
  [ "$read_row" = yes ]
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
  other_binders="$(other_binders_of_first_segment "$first" "$binder" "$exposable_table")" ||
    exit_unavailable "exposable_spellings の最初の段($first)に結ぶものが 2 つあるかを確かめられません"
  [ -z "$other_binders" ] || exit_unavailable "exposable_spellings の最初の段($first)に結ぶものが 2 つあります"
  binder_first=''
  case "$binder" in
    *::*) binder_first="$(first_segment_of "$binder")" ;;
  esac
  exposable_table="$exposable_table$spelling"$'\t'"$binder"$'\t'"$first"$'\t'"$binder_first"$'\n'
done <<<"$exposable_spellings"
[ -n "$exposable_table" ] || exit_unavailable "exposable_spellings から出してよい型を 1 つも読めません"

# 照らすファイルの字句を読み、公開 API を許可表と照らして、違反の行を `<ファイル>:<行>: <文>` で 1 件 1 行に出す awk。
# `rust-tokens.sh` の `rust_token_check_awk` の後ろに連結し、その awk がファイルごとに溜めた字句の列を、次のファイルを読み
# 始める前か最後に(`check_tokens`)まとめて読む。照らすファイルは `is_checked_file` で決める。許可表は
# 環境変数 `DRIVER_PUBLIC_API_EXPOSABLE`(1 行 `<綴り><タブ><結ぶもの><タブ><最初の段><タブ><結ぶものの最初の段>`。結ぶものの
# 最初の段は、結ぶものが `::` を含まなければ空)、照らす場所は `LISTED_PLACES` で受け取る(`-v` で渡すと awk がエスケープを
# 読み替える)。空白とみなす字の式は `rust_tokens_awk` が `RUST_TOKENS_WHITESPACE` で受け取る。
#
# パスを読む関数(項目の位置のマクロと、impl の trait のパスと、`impl` / `dyn` の後ろのパスに使う)
# - `path_first_at(k)`: 字句の列の k から始まる冒頭の「パス」の、最初の段の位置。先頭の `::` を飛ばした字句が識別子か
#   キーワード(`tkind` が I)でなければ 0
# - `path_last_at(k)`: 同じパスの最後の段の位置。`path_first_at(k)` が 0 なら 0
# - `bangless_path_first` / `bangless_path_last`: 最後に `starts_item_macro` が読んだ、`!` の続かなかったパスの始まりと最後の
#   段の位置(`is_inside_bangless_path(k)` で k がその中かを見る)。その中の k から始まるパスは最後の段が同じなので、読み直さずに
#   項目の位置のマクロでないと読む。ファイルごとに `check_tokens` が、どの位置も中にしない値へ戻す
#
# `<…>` を読む関数(照らす範囲の終わりと、impl の trait のパスに使う)
# - `angle_resume_at(k)`: 字句の列の k の `<` から読み進める走査が、その次の字句から読み直す位置。対の `>`
#   (`rust-tokens.sh` の `angle_end`)があればその位置、無ければ `report_unpaired_angle(k)` を呼んで k(`<` 自身)を返す
# - `report_unpaired_angle(k)`: k の行に「閉じない <」を出す。このファイルで出した後(`unpaired_angle_reported` が立っている)
#   なら何も出さない。`unpaired_angle_reported` はファイルごとに `check_tokens` が戻す
#
# 項目を読む関数
# - `parse_keyword_item(k, checked)`: 属性・可視性・修飾子を飛ばした後ろの k の字句(項目のキーワード。項目の位置のマクロの
#   パスと項目でない字句を含む)で項目の種類を決めて 1 つ読み、その最後の字句の位置を返す。項目の終わり(本体の閉じか `;`)が
#   無いまま項目の並びが終われば `item_list_end` 以降。checked は、項目が pub か、照らす項目の中にあるか。checked が 0 でも、
#   impl・trait の中を除き、結ぶものが `driver` の名前の struct / union / enum は `report_definition` が `all_fields` を立てて
#   照らす(上の「最初の段を結ぶもの」)
# - `item_list_end`: 読んでいる項目を囲む項目の並びの終わりの位置。ファイルなら `ntok + 1`(ファイルごとに `check_tokens` が
#   置く)、inline の mod・impl・trait・extern のブロックの本体ならその閉じ括弧の位置(`parse_items_in` が置き、本体を読み
#   終えたら戻す)。項目の終わりの字句を探す走査(`stop_at`)はここで止まり、見つからなければこの位置を返す
# - `item_list`: inline の mod・impl・trait・extern のブロックの本体の開き括弧の位置を印にした表(`parse_items_in` が立て、
#   ファイルごとに `check_tokens` が消す)
# - `item_start`: 読んでいる項目の、属性・可視性・修飾子を飛ばす前の位置(`parse_item_body` が置く)。読んでいる項目の位置を
#   指すのは、`parse_item_body` がそれを置いてから項目のキーワードを読みに進む(`parse_keyword_item`)までのあいだだけ。
#   その後は、`parse_keyword_item` が読む mod・impl・trait・extern のブロックの本体の項目を `parse_items_in` から入れ子の
#   `parse_item_body` が読むたびに、その項目の位置へ置き直される
# - `parse_items_in(k, checked, scope)`: 字句の列の k(inline の mod・impl・trait・extern のブロックの本体の開き括弧)の次から
#   その閉じ括弧の手前までを項目の並びとして順に読み、読み終えた位置で `report_doc_at_list_end` を呼び、閉じ括弧の位置を返す。checked は、
#   並びを本体に持つ項目が pub か、照らす項目の中にあるかで、並びの各項目を読む `parse_item` に、その項目が照らす項目の中にあるかとして渡す。
#   scope は、並びを読むあいだの `definition_scope`。ファイルの並びは `check_tokens` が、checked を 0 にして同じ順に読む
# Why not(`parse_items_in` の並びを読むループを関数にまとめる・`parse_items_in` から `parse_item` を経て戻る再帰の経路の関数に引数か
# ローカル変数を足す): mawk は入れ子 1 段ごとにそのぶん eval stack を多く使い、深い inline の入れ子で検査できなくなる(判定表の D135・D136)。
# - `line_before_list_end()`: 項目の並びの終わりの手前の最後のもの(最後の字句か、並びの終わりの直前の外側の doc コメント)の
#   行。`item_list_end` の位置に外側の doc コメントがあればその始まりの行(2 つ以上あれば最後のもの)、無ければ `item_list_end`
#   の 1 つ前の字句の行
# - `last_same_kind_doc_at(k, j)`: 字句の列の k の直前の doc コメント(`rust-tokens.sh` の `doc_count`・`doc_is_inner`・
#   `doc_start_line`)のうち、読んだ順で j 番目から外側か内側かの同じ種類が続くまとまりの、最後のものの番号。k に doc コメントが
#   あるときだけ呼ぶ
# - `out_of_place_doc_line_at(k, leading, outer_in_place)`: 字句の列の k の直前の doc コメントを、同じ種類が続くまとまり
#   (`last_same_kind_doc_at`)ごとに読んだ順に見て、最初の場違いなまとまりの最後のものの始まりの行。外側の doc コメントの
#   まとまりは outer_in_place が偽なら場違いで、内側の doc コメントのまとまりは leading(k の手前までが項目の並びの先頭の区間の
#   中か)が偽なら場違い。外側の doc コメントのまとまりより後ろは leading を偽と読む(区間より後ろ)。場違いなまとまりが無いか、
#   k に doc コメントが無ければ 0
# - `doc_line_at(k)`: 字句の列の k の直前の doc コメントのうち、出すものの行。どのまとまりも場違いと読んだ
#   `out_of_place_doc_line_at`(読んだ順で最初のまとまりの最後のものの始まりの行)。k に doc コメントが無ければ 0
# - `has_doc_to_report_at_list_end(k)`: 項目の並びの終わりの位置 k の直前に、項目でない字句として出す doc コメントがあるか。
#   k が並びの先頭(`is_item_list_head_at`)なら外側の doc コメントがあるとき、そうでなければ doc コメントがあるときに真
# - `list_end_line_at(a)`: 項目の並びの終わりで出す行。a は、属性・可視性・修飾子を飛ばした後ろで並びが終わった項目の飛ばす前の
#   位置か、並びを読み終えた位置(`item_list_end`)。`out_of_place_line_before_keyword(a, item_list_end)` が 0 でなければその行、
#   0 なら `line_before_list_end()`
# - `report_doc_at_list_end(k)`: 項目の並びを読み終えた位置 k が `item_list_end` で、`has_doc_to_report_at_list_end(k)` が真の
#   ときだけ、`list_end_line_at(k)` の行に「項目でない字句 」を出す
# - `is_item_list_head_at(k)`: 字句の列の k が項目の並びの先頭(ファイルの最初の字句か、`item_list` の印の次)か
# - `inner_doc_out_of_place_line(k, leading)`: 字句の列の k の直前の内側の doc コメントのうち、項目の並びの先頭の区間(冒頭の
#   違反の行の決まり)より後ろの最初のまとまりの最後のものの行。外側の doc コメントは場違いに数えない `out_of_place_doc_line_at`。
#   leading は、k の手前までが区間の中か。leading でも、同じ位置の外側の doc コメントより後ろなら区間より後ろと読む。k に内側の
#   doc コメントが無いか、どれも区間の中なら 0
# - `first_doc_line_between(a, k)`: 字句の列の a の次から k までの位置を順に見て、最初に `doc_line_at` が 0 でない位置の
#   その行。どの位置にも doc コメントが無ければ 0
# - `out_of_place_line_before_keyword(a, k)`: 項目の前の内側の属性と内側の doc コメントのうち区間より後ろのものと、
#   属性を飛ばした後ろの最初の字句の次から項目のキーワードまでの doc コメントを合わせた、最初のものの行(内側の属性なら `#`
#   の行)。a は項目の、属性・可視性・修飾子を飛ばす前の位置で、k は飛ばした後ろの項目のキーワードの位置か、そこで項目の並びが
#   終わったときの `item_list_end`(`list_end_line_at`。a は `item_list_end` でもよい)。a から属性を順に飛ばし、a と各属性の
#   後ろの位置(属性でない最初の字句の位置を含む)の内側の doc コメント(`inner_doc_out_of_place_line`)と、飛ばす内側の属性を
#   見て、どれも無ければ属性でない最初の字句の次から k までを `first_doc_line_between` で見る。属性を飛ばして k に着いたとき
#   (a が k のときを含む)は、k の内側の doc コメントだけを見て、k の字句は読まない。a が並びの先頭(`is_item_list_head_at`)で
#   なければ、a から区間より後ろと読む。無ければ 0
# - `report_out_of_place_before_keyword(a, k)`: `out_of_place_line_before_keyword(a, k)` が 0 でなければ、その行に
#   「項目でない字句 」を出す。`parse_item_body` が、属性・可視性・修飾子を飛ばした後ろで項目の並びが終わらなかった項目に、
#   項目のキーワードを読む前に呼ぶ
# - `report_list_end_without_item()`: 属性・可視性・修飾子を飛ばした後ろで項目の並びが終わったときに、
#   `list_end_line_at(item_start)` の行に「項目でない字句 」を出す。出すかは冒頭の違反の行の決まりで決め、`item_start` が並びの先頭
#   (`is_item_list_head_at`)で、そこから `item_list_end` までが閉じた内側の属性だけでちょうど埋まり、
#   どの属性の前にも `item_list_end` の位置にも外側の doc コメントが無い(`is_inner_attribute_run`)なら出さない
# - `attribute_end(k)`: k から始まる属性(`#[` か `#![`。`opens_attribute`)の `[` と対の閉じ括弧の位置。対が無ければ
#   `ntok + 1`(`rust-tokens.sh` の `group_end`)
# - `is_inner_attribute_run(a, b)`: 字句の列の a から b の手前までが、閉じた内側の属性(`opens_inner_attribute`)だけで
#   ちょうど埋まり、どの属性の前にも b の位置にも外側の doc コメント(`outer_doc_line`)が無いか
# - `enclosing_list_end`: 項目の並びの閉じ括弧の位置 → その並びを読み始める前の `item_list_end`(`parse_items_in` が退避し、
#   読み終えたら引いて戻し、戻すときに消す表)
# - `report_unended_item(k)`: k(項目のキーワード)の行に「終わらない項目」を出す。出すかは冒頭の違反の行の「終わらない項目」の
#   決まりで決め、それまでに読めない形を出したかを `rust-tokens.sh` の `unreadable_reported` で見る
# - `is_abi_string(k)`: 字句の列の k の字句が、冒頭の ABI の文字列か。`extern_block_body_at`・`is_extern_qualifier`・
#   `skip_qualifiers` が `extern` の次の字句を ABI と読むかに使う
#
# 項目の並びの外と項目の見出しの中の内側の属性・内側の doc コメント(冒頭の違反の行の決まり)を探す関数と表
# - `item_head_end`: 項目の、属性・可視性・修飾子を飛ばす前の位置 → 飛ばした後ろの位置(項目のキーワードか、そこで項目の並びが
#   終われば `item_list_end` 以降)の表(`parse_item_body` が立て、ファイルごとに `check_tokens` が消す)
# - `field_list`: 項目として読む struct / union / enum の本体の `{` の位置を印にした表。`enum_body`: そのうち enum の本体の `{` の
#   位置を印にした表(どちらも `parse_struct`・`parse_enum` が項目の pub によらず立て、ファイルごとに `check_tokens` が消す。fn の
#   本体の中の struct / union / enum は項目として読まないので印を持たない)
# - `opens_macro_body(k)`: 字句の列の k の開き括弧が、中を読まないマクロの括弧(`rust-tokens.sh` の `opens_macro_call` に当たるか、
#   `macro_rules` `!` 名前の直後のもの)か。倒れ方は 2 つある。マクロの括弧の見分けが漏れると誤検知へ倒れる(マクロの括弧と
#   読めなかった括弧、たとえば `macro` で定義したマクロの本体の中の内側の属性・内側の doc コメントを出す)。`opens_macro_call` が
#   読む `rust-lexical.sh` の `rust_keyword` の一覧からキーワードが漏れると見逃しへ倒れる(漏れた語の `!` の後ろの括弧をマクロの
#   呼び出しの括弧と読み、中を読まない。例は `rust-lexical.sh` の冒頭の使う側の一覧の driver-public-api.sh の項)
# - `is_field_list_at(o, parent)`: 字句の列の o の `{` が、項目として読む struct / union / enum のフィールドの並び(冒頭の違反の
#   行の決まり)か。`field_list` の印があるか、parent(o を直に囲む開き括弧の位置。無ければ 0)が `enum_body` の印を持ち、o の直前の
#   字句が識別子かキーワードなら真
# - `inner_attribute_out_of_place_line(k, leading)`: 字句の列の k から始まる内側の属性が場違いならその `#` の行。leading(k の
#   手前までが `{` の先頭の区間の中か)が真で、k に外側の doc コメントが無ければ場違いでない。k が内側の属性でないか、場違いで
#   なければ 0
# - `in_run_after_reporting(ln, in_run)`: ln(場違いな内側の属性・内側の doc コメントの行。無ければ 0)が 0 でなく、in_run(内側の
#   属性・内側の doc コメントの並びの中か)が偽なら、その行に「項目でない字句 」を出す。出した後に並びの中か(in_run が真か、ln が
#   0 でなければ 1)を返す
# - `in_run_after_docs_at(k, leading, in_run)`: 字句の列の k の直前の doc コメント(`rust-tokens.sh` の `doc_count`・`doc_is_inner`・
#   `doc_start_line`)を読んだ順に見て、外側の doc コメントで並びを切り(in_run を偽にし、それより後ろを `{` の先頭の区間より
#   後ろと読む)、外側の doc コメントを挟まずに続く内側の doc コメントのまとまり(`last_same_kind_doc_at`)ごとに、最後のものの
#   始まりの行を `in_run_after_reporting` へ渡す。leading(k の手前までが `{` の先頭の区間の中か)が真で、まだ外側の doc コメントを見て
#   いなければ、まとまりは場違いでなく、行の代わりに 0 を渡す。見終えた後の in_run を返す。k に doc コメントが無ければ in_run を返す
# - `report_inner_outside_item_lists()`: 字句の列を先頭から括弧の段を数えて読み、場違いな内側の doc コメント
#   (`in_run_after_docs_at`)と内側の属性(`inner_attribute_out_of_place_line`)の行に、内側の属性・内側の doc コメントの
#   並び 1 つにつき 1 件だけ「項目でない字句 」を出す(`in_run_after_reporting`。行は冒頭の決まりのとおり)。位置ごとに、
#   doc コメントを読んだ順に見る(`in_run_after_docs_at`)→ 内側の属性を見る、の順に読む。`item_head_end` の範囲と、項目の
#   並びの閉じ括弧の位置は見ない。属性は丸ごと飛ばし、`opens_macro_body` の括弧は中を飛ばす。`check_tokens` が
#   `report_nested_impls` の後ろに呼ぶ
violations_awk='
BEGIN {
  row_count = split(ENVIRON["DRIVER_PUBLIC_API_EXPOSABLE"], rows, "\n")
  for (r = 1; r <= row_count; r++) add_exposable_row(rows[r])
}
function add_exposable_row(row,   fields) {
  if (row == "") return
  split(row, fields, "\t")
  exposable[fields[1]] = 1
  watched_name[fields[3]] = 1
  binder[fields[3], fields[2]] = 1
  if (fields[4] != "") use_binder[fields[3], fields[2]] = 1
  if (fields[4] != "") watched_name[fields[4]] = 1
}
function bare_name_of(t) { sub(/^r#/, "", t); return t }
function stop_at(k, stops,   t) {
  for (; k < item_list_end; k++) {
    t = tok[k]
    if (index(stops, " " t " ")) return k
    if (is_opener(t)) k = group_end(k)
  }
  return item_list_end
}
function report_unpaired_angle(k) {
  if (unpaired_angle_reported) return
  unpaired_angle_reported = 1
  report_unreadable(tline[k], "閉じない <")
}
function angle_resume_at(k,   e) {
  e = angle_end(k)
  if (e <= ntok) return e
  report_unpaired_angle(k)
  return k
}
function stop_outside_angles(k, stops) {
  stops = stops "< "
  k = stop_at(k, stops)
  while (1) {
    if (tok[k] == "<") { k = stop_at(angle_resume_at(k) + 1, stops); continue }
    if (!opens_macro_call(k)) return k
    k = stop_at(group_end(k) + 1, stops)
  }
}
function continues_path(j) { return tok[j + 1] == "::" && tkind[j + 2] == "I" }
function path_last(j) {
  while (continues_path(j)) j += 2
  return j
}
function path_first_at(k) {
  if (tok[k] == "::") k++
  if (tkind[k] != "I") return 0
  return k
}
function path_last_at(k,   first) {
  first = path_first_at(k)
  if (!first) return 0
  return path_last(first)
}
function spelling_of(j, last,   spelling, m) {
  spelling = ""
  if (tok[j - 1] == "::") spelling = "::"
  for (m = j; m <= last; m++) spelling = spelling tok[m]
  return spelling
}
function is_unchecked_single_name(j, angle_depth,   binds_associated_type) {
  if (tok[j - 1] == "::") return 0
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
  last = path_last(j)
  if (is_opener_after_bang(last + 2)) { report_unreadable(tline[j], "型の位置のマクロ"); return group_end(last + 2) }
  follows_self = tok[j - 1] == "::" && tok[j - 2] == "Self"
  if (follows_self) return last
  unchecked_name = last == j && is_unchecked_single_name(j, angle_depth)
  if (unchecked_name) return j
  spelling = spelling_of(j, last)
  if (!(spelling in exposable)) report(tline[j], spelling)
  return last
}
function check_opaque(j, b,   ends_after_opaque, first, last, spelling, names_keyword_last, names_macro) {
  ends_after_opaque = j + 1 >= b
  first = 0
  if (!ends_after_opaque) first = path_first_at(j + 1)
  last = j
  spelling = tok[j] " "
  if (!ends_after_opaque) spelling = spelling tok[j + 1]
  if (first) { last = path_last(first); spelling = tok[j] " " spelling_of(first, last) }
  names_keyword_last = first && is_keyword(tok[last])
  names_macro = first && !names_keyword_last && opens_macro_call(last + 2)
  if (names_macro) return j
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
    if (opens_opaque) { j = check_opaque(j, b); continue }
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
function is_declarable_name(k) {
  return tkind[k] == "I" && !is_keyword(tok[k])
}
function read_const_generic(k, checked) {
  if (is_declarable_name(k + 1)) { declare_generic(k + 1, checked); return }
  if (checked) report_unreadable(tline[k], "名前の無い const 引数")
}
function read_type_generic(k, checked,   allowed_without_declaring) {
  if (is_declarable_name(k)) { declare_generic(k, checked); return }
  allowed_without_declaring = tkind[k] == "L" || opens_attribute(k)
  if (allowed_without_declaring) return
  if (checked) report_unreadable(tline[k], "名前の無い型引数")
}
function read_generic(k, checked) {
  if (tok[k] == "const") { read_const_generic(k, checked); return }
  read_type_generic(k, checked)
}
function declare_generics(k, checked,   last, depth, expects_name, separates_parameter) {
  if (k >= item_list_end) return k - 1
  if (tok[k] != "<") return k - 1
  last = angle_end(k)
  if (last > ntok) return k - 1
  depth = 1
  expects_name = 1
  for (k++; k < last; k++) {
    if (tok[k] == "<") depth++
    if (tok[k] == ">") depth--
    if (expects_name) read_generic(k, checked)
    separates_parameter = depth == 1 && tok[k] == ","
    expects_name = separates_parameter
    if (is_opener(tok[k])) k = group_end(k)
  }
  return last
}
function is_cfg_test_at(k) {
  return tok[k] == "#" && tok[k + 1] == "[" && tok[k + 2] == "cfg" && tok[k + 3] == "(" && tok[k + 4] == "test" && tok[k + 5] == ")" && tok[k + 6] == "]"
}
function attribute_end(k) {
  if (tok[k + 1] == "!") k++
  return group_end(k + 1)
}
function skip_attributes(k) {
  while (opens_attribute(k)) {
    if (is_cfg_test_at(k)) has_cfg_test = 1
    k = attribute_end(k) + 1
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
function is_plain_qualifier(k,   t) {
  if (tok[k + 1] == "::") return 0
  t = tok[k]
  return t == "unsafe" || t == "safe" || t == "default"
}
function is_const_qualifier(k,   next_word) {
  if (tok[k] != "const") return 0
  next_word = tok[k + 1]
  return next_word == "fn" || next_word == "unsafe" || next_word == "async" || next_word == "extern"
}
function is_abi_string(k) {
  return tkind[k] == "S" && tok[k] == "STR"
}
function extern_block_body_at(k,   b) {
  if (tok[k] != "extern") return 0
  b = k + 1
  if (is_abi_string(b)) b++
  if (tok[b] != "{") return 0
  return b
}
function is_extern_qualifier(k) {
  if (tok[k] != "extern") return 0
  if (extern_block_body_at(k)) return 0
  return is_abi_string(k + 1) || tok[k + 1] == "fn"
}
function skip_qualifiers(k) {
  while (1) {
    if (tok[k] == "async") { async_line = tline[k]; k++; continue }
    if (is_plain_qualifier(k)) { k++; continue }
    if (is_const_qualifier(k)) { k++; continue }
    if (!is_extern_qualifier(k)) return k
    k++
    if (is_abi_string(k)) k++
  }
}
function parse_header(k, checked, stops,   g, e) {
  g = declare_generics(k + 2, checked)
  e = stop_outside_angles(g + 1, stops)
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
    fe = stop_outside_angles(f, " , ) ] } ")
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
  if (tok[e] == "where") { w = stop_outside_angles(e, " { ; "); if (checked) check_region(e + 1, w); e = w }
  if (e >= item_list_end) return e
  if (tok[e] == ";") return e
  if (tok[e] == "(") return parse_tuple_fields(e, checked)
  field_list[e] = 1
  if (checked) return parse_fields(e, !all_fields)
  return group_end(e)
}
function parse_enum(k, checked,   e, b, v, ve, has_fields) {
  e = parse_header(k, checked, " { ")
  if (e >= item_list_end) return e
  field_list[e] = 1
  enum_body[e] = 1
  if (!checked) return group_end(e)
  b = group_end(e)
  for (v = e + 1; v < b; v = ve + 1) {
    v = skip_attributes(v)
    ve = stop_at(v, " , ) ] } ")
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
  enclosing_list_end[b] = item_list_end
  item_list_end = b
  for (k = k + 1; k < b; k++) k = parse_item(k, checked)
  report_doc_at_list_end(k)
  item_list_end = enclosing_list_end[b]
  delete enclosing_list_end[b]
  definition_scope = saved_scope
  return b
}
function parse_trait(k, checked,   e) {
  e = parse_header(k, checked, " { ")
  if (e >= item_list_end) return e
  return parse_items_in(e, checked, 0)
}
function parse_impl(k,   g, e, path_start, path_end, trait_path_end, is_trait_impl) {
  g = declare_generics(k + 1, 1)
  e = stop_outside_angles(g + 1, " { ")
  check_region(k + 1, g + 1)
  path_start = g + 1
  if (tok[path_start] == "!") path_start++
  path_end = path_last_at(path_start)
  if (path_end) path_end++
  trait_path_end = path_end
  if (tok[trait_path_end] == "<") trait_path_end = angle_resume_at(trait_path_end) + 1
  is_trait_impl = path_end > 0 && tok[trait_path_end] == "for"
  if (is_trait_impl) { check_region(path_end, trait_path_end); check_region(trait_path_end + 1, e) }
  if (!is_trait_impl) check_region(g + 1, e)
  if (e >= item_list_end) return e
  return parse_items_in(e, 1, 0)
}
function joined_path(prefix, name) {
  if (prefix == "") return name
  return prefix "::" name
}
function last_segment_of(p) { sub(/.*::/, "", p); return p }
function check_use_leaf(ln, leaf, bound, use_path, checked,   rebinds, reexports_unlisted) {
  rebinds = (bound in watched_name) && !((bound, use_path) in use_binder)
  if (rebinds) report(ln, "許可表と違うパスへ結んだ名前 " bound)
  if (!checked) return
  reexports_unlisted = !(bound in exposable)
  if (reexports_unlisted) report(ln, leaf)
}
function parse_use(k, checked,   e, j, t, prefix, depth, prefixes, leaf, use_path, bound, follows_as, ends_after_as, binds_after_as) {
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
    follows_as = tok[j + 1] == "as"
    ends_after_as = follows_as && j + 2 >= item_list_end
    binds_after_as = follows_as && !ends_after_as
    if (binds_after_as) { bound = tok[j + 2]; j += 2 }
    if (ends_after_as) { bound = ""; j++ }
    if (bound == "_") continue
    check_use_leaf(tline[j], leaf, bare_name_of(bound), use_path, checked)
  }
  return e
}
function parse_const(k, checked,   e, colon) {
  e = stop_at(k, " ; ")
  if (!checked) return e
  colon = stop_at(k, " : ; ")
  if (colon < e) check_region(colon + 1, stop_outside_angles(colon, " = ; "))
  return e
}
function parse_type_alias(k) { return parse_header(k, 1, " ; ") }
function parse_mod(k,   name, mod_path, guarded, names_test_path, unguarded_test_mod, saved_prefix, saved_depth, b) {
  if (k + 1 >= item_list_end) return item_list_end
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
  if (k >= ntok) return
  name = bare_name_of(tok[k + 1])
  if (!(name in watched_name)) return
  if ((name, "driver") in binder) { all_fields = 1; return }
  report(tline[k], "許可表の名前を定義した項目 " name)
}
function starts_struct(k,   names_union, ends_at_union) {
  if (tok[k] == "struct") return 1
  names_union = tok[k] == "union" && tkind[k + 1] == "I"
  ends_at_union = tok[k] == "union" && k + 1 == item_list_end
  return names_union || ends_at_union
}
function starts_extern_crate(k) { return tok[k] == "extern" && tok[k + 1] == "crate" }
function parse_extern_block(k, checked) { return parse_items_in(extern_block_body_at(k), checked, definition_scope) }
function is_inside_bangless_path(k) {
  if (k < bangless_path_first) return 0
  return k <= bangless_path_last
}
function starts_item_macro(k,   last) {
  if (is_inside_bangless_path(k)) return 0
  last = path_last_at(k)
  if (!last) return 0
  if (tok[last + 1] == "!") return 1
  bangless_path_first = k
  bangless_path_last = last
  return 0
}
function item_macro_end(k,   first, e) {
  first = path_first_at(k)
  report_unreadable(tline[first], "項目の位置のマクロ")
  e = stop_at(k, " ; { ")
  if (tok[e] == "{") return group_end(e)
  return e
}
function report_unended_item(k) {
  if (unreadable_reported) return
  report_unreadable(tline[k], "終わらない項目")
}
function parse_keyword_item(k, checked,   t) {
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
  if (extern_block_body_at(k)) return parse_extern_block(k, checked)
  if (starts_item_macro(k)) return item_macro_end(k)
  if (is_closer(t)) return k
  report_unreadable(tline[k], "項目でない字句 " t)
  if (is_opener(t)) return group_end(k)
  return k
}
function opens_inner_attribute(k) { return opens_attribute(k) && tok[k + 1] == "!" }
function is_item_list_head_at(k) { return k == 1 || ((k - 1) in item_list) }
function last_same_kind_doc_at(k, j) {
  for (; j < doc_count[k]; j++) if (doc_is_inner[k, j + 1] != doc_is_inner[k, j]) break
  return j
}
function out_of_place_doc_line_at(k, leading, outer_in_place,   j, last, is_outer, out_of_place) {
  if (!(k in doc_count)) return 0
  for (j = 1; j <= doc_count[k]; j = last + 1) {
    last = last_same_kind_doc_at(k, j)
    is_outer = !doc_is_inner[k, j]
    out_of_place = is_outer ? !outer_in_place : !leading
    if (out_of_place) return doc_start_line[k, last]
    if (is_outer) leading = 0
  }
  return 0
}
function inner_doc_out_of_place_line(k, leading) { return out_of_place_doc_line_at(k, leading, 1) }
function doc_line_at(k) { return out_of_place_doc_line_at(k, 0, 0) }
function first_doc_line_between(a, k,   ln) {
  for (a++; a <= k; a++) {
    ln = doc_line_at(a)
    if (ln) return ln
  }
  return 0
}
function out_of_place_line_before_keyword(a, k,   leading, ln) {
  leading = is_item_list_head_at(a)
  for (;; a = attribute_end(a) + 1) {
    ln = inner_doc_out_of_place_line(a, leading)
    if (ln) return ln
    if (a in outer_doc_line) leading = 0
    if (a >= k) return 0
    if (!opens_attribute(a)) return first_doc_line_between(a, k)
    if (!opens_inner_attribute(a)) { leading = 0; continue }
    if (!leading) return tline[a]
  }
}
function report_out_of_place_before_keyword(a, k,   ln) {
  ln = out_of_place_line_before_keyword(a, k)
  if (ln) report_unreadable(ln, "項目でない字句 ")
}
function is_inner_attribute_run(a, b) {
  for (; a < b; a = attribute_end(a) + 1) {
    if (a in outer_doc_line) return 0
    if (!opens_inner_attribute(a)) return 0
  }
  if (b in outer_doc_line) return 0
  return a == b
}
function line_before_list_end() {
  if (item_list_end in outer_doc_line) return outer_doc_line[item_list_end]
  return tline[item_list_end - 1]
}
function list_end_line_at(a,   ln) {
  ln = out_of_place_line_before_keyword(a, item_list_end)
  if (ln) return ln
  return line_before_list_end()
}
function has_doc_to_report_at_list_end(k) {
  if (is_item_list_head_at(k)) return (k in outer_doc_line)
  return (k in doc_count)
}
function report_doc_at_list_end(k,   reports_doc) {
  reports_doc = k == item_list_end && has_doc_to_report_at_list_end(k)
  if (reports_doc) report_unreadable(list_end_line_at(k), "項目でない字句 ")
}
function report_list_end_without_item(   inner_attributes_only) {
  inner_attributes_only = is_item_list_head_at(item_start) && is_inner_attribute_run(item_start, item_list_end)
  if (inner_attributes_only) return
  report_unreadable(list_end_line_at(item_start), "項目でない字句 ")
}
function parse_item_body(k, inside_checked,   checked, last) {
  has_cfg_test = 0
  async_line = 0
  all_fields = 0
  is_pub = 0
  item_start = k
  k = skip_attributes(k)
  k = skip_visibility(k)
  k = skip_qualifiers(k)
  item_head_end[item_start] = k
  if (k >= item_list_end) { report_list_end_without_item(); return k }
  report_out_of_place_before_keyword(item_start, k)
  checked = is_pub || inside_checked
  last = parse_keyword_item(k, checked)
  if (last >= item_list_end) report_unended_item(k)
  return last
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
function opens_macro_body(k,   defines_macro) {
  if (opens_macro_call(k)) return 1
  defines_macro = k > 3 && tok[k - 3] == "macro_rules" && tok[k - 2] == "!" && tkind[k - 1] == "I"
  return defines_macro
}
function is_field_list_at(o, parent) {
  if (o in field_list) return 1
  if (!(parent in enum_body)) return 0
  return tkind[o - 1] == "I"
}
function inner_attribute_out_of_place_line(k, leading,   allowed_at_head) {
  if (!opens_inner_attribute(k)) return 0
  allowed_at_head = leading && !(k in outer_doc_line)
  if (allowed_at_head) return 0
  return tline[k]
}
function in_run_after_reporting(ln, in_run,   reports_line, stays_in_run) {
  reports_line = ln && !in_run
  if (reports_line) report_unreadable(ln, "項目でない字句 ")
  stays_in_run = in_run || ln != 0
  return stays_in_run
}
function in_run_after_docs_at(k, leading, in_run,   j, last) {
  if (!(k in doc_count)) return in_run
  for (j = 1; j <= doc_count[k]; j = last + 1) {
    last = last_same_kind_doc_at(k, j)
    if (!doc_is_inner[k, j]) { leading = 0; in_run = 0; continue }
    in_run = in_run_after_reporting(leading ? 0 : doc_start_line[k, last], in_run)
  }
  return in_run
}
function report_inner_outside_item_lists(   k, sp, opener, leading, in_run, skip_end, at_list, ends_list, checks_position, ends_run, pops_bracket) {
  sp = 0
  opener[0] = 0
  leading = 0
  in_run = 0
  skip_end = 0
  for (k = 1; k <= ntok; k++) {
    if (k in item_head_end) skip_end = item_head_end[k]
    at_list = sp == 0 || (opener[sp] in item_list)
    ends_list = at_list && sp > 0 && is_closer(tok[k])
    checks_position = k > skip_end && !ends_list
    if (checks_position) in_run = in_run_after_docs_at(k, leading, in_run)
    if (checks_position) in_run = in_run_after_reporting(inner_attribute_out_of_place_line(k, leading), in_run)
    ends_run = !opens_inner_attribute(k)
    if (ends_run) { leading = 0; in_run = 0 }
    if (opens_attribute(k)) { k = attribute_end(k); continue }
    pops_bracket = is_closer(tok[k]) && sp > 0
    if (pops_bracket) { sp--; continue }
    if (!is_opener(tok[k])) continue
    if (opens_macro_body(k)) { k = group_end(k); continue }
    leading = tok[k] == "{" && !(k in item_list) && !is_field_list_at(k, opener[sp])
    sp++
    opener[sp] = k
  }
}
function is_checked_file(p) { return is_listed_place(p) && !is_test_file_path(p) }
function check_tokens(   k) {
  split("", item_list); split("", generic); split("", item_head_end); split("", field_list); split("", enum_body)
  generic_count = 0
  unpaired_angle_reported = 0
  cfg_test_depth = 0
  bangless_path_first = 1
  bangless_path_last = 0
  mod_prefix = path
  sub(/\.rs$/, "/", mod_prefix)
  if (mod_prefix ~ /(^|\/)(mod|lib|main)\/$/) sub(/[^\/]+\/$/, "", mod_prefix)
  definition_scope = 1
  item_list_end = ntok + 1
  for (k = 1; k < item_list_end; k++) k = parse_item(k, 0)
  report_doc_at_list_end(k)
  report_nested_impls()
  report_inner_outside_item_lists()
}
'

scan="$(LISTED_PLACES="$io_places" DRIVER_PUBLIC_API_EXPOSABLE="$exposable_table" \
  RUST_TOKENS_WHITESPACE="$rustc_whitespace_pattern" LC_ALL=C \
  awk_rs_files_under "$root/crates" "$test_file_path_awk$listed_place_awk$rust_lexical_awk$rust_tokens_awk$rust_token_check_awk$violations_awk")"
scan_status=$?
[ "$scan_status" -eq 0 ] || exit_unavailable "$root/crates の走査に失敗しました(終了コード $scan_status)"

violations="$(printf '%s' "$scan" | LC_ALL=C sort)" || exit_unavailable "違反の行を並べ替えられませんでした"

[ -z "$violations" ] && exit 0
printf '%s\n' "$heading" "$violations"
exit 1
