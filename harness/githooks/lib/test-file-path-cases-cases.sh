#!/usr/bin/env bash
#
# <根> の下の `*.rs` を awk へ渡す走査の判定表(`test-file-path-cases.sh`)の判定表。`xargs` の関数を export した下で走らせても、F9 が
# 置いた偽の `xargs` が自分を起こし続けず、F9 が根の下の `*.rs` をすべて読んだと照らすかを確かめる。
#
# 使い方: bash harness/githooks/lib/test-file-path-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 写しは作らず、本物の `test-file-path-cases.sh` を、`command` で素通しする関数 `xargs` を export したサブシェルから、自分を起こし続ける
# スクリプトを止める印(`cases-fixtures.sh` の `place_self_call_stopper`)を `BASH_ENV` に渡して 1 回走らせる(標準エラーは捨てる)。
# 同じ下で bash を起こし、関数 `xargs` が見えるかも見る。印は `BASH_ENV` を読まない `/bin/sh` の偽物を止めないので、サブシェルには
# CPU 時間の上限(`cpu_seconds` 秒)を掛ける。掛けられなければサブシェルは理由を標準エラーへ出し、何も走らせずに 3 で終わる。そのとき
# 出力は空で、R1(`該当 0 行`)と R3(空)が `NG` になって 1 で終わり、R2 は記録が空のまま `ok` と出る。
#
# ケース
# - R1: F9 の行が照らした答えは `0:2`
# - R2: 印の記録に名前が無く(`cases-fixtures.sh` の `self_called_programs_of` が `無し` を出す)、偽の `xargs` は自分を起こし続けない。
#   偽の `xargs` が bash のまま `command -v` で本物を引く形に戻ると落ち、自分を起こし続けた偽物を名指す。偽の `xargs` が `/bin/sh` で
#   `command -v` で本物を引く形なら、印を読まないので R2 は落ちず、R1 だけが落ちる
# - R3: 同じ下で起こした bash には、関数 `xargs` が見える(R1・R2 が関数を export した下で走ったことの対照)
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# 関数を export したサブシェルに掛ける CPU 時間の上限(秒)。
cpu_seconds=5

r1_label='R1 xargs の関数を export した下で走らせても、test-file-path-cases.sh の F9 は根の下の *.rs をすべて読んだと照らす'
r2_label='R2 xargs の関数を export した下で走らせても、test-file-path-cases.sh の偽の xargs は自分を起こし続けない'
r3_label='R3 xargs の関数を export した下で起こした bash には、関数 xargs が見える'
f9_label='F9 xargs が -r を受け付けなくても、根の下の *.rs をすべて読む'

# CPU 時間の上限(`cpu_seconds` 秒)を掛け、`command` で素通しする関数 `xargs` を export したサブシェルで、`$work/self-call-stopper` の
# 印を `BASH_ENV` に渡して、渡したコマンドを渡した引数のまま走らせる(標準エラーは捨てる)。終了コードはそのコマンドのもの。上限を
# 掛けられなければ、コマンドを走らせず、何も出力せずに理由を標準エラーへ出して 3 を返す。
#
# $1   コマンド
# $2.. コマンドに渡す引数
run_under_exported_functions() {
  (
    if ! ulimit -t "$cpu_seconds"; then
      printf 'CPU 時間の上限(%s 秒)を掛けられない\n' "$cpu_seconds" >&2
      exit 3
    fi
    xargs() { command xargs "$@"; }
    export -f xargs
    BASH_ENV="$work/self-call-stopper" "$@" 2>/dev/null
  )
}

place_self_call_stopper "$work/self-call-stopper" "$work/self-called-programs" || exit 1
exported_output="$(run_under_exported_functions bash "$here/test-file-path-cases.sh")"
report 0:2 "$(reported_decision_of_case "$exported_output" "$f9_label")" "$r1_label"
report 無し "$(self_called_programs_of "$work/self-called-programs")" "$r2_label"
report xargs "$(run_under_exported_functions bash -c 'declare -F xargs')" "$r3_label"

exit "$cases_failed"
