#!/usr/bin/env bash
#
# lock の公開からの期間の判定表(`lock-publish-age-cases.sh`)の判定表。検出器(`lock-publish-age.sh`)が経っていたかを
# 決められないときの約束(exit 2 で、ケースごとの理由の行を標準エラーに出す)を崩した写しで、判定表の決められない側の
# ケースが ok にならないかを確かめる。
#
# 使い方: bash .github/scripts/lock-publish-age-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `.github/scripts`・`.github/scripts/lib`・`harness/deps/lib`・`.claude/hooks/lib`・`harness/githooks/lib` の
# `*.sh`(`cases-fixtures.sh` の `place_script_copies`)と `.cargo/config.toml`・`.github/workflows/lock-publish-age.yml` を元と
# 同じ相対パスで写し、写しの `lock-publish-age-cases.sh` を走らせる。写しの組み方は 6 つ。
# - 壊さない: 写したまま
# - 理由を差し替える: 写しの `lock-publish-age.sh` を同じ名前のまま `.github/wrapped/lock-publish-age.sh` へ移し
#   (`.github/wrapped/lib` にも `.github/scripts/lib` の `*.sh` を写す)、`lock-publish-age.sh` の位置に、
#   `.github/wrapped/lock-publish-age.sh` を受け取った引数のまま走らせる包みを置く。包みは標準出力と終了コードを
#   変えず、終了コードが 2 のときだけ標準エラーを `lock-publish-age: 決められない` の 1 行に差し替える
# - 自分の理由の行だけを落とす: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と終了コードを変えず、
#   終了コードが 2 のときだけ標準エラーから `lock-publish-age: ` で始まる行を落とす(curl・bash が出した行は残る)
# - 理由の行の前後に文字を付ける: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と終了コードを変えず、
#   終了コードが 2 のときだけ標準エラーの各行を、前に `! ` を付けた行と後ろに ` !` を付けた行の 2 行にする(どちらの行も
#   全体は理由の行と一致しないが、行頭だけ・行末だけで照らせば片方が当たる)
# - 標準エラーをそのまま流す: 理由を差し替える写しと同じ形で包みを置く。包みは標準出力・標準エラー・終了コードを変えない
# - 検出器が無い: 写しの `lock-publish-age.sh` を消す(判定表が走らせる bash が 127 で終わる)
#
# 移した先のファイル名を `lock-publish-age.sh` のまま保つのは、`lib/commit-range.sh` が出す理由の行の頭がファイル名から
# 作られるため(`lib/commit-range.sh` の冒頭)。移した先を `.github/scripts` と同じ深さの `.github/wrapped` にするのは、
# 検出器が自分のディレクトリから `../../` で `harness/deps/lib/publish-age.sh` と `.cargo/config.toml` を読むため。
# `.github/wrapped/lib` に写すのは、移した先の検出器が隣の `lib/` を読み込むため。
#
# 表 UNDECIDABLE(`番号|対象のケース名`)は、対象のケースごとに、写しの出力から `cases-fixtures.sh` の `verdict_of_case` で
# 読んだ判定を 5 つ照らす。X は理由を差し替える写し、P は理由の行の前後に文字を付ける写し、M は検出器が無い写しで、
# どれも `ok` にならない(`NG`)こと。U は壊さない写しで、I は標準エラーをそのまま流す写しで `ok` になること。P の前提の
# 対照は I と表の外の V1 の組で、I は包むだけでは理由の行の綴りが変わらないことを、V1 は P の包みが理由の行の前後に文字を
# 付けていることを確かめる(2 つで、P が落ちるのは前後の文字のためであることになる)。
# 表 NOISY(`番号|対象のケース名`)は、標準エラーに自分の理由の行のほかに curl・bash の行も出るケースが、自分の理由の行だけを
# 落とす写しで `ok` にならないこと(N)。N の包みが使い方の経路の行をそのまま流し 2 で終わることは、表の外の V2 が見る。
# 表 DECIDABLE(`番号|対象のケース名`)は、決められる側の対象のケースが、理由を差し替える写し(C)でも、自分の理由の行だけを
# 落とす写し(D)でも、理由の行の前後に文字を付ける写し(F)でも、標準エラーをそのまま流す写し(T)でも `ok` になること
# (写しが走り、包みが決められる側を壊していないことの対照)。写しのほかのケースと写しの判定表の終了コードは見ない。
#
# 壊さない写しが G18 を飛ばした(G18 の飛ばしの行を出した)ときは、G18 を対象にする X・P・M・U・I・N の行を走らせず、飛ばしたことを
# `cases-fixtures.sh` の `report_skipped_cases` で出す。
#
# 表の外のうち K1 は、壊さない写しの出力のうち `ok broken` で始まる行の数が、UNDECIDABLE の行の数(G18 を飛ばしたときは
# それを除いた数)とちょうど同じであることを照らす。決められない側のケースを UNDECIDABLE に載せずに足すと落ちる。
#
# 表の外の V1・V2 は、写しの包み(`.github/scripts/lock-publish-age.sh`)と、同じ写しの移した先の検出器
# (`.github/wrapped/lock-publish-age.sh`)を照らす。V1 は理由の行の前後に文字を付ける写しを `cases-fixtures.sh` の
# `framed_stderr_summary_of` で照らして `exit=2 framed=yes` になること、V2 は自分の理由の行だけを落とす写しを
# `cases-fixtures.sh` の `rewritten_stderr_summary_of`(書き換えるコマンドは `line_unless_starting_with` で、頭は
# `lock-publish-age: `)で照らして `exit=2 dropped=yes` になること。V が走らせるのは包みと検出器を引数無しで呼ぶ経路(使い方を
# 出す経路)だけで、引数を渡す経路の包みは照らさない。その経路の標準エラー(3 行)には自分の理由の行も curl・bash の行も無いので、
# V2 は、自分の理由の行を落とし損ねること・curl・bash の行まで落とすことを見分けられない。自分の理由の行を落とさずにそのまま流す
# ことは N 自身が見る(包みを標準エラーをそのまま流すものにすると、N は `ok` になって落ちる)が、自分の理由の行の頭だけを外して
# 行を残す包みは、N も V2 も見分けない。包みを写しの判定表を通さずに照らす理由は
# `rewritten_stderr_summary_of` の doc が持つ。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'rm -rf "${work:?}"' EXIT

# 写しの組み方が `理由を差し替える` / `自分の理由の行だけを落とす` / `理由の行の前後に文字を付ける` /
# `標準エラーをそのまま流す` の包みに共通の前半。
# 包んだ検出器の標準出力はそのまま流し、標準エラーを `errors` に、終了コードを `status` に受け、終了コードが 2 でなければ
# 標準エラーをそのまま出してその終了コードで終わる。
wrapper_capture_lines=(
  'exec 3>&1'
  'errors="$(bash "$(dirname -- "${BASH_SOURCE[0]}")/../wrapped/lock-publish-age.sh" "$@" 2>&1 >&3 3>&-; status=$?; printf x; exit "$status")"'
  'status=$?'
  'errors="${errors%x}"'
  '[ "$status" -eq 2 ] || { printf '"'"'%s'"'"' "$errors" >&2; exit "$status"; }'
)

# `<ツリー>` に、判定表と検出器と、それらが読み込む lib と `.cargo/config.toml`・ワークフローを元と同じ相対パスで写し、
# 組み方が決める形に壊す。写せない・壊せなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`壊さない` / `理由を差し替える` / `自分の理由の行だけを落とす` / `理由の行の前後に文字を付ける` /
#    `標準エラーをそのまま流す` / `検出器が無い`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2" dir
  for dir in .github/scripts .github/scripts/lib harness/deps/lib .claude/hooks/lib harness/githooks/lib; do
    place_script_copies "$repo_root/$dir" "$tree/$dir" || return 1
  done
  place_cargo_config "$tree" <"$repo_root/.cargo/config.toml" || return 1
  place_file_under "$tree" .github/workflows/lock-publish-age.yml <"$repo_root/.github/workflows/lock-publish-age.yml" ||
    return 1
  case "$kind" in
    壊さない) return 0 ;;
    検出器が無い) rm -- "$tree/.github/scripts/lock-publish-age.sh" ;;
    理由を差し替える)
      printf '%s\n' "${wrapper_capture_lines[@]}" "echo 'lock-publish-age: 決められない' >&2" 'exit 2' |
        place_detector_wrapper "$tree"
      ;;
    自分の理由の行だけを落とす)
      printf '%s\n' "${wrapper_capture_lines[@]}" \
        'printf '"'"'%s'"'"' "$errors" | grep -v -- '"'"'^lock-publish-age: '"'"' >&2' 'exit 2' |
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
    *) return 1 ;;
  esac
}

# 写しの `lock-publish-age.sh` を同じ名前のまま `.github/wrapped/lock-publish-age.sh` へ移し、`.github/wrapped/lib` に
# `.github/scripts/lib` の `*.sh` を写し、`lock-publish-age.sh` の位置に、標準入力から読んだ中身の包みを置く。移せない・
# 写せない・置けなければ 1 を返す。
#
# $1 写したツリー
place_detector_wrapper() {
  local scripts="$1/.github/scripts" wrapped="$1/.github/wrapped"
  mkdir -p "$wrapped" || return 1
  mv -- "$scripts/lock-publish-age.sh" "$wrapped/lock-publish-age.sh" || return 1
  place_script_copies "$repo_root/.github/scripts/lib" "$wrapped/lib" || return 1
  place_program "$scripts/lock-publish-age.sh"
}

# 組み方を決めた写しを置き(`place_copy`)、写しの `lock-publish-age-cases.sh` を走らせて標準出力を返す(標準エラーは捨てる)。
# 写しを置けなければ何も出さない。
#
# $1 写す先のツリー
# $2 写しの組み方(`place_copy` の $2)
output_of_copy() {
  place_copy "$1" "$2" || return 0
  bash "$1/.github/scripts/lock-publish-age-cases.sh" 2>/dev/null
}

intact_output="$(output_of_copy "$work/intact" 壊さない)"
replaced_reason_output="$(output_of_copy "$work/replaced-reason" 理由を差し替える)"
dropped_reason_output="$(output_of_copy "$work/dropped-reason" 自分の理由の行だけを落とす)"
framed_reason_output="$(output_of_copy "$work/framed-reason" 理由の行の前後に文字を付ける)"
passed_through_output="$(output_of_copy "$work/passed-through" 標準エラーをそのまま流す)"
no_detector_output="$(output_of_copy "$work/no-detector" 検出器が無い)"

overflow_label='G18 G17 のリポジトリを一時ファイルを書けなくして走らせると、足した版 0 件として通さず、確かめる版の一覧を 1 行も読めないことを出して決められないとする'
overflow_skip_line_start="$(spelled_out "@skip@ $overflow_label(")"
overflow_skipped=no
[[ $'\n'"$intact_output" == *$'\n'"$overflow_skip_line_start"* ]] && overflow_skipped=yes
overflow_skip_reason='壊さない写しの判定表が G18 を飛ばした'

# 対象のケースが、壊さない写しの判定表が飛ばした G18 なら 0 を、そうでなければ 1 を返す。
#
# $1 対象のケース名
is_skipped_overflow_case() {
  [ "$overflow_skipped" = yes ] || return 1
  [ "$1" = "$overflow_label" ]
}

undecidable_rows=0
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  if is_skipped_overflow_case "$target"; then
    report_skipped_cases "$overflow_skip_reason" \
      "X$number 理由を差し替える写しでは、「$target」は ok にならない" \
      "P$number 理由の行の前後に文字を付ける写しでは、「$target」は ok にならない" \
      "M$number 検出器が無く 127 で終わる写しでは、「$target」は ok にならない" \
      "U$number 壊さない写しでは、「$target」は ok" \
      "I$number 標準エラーをそのまま流す写しでも、「$target」は ok"
    continue
  fi
  undecidable_rows=$((undecidable_rows + 1))
  report NG "$(verdict_of_case "$replaced_reason_output" "$target")" \
    "X$number 理由を差し替える写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$framed_reason_output" "$target")" \
    "P$number 理由の行の前後に文字を付ける写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$no_detector_output" "$target")" \
    "M$number 検出器が無く 127 で終わる写しでは、「$target」は ok にならない"
  report ok "$(verdict_of_case "$intact_output" "$target")" \
    "U$number 壊さない写しでは、「$target」は ok"
  report ok "$(verdict_of_case "$passed_through_output" "$target")" \
    "I$number 標準エラーをそのまま流す写しでも、「$target」は ok"
done <<'UNDECIDABLE'
1|R11 R10 と同じ読めない index で lock を変えれば exit 2(R10 の対照)
2|R14 crates.io 以外の registry は exit 2
3|R17 設定に期間が無ければ exit 2
4|R18 index に無い版は exit 2
5|R19 pubtime の無い版は exit 2
6|R20 index に crate のファイルが無ければ exit 2
7|R21 引数が 2 つでなければ使い方を出して exit 2
8|R22 解決できない rev は exit 2
9|R23 浅いクローンは exit 2
10|R24 version の無い [[package]] は exit 2
11|R25 ルート以外の Cargo.lock を変えたら exit 2
12|G6 非 ASCII のディレクトリの Cargo.lock を変えたら exit 2
13|G7 crates.io の文字種でない crate 名は index を引かずに exit 2(glob が指す abcde は期間を経ている)
14|G8 マージコミットだけがルート以外の Cargo.lock を足しても exit 2
15|G9 範囲の途中のコミットの Cargo.lock を読めなければ、先端で直っていても exit 2(先端で足した old は期間を経ている)
16|G10 version の無い path の [[package]] は、確かめない source でも exit 2
17|G11 [[package]] と読めない package の見出しは exit 2(old は期間を経ている)
18|G12 name の無い crates.io の [[package]] は exit 2
19|G13 [[package]] の中の "source" のような引用符付きのキーは、source の無い path と読まずに exit 2
20|G14 [[package]] の中の 'source' のような引用符付きのキーも exit 2
21|G18 G17 のリポジトリを一時ファイルを書けなくして走らせると、足した版 0 件として通さず、確かめる版の一覧を 1 行も読めないことを出して決められないとする
UNDECIDABLE
report_cases_ran UNDECIDABLE "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  if is_skipped_overflow_case "$target"; then
    report_skipped_cases "$overflow_skip_reason" "N$number 自分の理由の行だけを落とす写しでは、「$target」は ok にならない"
    continue
  fi
  report NG "$(verdict_of_case "$dropped_reason_output" "$target")" \
    "N$number 自分の理由の行だけを落とす写しでは、「$target」は ok にならない"
done <<'NOISY'
1|R11 R10 と同じ読めない index で lock を変えれば exit 2(R10 の対照)
2|R20 index に crate のファイルが無ければ exit 2
3|G18 G17 のリポジトリを一時ファイルを書けなくして走らせると、足した版 0 件として通さず、確かめる版の一覧を 1 行も読めないことを出して決められないとする
NOISY
report_cases_ran NOISY "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  report ok "$(verdict_of_case "$replaced_reason_output" "$target")" \
    "C$number 理由を差し替える写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$dropped_reason_output" "$target")" \
    "D$number 自分の理由の行だけを落とす写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$framed_reason_output" "$target")" \
    "F$number 理由の行の前後に文字を付ける写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$passed_through_output" "$target")" \
    "T$number 標準エラーをそのまま流す写しでも、「$target」は ok"
done <<'DECIDABLE'
1|R1 期間を経てから足した版は通す。最後の行に件数
2|R2 足した時点で経ていなければ今でも落とす。同時に足した古い版は報告しない
3|R10 lock を変えるコミットが無ければ index を読めなくても通す
DECIDABLE
report_cases_ran DECIDABLE "$cases_before"

ok_broken_lines="$(selected_line_count_of -E '^ok +broken' <<<"$intact_output")" || ok_broken_lines=数えられない
report "$undecidable_rows" "$ok_broken_lines" \
  "K1 壊さない写しの出力では、ok broken で始まる行がちょうど $undecidable_rows 行(UNDECIDABLE の行のうち飛ばさなかったものの数)"

report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/framed-reason/.github/scripts/lock-publish-age.sh" "$work/framed-reason/.github/wrapped/lock-publish-age.sh")" \
  "V1 理由の行の前後に文字を付ける写しの包みは、移した先の検出器の標準エラーの各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"
report 'exit=2 dropped=yes' \
  "$(rewritten_stderr_summary_of dropped "$work/dropped-reason/.github/scripts/lock-publish-age.sh" "$work/dropped-reason/.github/wrapped/lock-publish-age.sh" line_unless_starting_with 'lock-publish-age: ')" \
  "V2 自分の理由の行だけを落とす写しの包みは、移した先の検出器の使い方の経路の標準エラーを書き換えずに出し、2 で終わる"

exit "$cases_failed"
