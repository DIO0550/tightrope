#!/usr/bin/env bash
#
# 直下の `*-test.sh` がフックへ標準入力を渡す形の判定表。フックが標準入力を読む前に終わっても、本物の
# `session-url-notice-test.sh` と `post-merge-review-test.sh` が、フックへ JSON を書く側が落ちたことで落ちないかを確かめる。
# 落ちた書き手の終了コードが SIGPIPE の扱いで 141 と 1 に分かれることは `.claude/hooks/README.md`「`*-test.sh` がフックへ
# 標準入力を渡す形」が持つ。この表は 2 つを同じ「書き手が落ちた」に読み、SIGPIPE が既定でも無視されていても同じ答えを出す。
#
# 使い方: bash .claude/hooks/lib/hook-test-stdin-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 写しは作らず、本物の 2 本を本物のフックで走らせる(`with_payload_writer_past_pipe_capacity`)。`printf`・`echo` を関数で
# 上書きして子の bash へ渡し、本来の出力の後ろにパイプの容量(`cases-fixtures.sh` の `pipe_capacity_bytes`)の 2 倍の空白を
# 足す。足すのは、上書きした `printf`・`echo` を呼んだ関数が定義されたファイル(トップレベルから呼んだならそのファイル)が
# `*-test.sh` で、引数のどれかが `{` で始まるときだけ(`write_filler_when_test_writes_json`)。フックへ渡す書き手に限らず、
# この条件に当たる書き手のすべてに足す。読まずに終わる読み手へパイプで渡していれば、書き手は容量を超えたところで待ち、
# 読み手が終わると落ちて、パイプラインは 141 か 1 で終わる。フックの中の `printf`・`echo` は本来の出力のまま。
# 2 本が走らせるフックは `lib/inherited-shell-settings.sh` を読み、戻す行が上書きの関数ごと消す。その lib を読まない
# 偽のフックでは、上書きの関数が残っても、呼んだ関数のファイルが `*-test.sh` でないので足さない。この条件で
# 2 本のどの書き手に足し、どの形の書き手が検査されないかは、`.claude/hooks/README.md`「`*-test.sh` がフックへ標準入力を渡す形」が
# 持つ。
#
# 最初の 2 件(T1・T2)は、2 本のテストの終了コードと、`終了コードが 0 ではなく 141` か `終了コードが 0 ではなく 1` で
# FAIL になったケース(書き手が落ちたケース)の数を見る(`test_run_answer_of`)。2 本はどのケースも終了コード 0 を期待するので、
# 1 で FAIL になったケースを数えても、書き手と別の理由で落ちたケースを ok と取り違えることは無い(どちらも NG になる)。
#
# 次の 3 件(C1〜C3)は、T1・T2 と同じく子の bash で偽の `*-test.sh` を走らせ、T1・T2 の答えが仕掛けの抜けで出ていない
# ことの対照にする。C1 は読まずに終わる偽のフックへ `printf '{}' |` で渡す行と、3 で終わる偽のフックを走らせる行を持ち、
# 書き手が落ちたケースが 1 件だけ出る(埋め草が子の bash に届くことと、141・1 以外で FAIL になったケースを数えないこと)。
# C2 は `echo '{}' |` で渡し、書き手が落ちたケースが出る(上書きした `echo` が子の bash に届くこと)。C3 は、
# `lib/inherited-shell-settings.sh` を読まず `*-test.sh` でない名前の偽のフックを走らせる。この偽のフックは、中の `printf '{}'` の
# 出力をコマンド置換で受け、`{}` のままなら 0 で、違えば 3 で終わる(上書きの関数が残っていても、呼んだ関数のファイルが
# `*-test.sh` でない書き手に埋め草を足さないこと)。
#
# 表(`期待|ケース名|書き手`)は、上書きした `printf`・`echo` を子の bash を通さずに使う。書き手から読まずに終わる偽の
# フックへパイプで渡す 1 行を `*-test.sh` の名前のファイルに置いて source し、その終了コードを `書き手が落ちた`(141 か 1)・
# `通った`(0)・それ以外の終了コードに読む。
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1
hooks_dir="${lib_dir%/*}"

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# 呼び元のファイルが `*-test.sh` で、引数のどれかが `{` で始まるなら、`PAYLOAD_FILLER_BYTES` のバイト数の空白を
# 標準出力へ 1 回で書き、その終了コードを返す。それ以外は何も書かずに 0 を返す。
#
# $1 呼び元のファイル(上書きした書き手を呼んだ関数が定義されたファイル。トップレベルから呼んだならそのファイル)
# $2 以降 書き手が受けた引数
write_filler_when_test_writes_json() {
  local caller="$1" argument
  shift
  case "$caller" in
    *-test.sh) ;;
    *) return 0 ;;
  esac
  for argument in "$@"; do
    case "$argument" in
      "{"*)
        builtin printf '%*s' "$PAYLOAD_FILLER_BYTES" ''
        return
        ;;
    esac
  done
  return 0
}

# `printf`・`echo` を、本来の出力の後ろに `write_filler_when_test_writes_json` で埋め草を足す関数で上書きし、子の bash へ
# 渡るように export したうえで、渡したコマンドをサブシェルで走らせる。埋め草の大きさは `pipe_capacity_bytes` の 2 倍。
# 上書きした関数は、本来の出力か埋め草を書けなければ、その終了コードを返す。
#
# $@ 走らせるコマンドと引数
with_payload_writer_past_pipe_capacity() (
  export PAYLOAD_FILLER_BYTES=$((pipe_capacity_bytes * 2))
  printf() {
    builtin printf "$@" || return
    write_filler_when_test_writes_json "${BASH_SOURCE[1]:-}" "$@"
  }
  echo() {
    builtin echo "$@" || return
    write_filler_when_test_writes_json "${BASH_SOURCE[1]:-}" "$@"
  }
  export -f printf echo write_filler_when_test_writes_json
  "$@"
)

# `*-test.sh` を `with_payload_writer_past_pipe_capacity` の下で走らせ、`終了コード <n>・書き手が落ちたケース <k> 件` を出す
# (標準エラーは捨てる)。k は出力のうち `FAIL <ケース名>: 終了コードが 0 ではなく 141` と `… 0 ではなく 1` の行の数。
# 数を確かめられない(`selected_line_count_of` が失敗する)ときは、`<k> 件` の代わりに `確かめられない` を出す。
#
# $1 走らせる `*-test.sh`
test_run_answer_of() {
  local output status count
  output="$(with_payload_writer_past_pipe_capacity bash "$1" 2>/dev/null)"
  status=$?
  if ! count="$(selected_line_count_of -E '^FAIL .*: 終了コードが 0 ではなく (141|1)$' <<<"$output")"; then
    echo "終了コード ${status}・書き手が落ちたケース 確かめられない"
    return 0
  fi
  echo "終了コード ${status}・書き手が落ちたケース ${count} 件"
}

# ファイルを source し、その終了コードが 141 か 1 なら `書き手が落ちた`、0 なら `通った`、それ以外ならその終了コードを出す
# (source したファイルの標準出力と標準エラーは捨てる)。
#
# $1 source するファイル
sourced_writer_outcome_of() {
  local status=0
  source "$1" >/dev/null 2>&1 || status=$?
  case "$status" in
    141 | 1) echo '書き手が落ちた' ;;
    0) echo '通った' ;;
    *) echo "$status" ;;
  esac
}

# 偽の `*-test.sh` を置く。標準入力から読んだ行を 1 行ずつ走らせ、0 以外で終わった行ごとに `FAIL ケース <番号>: 終了コードが
# 0 ではなく <終了コード>` を出し、1 行でも落ちれば 1 で、落ちなければ 0 で終わる。走らせる行は、置いたファイルから見た
# 偽のフックを `${0%/*}/<名前>` で指す。
#
# $1 置くパス
place_fake_test() {
  local run_line number=0
  {
    printf '%s\n' 'set -euo pipefail' 'failed=0'
    while IFS= read -r run_line; do
      number=$((number + 1))
      printf '%s\n' 'actual=0' "${run_line} || actual=\$?" 'if [ "$actual" -ne 0 ]; then' \
        "  echo \"FAIL ケース ${number}: 終了コードが 0 ではなく \${actual}\"" '  failed=1' 'fi'
    done
    printf '%s\n' 'exit "$failed"'
  } | place_program "$1"
}

non_reading_hook="$work/non-reading-hook.sh"
place_program "$non_reading_hook" <<<'exit 0' || exit 1
place_program "$work/exit-3-hook.sh" <<<'exit 3' || exit 1
place_program "$work/json-writing-hook.sh" <<'HOOK' || exit 1
[ "$(printf '{}')" = '{}' ] || exit 3
HOOK

report '終了コード 0・書き手が落ちたケース 0 件' "$(test_run_answer_of "$hooks_dir/session-url-notice-test.sh")" \
  "T1 JSON を書く側の出力がパイプの容量を超えても、session-url-notice-test.sh は 0 で終わり、書き手が落ちたケースは無い"

report '終了コード 0・書き手が落ちたケース 0 件' "$(test_run_answer_of "$hooks_dir/post-merge-review-test.sh")" \
  "T2 JSON を書く側の出力がパイプの容量を超えても、post-merge-review-test.sh は 0 で終わり、書き手が落ちたケースは無い"

place_fake_test "$work/printf-piping-test.sh" <<'RUNS' || exit 1
printf '{}' | "$BASH" "${0%/*}/non-reading-hook.sh"
"$BASH" "${0%/*}/exit-3-hook.sh" </dev/null
RUNS
report '終了コード 1・書き手が落ちたケース 1 件' "$(test_run_answer_of "$work/printf-piping-test.sh")" \
  "C1 子の bash の *-test.sh が printf '{}' で読まずに終わるフックへパイプで渡せば書き手が落ち、3 で落ちたケースは数えない"

place_fake_test "$work/echo-piping-test.sh" <<'RUNS' || exit 1
echo '{}' | "$BASH" "${0%/*}/non-reading-hook.sh"
RUNS
report '終了コード 1・書き手が落ちたケース 1 件' "$(test_run_answer_of "$work/echo-piping-test.sh")" \
  "C2 子の bash の *-test.sh が echo '{}' で読まずに終わるフックへパイプで渡せば、書き手が落ちたケースが 1 件出る"

place_fake_test "$work/json-writing-hook-caller-test.sh" <<'RUNS' || exit 1
"$BASH" "${0%/*}/json-writing-hook.sh" </dev/null
RUNS
report '終了コード 0・書き手が落ちたケース 0 件' "$(test_run_answer_of "$work/json-writing-hook-caller-test.sh")" \
  "C3 *-test.sh でない名前のフックの中の printf '{}' には埋め草を足さず、出力は {} のままで 0 で終わる"

cases_before=$cases_reported
while IFS='|' read -r expected label writer; do
  [ -n "$label" ] || continue
  same_process_test="$work/same-process-test.sh"
  printf '%s | %q %q\n' "$writer" "$BASH" "$non_reading_hook" >"$same_process_test" || exit 1
  report "$expected" "$(with_payload_writer_past_pipe_capacity sourced_writer_outcome_of "$same_process_test")" "$label"
done <<'CASES'
書き手が落ちた|S1 埋め草を足した printf '{}' は、読まずに終わる読み手へのパイプで落ちる|printf '{}'
書き手が落ちた|S2 埋め草を足した printf '%s' '{…}' は、読まずに終わる読み手へのパイプで落ちる|printf '%s' '{"tool_name":"Bash"}'
書き手が落ちた|S3 埋め草を足した echo '{}' は、読まずに終わる読み手へのパイプで落ちる|echo '{}'
CASES
report_cases_ran CASES "$cases_before"

exit "$cases_failed"
