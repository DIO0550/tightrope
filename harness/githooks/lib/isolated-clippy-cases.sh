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

# `case_path` と空の `CARGO_HOME`・`HOME` を渡して検査を走らせ、終了コード・標準出力・標準エラーの要約(冒頭の段落)を出す。
#
# $@ 検査の前に置くコマンド(省くと何も置かない)
outcome_summary_of() {
  local status=0 stdout_summary=あり stderr_summary=ほかの出力 reason_ere reason_lines other_lines
  "$@" env PATH="$case_path" CARGO_HOME="$work/cargo-home" HOME="$work/home" LC_ALL=C bash "$script" \
    >"$work/stdout" 2>"$work/stderr" || status=$?
  [ -s "$work/stdout" ] || stdout_summary=空
  [ -s "$work/stderr" ] || stderr_summary=空
  reason_ere="^$(literal_ere_of "$unreadable_path_reason")\$"
  reason_lines="$(grep -cE -- "$reason_ere" "$work/stderr")"
  other_lines="$(grep -cvE -e "$reason_ere" -e "$temp_file_failure_ere" "$work/stderr")"
  [ "$reason_lines" = 1 ] && [ "$other_lines" = 0 ] && stderr_summary='PATH を読めない'
  printf '%s/%s/%s\n' "$status" "$stdout_summary" "$stderr_summary"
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

exit "$cases_failed"
