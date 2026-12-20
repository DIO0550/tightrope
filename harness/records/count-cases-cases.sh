#!/usr/bin/env bash
#
# `count.sh` の判定表(`count-cases.sh`)の判定表。`count.sh` が何も出さずに 0 以外で終わるとき・grep が
# 件数を確かめられないとき、`count-cases.sh` の「出ない」を確かめるケースが ok にならず、崩した形のとおりの判定で落ちるかを
# 確かめる。
#
# 使い方: bash harness/records/count-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `harness/records/count-cases.sh`・`.claude/hooks/lib/cases-report.sh`・`.claude/hooks/lib/cases-fixtures.sh`・
# `harness/githooks/lib/inherited-shell-state.sh`・`harness/records/count.sh` を元と同じ相対パスで写し、写しの `count-cases.sh` を
# 走らせる。写しの組み方は表の 3 列目で選ぶ。`本物` ならこのリポジトリの `count.sh` を写す。`落ちる` なら何も出さずに
# 終了コード 3 で終わる偽の `count.sh` を写す。
# `grep -c が件数 0 で落ちる` ならこのリポジトリの `count.sh` を写し、空白で区切った引数の並びに `-c` を含むなら `0` を出して
# 終了コード 2 で終わり、それ以外は本物の grep に渡す偽の grep(`cases-fixtures.sh` の
# `zero_count_failing_program_path_prefix`)を写しの下に置いて、PATH の先頭にその置き場を足して走らせる。
#
# 表(`期待|ケース名|写しの組み方|対象のケース名`)の判定は、写しの `count-cases.sh` の出力から `cases-fixtures.sh` の
# `verdict_of_case` で読んだ、対象のケースの判定。
# 期待が `NG` の行(F1〜F3・G1〜G3)が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、
# 表を `cases-fixtures.sh` の `loop_heredoc_of` で読み直し、期待が `NG` の行だけを回す FS1〜FS3・GS1〜GS3(ケース名の番号の英字の
# 後ろに `S` を付けたもの)で、同じ写しの出力から `cases-fixtures.sh` の `reported_decision_of_case` で読んだ対象のケースの照らした
# 判定(`NG` の行の `got=` の値)が、ケース名の番号ごとに定数で書いた期待(FS1 は `終了コード 3`、GS1 は `確かめられない`。FS2・FS3
# は `終了コード 3` を、GS2・GS3 は `確かめられない` を含む値の全体を書く)と一致すること。期待を書いていない番号の行は、照らした
# 判定によらず `NG` にする。
# 写しの組み方が表に無い行は、`該当 0 行` と照らされて `NG` になる。
# 表の前の 1 件は、本物の `count.sh` を写したときの写しの `count-cases.sh` の終了コードを見る。
set -uo pipefail

records_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$records_dir/../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# `<ツリー>` に `count-cases.sh` と `cases-report.sh` と `cases-fixtures.sh` と `inherited-shell-state.sh` と `count.sh` を元と同じ
# 相対パスで写す。組み方が `grep -c が件数 0 で落ちる` なら偽の grep を `<ツリー>` の下に置き、写しを走らせるときに PATH の
# 先頭に足す値を出す(それ以外の組み方では何も出さない)。写せなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`本物` / `落ちる` / `grep -c が件数 0 で落ちる`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2"
  mkdir -p "$tree/harness/records" "$tree/.claude/hooks/lib" "$tree/harness/githooks/lib" || return 1
  cp "$repo_root/harness/records/count-cases.sh" "$tree/harness/records/count-cases.sh" || return 1
  cp "$repo_root/.claude/hooks/lib/cases-report.sh" "$tree/.claude/hooks/lib/cases-report.sh" || return 1
  cp "$repo_root/.claude/hooks/lib/cases-fixtures.sh" "$tree/.claude/hooks/lib/cases-fixtures.sh" || return 1
  cp "$repo_root/harness/githooks/lib/inherited-shell-state.sh" "$tree/harness/githooks/lib/inherited-shell-state.sh" || return 1
  case "$kind" in
    本物) cp "$repo_root/harness/records/count.sh" "$tree/harness/records/count.sh" ;;
    落ちる) printf '#!/usr/bin/env bash\nexit 3\n' >"$tree/harness/records/count.sh" ;;
    'grep -c が件数 0 で落ちる')
      cp "$repo_root/harness/records/count.sh" "$tree/harness/records/count.sh" || return 1
      zero_count_failing_program_path_prefix "$tree" grep -c
      ;;
    *) return 1 ;;
  esac
}

# 写しの `count-cases.sh` を、渡した値を PATH の先頭に足して走らせ、標準出力を返す(標準エラーは捨てる)。
#
# $1 写したツリー
# $2 PATH の先頭に足す値(`place_copy` が出したもの。省くと何も足さない)
run_copy() {
  PATH="${2:-}$PATH" bash "$1/harness/records/count-cases.sh" 2>/dev/null
}

place_copy "$work/本物" 本物 || exit 1
place_copy "$work/落ちる" 落ちる || exit 1
zero_count_grep_prefix="$(place_copy "$work/zero-count-grep" 'grep -c が件数 0 で落ちる')" || exit 1
real_output="$(run_copy "$work/本物")"
real_status=$?
failing_output="$(run_copy "$work/落ちる")"
zero_count_grep_output="$(run_copy "$work/zero-count-grep" "$zero_count_grep_prefix")"

report "終了コード 0" "終了コード $real_status" "C0 本物の count.sh なら写しの count-cases.sh は終了コード 0 で終わる"

cases_before=$cases_reported
while IFS='|' read -r expected label kind target; do
  [ -n "$label" ] || continue
  case "$kind" in
    本物) output="$real_output" ;;
    落ちる) output="$failing_output" ;;
    'grep -c が件数 0 で落ちる') output="$zero_count_grep_output" ;;
    *) output="" ;;
  esac
  report "$expected" "$(verdict_of_case "$output" "$target")" "$label"
done <<'CASES'
ok|C1 本物の count.sh なら「まだ指摘を残していない」の見出しが出ないケースは ok|本物|定義が 1 つも無ければ「まだ指摘を残していない」の見出しも出ない
ok|C2 本物の count.sh なら レビュー（人） を数えないケースは ok|本物|レビュー（人） はどの装置にも「定義の無い名前」にも数えない
ok|C3 本物の count.sh なら分類の行が先行しない出どころの行を数えないケースは ok|本物|分類の行が先行しない出どころの行は数えない(既定の表と同じ門)
NG|F1 count.sh が何も出さずに終了コード 3 で終わるなら「まだ指摘を残していない」の見出しが出ないケースは ok にならない|落ちる|定義が 1 つも無ければ「まだ指摘を残していない」の見出しも出ない
NG|F2 count.sh が何も出さずに終了コード 3 で終わるなら レビュー（人） を数えないケースは ok にならない|落ちる|レビュー（人） はどの装置にも「定義の無い名前」にも数えない
NG|F3 count.sh が何も出さずに終了コード 3 で終わるなら分類の行が先行しない出どころの行を数えないケースは ok にならない|落ちる|分類の行が先行しない出どころの行は数えない(既定の表と同じ門)
NG|G1 grep が件数を確かめられないなら「まだ指摘を残していない」の見出しが出ないケースは ok にならない|grep -c が件数 0 で落ちる|定義が 1 つも無ければ「まだ指摘を残していない」の見出しも出ない
NG|G2 grep が件数を確かめられないなら レビュー（人） を数えないケースは ok にならない|grep -c が件数 0 で落ちる|レビュー（人） はどの装置にも「定義の無い名前」にも数えない
NG|G3 grep が件数を確かめられないなら レビュー（alpha-reviewer の 2 巡目） を数えないケースは ok にならない|grep -c が件数 0 で落ちる|括弧の中に名前以外の語を持つ レビュー（alpha-reviewer の 2 巡目） はどの装置にも「定義の無い名前」にも数えない
CASES
report_cases_ran CASES "$cases_before"

cases_table="$(loop_heredoc_of "$records_dir/$(basename -- "$0")" CASES)"
cases_before=$cases_reported
while IFS='|' read -r expected label kind target; do
  [ -n "$label" ] || continue
  [ "$expected" = NG ] || continue
  case_id="${label%% *}"
  case "$kind" in
    本物) output="$real_output" ;;
    落ちる) output="$failing_output" ;;
    'grep -c が件数 0 で落ちる') output="$zero_count_grep_output" ;;
    *) output="" ;;
  esac
  case "$case_id" in
    F1) expected_decision='終了コード 3' ;;
    F2) expected_decision='alpha-reviewer= 定義の無い名前=終了コード 3' ;;
    F3) expected_decision='終了コード 3 行=' ;;
    G1) expected_decision='確かめられない' ;;
    G2) expected_decision='alpha-reviewer= 定義の無い名前=確かめられない' ;;
    G3) expected_decision='alpha-reviewer=1 本 1 件 最後=pr-2 以降=8 1.0 件/本 定義の無い名前=確かめられない' ;;
    *) expected_decision="$case_id の照らした判定の期待が無い" ;;
  esac
  case_letter="${case_id%%[0-9]*}"
  report "$expected_decision" "$(reported_decision_of_case "$output" "$target")" \
    "${case_letter}S${case_id#"$case_letter"} 写しの組み方が $kind なら、「$target」は $expected_decision と照らされる"
done <<<"$cases_table"
report_cases_ran cases_table "$cases_before"

exit "$cases_failed"
