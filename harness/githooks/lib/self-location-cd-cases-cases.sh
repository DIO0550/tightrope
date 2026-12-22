#!/usr/bin/env bash
#
# 自分の置き場を素の `cd` で解決する行の判定表(`self-location-cd-cases.sh`)の判定表。R3・R4 が、`comment-style-cases.sh` の
# ケースの成否によらず、その置き場の行だけで決まるかを確かめる。
#
# 使い方: bash harness/githooks/lib/self-location-cd-cases-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# ケースごとに一時ディレクトリの下に根を 1 つ置き、`harness/githooks/lib` と `.claude/hooks/lib` の `*.sh`(`cases-fixtures.sh` の
# `place_script_copies`)を元と同じ相対パスで写す。写しの `comment-style-cases.sh` を表 `edited_tables`
# (`ケース名|期待|sed の編集|ケースの文`)の 3 列目で書き換え、写しの `self-location-cd-cases.sh` を 1 回走らせる(標準エラーは捨てる)。
# 期待は、写しの出力から番号で選んだ R3 と R4 の行の先頭の語(`ok` / `NG`)を、この順に空白でつないだもの。写しのほかのケースと
# 終了コードは見ない。
# B5 は表の後ろに置き、B4 と同じ編集の写しを、環境に `here` を置いて走らせる。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# `<根>` に写しを置き、写しの `comment-style-cases.sh` を書き換える(冒頭)。写せない・書き換えても元と同じなら 1 を返す。
#
# $1 写しの根
# $2 sed の編集
place_copy() {
  local root="$1" edit="$2" dir table=harness/githooks/lib/comment-style-cases.sh
  for dir in harness/githooks/lib .claude/hooks/lib; do
    place_script_copies "$repo_root/$dir" "$root/$dir" || return 1
  done
  LC_ALL=C sed "$edit" "$repo_root/$table" >"$root/$table" || return 1
  ! cmp -s "$repo_root/$table" "$root/$table"
}

# `report` が出した行のうち、ケース名がその番号で始まる行なら 0、そうでなければ 1 を返す。行の最初の `R` からを
# ケース名と読む。
#
# $1 行
# $2 `R` で始まるケースの番号(`R3` など)
is_report_line_of_case_number() {
  [[ "$1" =~ ^(ok|NG)[^R]*\ $2\  ]]
}

# 写しの出力から番号で選んだケースの行の先頭の語を出す。選べなければ `case_line_of` の出力を出す。
#
# $1 写しの判定表の出力
# $2 `R` で始まるケースの番号(`R3` など)
verdict_of_case_number() {
  local line
  line="$(case_line_of "$1" "$2" is_report_line_of_case_number)" && line="${line%% *}"
  printf '%s\n' "$line"
}

cases_before=$cases_reported
while IFS='|' read -r label expected edit sentence; do
  [ -n "$sentence" ] || continue
  decision="書き換えた写しを置けなかった"
  if place_copy "$work/$label" "$edit"; then
    copy_output="$(bash "$work/$label/harness/githooks/lib/self-location-cd-cases.sh" </dev/null 2>/dev/null)"
    decision="$(verdict_of_case_number "$copy_output" R3) $(verdict_of_case_number "$copy_output" R4)"
  fi
  report "$expected" "$decision" "$label $sentence"
done <<'edited_tables'
B1|ok ok|s/^exit "\$cases_failed"$/report a b 落ちるケース; &/|comment-style-cases.sh に落ちるケースがあっても、R3・R4 は通る
B2|ok NG|s/^exit "\$cases_failed"$/report a b 落ちるケース; &/; /^here=/s/ && pwd)/ >\/dev\/null&/|落ちるケースがあり、置き場の行が素の cd に書き戻しても 1 行のままなら、R4 だけが落ちる
B3|NG ok|/^here=/s/CDPATH= cd/cd/|置き場の行が素の cd なら、R3 が落ちる
B4|NG NG|s/^here=/place=/|置き場の行が here= で始まらなければ、R3・R4 のどちらも落ちる
edited_tables
report_cases_ran edited_tables "$cases_before"

inherited_decision="書き換えた写しを置けなかった"
if place_copy "$work/B5" 's/^here=/place=/'; then
  inherited_output="$(here=inherited bash "$work/B5/harness/githooks/lib/self-location-cd-cases.sh" </dev/null 2>/dev/null)"
  inherited_decision="$(verdict_of_case_number "$inherited_output" R3) $(verdict_of_case_number "$inherited_output" R4)"
fi
report "NG NG" "$inherited_decision" \
  "B5 環境に here があっても、置き場の行が here= で始まらなければ、R3・R4 のどちらも落ちる"

exit "$cases_failed"
