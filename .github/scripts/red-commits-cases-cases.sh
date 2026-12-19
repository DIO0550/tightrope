#!/usr/bin/env bash
#
# Red のコミットの検査の判定表(`red-commits-cases.sh`)の判定表。拾い方(`red-commits.sh`)と確かめ方(`check-red-commits.sh`)が
# 決められないときの約束(exit 2 で、ケースごとの理由の行を標準エラーに出す)を崩した写しで、判定表の決められない側のケースが
# ok にならず、崩した形のとおりの判定で落ちるかを確かめる。
#
# 使い方: bash .github/scripts/red-commits-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `.github/scripts`・`.github/scripts/lib`・`.claude/hooks/lib`・`harness/githooks/lib` の `*.sh`
# (`cases-fixtures.sh` の `place_script_copies`)を元と同じ相対パスで写し、写しの `red-commits-cases.sh` を走らせる(拾い方と
# 確かめ方のケースをどちらも走らせる)。写しの組み方は 6 つで、`cases-fixtures.sh` の `run_in_parallel_per_tree` で同時に走らせる。
# - 壊さない: 写したまま
# - 理由を差し替える: 写しの `red-commits.sh` と `check-red-commits.sh` を同じ名前のまま `.github/wrapped/` へ移し
#   (`.github/wrapped/lib` にも `.github/scripts/lib` の `*.sh` を写す)、移す前のどちらの位置にも同じ包みを置く。包みは、
#   `.github/wrapped/` の下の自分と同じファイル名のスクリプトを受け取った引数のまま走らせる。包みは標準出力と終了コードを
#   変えず、終了コードが 2 のときだけ標準エラーを `<包みのファイル名から .sh を除いたもの>: 決められない`
#   (`red-commits: 決められない` / `check-red-commits: 決められない`)の 1 行に差し替える
# - 理由の行の前後に文字を付ける: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と終了コードを変えず、
#   終了コードが 2 のときだけ標準エラーの各行を、前に `! ` を付けた行と後ろに ` !` を付けた行の 2 行にする(どちらの行も
#   全体は理由の行と一致しないが、行頭だけ・行末だけで照らせば片方が当たる)
# - 標準エラーをそのまま流す: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力・標準エラー・終了コードを変えない
# - 決められないとき 1 で終わる: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と標準エラーを変えず、終了コードが
#   2 のときだけ 1 で終わる(標準エラーをそのまま流す写しとは、最後に返す終了コードだけが違う)
# - 決められないとき 127 で終わる: 決められないとき 1 で終わる写しと同じで、終了コードが 2 のときだけ 127 で終わる(拾い方と
#   確かめ方の約束の終了コードのうち、2 のほかの失敗の 127)
#
# 移した先のファイル名を元のまま保つのは、包みが自分のファイル名で包む先を選ぶ(同じ包みを 2 つの位置に置ける)から。拾い方の
# 理由の行の頭も、走っているスクリプトのファイル名から `.sh` を除いたもの(`lib/commit-range.sh` が `$0` から作る)なので、
# ファイル名を変えると、包むだけで写しの理由の行の綴りが変わる。移した先を `.github/scripts` と同じ深さの `.github/wrapped` に
# するのは、拾い方と確かめ方が自分のディレクトリから `../../` で `harness/githooks/lib/inherited-shell-state.sh` を読むため。
# `.github/wrapped/lib` に写すのは、移した先の拾い方と確かめ方が隣の `lib/` を読み込むため。移した先の確かめ方は隣の
# `red-commits.sh`(移した拾い方)を走らせるので、確かめ方のケースに拾い方の包みは挟まらない。
#
# 表 UNDECIDABLE(`番号|対象のケース名`)は、対象のケースごとに、写しの出力から `cases-fixtures.sh` の `verdict_of_case` で
# 読んだ判定を 6 つ照らす。X は理由を差し替える写し、P は理由の行の前後に文字を付ける写し、E は決められないとき 1 で終わる
# 写し、Q は決められないとき 127 で終わる写しで、どれも `ok` にならない(`NG`)こと。U は壊さない写しで、I は標準エラーを
# そのまま流す写しで `ok` になること。P の前提の対照は I と表の外の V1〜V4 の組で、I は包むだけでは理由の行の綴りが変わらない
# ことを、V1〜V4 は P の包みが理由の行の前後に文字を付けていることを確かめる(I と V1〜V4 で、P が落ちるのは前後の文字のためで
# あることになる)。
# X・P・E・Q が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、UNDECIDABLE の行を
# `cases-fixtures.sh` の `loop_heredoc_of` で読み直して回す XS・PS・ES・QS で、対象のケースごとに、写しの出力から
# `cases-fixtures.sh` の `reported_decision_of_case` で読んだ照らした判定(`NG` の行の `got=` の値)を、I の写しの出力から同じく
# 読んだ判定(`ok` の行の期待)を組み替えたものと照らす。XS(理由を差し替える写し)・PS(理由の行の前後に文字を付ける写し)では、
# I の判定の `_on_stderr=yes` をすべて `_on_stderr=no` にしたもの(2 で終わり、標準エラーに理由の行・使い方が無い)、
# ES(決められないとき 1 で終わる写し)・QS(決められないとき 127 で終わる写し)では、I の判定の頭の `exit=2 ` を `exit=1 `・
# `exit=127 ` にしたもの(標準エラーは I と同じ)になること。E・Q の包みは返す終了コードのほかは I と同じなので、ES・QS で、
# E・Q が落ちるのは終了コードのためであることを確かめる。
# XS・PS・ES・QS の対照は I で、期待を I の判定から組むので、I の写しが壊れると期待も一緒にずれる(たとえば I の包みが標準エラーを
# 捨てると、XS・PS は通ったまま、壊していない E・Q の写しの ES・QS が落ちる)。そのときは I1〜I8 も落ちるので、先にそちらを見る。
# 表 DECIDABLE(`番号|対象のケース名`)は、決められる側の対象のケースが、理由を差し替える写し(R)でも、理由の行の前後に文字を
# 付ける写し(F)でも、標準エラーをそのまま流す写し(T)でも `ok` になること(写しが走り、包みが決められる側を壊していないことの
# 対照)。写しのほかのケースと写しの判定表の終了コードは見ない。
#
# 表の外のうち K1〜K3 の 3 件は、壊さない写しの出力の行の数を、UNDECIDABLE の行のうち対象のケース名が `L<番号> ` で始まる
# もの(拾い方の行)・`C<番号> ` で始まるもの(確かめ方の行)の数と照らす。表の行を数えるときも、出力の行がどちらのケースを
# 報告したかを見るときも、ケース名の頭の綴りは同じ変数(`pick_case_name` / `check_case_name`)から組む。
# - K1: `ok exit=2` で始まり拾い方のケースを報告した行の数が、拾い方の行の数とちょうど同じ。決められない側の拾い方のケースを
#   UNDECIDABLE に載せずに足すと落ちる
# - K2: `ok exit=2` で始まり、ケース名より前のどこかに `<名前>_on_stderr=yes` を持つ確かめ方のケースを報告した行の数が、
#   確かめ方の行の数とちょうど同じ。標準エラーの行を照らす決められない側の確かめ方のケースを、見出しも照らすかどうかを問わず
#   UNDECIDABLE に載せずに足すと落ち、UNDECIDABLE に載せた確かめ方のケースが標準エラーの行を照らしていなくても落ちる
# - K3: `ok exit=2` で始まり、`exit=2` に続くのが ` heading=` でない確かめ方のケースを報告した行の数が、確かめ方の行の数と
#   ちょうど同じ。終了コードだけを照らす(見出しも標準エラーの行も照らさない)決められない側の確かめ方のケースを UNDECIDABLE に
#   載せずに足すと落ちる。見出しを照らす確かめ方のケースは、標準エラーの行も照らすものを含めて数えない(見出しと標準エラーの
#   行をどちらも照らすものは K2 が数える)。`exit=2` で始まる行の数と ` heading=` が続く行の数のどちらかを数えられなければ、
#   引かずに `数えられない` と照らす
#
# 表の外の V1〜V6 は、理由の行の前後に文字を付ける写しの包みを、写しの判定表を通さずに直に走らせて照らす。そう照らす理由は
# `cases-fixtures.sh` の `rewritten_stderr_summary_of` の doc が持つ。
# - V1・V2 は、包みと、同じ写しの移した先の検出器(`.github/wrapped/` の下の同じ名前)を `cases-fixtures.sh` の `framed_stderr_summary_of` で
#   照らし、`exit=2 framed=yes` になること(V1 は `red-commits.sh`、V2 は `check-red-commits.sh`)。V1・V2 が走らせるのは包みと
#   検出器を引数無しで呼ぶ経路(使い方を出す経路)だけで、その経路の標準エラーには理由の行も git の行も無い。V3〜V6 も包みを
#   引数無しで呼ぶので、引数のある経路だけ終了コードを変えた P の包みは V1〜V6 では見分けられず、写しの判定表を通す PS が終了コードの
#   違いとして見分ける。PS が見分けるのは終了コードだけで、引数のある経路だけ標準エラーを丸ごと捨てる P の包みは、理由の行の前後に
#   文字を付けたときと同じ判定(`_on_stderr=no`)に照らされるので、PS でも見分けられない
# - V3〜V6 は、包みを別のツリーへ写し、写す先のツリーの `.github/wrapped/` の下の同じ名前に偽の検出器を置いて
#   (`place_wrapper_over_fake_detector`)照らす。偽の検出器は、`check-red-commits: ` で始まる理由の行と、ほかの行
#   (`red-commits: ` で始まる理由の行・git の `fatal: ` の行)を交互に並べた `fake_detector_lines` を標準エラーへ出し、決まった
#   終了コードで終わる
# - V3(`red-commits.sh`)・V4(`check-red-commits.sh`)は、偽の検出器が 2 で終わるとき `framed_stderr_summary_of` で照らし、
#   `exit=2 framed=yes` になること。包みのファイル名から `.sh` を除いた頭で始まる理由の行も前後に文字を付けることを見分ける
# - V5・V6 は、`red-commits.sh` の包みを、偽の検出器が 1・127 で終わるとき、答えの名前 `passed_through` と書き換えるコマンド
#   `printf '%s\n'` を渡した `cases-fixtures.sh` の `rewritten_stderr_summary_of` で照らし、`exit=1 passed_through=yes`・
#   `exit=127 passed_through=yes` になること。終了コードが 2 でなければ標準エラーを素通しし、その終了コードで終わることを
#   見る(`printf '%s\n'` で素通しを照らせることは `rewritten_stderr_summary_of` の doc が持つ)
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# 写しの組み方が `理由を差し替える` / `理由の行の前後に文字を付ける` / `標準エラーをそのまま流す` /
# `決められないとき 1 で終わる` / `決められないとき 127 で終わる` の包みに共通の前半。
# 包んだスクリプト(拾い方か確かめ方)の標準出力はそのまま流し、標準エラーを `errors` に、終了コードを `status` に受け、
# 終了コードが 2 でなければ標準エラーをそのまま出してその終了コードで終わる。
wrapper_capture_lines=(
  'exec 3>&1'
  'errors="$(bash "$(dirname -- "${BASH_SOURCE[0]}")/../wrapped/$(basename -- "${BASH_SOURCE[0]}")" "$@" 2>&1 >&3 3>&-; status=$?; printf x; exit "$status")"'
  'status=$?'
  'errors="${errors%x}"'
  '[ "$status" -eq 2 ] || { printf '"'"'%s'"'"' "$errors" >&2; exit "$status"; }'
)

# 偽の検出器(V3〜V6)が標準エラーへ出す行。`check-red-commits: ` で始まる理由の行と、ほかの行を交互に並べる。
fake_detector_lines=(
  'check-red-commits: 拾い方が決められずに止まった'
  "red-commits: head の 'nowhere' をコミットへ解決できない"
  'check-red-commits: Red のコミットを確かめられない'
  "fatal: bad revision 'nowhere'"
)

# `<ツリー>` に、判定表と拾い方と確かめ方と、それらが読み込む lib を元と同じ相対パスで写し、組み方が決める形に壊す。写せない・
# 壊せなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`壊さない` / `理由を差し替える` / `理由の行の前後に文字を付ける` / `標準エラーをそのまま流す` /
#    `決められないとき 1 で終わる` / `決められないとき 127 で終わる`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2" dir
  for dir in .github/scripts .github/scripts/lib .claude/hooks/lib harness/githooks/lib; do
    place_script_copies "$repo_root/$dir" "$tree/$dir" || return 1
  done
  case "$kind" in
    壊さない) return 0 ;;
    理由を差し替える)
      printf '%s\n' "${wrapper_capture_lines[@]}" \
        'echo "$(basename -- "${BASH_SOURCE[0]}" .sh): 決められない" >&2' 'exit 2' |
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

# 写しの `red-commits.sh` と `check-red-commits.sh` を同じ名前のまま `.github/wrapped/` へ移し、`.github/wrapped/lib` に
# `.github/scripts/lib` の `*.sh` を写し、移す前のどちらの位置にも、標準入力から読んだ同じ中身の包みを置く。移せない・写せない・置けなければ 1 を返す。
#
# $1 写したツリー
place_detector_wrapper() {
  local scripts="$1/.github/scripts" wrapped="$1/.github/wrapped" name
  mkdir -p "$wrapped" || return 1
  for name in red-commits.sh check-red-commits.sh; do
    mv -- "$scripts/$name" "$wrapped/$name" || return 1
  done
  place_script_copies "$repo_root/.github/scripts/lib" "$wrapped/lib" || return 1
  place_program "$scripts/red-commits.sh" || return 1
  cp -- "$scripts/red-commits.sh" "$scripts/check-red-commits.sh"
}

# 包みを置いたツリーの `.github/scripts/<ファイル名>`(包み)を、写す先のツリーの同じパスへ写し、写す先のツリーの
# `.github/wrapped/<ファイル名>`(包みが走らせる位置)に、渡した行を標準エラーへ出して渡した終了コードで終わる偽の検出器を
# `cases-fixtures.sh` の `place_program_with_stderr_lines` で置く。写せない・置けなければ 1 を返す。
#
# $1   包みを置いたツリー
# $2   写す先のツリー
# $3   包みと偽の検出器のファイル名
# $4   偽の検出器の終了コード
# $5.. 偽の検出器が標準エラーへ出す行
place_wrapper_over_fake_detector() {
  local from="$1" to="$2" name="$3" status="$4"
  shift 4
  mkdir -p "$to/.github/scripts" || return 1
  cp -- "$from/.github/scripts/$name" "$to/.github/scripts/$name" || return 1
  place_program_with_stderr_lines "$to/.github/wrapped/$name" "$status" "$@"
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

intact_tree="$work/intact"
replaced_reason_tree="$work/replaced-reason"
framed_reason_tree="$work/framed-reason"
passed_through_tree="$work/passed-through"
exit_one_tree="$work/exit-one"
exit_127_tree="$work/exit-127"
run_in_parallel_per_tree output_of_copy \
  "$intact_tree" 壊さない \
  "$replaced_reason_tree" 理由を差し替える \
  "$framed_reason_tree" 理由の行の前後に文字を付ける \
  "$passed_through_tree" 標準エラーをそのまま流す \
  "$exit_one_tree" '決められないとき 1 で終わる' \
  "$exit_127_tree" '決められないとき 127 で終わる' || exit 1
intact_output="$(<"$intact_tree.out")"
replaced_reason_output="$(<"$replaced_reason_tree.out")"
framed_reason_output="$(<"$framed_reason_tree.out")"
passed_through_output="$(<"$passed_through_tree.out")"
exit_one_output="$(<"$exit_one_tree.out")"
exit_127_output="$(<"$exit_127_tree.out")"

pick_case_name='L[0-9]+ '
check_case_name='C[0-9]+ '
pick_rows=0
check_rows=0
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  [[ "$target" =~ ^$pick_case_name ]] && pick_rows=$((pick_rows + 1))
  [[ "$target" =~ ^$check_case_name ]] && check_rows=$((check_rows + 1))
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
7|C10 引数が 2 つでなければ使い方を出す
8|C16 引数が 3 つなら、標準エラーに使い方を出して、pre-push を走らせずに止まる
UNDECIDABLE
report_cases_ran UNDECIDABLE "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  report ok "$(verdict_of_case "$replaced_reason_output" "$target")" \
    "R$number 理由を差し替える写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$framed_reason_output" "$target")" \
    "F$number 理由の行の前後に文字を付ける写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$passed_through_output" "$target")" \
    "T$number 標準エラーをそのまま流す写しでも、「$target」は ok"
done <<'DECIDABLE'
1|L1 Co-Authored-By と同じ最後の段落に TDD: red を持つコミットを拾い、印の無いコミットは拾わない
2|C1 Red で落ち、先端で通れば通す
DECIDABLE
report_cases_ran DECIDABLE "$cases_before"

undecidable_table="$(loop_heredoc_of "$here/$(basename -- "${BASH_SOURCE[0]}")" UNDECIDABLE)"
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  passed_through_decision="$(reported_decision_of_case "$passed_through_output" "$target")"
  unreasoned_decision="${passed_through_decision//_on_stderr=yes/_on_stderr=no}"
  report "$unreasoned_decision" "$(reported_decision_of_case "$replaced_reason_output" "$target")" \
    "XS$number 理由を差し替える写しでは、「$target」は、標準エラーをそのまま流す写しでの判定の _on_stderr=yes を _on_stderr=no にしたものと照らされる"
  report "$unreasoned_decision" "$(reported_decision_of_case "$framed_reason_output" "$target")" \
    "PS$number 理由の行の前後に文字を付ける写しでは、「$target」は、標準エラーをそのまま流す写しでの判定の _on_stderr=yes を _on_stderr=no にしたものと照らされる"
  report "exit=1 ${passed_through_decision#exit=2 }" "$(reported_decision_of_case "$exit_one_output" "$target")" \
    "ES$number 決められないとき 1 で終わる写しでは、「$target」は、標準エラーをそのまま流す写しでの判定の exit=2 を exit=1 にしたものと照らされる"
  report "exit=127 ${passed_through_decision#exit=2 }" "$(reported_decision_of_case "$exit_127_output" "$target")" \
    "QS$number 決められないとき 127 で終わる写しでは、「$target」は、標準エラーをそのまま流す写しでの判定の exit=2 を exit=127 にしたものと照らされる"
done <<<"$undecidable_table"
report_cases_ran undecidable_table "$cases_before"

ok_exit2_lines="$(selected_line_count_of -E "^ok +exit=2( .*)? $pick_case_name" <<<"$intact_output")" ||
  ok_exit2_lines=数えられない
report "$pick_rows" "$ok_exit2_lines" \
  "K1 壊さない写しの出力では、ok exit=2 で始まる拾い方のケースの行がちょうど $pick_rows 行(UNDECIDABLE の拾い方の行の数)"

check_stderr_lines="$(selected_line_count_of -E "^ok +exit=2 .*_on_stderr=yes( .*)? $check_case_name" <<<"$intact_output")" ||
  check_stderr_lines=数えられない
report "$check_rows" "$check_stderr_lines" \
  "K2 壊さない写しの出力では、ok exit=2 で始まり <名前>_on_stderr=yes を持つ確かめ方のケースの行がちょうど $check_rows 行(UNDECIDABLE の確かめ方の行の数)"

check_exit2_lines="$(selected_line_count_of -E "^ok +exit=2( .*)? $check_case_name" <<<"$intact_output")" ||
  check_exit2_lines=数えられない
headed_check_exit2_lines="$(selected_line_count_of -E "^ok +exit=2 heading=.* $check_case_name" <<<"$intact_output")" ||
  headed_check_exit2_lines=数えられない
both_counted=no
[[ "$check_exit2_lines" =~ ^[0-9]+$ ]] && [[ "$headed_check_exit2_lines" =~ ^[0-9]+$ ]] && both_counted=yes
unheaded_check_exit2_lines=数えられない
[ "$both_counted" = "yes" ] && unheaded_check_exit2_lines=$((check_exit2_lines - headed_check_exit2_lines))
report "$check_rows" "$unheaded_check_exit2_lines" \
  "K3 壊さない写しの出力では、ok exit=2 で始まり heading= が続かない確かめ方のケースの行がちょうど $check_rows 行(UNDECIDABLE の確かめ方の行の数)"

report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/framed-reason/.github/scripts/red-commits.sh" "$work/framed-reason/.github/wrapped/red-commits.sh")" \
  "V1 理由の行の前後に文字を付ける写しの red-commits.sh の包みは、移した先の拾い方の標準エラーの各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"
report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/framed-reason/.github/scripts/check-red-commits.sh" "$work/framed-reason/.github/wrapped/check-red-commits.sh")" \
  "V2 理由の行の前後に文字を付ける写しの check-red-commits.sh の包みは、移した先の確かめ方の標準エラーの各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"

place_wrapper_over_fake_detector "$work/framed-reason" "$work/fake-pick-exit-2" red-commits.sh 2 "${fake_detector_lines[@]}" ||
  exit 1
place_wrapper_over_fake_detector "$work/framed-reason" "$work/fake-check-exit-2" check-red-commits.sh 2 "${fake_detector_lines[@]}" ||
  exit 1
place_wrapper_over_fake_detector "$work/framed-reason" "$work/fake-pick-exit-1" red-commits.sh 1 "${fake_detector_lines[@]}" ||
  exit 1
place_wrapper_over_fake_detector "$work/framed-reason" "$work/fake-pick-exit-127" red-commits.sh 127 "${fake_detector_lines[@]}" ||
  exit 1

report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/fake-pick-exit-2/.github/scripts/red-commits.sh" "$work/fake-pick-exit-2/.github/wrapped/red-commits.sh")" \
  "V3 理由の行の前後に文字を付ける写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、red-commits: で始まる行も含めて各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"
report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/fake-check-exit-2/.github/scripts/check-red-commits.sh" "$work/fake-check-exit-2/.github/wrapped/check-red-commits.sh")" \
  "V4 理由の行の前後に文字を付ける写しの check-red-commits.sh の包みは、偽の検出器が 2 で終わるとき、check-red-commits: で始まる行も含めて各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"
report 'exit=1 passed_through=yes' \
  "$(rewritten_stderr_summary_of passed_through "$work/fake-pick-exit-1/.github/scripts/red-commits.sh" "$work/fake-pick-exit-1/.github/wrapped/red-commits.sh" printf '%s\n')" \
  "V5 理由の行の前後に文字を付ける写しの red-commits.sh の包みは、偽の検出器が 1 で終わるとき、標準エラーをそのまま流して 1 で終わる"
report 'exit=127 passed_through=yes' \
  "$(rewritten_stderr_summary_of passed_through "$work/fake-pick-exit-127/.github/scripts/red-commits.sh" "$work/fake-pick-exit-127/.github/wrapped/red-commits.sh" printf '%s\n')" \
  "V6 理由の行の前後に文字を付ける写しの red-commits.sh の包みは、偽の検出器が 127 で終わるとき、標準エラーをそのまま流して 127 で終わる"

exit "$cases_failed"
