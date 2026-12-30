#!/usr/bin/env bash
#
# 根の綴りの判定表(`root-spellings-cases.sh`)の判定表。`食い違う` を期待する行の、`wf=x` を渡した結果を表の終了コード・
# 標準出力・標準エラーと照らすケース(W)が、改行だけ・NUL だけの出力を、表の出力の列の `空` と一致すると読まず、
# 崩した形のとおりの判定で落ちるかを確かめる。
#
# 使い方: bash harness/githooks/lib/root-spellings-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに、`harness/githooks/lib` と `.claude/hooks/lib` の `*.sh`(`cases-fixtures.sh` の `place_script_dir_copies`)と、
# `lib-users.sh` の表のディレクトリの `*.sh`(`cases-fixtures.sh` の `place_checked_lib_dir_copies`。写しの判定表が workspace の
# 木へ写す)と、`harness/githooks/pre-push` を元と同じ相対パスで写す。写しの `harness/githooks/lib` に、表 `fake_checks` の
# 3 列目の名前で偽の検査を置く。偽の検査は、根に `wf=x` を受けたときだけ表の 4 列目の文を走らせて 0 で終わり、それ以外の根を
# 受けたら標準出力へ `violation` を出して 1 で終わる。写しの `root-spellings-cases.sh` の表 `root_taking_checks` を、偽の
# 検査ごとに `<検査>|workspace|1|no|食い違う|0|<表の 5 列目>|<表の 6 列目>|<理由>` の行だけにし
# (`cases-fixtures.sh` の `place_script_with_heredoc_body`)、写しを 1 回だけ走らせる(標準エラーは捨てる)。
#
# 表 `fake_checks`(`ケース名|期待|偽の検査|wf=x を受けたときに走らせる文|標準出力の列|標準エラーの列|ケースの文`)の判定は、
# 写しの出力から `cases-fixtures.sh` の `verdict_of_case` で読んだ、その偽の検査の W の判定。S1〜S4 は、改行だけ・NUL だけを
# 標準出力か標準エラーへ出す偽の検査で、W が `ok` にならない(`NG`)こと。対照の K1〜K3 は、何も出さない偽の検査と、標準出力
# へ `x`・標準エラーへ `y` を出して列にそれを書いた偽の検査で、W が `ok` になること(写しが走り、出力の列を読めることの対照)。
# 写しのほかのケース(照らす表が偽の検査だけになるので、C・T・K などは NG になる)と写しの終了コードは見ない。
#
# 期待が `NG` の行(S1〜S4)が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、同じ表の
# 期待が `NG` の行だけを回す SS1〜SS4(ケース名の番号の英字の後ろに `S` を付けたもの)で、同じ写しの出力から `cases-fixtures.sh`
# の `reported_decision_of_case` で読んだ W の照らした判定(`NG` の行の `got=` の値)が、ケース名の番号ごとに定数で書いた期待と
# 一致すること。期待を書いていない番号の行は、照らした判定によらず `NG` にする。
# 見分けないもの: 照らした判定には末尾の改行も NUL も残らないので、SS1 と SS3、SS2 と SS4 の期待は同じで、改行と NUL の取り違えは
# 見分けない。偽の検査は `wf=x` を受けると必ず 0 で終わるので、W が終了コードを読まない壊れ方は見分けない。写しの行の
# `expected=` の値は見ない。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

fake_checks="$(cat <<'fake_checks'
S1|NG|newline-stdout|printf '\n'|空|空|wf=x を受けると標準出力へ改行だけを出して 0 で終わる検査の結果を、表の標準出力の列の 空 と一致すると読まない
S2|NG|newline-stderr|printf '\n' >&2|空|空|wf=x を受けると標準エラーへ改行だけを出して 0 で終わる検査の結果を、表の標準エラーの列の 空 と一致すると読まない
S3|NG|nul-stdout|printf '\0'|空|空|wf=x を受けると標準出力へ NUL だけを出して 0 で終わる検査の結果を、表の標準出力の列の 空 と一致すると読まない
S4|NG|nul-stderr|printf '\0' >&2|空|空|wf=x を受けると標準エラーへ NUL だけを出して 0 で終わる検査の結果を、表の標準エラーの列の 空 と一致すると読まない
K1|ok|silent|:|空|空|対照: wf=x を受けると何も出さずに 0 で終わる検査の結果は、表の出力の列の 空 と一致する
K2|ok|text-stdout|echo x|x|空|対照: wf=x を受けると標準出力へ x を出して 0 で終わる検査の結果は、表の標準出力の列の x と一致する
K3|ok|text-stderr|echo y >&2|空|y|対照: wf=x を受けると標準エラーへ y を出して 0 で終わる検査の結果は、表の標準エラーの列の y と一致する
fake_checks
)"

# `<ツリー>` に写しを置く(冒頭)。写せなければ 1 を返す。
#
# $1 写す先のツリー
place_copy() {
  local tree="$1" lib="$1/harness/githooks/lib" rows="" check statement stdout_column stderr_column
  place_script_dir_copies "$repo_root" "$tree" harness/githooks/lib .claude/hooks/lib || return 1
  place_checked_lib_dir_copies "$here/lib-users.sh" "$repo_root" "$tree" || return 1
  cp "$repo_root/harness/githooks/pre-push" "$tree/harness/githooks/pre-push" || return 1
  while IFS='|' read -r _ _ check statement stdout_column stderr_column _; do
    [ -n "$check" ] || continue
    place_program "$lib/$check.sh" <<SH || return 1
[ "\${1-}" = wf=x ] || { echo violation; exit 1; }
$statement
exit 0
SH
    rows="${rows:+$rows$'\n'}$check|workspace|1|no|食い違う|0|$stdout_column|$stderr_column|偽の検査"
  done <<<"$fake_checks"
  place_script_with_heredoc_body "$here/root-spellings-cases.sh" root_taking_checks "$rows" "$lib/root-spellings-cases.sh"
}

copy_output=""
place_copy "$work/copy" &&
  copy_output="$(bash "$work/copy/harness/githooks/lib/root-spellings-cases.sh" </dev/null 2>/dev/null)"

cases_before=$cases_reported
while IFS='|' read -r label expected check _ _ _ sentence; do
  [ -n "$sentence" ] || continue
  report "$expected" \
    "$(verdict_of_case "$copy_output" "W:$check 食い違うを期待する行は、wf=x を渡した結果が表の終了コード・標準出力・標準エラーと一致する")" \
    "$label $sentence"
done <<<"$fake_checks"
report_cases_ran fake_checks "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r label expected check _ _ _ sentence; do
  [ -n "$sentence" ] || continue
  [ "$expected" = NG ] || continue
  case "$label" in
    S1 | S3) expected_decision='終了コード 0・標準出力 ・標準エラー 空' ;;
    S2 | S4) expected_decision='終了コード 0・標準出力 空・標準エラー ' ;;
    *) expected_decision="$label の照らした判定の期待が無い" ;;
  esac
  case_letter="${label%%[0-9]*}"
  report "$expected_decision" \
    "$(reported_decision_of_case "$copy_output" "W:$check 食い違うを期待する行は、wf=x を渡した結果が表の終了コード・標準出力・標準エラーと一致する")" \
    "${case_letter}S${label#"$case_letter"} 偽の検査 $check の W は「$expected_decision」と照らされる"
done <<<"$fake_checks"
report_cases_ran 'fake_checks(照らした判定)' "$cases_before"

exit "$cases_failed"
