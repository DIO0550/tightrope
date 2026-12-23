#!/usr/bin/env bash
#
# フックが受け継いだシェルの設定を消して戻す関数 `reset_inherited_shell_settings`。消すもの・戻すものは次のとおりで、それ以外は戻さない。
# - 関数: 呼んだ時点で定義されているものをすべて消す(export されて受け継いだもの・フック自身が起動時に読んだ `BASH_ENV` が定義した
#   もの・呼ぶ前に定義したもの)。readonly を付けたものを除く
# - `FUNCNEST`・`TMOUT`・後で起こす子の bash が読む `BASH_ENV`: 消す。readonly を付けたものを除く
# - `set -o` のオプション(`SHELLOPTS` と、`bash -x` などのコマンドラインのオプション): 環境を空にして起こした bash 自身(`$BASH`)が
#   答える `set +o` の既定へ、既定と違うものをすべて戻す。読んで戻す行より前に呼ぶ側が立てた `set -o` も既定へ戻す。戻した後は `SHELLOPTS`
#   の export を外すので、後で起こす子の bash は呼ぶ側が立てた `set -o` を受け継がずに自分の既定で走る
# - `POSIXLY_CORRECT`: posix を下ろすと消える(bash 5.2 で確かめた)
#
# 関数を消すまでは、組み込みを、同じ名前の関数に乗っ取られないよう `command` を付けて呼ぶ。
#
# 呼ぶ側との約束。フックの頭は次の 6 行の並びで、フックによって違うのは 1 行目の変数の名前と 5 行目(読んで戻す行)の終わり方だけ。並びの間に
# コメントと空行は挟んでよい。
#
#   hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
#   POSIXLY_CORRECT=1
#   unset -f command || :
#   unset POSIXLY_CORRECT
#   command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || <終わり方>
#   set -uo pipefail
#
# - 1 行目は自分の置き場を決める。最後の `/` までを残して `.` を付ける(`/` を含まない名前なら `.`)。関数にも外部コマンドにも頼らない。
#   置き場は相対でありうる。作業ディレクトリを変えた後に使う・絶対パスが要るなら、戻した後に `CDPATH= cd -- … && pwd` で直す
# - 2〜4 行目は、受け継いだ関数 `command` を消す。posix の間は特殊組み込みの `unset` が同じ名前の関数より先に引かれるので、関数 `unset` を
#   受け継いでいても消せる(bash 5.2 で確かめた)
# - 5 行目は、lib を読めたときだけ戻す。読めないのに戻す関数を呼ぶと、同じ名前の受け継いだ関数か PATH のコマンドが走り、フックの
#   標準入力を読み、出力に行を足しうる。`command .` は、読めなければ posix を受け継いでいてもシェルを終えずに 0 でない値を返す
#   (bash 5.2 で確かめた)。この lib の最後の文は 0 を返す(関数の定義で終える)。0 でないと、読めても戻さない
# - 6 行目は自分の `set`。読んで戻す行より前に置くと、読んで戻す行が既定へ戻す
#
# 終わり方は、lib を読めない・戻せないときにすることで、次の 2 つ。`:` は終えずに次の行へ続ける。
# - 答えを返す終わり方(`|| :`): 戻さずに答える
# - 何もせずに終える終わり方(`|| exit 0`): 何もせずに 0 で終わる
#
# どのフックがどちらの終わり方かと、戻さないもの・防げないものは `.claude/hooks/README.md`「受け継いだシェルの設定を戻す」。

# 受け継いだシェルの設定を、この lib の冒頭のとおりに消して戻す。
#
# 戻り値: 環境を空にして起こした bash が起きない・失敗した・答えが空なら 1(関数と変数はもう消していて、`set -o` のオプションは
# `noglob` を立てたほかは変えない)。そうでなければ 0
reset_inherited_shell_settings() {
  command local IFS=$'\n' function_line default_set_options
  command set -f
  for function_line in $(command declare -F); do
    command unset -f -- "${function_line##* }"
  done
  command unset FUNCNEST TMOUT BASH_ENV
  default_set_options="$(exec -c "$BASH" -c 'set +o')" || default_set_options=''
  if [ -z "$default_set_options" ]; then
    return 1
  fi
  eval "$default_set_options"
  export -n SHELLOPTS
  return 0
}
