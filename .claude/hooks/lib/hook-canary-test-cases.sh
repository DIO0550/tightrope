#!/usr/bin/env bash
#
# カナリアのテスト(`hook-canary-test.sh`)の判定表。フックの標準エラーが、突き合わせる文言の後ろにパイプの容量を超える
# 行を続けても、写しの `hook-canary-test.sh` が出るべき文言・出てはいけない文言を取り違えないかを確かめる。
#
# 使い方: bash .claude/hooks/lib/hook-canary-test-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリの `.claude/hooks/` に、`hook-canary-test.sh` と、それが読む `lib/cases-fixtures.sh` をそのまま写し、本物の `hook-canary.sh` を
# `hook-canary-real.sh` として、それが読む `lib/inherited-shell-settings.sh` と一緒に写し、`cases-fixtures.sh` の `lines_past_pipe_capacity` で並べた埋め草を `filler.txt` に置き、
# 偽の `hook-canary.sh` を置いて、写しの `hook-canary-test.sh` を表のために 1 回走らせる。偽物は受けた標準入力のまま本物を走らせて
# 終了コードを受け、本物の標準エラーは捨て、標準エラーに本物が出す「フックが発火しています」の 1 行と埋め草を出して、
# 本物の終了コードで終わる。外部コマンドは使わない(写しのテストはフックを、何もしない偽のコマンドだけを置いた PATH で
# 走らせる)。
#
# 偽物は本物の標準エラーを捨てるので、写しのケースのうち、本物の標準エラーにだけ出る文言(欠けているコマンドの報告)を
# 出るべきとするものは FAIL、出てはいけないとするものは ok になる。表の相手役(C1・C2)はこの 2 つで、出力の先頭の文言を
# 見る H1・H2 と同じ大きな出力のまま、出るべき文言・出てはいけない文言を見る枝がそれぞれ動いているかを確かめる。
#
# 表の前の 1 件(P1)は、写しを走らせる前提として、`filler.txt` の大きさがパイプの容量(`cases-fixtures.sh` の
# `pipe_capacity_bytes`)を超えるかを見る。
#
# 表(`期待|ケース名|対象のケース名`)の判定は、写しの `hook-canary-test.sh` の出力から `test_case_line_outcome_of` で読んだ、
# 対象のケースの結果。写しのほかのケースと写しの終了コードは見ない(偽物の出力では、写しのケースのいくつかが FAIL になり、写しは 1 で終わる)。
#
# 表の後の、写しを走らせない 4 件(L1〜L4)は、組んだ出力を `test_case_line_outcome_of` に直に渡す。
# - L1: `x ok   <ケース名>` の行と同じケースの `FAIL` の行から、`FAIL` の行の結果だけを読む
# - L2・L3: 対象のケース名の行が無い出力・同じ `ok   <ケース名>` の行が 2 行ある出力なら、`該当 <行数> 行` を出す
# - L4: ケース名を頭に持つ別の名前の `ok` の行・`FAIL` の行と、同じケースの `FAIL` の行から、後者の結果だけを読む
#
# 最後の 2 件(W1・W2)は、表と同じ写しを `cases-fixtures.sh` の `with_unwritable_here_string` で here-string の一時ファイルを
# 書けなくしてもう 1 回走らせ、H1・H2 と同じ対象のケースの結果を、表と同じく `test_case_line_outcome_of` で読む。写しの
# `hook-canary-test.sh` が文言を here-string で `grep` に渡して探す形にすると、出るべき文言を見る枝なら W1、出てはいけない
# 文言を見る枝なら W2 が NG になる。出力がパイプの容量を超える前提は P1 が、here-string の一時ファイルを書けなくなる前提は
# `cases-report-cases.sh` が見る。
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1
hooks_dir="${lib_dir%/*}"

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# `<ツリー>/.claude/hooks/` に、写しの `hook-canary-test.sh` と、それが読む写しの `lib/cases-fixtures.sh` と、本物の `hook-canary-real.sh` と、それが読む写しの `lib/inherited-shell-settings.sh` と、埋め草の `filler.txt` と、
# 偽の `hook-canary.sh` を置く。置けなければ 1 を返す。
#
# $1 写す先のツリー
place_copy() {
  local hooks="$1/.claude/hooks"
  mkdir -p "$hooks/lib" || return 1
  cp "$hooks_dir/hook-canary-test.sh" "$hooks/hook-canary-test.sh" || return 1
  cp "$lib_dir/cases-fixtures.sh" "$hooks/lib/cases-fixtures.sh" || return 1
  cp "$hooks_dir/hook-canary.sh" "$hooks/hook-canary-real.sh" || return 1
  cp "$lib_dir/inherited-shell-settings.sh" "$hooks/lib/inherited-shell-settings.sh" || return 1
  lines_past_pipe_capacity '埋め草の行' >"$hooks/filler.txt" || return 1
  place_program "$hooks/hook-canary.sh" <<'FAKE'
status=0
"$BASH" "${0%/*}/hook-canary-real.sh" 2>/dev/null || status=$?
printf '%s\n' 'hook-canary: このセッションでは PreToolUse のフックが発火しています' >&2
printf '%s\n' "$(<"${0%/*}/filler.txt")" >&2
exit "$status"
FAKE
}

# 写しの `hook-canary-test.sh` を走らせ、標準出力を返す(標準エラーは捨てる)。
#
# $1 写したツリー
run_copy() {
  bash "$1/.claude/hooks/hook-canary-test.sh" 2>/dev/null
}

# ファイルの大きさを、`cases-fixtures.sh` の `bytes_against_pipe_capacity_of` でパイプの容量と比べて出す
# (`容量を超える` / `容量以下`)。大きさを読めなければ `大きさを読めなかった`。
#
# $1 比べるファイル
file_against_pipe_capacity_of() {
  local bytes
  if ! bytes="$(wc -c <"$1")"; then
    echo 大きさを読めなかった
    return 0
  fi
  bytes_against_pipe_capacity_of "$bytes"
}

# 行が `*-test.sh` の 1 つのケースの結果の行か。`ok   <ケース名>` と一致するか、`FAIL <ケース名>: ` で始まるなら 0、
# そうでなければ 1 を返す。
#
# $1 行
# $2 対象のケース名
is_test_line_of_case() {
  case "$1" in
    "ok   $2" | "FAIL $2: "*) return 0 ;;
  esac
  return 1
}

# `*-test.sh` の出力から、`cases-fixtures.sh` の `case_line_of`(当てる関数は `is_test_line_of_case`)で選んだ行の
# 結果を出す。`FAIL <ケース名>: <理由>` の行なら `FAIL: <理由>`、それ以外の行なら `ok`。選べなければ `case_line_of` の
# 出力をそのまま出す。
#
# $1 `*-test.sh` の出力
# $2 対象のケース名
test_case_line_outcome_of() {
  local line
  if ! line="$(case_line_of "$1" "$2" is_test_line_of_case)"; then
    echo "$line"
    return 0
  fi
  if [[ "$line" == "FAIL "* ]]; then
    echo "FAIL: ${line#"FAIL $2: "}"
    return 0
  fi
  echo ok
}

filler_decision="写しを置けなかった"
output=""
if place_copy "$work/copy"; then
  filler_decision="$(file_against_pipe_capacity_of "$work/copy/.claude/hooks/filler.txt")"
  output="$(run_copy "$work/copy")"
fi
report 容量を超える "$filler_decision" "P1 偽のフックが本物の「発火しています」の行の後ろに出す埋め草は、パイプの容量を超える"

cases_before=$cases_reported
while IFS='|' read -r expected label target; do
  [ -n "$label" ] || continue
  report "$expected" "$(test_case_line_outcome_of "$output" "$target")" "$label"
done <<'CASES'
ok|H1 出るべき文言が出力の先頭にあり、その後ろにパイプの容量を超える行が続いても、写しの「echo hook-canary を止める」は ok|echo hook-canary を止める
FAIL: stderr に「フックが発火しています」が出た|H2 出てはいけない文言が出力の先頭にあり、その後ろにパイプの容量を超える行が続けば、写しの「ほかのコマンドは通す」はその文言が出たと言って FAIL|ほかのコマンドは通す
FAIL: stderr に「素通りします: jq」が無い|C1 出力がパイプの容量を超えても出るべき文言が無ければ、写しの「jq が無ければ名前を出す（cargo は出さない）」はその文言が無いと言って FAIL|jq が無ければ名前を出す（cargo は出さない）
ok|C2 出力がパイプの容量を超えても出てはいけない文言が無ければ、写しの「jq と cargo が揃っていれば欠けているとは出さない」は ok|jq と cargo が揃っていれば欠けているとは出さない
CASES
report_cases_ran CASES "$cases_before"

inline_output="$(printf '%s\n' 'x ok   L1対象' 'FAIL L1対象: 対照の理由')"
report 'FAIL: 対照の理由' "$(test_case_line_outcome_of "$inline_output" L1対象)" \
  "L1 行の途中に ok   <ケース名> を含んで終わる行は、そのケースの行と読まない"

report '該当 0 行' "$(test_case_line_outcome_of 'ok   別のケース' L2対象)" \
  "L2 対象のケース名の行が無ければ、該当 0 行 を出す"

duplicated_output="$(printf '%s\n' 'ok   L3対象' 'ok   L3対象')"
report '該当 2 行' "$(test_case_line_outcome_of "$duplicated_output" L3対象)" \
  "L3 同じケースの ok   <ケース名> の行が 2 行あれば、該当 2 行 を出す"

longer_name_output="$(printf '%s\n' 'ok   L4対象の続き' 'FAIL L4対象の続き: 別のケースの理由' 'FAIL L4対象: 対照の理由')"
report 'FAIL: 対照の理由' "$(test_case_line_outcome_of "$longer_name_output" L4対象)" \
  "L4 ケース名を頭に持つ別の名前の ok の行・FAIL の行は、そのケースの行と読まない"

unwritable_output="$(with_unwritable_here_string run_copy "$work/copy")"
report ok "$(test_case_line_outcome_of "$unwritable_output" 'echo hook-canary を止める')" \
  "W1 here-string の一時ファイルを書けなくても、出るべき文言が出力の先頭にあれば、写しの「echo hook-canary を止める」は ok"
report 'FAIL: stderr に「フックが発火しています」が出た' "$(test_case_line_outcome_of "$unwritable_output" 'ほかのコマンドは通す')" \
  "W2 here-string の一時ファイルを書けなくても、出てはいけない文言が出力の先頭にあれば、写しの「ほかのコマンドは通す」はその文言が出たと言って FAIL"

exit "$cases_failed"
