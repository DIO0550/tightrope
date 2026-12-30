#!/usr/bin/env bash
#
# clippy の起動(`isolated-clippy.sh`)の判定表。
#
# どのケースも、無いディレクトリ(`absent_path_dir`)をパイプの容量を超えるまで `:` でつないだ並び(`long_path_prefix`)の
# 後ろに、偽の cargo-clippy を置いたディレクトリと手元の PATH を続けた PATH(`case_path`)を渡し、`CARGO_HOME` と `HOME` を
# 空の一時ディレクトリに、`LC_ALL` を `C` にして、検査を引数なしで走らせる。偽の cargo-clippy は何も出さずに 0 で終わる。
# 1 ケースの結果は、終了コード・標準出力・標準エラーを `/` でつないだ要約(`outcome_summary_of`)にして照らす。標準出力は
# `空` か `あり`、標準エラーは、空なら `空`、行の全体が PATH を読めないことの理由(`unreadable_path_reason`)の行がちょうど
# 1 行あり、ほかの行がどれも bash が here-string の一時ファイルを書けないことを出す行(`temp_file_failure_ere`)なら
# `PATH を読めない`、それ以外は `ほかの出力`(理由の行が無い・2 行以上ある・ほかの行が混ざる、のどれか)。
# R1 は検査を一時ファイルを書けなくして(`cases-fixtures.sh` の `run_with_unwritable_temp_files`)走らせる。一時ファイルを
# 書けない bash で、小さな here-string が通り、`case_path` の後ろに `:` を足した here-string が落ちる、が成り立たなければ、
# 走らせずに飛ばしたことを `skip` の行で出す。C1 は R1 の対照で、同じ PATH を一時ファイルを書ける状態で渡す。
# R2・C2 は例外で、手元の PATH と相対の `CARGO_HOME`(`cargo-home`)を渡し、名前が改行で終わるディレクトリ(R2)と、改行の無い
# 同じ名前の隣のディレクトリ(C2)をカレントにして走らせ、標準出力を照らす。どちらのディレクトリにも `cargo-home/bin/` に、
# 改行で終わる側か無い側かを出して 0 で終わる偽の cargo-clippy を置く。
# R3〜R5・C3 も例外で、渡した PATH と `CARGO_HOME` で走らせ(`searched_output_of`)、標準出力を照らす。R3 は改行を含む
# 要素の後ろに偽の cargo-clippy を置いた要素を続けた PATH を渡し、C3 はその対照で、同じ並びの改行を含まない PATH を渡す。
# R4 は改行を含む `CARGO_HOME` と、改行の前までと同じディレクトリを要素に持つ PATH を、R5 は `$CARGO_HOME/bin` の後ろに改行を
# 足した要素を持つ PATH を渡し、どちらも `$CARGO_HOME/bin` と PATH の要素に、どちらの側かを出す偽の cargo-clippy を置く。
# R6 は無いディレクトリだけの PATH を渡して直に走らせ、終了コードと標準エラーを照らす。
# R7・R8 も `searched_output_of` で走らせる。R7 は `$CARGO_HOME/bin` を `//` と途中の `.` と末尾の `/` を足した綴りで後ろの
# 要素に持つ PATH を渡し、前の要素と `$CARGO_HOME/bin` に、どちらの側かを出す偽の cargo-clippy を置く。R8 は無いディレクトリと
# 空の要素と偽の cargo-clippy を置いた要素を並べた PATH を、別の偽の cargo-clippy を置いたディレクトリをカレントにして渡す。
# R9〜R11 も `searched_output_of` で走らせる。R9 は R3 の偽の cargo-clippy を置いた要素を先頭に持つ PATH を、環境に
# `SHELLOPTS=errexit` を付けて渡す(検査は errexit を立てて走る)。R10 は `\` を含む `CARGO_HOME`(`a\b`)と、`\` を除いた
# 同じ名前の `ab/bin` を要素に持つ PATH を渡し、`$CARGO_HOME/bin` と `ab/bin` に、どちらの側かを出す偽の cargo-clippy を置く。
# R11 は `\` を含む要素(`c\d`)の後ろに R3 の要素を続けた PATH を渡し、`c\d` に偽の cargo-clippy を置く。
# R12 は、手元の PATH の前に偽の cargo-clippy を置いたディレクトリを足した短い PATH と、パイプの容量を超える `CARGO_HOME`
# (`long_cargo_home`)を渡し、R1 と同じく一時ファイルを書けなくして走らせ、R1 と同じ形の要約で照らす(標準エラーの理由の行は、
# `$CARGO_HOME/bin` と PATH の要素を比べるために読めないことの理由(`uncomparable_reason`)。読めないことを出す名前は `比べられない`)。
# 一時ファイルを書けない bash で、小さな here-string が通り、`$CARGO_HOME/bin/` の here-string が落ちる、が成り立たなければ、
# 走らせずに飛ばしたことを `skip` の行で出す。
#
# 使い方: bash harness/githooks/lib/isolated-clippy-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
script="$here/isolated-clippy.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# PATH を読めないときに、検査が標準エラーへ出す行。
unreadable_path_reason='isolated-clippy: PATH を読めないので、cargo-clippy の実行ファイルを探せません'

# `$CARGO_HOME/bin` と PATH の要素を比べるために読めないときに、検査が標準エラーへ出す行。
uncomparable_reason='isolated-clippy: $CARGO_HOME/bin と PATH の要素を比べるために読めないので、cargo-clippy の実行ファイルを探せません'

# `LC_ALL=C` の bash が、検査の here-string の一時ファイルを書けないときに標準エラーへ出す行に当たる拡張正規表現。
temp_file_failure_ere="^$(literal_ere_of "$script"): line [0-9]+: cannot create temp file for here-document: "

# PATH に並べる、無いディレクトリ(名前が `z` を 200 字並べたもの)。
absent_path_dir="$work/absent/$(printf '%200s' '' | tr ' ' z)"

# `absent_path_dir` を `:` で終えて、長さがパイプの容量を超えるまで並べたもの。
long_path_prefix=''
while [ "${#long_path_prefix}" -le "$pipe_capacity_bytes" ]; do
  long_path_prefix="$long_path_prefix$absent_path_dir:"
done

# ケースが検査に渡す PATH。
case_path="$long_path_prefix$work/fake-bin:$PATH"

place_program "$work/fake-bin/cargo-clippy" <<<'exit 0' || exit 1
mkdir -p "$work/cargo-home" "$work/home" || exit 1

# 標準エラーの要約(冒頭の段落)を出す。空なら `空`、行の全体が渡した理由の行がちょうど 1 行あり、ほかの行がどれも
# `temp_file_failure_ere` に当たるなら渡した名前、それ以外は `ほかの出力`。
#
# $1 標準エラーのファイル
# $2 理由の行
# $3 理由の行だけのときに出す名前
stderr_summary_of() {
  local stderr_summary=ほかの出力 reason_ere reason_lines other_lines
  [ -s "$1" ] || stderr_summary=空
  reason_ere="^$(literal_ere_of "$2")\$"
  reason_lines="$(grep -cE -- "$reason_ere" "$1")"
  other_lines="$(grep -cvE -e "$reason_ere" -e "$temp_file_failure_ere" "$1")"
  [ "$reason_lines" = 1 ] && [ "$other_lines" = 0 ] && stderr_summary="$3"
  printf '%s\n' "$stderr_summary"
}

# `case_path` と空の `CARGO_HOME`・`HOME` を渡して検査を走らせ、終了コード・標準出力・標準エラーの要約(冒頭の段落)を出す。
#
# $@ 検査の前に置くコマンド(省くと何も置かない)
outcome_summary_of() {
  local status=0 stdout_summary=あり
  "$@" env PATH="$case_path" CARGO_HOME="$work/cargo-home" HOME="$work/home" LC_ALL=C bash "$script" \
    >"$work/stdout" 2>"$work/stderr" || status=$?
  [ -s "$work/stdout" ] || stdout_summary=空
  printf '%s/%s/%s\n' "$status" "$stdout_summary" "$(stderr_summary_of "$work/stderr" "$unreadable_path_reason" 'PATH を読めない')"
}

r1_label='R1 パイプの容量を超える PATH を、一時ファイルを書けなくして渡すと、その後ろの cargo-clippy を見つからないとせず、PATH を読めないことを出して 127 で終わる'
r1_premise=no
here_string_readable_without_temp_files x && ! here_string_readable_without_temp_files "$case_path:" && r1_premise=yes
if [ "$r1_premise" = no ]; then
  report_skipped_cases '一時ファイルを書けない bash で、小さな here-string が通り、その PATH の here-string が落ちる、が成り立たない' \
    "$r1_label"
else
  report '127/空/PATH を読めない' "$(outcome_summary_of run_with_unwritable_temp_files)" "$r1_label"
fi

report '0/空/空' "$(outcome_summary_of)" \
  'C1 R1 と同じ PATH を、一時ファイルを書ける状態で渡すと、その後ろの偽の cargo-clippy を起動して 0 で終わる'

relative_home_cwd="$work/relative-home"$'\n'
place_program "$relative_home_cwd/cargo-home/bin/cargo-clippy" <<<'echo 改行で終わる側' || exit 1
place_program "$work/relative-home/cargo-home/bin/cargo-clippy" <<<'echo 改行の無い側' || exit 1

# 渡したディレクトリをカレントにし、手元の PATH と相対の `CARGO_HOME` を渡して検査を走らせ、標準出力を出す。
#
# $1 カレントにするディレクトリ
relative_home_output_of() {
  (cd "$1" && env PATH="$PATH" CARGO_HOME=cargo-home HOME="$work/home" LC_ALL=C bash "$script")
}

report 改行で終わる側 "$(relative_home_output_of "$relative_home_cwd")" \
  'R2 名前が改行で終わるディレクトリをカレントにすると、相対の CARGO_HOME をそのディレクトリから読む'
report 改行の無い側 "$(relative_home_output_of "$work/relative-home")" \
  'C2 R2 の対照: 改行の無い同じ名前の隣のディレクトリをカレントにすると、相対の CARGO_HOME をそのディレクトリから読む'

newline=$'\n'
place_program "$work/later-bin/cargo-clippy" <<<'echo 後ろの要素' || exit 1
place_program "$work/newline-home/r$newline/cargo-home/bin/cargo-clippy" <<<'echo CARGO_HOME の側' || exit 1
place_program "$work/newline-home/r/cargo-clippy" <<<'echo PATH の側' || exit 1
place_program "$work/ending-home/cargo-home/bin/cargo-clippy" <<<'echo CARGO_HOME の側' || exit 1
mkdir -p "$work/ending-home/cargo-home/bin$newline" || exit 1
place_program "$work/ending-home/cargo-home/bin$newline/cargo-clippy" <<<'echo 改行で終わる PATH の要素の側' || exit 1

# 渡した PATH と CARGO_HOME で検査を走らせ、標準出力を出す。見つからなければ `見つからない` を出す。
#
# $1 PATH
# $2 CARGO_HOME
# $3 検査の環境に足す `<名前>=<値>`(省いてよい)
searched_output_of() {
  env PATH="$1" CARGO_HOME="$2" HOME="$work/home" LC_ALL=C ${3:+"$3"} bash "$script" 2>/dev/null || echo 見つからない
}

report 後ろの要素 "$(searched_output_of "$work/x${newline}y:$work/later-bin:$PATH" "$work/cargo-home")" \
  'R3 PATH の要素が改行を含んでも、その後ろの要素まで読み、後ろの要素の cargo-clippy を起動する'
report 後ろの要素 "$(searched_output_of "$work/xy:$work/later-bin:$PATH" "$work/cargo-home")" \
  'C3 R3 の対照: 改行を含まない同じ並びの PATH なら、後ろの要素の cargo-clippy を起動する'
report 'CARGO_HOME の側' "$(searched_output_of "$work/newline-home/r:$PATH" "$work/newline-home/r$newline/cargo-home")" \
  'R4 CARGO_HOME が改行を含んでも、改行の前までと同じ PATH の要素と取り違えず、$CARGO_HOME/bin を PATH より先に探す'
report 'CARGO_HOME の側' "$(searched_output_of "$work/ending-home/cargo-home/bin$newline:$PATH" "$work/ending-home/cargo-home")" \
  'R5 PATH の要素が $CARGO_HOME/bin の後ろに改行を足したものなら、$CARGO_HOME/bin と同じとみなさず、$CARGO_HOME/bin を先に探す'

report "127/isolated-clippy: cargo-clippy の実行ファイルが見つかりません(探した場所: $work/cargo-home/bin $work/none-1 $work/none-2)" \
  "$(searched_nowhere="$(env PATH="$work/none-1:$work/none-2" CARGO_HOME="$work/cargo-home" HOME="$work/home" LC_ALL=C "$BASH" "$script" 2>&1)"; printf '%s/%s' "$?" "$searched_nowhere")" \
  'R6 どこにも無ければ、探した場所に $CARGO_HOME/bin と PATH の要素だけを並べて 127 で終わる'

place_program "$work/earlier-bin/cargo-clippy" <<<'echo 前の要素' || exit 1
place_program "$work/spelled-home/bin/cargo-clippy" <<<'echo CARGO_HOME の側' || exit 1
place_program "$work/current-dir/cargo-clippy" <<<'echo カレントの側' || exit 1

report 前の要素 "$(searched_output_of "$work/earlier-bin:$work/spelled-home//bin/./:$PATH" "$work/spelled-home")" \
  'R7 PATH の要素が $CARGO_HOME/bin に // と途中の . と末尾の / を足した綴りなら、同じ場所とみなして $CARGO_HOME/bin を先頭に足さず、PATH の順に探す'
report カレントの側 "$(cd "$work/current-dir" && searched_output_of "$work/none-1::$work/later-bin:$PATH" "$work/cargo-home")" \
  'R8 PATH の空の要素はカレントディレクトリを指し、後ろの要素より先にカレントディレクトリの cargo-clippy を起動する'

report 後ろの要素 "$(searched_output_of "$work/later-bin:$PATH" "$work/cargo-home" SHELLOPTS=errexit)" \
  'R9 SHELLOPTS=errexit を受け継いで起動しても、PATH と $CARGO_HOME/bin を読み終えたところで止まらず、PATH の cargo-clippy を起動する'

place_program "$work/a\\b/bin/cargo-clippy" <<<'echo CARGO_HOME の側' || exit 1
place_program "$work/ab/bin/cargo-clippy" <<<'echo PATH の側' || exit 1
place_program "$work/c\\d/cargo-clippy" <<<'echo "\\ を含む要素の側"' || exit 1

report 'CARGO_HOME の側' "$(searched_output_of "$work/ab/bin:$PATH" "$work/a\\b")" \
  'R10 CARGO_HOME が \ を含んでも、\ を除いた同じ名前の PATH の要素と取り違えず、$CARGO_HOME/bin を PATH より先に探す'
report '\ を含む要素の側' "$(searched_output_of "$work/c\\d:$work/later-bin:$PATH" "$work/cargo-home")" \
  'R11 PATH の要素が \ を含んでも、書いたとおりのディレクトリの cargo-clippy を起動する'

# 長さがパイプの容量を超える `CARGO_HOME`。`$work/long-home` の後ろに `/.` を並べたもの。
long_cargo_home="$work/long-home"
while [ "${#long_cargo_home}" -le "$pipe_capacity_bytes" ]; do
  long_cargo_home="$long_cargo_home/."
done

r12_label='R12 パイプの容量を超える CARGO_HOME を、一時ファイルを書けなくして渡すと、PATH の cargo-clippy を起動せず、$CARGO_HOME/bin と PATH の要素を比べるために読めないことを出して 127 で終わる'
r12_premise=no
here_string_readable_without_temp_files x && ! here_string_readable_without_temp_files "$long_cargo_home/bin/" && r12_premise=yes
if [ "$r12_premise" = no ]; then
  report_skipped_cases '一時ファイルを書けない bash で、小さな here-string が通り、その CARGO_HOME の here-string が落ちる、が成り立たない' \
    "$r12_label"
else
  r12_status=0
  run_with_unwritable_temp_files env PATH="$work/fake-bin:$PATH" CARGO_HOME="$long_cargo_home" HOME="$work/home" LC_ALL=C \
    bash "$script" >"$work/stdout" 2>"$work/stderr" || r12_status=$?
  r12_stdout=あり
  [ -s "$work/stdout" ] || r12_stdout=空
  report '127/空/比べられない' "$r12_status/$r12_stdout/$(stderr_summary_of "$work/stderr" "$uncomparable_reason" 比べられない)" "$r12_label"
fi

exit "$cases_failed"
