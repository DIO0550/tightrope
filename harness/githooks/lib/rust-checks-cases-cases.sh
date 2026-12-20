#!/usr/bin/env bash
#
# cargo の検査の判定表(`rust-checks-cases.sh`)の判定表。検査(`rust-checks.sh`)の約束(終了コードは cargo のもの・cargo の
# 標準エラーをそのまま流す)を崩した写しで、型エラーで落ちるケース(F12)が ok にならず、崩した形のとおりの判定で落ちるかを確かめる。
#
# 使い方: bash harness/githooks/lib/rust-checks-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# `cases-fixtures.sh` の `make_crate_workdir` で作った置き場(このリポジトリの `target/` の下)に、`harness/githooks/lib` と
# `.claude/hooks/lib` の `*.sh`(`cases-fixtures.sh` の `place_script_copies`)を元と同じ相対パスで写し、写しの
# `rust-checks-cases.sh` を走らせる。写しの判定表が組むクレートも写しの下(`make_crate_workdir` の Why のとおり、上の階層を
# このリポジトリにする)に置かれ、cargo が上へ探す `.cargo/config.toml` と toolchain はこのリポジトリのものになる。
# 写しの組み方は 3 つ。
# - clippy の起動が無い: 写しの `isolated-clippy.sh` を消す(clippy の検査が 127 で終わり、型エラーの見出しを出さない)
# - 標準エラーの行の前に文字を付ける: 写しの `rust-checks.sh` を `wrapped-rust-checks.sh` に改名し、`rust-checks.sh` の位置に、
#   同じディレクトリの `wrapped-rust-checks.sh` を受け取った引数のまま走らせ、標準出力は変えずに標準エラーの各行の前に `! ` を
#   付け、終了コードはそのまま返す包みを置く(型エラーの見出しは出るが、行の全体が見出しと一致しなくなる)
# - 終了コードを 1 にまとめる: 標準エラーの行の前に文字を付ける写しと同じく改名し、`rust-checks.sh` の位置に、標準出力と
#   標準エラーは変えずに、0 以外の終了コードを 1 にして返す包みを置く
#
# 表 BROKEN_COPIES(`F12 を照らすケースの番号|対照のケースの番号|写しの組み方|写しの説明`)は、組み方ごとに、写しの出力から
# `cases-fixtures.sh` の `verdict_of_case` で読んだ判定を 2 つ照らす。F12 を照らすケース(I1・E1・W1)は、F12 が `ok` にならない
# (`NG`)こと。対照のケース(C1〜C3)は、検査の判定を F12 と同じ `check_decision_of` で出す H1 と、要約で照らす R6 が、どちらも
# `ok` になること(写しが走り、包みが F12 の外を壊していないことの対照)。写しのほかのケースと写しの判定表の終了コードは見ない。
# I1・E1・W1 が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、BROKEN_COPIES の行を
# `cases-fixtures.sh` の `loop_heredoc_of` で読み直して回す IS1・ES1・WS1(F12 を照らすケースの番号の英字の後ろに `S` を付けた
# もの)で、表のループが置いた写しの判定表(表のループはその出力を残さない)を、`cases-fixtures.sh` の `run_in_parallel_per_tree`
# で写しごとに同時に走らせ直し、その出力から `cases-fixtures.sh` の `reported_decision_of_case` で読んだ F12 の照らした判定
# (`NG` の行の `got=` の値)が、IS1(clippy の起動が無い写し)では `broken exit=127 heading=no`、ES1(標準エラーの行の前に文字を
# 付ける写し)では `broken exit=101 heading=no`、WS1(終了コードを 1 にまとめる写し)では `broken exit=1 heading=yes` になること。
# 期待は F12 を照らすケースの番号ごとに定数で書き、期待を書いていない番号の行は、照らした判定によらず `NG` にする。
#
# 表の外の V1・V2 は、標準エラーの行の前に文字を付ける写し(E1)の包み(`rust-checks.sh`)を、写しの判定表を通さずに直に走らせ、
# `cases-fixtures.sh` の `rewritten_stderr_summary_of`(書き換えるコマンドは `printf '! %s\n'`)で照らす。そう照らす理由は
# `rewritten_stderr_summary_of` の doc が持つ。
# - V1 は、包みと、同じ写しの改名した検査(`wrapped-rust-checks.sh`)を照らし、`exit=2 prefixed=yes` になること。V1 が走らせるのは
#   包みと検査を引数無しで呼ぶ経路だけで、その経路の標準エラーは 1 行で検査は 2 で終わるので、各行に付けること・終了コードを
#   そのまま返すことは見分けられない
# - V2 は、包みを別のツリーへ写し、写す先のツリーの `wrapped-rust-checks.sh` の位置に、型エラーの抜粋と末尾の空行
#   (`mistyped_stderr_lines`)を標準エラーへ出して 101 で終わる偽の検査を置いて(`place_wrapper_over_fake_checks`)照らし、
#   `exit=101 prefixed=yes` になること。空行を含む各行に付けること・終了コードをそのまま返すことを見分ける
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

mistyped_label='F12 型エラーで落ちれば、エラーの抜粋に unwrap_used の語があっても deny と数えない'
formatting_label='H1 環境変数も設定ファイルも無ければ、整形されていない src/lib.rs で fmt が落ちる'
locked_test_label='R6 lock が依存と合っていれば、test は lock を書き換えず通る'

# 偽の検査(V2)が標準エラーへ出す、型エラーの抜粋と末尾の空行。
mistyped_stderr_lines=(
  'error[E0308]: mismatched types'
  ' --> src/lib.rs:1:21'
  '  |'
  '1 | pub fn f() -> u32 { "x" }'
  ''
)

# `<ツリー>` に、判定表と検査と、それらが読み込む lib を元と同じ相対パスで写し、組み方が決める形に壊す。写せない・壊せなければ
# 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`clippy の起動が無い` / `標準エラーの行の前に文字を付ける` / `終了コードを 1 にまとめる`。それ以外なら
#    1 を返す)
place_copy() {
  local tree="$1" kind="$2" dir
  for dir in harness/githooks/lib .claude/hooks/lib; do
    place_script_copies "$repo_root/$dir" "$tree/$dir" || return 1
  done
  case "$kind" in
    'clippy の起動が無い') rm -- "$tree/harness/githooks/lib/isolated-clippy.sh" ;;
    標準エラーの行の前に文字を付ける)
      printf '%s\n' 'exec 3>&1' \
        'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" 2>&1 >&3 3>&- | sed '"'"'s/^/! /'"'"' >&2 3>&-' \
        'exit "${PIPESTATUS[0]}"' |
        place_checks_wrapper "$tree"
      ;;
    '終了コードを 1 にまとめる')
      printf '%s\n' 'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" && exit 0' 'exit 1' |
        place_checks_wrapper "$tree"
      ;;
    *) return 1 ;;
  esac
}

# 写しの `rust-checks.sh` を同じディレクトリの `wrapped-rust-checks.sh` に改名し、`rust-checks.sh` の位置に、標準入力から
# 読んだ中身の包みを置く。改名できない・置けなければ 1 を返す。
#
# $1 写したツリー
place_checks_wrapper() {
  mv -- "$1/harness/githooks/lib/rust-checks.sh" "$1/harness/githooks/lib/wrapped-rust-checks.sh" || return 1
  place_program "$1/harness/githooks/lib/rust-checks.sh"
}

# 包みを置いたツリーの `harness/githooks/lib/rust-checks.sh`(包み)を、写す先のツリーの同じパスへ写し、写す先のツリーの
# `harness/githooks/lib/wrapped-rust-checks.sh`(包みが走らせる位置)に、渡した行を標準エラーへ出して渡した終了コードで終わる
# 偽の検査を `cases-fixtures.sh` の `place_program_with_stderr_lines` で置く。写せない・置けなければ 1 を返す。
#
# $1   包みを置いたツリー
# $2   写す先のツリー
# $3   偽の検査の終了コード
# $4.. 偽の検査が標準エラーへ出す行
place_wrapper_over_fake_checks() {
  local from="$1" to="$2" status="$3" lib=harness/githooks/lib
  shift 3
  mkdir -p "$to/$lib" || return 1
  cp -- "$from/$lib/rust-checks.sh" "$to/$lib/rust-checks.sh" || return 1
  place_program_with_stderr_lines "$to/$lib/wrapped-rust-checks.sh" "$status" "$@"
}

# 表のループが置いた写しの `rust-checks-cases.sh` を、標準入力を空にし、標準エラーを捨てて走らせ、標準出力を出す
# (`run_in_parallel_per_tree` が渡す組み方は読まない)。
#
# $1 写したツリー
output_of_placed_copy() {
  bash "$1/harness/githooks/lib/rust-checks-cases.sh" </dev/null 2>/dev/null
}

cases_before=$cases_reported
while IFS='|' read -r mistyped_case control_case kind description; do
  [ -n "$description" ] || continue
  copy_output=""
  place_copy "$work/$mistyped_case" "$kind" &&
    copy_output="$(bash "$work/$mistyped_case/harness/githooks/lib/rust-checks-cases.sh" </dev/null 2>/dev/null)"
  report NG "$(verdict_of_case "$copy_output" "$mistyped_label")" \
    "$mistyped_case $description写しでは、「$mistyped_label」は ok にならない"
  report "ok ok" "$(verdict_of_case "$copy_output" "$formatting_label") $(verdict_of_case "$copy_output" "$locked_test_label")" \
    "$control_case $description写しでも、「$formatting_label」と「$locked_test_label」は ok"
done <<'BROKEN_COPIES'
I1|C1|clippy の起動が無い|clippy の起動が無く、clippy の検査が型エラーの見出しを出さずに 127 で終わる
E1|C2|標準エラーの行の前に文字を付ける|標準エラーの各行の前に文字を付け、終了コードは 101 のまま型エラーの見出しの行を崩す
W1|C3|終了コードを 1 にまとめる|型エラーの見出しは出し、0 以外の終了コードを 1 にまとめる
BROKEN_COPIES
report_cases_ran BROKEN_COPIES "$cases_before"

report 'exit=2 prefixed=yes' \
  "$(rewritten_stderr_summary_of prefixed "$work/E1/harness/githooks/lib/rust-checks.sh" "$work/E1/harness/githooks/lib/wrapped-rust-checks.sh" printf '! %s\n')" \
  "V1 標準エラーの行の前に文字を付ける写しの包みは、改名した検査の使い方の経路の標準エラーの行の前に ! を付けて出し、2 で終わる"

place_wrapper_over_fake_checks "$work/E1" "$work/fake-checks-exit-101" 101 "${mistyped_stderr_lines[@]}" || exit 1
report 'exit=101 prefixed=yes' \
  "$(rewritten_stderr_summary_of prefixed "$work/fake-checks-exit-101/harness/githooks/lib/rust-checks.sh" "$work/fake-checks-exit-101/harness/githooks/lib/wrapped-rust-checks.sh" printf '! %s\n')" \
  "V2 標準エラーの行の前に文字を付ける写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を出して 101 で終わるとき、空行を含む各行の前に ! を付けて出し、101 で終わる"

broken_copies_table="$(loop_heredoc_of "$here/$(basename -- "${BASH_SOURCE[0]}")" BROKEN_COPIES)"
placed_copies=()
while IFS='|' read -r mistyped_case control_case kind description; do
  [ -n "$description" ] || continue
  placed_copies+=("$work/$mistyped_case" "$kind")
done <<<"$broken_copies_table"
run_in_parallel_per_tree output_of_placed_copy "${placed_copies[@]}" || exit 1

cases_before=$cases_reported
while IFS='|' read -r mistyped_case control_case kind description; do
  [ -n "$description" ] || continue
  mistyped_copy_output="$(<"$work/$mistyped_case.out")"
  case "$mistyped_case" in
    I1) expected_decision='broken exit=127 heading=no' ;;
    E1) expected_decision='broken exit=101 heading=no' ;;
    W1) expected_decision='broken exit=1 heading=yes' ;;
    *) expected_decision="$mistyped_case の照らした判定の期待が無い" ;;
  esac
  case_letter="${mistyped_case%%[0-9]*}"
  report "$expected_decision" "$(reported_decision_of_case "$mistyped_copy_output" "$mistyped_label")" \
    "${case_letter}S${mistyped_case#"$case_letter"} $description写しでは、「$mistyped_label」は $expected_decision と照らされる"
done <<<"$broken_copies_table"
report_cases_ran broken_copies_table "$cases_before"

exit "$cases_failed"
