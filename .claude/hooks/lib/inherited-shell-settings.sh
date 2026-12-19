#!/usr/bin/env bash
#
# フックが受け継いだ `set -o` のオプション(`SHELLOPTS`・`POSIXLY_CORRECT` と、`bash -x` などのコマンドラインのオプション)を、
# 環境を空にして起こした bash 自身(`$BASH`)が答える `set +o` の既定へ戻す関数 `reset_inherited_shell_settings`。既定と違うものを
# すべて戻し、戻す行より前に呼ぶ側が立てた `set -o` も既定へ戻す。posix を下ろすと `POSIXLY_CORRECT` も消える(bash 5.2 で
# 確かめた)。戻した後は `SHELLOPTS` の export を外すので、後で起こす子の bash は呼ぶ側が立てた `set -o` を受け継がずに自分の既定で
# 走る。
#
# 呼ぶ側との約束
# - 自分の置き場を決める行の次の行で、lib を `command .` で読み、読めなければ `|| exit 0` で終える(`command .` は、読めなければ
#   posix を受け継いでいてもシェルを終えずに 0 でない値を返す。bash 5.2 で確かめた)
# - その次の行で `reset_inherited_shell_settings || exit 0` と呼ぶ(戻せなければ 0 で終える)
# - 自分の `set -uo pipefail` の行は、戻す行の次の行に置く(間にコメントと空行は挟んでよい)
#
# 使う側と、戻さないもの・防げないものは `.claude/hooks/README.md`「受け継いだ `set -o` を戻す」。

# 受け継いだ `set -o` のオプションを、走っている bash の既定へ戻し、`SHELLOPTS` の export を外す。
#
# 戻り値: 環境を空にして起こした bash が起きない・失敗した・答えが空なら 1(`set -o` のオプションを変えない)。そうでなければ 0
reset_inherited_shell_settings() {
  local default_set_options
  default_set_options="$(exec -c "$BASH" -c 'set +o')" || default_set_options=''
  if [ -z "$default_set_options" ]; then
    return 1
  fi
  eval "$default_set_options"
  export -n SHELLOPTS
  return 0
}
