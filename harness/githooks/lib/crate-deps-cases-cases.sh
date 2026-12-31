#!/usr/bin/env bash
#
# crate の依存の許可表の検査の判定表(`crate-deps-cases.sh`)の判定表。`cargo` の関数を export した下で走らせても、D17 が置いた偽の
# `cargo` が自分を起こし続けず、D17 が知らない kind の依存を違反として照らすかを確かめる。
#
# 使い方: bash harness/githooks/lib/crate-deps-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 写しは作らず、本物の `crate-deps-cases.sh` を、`command` で素通しする関数 `cargo` を受け継がせる環境の綴り(`cases-fixtures.sh` の
# `passing_function_entry_of`)を `env` で足し、自分を起こし続けるスクリプトを止める印(`cases-fixtures.sh` の `place_self_call_stopper`)を
# `run_with_self_call_stopper` で `BASH_ENV` に渡して 1 回走らせる(標準エラーは捨てる)。同じ下で bash を起こし、関数 `cargo` が見えるかも
# 見る。印が `BASH_ENV` を readonly にする下では `crate-deps-cases.sh` の P1・P2・D22 と標準エラーを照らすケースが `NG` になるので、
# D17 の行だけを読む。
#
# ケース
# - R1: D17 の行が照らした答えは `deny`
# - R2: 印の記録に名前が無く(`cases-fixtures.sh` の `self_called_programs_of` が `無し` を出す)、偽の `cargo` は自分を起こし続けない。
#   偽の `cargo` が本物を `command -v` で引く形に戻っても、中の表が `cases-fixtures.sh` を読んだ時点で関数を消すので落ちない(その形を落とすケースはほかに無い)。中の表を走らせられなかったときも、記録が空のまま `ok` と出る(そのときは
#   R1 が D17 の行を読めずに `NG` になる)
# - R3: 同じ下で起こした bash には、関数 `cargo` が見える(R1・R2 が関数を export した下で走ったことの対照)
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

r1_label='R1 cargo の関数を export した下で走らせても、crate-deps-cases.sh の D17 は知らない kind の依存を違反として照らす'
r2_label='R2 cargo の関数を export した下で走らせても、crate-deps-cases.sh の偽の cargo は自分を起こし続けない'
r3_label='R3 cargo の関数を export した下で起こした bash には、関数 cargo が見える'
d17_label='D17 知らない kind は綴りをそのまま節にして出す'

place_self_call_stopper "$work/self-call-stopper" "$work/self-called-programs" || exit 1
exported_output="$(run_with_self_call_stopper "$work/self-call-stopper" \
  env "$(passing_function_entry_of cargo)" bash "$here/crate-deps-cases.sh" 2>/dev/null)"
report deny "$(reported_decision_of_case "$exported_output" "$d17_label")" "$r1_label"
report 無し "$(self_called_programs_of "$work/self-called-programs")" "$r2_label"
report cargo "$(run_with_self_call_stopper "$work/self-call-stopper" env "$(passing_function_entry_of cargo)" bash -c 'declare -F cargo' 2>/dev/null)" \
  "$r3_label"

exit "$cases_failed"
