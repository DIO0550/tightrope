#!/usr/bin/env bash
#
# `clippy-config-cases.sh` の判定表の判定表。件数を数える補助(awk・`grep -c`)が件数を確かめられないとき、
# T4・T5・T7 が件数を `なし` と読まないか、wc が件数を空白で詰めて出すとき、T4・T7 が本来の答えと読めるかを確かめる。
# あわせて、落ちる grep を置く補助(`cases-fixtures.sh`)が置いたものが、`-c` を受けたときに出すものと終了コード、
# `-c` を含まない引数を本物の grep に渡すかを確かめる。
#
# 使い方: bash harness/githooks/lib/clippy-config-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `harness/githooks/lib/clippy-config-cases.sh`・`.claude/hooks/lib/cases-report.sh`・
# `.claude/hooks/lib/cases-fixtures.sh`・根の Cargo.toml / Cargo.lock・crates/*/Cargo.toml を元と同じ相対パスで写し、
# `harness/githooks/lib/rust-checks.sh` の代わりに、clippy を走らせずに次の 3 組の見出しを一度に出して終了コード 0 で終わる
# 偽物を置く。どの crate で走らせても同じものを出す。
#   clippy.toml を指す警告(T4 が数える)
#   src/lib.rs を指す `error[E0425]`(T5 が数える)
#   crates/infrastructure/src/probe_00.rs を指す禁止の見出し(I/O を持ってよい crate の T7 が数える)
# 写しの `clippy-config-cases.sh` を、表の 3 列目の組ごとに、その組の偽のプログラムの置き場を PATH の先頭に足して 1 回だけ
# 走らせる(標準エラーは捨て、終了コードは見ない)。
#   awk が落ちる               空白で区切った引数の並びに `-F` を含むなら読めなかったと言って 2 で終わる awk
#                              (`failing_program_path_prefix`。見出しの一覧を作る `-F` の無い awk は本物に渡る)
#   grep -c が件数 0 で落ちる   空白で区切った引数の並びに `-c` を含むなら `0` を出して 2 で終わる grep(`zero_count_failing_program_path_prefix`)
#   wc が件数を空白で詰める     本物の wc の件数の行の前に空白を詰めて 8 文字にして出す wc
#
# 表(`期待|ケース名|組|対象のケース名`)の判定は、その組の写しの出力のうち、行末が「空白 1 つと対象のケース名」の行が
# ちょうど 1 行なら、`ok` の行は 2 つ目の語、`NG` の行は `got=` の値(前後の空白を除く)。その行がちょうど 1 行でなければ
# `該当 <行数> 行`。
#
# 表の後の 3 件は、`grep -c が件数 0 で落ちる` の組で置いた grep と、`failing_program_path_prefix` で `-c` を受けたら
# 落ちるように置いた grep を、PATH から引かずに置いたパスで直に走らせ、`<標準出力の行数> 行 <標準出力> 終了コード <終了コード>`
# を見る(`placed_program_result_of`)。入力は `probe` の 1 行だけのファイル。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'rm -rf "${work:?}"' EXIT

# `<ツリー>` に写しの組を置く。写せなければ 1 を返す。
#
# $1 写す先のツリー
place_copy() {
  local tree="$1" manifest crate
  mkdir -p "$tree/harness/githooks/lib" "$tree/.claude/hooks/lib" || return 1
  cp "$repo_root/harness/githooks/lib/clippy-config-cases.sh" "$tree/harness/githooks/lib/" || return 1
  cp "$repo_root/.claude/hooks/lib/cases-report.sh" "$repo_root/.claude/hooks/lib/cases-fixtures.sh" \
    "$tree/.claude/hooks/lib/" || return 1
  cp "$repo_root/Cargo.toml" "$repo_root/Cargo.lock" "$tree/" || return 1
  for manifest in "$repo_root"/crates/*/Cargo.toml; do
    crate="$(basename "$(dirname "$manifest")")"
    mkdir -p "$tree/crates/$crate" || return 1
    cp "$manifest" "$tree/crates/$crate/" || return 1
  done
  place_program "$tree/harness/githooks/lib/rust-checks.sh" <<'SH'
printf '%s\n' \
  'warning: unknown field `probe`' \
  ' --> clippy.toml:1:1' \
  'error[E0425]: cannot find value `probe` in this scope' \
  ' --> src/lib.rs:1:1' \
  'error: use of a disallowed method `std::fs::read`' \
  ' --> crates/infrastructure/src/probe_00.rs:1:1'
SH
}

# 本物の wc の件数の行の前に空白を詰めて 8 文字にして出す wc を置き、PATH の先頭に足す値を出す。本物の wc が
# 見つからなければ、何も置かずに 1 を返す。
#
# $1 置き場のディレクトリ(その下の `padding-wc-bin/` に置く)
padding_wc_path_prefix() {
  local directory="$1/padding-wc-bin" real_wc
  real_wc="$(type -P wc)" || return 1
  place_program "$directory/wc" <<SH || return 1
count="\$($(printf '%q' "$real_wc") "\$@")" || exit
printf '%8s\n' "\$count"
SH
  printf '%s:' "$directory"
}

# 写しの `clippy-config-cases.sh` を、渡した値を PATH の先頭に足して走らせ、標準出力を返す(標準エラーは捨てる)。
#
# $1 写したツリー
# $2 PATH の先頭に足す値
run_copy() {
  PATH="$2$PATH" bash "$1/harness/githooks/lib/clippy-config-cases.sh" 2>/dev/null
}

# 報告の 1 行から答えを出す。`ok` の行は 2 つ目の語、`NG` の行は `got=` の値(前後の空白を除く)。
#
# $1 報告の行
# $2 その行のケース名
answer_of_line() {
  local line="$1" target="$2" answer rest
  if [[ "$line" == "ok "* ]]; then
    read -r _ answer _ <<<"$line"
    echo "$answer"
    return 0
  fi
  rest="${line#*got=}"
  read -r answer <<<"${rest%"  $target"}"
  echo "$answer"
}

# 出力のうち、行末が「空白 1 つと対象のケース名」の行の答え(`answer_of_line`)を出す。その行がちょうど 1 行でなければ
# `該当 <行数> 行` を出す。
#
# $1 写しの `clippy-config-cases.sh` の出力
# $2 対象のケース名
answer_of_case() {
  local output="$1" target="$2" line matched="" hits=0
  while IFS= read -r line; do
    [[ "$line" == *" $target" ]] || continue
    hits=$((hits + 1))
    matched="$line"
  done <<<"$output"
  if [ "$hits" -ne 1 ]; then
    echo "該当 $hits 行"
    return 0
  fi
  answer_of_line "$matched" "$target"
}

# 置き場に置いた偽のプログラムを、PATH から引かずに置いたパスで直に走らせ、
# `<標準出力の行数> 行 <標準出力> 終了コード <終了コード>` を出す(標準出力は `printf %q` の綴り。空なら `''`。
# 標準エラーは捨てる)。標準出力の行数を数えられないときは何も出さずに 1 を返す。
#
# $1 置き場(置く補助が返した、PATH の先頭に足す値)
# $2 プログラムの名前
# $3 以降 プログラムに渡す引数
placed_program_result_of() {
  local directory="${1%:}" program="$2" stdout_file="$work/placed-program-stdout" status lines
  "$directory/$program" "${@:3}" >"$stdout_file" 2>/dev/null
  status=$?
  lines="$(wc -l <"$stdout_file")" || return 1
  printf '%s 行 %q 終了コード %s\n' "${lines//[[:space:]]/}" "$(<"$stdout_file")" "$status"
}

place_copy "$work/copy" || exit 1
printf 'probe\n' >"$work/grep-input" || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk -F)" || exit 1
zero_count_grep_prefix="$(zero_count_failing_program_path_prefix "$work" grep -c)" || exit 1
padding_wc_prefix="$(padding_wc_path_prefix "$work")" || exit 1
failing_grep_prefix="$(failing_program_path_prefix "$work" grep -c)" || exit 1
failing_awk_output="$(run_copy "$work/copy" "$failing_awk_prefix")"
zero_count_grep_output="$(run_copy "$work/copy" "$zero_count_grep_prefix")"
padding_wc_output="$(run_copy "$work/copy" "$padding_wc_prefix")"

cases_before=$cases_reported
while IFS='|' read -r expected label kind target; do
  [ -n "$label" ] || continue
  case "$kind" in
    'awk が落ちる') output="$failing_awk_output" ;;
    'grep -c が件数 0 で落ちる') output="$zero_count_grep_output" ;;
    'wc が件数を空白で詰める') output="$padding_wc_output" ;;
    *) output="" ;;
  esac
  report "$expected" "$(answer_of_case "$output" "$target")" "$label"
done <<'CASES'
1件|C1 awk が落ちても、grep で数える domain の T5 は probe のコンパイルエラーを 1件 と読む|awk が落ちる|T5 domain の probe の run で、probe のコンパイルエラーが出ない
確かめられない|A1 awk が落ちたら、domain の T4 は clippy.toml を指す警告を なし と読まない|awk が落ちる|T4 domain の probe の run で、clippy.toml を指す警告が出ない
確かめられない|A2 awk が落ちたら、infrastructure の T7 は禁止の見出しを なし と読まない|awk が落ちる|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
1件|C2 grep -c が落ちても、awk で数える domain の T4 は clippy.toml を指す警告を 1件 と読む|grep -c が件数 0 で落ちる|T4 domain の probe の run で、clippy.toml を指す警告が出ない
1件|C3 grep -c が落ちても、awk で数える infrastructure の T7 は禁止の見出しを 1件 と読む|grep -c が件数 0 で落ちる|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
確かめられない|G1 grep -c が件数 0 を出して落ちたら、domain の T5 は probe のコンパイルエラーを なし と読まない|grep -c が件数 0 で落ちる|T5 domain の probe の run で、probe のコンパイルエラーが出ない
1件|W1 wc が件数を空白で詰めても、domain の T4 は clippy.toml を指す警告を 1件 と読む|wc が件数を空白で詰める|T4 domain の probe の run で、clippy.toml を指す警告が出ない
1件|W2 wc が件数を空白で詰めても、infrastructure の T7 は禁止の見出しを 1件 と読む|wc が件数を空白で詰める|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
CASES
report_cases_ran CASES "$cases_before"

report "1 行 0 終了コード 2" "$(placed_program_result_of "$zero_count_grep_prefix" grep -c probe "$work/grep-input")" \
  "Z1 zero_count_failing_program_path_prefix で置いた grep は、-c を受けたら 0 の 1 行を出して 2 で終わる"
report "1 行 1:probe 終了コード 0" "$(placed_program_result_of "$zero_count_grep_prefix" grep -n probe "$work/grep-input")" \
  "Z2 zero_count_failing_program_path_prefix で置いた grep は、-c を含まない引数(-n)なら本物の grep に渡す"
report "0 行 '' 終了コード 2" "$(placed_program_result_of "$failing_grep_prefix" grep -c probe "$work/grep-input")" \
  "F1 failing_program_path_prefix で -c を受けたら落ちるように置いた grep は、-c を受けたら何も出さずに 2 で終わる"

exit "$cases_failed"
