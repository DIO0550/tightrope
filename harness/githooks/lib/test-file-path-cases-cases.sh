#!/usr/bin/env bash
#
# <根> の下の `*.rs` を awk へ渡す走査の判定表(`test-file-path-cases.sh`)の判定表。`xargs` の関数を export した下で走らせても、F9 が
# 置いた偽の `xargs` が自分を起こし続けず、F9 が根の下の `*.rs` をすべて読んだと照らすかを確かめる。F9 が置いた偽の `xargs` から
# `-r` を拒む行を消した写しで、`test-file-path-cases.sh` が落ちるかも確かめる。
#
# 使い方: bash harness/githooks/lib/test-file-path-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# R1〜R3 は写しを作らず、本物の `test-file-path-cases.sh` を、`command` で素通しする関数 `xargs` を export したサブシェルから、
# 自分を起こし続けるスクリプトを止める印(`cases-fixtures.sh` の `place_self_call_stopper`)を `BASH_ENV` に渡して 1 回走らせる。
# 同じ下で bash を起こし、関数 `xargs` が見えるかも見る。印は `BASH_ENV` を読まない `/bin/sh` の偽物を止めないので、下の CPU 時間の
# 上限を掛ける。
#
# D1・DS1 は、`harness/githooks/lib` と `.claude/hooks/lib` の `*.sh` を `cases-fixtures.sh` の `place_script_dir_copies` で
# `$work/D1` の下へ写し、写しの `test-file-path-cases.sh` を、本物から F9 が置く偽の `xargs` の `-r` を拒む行を sed で消したものに
# 置き換える。写しの `test-file-path-cases.sh` は、関数を export しないサブシェルで 1 回走らせる。
#
# R1〜R3 と D1 のサブシェルには CPU 時間の上限(`cpu_seconds` 秒)を掛け、標準エラーは捨てる。掛けられなければサブシェルは理由を
# 標準エラーへ出し、何も走らせずに 3 で終わる。そのとき出力は空で、R1(`該当 0 行`)・R3(空)・D1(`終了コード 3・NG 0 行`)が
# `NG` になって 1 で終わり、R2 は記録が空のまま `ok`、DS1 は `ok` と出る。
#
# ケース
# - R1: F9 の行が照らした答えは `0:2`
# - R2: 印の記録に名前が無く(`cases-fixtures.sh` の `self_called_programs_of` が `無し` を出す)、偽の `xargs` は自分を起こし続けない。
#   偽の `xargs` が bash のまま `command -v` で本物を引く形に戻ると落ち、自分を起こし続けた偽物を名指す。偽の `xargs` が `/bin/sh` で
#   `command -v` で本物を引く形なら、印を読まないので R2 は落ちず、R1 だけが落ちる
# - R3: 同じ下で起こした bash には、関数 `xargs` が見える(R1・R2 が関数を export した下で走ったことの対照)
# - D1: 写しの `test-file-path-cases.sh` は、`NG` の行を 2 行出して 1 で終わる
# - DS1: D1 の写しの `test-file-path-cases.sh` は、本物から、F9 が偽の `xargs` を置く行(`xargs_without_r_prefix=` で始まる行)の
#   後の `    -r) exit 1 ;;` の行だけを消したもの(D1 の対照)
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# R1〜R3 と D1 を走らせるサブシェルに掛ける CPU 時間の上限(秒)。
cpu_seconds=5

r1_label='R1 xargs の関数を export した下で走らせても、test-file-path-cases.sh の F9 は根の下の *.rs をすべて読んだと照らす'
r2_label='R2 xargs の関数を export した下で走らせても、test-file-path-cases.sh の偽の xargs は自分を起こし続けない'
r3_label='R3 xargs の関数を export した下で起こした bash には、関数 xargs が見える'
f9_label='F9 xargs が -r を受け付けなくても、根の下の *.rs をすべて読む'
d1_label='D1 F9 の偽の xargs から -r を拒む行を消した写しの test-file-path-cases.sh は、NG の行を 2 行出して 1 で終わる'
ds1_label='DS1 D1 の写しの test-file-path-cases.sh は、本物から、F9 が偽の xargs を置く行(xargs_without_r_prefix= で始まる行)の後の -r) exit 1 ;; の行だけを消したもの'

# CPU 時間の上限(`cpu_seconds` 秒)を掛けたサブシェルで、渡したコマンドを渡した引数のまま走らせる(標準エラーは捨てる)。終了コードは
# そのコマンドのもの。上限を掛けられなければ、コマンドを走らせず、何も出力せずに理由を標準エラーへ出して 3 を返す。
#
# $1   コマンド
# $2.. コマンドに渡す引数
run_under_cpu_limit() {
  (
    if ! ulimit -t "$cpu_seconds"; then
      printf 'CPU 時間の上限(%s 秒)を掛けられない\n' "$cpu_seconds" >&2
      exit 3
    fi
    "$@" 2>/dev/null
  )
}

# `command` で素通しする関数 `xargs` を export し、`$work/self-call-stopper` の印を `BASH_ENV` に渡したサブシェルで、渡したコマンドを
# `run_under_cpu_limit` で走らせる。終了コードと、上限を掛けられないときの返し方は `run_under_cpu_limit` のとおり。
#
# $1   コマンド
# $2.. コマンドに渡す引数
run_under_exported_functions() {
  (
    xargs() { command xargs "$@"; }
    export -f xargs
    export BASH_ENV="$work/self-call-stopper"
    run_under_cpu_limit "$@"
  )
}

# 2 つのファイルの違いを `diff -U0` で読み、違いのまとまりごとに、その前に `xargs_without_r_prefix=` で始まる行があれば
# `xargs_without_r_prefix=` だけ(行の残りは出さない)と、消えた行(先頭に `-`)・足された行(先頭に `+`)を、`,` でつないだ 1 行を
# 出す。違いが無ければ `無し`、比べられなければ `比べられない`。
#
# $1 元のファイル
# $2 照らすファイル
differing_lines_of() {
  local heading='xargs_without_r_prefix=' differences
  differences="$(LC_ALL=C diff -U0 -F "^$heading" -- "$1" "$2" 2>/dev/null)"
  case "$?" in
    0) echo 無し; return 0 ;;
    1) ;;
    *) echo 比べられない; return 0 ;;
  esac
  LC_ALL=C sed -n -e '1,2d' -e "/^@@ [^@]* @@ $heading/s/.*/$heading/p" -e '/^[-+]/p' <<<"$differences" | paste -sd ',' -
}

place_self_call_stopper "$work/self-call-stopper" "$work/self-called-programs" || exit 1
exported_output="$(run_under_exported_functions bash "$here/test-file-path-cases.sh")"
report 0:2 "$(reported_decision_of_case "$exported_output" "$f9_label")" "$r1_label"
report 無し "$(self_called_programs_of "$work/self-called-programs")" "$r2_label"
report xargs "$(run_under_exported_functions bash -c 'declare -F xargs')" "$r3_label"

d1_cases_path="$work/D1/harness/githooks/lib/test-file-path-cases.sh"
place_script_dir_copies "$repo_root" "$work/D1" harness/githooks/lib .claude/hooks/lib || exit 1
LC_ALL=C sed '/^xargs_without_r_prefix=/,/^SH$/{/^    -r) exit 1 ;;$/d;}' "$here/test-file-path-cases.sh" >"$d1_cases_path" || exit 1
d1_output="$(run_under_cpu_limit bash "$d1_cases_path")"
d1_status=$?
report '終了コード 1・NG 2 行' "$(finished_table_run_answer_of "$d1_output" "$d1_status")" "$d1_label"
report 'xargs_without_r_prefix=,-    -r) exit 1 ;;' \
  "$(differing_lines_of "$here/test-file-path-cases.sh" "$d1_cases_path")" "$ds1_label"

exit "$cases_failed"
