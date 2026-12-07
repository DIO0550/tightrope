#!/usr/bin/env bash
#
# 3 つ以上の条件を論理演算子でつないだ式の検査(`chained-conditions.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`。cargo は走らせない)、検査を走らせる。どのケースも `place_tree` が
# 置く木(条件をつないだ式の無い `crates/infrastructure/src/lib.rs` と、空の `crates/infrastructure/tests/fixtures`)に手を
# 入れて組む。多くのケースは `crates/infrastructure/src/r1.rs` に形を置き(`place_case`)、違反の行は `r1` の行で書く。
# 対照の 1 行(`control_line`)は、`place_control` が置く `crates/infrastructure/src/control.rs` の 1 行目。
# 1 ケースの判定の綴りと、それをどう照らすかは `cases-allowlist.sh` の `decision_of`。期待の違反の行は、このファイルに直に書く。
# 走らせ方は、ケースの `run_case` / `run_unavailable_case` の後ろに渡すコマンド(多くは根を引数に渡す `run_with_root`)。
# 例外は D1 と E2〜E6 で、D1 は根をカレントにして引数なしで呼び(`run_in_root`)、E2 は失敗する awk を、E3 は失敗する sort を
# PATH の先頭に置いて、E4〜E6 は隣の lib を 1 つ消した検査の写し(`script_copy_of`)を呼ぶ。
# 見出し「通す形」と「見ない形」の下のケースは、その形と同じ木に置いた対照の 1 行だけが出る `deny`(P13 だけは、違反の無い
# 木で何も出さない `pass`)。見出し「落とす側へ倒した代償」の下のケースは、検査が 3 つ以上と読んで出す `deny`。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。
#
# 使い方: bash harness/githooks/lib/chained-conditions-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$here/../../.." && pwd)"
script="$here/chained-conditions.sh"

source "$repo_root/.claude/hooks/lib/cases-report.sh"
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh"
source "$here/cases-allowlist.sh"

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT

tree="$work/tree"

# 検査が違反を報告するときの見出し(続く `(&& / ||)` まで書くと、`grep -E` は括弧をグループ、`||` を空の選択肢と読み、
# 見出しに当たらない)。
heading='^3 つ以上の条件を論理演算子'

# 木の infrastructure の crate のディレクトリ。
infrastructure="$tree/crates/infrastructure"

# 多くのケースが形を置くファイルの、根からのパス。
r1='crates/infrastructure/src/r1.rs'

# `place_control` が置く対照を報告する行。
control_line='crates/infrastructure/src/control.rs:1: 3 つ以上の条件をつないだ式'

# 前のケースの木を消し、条件をつないだ式の無い infrastructure を置く。
place_tree() {
  rm -rf "$tree" || return 1
  mkdir -p "$infrastructure/src" "$infrastructure/tests/fixtures" || return 1
  printf 'pub mod control;\npub mod r1;\n' >"$infrastructure/src/lib.rs"
}

# 3 つの条件をつないだ式を `control.rs` の 1 行目に置く(報告は `control_line`)。
place_control() {
  printf 'fn control() -> bool { a && b && c }\n' >"$infrastructure/src/control.rs"
}

# `r1.rs` を置く。中身は標準入力から読んだもの。
place_case() {
  place_file_under "$infrastructure/src" r1.rs
}

# 落とす形

place_tree || exit 1
place_case <<<'fn r() -> bool { a && b && c }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" 'R1 && で 3 つの条件をつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() -> bool { a || b || c }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" 'R2 || で 3 つの条件をつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() -> bool { a && (b || c) }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" \
  'R3 グループの括弧の中の条件も同じ式に数え、a && (b || c) を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> bool { a && !(b || c) }
fn s() -> bool { return !(a && b) && c; }
RS
run_case deny "$r1:1: 3 つ以上の条件をつないだ式"$'\n'"$r1:2: 3 つ以上の条件をつないだ式" \
  'R4 否定の !(…) の中の条件も同じ式に数え、a && !(b || c) と return !(a && b) && c を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() {
    let x =
        a
        && b
        && c
    ;
}
RS
run_case deny "$r1:4: 3 つ以上の条件をつないだ式" \
  'R5 複数の行にわたる式は、1 つ目の && の行で出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() { assert!(a && b && c); }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" \
  'R6 マクロの呼び出しの引数(assert!(a && b && c))の中で 3 つつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r(v: &[bool]) -> bool { v.iter().any(|x| *x && a && b) }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" \
  'R7 引数のあるクロージャの本体(|x| *x && a && b)で 3 つつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() { let f = || a && b && c; }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" \
  'R8 引数の無いクロージャの || は数えず、その本体(|| a && b && c)の 3 つを出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'const C: bool = A && B && D;' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" 'R9 const の初期化式で 3 つつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r(o: Option<u8>) { if let Some(x) = o && a && b {} }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" \
  'R10 let chain(if let Some(x) = o && a && b)を 3 つの条件と数えて出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() { if x {} else if a && b && c {} }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" 'R11 else if の条件で 3 つつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r(n: u8) -> u8 { match n { 0 if a && b && c => 1, _ => 2 } }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" 'R12 match のガードで 3 つつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
async fn r() -> bool { f().await && a && b }
fn s() -> bool { true && false && a }
fn t(&self) -> bool { self && a && b }
RS
run_case deny "$r1:1: 3 つ以上の条件をつないだ式"$'\n'"$r1:2: 3 つ以上の条件をつないだ式"$'\n'"$r1:3: 3 つ以上の条件をつないだ式" \
  'R13 キーワードの .await・true・false・self の後ろの && を二項と数え、3 つつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> Option<bool> { Some(o? && a && b) }
fn s() -> bool { v[0] && a && b }
fn t() -> bool { f() && a && b }
RS
run_case deny "$r1:1: 3 つ以上の条件をつないだ式"$'\n'"$r1:2: 3 つ以上の条件をつないだ式"$'\n'"$r1:3: 3 つ以上の条件をつないだ式" \
  'R14 ?・]・) の後ろの && を二項と数え、3 つつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> bool { x == 1 && y == "s" && b }
fn s() -> bool { x == 'c' && y == 1.5 && b }
RS
run_case deny "$r1:1: 3 つ以上の条件をつないだ式"$'\n'"$r1:2: 3 つ以上の条件をつないだ式" \
  'R15 数・文字列・文字のリテラルの後ろの && を二項と数え、3 つつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$infrastructure/src/r1" || exit 1
printf 'fn r() -> bool { a && b && c }\n' >"$infrastructure/src/r1/tests.rs" || exit 1
printf 'fn r() -> bool { a && b && c }\n' >"$infrastructure/tests/r1.rs" || exit 1
run_case deny $'crates/infrastructure/src/r1/tests.rs:1: 3 つ以上の条件をつないだ式\ncrates/infrastructure/tests/r1.rs:1: 3 つ以上の条件をつないだ式' \
  'R16 単体テスト(src/r1/tests.rs)と結合テスト(tests/r1.rs)の 3 つつないだ式も出す' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$tree/crates/added/src" || exit 1
printf 'fn r() -> bool { a && b && c }\n' >"$tree/crates/added/src/lib.rs" || exit 1
run_case deny 'crates/added/src/lib.rs:1: 3 つ以上の条件をつないだ式' \
  'R17 実物の workspace に無い名前の crate(crates/added/src)の 3 つつないだ式も出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() { let x = a && b && c; let y = d || e || f; }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" \
  'R18 1 行に 3 つつないだ式が 2 つあっても、その行を 1 行だけ出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> bool { a && /* ; */ b && c }
fn s() -> bool {
    a && b // ,
        && c
}
RS
run_case deny "$r1:1: 3 つ以上の条件をつないだ式"$'\n'"$r1:3: 3 つ以上の条件をつないだ式" \
  'R19 ブロックコメントの中の ; と行末のコメントの中の , で式を区切らず、3 つつないだ式を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() -> bool { r#match && a && b }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" \
  'R20 生の識別子 r#match をキーワードの match と読まず、その後ろの && を二項と数えて出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() { if (a || b) && c {} }
fn s() -> bool { return (a && b) || c; }
fn t() { while (a && b) || c {} }
RS
run_case deny "$r1:1: 3 つ以上の条件をつないだ式"$'\n'"$r1:2: 3 つ以上の条件をつないだ式"$'\n'"$r1:3: 3 つ以上の条件をつないだ式" \
  'R21 キーワード(if・return・while)のすぐ後ろの ( をグループの括弧と読み、中の条件も同じ式に数えて出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> bool {
    x
    && (|| a
        && b
        && c)()
}
fn s() -> bool {
    x
    && (if a
        && b
        && c { d } else { e })
}
RS
run_case deny "$r1:4: 3 つ以上の条件をつないだ式"$'\n'"$r1:10: 3 つ以上の条件をつないだ式" \
  'R22 クロージャの頭(||)と if で始まるグループの括弧の中を別の式に数え、中で 3 つつないだ式を中の 1 つ目の && の行で出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
run_case deny "$control_line" 'D1 引数なしで呼ぶと、カレントディレクトリを根として検査する' run_in_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn p() -> bool { f(- a) }
fn r() -> bool { ; x && (y) && z }
RS
place_file_under "$infrastructure/src" r2.rs <<'RS' || exit 1
fn r() -> bool { x && (y) && z }
fn p() -> bool { f(a) }
RS
run_case deny "$r1:2: 3 つ以上の条件をつないだ式"$'\n'"crates/infrastructure/src/r2.rs:1: 3 つ以上の条件をつないだ式" \
  'R23 前のファイルの括弧の対を次のファイルへ持ち越さず、どちらのファイルの x && (y) && z も出す' run_with_root "$tree"

# 通す形

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p() -> bool { a && b }
fn q() -> bool { a || b }
RS
run_case deny "$control_line" 'P1 条件が 2 つの式(a && b と a || b)は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p() -> bool { f(a && b) && c }
fn q() -> Self { Self(a && b) && c }
fn r() -> bool { m!(a && b) && c }
fn s() -> bool { g()(a && b) && c }
fn t() -> bool { h[0](a && b) && c }
RS
run_case deny "$control_line" \
  'P2 関数・Self・マクロ・呼び出しの結果・添字の結果の呼び出しの引数は別の式に数え、外が 2 つ・引数が 2 つの式は出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p(v: &[bool]) -> bool { v.iter().all(|x| *x && a) && b }
fn q() -> bool { g(|| a && b) || c }
RS
run_case deny "$control_line" \
  'P3 呼び出しの引数に置いたクロージャの本体は別の式に数え、外が 2 つ・本体が 2 つの式は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() -> bool { x && [a && b][0] }' || exit 1
run_case deny "$control_line" 'P4 配列の中は別の式に数え、x && [a && b][0] は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { if a && b { c && d } else if e && f { g && h } }' || exit 1
run_case deny "$control_line" \
  'P5 ブロックの前で式を終え、ブロックの中は別の式に数えて、if a && b { c && d } else if e && f { g && h } は出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p(n: u8) -> bool { match n { 0 if a && b => c && d, _ if e && f => g } }' || exit 1
run_case deny "$control_line" \
  'P6 match の => と , で式を終え、ガードと腕に 2 つずつの式は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { let x = a && b; let y = c && d; }' || exit 1
run_case deny "$control_line" 'P7 ; で式を終え、let x = a && b; let y = c && d; は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p() -> bool { x == &&y && z }
fn q() { let f = |&&x: &&bool| x && a; }
fn r() { let f = move || a && b; }
fn s() -> bool { a && b == c as &&u8 }
fn t() -> bool { a && v == Vec::<&&u8>::new() }
fn u<'a>() -> bool { a && b == c as &'a &&u8 }
RS
run_case deny "$control_line" \
  'P8 参照の &&・型の &&・引数の無いクロージャの || を論理演算子と数えず、2 つの式は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p() -> bool { a & &b && c }
fn q() -> bool { a & b && c | d }
RS
run_case deny "$control_line" \
  'P9 & & と離した 2 つの & と、ビット演算の & / | を論理演算子と数えず、2 つの式は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
//! a && b && c
// a && b && c
/* a && b && c */
/// a && b && c
const S: &str = "a && b && c";
const R: &str = r#"a && b && c"#;
RS
run_case deny "$control_line" \
  'P10 doc・コメント・文字列・raw 文字列の中の a && b && c は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
mkdir -p "$infrastructure/tests/fixtures/project/src" || exit 1
printf 'fn f() -> bool { a && b && c }\n' >"$infrastructure/tests/fixtures/sample.rs" || exit 1
printf 'fn f() -> bool { a && b && c }\n' >"$infrastructure/tests/fixtures/project/src/lib.rs" || exit 1
run_case deny "$control_line" \
  'P11 crate の tests/fixtures の下(fixtures/sample.rs・fixtures/project/src/lib.rs)は照らさず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
mkdir -p "$tree/src" || exit 1
printf 'fn f() -> bool { a && b && c }\n' >"$tree/outside.rs" || exit 1
printf 'fn f() -> bool { a && b && c }\n' >"$tree/src/lib.rs" || exit 1
printf 'fn f() -> bool { a && b && c }\n' >"$infrastructure/src/sample.rs.txt" || exit 1
printf 'fn f() -> bool { a && b && c }\n' >"$infrastructure/README.md" || exit 1
run_case deny "$control_line" \
  'P12 <根>/crates の外の .rs(outside.rs・src/lib.rs)と .rs 以外のファイル(.rs.txt・.md)は照らさず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn p() -> bool { a && b }' || exit 1
run_case pass '' 'P13 3 つ以上の条件をつないだ式の無い木なら exit 0 で何も出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { let t = (a && b, c && d); let s = S { x: a && b, y: c && d }; }' || exit 1
run_case deny "$control_line" \
  'P14 タプルと構造体の式の , で式を終え、要素とフィールドに 2 つずつの式は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'const S: &CStr = cr#"a" && b && c"#;' || exit 1
run_case deny "$control_line" 'P15 C の raw 文字列(cr#"…"#)の中の && は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p01() -> bool { g(|| a && b) }
fn p02() { let v = [|| a && b]; }
fn p03() -> impl Fn() -> bool { || a && b }
fn p04() -> bool { f(x, || a && b) }
fn p05() { x; || a && b; }
fn p06() -> S { S { f: || a && b } }
fn p07() { let f = || a && b; }
fn p08() -> bool { !&&a == b && c }
fn p09() { let f: &dyn Fn() -> bool = &|| a && b; }
fn p10() { let f = |x: bool| || x && b; }
fn p11() -> bool { a < &&b && c }
fn p12() -> bool { a > &&b && c }
fn p13() -> bool { a + &&b == c && d }
fn p14() -> bool { a - &&b == c && d }
fn p15() -> bool { **&&a && b }
fn p16() -> bool { a / &&b == c && d }
fn p17() -> bool { a % &&b == c && d }
fn p18() -> bool { a ^ &&b == c && d }
fn p19(r: &&bool) { if let x @ &&true = r && c {} }
fn p20() { let r = a..&&b && c; }
fn p21() -> bool { a && f == g as fn() -> &&u8 }
fn p22() -> bool { a == &&&&b && c }
fn p23() { let f = || || a && b; }
RS
run_case deny "$control_line" \
  'P16 記号( ( [ { , ; : = ! & | < > + - * / % ^ @ . -> && || )のすぐ後ろの && / || を単項と読み、二項が 1 つの式は出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p01() -> bool { a == b as &&u8 && c }
fn p02() { let f = async || a && b; }
fn p03() { let f = loop { break || a && b; }; }
fn p04() -> bool { a && p == q as *const &&u8 }
fn p05() { for &&x in a && b {} }
fn p06() { if &&a == b && c {} }
fn p07() { for x in &&a && b {} }
fn p08(r: &&bool) { if let &&x = r && c {} }
fn p09() { match &&a == b && c { _ => {} } }
fn p10() { let f = move || a && b; }
fn p11() { let r = &mut &&a && b; }
fn p12() { return || a && b; }
fn p13() { while &&a == b && c {} }
RS
run_case deny "$control_line" \
  'P17 キーワード(as async break const for if in let match move mut return while)のすぐ後ろの && / || を単項と読み、二項が 1 つの式は出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() -> bool { r#match(a && b) && c }' || exit 1
run_case deny "$control_line" \
  'P18 生の識別子 r#match の後ろの ( を呼び出しの括弧と読み、外が 2 つ・引数が 2 つの式は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p1() -> bool { a && (|| b && c)() }
fn p2() -> bool { a && (if b && c { d } else { e }) }
fn p3() -> bool { a && (|x| x && c)(b) }
fn p4() -> bool { a && (move || b && c)() }
fn p5() -> bool { a && (match b && c { _ => d }) }
fn p6() -> bool { a && (while b && c {}) == () }
RS
run_case deny "$control_line" \
  'P19 中の最初の字句が | ・ || ・ move ・ if ・ match ・ while のグループの括弧は別の式に数え、外が 2 つ・中が 2 つの式は出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
pub fn u<'r#x>(a: bool, b: &'r#x &'r#x &'r#x u8, c: &'r#x &'r#x &'r#x u8) -> bool { a && b == c as &'r#x &&u8 }
RS
run_case deny "$control_line" \
  "P20 生のライフタイム 'r#x の後ろの && を単項と読み、二項が 1 つの式は出さず、対照の 1 行だけを出す" run_with_root "$tree"

# 見ない形

place_tree && place_control || exit 1
place_case <<<'fn m() -> bool { a && { b } && c }' || exit 1
run_case deny "$control_line" \
  'M1 ブロックの式を被演算子に置いた a && { b } && c は、{ で式を終えるので出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn m() -> bool { a && S { x: 1 } == s && c }' || exit 1
run_case deny "$control_line" \
  'M2 構造体の式を被演算子に置いた a && S { x: 1 } == s && c は、{ で式を終えるので出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn m() -> bool { a && f::<A, B>() && c }' || exit 1
run_case deny "$control_line" \
  'M3 型引数の中の , (a && f::<A, B>() && c)で式を終えるので出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn m() -> bool { a && b == PhantomData::<u8> && c }' || exit 1
run_case deny "$control_line" \
  'M4 > の直後の && (a && b == PhantomData::<u8> && c)は単項と読むので出さない' run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn m() -> bool { a && b && c }\n' >"$tree/linked.rs" || exit 1
ln -s "$tree/linked.rs" "$infrastructure/src/linked.rs" || exit 1
run_case deny "$control_line" \
  'M5 crates の下のシンボリックリンク(src/linked.rs)の先は照らさず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn m() -> bool { a && b && c }\n' >"$infrastructure/tests/fixtures/main.rs" || exit 1
printf 'fn m() -> bool { a && b && c }\n' >"$infrastructure/tests/fixtures/mod.rs" || exit 1
run_case deny "$control_line" \
  'M6 tests/fixtures の直下の main.rs と mod.rs は照らさず(folder-deps.sh が落とす)、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn m() -> bool { a && (b, c) == t && d }' || exit 1
run_case deny "$control_line" \
  'M7 グループの中の , (a && (b, c) == t && d)で式を終えるので出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
/// ```
/// assert!(a && b && c);
/// ```
fn m() {}
RS
run_case deny "$control_line" \
  'M8 doc のコードブロック(doctest)の中の a && b && c は照らさず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
printf "const C: char = '';\n" >"$infrastructure/tests/fixtures/sample.rs" || exit 1
run_case deny "$control_line" \
  "M9 crate の tests/fixtures の下(fixtures/sample.rs)は字句に分けず、読めない ' も出さずに対照の 1 行だけを出す" run_with_root "$tree"

# 落とす側へ倒した代償

place_tree || exit 1
place_case <<<'fn o() -> bool { (a && b) == (c && d) }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" \
  'O1 比較の両辺に置いた 2 つの鎖((a && b) == (c && d))を 1 つの式と数えて出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn o() -> bool { f::<T>(a && b) && c }' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式" \
  'O2 ターボフィッシュの呼び出し(f::<T>(a && b) && c)の括弧をグループと読み、3 つと数えて出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn o() {
    if c {}
    || x && y;
}
RS
run_case deny "$r1:3: 3 つ以上の条件をつないだ式" \
  'O3 ; の無い if c {} の次の行の引数の無いクロージャ(|| x && y)の || を二項と読み、3 つと数えて出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn o() -> bool { x || if b && c { d } else { e } }
fn p() -> bool { a == (x || if b && c { d } else { e }) }
RS
run_case deny "$r1:1: 3 つ以上の条件をつないだ式"$'\n'"$r1:2: 3 つ以上の条件をつないだ式" \
  'O4 グループの括弧の頭以外に置いた if の条件(x || if b && c …)を外と同じ式に数え、3 つと数えて出す' run_with_root "$tree"

# 読めない形

place_tree || exit 1
place_case <<'RS' || exit 1
const S: &str = "x;
fn f() {}
RS
run_case deny "$r1:2: 読めない形(閉じない文字列かコメント)" \
  'U1 閉じない文字列は、ファイルの最後の行に 読めない形(閉じない文字列かコメント)を出す' run_with_root "$tree"

place_tree || exit 1
printf 'fn a() {}\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(余分な閉じ括弧)" \
  'U2 余分な } は、その行に 読めない形(余分な閉じ括弧)を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn a() {
    if b {
        c();
RS
run_case deny "$r1:1: 読めない形(閉じない括弧)" \
  'U3 閉じない { は、閉じていない開き括弧のうち一番外側のものの行に 読めない形(閉じない括弧)を出す' run_with_root "$tree"

place_tree || exit 1
printf "fn a() {}\nconst C: char = '';\n" | place_case || exit 1
run_case deny "$r1:2: 読めない形(文字)" \
  "U4 文字にもライフタイムにも読めない ' は、その行に 読めない形(文字)を出す" run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn q() { g[x && (y) && z ; ; ; ; h(- - - a)' || exit 1
place_file_under "$infrastructure/src" r2.rs <<<'fn p() { f(- - - a) } fn q() { g[x && (y) && z' || exit 1
run_case deny "$r1:1: 3 つ以上の条件をつないだ式"$'\n'"$r1:1: 読めない形(閉じない括弧)"$'\n'"crates/infrastructure/src/r2.rs:1: 3 つ以上の条件をつないだ式"$'\n'"crates/infrastructure/src/r2.rs:1: 読めない形(閉じない括弧)" \
  'U5 閉じない括弧のあるファイルの括弧の対を次のファイルへ持ち越さず、どちらのファイルの x && (y) && z と 読めない形(閉じない括弧)も出す' run_with_root "$tree"

place_tree || exit 1
printf 'fn a() { } }\n}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(余分な閉じ括弧)"$'\n'"$r1:2: 読めない形(余分な閉じ括弧)" \
  'U6 余分な } が 2 つの行にあれば、どちらの行にも 読めない形(余分な閉じ括弧)を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'} fn a() {' || exit 1
run_case deny "$r1:1: 読めない形(余分な閉じ括弧)"$'\n'"$r1:1: 読めない形(閉じない括弧)" \
  'U7 余分な } の後ろに閉じない { が残れば、読めない形(余分な閉じ括弧)と 読めない形(閉じない括弧)の両方を出す' run_with_root "$tree"

# 検査できない

place_tree || exit 1
rm -rf "$tree/crates" || exit 1
run_unavailable_case '^chained-conditions: .*crates はディレクトリではありません' 'E1 <根>/crates が無ければ検査できない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^chained-conditions: .*走査に失敗' \
  'E2 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
failing_sort_prefix="$(failing_program_path_prefix "$work" sort)" || exit 1
run_unavailable_case '^chained-conditions: .*走査に失敗' \
  'E3 sort が落ちれば、違反の行があっても走査に失敗したことを出して検査できない' \
  env PATH="$failing_sort_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
copied_script="$(script_copy_of "$work/no-test-file-path")" || exit 1
rm -f "$work/no-test-file-path/test-file-path.sh" || exit 1
run_unavailable_case '^chained-conditions: .*test-file-path\.sh を読み込めません' \
  'E4 隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない' bash "$copied_script" "$tree"

place_tree && place_control || exit 1
copied_script="$(script_copy_of "$work/no-rust-lexical")" || exit 1
rm -f "$work/no-rust-lexical/rust-lexical.sh" || exit 1
run_unavailable_case '^chained-conditions: .*rust-lexical\.sh を読み込めません' \
  'E5 隣の rust-lexical.sh を読み込めなければ、そのことを出して検査できない' bash "$copied_script" "$tree"

place_tree && place_control || exit 1
copied_script="$(script_copy_of "$work/no-rust-tokens")" || exit 1
rm -f "$work/no-rust-tokens/rust-tokens.sh" || exit 1
run_unavailable_case '^chained-conditions: .*rust-tokens\.sh を読み込めません' \
  'E6 隣の rust-tokens.sh を読み込めなければ、そのことを出して検査できない' bash "$copied_script" "$tree"

exit "$cases_failed"
