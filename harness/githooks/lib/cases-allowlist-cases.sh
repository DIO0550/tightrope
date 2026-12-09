#!/usr/bin/env bash
#
# 検査できなかった理由の照らし方(`cases-allowlist.sh` の `run_unavailable_case`)の判定表。
#
# 使い方: bash harness/githooks/lib/cases-allowlist-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# ケースごとに、判定表が定義した検査の代わりのコマンドを `run_unavailable_case` に渡してコマンド置換の中で呼び、
# 出力を読む。U1 は、出力の最初の行(`report` が出した 1 行)が `ok` で始まるか `NG` で始まるかを照らし、U3・U4 は、
# その行から読んだ判定(`ok` の行なら期待の `unavailable`、`NG` の行なら `got=` の後ろ)を照らす。U2 は、
# `run_unavailable_case` が立てた `cases_failed` を照らす。`cases_failed` はコマンド置換の外へ出ないので、U2 は
# 同じサブシェルの中で `run_unavailable_case` の後にその値を出力の最後の 1 行に出させ
# (`run_unavailable_case_showing_failed`)、その行を読む。
#
# U1・U4 は、理由を標準エラーへ出して 2 を返すコマンドを、制限を掛けずに渡す。U2・U3 は、何も書かずに 2 を返す
# コマンドを、照らす理由の綴りを here-string の一時ファイルに書けない状態(`cases-fixtures.sh` の
# `with_unwritable_here_string`)で渡す。照らす理由は 2 行で、どちらも 1 行でパイプの容量を超える(理由の綴りの後ろに
# 空白を足したもの)。書けなくするのは `run_unavailable_case` の呼び出しと
# `cases_failed` の値を出す 1 行だけで(その 1 行の書き先はコマンド置換のパイプなので制限に掛からない)、
# 出力の行を読むのは制限の外で行う。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT

# 検査が違反を報告するときの見出し(`decision_of` が読む。このファイルのコマンドは標準出力へ何も出さない)。
heading='^違反があります'

# 検査できなかった理由を 2 つ標準エラーへ出し、標準出力へは何も出さずに 2 を返す。
unavailable_with_reasons() {
  printf '%s\n' '検査できない: 理由 A' '検査できない: 理由 B' >&2
  return 2
}

# 標準出力・標準エラーのどちらへも何も出さずに 2 を返す。
unavailable_silently() {
  return 2
}

# 渡した文字列の後ろに空白を `pipe_overflow_lines` の 4 倍のバイト数だけ足し、パイプの容量(64KiB)を超える 1 行で出す。
#
# $1 行の頭に置く文字列
single_line_past_pipe_capacity() {
  printf '%s%*s\n' "$1" "$((pipe_overflow_lines * 4))" ''
}

# `run_unavailable_case` の出力の最初の行が `ok` で始まれば `ok`、`NG` で始まれば `NG`、それ以外は `broken` を出す。
#
# $1 `run_unavailable_case` の出力
verdict_word_of() {
  case "${1%%$'\n'*}" in
    'ok '*) echo ok ;;
    'NG '*) echo NG ;;
    *) echo broken ;;
  esac
}

# `run_unavailable_case` の出力の最初の行から、照らした判定を出す。`ok` の行なら期待の `unavailable`、
# `NG   expected=unavailable got=<判定>  <ケース名>` の行なら `<判定>`、それ以外は `broken`。
#
# $1 `run_unavailable_case` の出力
reported_decision_of() {
  local first="${1%%$'\n'*}" got
  case "$first" in
    'ok   unavailable '*)
      echo unavailable
      ;;
    'NG   expected=unavailable got='*)
      got="${first#'NG   expected=unavailable got='}"
      echo "${got%%  *}"
      ;;
    *) echo broken ;;
  esac
}

# `cases_failed` を 0 にしてから `run_unavailable_case` を走らせ、その出力に続けて、走らせた後の `cases_failed` を
# `cases_failed=<値>` の 1 行で出す。サブシェルで走らせるので、呼んだ側の `cases_failed` は変わらない。
#
# $@ `run_unavailable_case` に渡す引数
run_unavailable_case_showing_failed() (
  cases_failed=0
  run_unavailable_case "$@"
  printf 'cases_failed=%s\n' "$cases_failed"
)

# `run_unavailable_case_showing_failed` の出力の最後の行から、`cases_failed` の値を出す。最後の行が `cases_failed=`
# で始まらなければ `broken`。
#
# $1 `run_unavailable_case_showing_failed` の出力
cases_failed_of() {
  local last="${1##*$'\n'}"
  case "$last" in
    cases_failed=*) echo "${last#cases_failed=}" ;;
    *) echo broken ;;
  esac
}

reasons_in_stderr=$'理由 A\n理由 B'
reasons_with_one_missing=$'理由 A\n理由 C'
reasons_past_pipe_capacity="$(single_line_past_pipe_capacity '無い理由 A')"$'\n'"$(single_line_past_pipe_capacity '無い理由 B')"

outcome="$(run_unavailable_case "$reasons_in_stderr" 'U1' unavailable_with_reasons)"
report ok "$(verdict_word_of "$outcome")" 'U1 標準エラーに理由がすべて出ていれば ok'

outcome="$(with_unwritable_here_string run_unavailable_case_showing_failed "$reasons_past_pipe_capacity" 'U2' unavailable_silently)"
report 1 "$(cases_failed_of "$outcome")" 'U2 照らす理由を here-string の一時ファイルに書けなければ、照らせないことを表の失敗として立てる(`cases_failed` が 1)'

outcome="$(with_unwritable_here_string run_unavailable_case "$reasons_past_pipe_capacity" 'U3' unavailable_silently)"
report 'unavailable(理由を確かめられない)' "$(reported_decision_of "$outcome")" 'U3 照らす理由を here-string の一時ファイルに書けなければ、判定を unavailable(理由を確かめられない) にする'

outcome="$(run_unavailable_case "$reasons_with_one_missing" 'U4' unavailable_with_reasons)"
report 'unavailable(理由が無い)' "$(reported_decision_of "$outcome")" 'U4 標準エラーに無い理由があれば、判定を unavailable(理由が無い) にする'

exit "$cases_failed"
