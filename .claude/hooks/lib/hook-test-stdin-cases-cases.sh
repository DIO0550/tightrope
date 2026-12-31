#!/usr/bin/env bash
#
# フックのテストが標準入力を渡す形の判定表(`hook-test-stdin-cases.sh`)の判定表。`hook-test-stdin-cases.sh` が一時ディレクトリに
# 置いたスクリプトの中で、パイプの書き手と読み手のどちらが先に終わるかによらず、同じ答えを出すかを確かめる。
#
# 使い方: bash .claude/hooks/lib/hook-test-stdin-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 写しは作らず、本物の `hook-test-stdin-cases.sh` を走らせる(`with_subshell_writers_past_pipe_capacity`)。子の bash に、1 行目で
# `BASH_ENV` を readonly にする `BASH_ENV` で関数 `builtin` を定義させ(readonly でない `BASH_ENV` の下では `cases-fixtures.sh` が読まずに
# 止まる)、一時ディレクトリの下のスクリプトがサブシェルで呼んだ `builtin` の本来の出力の後ろに、パイプの容量
# (`cases-fixtures.sh` の `pipe_capacity_bytes`)の 2 倍の改行を足す。読まずに終わる読み手へパイプで渡していれば、書き手は容量を
# 超えたところで待ち、読み手が終わると必ず落ちる。読み切る読み手は待たせず、コマンド置換で受けた出力は末尾の改行が消えるので
# 変わらない。
#
# 足すのは `builtin` を通る書き手だけ。`hook-test-stdin-cases.sh` が export する `printf`・`echo` は中で `builtin` を呼ぶので足すが、
# その上書きを受け継がないスクリプトの素の `printf`・`echo` と、`command printf`・外部コマンドの書き手には足さない。
#
# ケースは 2 件。
# - P1: 対照。サブシェルの `builtin printf '{}'` から読まずに終わる読み手へパイプで渡す偽のフックは、書き手が落ちて終わる
#   (改行を足す仕掛けが子の bash に届き、書き手が必ず落ちること)。落ちた書き手の終了コードは、SIGPIPE が既定なら 141、
#   無視されていれば 1
# - D1: 同じ仕掛けの下で、`hook-test-stdin-cases.sh` は 0 で終わり、C3 の行を 1 行出し、`NG` の行を出さない
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

mkdir "$work/tmp" || exit 1
printf '%*s' "$((pipe_capacity_bytes * 2))" '' | tr ' ' '\n' >"$work/newlines" || exit 1
place_file_under "$work" bash-env.sh <<'BUILTIN' || exit 1
readonly BASH_ENV
builtin() {
  command builtin "$@" || return
  case "$0" in
    "$TMPDIR"/*) [ "$BASHPID" = "$$" ] || cat -- "$SUBSHELL_WRITER_NEWLINES" ;;
  esac
}
BUILTIN

# `$work/tmp` を TMPDIR にし、その下のスクリプトがサブシェルで呼んだ `builtin` の本来の出力の後ろに `$work/newlines` の改行を足す
# 関数を子の bash に定義させて、渡したコマンドを走らせる。足した書き手は、本来の出力か改行を書けなければ、その終了コードで終わる。
#
# $@ 走らせるコマンドと引数
with_subshell_writers_past_pipe_capacity() {
  env TMPDIR="$work/tmp" BASH_ENV="$(bash_env_value_of "$work/bash-env.sh")" SUBSHELL_WRITER_NEWLINES="$work/newlines" "$@"
}

# スクリプトを `with_subshell_writers_past_pipe_capacity` の下で走らせ(標準入力は /dev/null、出力は捨てる)、終了コードが 141 か 1 なら
# `書き手が落ちた`、それ以外なら `終了コード <n>` を出す。
#
# $1 走らせるスクリプト
script_writer_outcome_of() {
  local status=0
  with_subshell_writers_past_pipe_capacity bash "$1" </dev/null >/dev/null 2>&1 || status=$?
  case "$status" in
    141 | 1) echo '書き手が落ちた' ;;
    *) echo "終了コード $status" ;;
  esac
}

# 判定表を `with_subshell_writers_past_pipe_capacity` の下で走らせ(標準エラーは捨てる)、
# `終了コード <n>・C3 の行 <k> 行・NG: <NG の行のケースの番号を空白区切りで並べたもの>` を出す。NG の行が無ければ `NG: 無し`。
# ケースの番号は、行の中で最初に出る、空白に挟まれた `<英大文字><数字>` で、それを持たない NG の行は `番号の無い行` と並べる。
#
# $1 走らせる判定表
table_answer_of() {
  local output status
  output="$(with_subshell_writers_past_pipe_capacity bash "$1" 2>/dev/null)"
  status=$?
  awk -v status="$status" '
    { case_id = match($0, / [A-Z][0-9]+ /) ? substr($0, RSTART + 1, RLENGTH - 2) : "番号の無い行" }
    case_id == "C3" { c3_lines++ }
    /^NG / { failed = failed " " case_id }
    END { printf "終了コード %s・C3 の行 %d 行・NG:%s\n", status, c3_lines, (failed == "" ? " 無し" : failed) }
  ' <<<"$output"
}

place_program "$work/tmp/non-reading-hook.sh" <<<'exit 0' || exit 1
place_program "$work/tmp/builtin-piping-hook.sh" <<'HOOK' || exit 1
set -o pipefail
builtin printf '{}' | "$BASH" "${0%/*}/non-reading-hook.sh"
HOOK
report '書き手が落ちた' "$(script_writer_outcome_of "$work/tmp/builtin-piping-hook.sh")" \
  "P1 サブシェルの builtin printf '{}' から読まずに終わる読み手へパイプで渡す偽のフックは、書き手が落ちて終わる"

report '終了コード 0・C3 の行 1 行・NG: 無し' "$(table_answer_of "$lib_dir/hook-test-stdin-cases.sh")" \
  "D1 サブシェルの書き手の出力がパイプの容量を超えても、hook-test-stdin-cases.sh は 0 で終わり、C3 を走らせ、NG のケースは無い"

exit "$cases_failed"
