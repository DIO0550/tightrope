#!/usr/bin/env bash
#
# driver の公開 API の判定表(`driver-public-api-cases.sh`)の判定表。許可表の照合のケース(C1)が、行を外す前の検査の写しが
# 改行だけ・NUL だけを標準出力か標準エラーへ出して 0 で終わったときに、`外す前から出る` と読むかを確かめる。
#
# 使い方: bash harness/githooks/lib/driver-public-api-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# ケースごとに一時ディレクトリの下に根を 1 つ置き、`harness/githooks/lib` と `.claude/hooks/lib` の `*.sh`(`cases-fixtures.sh` の
# `place_script_dir_copies`)と、`crates/infrastructure`(C1 が写しの根の driver を照らす)を元と同じ相対パスで写す。写しの
# `driver-public-api-cases.sh` は、前置き(見出し `# 出さない` の行の手前まで)と、見出し `# 許可表の照合` の行から後ろだけを
# 残したもの(報告するケースは C1 だけ)にする。写しの `driver-public-api.sh` の先頭には、ケースが決める 1 行を足す。写しの
# `driver-public-api-cases.sh` を 1 回だけ走らせ(標準エラーは捨てる)、その出力の報告の行(行頭が `ok ` か `NG ` の行)が
# ちょうど 1 行なら、その行の全体を期待の行と照らす(`cases-fixtures.sh` の `case_line_of`)。選べなければ `case_line_of` の
# 出力をそのまま照らす。
#
# ケース
# - N1〜N4: 写しの検査の先頭に、標準出力へ改行だけ(N1)・標準エラーへ NUL だけ(N2)・標準出力へ NUL だけ(N3)・標準エラーへ
#   改行だけ(N4)を出す行を足すと、C1 は `外す前から出る` で落ちる(`NG   expected=なし got=外す前から出る  <C1>` の行になる)
# - N5: 写しの検査の先頭に、何も出さずに 2 で終わる行を足しても、C1 は `外す前から出る` で落ちる(N1〜N4 と同じ行になる)
# - K1: 対照。写しの検査に何も足さなければ、C1 は `なし` で通る(`ok   なし <C1>` の行になる)。写しが検査できずに 0 以外で
#   終わっても C1 は `外す前から出る` になるので、N1〜N4 と同じ写し方で C1 が通ることを確かめる
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

c1_label='C1 exposable_spellings のどの行も、外すとこのリポジトリの driver で、その綴りで終わる行が 1 行以上報告される'

# `<根>` に写しを置く(冒頭)。写せなければ 1 を返す。
#
# $1 写しの根
# $2 写しの `driver-public-api.sh` の先頭に足す行(空なら何も足さない)
place_copy() {
  local root="$1" head_line="$2" lib="$1/harness/githooks/lib"
  place_script_dir_copies "$repo_root" "$root" harness/githooks/lib .claude/hooks/lib || return 1
  mkdir -p "$root/crates" || return 1
  cp -R "$repo_root/crates/infrastructure" "$root/crates/infrastructure" || return 1
  awk '
    $0 == "# 出さない" { removing = 1 }
    $0 == "# 許可表の照合" { removing = 0 }
    !removing
  ' "$here/driver-public-api-cases.sh" >"$lib/driver-public-api-cases.sh" || return 1
  [ -n "$head_line" ] || return 0
  { printf '%s\n' "$head_line" && cat "$here/driver-public-api.sh"; } >"$lib/driver-public-api.sh"
}

# 行頭が `ok ` か `NG ` なら 0、そうでなければ 1 を返す(`case_line_of` の当てる関数。対象のケース名は見ない)。
#
# $1 行
is_report_line() {
  [[ "$1" == 'ok '* || "$1" == 'NG '* ]]
}

# 写しを置いて写しの `driver-public-api-cases.sh` を走らせ、その出力の報告の行がちょうど 1 行ならその行を出す。選べなければ
# `case_line_of` の出力をそのまま出す。写しを置けなければ `写しを置けない` を出す。
#
# $1 写しの根
# $2 写しの `driver-public-api.sh` の先頭に足す行(空なら何も足さない)
report_line_of_copy() {
  local output
  if ! place_copy "$1" "$2"; then
    echo 写しを置けない
    return 0
  fi
  output="$(bash "$1/harness/githooks/lib/driver-public-api-cases.sh" </dev/null 2>/dev/null)"
  case_line_of "$output" "$c1_label" is_report_line
}

reported_before_removal="NG   expected=なし got=外す前から出る  $c1_label"

report "$reported_before_removal" "$(report_line_of_copy "$work/n1" "printf '\n'")" \
  'N1 行を外す前の写しが標準出力へ改行だけを出して 0 で終われば、C1 は外す前から出ると読んで落ちる'
report "$reported_before_removal" "$(report_line_of_copy "$work/n2" "printf '\0' >&2")" \
  'N2 行を外す前の写しが標準エラーへ NUL だけを出して 0 で終われば、C1 は外す前から出ると読んで落ちる'
report "$reported_before_removal" "$(report_line_of_copy "$work/n3" "printf '\0'")" \
  'N3 行を外す前の写しが標準出力へ NUL だけを出して 0 で終われば、C1 は外す前から出ると読んで落ちる'
report "$reported_before_removal" "$(report_line_of_copy "$work/n4" "printf '\n' >&2")" \
  'N4 行を外す前の写しが標準エラーへ改行だけを出して 0 で終われば、C1 は外す前から出ると読んで落ちる'
report "$reported_before_removal" "$(report_line_of_copy "$work/n5" 'exit 2')" \
  'N5 行を外す前の写しが何も出さずに 2 で終われば、C1 は外す前から出ると読んで落ちる'
report "ok   なし $c1_label" "$(report_line_of_copy "$work/k1" '')" \
  'K1 対照: 何も足さない写しなら、C1 はなしと読んで通る'

exit "$cases_failed"
