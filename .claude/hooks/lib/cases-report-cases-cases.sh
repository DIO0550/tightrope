#!/usr/bin/env bash
#
# 判定の読み取りと報告と照合の判定表(`cases-report-cases.sh`)の判定表。`cases-report.sh` を source する判定表を並べた
# 一覧がパイプの容量を超えても、`cases-report-cases.sh` が本物のルートで集めた判定表に相手役の
# `harness/githooks/lib/check-tally-cases.sh` が入っているかの照合を取り違えないか、崩した写しでその照合が ok にならず、崩した形の
# とおりの判定で落ちるかを確かめる。判定表の一覧を出す `grep`・判定表の最後の文を読む `grep` が行を出してから落ちたときに、写しの
# 最後の文の照合が ok と照らさないかも確かめる。`target/` の下の判定表を読むと落ちる `grep` でも、写しが判定表を一覧にできるかも
# 確かめる。写しの根の名前が `target`・`node_modules`・`.git` でも、写しが根の下の判定表を一覧にできるかも確かめる。
# `tables_sourcing_cases_report` が、空の根では grep を起こさずに失敗するかも確かめる。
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
# 置かず、引数に `-rlE` を含むとき(判定表の一覧を出す grep)だけ `harness/githooks/lib/check-tally-cases.sh` の絶対パスを 1 行出して
# から 2 で終わり、それ以外は本物の grep に渡す偽の grep(`cases-fixtures.sh` の `failing_program_path_prefix_in`)を写しの下に
# 置いて、PATH の先頭にその置き場を足して走らせる。`相手役だけを置く` なら `harness/githooks/lib/check-tally-cases.sh` の
# スタブだけを置く。
#
# 表の前の 2 件(P1・P2)は、写しを走らせる前提として、写しの `tables_sourcing_cases_report` と同じ条件で集めた判定表の一覧が、
# パイプの容量(`cases-fixtures.sh` の `pipe_capacity_bytes`)を超えるかを見る。P1 は `大きな一覧で相手役を置く` の写しの根から、
# P2 は名前が `target` のディレクトリに `place_tables_past_pipe_capacity` の判定表だけを置いた根から集める。
#
# 表(`期待|ケース名|写しの組み方|対象のケース名`)の判定は、写しの `cases-report-cases.sh` の出力から
# `cases-fixtures.sh` の `verdict_of_case` で読んだ、対象のケースの判定。写しのほかのケースと写しの終了コードは見ない。
# 期待が `NG` の行(N1・F1)が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、
# 表を `cases-fixtures.sh` の `loop_heredoc_of` で読み直し、期待が `NG` の行だけを回す NS1・FS1(ケース名の番号の英字の後ろに
# `S` を付けたもの)で、同じ写しの出力から `cases-fixtures.sh` の `reported_decision_of_case` で読んだ対象のケースの照らした判定
# (`NG` の行の `got=` の値)が、ケース名の番号ごとに定数で書いた期待(NS1 は `範囲に無い`、FS1 は `一覧を出せなかった`)になること。
# 期待を書いていない番号の行は、照らした判定によらず `NG` にする。写しの組み方が表に無い行は、`該当 0 行` と
# 照らされて `NG` になる。
#
# 表の後の 3 件(F2・F3・T1)は、F1 の写しを、写しに置いた偽の grep の代わりに別の偽の grep(`cases-fixtures.sh` の
# `intercepting_program_path_prefix_in` で置く)の置き場を PATH の先頭に足して走らせ直し、`reported_decision_of_case` で読んだ、
# 対象のケースの照らした判定が、F2・F3 は `NG`、T1 は `範囲にある` になるかを見る。F2・F3 は `ケース名|落ちる 1 つ目の引数` の表で
# 回し、偽物は、1 つ目の引数がその綴り(F2 は一覧を出す grep の `-rlE`、F3 は最後の文を読む grep の `-vE`)のときだけ、本物が選んだ行を
# 出してから 2 で終わる。対象は写しの `最後の文が exit "$cases_failed" なら ok`。T1 は、写しの根の
# `harness/githooks/lib/check-tally-cases.sh` と `target/cases.x/a-cases.sh` に、`cases_report_table_body_of` を中身にしたスタブを
# 置いてから走らせる。偽物は、1 つ目の引数が `-rlE` で、本物の出す一覧に写しの根の `target/` の下のパスがあるときだけ、何も出さずに
# 2 で終わる。対象は写しの相手役の照合。
#
# 最後の 3 件(R1〜R3。`ケース名|根の名前` の表で回す)は、名前が `target`・`node_modules`・`.git` のディレクトリを写しの根にして
# `相手役だけを置く` で写し、写しの根の下に、根と同じ名前のディレクトリの下の `x-cases.sh` と、根の直下の隠しディレクトリの下の
# `.h/y-cases.sh` の 2 本の判定表(中身はどちらも `cases_report_table_body_of`)を置いて走らせる。`reported_decision_of_case` で
# 写しの出力から読んだ、相手役の照合の照らした判定と、`x-cases.sh`・`.h/y-cases.sh` の最後の文を照らした行の答え(行が無ければ
# `該当 0 行`)を、`・` でつないで `範囲にある・該当 0 行・ok` になるかを見る。
#
# 最後の 1 件(E1)は写しを走らせず、`cases-report-cases.sh` から `tables_sourcing_cases_report` の定義(`tables_sourcing_cases_report() {`
# の行から、次の `}` だけの行まで)を読んでサブシェルで定義し、受け取った引数を一時ディレクトリのファイルに書いて何も出さずに 0 で
# 終わる偽の grep(`intercepting_program_path_prefix_in` で置く)の置き場を PATH の先頭に足して、空の根で呼ぶ。終了コードと、偽の
# grep が引数を書いたかを `・` でつないで、`終了コード 2・grep を起こさなかった` になるかを見る。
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
#    `一覧を出す grep が相手役を出してから 2 で終わる` / `相手役だけを置く`。それ以外なら 1 を返す)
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
      failing_program_path_prefix_in "$tree/failing-grep-bin" "$root/harness/githooks/lib/check-tally-cases.sh" grep -rlE
      ;;
    相手役だけを置く) cases_report_table_body_of | place_file_under "$tree" harness/githooks/lib/check-tally-cases.sh ;;
    *) return 1 ;;
  esac
}

# 写しの `cases-report-cases.sh` を、渡した値を PATH の先頭に足して走らせ、標準出力を返す(標準エラーは捨てる)。
#
# $1 写したツリー
# $2 PATH の先頭に足す値(`place_copy` か、偽の grep を置く関数が出したもの。省くと何も足さない)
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
  if ! bytes="$(grep -rlE --include='*.sh' --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=target \
    '^[[:space:]]*(source|\.)[[:space:]].*cases-report\.sh' "$1/" | sort | wc -c)"; then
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
named_large_list_decision="判定表を置けなかった"
if place_tables_past_pipe_capacity "$work/named-large/target"; then
  named_large_list_decision="$(table_list_against_pipe_capacity_of "$work/named-large/target")"
fi
report 容量を超える "$named_large_list_decision" \
  "P2 根の名前が target でも、写しの tables_sourcing_cases_report と同じ条件で置いた木から集めた判定表の一覧は、パイプの容量を超える"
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

# 1 つ目の引数が渡した綴りのときだけ、本物の grep が選んだ行を出してから 2 で終わり、それ以外は本物に渡す偽の grep を置き、PATH の
# 先頭に足す値を出す。置けなければ 1 を返す。
#
# $1 置くディレクトリ
# $2 落ちる 1 つ目の引数の綴り
printed_then_failing_grep_path_prefix_in() {
  local real_grep
  real_grep="$(type -P grep)" || return 1
  printf '[ "${1:-}" != %q ] || { %q "$@"; exit 2; }\n' "$2" "$real_grep" | intercepting_program_path_prefix_in "$1" grep
}

cases_before=$cases_reported
while IFS='|' read -r label failing_argument; do
  decision="落ちる grep を置けなかった"
  if prefix="$(printed_then_failing_grep_path_prefix_in "$work/printed-then-failing$failing_argument-bin" "$failing_argument")"; then
    output="$(run_copy "$work/failing-grep" "$prefix")"
    decision="$(reported_decision_of_case "$output" '最後の文が exit "$cases_failed" なら ok')"
  fi
  report NG "$decision" "$label"
done <<'PRINTED_THEN_FAILING_CASES'
F2 判定表の一覧を出す grep が一覧を出してから 2 で終われば、写しの最後の文の照合は、一覧に出た判定表の最後の文が正しくても ok とせず NG と照らされる|-rlE
F3 最後の文を読む grep が行を出してから 2 で終われば、写しの最後の文の照合は、読めた行が正しくても ok とせず NG と照らされる|-vE
PRINTED_THEN_FAILING_CASES
report_cases_ran PRINTED_THEN_FAILING_CASES "$cases_before"

target_dir_decision="相手役・target の下の判定表・落ちる grep のどれかを置けなかった"
if real_grep="$(type -P grep)" &&
  failing_grep_root="$(cd "$work/failing-grep" && pwd)" &&
  cases_report_table_body_of | place_file_under "$failing_grep_root" harness/githooks/lib/check-tally-cases.sh &&
  cases_report_table_body_of | place_file_under "$failing_grep_root" target/cases.x/a-cases.sh &&
  target_dir_grep_prefix="$(printf '[ "${1:-}" = -rlE ] && %q -qF -- %q <<<"$(%q "$@")" && exit 2\n' "$real_grep" "$failing_grep_root/target/" "$real_grep" |
    intercepting_program_path_prefix_in "$work/target-grep-bin" grep)"; then
  target_dir_output="$(run_copy "$failing_grep_root" "$target_dir_grep_prefix")"
  target_dir_decision="$(reported_decision_of_case "$target_dir_output" '本物のルートで集めた判定表に harness/githooks/lib/check-tally-cases.sh が入っている')"
fi
report 範囲にある "$target_dir_decision" "T1 target の下を読むと 2 で終わる grep でも、写しの相手役の照合は、判定表を一覧にして 範囲にある と照らされる"

cases_before=$cases_reported
while IFS='|' read -r label root_name; do
  named_root="$work/named-root/$root_name"
  decision="写しか根の下の判定表を置けなかった"
  if place_copy "$named_root" 相手役だけを置く >/dev/null &&
    cases_report_table_body_of | place_file_under "$named_root" "$root_name/x-cases.sh" &&
    cases_report_table_body_of | place_file_under "$named_root" .h/y-cases.sh; then
    output="$(run_copy "$named_root")"
    decision="$(reported_decision_of_case "$output" '本物のルートで集めた判定表に harness/githooks/lib/check-tally-cases.sh が入っている')"
    decision+="・$(reported_decision_of_case "$output" "$root_name/x-cases.sh の最後の文が exit \"\$cases_failed\" になっている")"
    decision+="・$(reported_decision_of_case "$output" '.h/y-cases.sh の最後の文が exit "$cases_failed" になっている')"
  fi
  report '範囲にある・該当 0 行・ok' "$decision" "$label"
done <<'NAMED_ROOT_CASES'
R1 写しの根の名前が target でも、写しの相手役の照合は 範囲にある と照らされ、写しの根の下の target/ の判定表は照らされず、根の直下の隠しディレクトリの判定表は照らされる|target
R2 写しの根の名前が node_modules でも、写しの相手役の照合は 範囲にある と照らされ、写しの根の下の node_modules/ の判定表は照らされず、根の直下の隠しディレクトリの判定表は照らされる|node_modules
R3 写しの根の名前が .git でも、写しの相手役の照合は 範囲にある と照らされ、写しの根の下の .git/ の判定表は照らされず、根の直下の隠しディレクトリの判定表は照らされる|.git
NAMED_ROOT_CASES
report_cases_ran NAMED_ROOT_CASES "$cases_before"

empty_root_decision="関数か偽の grep を置けなかった"
empty_root_grep_record="$work/empty-root-grep-arguments"
if listing_function="$(awk '$0 == "tables_sourcing_cases_report() {" { inside = 1 } inside { print } inside && $0 == "}" { exit }' \
  "$lib_dir/cases-report-cases.sh")" &&
  [ -n "$listing_function" ] &&
  recording_grep_prefix="$(printf 'printf "%%s\\n" "$@" >>%q\nexit 0\n' "$empty_root_grep_record" |
    intercepting_program_path_prefix_in "$work/recording-grep-bin" grep)"; then
  empty_root_decision="$(
    eval "$listing_function"
    PATH="$recording_grep_prefix$PATH" tables_sourcing_cases_report "" >/dev/null 2>&1
    printf '終了コード %s' "$?"
  )"
  if [ -e "$empty_root_grep_record" ]; then
    empty_root_decision+="・grep を起こした"
  else
    empty_root_decision+="・grep を起こさなかった"
  fi
fi
report '終了コード 2・grep を起こさなかった' "$empty_root_decision" "E1 根が空なら、tables_sourcing_cases_report は grep を起こさずに 2 を返す"

exit "$cases_failed"
