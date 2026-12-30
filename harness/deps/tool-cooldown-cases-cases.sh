#!/usr/bin/env bash
#
# 道具の cooldown の判定表(`tool-cooldown-cases.sh`)の判定表。検出器(`tool-cooldown.sh`)が経っているかを決められないときの
# 約束(exit 2 で、理由を標準エラーに出す)を崩した写しで、判定表の決められない側のケースが ok にならず、崩した形のとおりの判定で
# 落ちるかを確かめる。
#
# 使い方: bash harness/deps/tool-cooldown-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `harness/deps`・`harness/deps/lib`・`.claude/hooks/lib`・`harness/githooks/lib` の `*.sh`
# (`cases-fixtures.sh` の `place_script_dir_copies`)と `.cargo/config.toml` を元と同じ相対パスで写し、写しの
# `tool-cooldown-cases.sh` を走らせる。写しの組み方は 5 つで、`cases-fixtures.sh` の `run_in_parallel_per_tree` で同時に走らせる。
# - 壊さない: 写したまま
# - 検出器が無い: 写しの `tool-cooldown.sh` を消す(判定表が走らせる bash が 127 で終わる)
# - publish-age.sh が無い: 写しの `harness/deps/lib/publish-age.sh` を消す(検出器が別の理由を出して exit 2 で終わる)
# - 見出しを出さずに 1 で終わる: 写しの `tool-cooldown.sh` を `wrapped-tool-cooldown.sh` に改名し、`tool-cooldown.sh` の位置に、
#   同じディレクトリの `wrapped-tool-cooldown.sh` を受け取った引数のまま走らせ、終了コードが 2 なら 1、それ以外ならそのまま
#   返す包みを置く(`cases-fixtures.sh` の `place_renamed_wrapper`。決められないときの理由は標準エラーにそのまま出る)
# - 決められないとき理由を標準出力にも出す: 見出しを出さずに 1 で終わる写しと同じく改名した `wrapped-tool-cooldown.sh` を、
#   `tool-cooldown.sh` の位置に置いた包みが受け取った引数のまま走らせ、終了コードと標準エラーの中身は変えずに、終了コードが
#   2 のときだけ標準エラーに出た行を標準出力にも出す(包みの前半は `cases-fixtures.sh` の `stderr_capturing_head_lines_of`)
#
# 表 UNDECIDABLE(`番号|対象のケース名`)は、対象のケースごとに、写しの出力から `cases-fixtures.sh` の `verdict_of_case` で
# 読んだ判定を 5 つ照らす。H は見出しを出さずに 1 で終わる写し、M は検出器が無い写し、L は publish-age.sh が無い写し、
# S は決められないとき理由を標準出力にも出す写しで、どれも `ok` にならない(`NG`)こと。U は壊さない写しで `ok` になること。
# 表 DECIDABLE(`番号|対象のケース名`)は、決められる側の対象のケースが、見出しを出さずに 1 で終わる写し(C)でも、決められない
# とき理由を標準出力にも出す写し(D)でも `ok` になること。写しのほかのケースと写しの終了コードは見ない。
# H・M・L・S が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、UNDECIDABLE の行を
# `cases-fixtures.sh` の `loop_heredoc_of` で読み直して回す HS・MS・LS・SS で、対象のケースごとに、写しの出力から
# `cases-fixtures.sh` の `reported_decision_of_case` で読んだ照らした判定(`NG` の行の `got=` の値)が、HS(見出しを出さずに 1 で
# 終わる写し)・SS(決められないとき理由を標準出力にも出す写し)では `broken`、MS(検出器が無い写し)では `broken(理由が無い)`、
# LS(publish-age.sh が無い写し)では `unavailable(理由が無い)` になること。HS・SS は、`NG` の次の行が出す写しの `tool-cooldown.sh` の終了
# コードが HS では 1、SS では 2 であることもあわせて照らす(`reported_decision_of_case_exiting`)。HS・MS・LS・SS の期待は組み方ごとの定数で書く。
# 壊さない写しでは、UNDECIDABLE の対象のケースはどれも `unavailable` と照らされる(K1 が数える)。
# HS と SS はどちらも `broken` を期待するが、終了コードが違うので、読む写しの出力を取り違えると落ちる。H・M・L・S どうし
# (どれも `ok` にならないことだけを見る)・C と D(どちらも `ok`)は、読む写しの出力の取り違えを見分けない。
#
# 壊さない写しが表 `labels_skippable_in_intact_copy` のケース(UNDECIDABLE の 11。前提を確かめて飛ばしうるもの)を飛ばした(その
# ケースの飛ばしの行を出した。`cases-fixtures.sh` の `is_skipped_case_in_output`)ときは、そのケースを対象にする H・M・L・S・U・
# HS・MS・LS・SS の行を走らせず、飛ばしたことを `cases-fixtures.sh` の `report_skipped_cases` で出す。
#
# 表の外のうち K1 は、壊さない写しの出力のうち、`ok broken` で始まる行が 0 行で、`ok unavailable` で始まる行が
# UNDECIDABLE の行の数(11 を飛ばしたときはそれを除いた数)とちょうど同じであることを照らす。決められない側のケースを、終了コードと標準出力だけで判定を
# 決める `decide` の経路で足すと、`ok broken` の行が出て気づける。
#
# 表の外の V1〜V8 は、H・S の写しの包みを別のツリーへ写して `harness/deps/wrapped-tool-cooldown.sh` に偽の検出器を置き
# (`cases-fixtures.sh` の `place_wrapper_copy_over_fake_detector`)、直に走らせて `cases-fixtures.sh` の
# `stream_lines_summary_of` で照らす(照らす理由と見分けない壊し方は `stream_lines_summary_of` の doc)。
# - V1・V2 は、H の包みが、偽の検出器が 2 で終わるとき標準エラーをそのまま流して 1 で終わること(`exit=1 same=yes`)、3 で終わるとき
#   標準エラーをそのまま流して 3 で終わること(`exit=3 same=yes`)。V7・V8 は、同じ包みがそれぞれのとき標準出力へ何も出さないこと
#   (`exit=1 same=yes`・`exit=3 same=yes`)
# - V3・V4 は、S の包みが、偽の検出器が 2 で終わるとき、標準エラーをそのまま流し(V3)、標準エラーの行を末尾の空行まで標準出力にも
#   出して(V4)、2 で終わること(どちらも `exit=2 same=yes`)
# - V5・V6 は、S の包みが、偽の検出器が 1 で終わるとき、標準出力へ何も出さず(V5)、標準エラーをそのまま流して(V6)、1 で終わること
#   (どちらも `exit=1 same=yes`)
# 行を渡さない V5・V7・V8 で偽の検出器を 127 で終わらせないのは、偽の検出器が置かれずに包みが 127 で終わったときと見分けられなく
# なるため
#
# 表 WRAPPERS_WITH_ARGUMENTS(`番号|写しのディレクトリ|偽の検出器の終了コード|包みの終了コード|標準エラーの行を標準出力にも出すか|写しの
# 組み方`)の VA は、H・S の写しの包みを、`cases-fixtures.sh` の `wrapper_with_arguments_summary_of` で引数付きで走らせて照らす
# (仕組みと、そこで見分けない壊し方はその doc)。偽の検出器は `argued_fake_lines` を標準エラーへ出し、2 か 4 で終わる。標準エラーの
# 期待はどの行でも `argued_fake_lines` のままで、標準出力の期待で引数の行の後に `argued_fake_lines` が続くのは、S の偽の検出器が
# 2 で終わるときだけ。
#
# 引数付きのケースをすべて走らせた後に、表 `copies_without_wrapper` を渡した `cases-fixtures.sh` の `report_argued_wrapper_cases` で
# 照らす(何を照らすかと表の書式はその doc)。
#
# 表の外の RE1〜RE6 は、HS・SS が使う `reported_decision_of_case_exiting` を、写しの判定表を通さずに手で作った出力で照らす。次の行の
# 終了コードが渡したものと同じなら判定だけを(RE1。判定が `broken` でなくても、その判定を出す RE4)、渡したものを頭と末尾に含む別の
# 数(RE2)・次の行が無い(RE3。前のケースの行の次には渡した終了コードの行がある)・渡したものの後ろに `; ` と別の字が続く行(RE5)・
# 字下げだけの行(RE6。その次には渡した終了コードの行がある)なら、判定の後ろに食い違いを付けて出すこと。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# `<ツリー>` に、判定表と検出器と、それらが読み込む lib と `.cargo/config.toml` を元と同じ相対パスで写し、組み方が決める
# 形に壊す。写せない・壊せなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`壊さない` / `検出器が無い` / `publish-age.sh が無い` / `見出しを出さずに 1 で終わる` /
#    `決められないとき理由を標準出力にも出す`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2"
  place_script_dir_copies "$repo_root" "$tree" harness/deps harness/deps/lib .claude/hooks/lib harness/githooks/lib || return 1
  place_cargo_config "$tree" <"$repo_root/.cargo/config.toml" || return 1
  case "$kind" in
    壊さない) return 0 ;;
    検出器が無い) rm -- "$tree/harness/deps/tool-cooldown.sh" ;;
    'publish-age.sh が無い') rm -- "$tree/harness/deps/lib/publish-age.sh" ;;
    '見出しを出さずに 1 で終わる')
      printf '%s\n' 'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-tool-cooldown.sh" "$@"' 'status=$?' \
        '[ "$status" -eq 2 ] && exit 1' 'exit "$status"' | place_renamed_wrapper "$tree" harness/deps/tool-cooldown.sh
      ;;
    決められないとき理由を標準出力にも出す)
      printf '%s\n' "$(stderr_capturing_head_lines_of wrapped-tool-cooldown.sh)" 'printf '"'"'%s'"'"' "$errors" >&2' \
        '[ "$status" -eq 2 ] && printf '"'"'%s'"'"' "$errors"' 'exit "$status"' |
        place_renamed_wrapper "$tree" harness/deps/tool-cooldown.sh
      ;;
    *) return 1 ;;
  esac
}

# 偽の検出器(V1〜V8)が標準エラーへ出す行。理由の行と curl の行を並べ、末尾を空行にする。
fake_detector_lines=(
  'tool-cooldown: cargo-mutants 9.9.9 が index に無い'
  "curl: (37) Couldn't open file /index/ca/rg/cargo-mutants"
  ''
)

# 偽の検出器(VA)が標準エラーへ出す行と、それを 1 行ずつ改行で終えて並べたもの。
argued_fake_lines=("$printf_format_line" "${fake_detector_lines[@]}")
printf -v argued_fake_text '%s\n' "${argued_fake_lines[@]}"

# 組み方を決めた写しを置き(`place_copy`)、写しの `tool-cooldown-cases.sh` を走らせて標準出力を返す(標準エラーは捨てる)。
# 写しを置けなければ何も出さない。
#
# $1 写す先のツリー
# $2 写しの組み方(`place_copy` の $2)
output_of_copy() {
  place_copy "$1" "$2" || return 0
  bash "$1/harness/deps/tool-cooldown-cases.sh" 2>/dev/null
}

intact_tree="$work/intact"
no_detector_tree="$work/no-detector"
no_publish_age_tree="$work/no-publish-age"
no_heading_tree="$work/no-heading"
stdout_reason_tree="$work/stdout-reason"
run_in_parallel_per_tree output_of_copy \
  "$intact_tree" 壊さない \
  "$no_detector_tree" 検出器が無い \
  "$no_publish_age_tree" 'publish-age.sh が無い' \
  "$no_heading_tree" '見出しを出さずに 1 で終わる' \
  "$stdout_reason_tree" 決められないとき理由を標準出力にも出す || exit 1
intact_output="$(<"$intact_tree.out")"
no_detector_output="$(<"$no_detector_tree.out")"
no_publish_age_output="$(<"$no_publish_age_tree.out")"
no_heading_output="$(<"$no_heading_tree.out")"
stdout_reason_output="$(<"$stdout_reason_tree.out")"

# 壊さない写しの判定表が前提を確かめて飛ばしうるケース。1 行 1 つのケース名。
labels_skippable_in_intact_copy="$(cat <<'labels_skippable_in_intact_copy'
BASHOPTS で nocasematch を受け継いで呼んでも、大文字の 3 DAYS を日数として読まず exit 2（4 日前の版を通さない）
labels_skippable_in_intact_copy
)"

# 写しの判定表の出力から、対象のケースの照らした判定を `cases-fixtures.sh` の `reported_decision_of_case` で読んで出す。ケースを
# 報告した行に続く詳細の行を `cases-fixtures.sh` の `detail_lines_of_case` で読み、その最初の行が、渡した終了コードを出す行
# (`cases-allowlist.sh` の `run_unavailable_case` が食い違ったときに出す `終了コード: <n>`)と同じでなければ、判定の後ろに
# `(次の行が終了コード: <渡した終了コード> でない)` を付ける。
#
# $1 次の行にあるはずの終了コード
# $2 写しの判定表の出力
# $3 対象のケース名
reported_decision_of_case_exiting() {
  local expected_status="$1" output="$2" target="$3" decision detail_lines
  decision="$(reported_decision_of_case "$output" "$target")"
  detail_lines="$(detail_lines_of_case "$output" "$target")"
  [ "${detail_lines%%$'\n'*}" = "終了コード: $expected_status" ] || decision+="(次の行が終了コード: $expected_status でない)"
  printf '%s\n' "$decision"
}

undecidable_rows=0
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  if is_skipped_case_in_output "$intact_output" "$labels_skippable_in_intact_copy" "$target"; then
    report_skipped_cases '壊さない写しの判定表がこのケースを飛ばした' \
      "H$number 決められないとき見出しを出さずに 1 で終わる写しでは、「$target」は ok にならない" \
      "M$number 検出器が無く 127 で終わる写しでは、「$target」は ok にならない" \
      "L$number publish-age.sh が無く別の理由を出して exit 2 で終わる写しでは、「$target」は ok にならない" \
      "S$number 決められないとき理由を標準出力にも出す写しでは、「$target」は ok にならない" \
      "U$number 壊さない写しでは、「$target」は ok"
    continue
  fi
  undecidable_rows=$((undecidable_rows + 1))
  report NG "$(verdict_of_case "$no_heading_output" "$target")" \
    "H$number 決められないとき見出しを出さずに 1 で終わる写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$no_detector_output" "$target")" \
    "M$number 検出器が無く 127 で終わる写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$no_publish_age_output" "$target")" \
    "L$number publish-age.sh が無く別の理由を出して exit 2 で終わる写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$stdout_reason_output" "$target")" \
    "S$number 決められないとき理由を標準出力にも出す写しでは、「$target」は ok にならない"
  report ok "$(verdict_of_case "$intact_output" "$target")" \
    "U$number 壊さない写しでは、「$target」は ok"
done <<'UNDECIDABLE'
1|index に無い版は exit 2（通さない）
2|pubtime を持たない版は exit 2（通さない）
3|pubtime が日時として読めない版は exit 2（通さない）
4|設定に global-min-publish-age が無ければ exit 2（通さない）
5|global-min-publish-age が [registry] に無く別のテーブルにだけあれば exit 2（通さない）
6|日数でない書き方（2 weeks）は exit 2（通さない）
7|設定ファイルが無ければ exit 2（通さない）
8|index にその crate のファイルが無ければ exit 2（通さない）
9|版を渡さなければ exit 2（通さない）
10|パイプの容量を超える版の一覧の最後の行が JSON でなければ、その前に期間が経った版があっても exit 2（通さない）
11|BASHOPTS で nocasematch を受け継いで呼んでも、大文字の 3 DAYS を日数として読まず exit 2（4 日前の版を通さない）
UNDECIDABLE
report_cases_ran UNDECIDABLE "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  report ok "$(verdict_of_case "$no_heading_output" "$target")" \
    "C$number 決められないとき見出しを出さずに 1 で終わる写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$stdout_reason_output" "$target")" \
    "D$number 決められないとき理由を標準出力にも出す写しでも、「$target」は ok"
done <<'DECIDABLE'
1|公開から期間が経った版は通す
2|公開から期間が経っていない版は落とす
DECIDABLE
report_cases_ran DECIDABLE "$cases_before"

undecidable_table="$(loop_heredoc_of "$here/$(basename -- "${BASH_SOURCE[0]}")" UNDECIDABLE)"
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  if is_skipped_case_in_output "$intact_output" "$labels_skippable_in_intact_copy" "$target"; then
    report_skipped_cases '壊さない写しの判定表がこのケースを飛ばした' \
      "HS$number 決められないとき見出しを出さずに 1 で終わる写しでは、「$target」は broken と照らされる" \
      "MS$number 検出器が無く 127 で終わる写しでは、「$target」は理由の行が無い broken(理由が無い)と照らされる" \
      "LS$number publish-age.sh が無く別の理由を出して exit 2 で終わる写しでは、「$target」は理由の行が無い unavailable(理由が無い)と照らされる" \
      "SS$number 決められないとき理由を標準出力にも出す写しでは、「$target」は broken と照らされる"
    continue
  fi
  report broken "$(reported_decision_of_case_exiting 1 "$no_heading_output" "$target")" \
    "HS$number 決められないとき見出しを出さずに 1 で終わる写しでは、「$target」は broken と照らされる"
  report 'broken(理由が無い)' "$(reported_decision_of_case "$no_detector_output" "$target")" \
    "MS$number 検出器が無く 127 で終わる写しでは、「$target」は理由の行が無い broken(理由が無い)と照らされる"
  report 'unavailable(理由が無い)' "$(reported_decision_of_case "$no_publish_age_output" "$target")" \
    "LS$number publish-age.sh が無く別の理由を出して exit 2 で終わる写しでは、「$target」は理由の行が無い unavailable(理由が無い)と照らされる"
  report broken "$(reported_decision_of_case_exiting 2 "$stdout_reason_output" "$target")" \
    "SS$number 決められないとき理由を標準出力にも出す写しでは、「$target」は broken と照らされる"
done <<<"$undecidable_table"
report_cases_ran undecidable_table "$cases_before"

ok_broken_lines="$(selected_line_count_of -E '^ok +broken ' <<<"$intact_output")" || ok_broken_lines=数えられない
ok_unavailable_lines="$(selected_line_count_of -E '^ok +unavailable ' <<<"$intact_output")" || ok_unavailable_lines=数えられない
report "0 $undecidable_rows" "$ok_broken_lines $ok_unavailable_lines" \
  "K1 壊さない写しの出力では、ok broken で始まる行が 0 行で、ok unavailable で始まる行がちょうど $undecidable_rows 行(UNDECIDABLE の行のうち飛ばさなかったものの数)"

place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$no_heading_tree" "$work/fake-under-no-heading-exit-2" harness/deps/tool-cooldown.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$no_heading_tree" "$work/fake-under-no-heading-exit-3" harness/deps/tool-cooldown.sh 3 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$stdout_reason_tree" "$work/fake-under-stdout-reason-exit-2" harness/deps/tool-cooldown.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$stdout_reason_tree" "$work/fake-under-stdout-reason-exit-1" harness/deps/tool-cooldown.sh 1 \
  "${fake_detector_lines[@]}" || exit 1

report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-under-no-heading-exit-2/harness/deps/tool-cooldown.sh" "${fake_detector_lines[@]}")" \
  "V1 見出しを出さずに 1 で終わる写しの包みは、偽の検出器が 2 で終わるとき、標準エラーをそのまま流して 1 で終わる"
report 'exit=3 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-under-no-heading-exit-3/harness/deps/tool-cooldown.sh" "${fake_detector_lines[@]}")" \
  "V2 見出しを出さずに 1 で終わる写しの包みは、偽の検出器が 3 で終わるとき、標準エラーをそのまま流して 3 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-under-stdout-reason-exit-2/harness/deps/tool-cooldown.sh" "${fake_detector_lines[@]}")" \
  "V3 決められないとき理由を標準出力にも出す写しの包みは、偽の検出器が 2 で終わるとき、標準エラーをそのまま流して 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-stdout-reason-exit-2/harness/deps/tool-cooldown.sh" "${fake_detector_lines[@]}")" \
  "V4 決められないとき理由を標準出力にも出す写しの包みは、偽の検出器が 2 で終わるとき、標準エラーの行を末尾の空行まで標準出力にも出して 2 で終わる"
report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-stdout-reason-exit-1/harness/deps/tool-cooldown.sh")" \
  "V5 決められないとき理由を標準出力にも出す写しの包みは、偽の検出器が 1 で終わるとき、標準出力へ何も出さずに 1 で終わる"
report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-under-stdout-reason-exit-1/harness/deps/tool-cooldown.sh" "${fake_detector_lines[@]}")" \
  "V6 決められないとき理由を標準出力にも出す写しの包みは、偽の検出器が 1 で終わるとき、標準エラーをそのまま流して 1 で終わる"
report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-no-heading-exit-2/harness/deps/tool-cooldown.sh")" \
  "V7 見出しを出さずに 1 で終わる写しの包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 1 で終わる"
report 'exit=3 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-no-heading-exit-3/harness/deps/tool-cooldown.sh")" \
  "V8 見出しを出さずに 1 で終わる写しの包みは、偽の検出器が 3 で終わるとき、標準出力へ何も出さずに 3 で終わる"

cases_before=$cases_reported
while IFS='|' read -r number copy fake_status expected_status stdout_change kind; do
  [ -n "$kind" ] || continue
  case "$stdout_change" in
    出さず) following_stdout="" ;;
    出し) following_stdout="$argued_fake_text" ;;
    *) following_stdout="「$stdout_change」の期待が無い"$'\n' ;;
  esac
  report "標準出力 exit=$expected_status same=yes・標準エラー exit=$expected_status same=yes" \
    "$(wrapper_with_arguments_summary_of renamed_wrap_target_of "$work/$copy" "$work/argued-$copy-exit-$fake_status" harness/deps/tool-cooldown.sh "$fake_status" \
      "$following_stdout" "$argued_fake_text" "${argued_fake_lines[@]}")" \
    "VA$number ${kind}写しの包みは、引数があり偽の検出器が $fake_status で終わるとき、引数と偽の検出器の標準出力をそのまま渡し、標準出力に標準エラーの行を$stdout_change、標準エラーをそのまま流し、$expected_status で終わる"
done <<'WRAPPERS_WITH_ARGUMENTS'
1|no-heading|2|1|出さず|見出しを出さずに 1 で終わる
2|no-heading|4|4|出さず|見出しを出さずに 1 で終わる
3|stdout-reason|2|2|出し|決められないとき理由を標準出力にも出す
4|stdout-reason|4|4|出さず|決められないとき理由を標準出力にも出す
WRAPPERS_WITH_ARGUMENTS
report_cases_ran WRAPPERS_WITH_ARGUMENTS "$cases_before"

broken_report_line='NG   expected=unavailable got=broken  対象のケース'
report broken "$(reported_decision_of_case_exiting 1 "$broken_report_line"$'\n       終了コード: 1' 対象のケース)" \
  "RE1 reported_decision_of_case_exiting は、次の行が渡した終了コードの行なら、判定だけを出す"
report 'broken(次の行が終了コード: 1 でない)' \
  "$(reported_decision_of_case_exiting 1 "$broken_report_line"$'\n       終了コード: 11' 対象のケース)" \
  "RE2 reported_decision_of_case_exiting は、次の行の終了コードが渡したものを頭と末尾に含む別の数なら、判定の後ろに食い違いを付けて出す"
report 'broken(次の行が終了コード: 1 でない)' \
  "$(reported_decision_of_case_exiting 1 $'NG   expected=unavailable got=broken  前のケース\n       終了コード: 1\n'"$broken_report_line" 対象のケース)" \
  "RE3 reported_decision_of_case_exiting は、対象のケースの行の次の行が無ければ、前のケースの行の次に渡した終了コードの行があっても、判定の後ろに食い違いを付けて出す"
report 'unavailable(理由が無い)' \
  "$(reported_decision_of_case_exiting 2 $'NG   expected=unavailable got=unavailable(理由が無い)  対象のケース\n       終了コード: 2' 対象のケース)" \
  "RE4 reported_decision_of_case_exiting は、照らした判定が broken でなければ、その判定をそのまま出す"
report 'broken(次の行が終了コード: 1 でない)' \
  "$(reported_decision_of_case_exiting 1 "$broken_report_line"$'\n       終了コード: 1; extra' 対象のケース)" \
  "RE5 reported_decision_of_case_exiting は、次の行が渡した終了コードの後ろに ; と別の字が続く行なら、判定の後ろに食い違いを付けて出す"
report 'broken(次の行が終了コード: 1 でない)' \
  "$(reported_decision_of_case_exiting 1 "$broken_report_line"$'\n       \n       終了コード: 1' 対象のケース)" \
  "RE6 reported_decision_of_case_exiting は、次の行が字下げだけの行なら、その後ろに渡した終了コードの行があっても、判定の後ろに食い違いを付けて出す"

# 包みを置かない写しと、置かない理由(1 行 `<写しのディレクトリの名前>|<理由>`)。
copies_without_wrapper="$(cat <<'copies_without_wrapper'
intact|写したまま走らせる
no-detector|検出器を消すだけで、包む相手が無い
no-publish-age|検出器が読む publish-age.sh を消すだけで、検出器を包まない
copies_without_wrapper
)"
report_argued_wrapper_cases "$work" "$copies_without_wrapper" || exit 1

exit "$cases_failed"
