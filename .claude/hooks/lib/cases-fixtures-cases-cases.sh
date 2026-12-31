#!/usr/bin/env bash
#
# 判定表の前提の置き方の判定表(`cases-fixtures-cases.sh`)の判定表。`cp` の関数を定義する印の下で走らせても、S7 が置いた偽の `cp` が
# 自分を起こし続けず、S7 が `cp` を 1 回だけ起動して 3 つ写したと照らすかを確かめる。
#
# 使い方: bash .claude/hooks/lib/cases-fixtures-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 写しは作らず、本物の `cases-fixtures-cases.sh` を、自分を起こし続けるスクリプトを止める印(`cases-fixtures.sh` の
# `place_self_call_stopper`)に `cp` を渡して、`command` で素通しする関数 `cp` も定義させた印を `run_with_self_call_stopper` で
# `BASH_ENV` に渡して 1 回走らせる(標準エラーは捨てる)。同じ下で `cases-fixtures.sh` を読んだ bash に、関数 `cp` が見えるかも見る。
# 印が `BASH_ENV` を readonly にする下では `cases-fixtures-cases.sh` の U12〜U14・U19・U21〜U24・U27〜U33 が `NG` になるので、S7 の行だけを読む。
#
# ケース
# - R1: S7 の行が照らした答えは、終了コード 0・写し 3 件・`cp` 1 回
# - R2: 印の記録に `cp` が無く、偽の `cp` は自分を起こし続けない。記録には U12〜U14・U19・U21〜U23・U27〜U32 が起こすもの(自分を起こし続けるもの・
#   `BASH_ENV` を unset するもの・export を外すもの)も入るので、`無し` とは照らさず、記録の名前に `cp` があれば `はい`、無ければ `いいえ` として `いいえ` と照らす。
#   偽物が本物を `command -v` で引く形に戻すと、記録に `cp` が入って `はい` になり落ちる。中の表を走らせられなかったときも、記録に `cp` が
#   無いまま `ok` と出る(そのときは R1 が S7 の行を読めずに `NG` になる)
# - R3: 同じ印の下で `cases-fixtures.sh` を読んだ bash には、関数 `cp` が見える(R1・R2 が関数の効いた下で走ったことの対照)
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

r1_label='R1 cp の関数を定義する印の下で走らせても、cases-fixtures-cases.sh の S7 は cp を 1 回だけ起動して 3 つ写したと照らす'
r2_label='R2 cp の関数を定義する印の下で走らせても、cases-fixtures-cases.sh の偽の cp は自分を起こし続けない'
r3_label='R3 cp の関数を定義する印の下で cases-fixtures.sh を読んだ bash には、関数 cp が見える'
s7_label='S7 写す .sh が 3 つあっても、cp を 1 回だけ起動して写す'

# 空白で区切った名前の並びに、渡した名前があれば `はい`、無ければ `いいえ` を出す。
#
# $1 名前
# $2 空白で区切った名前の並び
name_presence_answer_of() {
  case " $2 " in
    *" $1 "*) echo はい ;;
    *) echo いいえ ;;
  esac
}

place_self_call_stopper "$work/self-call-stopper" "$work/self-called-programs" cp || exit 1
exported_output="$(run_with_self_call_stopper "$work/self-call-stopper" bash "$lib_dir/cases-fixtures-cases.sh" 2>/dev/null)"
report '終了コード 0・写し 3 件・cp 1 回' "$(reported_decision_of_case "$exported_output" "$s7_label")" "$r1_label"
report いいえ "$(name_presence_answer_of cp "$(self_called_programs_of "$work/self-called-programs")")" "$r2_label"
report cp "$(run_with_self_call_stopper "$work/self-call-stopper" \
  bash -c 'source "$1" || exit 1; declare -F cp' _ "$lib_dir/cases-fixtures.sh" 2>/dev/null)" "$r3_label"

exit "$cases_failed"
