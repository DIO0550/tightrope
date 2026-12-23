#!/usr/bin/env bash
#
# 判定表・テストのスクリプトが受け継いだ `TMPDIR` の判定表(`inherited-tmpdir-cases.sh`)の判定表。TMPDIR の直下に残ったものを
# 読めなかった C7 が、`残ったもの=読めなかった` と答えて `NG` になるかを確かめる。
#
# 使い方: bash .claude/hooks/lib/inherited-tmpdir-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 写しは作らず、本物の `inherited-tmpdir-cases.sh` を、どの引数でも 2 で落ちる偽の `ls`(`cases-fixtures.sh` の
# `failing_program_path_prefix`)を PATH の先頭に足して 1 回だけ走らせる。`ls` を使うのは C7 だけなのを前提にする。
#
# - R1: C7 の行が照らした答えは、終了コード・標準出力・標準エラーが `ls` の落ちないときと同じで、残ったものだけが `読めなかった`
# - R2: 判定表は 1 で終わり、`NG` の行は 1 行だけ(C7 のほかのケースは `ok` のまま)
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

ls_prefix="$(failing_program_path_prefix "$work" ls)" || exit 1

output="$(PATH="$ls_prefix$PATH" bash "$lib_dir/inherited-tmpdir-cases.sh" 2>/dev/null)"
status=$?

report '終了コード=0 標準出力=受け継いだまま 標準エラー=無し 残ったもの=読めなかった' \
  "$(reported_decision_of_case "$output" 'C7 使える TMPDIR の直下には、何も残らない')" \
  'R1 ls が落ちたら、C7 は TMPDIR の直下に残ったものを読めなかったと答える'

ng_lines="$(selected_line_count_of '^NG ' <<<"$output")" || ng_lines='?'
report '終了コード 1・NG 1 行' "終了コード $status・NG $ng_lines 行" \
  'R2 inherited-tmpdir-cases.sh は、残ったものを読めなかった C7 だけを NG にして 1 で終わる'

exit "$cases_failed"
