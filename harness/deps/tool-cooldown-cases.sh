#!/usr/bin/env bash
#
# 道具の cooldown（`tool-cooldown.sh`）の判定表。
#
# 一時ディレクトリに偽の sparse index と設定を置き、file:// で読ませて、終了コードと見出しから
# pass（期間が経っている）/ deny（経っていない）を読む。経っているかを決められない側のケースは、exit 2 で、標準出力が空で、
# ケースごとの理由の行が標準エラーに出たことを照らす（`harness/githooks/lib/cases-allowlist.sh` の `run_unavailable_case`）。
#
# 版の一覧か版の 1 行がパイプの容量（`cases-fixtures.sh` の `pipe_capacity_bytes`）を超える index のうち読めるものは、
# 一時ファイルを書けなくして（`cases-fixtures.sh` の `run_with_unwritable_temp_files`）も走らせる。そのケースは、一時ファイルを書けない
# bash で、パイプの容量を超える here-string が落ちることを先に確かめ、成り立たなければ飛ばしたことを `skip` の行で出す。
#
# 設定の日数を大文字の `"3 DAYS"` で書いたケースは、`run_detector` と同じ設定と index に、環境の `BASHOPTS=nocasematch` を足して
# 検出器を呼び、期間が経っている側の版(4 日前の `cargo-mutants 1.3.0`)で照らす。そうして起こした bash が nocasematch を立てて走ること
# (`cases-fixtures.sh` の `nocasematch_inherited_from_bashopts`)を先に確かめ、成り立たなければ飛ばしたことを `skip` の行で出す。
#
# 使い方: bash harness/deps/tool-cooldown-cases.sh
# 食い違ったケースがあれば exit 1（`ok` だけなら期待どおり）。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)" || exit 1
detector="$here/tool-cooldown.sh"

source "$here/../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/../githooks/lib/cases-allowlist.sh" || exit 1
work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

heading='^tool-cooldown: .* 日経っていない$'
index="$work/index"
long_ago='2000-01-01T00:00:00Z'

# 今から $1 日前の pubtime を、index と同じ書き方で出す。
#
# $1 日数
days_ago() {
  jq -rn --argjson days "$1" 'now - $days * 86400 | floor | todate'
}

# 偽の index と渡した設定で検出器を走らせる。
#
# $1 設定ファイル（`-` なら既定の、このリポジトリの .cargo/config.toml）
# $2 以降 検出器へ渡す引数
run_detector() {
  local config="$1"
  shift
  run_with_config TOOL_COOLDOWN_CONFIG "$config" \
    env TOOL_COOLDOWN_INDEX_URL="file://$index" bash "$detector" "$@"
}

# 渡したコマンドを走らせ、標準出力と終了コードから判定を 1 語で出す（`decide`）。標準エラーは捨てる。
#
# $@ 走らせるコマンドと引数（`run_detector` か、それを包んだもの）
verdict_of_command() {
  local output status
  output="$("$@" 2>/dev/null)"
  status=$?
  decide "$output" "$status" "$heading"
}

# 偽の index と渡した設定で検出器を走らせ（`run_detector`）、判定を 1 語で出す（`verdict_of_command`）。
#
# $@ `run_detector` へ渡す引数
verdict_of() {
  verdict_of_command run_detector "$@"
}

fourteen_days="$(publish_age_config_of "$work" 14)"
three_days="$(publish_age_config_of "$work" 3)"
one_day="$(config_of "$work" one.toml $'[registry]\nglobal-min-publish-age = "1 day"\n')"
no_age="$(config_of "$work" no-age.toml $'[registry]\n')"
weeks="$(config_of "$work" weeks.toml $'[registry]\nglobal-min-publish-age = "2 weeks"\n')"
other_table_only="$(config_of "$work" other-table-only.toml $'[registry]\n\n[other]\nglobal-min-publish-age = "0 days"\n')"
other_table_first="$(config_of "$work" other-table-first.toml $'[other]\nglobal-min-publish-age = "0 days"\n\n[registry]\nglobal-min-publish-age = "3 days"\n')"
trailing_comment="$(config_of "$work" trailing-comment.toml $'[registry]\nglobal-min-publish-age = "3 days" # 検知ラグを覆う\n')"
no_spaces="$(config_of "$work" no-spaces.toml $'[registry]\nglobal-min-publish-age="3 days"\n')"
leading_zero="$(config_of "$work" leading-zero.toml $'[registry]\nglobal-min-publish-age = "010 days"\n')"
upper_days="$(config_of "$work" upper-days.toml $'[registry]\nglobal-min-publish-age = "3 DAYS"\n')"

put_index_line "$index" ca/rg/cargo-mutants "{\"name\":\"cargo-mutants\",\"vers\":\"1.0.0\",\"pubtime\":\"$long_ago\"}"
put_index_line "$index" ca/rg/cargo-mutants "{\"name\":\"cargo-mutants\",\"vers\":\"1.1.0\",\"pubtime\":\"$(days_ago 0)\"}"
put_index_line "$index" ca/rg/cargo-mutants "{\"name\":\"cargo-mutants\",\"vers\":\"1.2.0\",\"pubtime\":\"$(days_ago 2)\"}"
put_index_line "$index" ca/rg/cargo-mutants "{\"name\":\"cargo-mutants\",\"vers\":\"1.3.0\",\"pubtime\":\"$(days_ago 4)\"}"
put_index_line "$index" ca/rg/cargo-mutants '{"name":"cargo-mutants","vers":"1.4.0"}'
put_index_line "$index" ca/rg/cargo-mutants '{"name":"cargo-mutants","vers":"1.5.0","pubtime":"昨日"}'
put_index_line "$index" ca/rg/cargo-mutants "{\"name\":\"cargo-mutants\",\"vers\":\"1.6.0\",\"pubtime\":\"$(days_ago 9)\"}"

report pass "$(verdict_of "$fourteen_days" cargo-mutants 1.0.0)" \
  "公開から期間が経った版は通す"
report deny "$(verdict_of "$fourteen_days" cargo-mutants 1.1.0)" \
  "公開から期間が経っていない版は落とす"
report pass "$(verdict_of "$three_days" cargo-mutants 1.3.0)" \
  "期間は設定の日数で決まる（3 days なら 4 日前の版を通す）"
report deny "$(verdict_of "$three_days" cargo-mutants 1.2.0)" \
  "期間は設定の日数で決まる（3 days なら 2 日前の版を落とす）"
report pass "$(verdict_of "$one_day" cargo-mutants 1.2.0)" \
  "単数の 1 day も読む（2 日前の版を通す）"
report pass "$(verdict_of - cargo-mutants 1.0.0)" \
  "設定を差し替えなければ、このリポジトリの .cargo/config.toml を読む（古い版は通す）"
report deny "$(verdict_of - cargo-mutants 1.1.0)" \
  "設定を差し替えなければ、このリポジトリの .cargo/config.toml を読む（公開直後の版は落とす）"
report deny "$(verdict_of "$other_table_first" cargo-mutants 1.2.0)" \
  "[registry] の前に別のテーブルの同じキーがあっても [registry] の値を使う（3 days なら 2 日前の版を落とす）"
report deny "$(verdict_of "$trailing_comment" cargo-mutants 1.2.0)" \
  "値の後ろのコメントを読み飛ばす（3 days なら 2 日前の版を落とす）"
report deny "$(verdict_of "$no_spaces" cargo-mutants 1.2.0)" \
  "= の前後に空白が無くても読む（3 days なら 2 日前の版を落とす）"
report deny "$(verdict_of "$leading_zero" cargo-mutants 1.6.0)" \
  "0 始まりの日数を 10 進数で読む（010 days なら 9 日前の版を落とす）"

# 設定の `[registry]` の `global-min-publish-age` を日数として読めないときの理由の行の、設定ファイルのパスより後ろの正規表現。
unreadable_age_reason=' の \[registry\] の global-min-publish-age を "N days" として 1 つ読めない$'

run_unavailable_case '^tool-cooldown: cargo-mutants 9\.9\.9 が index に無い$' \
  "index に無い版は exit 2（通さない）" run_detector "$fourteen_days" cargo-mutants 9.9.9
run_unavailable_case '^tool-cooldown: cargo-mutants 1\.4\.0 の pubtime が無い・読めない$' \
  "pubtime を持たない版は exit 2（通さない）" run_detector "$fourteen_days" cargo-mutants 1.4.0
run_unavailable_case '^tool-cooldown: cargo-mutants 1\.5\.0 の pubtime が無い・読めない$' \
  "pubtime が日時として読めない版は exit 2（通さない）" run_detector "$fourteen_days" cargo-mutants 1.5.0
run_unavailable_case "^tool-cooldown: $(literal_ere_of "$no_age")$unreadable_age_reason" \
  "設定に global-min-publish-age が無ければ exit 2（通さない）" run_detector "$no_age" cargo-mutants 1.0.0
run_unavailable_case "^tool-cooldown: $(literal_ere_of "$other_table_only")$unreadable_age_reason" \
  "global-min-publish-age が [registry] に無く別のテーブルにだけあれば exit 2（通さない）" \
  run_detector "$other_table_only" cargo-mutants 1.0.0
run_unavailable_case "^tool-cooldown: $(literal_ere_of "$weeks")$unreadable_age_reason" \
  "日数でない書き方（2 weeks）は exit 2（通さない）" run_detector "$weeks" cargo-mutants 1.0.0
nocasematch_label="BASHOPTS で nocasematch を受け継いで呼んでも、大文字の 3 DAYS を日数として読まず exit 2（4 日前の版を通さない）"
if nocasematch_inherited_from_bashopts; then
  run_unavailable_case "^tool-cooldown: $(literal_ere_of "$upper_days")$unreadable_age_reason" "$nocasematch_label" \
    run_with_config TOOL_COOLDOWN_CONFIG "$upper_days" \
    env TOOL_COOLDOWN_INDEX_URL="file://$index" BASHOPTS=nocasematch bash "$detector" cargo-mutants 1.3.0
else
  report_skipped_nocasematch_cases "$nocasematch_label"
fi
run_unavailable_case "^tool-cooldown: $(literal_ere_of "$work/missing.toml") を読めない\$" \
  "設定ファイルが無ければ exit 2（通さない）" run_detector "$work/missing.toml" cargo-mutants 1.0.0
run_unavailable_case "^tool-cooldown: no-such-crate の版の一覧を $(literal_ere_of "file://$index") から読めない\$" \
  "index にその crate のファイルが無ければ exit 2（通さない）" run_detector "$fourteen_days" no-such-crate 1.0.0
run_unavailable_case '^tool-cooldown: 使い方: tool-cooldown\.sh <crate> <版>$' \
  "版を渡さなければ exit 2（通さない）" run_detector "$fourteen_days" cargo-mutants

# 名前の長さごとの、sparse index のパスの組み方。パスを読み違えると index が読めず broken になる。
cases_before=$cases_reported
while IFS='|' read -r crate path label; do
  put_index_line "$index" "$path" "{\"name\":\"$crate\",\"vers\":\"1.0.0\",\"pubtime\":\"$long_ago\"}"
  report pass "$(verdict_of "$fourteen_days" "$crate" 1.0.0)" "$label"
done <<'PATHS'
a|1/a|名前が 1 文字なら 1/<名前> を読む
cc|2/cc|名前が 2 文字なら 2/<名前> を読む
syn|3/s/syn|名前が 3 文字なら 3/<先頭 1 文字>/<名前> を読む
serde|se/rd/serde|名前が 4 文字以上なら <先頭 2 文字>/<3〜4 文字目>/<名前> を読む
Inflector|in/fl/inflector|大文字を含む名前は小文字にしたパスを読む
PATHS
report_cases_ran PATHS "$cases_before"

# パイプの容量を超える版の一覧。many-versions は版の一覧が、wide-entry はその版の 1 行が、引数 1 つの上限も超える。
# garbled は JSON として読める 0.9.0 の行をパイプの容量を超えるまで並べ、最後の行を JSON でなくする。

# ページが 4KiB の Linux が引数 1 つ・環境変数 1 つに許すバイト数（MAX_ARG_STRLEN = ページの 32 倍。終わりの NUL を含む）。
single_argument_max_bytes=131072

# バイト数を `single_argument_max_bytes` と比べて、超えれば `上限を超える`、超えなければ `上限以下` を出す。
#
# $1 比べるバイト数（`wc -c` の出力のように前後に空白があってもよい）
bytes_against_single_argument_max_of() {
  if [ "$(($1))" -gt "$single_argument_max_bytes" ]; then
    echo 上限を超える
    return 0
  fi
  echo 上限以下
}

garbled_line="{\"name\":\"garbled\",\"vers\":\"0.9.0\",\"pubtime\":\"$long_ago\"}"
printf -v wide_key '%*s' "$((single_argument_max_bytes + 1))" ''
wide_key="${wide_key// /f}"

put_index_line "$index" ma/ny/many-versions \
  "$(lines_past_pipe_capacity "{\"name\":\"many-versions\",\"vers\":\"0.9.0\",\"pubtime\":\"$long_ago\"}")"
put_index_line "$index" ma/ny/many-versions "{\"name\":\"many-versions\",\"vers\":\"1.0.0\",\"pubtime\":\"$long_ago\"}"
put_index_line "$index" ma/ny/many-versions "{\"name\":\"many-versions\",\"vers\":\"1.1.0\",\"pubtime\":\"$(days_ago 0)\"}"
put_index_line "$index" wi/de/wide-entry \
  "{\"name\":\"wide-entry\",\"vers\":\"1.0.0\",\"features\":{\"$wide_key\":[]},\"pubtime\":\"$long_ago\"}"
put_index_line "$index" ga/rb/garbled "{\"name\":\"garbled\",\"vers\":\"1.0.0\",\"pubtime\":\"$long_ago\"}"
put_index_line "$index" ga/rb/garbled \
  "$(repeated_lines_of "$((pipe_capacity_bytes / ${#garbled_line} + 1))" "$garbled_line")"
put_index_line "$index" ga/rb/garbled 'not json'

many_versions_bytes="$(wc -c <"$index/ma/ny/many-versions")"
wide_entry_bytes="$(wc -c <"$index/wi/de/wide-entry")"
garbled_bytes="$(wc -c <"$index/ga/rb/garbled")"
index_sizes="$(bytes_against_pipe_capacity_of "$many_versions_bytes") $(bytes_against_pipe_capacity_of "$wide_entry_bytes")"
index_sizes+=" $(bytes_against_pipe_capacity_of "$garbled_bytes")"
index_sizes+=" $(bytes_against_single_argument_max_of "$many_versions_bytes")"
index_sizes+=" $(bytes_against_single_argument_max_of "$wide_entry_bytes")"
report "容量を超える 容量を超える 容量を超える 上限を超える 上限を超える" "$index_sizes" \
  "many-versions・wide-entry・garbled がパイプの容量を超え、many-versions・wide-entry は引数 1 つの上限も超える"

past_capacity_premise=no
here_string_readable_without_temp_files "$(lines_past_pipe_capacity xxxx)" || past_capacity_premise=yes

# 一時ファイルを書けなくして（`run_with_unwritable_temp_files`）検出器を走らせ（`run_detector`）、判定を期待と照らして
# `report` する。`past_capacity_premise` が yes でなければ、走らせずに飛ばしたことを `skip` の行で出す。
#
# $1 表に書かれた期待
# $2 ケース名
# $3 以降 `run_detector` へ渡す引数
report_with_unwritable_temp_files() {
  local expected="$1" label="$2"
  shift 2
  if [ "$past_capacity_premise" != yes ]; then
    report_skipped_cases '一時ファイルを書けない bash で、パイプの容量を超える here-string が落ちる、が成り立たない' \
      "$label"
    return 0
  fi
  report "$expected" "$(verdict_of_command run_with_unwritable_temp_files run_detector "$@")" "$label"
}

report_with_unwritable_temp_files pass \
  "版の一覧がパイプの容量を超え、一時ファイルを書けなくても、期間が経った版は通す" \
  "$fourteen_days" many-versions 1.0.0
report_with_unwritable_temp_files deny \
  "版の一覧がパイプの容量を超え、一時ファイルを書けなくても、期間が経っていない版は落とす" \
  "$fourteen_days" many-versions 1.1.0
report_with_unwritable_temp_files pass \
  "その版の 1 行がパイプの容量を超え、一時ファイルを書けなくても、期間が経った版は通す" \
  "$fourteen_days" wide-entry 1.0.0

report pass "$(verdict_of "$fourteen_days" many-versions 1.0.0)" \
  "版の一覧がパイプの容量を超えても、期間が経った版は通す"
report deny "$(verdict_of "$fourteen_days" many-versions 1.1.0)" \
  "版の一覧がパイプの容量を超えても、期間が経っていない版は落とす"
report pass "$(verdict_of "$fourteen_days" wide-entry 1.0.0)" \
  "その版の 1 行がパイプの容量を超えても、期間が経った版は通す"
run_unavailable_case '^tool-cooldown: garbled の版の一覧を JSON として読めない$' \
  "パイプの容量を超える版の一覧の最後の行が JSON でなければ、その前に期間が経った版があっても exit 2（通さない）" \
  run_detector "$fourteen_days" garbled 1.0.0

exit "$cases_failed"
