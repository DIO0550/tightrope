#!/usr/bin/env bash
#
# 値として使う if の入れ子・else if の連鎖の検査(`nested-value-if.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`。cargo は走らせない)、検査を走らせる。どのケースも `place_tree` が
# 置く木(値として使う if の無い `crates/infrastructure/src/lib.rs` と、空の `crates/infrastructure/tests/fixtures`)に手を
# 入れて組む。多くのケースは `crates/infrastructure/src/r1.rs` に形を置き(`place_case`)、違反の行は `r1` の行で書く。
# R20・R21・P26 は `r1.rs` と `r2.rs` に、字句の数が同じ 2 行を逆の順に置く(ファイルを読む順は `find` の順で、並べ替えないので
# 決まらない。どちらを先に読んでも、前のファイルの行と字句の位置が揃う行が後のファイルにある)。
# 対照の 1 行(`control_line`)は、`place_control` が置く `crates/infrastructure/src/control.rs` の 1 行目。
# P21 だけは `place_control` を置かず、対照の 1 行を、同じ `r1.rs` に置いた値として使う if の中の if の行にする。
# 1 ケースの判定の綴りと、それをどう照らすかは `cases-allowlist.sh` の `decision_of`。期待の違反の行は、このファイルに直に書く。
# 走らせ方は、ケースの `run_case` / `run_unavailable_case` の後ろに渡すコマンド(多くは根を引数に渡す `run_with_root`)。
# 例外は D1 と E2〜E6 で、D1 は根をカレントにして引数なしで呼び(`run_in_root`)、E2 は失敗する awk を、E3 は失敗する sort を
# PATH の先頭に置いて、E4〜E6 は隣の lib を 1 つ消した検査の写し(`script_copy_of`)を呼ぶ。
# 見出し「通す形」と「見ない形」の下のケースは、その形と同じ木に置いた対照の 1 行だけが出る `deny`(P17 だけは、違反の無い
# 木で何も出さない `pass`)。見出し「落とす側へ倒した代償」の下のケースは、検査が値として使う if の中の if と読んで出す `deny`。
# 見出し「大きな入力」の下のケースは、同じ段に if を `many` 個並べた違反の無い木で何も出さない `pass`。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。
#
# 使い方: bash harness/githooks/lib/nested-value-if-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$here/../../.." && pwd)"
script="$here/nested-value-if.sh"

source "$repo_root/.claude/hooks/lib/cases-report.sh"
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh"
source "$here/cases-allowlist.sh"

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT

tree="$work/tree"

# 検査が違反を報告するときの見出し(続く `(三項演算子に当たる式)` まで書くと、`grep -E` は括弧をグループと読み、見出しに
# 当たらない)。
heading='^値として使う if'

# 木の infrastructure の crate のディレクトリ。
infrastructure="$tree/crates/infrastructure"

# 多くのケースが形を置くファイルの、根からのパス。
r1='crates/infrastructure/src/r1.rs'

# `place_control` が置く対照を報告する行。
control_line='crates/infrastructure/src/control.rs:1: 値として使う if の else if'

# 見出し「大きな入力」の下のケースが同じ段に並べる if の数。
many=500

# 前のケースの木を消し、値として使う if の無い infrastructure を置く。
place_tree() {
  rm -rf "$tree" || return 1
  mkdir -p "$infrastructure/src" "$infrastructure/tests/fixtures" || return 1
  printf 'pub mod control;\npub mod r1;\n' >"$infrastructure/src/lib.rs"
}

# else if の連鎖を持つ値の if を `control.rs` の 1 行目に置く(報告は `control_line`)。
place_control() {
  printf 'fn control() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$infrastructure/src/control.rs"
}

# `r1.rs` を置く。中身は標準入力から読んだもの。
place_case() {
  place_file_under "$infrastructure/src" r1.rs
}

# ガードの if を $1 本持つ match を 1 行で出す。
#
# $1 ガードの数
match_with_guards() {
  local i=0
  printf 'fn l(n: u32) -> u32 { match n {'
  while [ "$i" -lt "$1" ]; do
    printf ' %d if c%d => %d,' "$i" "$i" "$i"
    i=$((i + 1))
  done
  printf ' _ => 0 } }\n'
}

# else の無い if を $1 個並べた呼び出しを 1 行で出す。
#
# $1 if の数
call_with_ifs() {
  local i=0
  printf 'fn l() { f('
  while [ "$i" -lt "$1" ]; do
    printf 'if c%d { h() }, ' "$i"
    i=$((i + 1))
  done
  printf '); }\n'
}

# 本体が else の無い if の腕を $1 本持つ match を 1 行で出す。
#
# $1 腕の数
match_with_if_arms() {
  local i=0
  printf 'fn l(n: u32) { match n {'
  while [ "$i" -lt "$1" ]; do
    printf ' %d => if c%d { h() },' "$i" "$i"
    i=$((i + 1))
  done
  printf ' _ => {} } }\n'
}

# 落とす形

place_tree || exit 1
place_case <<<'fn r() -> u8 { let x = if a { if b { 1 } else { 2 } } else { 3 }; x }' || exit 1
run_case deny "$r1:1: 値として使う if の中の if" 'R1 値として使う if の then の枝の中の if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() -> u8 { let x = if a { 1 } else { if b { 2 } else { 3 } }; x }' || exit 1
run_case deny "$r1:1: 値として使う if の中の if" 'R2 値として使う if の else の枝の中の if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }' || exit 1
run_case deny "$r1:1: 値として使う if の else if" 'R3 値として使う if の else if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 {
    let x = if a {
        1
    } else if b {
        2
    } else {
        3
    };
    let y = if c { 1 } else {
        if d { 2 } else { 3 }
    };
    x + y
}
RS
run_case deny "$r1:4: 値として使う if の else if"$'\n'"$r1:10: 値として使う if の中の if" \
  'R4 複数の行にわたる 2 つの値として使う if は、内側の if の行(else if の行と、枝の中の if の行)で出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() { let x = if a { 1 } else if b { 2 } else { 3 }; }
const C: u8 = if A { 1 } else if B { 2 } else { 3 };
fn s() -> bool { y == if a { 1 } else if b { 2 } else { 3 } }
fn t() { z += if a { 1 } else if b { 2 } else { 3 }; }
RS
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の else if"$'\n'"$r1:3: 値として使う if の else if"$'\n'"$r1:4: 値として使う if の else if" \
  'R5 let の =・const の初期化式・==・+= の後ろの値として使う if の else if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() { f(if a { 1 } else if b { 2 } else { 3 }); }
fn s() { f(x, if a { 1 } else if b { 2 } else { 3 }); }
fn t() { let v = [if a { 1 } else if b { 2 } else { 3 }]; }
fn u() { let s = S { x: if a { 1 } else if b { 2 } else { 3 } }; }
fn v(n: u8) -> u8 { match n { 0 => if a { 1 } else if b { 2 } else { 3 }, _ => 4 } }
RS
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の else if"$'\n'"$r1:3: 値として使う if の else if"$'\n'"$r1:4: 値として使う if の else if"$'\n'"$r1:5: 値として使う if の else if" \
  'R6 呼び出しの ( ・, ・配列の [ ・構造体の式の x: ・match の => の後ろの値として使う if の else if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 { return if a { 1 } else if b { 2 } else { 3 }; }
fn s() -> u8 { loop { break if a { 1 } else if b { 2 } else { 3 }; } }
fn t() -> u8 { 'a: loop { break 'a if a { 1 } else if b { 2 } else { 3 }; } }
fn u() { for i in if a { x } else if b { y } else { z } {} }
fn v() { match if a { 1 } else if b { 2 } else { 3 } { _ => {} } }
fn w() { if if a { true } else if b { false } else { c } {} }
fn x() { while if a { true } else if b { false } else { c } {} }
RS
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の else if"$'\n'"$r1:3: 値として使う if の else if"$'\n'"$r1:4: 値として使う if の else if"$'\n'"$r1:5: 値として使う if の else if"$'\n'"$r1:6: 値として使う if の else if"$'\n'"$r1:7: 値として使う if の else if" \
  "R7 キーワード(return・break・break 'a・for … in・match・if・while)の後ろの値として使う if の else if を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() { let x = !if a { b } else if c { d } else { e }; }
fn s() { let x = -if a { 1 } else if c { 2 } else { 3 }; }
fn t() { let x = 1 + if a { 1 } else if c { 2 } else { 3 }; }
fn u() { let x = &if a { 1 } else if c { 2 } else { 3 }; }
fn v() { let x = 0..if a { 1 } else if c { 2 } else { 3 }; }
fn w() { let f = |x| if a { 1 } else if c { 2 } else { 3 }; }
fn x() { let f = || if a { 1 } else if c { 2 } else { 3 }; }
fn y() { let x = c && if a { true } else if b { false } else { d }; }
RS
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の else if"$'\n'"$r1:3: 値として使う if の else if"$'\n'"$r1:4: 値として使う if の else if"$'\n'"$r1:5: 値として使う if の else if"$'\n'"$r1:6: 値として使う if の else if"$'\n'"$r1:7: 値として使う if の else if"$'\n'"$r1:8: 値として使う if の else if" \
  'R8 演算子(!・-・+・&・..・&&)とクロージャの |x| ・|| の後ろの値として使う if の else if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 { let x = if let Some(a) = o { 1 } else if let Some(b) = p { 2 } else { 3 }; x }
fn s() -> u8 { let x = if let S { a } = s { if let Some(b) = a { b } else { 0 } } else { 3 }; x }
RS
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の中の if" \
  'R9 if let の値として使う if の else if let と、枝の中の if let を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 {
    let x = if a {
        if b { g() }
        let f = |y: u8| if y > 0 { 1 } else { 2 };
        let m = match n { 0 if c => 1, _ => 2 };
        fn h() -> u8 { if d { 1 } else { 2 } }
        let z = if e { 1 } else { 2 };
        f(m) + h() + z
    } else { 0 };
    x
}
RS
run_case deny "$r1:3: 値として使う if の中の if"$'\n'"$r1:4: 値として使う if の中の if"$'\n'"$r1:5: 値として使う if の中の if"$'\n'"$r1:6: 値として使う if の中の if"$'\n'"$r1:7: 値として使う if の中の if" \
  'R10 値として使う if の枝の中の if は、文の位置・クロージャ・match のガード・入れ子の関数・let の値の位置を問わず出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 {
    let x = if a {
        let y = if c { 1 }
        else if d { 2 } else { 3 };
        if e { f() }
        else if g { h() }
        y
    } else { 4 };
    x
}
RS
run_case deny "$r1:3: 値として使う if の中の if"$'\n'"$r1:4: 値として使う if の中の if"$'\n'"$r1:5: 値として使う if の中の if"$'\n'"$r1:6: 値として使う if の中の if" \
  'R11 値として使う if の枝の中の else if は、中の if として 1 回だけ出し、else if としては出さない' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 {
    let x = if a {
        let y = if b {
            let z = if c { 1 } else { 2 };
            z
        } else { 3 };
        y
    } else { 4 };
    x
}
RS
run_case deny "$r1:3: 値として使う if の中の if"$'\n'"$r1:4: 値として使う if の中の if" \
  'R12 3 段に入れ子にした値として使う if は、2 段目と 3 段目の if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 {
    let x = if
        if a { b } else { c }
    {
        if d { 1 } else { 2 }
    } else { 3 };
    x
}
RS
run_case deny "$r1:3: 値として使う if の中の if"$'\n'"$r1:5: 値として使う if の中の if" \
  'R13 条件に置いた値として使う if を飛ばして読み進め、条件の if と後ろの枝の中の if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() -> u8 { let x = if a { if b { 1 } else { if c { 2 } else { 3 } } } else { 4 }; x }' || exit 1
run_case deny "$r1:1: 値として使う if の中の if" \
  'R14 1 行に値として使う if の中の if が 2 つあっても、その行を 1 行だけ出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 {
    let x = if a { 1 } /* ; */ else if b { 2 } else { 3 };
    let y = if c { 1 } // ;
        else if d { 2 } else { 3 };
    x + y
}
RS
run_case deny "$r1:2: 値として使う if の else if"$'\n'"$r1:4: 値として使う if の else if" \
  'R15 ブロックコメントの中の ; と行末のコメントの中の ; で範囲を終えず、else if を出す' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$infrastructure/src/r1" || exit 1
printf 'fn r() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$infrastructure/src/r1/tests.rs" || exit 1
printf 'fn r() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$infrastructure/tests/r1.rs" || exit 1
run_case deny $'crates/infrastructure/src/r1/tests.rs:1: 値として使う if の else if\ncrates/infrastructure/tests/r1.rs:1: 値として使う if の else if' \
  'R16 単体テスト(src/r1/tests.rs)と結合テスト(tests/r1.rs)の値として使う if の else if も出す' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$tree/crates/added/src" || exit 1
printf 'fn r() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$tree/crates/added/src/lib.rs" || exit 1
run_case deny 'crates/added/src/lib.rs:1: 値として使う if の else if' \
  'R17 実物の workspace に無い名前の crate(crates/added/src)の値として使う if の else if も出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 {
    let x = if if c { true }
    else if d { false } else { true } { 1 } else { 2 };
    x
}
RS
run_case deny "$r1:2: 値として使う if の中の if"$'\n'"$r1:3: 値として使う if の中の if" \
  'R18 値として使う if の条件に置いた if の連鎖の else if は、外側の if の else if と読まず、中の if として出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() -> u8 { let x = if v[0] { if b { 1 } else { 2 } } else { 3 }; x }' || exit 1
run_case deny "$r1:1: 値として使う if の中の if" \
  'R19 条件の添字の [ … ] を対の ] まで飛ばし、その ] で範囲を終えず、値として使う if の中の if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 { let x = if !a { 1 } else if !b { 2 } else { 3 }; x }
fn s() -> u8 { let x = if a { 1 } else { if b { 2 } else { 3 } }; x }
RS
printf '%s\n' 'fn r() -> u8 { let x = if a { 1 } else { if b { 2 } else { 3 } }; x }' \
  'fn s() -> u8 { let x = if !a { 1 } else if !b { 2 } else { 3 }; x }' >"$infrastructure/src/r2.rs" || exit 1
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の中の if"$'\n'"crates/infrastructure/src/r2.rs:1: 値として使う if の中の if"$'\n'"crates/infrastructure/src/r2.rs:2: 値として使う if の else if" \
  'R20 前に読んだファイルの else if の連鎖の記録を、字句の位置が同じ後のファイルの枝の中の if に持ち越さず、中の if として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 { let x = if a { if b { 1 } else { 2 } } else { 3 }; x }
fn s() -> u8 { let x = g + if b { 1 } else { 2 }; x + c.d() }
RS
printf '%s\n' 'fn r() -> u8 { let x = g + if b { 1 } else { 2 }; x + c.d() }' \
  'fn s() -> u8 { let x = if a { if b { 1 } else { 2 } } else { 3 }; x }' >"$infrastructure/src/r2.rs" || exit 1
run_case deny "$r1:1: 値として使う if の中の if"$'\n'"crates/infrastructure/src/r2.rs:2: 値として使う if の中の if" \
  'R21 前に読んだファイルの値として使う if の範囲を、字句の位置が同じ後のファイルの if の無い位置に持ち越さず、その範囲の中の if を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn r() -> u8 { let x = if a == f::<A, B>() { if b { 1 } else { 2 } } else { 3 }; x }' || exit 1
run_case deny "$r1:1: 値として使う if の中の if" \
  'R22 条件のターボフィッシュの , で範囲を終えず、値として使う if の中の if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r() -> u8 { if a { 1 } else if b { 2 } else { 3 } }
fn s() -> u8 { if a { if b { 1 } else { 2 } } else { 3 } }
RS
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の中の if" \
  'R23 戻り値の型を書いた関数の本体の末尾の if を値として使う if と読み、else if と枝の中の if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl S {
    fn r(&self) -> u8 {
        let c = self.c;
        if a {
            1
        } else if c {
            2
        } else {
            3
        }
    }
}
RS
run_case deny "$r1:6: 値として使う if の else if" \
  'R24 文(; の後ろ)に続けて置いた、impl のメソッドの本体の末尾の if の else if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub const unsafe fn r() -> u8 { if a { 1 } else if b { 2 } else { 3 } }
async fn s() -> u8 { if a { 1 } else if b { 2 } else { 3 } }
extern "C" fn t() -> u8 { if a { 1 } else if b { 2 } else { 3 } }
trait T { fn u(&self) -> u8 { if a { 1 } else if b { 2 } else { 3 } } }
fn v() { fn w() -> u8 { if a { 1 } else if b { 2 } else { 3 } } w(); }
RS
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の else if"$'\n'"$r1:3: 値として使う if の else if"$'\n'"$r1:4: 値として使う if の else if"$'\n'"$r1:5: 値として使う if の else if" \
  'R25 修飾子(pub const unsafe・async・extern "C")を付けた関数・トレイトの既定の本体・戻り値の型の無い関数の中の入れ子の関数でも、戻り値の型を書いた関数の本体の末尾の if の else if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn r<F: Fn(u8) -> u8>(f: F) -> u8 { if a { 1 } else if b { 2 } else { 3 } }
fn s<F>(f: F) -> u8 where F: Fn() -> u8 { if a { 1 } else if b { 2 } else { 3 } }
fn t() -> Box<dyn Fn() -> u8> { if a { x } else if b { y } else { z } }
fn u() -> Foo<{ 1 }> { if a { Foo } else if b { Foo } else { Foo } }
fn v<const N: usize>() -> u8 where Foo<{ N }>: Sized { if a { 1 } else if b { 2 } else { 3 } }
fn w() -> [u8; 2] { if a { [1, 2] } else if b { [3, 4] } else { [5, 6] } }
fn x() -> u8 where [(); 2]: Sized { if a { 1 } else if b { 2 } else { 3 } }
fn y<T: Tr<{ 2 > 1 }>>() -> u8 { if a { 1 } else if b { 2 } else { 3 } }
RS
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の else if"$'\n'"$r1:3: 値として使う if の else if"$'\n'"$r1:4: 値として使う if の else if"$'\n'"$r1:5: 値として使う if の else if"$'\n'"$r1:6: 値として使う if の else if"$'\n'"$r1:7: 値として使う if の else if"$'\n'"$r1:8: 値として使う if の else if" \
  'R26 ジェネリクス・where 句・戻り値の型の中の -> と、< … > の中の { … }(その中の > も)と、[ … ] などの括弧の中の ; を飛ばして本体を決め、その末尾の if の else if を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn u() -> Foo<{ 2 > 1 }> { if a { if b {1} else {2} } else {3} }
fn v<const N: usize>() -> u8 where Foo<{ N > 1 }>: Sized { if a { if b {1} else {2} } else {3} }
RS
run_case deny "$r1:1: 値として使う if の中の if"$'\n'"$r1:2: 値として使う if の中の if" \
  'R27 戻り値の型と where 句の < … > の中に置いた { … } の > で読み終えず、本体を決めて、その末尾の if の枝の中の if を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn f() -> u8 { if a { if b { return 1; } 2 } else { 3 } }' || exit 1
run_case deny "$r1:1: 値として使う if の中の if" \
  'R28 戻り値の型を書いた関数の本体の末尾の if の枝に置いた文のガード(if b { return 1; })も、値として使う if の中の if として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn choose(a: bool, b: bool) -> ret! {} { if a { 1 } else if b { 2 } else { 3 } }
fn pick(a: bool, b: bool) -> m::ret! {} { if a { 1 } else if b { 2 } else { 3 } }
fn never(a: bool, b: bool) -> ! { if a { panic!() } else if b { panic!() } else { panic!() } }
RS
run_case deny "$r1:1: 値として使う if の else if"$'\n'"$r1:2: 値として使う if の else if"$'\n'"$r1:3: 値として使う if の else if" \
  'R29 戻り値の型の型マクロ(ret! {}・m::ret! {})の { … } を本体と読まずに飛ばし、never 型(-> !)の後ろの { … } は本体と読んで、その末尾の if の else if を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_file_under "$infrastructure/tests" r1.rs <<'RS' || exit 1
macro_rules! make {
    ($type:ident) => {
        fn choose(a: bool, b: bool) -> $type! {} { if a { 1 } else if b { 2 } else { 3 } }
    };
}
RS
run_case deny 'crates/infrastructure/tests/r1.rs:3: 値として使う if の else if' \
  'R30 結合テストの macro_rules で、キーワードの綴りのメタ変数を名前にした戻り値の型のマクロ($type! {})の { … } を本体と読まずに飛ばし、その後ろの本体の末尾の if の else if を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
run_case deny "$control_line" 'D1 引数なしで呼ぶと、カレントディレクトリを根として検査する' run_in_root "$tree"

# 通す形

place_tree && place_control || exit 1
place_case <<<'fn p() { g(); if a { if b { h() } } else {} }' || exit 1
run_case deny "$control_line" \
  'P1 ; の後ろの if を文と読み、else を持つ文の if の中の if は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { if a { if b { h() } } else {} }' || exit 1
run_case deny "$control_line" \
  'P2 { の後ろの if を文と読み、else を持つ文の if の中の if は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { { g(); } if a { if b { h() } } else {} }' || exit 1
run_case deny "$control_line" \
  'P3 } の後ろの if を文と読み、else を持つ文の if の中の if は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { #[cfg(x)] if a { if b { h() } } else {} }' || exit 1
run_case deny "$control_line" \
  'P4 属性の ] の後ろの if を文と読み、else を持つ文の if の中の if は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { if x { g() } else if a { if b { h() } } else {} }' || exit 1
run_case deny "$control_line" \
  'P5 文の if の else の後ろの if を文の連鎖と読み、その中の if は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { let x = if a { if b { g() } }; f(if c { if d { h() } }); }' || exit 1
run_case deny "$control_line" \
  'P6 else の無い if は値の位置(let の =・呼び出しの ( の後ろ)にあっても見ず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { f(if a { g() }, if b { 1 } else { 2 }); }' || exit 1
run_case deny "$control_line" \
  'P7 else の無い if の後ろの , の先にある別の値として使う if の else を、前の if の else と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { let _ = if a { g() }; let Some(x) = o else { if b { h() } return; }; }' || exit 1
run_case deny "$control_line" \
  'P8 ; で範囲を終え、else の無い if の後ろの let … else の else を、その if の else と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p(n: u8) -> u8 { let x = match n { 0 => if a { 1 } else { 2 }, _ => if b { 3 } else { 4 } }; x }' || exit 1
run_case deny "$control_line" \
  'P9 match の腕に並べた値として使う if は else のブロックの閉じで範囲を終え、後ろの腕の if を前の if の中の if と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { if x { f(if a { g() }) } else { if b { h() } } }' || exit 1
run_case deny "$control_line" \
  'P10 囲む括弧の閉じで範囲を終え、括弧の外の else を中の else の無い if の else と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() -> usize { let x = if a { 1 } else { 2 } + if b { 3 } else { 4 }; let y = if c { "a" } else { "b" }.len(); x + y }' || exit 1
run_case deny "$control_line" \
  'P11 並んだ値として使う if(… + if …)と else の後ろのメソッド(else { … }.len())は、else のブロックの閉じで範囲を終えて出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p(r#if: u8) -> u8 { let x = if a { r#if + 1 } else { 2 }; x }' || exit 1
run_case deny "$control_line" \
  'P12 生の識別子 r#if をキーワードの if と読まず、値として使う if の枝の中の r#if は出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
/// let x = if a { if b { 1 } else { 2 } } else { 3 };
fn p() -> u8 {
    // let x = if a { if b { 1 } else { 2 } } else { 3 };
    let s = "if b { 1 } else { 2 }";
    let r = r#"if c { 1 } else { 2 }"#;
    let x = if a { /* if b {} else {} */ 1 } else { 2 };
    x
}
RS
run_case deny "$control_line" \
  'P13 doc・コメント・文字列・raw 文字列・ブロックコメントの中の if は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p(n: u8) -> u8 { match n { 0 if a => if b { 1 } else { 2 }, _ => 3 } }' || exit 1
run_case deny "$control_line" \
  'P14 match のガードの if の後ろの => の先にある値として使う if を、ガードの if の中の if と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
mkdir -p "$infrastructure/tests/fixtures/project/src" || exit 1
printf 'fn f() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$infrastructure/tests/fixtures/sample.rs" || exit 1
printf 'fn f() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' \
  >"$infrastructure/tests/fixtures/project/src/lib.rs" || exit 1
run_case deny "$control_line" \
  'P15 crate の tests/fixtures の下(fixtures/sample.rs・fixtures/project/src/lib.rs)は照らさず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
mkdir -p "$tree/src" || exit 1
printf 'fn f() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$tree/outside.rs" || exit 1
printf 'fn f() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$tree/src/lib.rs" || exit 1
printf 'fn f() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$infrastructure/src/sample.rs.txt" || exit 1
printf 'fn f() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$infrastructure/README.md" || exit 1
run_case deny "$control_line" \
  'P16 <根>/crates の外の .rs(outside.rs・src/lib.rs)と .rs 以外のファイル(.rs.txt・.md)は照らさず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn p() -> u8 { let x = if a { 1 } else { 2 }; x }' || exit 1
run_case pass '' 'P17 値として使う if の入れ子と else if の連鎖の無い木なら exit 0 で何も出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { let _ = if a { g() } + if b { h() }; let Some(y) = o else { if c { h() } return; }; }' || exit 1
run_case deny "$control_line" \
  'P18 同じ段に出た else の無い if の読みが ; で終わったら外側の if の範囲もそこで終え、後ろの let … else の else を外側の if の else と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p() { if f(if a { g() }) { if b { h() } } else { k() } }
fn q() { if v[if a { 0 }] { if b { h() } } else { k() } }
RS
run_case deny "$control_line" \
  'P19 囲む ( ・[ の閉じで範囲を終え、括弧の外の else を中の else の無い if の else と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
//! let x = if a { if b { 1 } else { 2 } } else { 3 };
fn p() -> u8 { 1 }
RS
run_case deny "$control_line" 'P20 内側の doc(//!)の中の if は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn choose<'r#if>(a: bool, x: &'r#if str, y: &'r#if str) -> &'r#if str {
    let value = if a {
        let result: &'r#if str = x;
        result
    } else { y };
    value
}
pub fn nested(a: bool, b: bool) -> u8 { let x = if a { if b { 1 } else { 2 } } else { 3 }; x }
RS
run_case deny "$r1:8: 値として使う if の中の if" \
  "P21 生のライフタイム 'r#if をキーワードの if と読まず、値として使う if の枝の中の &'r#if str は出さず、同じファイルの値として使う if の中の if の 1 行だけを出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p<F: Fn(u8) -> u8>(f: F) { if a { if b { h() } } else { k() } }
fn q(f: impl Fn() -> u8) { if a { if b { h() } } else { k() } }
fn r<F>(f: F) where F: Fn() -> u8 { if a { if b { h() } } else { k() } }
RS
run_case deny "$control_line" \
  'P22 引数の ) の直後に -> の無い関数は、ジェネリクス・引数・where 句に -> があっても、本体の末尾の if を文の if と読み、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'trait T { fn f(&self) -> u8; fn g(&self) { if a { if b { h() } } else { k() } } }' || exit 1
run_case deny "$control_line" \
  'P23 本体の無い関数の宣言(fn f(&self) -> u8;)は ; で読み終え、後ろの戻り値の型の無い関数の本体をその宣言の本体と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn p() -> u8 { if a { if b { h() } } else { k() } 1 }
fn q() -> u8 { if a { if b { h() } } else { k() }; 1 }
RS
run_case deny "$control_line" \
  'P24 戻り値の型を書いた関数の本体でも、後ろに式か ; が続く(末尾でない)文の if は見ず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn p() { let f: fn() -> u8 = { if a { g } else if b { h } else { k } }; f(); }' || exit 1
run_case deny "$control_line" \
  'P25 関数ポインタの型(fn() -> u8)の後ろのブロック式を関数の本体と読まず、その末尾の if を出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'fn s() -> u8 { if a { h(1) } else { k(2) } }' 'fn t() { if a { if b { h() } } else { k() } }' >"$infrastructure/src/r1.rs" || exit 1
printf '%s\n' 'fn t() { if a { if b { h() } } else { k() } }' 'fn s() -> u8 { if a { h(1) } else { k(2) } }' >"$infrastructure/src/r2.rs" || exit 1
run_case deny "$control_line" \
  'P26 前に読んだファイルの戻り値の型を書いた関数の本体の閉じを、字句の位置が同じ後のファイルの戻り値の型の無い関数の本体の閉じに持ち越さず、その末尾の if を出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
trait T { fn f(&self) -> u8; }
fn g() { if a { if b { h() } } else { k() } }
RS
run_case deny "$control_line" \
  'P27 本体の無い宣言(fn f(&self) -> u8;)を最後の項目に置いた trait の後ろの、戻り値の型の無い関数の本体をその宣言の本体と読まず、その末尾の if を出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
m! { fn f() -> a < b }
fn g() { if a { if b { h() } } else { k() } }
RS
run_case deny "$control_line" \
  'P28 マクロの中の対の無い <(fn f() -> a < b)の後ろの、戻り値の型の無い関数の本体をその宣言の本体と読まず、その末尾の if を出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
m! { fn f() -> u8 }
fn g() { if a { if b { h() } } else { k() } }
RS
run_case deny "$control_line" \
  'P29 ; も本体も無いマクロの中の宣言(fn f() -> u8)は囲む括弧の閉じ } で読み終え、後ろの戻り値の型の無い関数の本体をその宣言の本体と読まず、その末尾の if を出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn main() { m! { fn f() -> a < b } if x > y { if a { if b {1} else {2} } else {3} } }' || exit 1
run_case deny "$control_line" \
  'P30 マクロの中の対の無い <(fn f() -> a < b)は、囲む括弧の外の > (if x > y)を対と読まず、後ろの if のブロックをその宣言の本体と読まず、その末尾の if を出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'m! { fn f() -> a < b; c > d { if a { if b {1} else {2} } else {3} } }' || exit 1
run_case deny "$control_line" \
  'P31 マクロの中の対の無い <(fn f() -> a < b;)は、; の後ろの > (c > d)を対と読まず、後ろの { … } をその宣言の本体と読まず、その末尾の if を出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

# 大きな入力

place_tree || exit 1
match_with_guards "$many" | place_case || exit 1
run_case pass '' "L1 ガードの if を $many 本持つ match は、検査できなくならずに exit 0 で何も出さない" run_with_root "$tree"

place_tree || exit 1
call_with_ifs "$many" | place_case || exit 1
run_case pass '' "L2 else の無い if を $many 個並べた呼び出しは、検査できなくならずに exit 0 で何も出さない" run_with_root "$tree"

place_tree || exit 1
match_with_if_arms "$many" | place_case || exit 1
run_case pass '' "L3 本体が else の無い if の腕を $many 本持つ match は、検査できなくならずに exit 0 で何も出さない" \
  run_with_root "$tree"

# 見ない形

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn n() -> u8 { let y = { if a { if b { 1 } else { 2 } } else { 3 } }; y }
fn o(v: u8) -> u8 { match v { 0 => { if a { if b { 1 } else { 2 } } else { 3 } } _ => 4 } }
fn p() -> u8 { let f = |x: u8| { if x > 0 { if b { 1 } else { 2 } } else { 3 } }; f(1) }
RS
run_case deny "$control_line" \
  'M1 ブロックの末尾の値として使う if(ブロック式・=> { ・|x| { の中)は文の if と読み、中の if を出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn m() -> u8 { let x = (if a { 1 } else { 2 }]; x }' || exit 1
run_case deny "$control_line" \
  'M2 括弧の種類の食い違い(( を ] で閉じる)は読めない形と読まず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn m() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$tree/linked.rs" || exit 1
ln -s "$tree/linked.rs" "$infrastructure/src/linked.rs" || exit 1
run_case deny "$control_line" \
  'M3 crates の下のシンボリックリンク(src/linked.rs)の先は照らさず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn m() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$infrastructure/tests/fixtures/main.rs" || exit 1
printf 'fn m() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }\n' >"$infrastructure/tests/fixtures/mod.rs" || exit 1
run_case deny "$control_line" \
  'M4 tests/fixtures の直下の main.rs と mod.rs も tests/fixtures の下として照らさず(この 2 つは folder-deps.sh が別に落とす)、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn m() -> u8 { let f = |x: u8| -> u8 { if x > 0 { if b { 1 } else { 2 } } else { 3 } }; f(1) }' || exit 1
run_case deny "$control_line" \
  'M5 戻り値の型を書いたクロージャ(|x: u8| -> u8 { … })の本体の末尾の値として使う if は見ず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'m! { fn f() -> a > b { if a {1} else if b {2} else {3} } }' || exit 1
run_case deny "$control_line" \
  'M6 -> の後ろの対の無い >(マクロの中の fn f() -> a > b)で読み終えて本体を決めず、後ろの { … } の末尾の if を文の if と読み、else if を出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

# 落とす側へ倒した代償

place_tree || exit 1
place_case <<<'fn o(n: u8) { match n { 0 => if a { if b { h() } } else { g() }, _ => {} } }' || exit 1
run_case deny "$r1:1: 値として使う if の中の if" \
  'O1 match の腕の => の後ろの、else を持つ文のような if を値として使う if と読み、枝の中の if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn o() { let f = || if a { if b { h() } } else { g() }; f(); }' || exit 1
run_case deny "$r1:1: 値として使う if の中の if" \
  'O2 クロージャの本体の、else を持つ文のような if を値として使う if と読み、枝の中の if を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn o() -> () { if a { if b { h() } } else { g() } }' || exit 1
run_case deny "$r1:1: 値として使う if の中の if" \
  'O3 戻り値の型に () を書いた関数の本体の末尾の、unit の if を値として使う if と読み、枝の中の if を出す' run_with_root "$tree"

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

# 検査できない

place_tree || exit 1
rm -rf "$tree/crates" || exit 1
run_unavailable_case '^nested-value-if: .*crates はディレクトリではありません' 'E1 <根>/crates が無ければ検査できない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^nested-value-if: .*走査に失敗' \
  'E2 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
failing_sort_prefix="$(failing_program_path_prefix "$work" sort)" || exit 1
run_unavailable_case '^nested-value-if: .*走査に失敗' \
  'E3 sort が落ちれば、違反の行があっても走査に失敗したことを出して検査できない' \
  env PATH="$failing_sort_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
copied_script="$(script_copy_of "$work/no-test-file-path")" || exit 1
rm -f "$work/no-test-file-path/test-file-path.sh" || exit 1
run_unavailable_case '^nested-value-if: .*test-file-path\.sh を読み込めません' \
  'E4 隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない' bash "$copied_script" "$tree"

place_tree && place_control || exit 1
copied_script="$(script_copy_of "$work/no-rust-lexical")" || exit 1
rm -f "$work/no-rust-lexical/rust-lexical.sh" || exit 1
run_unavailable_case '^nested-value-if: .*rust-lexical\.sh を読み込めません' \
  'E5 隣の rust-lexical.sh を読み込めなければ、そのことを出して検査できない' bash "$copied_script" "$tree"

place_tree && place_control || exit 1
copied_script="$(script_copy_of "$work/no-rust-tokens")" || exit 1
rm -f "$work/no-rust-tokens/rust-tokens.sh" || exit 1
run_unavailable_case '^nested-value-if: .*rust-tokens\.sh を読み込めません' \
  'E6 隣の rust-tokens.sh を読み込めなければ、そのことを出して検査できない' bash "$copied_script" "$tree"

exit "$cases_failed"
