#!/usr/bin/env bash
#
# crate の依存の許可表の検査の判定表(`crate-deps-cases.sh`)の判定表。`cargo` の関数を export した下で走らせても、D17 が置いた偽の
# `cargo` が自分を起こし続けず、D17 が知らない kind の依存を違反として照らすかを確かめる。
#
# 使い方: bash harness/githooks/lib/crate-deps-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 写しは作らず、本物の `crate-deps-cases.sh` を、`command` で素通しする関数 `cargo` を export したサブシェルから、自分を起こし続ける
# スクリプトを止める印(`cases-fixtures.sh` の `place_self_call_stopper`)を `BASH_ENV` に渡して 1 回走らせる(標準エラーは捨てる)。
# 同じ下で bash を起こし、関数 `cargo` が見えるかも見る。印が `BASH_ENV` を readonly にする下では `crate-deps-cases.sh` の P1・P2・D22 と
# 標準エラーを照らすケースが `NG` になるので、D17 の行だけを読む。
#
# ケース
# - R1: D17 の行が照らした答えは `deny`
# - R2: 印の記録に名前が無く(`cases-fixtures.sh` の `self_called_programs_of` が `無し` を出す)、偽の `cargo` は自分を起こし続けない。
#   R1 と同じ壊し方で落ち、自分を起こし続けた偽物を名指す。中の表を走らせられなかったときも、記録が空のまま `ok` と出る(そのときは
#   R1 が D17 の行を読めずに `NG` になる)
# - R3: 同じ下で起こした bash には、関数 `cargo` が見える(R1・R2 が関数を export した下で走ったことの対照)
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

r1_label='R1 cargo の関数を export した下で走らせても、crate-deps-cases.sh の D17 は知らない kind の依存を違反として照らす'
r2_label='R2 cargo の関数を export した下で走らせても、crate-deps-cases.sh の偽の cargo は自分を起こし続けない'
r3_label='R3 cargo の関数を export した下で起こした bash には、関数 cargo が見える'
d17_label='D17 知らない kind は綴りをそのまま節にして出す'

# `command` で素通しする関数 `cargo` を export したサブシェルで、`$work/self-call-stopper` の印を `BASH_ENV` に渡して、渡したコマンドを
# 渡した引数のまま走らせる(標準エラーは捨てる)。終了コードはそのコマンドのもの。
#
# $1   コマンド
# $2.. コマンドに渡す引数
run_under_exported_functions() {
  (
    cargo() { command cargo "$@"; }
    export -f cargo
    BASH_ENV="$work/self-call-stopper" "$@" 2>/dev/null
  )
}

place_self_call_stopper "$work/self-call-stopper" "$work/self-called-programs" || exit 1
exported_output="$(run_under_exported_functions bash "$here/crate-deps-cases.sh")"
report deny "$(reported_decision_of_case "$exported_output" "$d17_label")" "$r1_label"
report 無し "$(self_called_programs_of "$work/self-called-programs")" "$r2_label"
report cargo "$(run_under_exported_functions bash -c 'declare -F cargo')" "$r3_label"

exit "$cases_failed"
