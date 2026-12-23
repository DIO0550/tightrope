#!/usr/bin/env bash
#
# フックが受け継いだシェルの設定の判定表(`hook-inherited-shell-settings-cases.sh`)の判定表。フックを走らせる前か後の TMPDIR の中身を
# 読めなかったケースが、`TMPDIR の中身を読めなかった` と答えて `NG` になるかを確かめる。
#
# 使い方: bash .claude/hooks/lib/hook-inherited-shell-settings-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。jq が要る(走らせる判定表が使う)。
#
# 写しは作らず、本物の `hook-inherited-shell-settings-cases.sh` を、偽の `cksum` を PATH の先頭に足して 1 回だけ走らせる。偽の `cksum` は、
# 走った場所が `<…>/<ケースのディレクトリの名前>/tmp`(ケースの TMPDIR)のときの名前と、その名前で走った回数で落ちるかを決め、落ちなければ
# 本物へ渡す。判定表は 1 つのケースで TMPDIR の中身を、フックを走らせる前(1 回目)と後(2 回目)に読む。回数は、ケースの TMPDIR の
# 外(`$work/cksum-runs`)に記録する。
#
# ケースは 4 件。R1〜R3 は、対象のケースの行が照らした答えが `TMPDIR の中身を読めなかった` かを見る。
# - R1: B1(ディレクトリは `b1`)の 1 回目だけが落ちる(前の中身を読めない)
# - R2: BF(ディレクトリは `bf`)の 2 回目だけが落ちる(後の中身を読めない)
# - R3: QFN(ディレクトリは `qfn`)の毎回が落ちる(前も後も読めない)
# - R4: 判定表は 1 で終わり、`NG` の行は R1〜R3 の対象の 3 行だけ(落とさないケースは `ok` のまま)
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

mkdir "$work/cksum-runs" || exit 1
cksum_prefix="$(intercepting_program_path_prefix_in "$work/bin" cksum <<SH
case_dir="\${PWD%/tmp}"
case_name="\${case_dir##*/}"
runs=$(printf '%q' "$work/cksum-runs")/"\$case_name"
printf . >>"\$runs"
case "\$case_name:\$(<"\$runs")" in
  b1:. | bf:.. | qfn:*) echo 'cksum: cannot open' >&2; exit 2 ;;
esac
SH
)" || exit 1

output="$(PATH="$cksum_prefix$PATH" bash "$lib_dir/hook-inherited-shell-settings-cases.sh" 2>/dev/null)"
status=$?

index=0
cases_before=$cases_reported
while IFS='|' read -r case_name target; do
  index=$((index + 1))
  report 'TMPDIR の中身を読めなかった' "$(reported_decision_of_case "$output" "$target")" \
    "R$index cksum がケースのディレクトリ $case_name で落ちたら、そのケースは TMPDIR の中身を読めなかったと答える"
done <<'UNREADABLE'
b1|B1 $0 が .sh で終わらない bash でだけ exit 0 する BASH_ENV を受け継いでも、pre-push-check.sh は検査を走らせて 2 で止める
bf|BF 自身が読む BASH_ENV が export しない関数 cat を定義しても、track-verification-agent-activity.sh は印を作る
qfn|QFN 対照: 何もしない偽の lib では、FUNCNEST=1 を受け継いだ pre-push-check.sh は検査を走らせずに 0 で終わる(FN の対照)
UNREADABLE
report_cases_ran UNREADABLE "$cases_before"

ng_lines="$(selected_line_count_of '^NG ' <<<"$output")" || ng_lines='?'
report '終了コード 1・NG 3 行' "終了コード $status・NG $ng_lines 行" \
  'R4 hook-inherited-shell-settings-cases.sh は、中身を読めなかった 3 件だけを NG にして 1 で終わる'

exit "$cases_failed"
