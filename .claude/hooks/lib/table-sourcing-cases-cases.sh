#!/usr/bin/env bash
#
# 判定表が共有の lib を読む行の判定表(`table-sourcing-cases.sh`)の判定表。判定表を並べた一覧と、
# `chained-conditions-cases.sh` が出す ok の行がパイプの容量を超えても、`table-sourcing-cases.sh` が本物のルートで集めた
# 判定表の照合(C2)と、`chained-conditions-cases.sh` の走らせ方の判定(A1・A5)を取り違えないか、崩した写しで C2・A1 が ok に
# ならず、崩した形のとおりの判定で落ちるかを確かめる。判定表の一覧を出す `find`・守られている行を除く `grep` が落ちたときに、写しの
# 照合の表(B1・B2)が ok と照らさないかも確かめる。`target/` の下まで歩くと落ちる `find` でも、写しが判定表を一覧にできるかも確かめる。
# 写しの根の名前が `target`・`node_modules`・`.git` でも、写しが根の下の判定表を一覧にできるかも確かめる。
#
# 使い方: bash .claude/hooks/lib/table-sourcing-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `.claude/hooks/lib/` の `table-sourcing-cases.sh`・`cases-report.sh`・`cases-fixtures.sh` を元と同じ
# 相対パスで写し、写しの `table-sourcing-cases.sh` を走らせる。写しの組み方は表の 3 列目で選ぶ。
# `大きな一覧・大きな ok の出力で 0 で終わる` と `大きな一覧で相手を置かない・大きな ok の出力で 1 で終わる` は、写しの根に
# `harness/githooks/lib/chained-conditions-cases.sh` の偽物(`cases-fixtures.sh` の `place_chained_conditions_past_pipe_capacity`
# で、`ok   偽のケース` の行を出す)と、`cases-fixtures.sh` の `place_tables_past_pipe_capacity` の判定表(並べた一覧がパイプの
# 容量を何倍も超える)を置く。`大きな一覧・大きな ok の出力で 0 で終わる` なら `.github/scripts/check-pr-closing-issue-cases.sh`
# のスタブを置き、偽物は 0 で終わる。`大きな一覧で相手を置かない・大きな ok の出力で 1 で終わる` ならスタブを置かず、偽物は
# 1 で終わる。`一覧を出す find が相手を出してから 2 で終わる` なら偽物も判定表もスタブも置かず、写しの根を引数に取るときだけ
# `.github/scripts/check-pr-closing-issue-cases.sh` の絶対パスを 1 行出してから 2 で終わり、それ以外は本物の find に渡す偽の
# find(`cases-fixtures.sh` の `failing_program_path_prefix_in`)を写しの下に置いて、PATH の先頭にその置き場を足して走らせる。
# `相手だけを置く` なら `.github/scripts/check-pr-closing-issue-cases.sh` のスタブだけを置く。
#
# 表の前の 2 件(P1・P2)は、写しを走らせる前提として、写しの `tables_of` と同じ条件で集めた判定表の一覧が、パイプの容量
# (`cases-fixtures.sh` の `pipe_capacity_bytes`)を超えるかを見る。P1 は `大きな一覧・大きな ok の出力で 0 で終わる` の写しの根から、
# P2 は名前が `target` のディレクトリに `place_tables_past_pipe_capacity` の判定表だけを置いた根から集める。
#
# 表(`期待|ケース名|写しの組み方|対象のケース名`)の判定は、写しの `table-sourcing-cases.sh` の出力から
# `cases-fixtures.sh` の `verdict_of_case` で読んだ、対象のケースの判定。写しのほかのケースと写しの終了コードは見ない
# (偽物は写しの壊した lib を読まないので、写しの A1〜A5 は組み方によって食い違う)。
# 期待が `NG` の行(N1・N2・F1)が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、
# 表を `cases-fixtures.sh` の `loop_heredoc_of` で読み直し、期待が `NG` の行だけを回す NS1・NS2・FS1(ケース名の番号の英字の後ろに
# `S` を付けたもの)で、同じ写しの出力から `cases-fixtures.sh` の `reported_decision_of_case` で読んだ対象のケースの照らした判定
# (`NG` の行の `got=` の値)が、ケース名の番号ごとに定数で書いた期待(NS1 は `範囲に無い`、NS2 は `1:あり`、FS1 は
# `一覧を出せなかった`)になること。期待を書いていない番号の行は、照らした判定によらず `NG` にする。写しの組み方が表に無い行は、
# `該当 0 行` と照らされて `NG` になる。
#
# 表の後の 3 件(F2・G1・T1)は、F1 の写しを、写しに置いた偽の find の代わりに別の偽物の置き場を PATH の先頭に足して走らせ直し、
# `reported_decision_of_case` で読んだ、対象のケースの照らした判定が、F2・G1 は `NG`、T1 は `範囲にある` になるかを見る。
# F2 の偽物は、どの引数でも本物の一覧を出してから 2 で終わる find(`cases-fixtures.sh` の
# `listed_then_failing_find_path_prefix_of`)で、対象は写しの B1。G1 の偽物は、
# 1 つ目の引数が `-vE` のときだけ何も出さずに 2 で終わり、それ以外は本物に渡す grep(`cases-fixtures.sh` の
# `intercepting_program_path_prefix_in`)で、対象は写しの B2。T1 は、写しの根に `.github/scripts/check-pr-closing-issue-cases.sh` の
# スタブとディレクトリ `target/cases.x/` を置いてから走らせる。偽物は、渡された式の後ろに、`target/cases.x/` に着いたら 0 以外で終わる
# 式を足して本物に渡す find(同じ `intercepting_program_path_prefix_in`)で、対象は写しの C2。
#
# 最後の 3 件(R1〜R3。`ケース名|根の名前` の表で回す)は、名前が `target`・`node_modules`・`.git` のディレクトリを写しの根にして
# `相手だけを置く` で写し、写しの根の下に根と同じ名前のディレクトリと、その下の判定表 `x-cases.sh` を置いて走らせる。
# `reported_decision_of_case` で写しの出力から読んだ、C2 の照らした判定と、`x-cases.sh` を照らした行の答え(行が無ければ
# `該当 0 行`)を、`・` でつないで `範囲にある・該当 0 行` になるかを見る。
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# `<ツリー>` に `table-sourcing-cases.sh` と `cases-report.sh` と `cases-fixtures.sh` を元と同じ相対パスで写し、組み方が
# 決めるものを置く。組み方が `一覧を出す find が相手を出してから 2 で終わる` なら、写しを走らせるときに PATH の先頭に足す値を
# 出す(それ以外の組み方では何も出さない)。写せなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`大きな一覧・大きな ok の出力で 0 で終わる` / `大きな一覧で相手を置かない・大きな ok の出力で 1 で終わる` /
#    `一覧を出す find が相手を出してから 2 で終わる` / `相手だけを置く`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2" root file
  mkdir -p "$tree/.claude/hooks/lib" || return 1
  root="$(cd "$tree" && pwd)" || return 1
  for file in table-sourcing-cases.sh cases-report.sh cases-fixtures.sh; do
    cp "$lib_dir/$file" "$tree/.claude/hooks/lib/$file" || return 1
  done
  case "$kind" in
    '大きな一覧・大きな ok の出力で 0 で終わる')
      printf '#!/usr/bin/env bash\n' | place_file_under "$tree" .github/scripts/check-pr-closing-issue-cases.sh || return 1
      place_chained_conditions_past_pipe_capacity "$tree" 'ok   偽のケース' 0 || return 1
      place_tables_past_pipe_capacity "$tree"
      ;;
    '大きな一覧で相手を置かない・大きな ok の出力で 1 で終わる')
      place_chained_conditions_past_pipe_capacity "$tree" 'ok   偽のケース' 1 || return 1
      place_tables_past_pipe_capacity "$tree"
      ;;
    '一覧を出す find が相手を出してから 2 で終わる')
      failing_program_path_prefix_in "$tree/failing-find-bin" "$root/.github/scripts/check-pr-closing-issue-cases.sh" \
        find "$root"
      ;;
    相手だけを置く)
      printf '#!/usr/bin/env bash\n' | place_file_under "$tree" .github/scripts/check-pr-closing-issue-cases.sh
      ;;
    *) return 1 ;;
  esac
}

# 写しの `table-sourcing-cases.sh` を、渡した値を PATH の先頭に足して走らせ、標準出力を返す(標準エラーは捨てる)。
#
# $1 写したツリー
# $2 PATH の先頭に足す値(`place_copy` か、`cases-fixtures.sh` の偽物を置く関数が出したもの。省くと何も足さない)
run_copy() {
  PATH="${2:-}$PATH" bash "$1/.claude/hooks/lib/table-sourcing-cases.sh" 2>/dev/null
}

# 根の下から写しの `tables_of` と同じ条件で集めた判定表の一覧の大きさを、`cases-fixtures.sh` の
# `bytes_against_pipe_capacity_of` でパイプの容量と比べて出す(`容量を超える` / `容量以下`)。一覧を出せなければ
# `一覧を出せなかった`。
#
# $1 集める根
table_list_against_pipe_capacity_of() {
  local bytes
  if ! bytes="$(find "$1" -mindepth 1 \( -name .git -o -name target -o -name node_modules \) -prune -o -type f -name '*-cases.sh' -print | sort | wc -c)"; then
    echo 一覧を出せなかった
    return 0
  fi
  bytes_against_pipe_capacity_of "$bytes"
}

large_ok_output=""
large_list_decision="写しを置けなかった"
if place_copy "$work/ok-0" '大きな一覧・大きな ok の出力で 0 で終わる' >/dev/null; then
  large_list_decision="$(table_list_against_pipe_capacity_of "$work/ok-0")"
  large_ok_output="$(run_copy "$work/ok-0")"
fi
report 容量を超える "$large_list_decision" "P1 写しの tables_of と同じ条件で置いた木から集めた判定表の一覧は、パイプの容量を超える"
named_large_list_decision="判定表を置けなかった"
if place_tables_past_pipe_capacity "$work/named-large/target"; then
  named_large_list_decision="$(table_list_against_pipe_capacity_of "$work/named-large/target")"
fi
report 容量を超える "$named_large_list_decision" \
  "P2 根の名前が target でも、写しの tables_of と同じ条件で置いた木から集めた判定表の一覧は、パイプの容量を超える"
no_partner_output=""
if place_copy "$work/no-partner-1" '大きな一覧で相手を置かない・大きな ok の出力で 1 で終わる' >/dev/null; then
  no_partner_output="$(run_copy "$work/no-partner-1")"
fi
failing_find_output=""
if failing_find_prefix="$(place_copy "$work/failing-find" '一覧を出す find が相手を出してから 2 で終わる')"; then
  failing_find_output="$(run_copy "$work/failing-find" "$failing_find_prefix")"
fi

# 渡した組み方の写しの `table-sourcing-cases.sh` が出した標準出力を出す。
# 写しを置けなかった組み方と、`place_copy` が受けない組み方では何も出さない。
#
# $1 写しの組み方(`place_copy` の $2)
output_of_kind() {
  case "$1" in
    '大きな一覧・大きな ok の出力で 0 で終わる') printf '%s' "$large_ok_output" ;;
    '大きな一覧で相手を置かない・大きな ok の出力で 1 で終わる') printf '%s' "$no_partner_output" ;;
    '一覧を出す find が相手を出してから 2 で終わる') printf '%s' "$failing_find_output" ;;
  esac
}

cases_before=$cases_reported
while IFS='|' read -r expected label kind target; do
  [ -n "$label" ] || continue
  output="$(output_of_kind "$kind")"
  report "$expected" "$(verdict_of_case "$output" "$target")" "$label"
done <<'CASES'
ok|L1 判定表を並べた一覧がパイプの容量を何倍も超えても、相手の判定表を置けば写しの C2 は ok|大きな一覧・大きな ok の出力で 0 で終わる|C2 本物のルートで集めた判定表に .github/scripts/check-pr-closing-issue-cases.sh が入っている
ok|L2 chained-conditions-cases.sh がパイプの容量を超える ok の行を出して 0 で終われば、写しの A5 は ok|大きな一覧・大きな ok の出力で 0 で終わる|A5 どの lib も壊さなければ、ケースを最後まで走らせて 0 で終わる
NG|N1 判定表を並べた一覧がパイプの容量を何倍も超えても、相手の判定表を置かなければ写しの C2 は ok にならない|大きな一覧で相手を置かない・大きな ok の出力で 1 で終わる|C2 本物のルートで集めた判定表に .github/scripts/check-pr-closing-issue-cases.sh が入っている
NG|N2 chained-conditions-cases.sh がパイプの容量を超える ok の行を出して 1 で終われば、写しの A1 は ok にならない|大きな一覧で相手を置かない・大きな ok の出力で 1 で終わる|A1 cases-pair-brackets-check.sh の末尾が構文エラーなら、ケースを走らせずに 1 で終わる
NG|F1 一覧を出す find が相手の判定表を出してから 0 以外で終われば、写しの C2 は ok にならない|一覧を出す find が相手を出してから 2 で終わる|C2 本物のルートで集めた判定表に .github/scripts/check-pr-closing-issue-cases.sh が入っている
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
    N2) expected_decision=1:あり ;;
    F1) expected_decision=一覧を出せなかった ;;
    *) expected_decision="$case_id の照らした判定の期待が無い" ;;
  esac
  case_letter="${case_id%%[0-9]*}"
  report "$expected_decision" "$(reported_decision_of_case "$output" "$target")" \
    "${case_letter}S${case_id#"$case_letter"} 写しの組み方が $kind なら、「$target」は $expected_decision と照らされる"
done <<<"$cases_table"
report_cases_ran cases_table "$cases_before"

listed_then_failing_find_decision="一覧を出してから落ちる find を置けなかった"
if listed_then_failing_find_prefix="$(listed_then_failing_find_path_prefix_of "$work")"; then
  listed_then_failing_find_output="$(run_copy "$work/failing-find" "$listed_then_failing_find_prefix")"
  listed_then_failing_find_decision="$(reported_decision_of_case "$listed_then_failing_find_output" 'B1 共有の lib を読む行が「または exit 1」で終われば ok')"
fi
report NG "$listed_then_failing_find_decision" "F2 どの find も一覧を出してから 2 で終われば、写しの B1 は、一覧に出た判定表が守られていても ok とせず NG と照らされる"

failing_grep_decision="落ちる grep を置けなかった"
if failing_grep_prefix="$(intercepting_program_path_prefix_in "$work/failing-grep-bin" grep <<<'[ "${1:-}" != -vE ] || exit 2')"; then
  failing_grep_output="$(run_copy "$work/failing-find" "$failing_grep_prefix")"
  failing_grep_decision="$(reported_decision_of_case "$failing_grep_output" 'B2 共有の lib を読む行が「または exit」で終わらなければ NG')"
fi
report NG "$failing_grep_decision" "G1 守られている行を除く grep が 2 で終われば、写しの B2 は、守られていない行のある判定表を ok とせず、行の位置の無い NG と照らされる"

target_dir_decision="相手の判定表・target の下のディレクトリ・落ちる find のどれかを置けなかった"
if place_file_under "$work/failing-find" .github/scripts/check-pr-closing-issue-cases.sh <<<'#!/usr/bin/env bash' &&
  mkdir -p "$work/failing-find/target/cases.x" &&
  target_dir_find_prefix="$(printf 'set -- "$@" -o -samefile %q -exec false {} +\n' "$work/failing-find/target/cases.x" |
    intercepting_program_path_prefix_in "$work/target-find-bin" find)"; then
  target_dir_output="$(run_copy "$work/failing-find" "$target_dir_find_prefix")"
  target_dir_decision="$(reported_decision_of_case "$target_dir_output" 'C2 本物のルートで集めた判定表に .github/scripts/check-pr-closing-issue-cases.sh が入っている')"
fi
report 範囲にある "$target_dir_decision" "T1 target の下まで歩くと 0 以外で終わる find でも、写しの C2 は、判定表を一覧にして 範囲にある と照らされる"

cases_before=$cases_reported
while IFS='|' read -r label root_name; do
  named_root="$work/named-root/$root_name"
  decision="写しか根と同じ名前のディレクトリの判定表を置けなかった"
  if place_copy "$named_root" 相手だけを置く >/dev/null &&
    place_file_under "$named_root" "$root_name/x-cases.sh" <<<'#!/usr/bin/env bash'; then
    output="$(run_copy "$named_root")"
    decision="$(reported_decision_of_case "$output" 'C2 本物のルートで集めた判定表に .github/scripts/check-pr-closing-issue-cases.sh が入っている')"
    decision+="・$(reported_decision_of_case "$output" "$root_name/x-cases.sh は共有の lib を読み込めなければ 0 以外で終える")"
  fi
  report '範囲にある・該当 0 行' "$decision" "$label"
done <<'NAMED_ROOT_CASES'
R1 写しの根の名前が target でも、写しの C2 は 範囲にある と照らされ、写しの根の下の target/ の判定表は照らされない|target
R2 写しの根の名前が node_modules でも、写しの C2 は 範囲にある と照らされ、写しの根の下の node_modules/ の判定表は照らされない|node_modules
R3 写しの根の名前が .git でも、写しの C2 は 範囲にある と照らされ、写しの根の下の .git/ の判定表は照らされない|.git
NAMED_ROOT_CASES
report_cases_ran NAMED_ROOT_CASES "$cases_before"

exit "$cases_failed"
