#!/usr/bin/env bash
#
# cargo の検査の判定表(`rust-checks-cases.sh`)の判定表。検査(`rust-checks.sh`)の約束(cargo の終了コードと出力をそのまま返し、
# `rust-checks.sh` の冒頭の「使い方」が並べる形のときは理由の行を標準エラーへ出して 2 で終わる)を崩した写しで、写しの判定表の
# ケースが ok にならず、崩した形のとおりの判定で落ちるかを確かめる。
#
# 「使い方」が並べる形のうち、`rust-checks-cases.sh` とこの表が照らすのは、検査の名前と一時ファイルの 2 つ。シェルオプションへ戻せない形は
# `check-shell-options-cases.sh` の `U:` が、そのうち `inherited-shell-state.sh` を読み込めないときは
# `inherited-shell-state-cases.sh` の `N:` が照らす。
#
# 使い方: bash harness/githooks/lib/rust-checks-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# `cases-fixtures.sh` の `make_crate_workdir` で作った置き場(このリポジトリの `target/` の下)に、`harness/githooks/lib` と
# `.claude/hooks/lib` の `*.sh`(`cases-fixtures.sh` の `place_script_copies`)を元と同じ相対パスで写し、写しの
# `rust-checks-cases.sh` を走らせる。写しの判定表が組むクレートも写しの下(`make_crate_workdir` の Why のとおり、上の階層を
# このリポジトリにする)に置かれ、cargo が上へ探す `.cargo/config.toml` と toolchain はこのリポジトリのものになる。
# 写しは `place_copy` が組み方ごとに組み、何を崩すかは表の写しの説明が持つ。
#
# 表 BROKEN_COPIES(`写しの番号(F12 を照らすケースの番号を兼ねる)|対照のケースの番号|写しの組み方|F12 を照らすケース名に出す
# 写しの説明|CHECKED_DECISIONS のケース名に出す写しの説明`)は、写しの出力から `cases-fixtures.sh` の `verdict_of_case` で読んだ
# 判定を 2 つ照らす。F12 を照らすケース(I1・E1・W1)は、F12 が `ok` にならない(`NG`)こと。対照のケース(C1〜C3)は、H1(検査の
# 判定を F12 と同じ `check_decision_of` で出す)と R6 が、どちらも `ok` になること(写しが走り、包みが F12 の外を壊していないことの
# 対照)。写しの判定表の終了コードは見ない。
# 表 RERUN_COPIES(`写しの番号|写しの組み方|写しの説明`)は写しを置くだけで、ケースを報告しない。
# IS1・ES1・WS1(写しの番号の英字の後ろに `S` を付けたもの)は、BROKEN_COPIES の行を `cases-fixtures.sh` の `loop_heredoc_of` で
# 読み直して回し、I1・E1・W1 が見ない、F12 がどの判定で `ok` にならなかったかを見る。F12 の照らした判定が、写しの番号ごとに
# 定数で書いた期待になること(期待を書いていない番号の行は `NG`)。
# 表 CHECKED_DECISIONS(`ケースの番号|写しの番号|照らすケース名|期待`)は F12 を照らさない。両方の表の写しの判定表の G1〜G6・
# R1〜R3・R6・R8・R9 の照らした判定が、写しが崩す欄(`exit=`・`heading=`・`failure=`・`reason=`)を崩したとおりに
# 定数で書いた期待になること。写しで崩さない R6 の行(OG3・DG2)は、期待が写しの判定表のそのケースの期待と同じで、写しが走ることの対照。
# IS1・ES1・WS1 と CHECKED_DECISIONS は、両方の表の写しの判定表を `cases-fixtures.sh` の `run_in_parallel_per_tree` の 1 回の
# 呼び出しで同時に走らせ、その出力から `cases-fixtures.sh` の `reported_decision_of_case` で照らした判定(`NG` の行の `got=` の値。
# `ok` の行なら期待)を読む。
#
# 表の外の V1〜V7 は、包み(`rust-checks.sh`)を写しの判定表を通さずに直に走らせて照らす(理由は `cases-fixtures.sh` の
# `stream_lines_summary_of` の doc)。どの包みを何の上で走らせ、何を照らすかはケース名が持つ。
# - V1・V2 は E1 の包みを `cases-fixtures.sh` の `rewritten_stderr_summary_of`(書き換えるコマンドは `printf '! %s\n'`)で照らす。
#   V1 は同じ写しの改名した検査(`wrapped-rust-checks.sh`)の上で走らせる。その経路の標準エラーは 1 行で検査は 2 で終わるので、
#   各行に付けること・終了コードをそのまま返すことは見分けられない。それを見分けるのが V2
# - V2〜V7 は包みを別のツリーへ写し、写す先の `wrapped-rust-checks.sh` の位置に偽の検査を置いて照らす。偽の検査は、型エラーの
#   抜粋と末尾の空行(`mistyped_stderr_lines`)を標準エラーへ出して 101 で終わるもの(`cases-fixtures.sh` の
#   `place_wrapper_copy_over_fake_detector`)か、rustfmt の差分の抜粋と末尾の空行(`unformatted_stdout_lines`)を標準出力へ出して
#   1 で終わるもの(`place_wrapper_copy_over_stdout_fake_detector`)。V3〜V7 は `cases-fixtures.sh` の
#   `stream_lines_summary_of` で照らす
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

mistyped_label='F12 型エラーで落ちれば、エラーの抜粋に unwrap_used の語があっても deny と数えない'
formatting_label='H1 環境変数も設定ファイルも無ければ、整形されていない src/lib.rs で fmt が落ちる'
locked_test_label='R6 lock が依存と合っていれば、test は lock を書き換えず通る'

# 包む検査の根からのパス。包みを置く・偽の検査を置く呼び出しが使う(包みの中身と report の行は、パスを直に書いたまま)。
rust_checks_path=harness/githooks/lib/rust-checks.sh

# 偽の検査(V2〜V4・V7)が標準エラーへ出す、型エラーの抜粋と末尾の空行。
mistyped_stderr_lines=(
  'error[E0308]: mismatched types'
  ' --> src/lib.rs:1:21'
  '  |'
  '1 | pub fn f() -> u32 { "x" }'
  ''
)

# 偽の検査(V5・V6)が標準出力へ出す、rustfmt の差分の抜粋と末尾の空行。
unformatted_stdout_lines=(
  'Diff in /work/g5/src/lib.rs:1:'
  '-pub fn one()->i32{1}'
  '+pub fn one() -> i32 {'
  '+    1'
  '+}'
  ''
)

# `<ツリー>` に、判定表と検査と、それらが読み込む lib を元と同じ相対パスで写し、組み方が決める形に壊す。`clippy の起動が無い`
# なら写しの `isolated-clippy.sh` を消し、ほかは `cases-fixtures.sh` の `place_renamed_wrapper` で、改名した検査を受け取った
# 引数のまま走らせる包みを置く。写せない・壊せなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`clippy の起動が無い` / `標準エラーの行の前に文字を付ける` / `終了コードを 1 にまとめる` /
#    `標準出力の行の前に文字を付ける` / `終了コードを 2 にまとめる` / `標準出力を標準エラーへ回す` /
#    `標準エラーを標準出力へ回す`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2" dir
  for dir in harness/githooks/lib .claude/hooks/lib; do
    place_script_copies "$repo_root/$dir" "$tree/$dir" || return 1
  done
  case "$kind" in
    'clippy の起動が無い') rm -- "$tree/harness/githooks/lib/isolated-clippy.sh" ;;
    標準エラーの行の前に文字を付ける)
      printf '%s\n' 'exec 3>&1' \
        'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" 2>&1 >&3 3>&- | sed '"'"'s/^/! /'"'"' >&2 3>&-' \
        'exit "${PIPESTATUS[0]}"' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    '終了コードを 1 にまとめる')
      printf '%s\n' 'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" && exit 0' 'exit 1' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    標準出力の行の前に文字を付ける)
      printf '%s\n' 'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" | sed '"'"'s/^/! /'"'"'' \
        'exit "${PIPESTATUS[0]}"' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    '終了コードを 2 にまとめる')
      printf '%s\n' 'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" && exit 0' 'exit 2' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    標準出力を標準エラーへ回す)
      printf '%s\n' 'exec bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" 1>&2' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    標準エラーを標準出力へ回す)
      printf '%s\n' 'exec bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" 2>&1' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    *) return 1 ;;
  esac
}

# `cases-fixtures.sh` の `place_wrapper_copy_over_fake_detector` で包みを写す先のツリーへ写し、写す先のツリーの
# `harness/githooks/lib/wrapped-rust-checks.sh` を、渡した行を 1 行ずつ(最後の行も改行で終えて)標準出力へ出し、標準エラーへは
# 何も出さずに渡した終了コードで終わる偽の検査に置き換える。行を渡さなければ標準出力へ何も出さない。写せない・置けなければ
# 1 を返す。
#
# $1   包みを置いたツリー
# $2   写す先のツリー
# $3   偽の検査の終了コード
# $4.. 偽の検査が標準出力へ出す行
place_wrapper_copy_over_stdout_fake_detector() {
  local to="$2" status="$3" text=""
  place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$1" "$to" "$rust_checks_path" "$status" || return 1
  shift 3
  [ "$#" -eq 0 ] || text="$(printf '%s\n' "$@"; printf x)"
  {
    printf 'printf %%s %q\n' "${text%x}"
    printf 'exit %s\n' "$status"
  } | place_program "$to/$(renamed_wrap_target_of "$rust_checks_path")"
}

# 表 BROKEN_COPIES・RERUN_COPIES のループが置いた写しの `rust-checks-cases.sh` を、標準入力を空にし、標準エラーを捨てて走らせ、
# 標準出力を出す(`run_in_parallel_per_tree` が渡す組み方は読まない)。
#
# $1 写したツリー
output_of_placed_copy() {
  bash "$1/harness/githooks/lib/rust-checks-cases.sh" </dev/null 2>/dev/null
}

# 表の行(1 列目が写しの番号、最後の列が CHECKED_DECISIONS のケース名に出す写しの説明)の並びから、写しの番号の行の写しの
# 説明を出す。その行が無ければ `<写しの番号> の説明が無い` を出す。
#
# $1 写しの番号
# $2 表の行の並び(BROKEN_COPIES・RERUN_COPIES の行)
copy_description_of() {
  local copy="$1" number rest
  while IFS='|' read -r number rest; do
    [ "$number" = "$copy" ] || continue
    printf '%s\n' "${rest##*|}"
    return 0
  done <<<"$2"
  printf '%s の説明が無い\n' "$copy"
}

cases_before=$cases_reported
while IFS='|' read -r copy control_case kind description checked_description; do
  [ -n "$description" ] || continue
  copy_output=""
  place_copy "$work/$copy" "$kind" &&
    copy_output="$(bash "$work/$copy/harness/githooks/lib/rust-checks-cases.sh" </dev/null 2>/dev/null)"
  report NG "$(verdict_of_case "$copy_output" "$mistyped_label")" \
    "$copy $description写しでは、「$mistyped_label」は ok にならない"
  report "ok ok" "$(verdict_of_case "$copy_output" "$formatting_label") $(verdict_of_case "$copy_output" "$locked_test_label")" \
    "$control_case $description写しでも、「$formatting_label」と「$locked_test_label」は ok"
done <<'BROKEN_COPIES'
I1|C1|clippy の起動が無い|clippy の起動が無く、clippy の検査が型エラーの見出しを出さずに 127 で終わる|clippy の検査の終了コードを 127 にし、見出しの行を消す
E1|C2|標準エラーの行の前に文字を付ける|標準エラーの各行の前に文字を付け、終了コードは 101 のまま型エラーの見出しの行を崩す|標準エラーに出る見出しの行・test の失敗の行・理由の行を崩す
W1|C3|終了コードを 1 にまとめる|型エラーの見出しは出し、0 以外の終了コードを 1 にまとめる|0 以外の終了コードを 1 にまとめる
BROKEN_COPIES
report_cases_ran BROKEN_COPIES "$cases_before"

report 'exit=2 prefixed=yes' \
  "$(rewritten_stderr_summary_of prefixed "$work/E1/harness/githooks/lib/rust-checks.sh" "$work/E1/harness/githooks/lib/wrapped-rust-checks.sh" printf '! %s\n')" \
  "V1 標準エラーの行の前に文字を付ける写しの包みは、改名した検査の使い方の経路の標準エラーの行の前に ! を付けて出し、2 で終わる"

place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/E1" "$work/fake-checks-exit-101" "$rust_checks_path" 101 \
  "${mistyped_stderr_lines[@]}" || exit 1
report 'exit=101 prefixed=yes' \
  "$(rewritten_stderr_summary_of prefixed "$work/fake-checks-exit-101/harness/githooks/lib/rust-checks.sh" "$work/fake-checks-exit-101/harness/githooks/lib/wrapped-rust-checks.sh" printf '! %s\n')" \
  "V2 標準エラーの行の前に文字を付ける写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を出して 101 で終わるとき、空行を含む各行の前に ! を付けて出し、101 で終わる"

while IFS='|' read -r copy kind description; do
  [ -n "$description" ] || continue
  place_copy "$work/$copy" "$kind" || exit 1
done <<'RERUN_COPIES'
O1|標準出力の行の前に文字を付ける|標準出力の各行の前に文字を付け、終了コードはそのまま返して fmt の差分の見出しと test の結果の行を崩す
D1|終了コードを 2 にまとめる|標準出力と標準エラーは変えずに、0 以外の終了コードを 2 にまとめる
OE1|標準出力を標準エラーへ回す|標準出力を標準エラーへ回し、標準出力に出る見出しの行を崩す
EO1|標準エラーを標準出力へ回す|標準エラーを標準出力へ回し、標準エラーに出る見出しの行・test の失敗の行・理由の行を崩す
RERUN_COPIES

place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/O1" "$work/fake-checks-under-O1-exit-101" "$rust_checks_path" 101 \
  "${mistyped_stderr_lines[@]}" || exit 1
report 'exit=101 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-checks-under-O1-exit-101/harness/githooks/lib/rust-checks.sh" "${mistyped_stderr_lines[@]}")" \
  "V3 標準出力の行の前に文字を付ける写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を標準エラーへ出して 101 で終わるとき、標準エラーを書き換えずに出し、101 で終わる"
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/D1" "$work/fake-checks-under-D1-exit-101" "$rust_checks_path" 101 \
  "${mistyped_stderr_lines[@]}" || exit 1
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-checks-under-D1-exit-101/harness/githooks/lib/rust-checks.sh" "${mistyped_stderr_lines[@]}")" \
  "V4 終了コードを 2 にまとめる写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を標準エラーへ出して 101 で終わるとき、標準エラーを書き換えずに出し、2 で終わる"
place_wrapper_copy_over_stdout_fake_detector "$work/O1" "$work/stdout-fake-checks-under-O1-exit-1" 1 "${unformatted_stdout_lines[@]}" || exit 1
prefixed_unformatted_stdout_lines=("${unformatted_stdout_lines[@]/#/! }")
report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stdout "$work/stdout-fake-checks-under-O1-exit-1/harness/githooks/lib/rust-checks.sh" "${prefixed_unformatted_stdout_lines[@]}")" \
  "V5 標準出力の行の前に文字を付ける写しの包みは、偽の検査が rustfmt の差分の抜粋と末尾の空行を標準出力へ出して 1 で終わるとき、空行を含む各行の前に ! を付けて出し、1 で終わる"
place_wrapper_copy_over_stdout_fake_detector "$work/OE1" "$work/stdout-fake-checks-under-OE1-exit-1" 1 "${unformatted_stdout_lines[@]}" || exit 1
report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stderr "$work/stdout-fake-checks-under-OE1-exit-1/harness/githooks/lib/rust-checks.sh" "${unformatted_stdout_lines[@]}")" \
  "V6 標準出力を標準エラーへ回す写しの包みは、偽の検査が rustfmt の差分の抜粋と末尾の空行を標準出力へ出して 1 で終わるとき、空行を含む各行を書き換えずに標準エラーへ出し、1 で終わる"
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/EO1" "$work/fake-checks-under-EO1-exit-101" "$rust_checks_path" 101 \
  "${mistyped_stderr_lines[@]}" || exit 1
report 'exit=101 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-checks-under-EO1-exit-101/harness/githooks/lib/rust-checks.sh" "${mistyped_stderr_lines[@]}")" \
  "V7 標準エラーを標準出力へ回す写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を標準エラーへ出して 101 で終わるとき、空行を含む各行を書き換えずに標準出力へ出し、101 で終わる"

broken_copies_table="$(loop_heredoc_of "$here/$(basename -- "${BASH_SOURCE[0]}")" BROKEN_COPIES)"
rerun_copies_table="$(loop_heredoc_of "$here/$(basename -- "${BASH_SOURCE[0]}")" RERUN_COPIES)"
placed_copies=()
while IFS='|' read -r copy control_case kind description checked_description; do
  [ -n "$description" ] || continue
  placed_copies+=("$work/$copy" "$kind")
done <<<"$broken_copies_table"
while IFS='|' read -r copy kind description; do
  [ -n "$description" ] || continue
  placed_copies+=("$work/$copy" "$kind")
done <<<"$rerun_copies_table"
run_in_parallel_per_tree output_of_placed_copy "${placed_copies[@]}" || exit 1

cases_before=$cases_reported
while IFS='|' read -r copy control_case kind description checked_description; do
  [ -n "$description" ] || continue
  mistyped_copy_output="$(<"$work/$copy.out")"
  case "$copy" in
    I1) expected_decision='broken exit=127 heading=no' ;;
    E1) expected_decision='broken exit=101 heading=no' ;;
    W1) expected_decision='broken exit=1 heading=yes' ;;
    *) expected_decision="$copy の照らした判定の期待が無い" ;;
  esac
  case_letter="${copy%%[0-9]*}"
  report "$expected_decision" "$(reported_decision_of_case "$mistyped_copy_output" "$mistyped_label")" \
    "${case_letter}S${copy#"$case_letter"} $description写しでは、「$mistyped_label」は $expected_decision と照らされる"
done <<<"$broken_copies_table"
report_cases_ran broken_copies_table "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r checked_case copy checked_label expected_decision; do
  [ -n "$expected_decision" ] || continue
  copy_output="$(<"$work/$copy.out")"
  report "$expected_decision" "$(reported_decision_of_case "$copy_output" "$checked_label")" \
    "$checked_case $(copy_description_of "$copy" "$broken_copies_table"$'\n'"$rerun_copies_table")写しでは、「$checked_label」は $expected_decision と照らされる"
done <<'CHECKED_DECISIONS'
IG1|I1|G3 lib に clippy の警告があれば clippy は落ち、resolve.sh を案内しない|exit=127:kept:-:- heading=no
IG2|I1|G4 テストにだけ clippy の警告があっても clippy は落ちる|exit=127:kept:-:- heading=no
EG1|E1|G1 検査の名前が無ければ、理由の行を出して exit 2|exit=2 reason=no
EG2|E1|G1 知らない検査の名前なら、理由の行を出して exit 2|exit=2 reason=no
EG3|E1|G2 公開項目の doc から非公開項目へ intra-doc link を張ると、doc は落ちる|exit=101:kept:-:- heading=no
EG4|E1|G3 lib に clippy の警告があれば clippy は落ち、resolve.sh を案内しない|exit=101:kept:-:- heading=no
EG5|E1|G4 テストにだけ clippy の警告があっても clippy は落ちる|exit=101:kept:-:- heading=no
EG6|E1|G6 落ちるテストがあれば test は落ちる|exit=101:kept:-:- heading=yes failure=no
EG7|E1|G1 一時ファイルを作れなければ、理由の行を出して exit 2|exit=2 reason=no
WG1|W1|G1 検査の名前が無ければ、理由の行を出して exit 2|exit=1 reason=yes
WG2|W1|G1 知らない検査の名前なら、理由の行を出して exit 2|exit=1 reason=yes
WG3|W1|G2 公開項目の doc から非公開項目へ intra-doc link を張ると、doc は落ちる|exit=1:kept:-:- heading=yes
WG4|W1|G3 lib に clippy の警告があれば clippy は落ち、resolve.sh を案内しない|exit=1:kept:-:- heading=yes
WG5|W1|G4 テストにだけ clippy の警告があっても clippy は落ちる|exit=1:kept:-:- heading=yes
WG6|W1|G6 落ちるテストがあれば test は落ちる|exit=1:kept:-:- heading=yes failure=yes
WG7|W1|R1 lock に無い依存があると、clippy は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG8|W1|R2 lock に無い依存があると、doc は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG9|W1|R3 lock に無い依存があると、test は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG10|W1|R8 lock が無ければ、clippy は lock を作らず --locked で止まり、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG11|W1|R9 cargo 1.85〜1.92 の文言で --locked に止められても、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG12|W1|G1 一時ファイルを作れなければ、理由の行を出して exit 2|exit=1 reason=yes
OG1|O1|G5 整形されていなければ fmt は落ち、ファイルを書き換えない|exit=1:kept heading=no
OG2|O1|G6 落ちるテストがあれば test は落ちる|exit=101:kept:-:- heading=no failure=yes
OG3|O1|R6 lock が依存と合っていれば、test は lock を書き換えず通る|pass:kept:-:-
DG1|D1|G5 整形されていなければ fmt は落ち、ファイルを書き換えない|exit=2:kept heading=yes
DG2|D1|R6 lock が依存と合っていれば、test は lock を書き換えず通る|pass:kept:-:-
OEG1|OE1|G5 整形されていなければ fmt は落ち、ファイルを書き換えない|exit=1:kept heading=no
OEG2|OE1|G6 落ちるテストがあれば test は落ちる|exit=101:kept:-:- heading=no failure=yes
EOG1|EO1|G2 公開項目の doc から非公開項目へ intra-doc link を張ると、doc は落ちる|exit=101:kept:-:- heading=no
EOG2|EO1|G3 lib に clippy の警告があれば clippy は落ち、resolve.sh を案内しない|exit=101:kept:-:- heading=no
EOG3|EO1|G4 テストにだけ clippy の警告があっても clippy は落ちる|exit=101:kept:-:- heading=no
EOG4|EO1|G6 落ちるテストがあれば test は落ちる|exit=101:kept:-:- heading=yes failure=no
EOG5|EO1|G1 検査の名前が無ければ、理由の行を出して exit 2|exit=2 reason=no
EOG6|EO1|G1 知らない検査の名前なら、理由の行を出して exit 2|exit=2 reason=no
EOG7|EO1|G1 一時ファイルを作れなければ、理由の行を出して exit 2|exit=2 reason=no
CHECKED_DECISIONS
report_cases_ran CHECKED_DECISIONS "$cases_before"

exit "$cases_failed"
