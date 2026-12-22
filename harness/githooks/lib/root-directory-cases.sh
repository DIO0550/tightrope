#!/usr/bin/env bash
#
# 根をカレントディレクトリにしてコマンドを走らせる関数(`root-directory.sh` の `with_root_as_cwd`)の判定表。
#
# 使い方: bash harness/githooks/lib/root-directory-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# 関数をこのファイルから直に呼ぶ。どのケースも、使い捨ての木(`$work`)の `here/` をカレントにしたコマンド置換か
# サブシェルの中で呼び、標準出力・終了コード・呼んだ後のカレントディレクトリを照らす。木には、`here/` の下の根 `r` と、
# CDPATH に置くディレクトリ `cdpath/` の下の同じ名前の `r` を置く。カレントディレクトリと移った先は、リンクを解いたパス
# (`pwd -P`)で照らす。R1 の標準出力は、0 バイトかで見る(理由は `cases-allowlist.sh` の `decision_of`)。
#
# コマンドを探す基準のケース(P)には、同じ名前の実行ファイル `probe-command` を、呼んだ側のカレントディレクトリ(`here/` と
# `here/bin/`)・根(`here/r/` と `here/r/bin/`)・絶対の要素に置くディレクトリ `absolute/` に置く。どれも置いた場所の名前を
# 標準出力へ出す。PATH の相対の要素・空の要素は、呼んだ側のカレントディレクトリから読んだ側(`caller`)が走るかを照らす。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/root-directory.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT
mkdir -p "$work/here/r" "$work/cdpath/r" || exit 1
physical_work="$(cd -P -- "$work" && pwd -P)" || exit 1

: >"$work/r1-stdout" || exit 1
(cd "$work/here" && with_root_as_cwd missing echo ran 2>/dev/null) >"$work/r1-stdout"
status=$?
status_part='終了コード 0'
[ "$status" -ne 0 ] && status_part='終了コード 0 以外'
stdout_part='標準出力が空'
[ -s "$work/r1-stdout" ] && stdout_part="標準出力 $(cat "$work/r1-stdout")"
report '終了コード 0 以外・標準出力が空' "$status_part・$stdout_part" \
  'R1 存在しない根を渡すと、0 以外を返してコマンドを走らせない'

cwd_after="$(cd "$work/here" && with_root_as_cwd r true && pwd -P)"
report "$physical_work/here" "$cwd_after" 'R2 呼んだ後の、呼んだ側のカレントディレクトリは変わらない'

output="$(cd "$work/here" && CDPATH="$work/cdpath" && with_root_as_cwd r pwd -P)"
report "$physical_work/here/r" "$output" \
  'R3 CDPATH に同じ名前のディレクトリがあっても、相対の根はカレントの下へ移り、行き先を標準出力に書かない'

(cd "$work/here" && with_root_as_cwd r bash -c 'exit 3')
report 3 "$?" 'R4 コマンドの終了コードを返す'

# `probe-command` を置く。置いた場所の名前を標準出力へ出す。
#
# $1 置くディレクトリ
# $2 出す名前
place_probe_command() {
  mkdir -p "$1" || return 1
  printf '#!/bin/sh\necho %s\n' "$2" >"$1/probe-command" || return 1
  chmod +x "$1/probe-command"
}

place_probe_command "$work/here" caller || exit 1
place_probe_command "$work/here/bin" caller || exit 1
place_probe_command "$work/here/r" root || exit 1
place_probe_command "$work/here/r/bin" root || exit 1
place_probe_command "$work/absolute" absolute || exit 1

# 呼んだ側のカレントディレクトリを `here/` にし、PATH を渡された値にして `probe-command` を根 `r` で走らせ、標準出力と標準エラーを出す。
#
# $1 PATH
probe_output_with_path() {
  (cd "$work/here" && PATH="$1" with_root_as_cwd r probe-command 2>&1)
}

report caller "$(probe_output_with_path "bin:$PATH")" \
  'P1 PATH の相対の要素は、根の下ではなく、呼んだ側のカレントディレクトリから読む'
report caller "$(probe_output_with_path ":$PATH")" \
  'P2 PATH の先頭の空の要素は、根ではなく、呼んだ側のカレントディレクトリと読む'
report caller "$(probe_output_with_path "/nonexistent::$PATH")" \
  'P3 PATH の途中の空の要素(::)は、根ではなく、呼んだ側のカレントディレクトリと読む'
report caller "$(probe_output_with_path "$PATH:")" \
  'P4 PATH の末尾の空の要素は、根ではなく、呼んだ側のカレントディレクトリと読む'
report absolute "$(probe_output_with_path "$work/absolute:$PATH")" \
  'P5 PATH の絶対の要素は、そのまま読む'

exit "$cases_failed"
