#!/usr/bin/env bash
#
# Red のコミットの検査の判定表(`red-commits-cases.sh`)の判定表。拾い方(`red-commits.sh`)が決められないときの約束
# (exit 2 で、ケースごとの理由の行を標準エラーに出す)を崩した写しで、判定表の決められない側のケースが ok にならないかを
# 確かめる。
#
# 使い方: bash .github/scripts/red-commits-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `.github/scripts`・`.github/scripts/lib`・`.claude/hooks/lib`・`harness/githooks/lib` の `*.sh`
# (`cases-fixtures.sh` の `place_script_copies`)を元と同じ相対パスで写し、写しの `red-commits-cases.sh` を走らせる。写しの
# `red-commits-cases.sh` は、見出し `# --- 確かめ方(check-red-commits.sh) ---` の行から `exit "$cases_failed"` の行の手前までを
# 除いたもの(拾い方のケースだけを走らせる)にする。写しの組み方は 6 つ。
# - 壊さない: 写したまま
# - 理由を差し替える: 写しの `red-commits.sh` を同じ名前のまま `wrapped/red-commits.sh` へ移し(`wrapped/lib` にも
#   `.github/scripts/lib` の `*.sh` を写す)、`red-commits.sh` の位置に、`wrapped/red-commits.sh` を受け取った引数のまま走らせる
#   包みを置く。包みは標準出力と終了コードを変えず、終了コードが 2 のときだけ標準エラーを `red-commits: 決められない` の 1 行に
#   差し替える
# - 理由の行の前後に文字を付ける: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と終了コードを変えず、
#   終了コードが 2 のときだけ標準エラーの各行を、前に `! ` を付けた行と後ろに ` !` を付けた行の 2 行にする(どちらの行も
#   全体は理由の行と一致しないが、行頭だけ・行末だけで照らせば片方が当たる)
# - 標準エラーをそのまま流す: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力・標準エラー・終了コードを変えない
# - 決められないとき 1 で終わる: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と標準エラーを変えず、終了コードが
#   2 のときだけ 1 で終わる(標準エラーをそのまま流す写しとは、最後に返す終了コードだけが違う)
# - 決められないとき 127 で終わる: 決められないとき 1 で終わる写しと同じで、終了コードが 2 のときだけ 127 で終わる(拾い方の
#   約束の終了コードのうち、2 のほかの失敗の 127)
#
# 移した先のファイル名を `red-commits.sh` のまま保つのは、拾い方の理由の行の頭が、走っているスクリプトのファイル名から `.sh` を
# 除いたもの(`lib/commit-range.sh` が `$0` から作る)だから。ファイル名を変えると、包むだけで写しの理由の行の綴りが変わる。
# `wrapped/lib` に写すのは、移した先の拾い方が隣の `lib/` を読み込むため。
#
# 表 UNDECIDABLE(`番号|対象のケース名`)は、対象のケースごとに、写しの出力から `cases-fixtures.sh` の `verdict_of_case` で
# 読んだ判定を 6 つ照らす。X は理由を差し替える写し、P は理由の行の前後に文字を付ける写し、E は決められないとき 1 で終わる
# 写し、Q は決められないとき 127 で終わる写しで、どれも `ok` にならない(`NG`)こと。U は壊さない写しで、I は標準エラーを
# そのまま流す写しで `ok` になること。I は P の前提の対照で、包むだけでは理由の行の綴りが変わらないこと(P が落ちるのは前後の
# 文字のためであること)を確かめる。I は E・Q の対照でもあり、E・Q の包みは返す終了コードのほかは I と同じなので、E・Q が
# 落ちるのは終了コードのためであることを確かめる。
# 表 DECIDABLE(`番号|対象のケース名`)は、決められる側の対象のケースが、理由を差し替える写し(C)でも、理由の行の前後に文字を
# 付ける写し(F)でも、標準エラーをそのまま流す写し(T)でも `ok` になること(写しが走り、包みが決められる側を壊していないことの
# 対照)。写しのほかのケースと写しの終了コードは見ない。
#
# 表の外の 1 件(K1)は、壊さない写しの出力のうち、`ok exit=2` で始まり拾い方のケース(ケース名が `L<番号> ` で始まる)を報告した
# 行の数が、UNDECIDABLE の行の数とちょうど同じであることを照らす。決められない側の拾い方のケースを UNDECIDABLE に載せずに足すと
# 落ちる。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'rm -rf "${work:?}"' EXIT

# 写しの組み方が `理由を差し替える` / `理由の行の前後に文字を付ける` / `標準エラーをそのまま流す` /
# `決められないとき 1 で終わる` / `決められないとき 127 で終わる` の包みに共通の前半。
# 包んだ拾い方の標準出力はそのまま流し、標準エラーを `errors` に、終了コードを `status` に受け、終了コードが 2 でなければ
# 標準エラーをそのまま出してその終了コードで終わる。
wrapper_capture_lines=(
  'exec 3>&1'
  'errors="$(bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped/red-commits.sh" "$@" 2>&1 >&3 3>&-; status=$?; printf x; exit "$status")"'
  'status=$?'
  'errors="${errors%x}"'
  '[ "$status" -eq 2 ] || { printf '"'"'%s'"'"' "$errors" >&2; exit "$status"; }'
)

# `<ツリー>` に、判定表と拾い方と、それらが読み込む lib を元と同じ相対パスで写し(判定表は冒頭のとおり切り詰める)、組み方が
# 決める形に壊す。写せない・壊せなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`壊さない` / `理由を差し替える` / `理由の行の前後に文字を付ける` / `標準エラーをそのまま流す` /
#    `決められないとき 1 で終わる` / `決められないとき 127 で終わる`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2" dir
  for dir in .github/scripts .github/scripts/lib .claude/hooks/lib harness/githooks/lib; do
    place_script_copies "$repo_root/$dir" "$tree/$dir" || return 1
  done
  awk '
    $0 == "# --- 確かめ方(check-red-commits.sh) ---" { removing = 1 }
    $0 == "exit \"$cases_failed\"" { removing = 0 }
    !removing
  ' "$here/red-commits-cases.sh" >"$tree/.github/scripts/red-commits-cases.sh" || return 1
  case "$kind" in
    壊さない) return 0 ;;
    理由を差し替える)
      printf '%s\n' "${wrapper_capture_lines[@]}" "echo 'red-commits: 決められない' >&2" 'exit 2' |
        place_detector_wrapper "$tree"
      ;;
    理由の行の前後に文字を付ける)
      printf '%s\n' "${wrapper_capture_lines[@]}" \
        'printf '"'"'%s'"'"' "$errors" | awk '"'"'{ print "! " $0; print $0 " !" }'"'"' >&2' 'exit 2' |
        place_detector_wrapper "$tree"
      ;;
    標準エラーをそのまま流す)
      printf '%s\n' "${wrapper_capture_lines[@]}" 'printf '"'"'%s'"'"' "$errors" >&2' 'exit 2' |
        place_detector_wrapper "$tree"
      ;;
    '決められないとき 1 で終わる')
      printf '%s\n' "${wrapper_capture_lines[@]}" 'printf '"'"'%s'"'"' "$errors" >&2' 'exit 1' |
        place_detector_wrapper "$tree"
      ;;
    '決められないとき 127 で終わる')
      printf '%s\n' "${wrapper_capture_lines[@]}" 'printf '"'"'%s'"'"' "$errors" >&2' 'exit 127' |
        place_detector_wrapper "$tree"
      ;;
    *) return 1 ;;
  esac
}

# 写しの `red-commits.sh` を同じ名前のまま `wrapped/red-commits.sh` へ移し、`wrapped/lib` に `.github/scripts/lib` の `*.sh` を
# 写し、`red-commits.sh` の位置に、標準入力から読んだ中身の包みを置く。移せない・写せない・置けなければ 1 を返す。
#
# $1 写したツリー
place_detector_wrapper() {
  local scripts="$1/.github/scripts"
  mkdir -p "$scripts/wrapped" || return 1
  mv -- "$scripts/red-commits.sh" "$scripts/wrapped/red-commits.sh" || return 1
  place_script_copies "$repo_root/.github/scripts/lib" "$scripts/wrapped/lib" || return 1
  place_program "$scripts/red-commits.sh"
}

# 組み方を決めた写しを置き(`place_copy`)、写しの `red-commits-cases.sh` を走らせて標準出力を返す(標準エラーは捨てる)。
# 写しを置けなければ何も出さない。
#
# $1 写す先のツリー
# $2 写しの組み方(`place_copy` の $2)
output_of_copy() {
  place_copy "$1" "$2" || return 0
  bash "$1/.github/scripts/red-commits-cases.sh" 2>/dev/null
}

intact_output="$(output_of_copy "$work/intact" 壊さない)"
replaced_reason_output="$(output_of_copy "$work/replaced-reason" 理由を差し替える)"
framed_reason_output="$(output_of_copy "$work/framed-reason" 理由の行の前後に文字を付ける)"
passed_through_output="$(output_of_copy "$work/passed-through" 標準エラーをそのまま流す)"
exit_one_output="$(output_of_copy "$work/exit-one" '決められないとき 1 で終わる')"
exit_127_output="$(output_of_copy "$work/exit-127" '決められないとき 127 で終わる')"

undecidable_rows=0
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  undecidable_rows=$((undecidable_rows + 1))
  report NG "$(verdict_of_case "$replaced_reason_output" "$target")" \
    "X$number 理由を差し替える写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$framed_reason_output" "$target")" \
    "P$number 理由の行の前後に文字を付ける写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$exit_one_output" "$target")" \
    "E$number 決められないとき 1 で終わる写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$exit_127_output" "$target")" \
    "Q$number 決められないとき 127 で終わる写しでは、「$target」は ok にならない"
  report ok "$(verdict_of_case "$intact_output" "$target")" \
    "U$number 壊さない写しでは、「$target」は ok"
  report ok "$(verdict_of_case "$passed_through_output" "$target")" \
    "I$number 標準エラーをそのまま流す写しでも、「$target」は ok"
done <<'UNDECIDABLE'
1|L9 引数が 2 つでなければ使い方を出す
2|L10 範囲を解決できない(存在しない revision)なら止まる
3|L11 浅いクローン(git clone --depth 2 file://…)なら、標準エラーに理由を出して止まる
4|L15 引数が 3 つなら、標準エラーに使い方を出して止まる
5|L17 head が空なら、HEAD と読まずに標準エラーに理由を出して止まる
6|L18 存在しない revision は、作業ツリーに同じ名前のパスがあっても、標準エラーに理由を出して止まる
UNDECIDABLE
report_cases_ran UNDECIDABLE "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  report ok "$(verdict_of_case "$replaced_reason_output" "$target")" \
    "C$number 理由を差し替える写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$framed_reason_output" "$target")" \
    "F$number 理由の行の前後に文字を付ける写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$passed_through_output" "$target")" \
    "T$number 標準エラーをそのまま流す写しでも、「$target」は ok"
done <<'DECIDABLE'
1|L1 Co-Authored-By と同じ最後の段落に TDD: red を持つコミットを拾い、印の無いコミットは拾わない
DECIDABLE
report_cases_ran DECIDABLE "$cases_before"

ok_exit2_lines="$(selected_line_count_of -E '^ok +exit=2( .*)? L[0-9]+ ' <<<"$intact_output")" || ok_exit2_lines=数えられない
report "$undecidable_rows" "$ok_exit2_lines" \
  "K1 壊さない写しの出力では、ok exit=2 で始まる拾い方のケースの行がちょうど $undecidable_rows 行(UNDECIDABLE の行の数)"

exit "$cases_failed"
