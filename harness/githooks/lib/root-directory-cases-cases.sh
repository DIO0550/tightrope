#!/usr/bin/env bash
#
# 根をカレントにしてコマンドを走らせる関数の判定表(`root-directory-cases.sh`)の判定表。存在しない根を渡すケース(R1)が、
# 改行だけ・NUL だけを標準出力へ出して 0 以外を返す `with_root_as_cwd` と、渡されたコマンドを走らせてから 0 以外を返す
# `with_root_as_cwd` を通さないかを確かめる。
# 何も出さずに 0 を返す `with_root_as_cwd` を通さないか(R1 が見る返す値の側)も確かめる。どちらも、崩した形のとおりの判定で
# 落ちるかまで見る。
#
# 使い方: bash harness/githooks/lib/root-directory-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# ケースごとに一時ディレクトリの下に根を 1 つ置き、`harness/githooks/lib` と `.claude/hooks/lib` の `*.sh`(`cases-fixtures.sh` の
# `place_script_dir_copies`)を元と同じ相対パスで写す。写しの `root-directory.sh` の末尾に、`with_root_as_cwd` を定義し直す 1 行
# (1 つ目の引数が `missing` なら表 `redefined_functions` の 3 列目の文を走らせ、どの引数でも 1 を返す)を足し、写しの
# `root-directory-cases.sh` を走らせる(標準エラーは捨てる)。
# 3 列目の文 `return 0` は末尾の `return 1` より先に抜けるので、B3 の関数だけは 0 を返す。
#
# 表 `redefined_functions`(`ケース名|期待|missing を受けたときに走らせる文|ケースの文`)の判定は、写しの出力から
# `cases-fixtures.sh` の `verdict_of_case` で読んだ R1 の判定。B1・B2 は、標準出力へ改行だけ・NUL だけを出す関数で、R1 が
# `ok` にならない(`NG`)こと。対照の K1 は、何も出さない関数で、R1 が `ok` になること(写しが走り、定義し直した関数を R1 が
# 呼ぶことの対照)。写しのほかのケース(定義し直した関数は、1 つ目の引数が `missing` でなければコマンドを走らせないので、R2 から
# 後ろは NG になる)と写しの終了コードは見ない。
# B3 は、何も出さずに 0 を返す関数で、R1 が `ok` にならない(`NG`)こと。K1 は B3 の対照にもなる(出力はどちらも空で、
# 返す値だけが違う)。
# B4 は、渡されたコマンドを走らせてから 1 を返す関数で、R1 が `ok` にならない(`NG`)こと。BS4 の期待の `ran` は、R1 が渡す
# コマンド(`echo ran`)の出力なので、R1 が何も出さないコマンドを渡すように変わると、B4 と BS4 が `NG` になる。
#
# 期待が `NG` の行(B1〜B4)が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、表を
# `cases-fixtures.sh` の `loop_heredoc_of` で読み直し、期待が `NG` の行だけを回す BS1〜BS4(ケース名の番号の英字の後ろに `S` を
# 付けたもの)で、置いてある写しをもう 1 回走らせ(期待が `NG` の行の写しだけ 2 回走る)、その出力から `cases-fixtures.sh` の
# `reported_decision_of_case` で読んだ R1 の照らした判定(`NG` の行の `got=` の値)が、ケース名の番号ごとに定数で書いた期待と
# 一致すること。期待を書いていない番号の行は、照らした判定によらず `NG` にする。
# 見分けないもの: 照らした判定には末尾の改行も NUL も残らないので、BS1 と BS2 の期待は同じで、改行と NUL の取り違えは見分けない。
# 写しの行の `expected=` の値は見ない。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

missing_root_label='R1 存在しない根を渡すと、0 以外を返してコマンドを走らせない'

# `<根>` に写しを置く(冒頭)。写せなければ 1 を返す。
#
# $1 写しの根
# $2 定義し直す `with_root_as_cwd` が、1 つ目の引数に `missing` を受けたときに走らせる文
place_copy() {
  local root="$1" statement="$2"
  place_script_dir_copies "$repo_root" "$root" harness/githooks/lib .claude/hooks/lib || return 1
  printf 'with_root_as_cwd() { [ "$1" = missing ] && %s; return 1; }\n' "$statement" \
    >>"$root/harness/githooks/lib/root-directory.sh"
}

cases_before=$cases_reported
while IFS='|' read -r label expected statement sentence; do
  [ -n "$sentence" ] || continue
  copy_output=""
  place_copy "$work/$label" "$statement" &&
    copy_output="$(bash "$work/$label/harness/githooks/lib/root-directory-cases.sh" </dev/null 2>/dev/null)"
  report "$expected" "$(verdict_of_case "$copy_output" "$missing_root_label")" "$label $sentence"
done <<'redefined_functions'
B1|NG|printf '\n'|存在しない根で標準出力へ改行だけを出して 1 を返す with_root_as_cwd を、R1 は通さない
B2|NG|printf '\0'|存在しない根で標準出力へ NUL だけを出して 1 を返す with_root_as_cwd を、R1 は通さない
B3|NG|return 0|存在しない根で何も出さずに 0 を返す with_root_as_cwd を、R1 は通さない
B4|NG|{ shift; "$@"; }|存在しない根で渡されたコマンドを走らせてから 1 を返す with_root_as_cwd を、R1 は通さない
K1|ok|:|対照: 存在しない根で何も出さずに 1 を返す with_root_as_cwd は、R1 を通る
redefined_functions
report_cases_ran redefined_functions "$cases_before"

redefined_functions_table="$(loop_heredoc_of "$here/$(basename -- "${BASH_SOURCE[0]}")" redefined_functions)"
cases_before=$cases_reported
while IFS='|' read -r label expected statement sentence; do
  [ -n "$sentence" ] || continue
  [ "$expected" = NG ] || continue
  copy_output="$(bash "$work/$label/harness/githooks/lib/root-directory-cases.sh" </dev/null 2>/dev/null)"
  case "$label" in
    B1 | B2) expected_decision='終了コード 0 以外・標準出力 ' ;;
    B3) expected_decision='終了コード 0・標準出力が空' ;;
    B4) expected_decision='終了コード 0 以外・標準出力 ran' ;;
    *) expected_decision="$label の照らした判定の期待が無い" ;;
  esac
  case_letter="${label%%[0-9]*}"
  report "$expected_decision" "$(reported_decision_of_case "$copy_output" "$missing_root_label")" \
    "${case_letter}S${label#"$case_letter"} 存在しない根で $statement を走らせる with_root_as_cwd の写しでは、R1 は「$expected_decision」と照らされる"
done <<<"$redefined_functions_table"
report_cases_ran redefined_functions_table "$cases_before"

exit "$cases_failed"
