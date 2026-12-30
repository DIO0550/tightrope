#!/usr/bin/env bash
#
# テストの置き場所の検査(`test-placement.sh`)の判定表。
#
# ケースごとに使い捨ての根を作ってファイルを置き、検査の終了コードと見出しから pass / deny を読む。
# 検査できなかったケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。
#
# 使い方: bash harness/githooks/lib/test-placement-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)" || exit 1
script="$here/test-placement.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

heading='^テストが実装と同じファイルにあります'
inline_tests=$'pub fn f() -> u8 { 1 }\n\n#[cfg(test)]\nmod tests {\n    #[test]\n    fn f_is_one() {}\n}\n'
out_of_line=$'pub fn f() -> u8 { 1 }\n\n#[cfg(test)]\nmod tests;\n'
test_fn=$'#[test]\nfn f_is_one() {}\n'

# 使い捨ての根に `<相対パス>=<中身>` のファイルを置き、検査の判定を 1 語で出す。
#
# $1 ケースの名前(根のディレクトリ名)
# $2 以降 置くファイル。`<相対パス>` と `<中身>` を交互に並べる
verdict_of() {
  local root="$work/$1"
  shift
  mkdir -p "$root"
  while [ "$#" -ge 2 ]; do
    mkdir -p "$(dirname "$root/$1")"
    printf '%s' "$2" >"$root/$1"
    shift 2
  done
  local output status
  output="$(bash "$script" "$root")"
  status=$?
  decide "$output" "$status" "$heading"
}

report deny "$(verdict_of inline a.rs "$inline_tests")" \
  "実装と同じファイルの mod tests { .. } を落とす"
report deny "$(verdict_of bare-test-fn a.rs "$test_fn")" \
  "mod tests を持たずに実装のファイルへ置いた #[test] を落とす"
report deny "$(verdict_of nested a/b.rs "$inline_tests")" \
  "下の階層の実装のファイルにあるテストも落とす"
report deny "$(verdict_of deep a/b/c/d/e/f/g/h/i/j/k/l.rs "$inline_tests")" \
  "深い階層の実装のファイルにあるテストも落とす"
report deny "$(verdict_of suffix-only a/contests.rs "$test_fn")" \
  "名前が tests.rs で終わるだけのファイルは置き場所に数えない"
report deny "$(verdict_of suffix-only-dir a/contests/x.rs "$test_fn")" \
  "名前が tests で終わるだけのディレクトリは置き場所に数えない"
report pass "$(verdict_of split a.rs "$out_of_line" a/tests.rs "$test_fn")" \
  "mod tests; と a/tests.rs に分けたテストは通す"
report pass "$(verdict_of crate-root lib.rs "$out_of_line" tests.rs "$test_fn")" \
  "クレートのルートが読む tests.rs は通す"
report pass "$(verdict_of tests-child a/tests.rs "$test_fn" a/tests/helpers.rs "$test_fn")" \
  "tests.rs を分けた tests/ の下のファイルは通す"
report pass "$(verdict_of no-tests a.rs 'pub fn f() -> u8 { 1 }')" \
  "テストが 1 つも無い根は通す"
report deny "$(verdict_of path-attr a.rs $'#[tokio::test]\nasync fn f_is_one() {}\n')" \
  "道のついたテストの属性(#[tokio::test])も落とす"
report deny "$(verdict_of cfg-attr-test a.rs $'#[cfg_attr(test, test)]\nfn f_is_one() {}\n')" \
  "#[cfg_attr(test, test)] も落とす"
report deny "$(verdict_of cfg-test-other-name a.rs $'#[cfg(test)]\n// 補助\n#[allow(unused)]\npub(crate) mod helpers {\n    fn h() {}\n}\n')" \
  "#[cfg(test)] の直後に中身ごと書いたモジュールは、名前が tests でなくても落とす"
report pass "$(verdict_of doc-example a.rs $'/// ```\n/// #[test]\n/// fn f() {}\n/// ```\npub fn f() {}\n')" \
  "doc コメントの例の中の #[test] は拾わない"
report pass "$(verdict_of in-string a.rs $'pub const S: &str = "#[test] mod tests {";\n')" \
  "文字列の中の #[test] / mod tests { は拾わない"
report pass "$(verdict_of cfg-test-then-code a.rs $'#[cfg(test)]\nuse std::fmt;\n\nmod real {\n    pub fn f() {}\n}\n')" \
  "#[cfg(test)] が別の項目に掛かった後のモジュールは拾わない"

# CDPATH が設定された環境。pre-push と同じく、検査と <根> を相対パスで渡す。検査の写しは、隣の `*.sh` ごと置く。
mkdir -p "$work/cdpath/harness/githooks/lib" "$work/cdpath/src/a"
place_script_copies "$here" "$work/cdpath/harness/githooks/lib" || exit 1
printf '%s' "$out_of_line" >"$work/cdpath/src/a.rs"
printf '%s' "$test_fn" >"$work/cdpath/src/a/tests.rs"
cdpath_output="$(cd "$work/cdpath" && CDPATH=. bash harness/githooks/lib/test-placement.sh src)"
cdpath_status=$?
report pass "$(decide "$cdpath_output" "$cdpath_status" "$heading")" \
  "CDPATH が設定されていても、置き場所を外れたテストが無い根は通す"

# 走査そのものの失敗。
mkdir -p "$work/scan-fails"
printf 'pub fn f() {}\n' >"$work/scan-fails/a.rs"
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^test-placement: .+/scan-fails の走査に失敗しました\(終了コード [1-9][0-9]*\)$' \
  "走査に失敗したら、失敗したことを出して検査できない" \
  env PATH="$failing_awk_prefix$PATH" bash "$script" "$work/scan-fails"

# 根そのものが `.../tests` の形。絶対パスで見ると a.rs が許されてしまう。
report deny "$(verdict_of rooted-in-tests/tests a.rs "$inline_tests")" \
  "根が tests/ の下にあっても、根の中の実装のファイルにあるテストは落とす"

# 根をそのまま付けて並べるかを、出力の中の根を `<根>` に置き換えて(`root_masked_answer_of`)照らす。根の中の改行で行が割れても、
# 置き換えてから行に分けるので割れない。名前が改行で終わる根の隣には改行の無い同じ名前の根を置き、置き場所を外れたテストは
# 改行で終わる側だけに置く。awk の `-v` がエスケープと読む綴り(`\t`・`\n`)を含む根と、頭が空白で `\` を含む名前の、行末に
# 空白のある行も照らす。
newline=$'\n'
trailing_space_tests=$'pub fn f() -> u8 { 1 }\n\n#[cfg(test)]\nmod tests {   \n    #[test]\n    fn f_is_one() {}\n}\n'

# 渡した根に `<相対パス>=<中身>` のファイルを置いて検査を走らせ、`root_masked_answer_of` の 1 行を出す。
#
# $1 根
# $2 以降 置くファイル。`<相対パス>` と `<中身>` を交互に並べる
masked_answer_of() {
  local root="$1" output status
  shift
  while [ "$#" -ge 2 ]; do
    mkdir -p "$root/$(dirname -- "$1")" || return 1
    printf '%s' "$2" >"$root/$1" || return 1
    shift 2
  done
  output="$(bash "$script" "$root")"
  status=$?
  root_masked_answer_of "$output" "$status" "$heading" "$root"
}

report pass "$(verdict_of newline-root a.rs 'pub fn f() -> u8 { 1 }')" \
  "対照: 名前が改行で終わる根の隣に置く、改行の無い同じ名前の根(newline-root)は、置き場所を外れたテストが無いので通す"
report "deny <根>/a.rs:4: mod tests {,<根>/a.rs:5:     #[test]" \
  "$(masked_answer_of "$work/newline-root$newline" a.rs "$inline_tests")" \
  "名前が改行で終わる根(newline-root<改行>)を渡すと、改行の無い同じ名前の隣の根を読まずに、渡した根のテストを、根をそのまま付けて並べて落とす"
report "deny <根>/a.rs:4: mod tests {,<根>/a.rs:5:     #[test]" \
  "$(masked_answer_of "$work/"'tab\t-back\nn' a.rs "$inline_tests")" \
  'awk がエスケープと読む綴り(\t・\n)を含む根を渡すと、タブ・改行に読み替えずに、根を書いたとおりに付けて並べる'
report 'deny <根>/ back\slash.rs:4: mod tests {   ,<根>/ back\slash.rs:5:     #[test]' \
  "$(masked_answer_of "$work/raw-lines" ' back\slash.rs' "$trailing_space_tests")" \
  '名前の頭が空白で \ を含むファイルの、行末に空白のある行を、頭と行末の空白と \ を残して並べる'

run_unavailable_case '^test-placement: .+/missing はディレクトリではありません$' \
  "根が無ければ、ディレクトリでないことを出して検査できない" \
  run_with_root "$work/missing"

# 根の数と中身。根を渡さない呼び出しは、カレントディレクトリに src を置き、そこへ倒れないことを見る。
root_usage_pattern='根に crate の src のディレクトリ\(crates/<crate>/src\)を 1 つ渡してください'
no_root_usage_line="^test-placement: ${root_usage_pattern}（受け取った根の数: 0）$"
empty_root_usage_line="^test-placement: ${root_usage_pattern}（受け取った根: 空）$"
two_roots_usage_line="^test-placement: ${root_usage_pattern}（受け取った根の数: 2）$"
mkdir -p "$work/no-root/src"
printf '%s' "$out_of_line" >"$work/no-root/src/a.rs"
run_unavailable_case "$no_root_usage_line" \
  "根を渡さなければ、カレントディレクトリに src があっても、何を渡すかを言って検査できない" \
  run_in_root "$work/no-root"
run_unavailable_case "$empty_root_usage_line" \
  "空の根を渡しても、何を渡すかを言って検査できない" \
  bash "$script" ""
mkdir -p "$work/two-roots/first" "$work/two-roots/second"
printf '%s' "$out_of_line" >"$work/two-roots/first/a.rs"
printf '%s' "$inline_tests" >"$work/two-roots/second/a.rs"
run_unavailable_case "$two_roots_usage_line" \
  "根を 2 つ渡すと、2 つ目に違反があっても、何を渡すかを言って検査できない" \
  bash "$script" "$work/two-roots/first" "$work/two-roots/second"

# 共有のファイルが読めないとき。検査の写しを、隣の、実体が通常のファイルの `*.sh` から共有のファイルの片方だけを除いて置く。
mkdir -p "$work/unshared"
printf '%s' "$inline_tests" >"$work/unshared/a.rs"
run_without_neighbor_case test-file-path.sh \
  "隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない" "$work/unshared" || exit 1
run_without_neighbor_case crate-src-root.sh \
  "隣の crate-src-root.sh を読み込めなければ、そのことを出して検査できない" "$work/unshared" || exit 1

# 共有のファイルが読み込む lib が読めないとき。検査の写しを、隣の、実体が通常のファイルの `*.sh` から
# `test-file-path.sh` が読み込む `root-directory.sh` だけを除いて置く。
lib_copy="$(script_copy_of "$work/without-lib-root-directory")" || exit 1
lib_copy_dir="$(CDPATH= cd -- "$work/without-lib-root-directory" && pwd)" || exit 1
rm -f -- "$lib_copy_dir/root-directory.sh" || exit 1
run_unavailable_case "^$(literal_ere_of "$lib_copy_dir/root-directory.sh を読み込めません")\$
^$(literal_ere_of "test-placement: $lib_copy_dir/test-file-path.sh を読み込めません")\$" \
  "隣の test-file-path.sh が root-directory.sh を読み込めなければ、そのことと test-file-path.sh を読み込めないことを出して検査できない" \
  bash "$lib_copy" "$work/unshared"

exit "$cases_failed"
