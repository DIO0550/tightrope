#!/usr/bin/env bash
#
# コメントの形の検査(`comment-style.sh`)の判定表。
#
# ケースごとに使い捨ての根を作ってファイルを置き、検査の終了コードと見出しから pass / deny を読む。
# 違反の行の形を見るケースは、見出しを除いた行が期待と一致するかまで照らす(`cases-allowlist.sh` の `run_case`)。
# 検査できなかったケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。
#
# 使い方: bash harness/githooks/lib/comment-style-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
script="$here/comment-style.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

heading='^doc 以外のコメントがあります'

# 根にファイルを置く。置けなければ 1 を返す。
#
# $1 根
# $2 以降 置くファイル。`<相対パス>` と `<中身>` を交互に並べる
place_files() {
  local root="$1"
  shift
  while [ "$#" -ge 2 ]; do
    printf '%s' "$2" | place_file_under "$root" "$1" || return 1
    shift 2
  done
}

# 使い捨ての根にファイルを置き、検査の判定を 1 語で出す。
#
# $1 ケースの名前(`$work` から見た根のパス)
# $2 以降 置くファイル。`<相対パス>` と `<中身>` を交互に並べる
verdict_of() {
  local root="$work/$1" output status
  shift
  place_files "$root" "$@" || return 1
  output="$(bash "$script" "$root")"
  status=$?
  decide "$output" "$status" "$heading"
}

# 期待する違反の行を、1 行 1 件で出す。
#
# $1 根
# $2 以降 根から見た違反の行(`<ファイル>:<行>: <行の中身>`)
expected_lines_of() {
  local root="$1" line
  shift
  for line in "$@"; do
    printf '%s/%s\n' "$root" "$line"
  done
}

# リテラルの直後に `r"\""` を続けたマクロの呼び出しと、`"` で終わる行末の通常のコメントを置き、違反の行がコメントの行 1 件だけかを
# 照らす。`r` までを接尾辞と読まずに raw 文字列の開きと読むと、コメントまでを文字列の中身と読む。ファイルを置けなければ 1 を返す。
#
# $1 根(`$work` から見たパス)
# $2 リテラル。接尾辞を `r` の 1 字より長くするなら、`r` の前までの字を閉じの後ろに付ける(`"a"b` なら接尾辞は `br`)
# $3 コメントの行の番号
# $4 ケースの名前
run_suffixed_literal_case() {
  local source='fn f() { stringify!('"$2"'r"\""); } // 理由 "'
  place_files "$work/$1" a.rs "$source"$'\n' || return 1
  run_case deny "$(expected_lines_of "$work/$1" "a.rs:$3: ${source##*$'\n'}")" "$4" run_with_root "$work/$1"
}

report deny "$(verdict_of line-comment a.rs $'// 理由\nfn f() {}\n')" \
  "行頭の通常のコメントを落とす"
report deny "$(verdict_of indented a.rs $'fn f() {\n    // 理由\n}\n')" \
  "字下げした通常のコメントも落とす"
report deny "$(verdict_of empty-comment a.rs $'//\nfn f() {}\n')" \
  "中身の無い // も落とす"
report deny "$(verdict_of why-in-doc a.rs $'/// 距離。\n///\n/// Why: 並べ替えると比較が変わる。\nfn f() {}\n')" \
  "doc の中の Why: を落とす"
report deny "$(verdict_of why-not-in-module-doc a.rs $'//! 語彙。\n//! Why not（手書き）: 2 箇所になる。\n')" \
  "モジュールの doc の中の Why not（..）: も落とす"
report deny "$(verdict_of nested a/b.rs $'fn f() {\n    // 理由\n}\n')" \
  "下の階層のファイルも見る"
report deny "$(verdict_of deep a/b/c/d/e/f/g/h/i/j/k/l.rs $'fn f() {\n    // 理由\n}\n')" \
  "深い階層のファイルも見る"
report pass "$(verdict_of doc-only a.rs $'//! 語彙。\n\n/// 距離。\n///\n/// # Errors\n///\n/// 読めないとき。\nfn f() {}\n')" \
  "doc だけのファイルは通す"
report pass "$(verdict_of url-in-string a.rs $'pub const U: &str = "https://example.com";\n')" \
  "文字列の中の // は拾わない"
report pass "$(verdict_of why-word-in-doc a.rs $'/// Why という語を含む説明。\nfn f() {}\n')" \
  "doc の中で Why: の形でない語は拾わない"
report pass "$(verdict_of fixtures fixtures/x.rs $'// 解析対象のサンプル\n' a.rs $'fn f() {}\n')" \
  "fixtures/ の下は見ない"
report pass "$(verdict_of nested-fixtures crate/tests/fixtures/x.rs $'// 解析対象のサンプル\n' crate/tests/a.rs $'fn f() {}\n')" \
  "根より深い階層の fixtures/ の下も見ない"
report pass "$(verdict_of not-rust a.sh $'# 理由\n// これは Rust ではない\n')" \
  ".rs 以外のファイルは見ない"
report deny "$(verdict_of support-beside-fixtures crate/tests/fixtures/x.rs $'// 解析対象のサンプル\n' crate/tests/support/h.rs $'// 補助\n')" \
  "根より深い階層の fixtures/ と同じ深さの、fixtures/ でないディレクトリは見る"
report deny "$(verdict_of four-slashes a.rs $'//// 理由\nfn f() {}\n')" \
  "/ を 4 本並べた行は doc ではなく通常のコメントとして落とす"
report deny "$(verdict_of four-slashes-indented a.rs $'fn f() {\n    //// 理由\n}\n')" \
  "字下げした //// も通常のコメントとして落とす"
report deny "$(verdict_of five-slashes a.rs $'///// 理由\nfn f() {}\n')" \
  "/ を 5 本以上並べた行も通常のコメントとして落とす"
report deny "$(verdict_of four-slashes-empty a.rs $'////\nfn f() {}\n')" \
  "中身の無い //// も通常のコメントとして落とす"
report deny "$(verdict_of four-slashes-no-space a.rs $'////理由\nfn f() {}\n')" \
  "//// の直後に空白が無くても通常のコメントとして落とす"
report deny "$(verdict_of four-slashes-bang a.rs $'////! 理由\nfn f() {}\n')" \
  "//// の後ろが ! でも通常のコメントとして落とす"
report pass "$(verdict_of outer-doc-no-space a.rs $'///距離。\nfn f() {}\n')" \
  "/// の直後に空白が無くても doc として通す"
report pass "$(verdict_of outer-doc-bang a.rs $'///! 距離。\nfn f() {}\n')" \
  "///! は外側の doc として通す"
report pass "$(verdict_of inner-doc-slash a.rs $'//!/ 語彙。\n')" \
  "//!/ は内側の doc として通す"
report pass "$(verdict_of inner-doc-bang a.rs $'//!! 語彙。\n')" \
  "//!! は内側の doc として通す"
report deny "$(verdict_of tab-indented a.rs $'fn f() {\n\t// 理由\n}\n')" \
  "タブで字下げした通常のコメントも落とす"

bom=$'\357\273\277'
line_separator=$'\342\200\250'

report deny "$(verdict_of block-comment a.rs $'/* 理由 */\nfn f() {}\n')" \
  "行頭のブロックの通常のコメントを落とす"
report deny "$(verdict_of three-stars-block a.rs $'/*** 理由 */\nfn f() {}\n')" \
  "/*** で始まるブロックは doc ではなく通常のコメントとして落とす"
report deny "$(verdict_of empty-block a.rs $'/**/\nfn f() {}\n')" \
  "/**/ は通常のコメントとして落とす"
report deny "$(verdict_of empty-block-three-stars a.rs $'/***/\nfn f() {}\n')" \
  "/***/ は通常のコメントとして落とす"
report deny "$(verdict_of trailing-line-comment a.rs $'pub fn f() {} // 理由\n')" \
  "行末の通常のコメントを落とす"
report deny "$(verdict_of inline-block a.rs $'fn f(/* 理由 */ x: u8) {}\n')" \
  "行の途中のブロックの通常のコメントを落とす"
report deny "$(verdict_of line-comment-after-doc a.rs $'/** 距離。 */ // 理由\nfn f() {}\n')" \
  "同じ行でブロックの doc の後ろにある通常のコメントを落とす"
report deny "$(verdict_of block-on-line-after-block-doc a.rs $'/** 距離。 */\n/* 理由 */\nfn f() {}\n')" \
  "ブロックの doc の次の行のブロックの通常のコメントを落とす"
report deny "$(verdict_of block-before-block-doc a.rs $'/* 理由 */ /** 距離。 */\nfn f() {}\n')" \
  "同じ行でブロックの doc の前にあるブロックの通常のコメントを落とす"
report deny "$(verdict_of block-in-macro-call a.rs $'fn f() { println!("{}", /* 理由 */ 1); }\n')" \
  "マクロの呼び出しの中の通常のコメントを落とす"
report deny "$(verdict_of crlf a.rs $'fn f() {} // 理由\r\n')" \
  "改行が CRLF でも行末の通常のコメントを落とす"
report deny "$(verdict_of line-comment-after-string a.rs $'pub const S: &str = "a\n"; // 理由\n')" \
  "複数行の文字列を閉じた後ろの通常のコメントを落とす"
report deny "$(verdict_of line-comment-after-rustc-whitespace a.rs "${line_separator}"$'// 理由\nfn f() {}\n')" \
  "rustc が空白と読む ASCII 以外の字の後ろの通常のコメントを落とす"
report deny "$(verdict_of bom-line-comment a.rs "${bom}"$'// 理由\nfn f() {}\n')" \
  "1 行目の BOM の後ろの通常のコメントを落とす"
report deny "$(verdict_of bom-four-slashes a.rs "${bom}"$'//// 理由\nfn f() {}\n')" \
  "1 行目の BOM の後ろの //// を落とす"
report deny "$(verdict_of bom-why a.rs "${bom}"$'//! Why: 理由\n')" \
  "1 行目の BOM の後ろの doc の Why: を落とす"
report deny "$(verdict_of why-in-block-doc a.rs $'/** 距離。\n\nWhy: 理由\n*/\nfn f() {}\n')" \
  "ブロックの doc の中の Why: を落とす"
report deny "$(verdict_of why-after-star a.rs $'/**\n * 距離。\n * Why not: 理由\n */\nfn f() {}\n')" \
  "ブロックの doc の行頭の * の後ろの Why not: を落とす"
report deny "$(verdict_of why-in-inner-block-doc a.rs $'/*! 語彙。\nWhy not（手書き）: 理由\n*/\n')" \
  "内側のブロックの doc の中の Why not（..）: を落とす"
report deny "$(verdict_of why-in-one-line-block-doc a.rs $'/** Why: 理由 */\nfn f() {}\n')" \
  "1 行のブロックの doc の Why: を落とす"
report deny "$(verdict_of why-in-one-line-inner-block-doc a.rs $'/*! Why: 理由 */\n')" \
  "1 行の内側のブロックの doc の Why: を落とす"
report deny "$(verdict_of why-in-trailing-doc a.rs $'pub enum E { A, /// Why: 理由\n B }\n')" \
  "行末の doc の Why: を落とす"
report deny "$(verdict_of why-after-star-in-line-doc a.rs $'/// * Why: 理由\nfn f() {}\n')" \
  "行コメントの doc の行頭の * の後ろの Why: を落とす"
report pass "$(verdict_of slashes-in-string a.rs $'pub const S: &str = "a\n// b\n";\n')" \
  "複数行の文字列の中で行頭に来た // を拾わない"
report pass "$(verdict_of slashes-in-raw-string a.rs $'pub const S: &str = r#"\n////\n"#;\n')" \
  "複数行の raw 文字列の中で行頭に来た //// を拾わない"
report pass "$(verdict_of why-in-string a.rs $'pub const S: &str = "a\n/// Why: b\n";\n')" \
  "複数行の文字列の中で行頭に来た /// Why: を拾わない"
report pass "$(verdict_of slashes-in-block-doc a.rs $'/** 例。\n// b\n*/\nfn f() {}\n')" \
  "ブロックの doc の中で行頭に来た // を拾わない"
report pass "$(verdict_of why-full-width-parens a.rs $'/// Why（理由）を含む説明。\nfn f() {}\n')" \
  "doc の中で Why（..）の後ろに : が無い語は拾わない"
report deny "$(verdict_of fixtures-root/fixtures a.rs $'// 理由\n')" \
  "根そのものの名前が fixtures なら、根の下のファイルを見る"

place_files "$work/symlink-target" a.rs $'// 理由\n' || exit 1
ln -s symlink-target "$work/symlink-root" || exit 1
run_case deny "$(expected_lines_of "$work/symlink-root" 'a.rs:1: // 理由')" \
  "根がシンボリックリンクなら、リンク先のファイルを見て、渡した根からのパスで出す" \
  run_with_root "$work/symlink-root"

place_files "$work/lines" a.rs \
  $'pub const S: &str = r#"\n////\n"#;\n//// a\n/* b\n /* c */\n\nd */ fn f() {} // e\n/** f\n * Why: g\n */\nfn g(/* h */ x: u8) {} // i\n' || exit 1
run_case deny "$(expected_lines_of "$work/lines" 'a.rs:4: //// a' 'a.rs:5: /* b' 'a.rs:6:  /* c */' 'a.rs:7: ' \
  'a.rs:8: d */ fn f() {} // e' 'a.rs:10:  * Why: g' 'a.rs:12: fn g(/* h */ x: u8) {} // i')" \
  "通常のコメントの行と Why の行を、1 行 1 件で <根>/<ファイル>:<行>: <行の中身> の形で出す" \
  run_with_root "$work/lines"

place_files "$work/two-roots/a" a.rs $'// x\n' || exit 1
place_files "$work/two-roots/b" b.rs $'fn f() {} // y\n' || exit 1
run_case deny "$(expected_lines_of "$work/two-roots" 'a/a.rs:1: // x' 'b/b.rs:1: fn f() {} // y')" \
  "根を 2 つ渡すと、違反の行をそれぞれの根からのパスで出す" \
  bash "$script" "$work/two-roots/a" "$work/two-roots/b/"

# ファイルを読む順は決まっていないので、どちらが先でも次のファイルへの持ち越しが出るように、2 つとも読めない形にする。
place_files "$work/unreadable-quote" a.rs $'fn f() {\n  \' // x\n}\n// a\n' b.rs $'fn f() {\n  \' // x\n}\n// b\n' || exit 1
run_case deny "$(expected_lines_of "$work/unreadable-quote" 'a.rs:2: 読めない形(文字)' 'a.rs:4: // a' \
  'b.rs:2: 読めない形(文字)' 'b.rs:4: // b')" \
  "文字と読めない ' の行は読めない形として落とし、後ろの行と次のファイルは読み続ける" \
  run_with_root "$work/unreadable-quote"
place_files "$work/unclosed-string" a.rs $'// a\nconst S: &str = "\n' b.rs $'// b\nconst S: &str = "\n' || exit 1
run_case deny "$(expected_lines_of "$work/unclosed-string" 'a.rs:1: // a' 'a.rs:2: 読めない形(閉じない文字列かコメント)' \
  'b.rs:1: // b' 'b.rs:2: 読めない形(閉じない文字列かコメント)')" \
  "閉じない文字列は読めない形として落とし、次のファイルへ持ち越さない" \
  run_with_root "$work/unclosed-string"
place_files "$work/shebang" a.rs $'#!/x "\n// 理由 "\nfn f() {}\n' b.rs $'#!/x /**\n// 理由 */\nfn f() {}\n' || exit 1
run_case deny "$(expected_lines_of "$work/shebang" 'a.rs:1: 読めない形(shebang)' 'a.rs:2: // 理由 "' \
  'b.rs:1: 読めない形(shebang)' 'b.rs:2: // 理由 */')" \
  "1 行目の shebang は読めない形として落とし、その中の文字列とコメントの開きを次の行へ持ち越さない" \
  run_with_root "$work/shebang"
place_files "$work/bom-shebang" a.rs "${bom}"$'#!/x "\n// 理由 "\nfn f() {}\n' || exit 1
run_case deny "$(expected_lines_of "$work/bom-shebang" 'a.rs:1: 読めない形(shebang)' 'a.rs:2: // 理由 "')" \
  "1 行目の BOM の後ろの shebang も読めない形として落とす" \
  run_with_root "$work/bom-shebang"
# ファイルを読む順は決まっていないので、どちらが先でも前のファイルの最後の行のコメントの持ち越しが出るように、2 つとも同じ形にする。
place_files "$work/shebang-after-comment" a.rs $'#!/x\nfn f() {}\n// a\n' b.rs $'#!/x\nfn f() {}\n// b\n' || exit 1
run_case deny "$(expected_lines_of "$work/shebang-after-comment" 'a.rs:1: 読めない形(shebang)' 'a.rs:3: // a' \
  'b.rs:1: 読めない形(shebang)' 'b.rs:3: // b')" \
  "前のファイルの最後の行のコメントを、次のファイルの 1 行目の shebang の行の報告へ持ち越さない" \
  run_with_root "$work/shebang-after-comment"

run_suffixed_literal_case suffixed-string '"a"' 1 \
  "文字列の直後の r を接尾辞と読み、後ろの通常のコメントを落とす" || exit 1
run_suffixed_literal_case suffixed-string-two-letters '"a"b' 1 \
  "文字列の直後の br を最後の字まで接尾辞と読み、後ろの通常のコメントを落とす" || exit 1
run_suffixed_literal_case suffixed-string-c '"a"c' 1 \
  "文字列の直後の cr を最後の字まで接尾辞と読み、後ろの通常のコメントを落とす" || exit 1
run_suffixed_literal_case suffixed-raw-string 'r"a"' 1 \
  "raw 文字列の直後の r を接尾辞と読み、後ろの通常のコメントを落とす" || exit 1
run_suffixed_literal_case suffixed-char "'a'" 1 \
  "識別子の字の文字の直後の r を接尾辞と読み、後ろの通常のコメントを落とす" || exit 1
run_suffixed_literal_case suffixed-symbol-char "'+'" 1 \
  "識別子の字でない文字の直後の r を接尾辞と読み、後ろの通常のコメントを落とす" || exit 1
run_suffixed_literal_case suffixed-escaped-char "'\\n'" 1 \
  "エスケープの文字の直後の r を接尾辞と読み、後ろの通常のコメントを落とす" || exit 1
run_suffixed_literal_case suffixed-multiline-string $'"a\nb"' 2 \
  "複数行の文字列の閉じの直後の r を接尾辞と読み、後ろの通常のコメントを落とす" || exit 1
run_suffixed_literal_case suffixed-multiline-raw-string $'r"a\nb"' 2 \
  "複数行の raw 文字列の閉じの直後の r を接尾辞と読み、後ろの通常のコメントを落とす" || exit 1
report deny "$(verdict_of line-comment-after-escaped-char a.rs $'const A: char = \'\\n\'// 理由\n;\n')" \
  "エスケープの文字の閉じの直後の通常のコメントを落とす"
report deny "$(verdict_of line-comment-after-symbol-char a.rs $'const A: char = \'+\'// 理由\n;\n')" \
  "識別子の字でない文字の閉じの直後の通常のコメントを落とす"

report deny "$(verdict_of why-indented a.rs $'fn f() {\n    /// Why: 理由\n    fn g() {}\n}\n')" \
  "字下げした doc の Why: を落とす"
report deny "$(verdict_of why-no-space a.rs $'///Why: 理由\nfn f() {}\n')" \
  "/// の直後に空白の無い Why: を落とす"
report deny "$(verdict_of why-full-width-colon a.rs $'/// Why：理由\nfn f() {}\n')" \
  "全角の ： の Why も落とす"
report deny "$(verdict_of why-half-width-parens-in-full-width a.rs $'/// Why not（`new()` で作る）: 理由\nfn f() {}\n')" \
  "全角の括弧の中に半角の括弧がある Why not（..）: を落とす"
report deny "$(verdict_of why-nested-full-width-parens a.rs $'/// Why not（A（B））: 理由\nfn f() {}\n')" \
  "全角の括弧の中に全角の括弧がある Why not（..）: を落とす"
report deny "$(verdict_of why-after-parens a.rs $'/// (注) Why: 理由\nfn f() {}\n')" \
  "行頭の括弧の後ろの Why: を落とす"
report deny "$(verdict_of why-space-before-colon a.rs $'/// Why : 理由\nfn f() {}\n')" \
  "Why と : の間に空白があっても落とす"
report deny "$(verdict_of why-after-rustc-whitespace a.rs "///${line_separator}"$'Why: 理由\nfn f() {}\n')" \
  "/// の後ろに rustc が空白と読む ASCII 以外の字を挟んだ Why: を落とす"
report deny "$(verdict_of why-no-space-in-block-doc a.rs $'/**Why: 理由 */\nfn f() {}\n')" \
  "/** の直後に空白の無い Why: を落とす"
report deny "$(verdict_of why-in-indented-block-doc a.rs $'impl S {\n    /**\n     * Why: 理由\n     */\n    fn f() {}\n}\n')" \
  "字下げしたブロックの doc の行頭の * の後ろの Why: を落とす"
report deny "$(verdict_of why-colon-at-line-end a.rs $'/**\nWhy:\n理由\n*/\nfn f() {}\n')" \
  "ブロックの doc の中の、: で終わる行の Why: を落とす"
report deny "$(verdict_of why-in-second-doc a.rs $'/** 距離。 */ /// Why: 理由\nfn f() {}\n')" \
  "同じ行でブロックの doc の後ろにある doc の Why: を落とす"
report pass "$(verdict_of two-docs-on-line a.rs $'/** 距離。 */ /// 単位はメートル。\nfn f() {}\n')" \
  "1 行に doc が 2 つ並んでいても通す"
report pass "$(verdict_of why-in-mid-sentence a.rs $'/// 見出しの Why: は書かない。\nfn f() {}\n')" \
  "doc の行の途中の Why: は拾わない"
report pass "$(verdict_of code-after-block-doc a.rs $'m!((/** Why (a */ b): u8);\n')" \
  "ブロックの doc を閉じた後ろのコードを doc の中身と読まない"
report pass "$(verdict_of block-doc-only a.rs $'/*! 語彙。 */\n/** 距離。\n * Why という語を含む説明。\n */\nfn f() {}\n')" \
  "ブロックの doc だけのファイルは通す"
report pass "$(verdict_of markers-in-literals a.rs $'pub const S: &[&str] = &["/* a */", r"// b", "\\\\"];\npub const C: char = \'"\';\npub const D: &str = "// c";\n')" \
  "1 行で閉じる文字列の中の /* と // を拾わず、文字の中の二重引用符を文字列の開きと読まない"
report pass "$(verdict_of crlf-doc a.rs $'/// 距離。\r\n///\r\nfn f() {}\r\n')" \
  "改行が CRLF の doc だけのファイルは通す"
report pass "$(verdict_of inner-attribute a.rs $'#![allow(dead_code)]\nfn f() {}\n')" \
  "1 行目の内側の属性を shebang と読まない"
report pass "$(verdict_of inner-attribute-after-space a.rs $'#! [allow(dead_code)]\nfn f() {}\n')" \
  "1 行目の #! と [ の間に空白がある内側の属性を shebang と読まない"
report pass "$(verdict_of inner-attribute-after-two-spaces a.rs $'#!  [allow(dead_code)]\nfn f() {}\n')" \
  "1 行目の #! と [ の間に空白が 2 つある内側の属性を shebang と読まない"
report pass "$(verdict_of inner-attribute-after-tab a.rs $'#!\t[allow(dead_code)]\nfn f() {}\n')" \
  "1 行目の #! と [ の間にタブがある内側の属性を shebang と読まない"
report pass "$(verdict_of outer-attribute a.rs $'#[derive(Debug)]\npub struct A;\n')" \
  "1 行目の外側の属性を shebang と読まない"
place_files "$work/shebang-with-bracket" a.rs $'#!/x [ "\n// 理由 "\nfn f() {}\n' || exit 1
run_case deny "$(expected_lines_of "$work/shebang-with-bracket" 'a.rs:1: 読めない形(shebang)' 'a.rs:2: // 理由 "')" \
  "1 行目の shebang の途中に [ があっても、内側の属性と読まない" \
  run_with_root "$work/shebang-with-bracket"
report pass "$(verdict_of newline-before-bracket a.rs $'#!\n[allow(dead_code)]\nfn f() {}\n')" \
  "1 行目の #! と [ の間に改行を挟んだ内側の属性を shebang と読まない"
place_files "$work/comment-before-bracket" a.rs $'#!/* c */[allow(dead_code)]\nfn f() {}\n' || exit 1
run_case deny "$(expected_lines_of "$work/comment-before-bracket" 'a.rs:1: #!/* c */[allow(dead_code)]')" \
  "1 行目の #! と [ の間に通常のコメントを挟んだ内側の属性は、shebang と読まずに通常のコメントの行として落とす" \
  run_with_root "$work/comment-before-bracket"
place_files "$work/comment-before-word" a.rs $'#!/* c */ x\nfn f() {}\n' || exit 1
run_case deny "$(expected_lines_of "$work/comment-before-word" 'a.rs:1: 読めない形(shebang)')" \
  "1 行目の #! の後ろの通常のコメントに [ でない字句が続くものは shebang と読み、その行のコメントを通常のコメントの行として出さない" \
  run_with_root "$work/comment-before-word"
place_files "$work/bang-only" a.rs $'#!\n' || exit 1
run_case deny "$(expected_lines_of "$work/bang-only" 'a.rs:1: 読めない形(shebang)')" \
  "#! だけのファイルは、後ろに字句が無いまま終わっても shebang と読んで落とす" \
  run_with_root "$work/bang-only"
place_files "$work/word-after-blank-line" a.rs $'#!\n\nx // c\n' || exit 1
run_case deny "$(expected_lines_of "$work/word-after-blank-line" 'a.rs:1: 読めない形(shebang)' 'a.rs:3: x // c')" \
  "1 行目の #! の後ろに空の行を挟んで 3 行目で [ でない字句が続くものは、3 行目で shebang と決め、3 行目を捨てずにその行のコメントも出す" \
  run_with_root "$work/word-after-blank-line"
report deny "$(verdict_of dir-ending-with-fixtures myfixtures/a.rs $'// 理由\n')" \
  "名前が fixtures で終わるだけのディレクトリの下は見る"
report deny "$(verdict_of file-named-fixtures src/fixtures.rs $'// 理由\n')" \
  "fixtures.rs という名前のファイルは見る"

place_files "$work/neighbor" a.rs $'fn f() {}\n' || exit 1
for neighbor in inherited-shell-state.sh test-file-path.sh rust-lexical.sh rust-tokens.sh; do
  run_without_neighbor_case "$neighbor" \
    "隣の $neighbor を読み込めなければ、そのことを出して検査できない" "$work/neighbor" || exit 1
done

mkdir -p "$work/scan-fails"
printf 'fn f() {}\n' >"$work/scan-fails/a.rs"
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^comment-style: .+/scan-fails の走査に失敗しました\(終了コード [1-9][0-9]*\)$' \
  "走査に失敗したら、失敗したことを出して検査できない" \
  env PATH="$failing_awk_prefix$PATH" bash "$script" "$work/scan-fails"

run_unavailable_case '^comment-style: .+/missing はディレクトリではありません$' \
  "根が無ければ、ディレクトリでないことを出して検査できない" \
  run_with_root "$work/missing"

# 根を渡さない呼び出し。カレントディレクトリに src と tests を置き、そこへ倒れないことを見る。
mkdir -p "$work/no-root/src" "$work/no-root/tests"
printf 'fn f() {}\n' >"$work/no-root/src/a.rs"
printf 'fn g() {}\n' >"$work/no-root/tests/b.rs"
no_root_usage_line='^comment-style: 根に検査するディレクトリ\(crates など\)を 1 つ以上渡してください（受け取った根の数: 0）$'
run_unavailable_case "$no_root_usage_line" \
  "根を渡さなければ、カレントディレクトリに src と tests があっても、何を渡すかを言って検査できない" \
  run_in_root "$work/no-root"

exit "$cases_failed"
