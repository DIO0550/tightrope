#!/usr/bin/env bash
#
# EXIT の trap の判定表(`exit-trap-cases.sh`)の判定表。中断したスクリプトが TMPDIR に残したものを読めなかったケースが、
# `数えられない` と答えて `NG` になるかと、読めたケースが残ったものを数えて答えるかを確かめる。`sleep` と `git` の関数を export した
# 下で走らせても、K5 が `ok` になり、偽物が自分を起こし続けないかも確かめる。
#
# 使い方: bash .claude/hooks/lib/exit-trap-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 写しは作らず、本物の `exit-trap-cases.sh` を 2 回走らせる。1 回目は、偽の `rm`(`cases-fixtures.sh` の
# `intercepting_program_path_prefix_in`)を PATH の先頭に足して走らせる。K7・K11・K12 がスクリプトに渡す TMPDIR のパスが、
# それぞれ `k7/interrupted/tmp`・`k11/interrupted/tmp`・`k12/interrupted/tmp` で終わるのを前提にする。偽の `rm` は、引数の最後の
# `/` より前で見分けて次のことをする。
#
# - K7・K12 の TMPDIR の直下を消すとき: 何も消さずに、TMPDIR を改名して同じ名前の空のファイルを置き、0 で終わる
# - K11 の TMPDIR の直下を消すとき: 何も消さずに 0 で終わる
# - それ以外のとき: 本物の `rm` に渡す
#
# 2 回目は、偽の `rm` を使わずに、`command` で素通しする関数 `sleep` と `git` を export したサブシェルから、自分を起こし続けるスクリプトを
# 止める印(`cases-fixtures.sh` の `place_self_call_stopper`)を `BASH_ENV` に渡して走らせる(標準エラーは捨てる)。同じ下で bash を
# 起こし、関数 `sleep` と `git` が見えるかも見る。
#
# ケース
# - R1: K7 の行が照らした答えは、残ったものが `数えられない` で、ほかは片付けられたときと同じ
# - R2: K12 の行が照らした答えは、残ったものと差分の残りが `数えられない` で、ほかは片付けられたときと同じ
# - R3: K11 の行が照らした答えは、残ったものが 2(消されなかった作業用の一時ディレクトリと、ブロックが残す `-o` のディレクトリ)、
#   差分の残りが 1 で、ほかは片付けられたときと同じ(TMPDIR を読めたときは数えることの対照)
# - R4: 判定表は 1 で終わり、`NG` の行は K7・K11・K12 の 3 行だけ(ほかのケースは `ok` のまま)
# - R5: 2 回目の K5 は `ok`
# - R6: 2 回目の印の記録に名前が無く(`cases-fixtures.sh` の `self_called_programs_of` が `無し` を出す)、偽物は自分を起こし続けない
# - R7: 2 回目と同じ下で起こした bash には、関数 `sleep` と `git` が見える(R5・R6 が関数を export した下で走ったことの対照)
#
# この判定表が SIGINT を無視したまま起こされた(`cases-fixtures.sh` の `is_started_ignoring_interrupts`)なら、`exit-trap-cases.sh` が
# C・E・K のケース(K5・K7・K11・K12 を含む)を飛ばすので、R1〜R7 も飛ばす。
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

r1_label='R1 片付けの後に TMPDIR を読めなければ、K7 は残ったものを数えられないと答える'
r2_label='R2 片付けの後に TMPDIR を読めなければ、K12 は残ったものも差分の残りも数えられないと答える'
r3_label='R3 片付けが何も消さなければ、K11 は残ったものと差分の残りを数えて答える'
r4_label='R4 exit-trap-cases.sh は、残ったものを数えられなかった K7・K12 と、片付けられなかった K11 だけを NG にして 1 で終わる'
r5_label='R5 sleep と git の関数を export した下で走らせても、exit-trap-cases.sh の K5 は ok'
r6_label='R6 sleep と git の関数を export した下で走らせても、exit-trap-cases.sh の偽物は自分を起こし続けない'
r7_label='R7 sleep と git の関数を export した下で起こした bash には、関数 sleep と git が見える'
k5_label='K5 片付けの git worktree remove に SIGINT が届いても、check-red-commits.sh は作業ツリーを外して一時ディレクトリを消し、終了コードは届かなかったときと同じ'

if is_started_ignoring_interrupts; then
  report_skipped_cases 'この判定表が SIGINT を無視したまま起こされ、exit-trap-cases.sh の C・E・K のケースが飛ばされる' \
    "$r1_label" "$r2_label" "$r3_label" "$r4_label" "$r5_label" "$r6_label" "$r7_label"
  exit "$cases_failed"
fi

rm_prefix="$(intercepting_program_path_prefix_in "$work/replacing-rm-bin" rm <<'SH'
for argument in "$@"; do
  directory="${argument%/*}"
  case "$directory" in
    */k7/interrupted/tmp | */k12/interrupted/tmp) mv -- "$directory" "$directory.moved" && : >"$directory" && exit 0 ;;
    */k11/interrupted/tmp) exit 0 ;;
  esac
done
SH
)" || exit 1

output="$(PATH="$rm_prefix$PATH" bash "$lib_dir/exit-trap-cases.sh" 2>/dev/null)"
status=$?

report '終了コード=130 残り=数えられない 片付けの rm=1 SIGINT の後も走った=いいえ' \
  "$(reported_decision_of_case "$output" 'K7 cargo の途中の SIGINT で中断した rust-checks.sh は、片付けの rm に 2 回目が届いても一時ファイルを残さず 130 で終わり、cargo は SIGINT の後へ進まない')" \
  "$r1_label"
report '終了コード=130 残り=数えられない 片付けの rm=1 SIGINT の後も走った=いいえ 差分の残り=数えられない' \
  "$(reported_decision_of_case "$output" 'K12 cargo mutants の途中の SIGINT で中断した mutants の README のブロックは、片付けの rm に 2 回目が届いても作業用の一時ディレクトリを残さず 130 で終わり、cargo は SIGINT の後へ進まない')" \
  "$r2_label"
report '終了コード=0 残り=2 片付けの rm=1 差分の残り=1' \
  "$(reported_decision_of_case "$output" 'K11 片付けの rm に SIGINT が届いても、mutants の README のブロックは作業用の一時ディレクトリを残さず 0 で終わる')" \
  "$r3_label"

report '終了コード 1・NG 3 行' "$(finished_table_run_answer_of "$output" "$status")" "$r4_label"

# `command` で素通しする関数 `sleep` と `git` を export したサブシェルで、`$work/self-call-stopper` の印を `BASH_ENV` に渡して
# 渡したコマンドを渡した引数のまま走らせる(標準エラーは捨てる)。終了コードはそのコマンドのもの。
#
# $1   コマンド
# $2.. コマンドに渡す引数
run_under_exported_functions() {
  (
    sleep() { command sleep "$@"; }
    git() { command git "$@"; }
    export -f sleep git
    BASH_ENV="$work/self-call-stopper" "$@" 2>/dev/null
  )
}

place_self_call_stopper "$work/self-call-stopper" "$work/self-called-programs" || exit 1
exported_output="$(run_under_exported_functions bash "$lib_dir/exit-trap-cases.sh")"
report ok "$(verdict_of_case "$exported_output" "$k5_label")" "$r5_label"
report 無し "$(self_called_programs_of "$work/self-called-programs")" "$r6_label"
report 'sleep git' "$(run_under_exported_functions bash -c 'echo "$(declare -F sleep) $(declare -F git)"')" "$r7_label"

exit "$cases_failed"
