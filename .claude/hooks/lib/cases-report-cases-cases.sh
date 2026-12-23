#!/usr/bin/env bash
#
# 判定の読み取りと報告と照合の判定表(`cases-report-cases.sh`)の判定表。`cases-report.sh` を source する判定表を並べた
# 一覧がパイプの容量を超えても、`cases-report-cases.sh` が本物のルートで集めた判定表に相手役の
# `harness/githooks/lib/check-tally-cases.sh` が入っているかの照合を取り違えないか、崩した写しでその照合が ok にならず、崩した形の
# とおりの判定で落ちるかを確かめる。
#
# 使い方: bash .claude/hooks/lib/cases-report-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `.claude/hooks/lib/` の `cases-report-cases.sh`・`cases-report.sh`・`cases-fixtures.sh` を元と同じ相対パスで
# 写し、写しの `cases-report-cases.sh` を走らせる。写しの組み方は表の 3 列目で選ぶ。`大きな一覧で相手役を置く` と
# `大きな一覧で相手役を置かない` は、`cases-fixtures.sh` の `place_tables_past_pipe_capacity` で、`cases-report.sh` を source する
# 判定表(並べた一覧がパイプの容量を何倍も超える)を置く。`大きな一覧で相手役を置く` なら
# `harness/githooks/lib/check-tally-cases.sh` に、`cases-fixtures.sh` の `cases_report_table_body_of` を中身にしたスタブを置く。
# `大きな一覧で相手役を置かない` ならスタブを置かない。`一覧を出す grep が相手役を出してから 2 で終わる` なら判定表もスタブも
# 置かず、写しの根を引数に取るときだけ `harness/githooks/lib/check-tally-cases.sh` の絶対パスを 1 行出してから 2 で終わり、
# それ以外は本物の grep に渡す偽の grep(`cases-fixtures.sh` の `failing_program_path_prefix_in`)を写しの下に置いて、PATH の
# 先頭にその置き場を足して走らせる。
#
# 表の前の 1 件(P1)は、写しを走らせる前提として、`大きな一覧で相手役を置く` の写しの根から写しの
# `tables_sourcing_cases_report` と同じ条件で集めた判定表の一覧が、パイプの容量(`cases-fixtures.sh` の
# `pipe_capacity_bytes`)を超えるかを見る。
#
# 表(`期待|ケース名|写しの組み方|対象のケース名`)の判定は、写しの `cases-report-cases.sh` の出力から
# `cases-fixtures.sh` の `verdict_of_case` で読んだ、対象のケースの判定。写しのほかのケースと写しの終了コードは見ない。
# 期待が `NG` の行(N1・F1)が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、
# 表を `cases-fixtures.sh` の `loop_heredoc_of` で読み直し、期待が `NG` の行だけを回す NS1・FS1(ケース名の番号の英字の後ろに
# `S` を付けたもの)で、同じ写しの出力から `cases-fixtures.sh` の `reported_decision_of_case` で読んだ対象のケースの照らした判定
# (`NG` の行の `got=` の値)が、ケース名の番号ごとに定数で書いた期待(NS1 は `範囲に無い`、FS1 は `一覧を出せなかった`)になること。
# 期待を書いていない番号の行は、照らした判定によらず `NG` にする。写しの組み方が表に無い行は、`該当 0 行` と
# 照らされて `NG` になる。
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# `<ツリー>` に `cases-report-cases.sh` と `cases-report.sh` と `cases-fixtures.sh` を元と同じ相対パスで写し、組み方が決める
# ものを置く。組み方が `一覧を出す grep が相手役を出してから 2 で終わる` なら、写しを走らせるときに PATH の先頭に足す値を
# 出す(それ以外の組み方では何も出さない)。写せなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`大きな一覧で相手役を置く` / `大きな一覧で相手役を置かない` /
#    `一覧を出す grep が相手役を出してから 2 で終わる`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2" root file
  mkdir -p "$tree/.claude/hooks/lib" || return 1
  root="$(cd "$tree" && pwd)" || return 1
  for file in cases-report-cases.sh cases-report.sh cases-fixtures.sh; do
    cp "$lib_dir/$file" "$tree/.claude/hooks/lib/$file" || return 1
  done
  case "$kind" in
    大きな一覧で相手役を置く)
      cases_report_table_body_of | place_file_under "$tree" harness/githooks/lib/check-tally-cases.sh || return 1
      place_tables_past_pipe_capacity "$tree"
      ;;
    大きな一覧で相手役を置かない) place_tables_past_pipe_capacity "$tree" ;;
    '一覧を出す grep が相手役を出してから 2 で終わる')
      failing_program_path_prefix_in "$tree/failing-grep-bin" "$root/harness/githooks/lib/check-tally-cases.sh" grep "$root"
      ;;
    *) return 1 ;;
  esac
}

# 写しの `cases-report-cases.sh` を、渡した値を PATH の先頭に足して走らせ、標準出力を返す(標準エラーは捨てる)。
#
# $1 写したツリー
# $2 PATH の先頭に足す値(`place_copy` が出したもの。省くと何も足さない)
run_copy() {
  PATH="${2:-}$PATH" bash "$1/.claude/hooks/lib/cases-report-cases.sh" 2>/dev/null
}

# 根の下から写しの `tables_sourcing_cases_report` と同じ条件で集めた判定表の一覧の大きさを、`cases-fixtures.sh` の
# `bytes_against_pipe_capacity_of` でパイプの容量と比べて出す(`容量を超える` / `容量以下`)。一覧を出せなければ
# `一覧を出せなかった`。
#
# $1 集める根
table_list_against_pipe_capacity_of() {
  local bytes
  if ! bytes="$(grep -rlE --include='*.sh' --exclude-dir=node_modules --exclude-dir=.git \
    '^[[:space:]]*(source|\.)[[:space:]].*cases-report\.sh' "$1" | sort | wc -c)"; then
    echo 一覧を出せなかった
    return 0
  fi
  bytes_against_pipe_capacity_of "$bytes"
}

with_partner_output=""
large_list_decision="写しを置けなかった"
if place_copy "$work/with-partner" 大きな一覧で相手役を置く >/dev/null; then
  large_list_decision="$(table_list_against_pipe_capacity_of "$work/with-partner")"
  with_partner_output="$(run_copy "$work/with-partner")"
fi
report 容量を超える "$large_list_decision" "P1 写しの tables_sourcing_cases_report と同じ条件で置いた木から集めた判定表の一覧は、パイプの容量を超える"
no_partner_output=""
if place_copy "$work/no-partner" 大きな一覧で相手役を置かない >/dev/null; then
  no_partner_output="$(run_copy "$work/no-partner")"
fi
failing_grep_output=""
if failing_grep_prefix="$(place_copy "$work/failing-grep" '一覧を出す grep が相手役を出してから 2 で終わる')"; then
  failing_grep_output="$(run_copy "$work/failing-grep" "$failing_grep_prefix")"
fi

# 渡した組み方の写しの `cases-report-cases.sh` が出した標準出力を出す。
# 写しを置けなかった組み方と、`place_copy` が受けない組み方では何も出さない。
#
# $1 写しの組み方(`place_copy` の $2)
output_of_kind() {
  case "$1" in
    大きな一覧で相手役を置く) printf '%s' "$with_partner_output" ;;
    大きな一覧で相手役を置かない) printf '%s' "$no_partner_output" ;;
    '一覧を出す grep が相手役を出してから 2 で終わる') printf '%s' "$failing_grep_output" ;;
  esac
}

cases_before=$cases_reported
while IFS='|' read -r expected label kind target; do
  [ -n "$label" ] || continue
  output="$(output_of_kind "$kind")"
  report "$expected" "$(verdict_of_case "$output" "$target")" "$label"
done <<'CASES'
ok|L1 判定表を並べた一覧がパイプの容量を何倍も超えても、相手役を置けば写しの相手役の照合は ok|大きな一覧で相手役を置く|本物のルートで集めた判定表に harness/githooks/lib/check-tally-cases.sh が入っている
NG|N1 判定表を並べた一覧がパイプの容量を何倍も超えても、相手役を置かなければ写しの相手役の照合は ok にならない|大きな一覧で相手役を置かない|本物のルートで集めた判定表に harness/githooks/lib/check-tally-cases.sh が入っている
NG|F1 一覧を出す grep が相手役を出してから 0 以外で終われば、写しの相手役の照合は ok にならない|一覧を出す grep が相手役を出してから 2 で終わる|本物のルートで集めた判定表に harness/githooks/lib/check-tally-cases.sh が入っている
CASES
report_cases_ran CASES "$cases_before"

cases_table="$(loop_heredoc_of "$lib_dir/$(basename -- "$0")" CASES)"
cases_before=$cases_reported
while IFS='|' read -r expected label kind target; do
  [ -n "$label" ] || continue
  [ "$expected" = NG ] || continue
  case_id="${label%% *}"
  output="$(output_of_kind "$kind")"
  case "$case_id" in
    N1) expected_decision=範囲に無い ;;
    F1) expected_decision=一覧を出せなかった ;;
    *) expected_decision="$case_id の照らした判定の期待が無い" ;;
  esac
  case_letter="${case_id%%[0-9]*}"
  report "$expected_decision" "$(reported_decision_of_case "$output" "$target")" \
    "${case_letter}S${case_id#"$case_letter"} 写しの組み方が $kind なら、「$target」は $expected_decision と照らされる"
done <<<"$cases_table"
report_cases_ran cases_table "$cases_before"

exit "$cases_failed"
