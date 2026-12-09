#!/usr/bin/env bash
#
# `clippy-config-cases.sh` の判定表の判定表。次を確かめる。
#   件数を数える補助(awk・`grep -c`)が件数を確かめられないとき、T4・T5・T7 が件数を `なし` と読まないか
#   wc が件数を空白で詰めて出すとき、T4・T7 が本来の答えと読めるか
#   根の clippy.toml の設定行と照らし合わせられない(根を読む grep が落ちる・根の clippy.toml が無い・crate の設定ファイルを
#   読む grep が落ちる・照らし合わせの `grep -c` が落ちる)とき、T3 が `写してある` と読まないか。照らし合わせられるときは、
#   設定行をすべて含む crate を `写してある`、1 行欠いた crate・設定行の無い crate・根の設定行の末尾を 1 文字欠いた行を
#   持つ crate を `写し漏れ`、根に設定行が無ければ `写してある` と読むか
#   見出しの一覧を作れないとき、ケースを報告せずに 1 で終わるか
# あわせて、落ちる grep を置く補助(`cases-fixtures.sh`)が置いたものが、`-c` を受けたときに出すものと終了コード、
# `-c` を含まない引数を本物の grep に渡すかを確かめる。
#
# 使い方: bash harness/githooks/lib/clippy-config-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `harness/githooks/lib/clippy-config-cases.sh`・`.claude/hooks/lib/cases-report.sh`・
# `.claude/hooks/lib/cases-fixtures.sh`・根の Cargo.toml / Cargo.lock / clippy.toml・crates/*/Cargo.toml と、crates/*/ の
# clippy の設定ファイル(.clippy.toml・clippy.toml のうちあるもの)を元と同じ相対パスで写し、
# `harness/githooks/lib/rust-checks.sh` の代わりに、clippy を走らせずに次の 3 組の見出しを一度に出して終了コード 0 で
# 終わる偽物を置く。どの crate で走らせても同じものを出す。
#   clippy.toml を指す警告(T4 が数える)
#   src/lib.rs を指す `error[E0425]`(T5 が数える)
#   crates/infrastructure/src/probe_00.rs を指す禁止の見出し(I/O を持ってよい crate の T7 が数える)
# 写しは 5 つで、写したものに次の手を加える。crate の設定ファイルは、`clippy-config-cases.sh` と同じ順(.clippy.toml、
# clippy.toml)で元の crate にあるもののうち最初のもの(`crate_config_path_of`)を選び、写しの同じ名前のファイルへ書く。
#   基本の写し                         presentation の設定ファイルから根の設定行 `allow-expect-in-tests = true` を抜く
#   根の clippy.toml が無い写し         根の clippy.toml を消す
#   根の clippy.toml に設定行が無い写し  根の clippy.toml をコメント 1 行と空行 1 行だけにする
#   domain の設定行が無い写し           domain の設定ファイルをコメント 1 行と空行 1 行だけにする
#   domain の設定行の末尾が欠けた写し    domain の設定ファイルの設定行 `allow-expect-in-tests = true` を
#                                      `allow-expect-in-tests = tru` にする
# 写しの `clippy-config-cases.sh` を、表の 3 列目の組ごとに、その組の写しで、その組の偽のプログラムの置き場を PATH の先頭に
# 足して 1 回だけ走らせる(標準エラーは捨てる)。置き場は一時ディレクトリの下に組ごとに分ける(置く補助は置き場の下の
# 決まった名前のディレクトリに置くので、同じ置き場に同じプログラムを置くと、後に置いたものが先のものを上書きする)。
#   awk が落ちる                     基本の写し。空白で区切った引数の並びに `-F` を含むなら読めなかったと言って 2 で終わる awk
#                                    (`failing_program_path_prefix`。置き場は一時ディレクトリ。見出しの一覧を作る `-F` の
#                                    無い awk は本物に渡る)
#   grep -c が件数 0 で落ちる         基本の写し。空白で区切った引数の並びに `-c` を含むなら `0` を出して 2 で終わる grep
#                                    (`zero_count_failing_program_path_prefix`。置き場は一時ディレクトリ)
#   wc が件数を空白で詰める           基本の写し。本物の wc の件数の行の前に空白を詰めて 8 文字にして出す wc(置き場は
#                                    一時ディレクトリ)
#                                    K1・K2 はこの組を借りる(grep -c の組では照らし合わせを確かめられず K2 が `確かめられない` になる)
#   根の設定行を読む grep が落ちる     基本の写し。空白で区切った引数の並びに `-vE` を含むなら読めなかったと言って 2 で終わる
#                                    grep(`failing_program_path_prefix`。置き場は一時ディレクトリの下の `root-settings/`)。
#                                    写しで `-vE` を受ける grep は clippy.toml の設定行を読むものだけで、T3 は根を先に読む
#   domain の設定行を読む grep が落ちる 基本の写し。空白で区切った引数の並びに写しの domain の設定ファイルの絶対パス
#                                    (`pwd -P` で解決したもの)を含むなら読めなかったと言って 2 で終わる grep
#                                    (`failing_program_path_prefix`。置き場は一時ディレクトリの下の `crate-settings/`)。
#                                    写しでそのパスを受ける grep は、T3 が domain の設定行を読むものだけ
#   見出しの一覧を作る awk が落ちる    基本の写し。最後の引数が通常のファイルで、その中に `--> ` を含む行があるなら
#                                    読めなかったと言って 2 で終わる awk(`clippy_output_failing_awk_path_prefix`。置き場は
#                                    一時ディレクトリ)。写しの awk はどれも最後の引数に読むファイルを受け、そのうち
#                                    `--> ` を含む行を持つ clippy の出力を読むのは `headings_of` の awk だけ(ほかの awk が
#                                    読む見出しの一覧と clippy.toml には `--> ` を含む行が無い)
#   根の clippy.toml が無い           根の clippy.toml が無い写し。偽のプログラムを置かない
#   根の clippy.toml に設定行が無い    根の clippy.toml に設定行が無い写し。偽のプログラムを置かない
#   domain の設定行が無い              domain の設定行が無い写し。偽のプログラムを置かない
#   domain の設定行の末尾が欠けた       domain の設定行の末尾が欠けた写し。偽のプログラムを置かない
#
# 表(`期待|ケース名|組|対象のケース名`)の答えは、その組の写しの出力のうち、行末が「空白 1 つと対象のケース名」の行が
# ちょうど 1 行なら、`ok` の行は 2 つ目の語、`NG` の行は `got=` の値(前後の空白を除く)。その行がちょうど 1 行でなければ
# `該当 <行数> 行`。`見出しの一覧を作る awk が落ちる` の組だけは、答えの後ろに ` 終了コード <写しの終了コード>` を足す。
# 偽の rust-checks.sh は I/O を持たない crate の probe のファイルを指す見出しを出さないので、基本の写しはケースを報告すれば
# T1 が NG になって 1 で終わる。`該当 0 行 終了コード 1` は、ケースを 1 件も報告する前に 1 で止まったと読む
# (`該当 0 行 終了コード 0` は、止まったのに成功と読める終わり方)。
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

# crate の clippy の設定ファイルの名前。`clippy-config-cases.sh` の config_names と同じ順に並べる。
crate_config_names=(.clippy.toml clippy.toml)

# ツリーの crate の clippy の設定ファイル(crate_config_names)のうち、最初にあるもののパスを出す。無ければ何も出さずに
# 1 を返す。
#
# $1 ツリー
# $2 crate の名前
crate_config_path_of() {
  local name
  for name in "${crate_config_names[@]}"; do
    [ -f "$1/crates/$2/$name" ] || continue
    echo "$1/crates/$2/$name"
    return 0
  done
  return 1
}

# `<ツリー>` に写しの組を置く。写せなければ 1 を返す。
#
# $1 写す先のツリー
place_copy() {
  local tree="$1" manifest crate name
  mkdir -p "$tree/harness/githooks/lib" "$tree/.claude/hooks/lib" || return 1
  cp "$repo_root/harness/githooks/lib/clippy-config-cases.sh" "$tree/harness/githooks/lib/" || return 1
  cp "$repo_root/.claude/hooks/lib/cases-report.sh" "$repo_root/.claude/hooks/lib/cases-fixtures.sh" \
    "$tree/.claude/hooks/lib/" || return 1
  cp "$repo_root/Cargo.toml" "$repo_root/Cargo.lock" "$repo_root/clippy.toml" "$tree/" || return 1
  for manifest in "$repo_root"/crates/*/Cargo.toml; do
    crate="$(basename "$(dirname "$manifest")")"
    mkdir -p "$tree/crates/$crate" || return 1
    cp "$manifest" "$tree/crates/$crate/" || return 1
    for name in "${crate_config_names[@]}"; do
      [ -f "$repo_root/crates/$crate/$name" ] || continue
      cp "$repo_root/crates/$crate/$name" "$tree/crates/$crate/" || return 1
    done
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

# 最後の引数が通常のファイルで、その中に `--> ` を含む行(clippy の出力の、見出しが指す位置の行)があれば読めなかったと
# 言って 2 で終わり、それ以外は本物の awk に渡す awk を置き、PATH の先頭に足す値を出す。本物の awk が見つからなければ、
# 何も置かずに 1 を返す。
#
# $1 置き場のディレクトリ(その下の `clippy-output-failing-awk-bin/` に置く)
clippy_output_failing_awk_path_prefix() {
  local directory="$1/clippy-output-failing-awk-bin" real_awk
  real_awk="$(type -P awk)" || return 1
  place_program "$directory/awk" <<SH || return 1
[ "\$#" -gt 0 ] || exec $(printf '%q' "$real_awk")
input="\${!#}"
[ -f "\$input" ] || exec $(printf '%q' "$real_awk") "\$@"
while IFS= read -r line || [ -n "\$line" ]; do
  [[ "\$line" == *'--> '* ]] || continue
  echo 'awk: cannot open' >&2
  exit 2
done <"\$input"
exec $(printf '%q' "$real_awk") "\$@"
SH
  printf '%s:' "$directory"
}

# 写しの `clippy-config-cases.sh` を、渡した値を PATH の先頭に足して走らせ、標準出力を返す(標準エラーは捨てる)。
# 終了コードは写しのもの。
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

presentation_config="$(crate_config_path_of "$repo_root" presentation)" || exit 1
domain_source_config="$(crate_config_path_of "$repo_root" domain)" || exit 1
domain_config_name="$(basename "$domain_source_config")" || exit 1
place_copy "$work/copy" || exit 1
grep -vxF -- 'allow-expect-in-tests = true' "$presentation_config" \
  >"$work/copy/crates/presentation/$(basename "$presentation_config")" || exit 1
place_copy "$work/no-root-config" || exit 1
rm "$work/no-root-config/clippy.toml" || exit 1
place_copy "$work/no-root-settings" || exit 1
printf '# 設定行の無い根の clippy.toml\n\n' >"$work/no-root-settings/clippy.toml" || exit 1
place_copy "$work/no-crate-settings" || exit 1
printf '# 設定行の無い domain の設定ファイル\n\n' >"$work/no-crate-settings/crates/domain/$domain_config_name" || exit 1
place_copy "$work/truncated-crate-setting" || exit 1
sed 's/^allow-expect-in-tests = true$/allow-expect-in-tests = tru/' "$domain_source_config" \
  >"$work/truncated-crate-setting/crates/domain/$domain_config_name" || exit 1
domain_config="$(CDPATH= cd -- "$work/copy/crates/domain" && pwd -P)/$domain_config_name" || exit 1
printf 'probe\n' >"$work/grep-input" || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk -F)" || exit 1
zero_count_grep_prefix="$(zero_count_failing_program_path_prefix "$work" grep -c)" || exit 1
padding_wc_prefix="$(padding_wc_path_prefix "$work")" || exit 1
failing_grep_prefix="$(failing_program_path_prefix "$work" grep -c)" || exit 1
failing_root_settings_grep_prefix="$(failing_program_path_prefix "$work/root-settings" grep -vE)" || exit 1
failing_headings_awk_prefix="$(clippy_output_failing_awk_path_prefix "$work")" || exit 1
failing_crate_settings_grep_prefix="$(failing_program_path_prefix "$work/crate-settings" grep "$domain_config")" || exit 1
failing_awk_output="$(run_copy "$work/copy" "$failing_awk_prefix")"
zero_count_grep_output="$(run_copy "$work/copy" "$zero_count_grep_prefix")"
padding_wc_output="$(run_copy "$work/copy" "$padding_wc_prefix")"
failing_root_settings_grep_output="$(run_copy "$work/copy" "$failing_root_settings_grep_prefix")"
no_root_config_output="$(run_copy "$work/no-root-config" "")"
no_root_settings_output="$(run_copy "$work/no-root-settings" "")"
failing_crate_settings_grep_output="$(run_copy "$work/copy" "$failing_crate_settings_grep_prefix")"
no_crate_settings_output="$(run_copy "$work/no-crate-settings" "")"
truncated_crate_setting_output="$(run_copy "$work/truncated-crate-setting" "")"
failing_headings_awk_output="$(run_copy "$work/copy" "$failing_headings_awk_prefix")"
failing_headings_awk_status=$?

cases_before=$cases_reported
while IFS='|' read -r expected label kind target; do
  [ -n "$label" ] || continue
  status_suffix=""
  case "$kind" in
    'awk が落ちる') output="$failing_awk_output" ;;
    'grep -c が件数 0 で落ちる') output="$zero_count_grep_output" ;;
    'wc が件数を空白で詰める') output="$padding_wc_output" ;;
    '根の設定行を読む grep が落ちる') output="$failing_root_settings_grep_output" ;;
    '根の clippy.toml が無い') output="$no_root_config_output" ;;
    '根の clippy.toml に設定行が無い') output="$no_root_settings_output" ;;
    'domain の設定行を読む grep が落ちる') output="$failing_crate_settings_grep_output" ;;
    'domain の設定行が無い') output="$no_crate_settings_output" ;;
    'domain の設定行の末尾が欠けた') output="$truncated_crate_setting_output" ;;
    '見出しの一覧を作る awk が落ちる')
      output="$failing_headings_awk_output"
      status_suffix=" 終了コード $failing_headings_awk_status"
      ;;
    *) output="" ;;
  esac
  report "$expected" "$(answer_of_case "$output" "$target")$status_suffix" "$label"
done <<'CASES'
1件|C1 awk が落ちても、grep で数える domain の T5 は probe のコンパイルエラーを 1件 と読む|awk が落ちる|T5 domain の probe の run で、probe のコンパイルエラーが出ない
確かめられない|A1 awk が落ちたら、domain の T4 は clippy.toml を指す警告を なし と読まない|awk が落ちる|T4 domain の probe の run で、clippy.toml を指す警告が出ない
確かめられない|A2 awk が落ちたら、infrastructure の T7 は禁止の見出しを なし と読まない|awk が落ちる|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
1件|C2 grep -c が落ちても、awk で数える domain の T4 は clippy.toml を指す警告を 1件 と読む|grep -c が件数 0 で落ちる|T4 domain の probe の run で、clippy.toml を指す警告が出ない
1件|C3 grep -c が落ちても、awk で数える infrastructure の T7 は禁止の見出しを 1件 と読む|grep -c が件数 0 で落ちる|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
確かめられない|G1 grep -c が件数 0 を出して落ちたら、domain の T5 は probe のコンパイルエラーを なし と読まない|grep -c が件数 0 で落ちる|T5 domain の probe の run で、probe のコンパイルエラーが出ない
1件|W1 wc が件数を空白で詰めても、domain の T4 は clippy.toml を指す警告を 1件 と読む|wc が件数を空白で詰める|T4 domain の probe の run で、clippy.toml を指す警告が出ない
1件|W2 wc が件数を空白で詰めても、infrastructure の T7 は禁止の見出しを 1件 と読む|wc が件数を空白で詰める|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
確かめられない|R1 根の設定行を読む grep が落ちたら、domain の T3 は 写してある と読まない|根の設定行を読む grep が落ちる|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
確かめられない|R2 根の clippy.toml が無ければ、domain の T3 は 写してある と読まない|根の clippy.toml が無い|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
確かめられない|R3 照らし合わせの grep -c が件数 0 を出して落ちたら、domain の T3 は 写してある と読まない|grep -c が件数 0 で落ちる|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
確かめられない|R4 domain の設定行を読む grep が落ちたら、domain の T3 は 写してある・写し漏れ と読まない|domain の設定行を読む grep が落ちる|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
該当 0 行 終了コード 1|H1 見出しの一覧を作る awk が落ちたら、domain の T4 を なし と報告せずに 1 で終わる|見出しの一覧を作る awk が落ちる|T4 domain の probe の run で、clippy.toml を指す警告が出ない
該当 0 行 終了コード 1|H2 見出しの一覧を作る awk が落ちたら、infrastructure の T7 を なし と報告せずに 1 で終わる|見出しの一覧を作る awk が落ちる|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
写してある|K1 根の設定行を読めれば、設定行をすべて含む domain の T3 は 写してある と読む|wc が件数を空白で詰める|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
写し漏れ|K2 根の設定行を 1 行欠いた presentation の T3 は 写し漏れ と読む|wc が件数を空白で詰める|T3 I/O を持たない presentation の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
写してある|K3 根の clippy.toml に設定行が無ければ、domain の T3 は 写してある と読む|根の clippy.toml に設定行が無い|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
写し漏れ|K4 設定行の無い domain の T3 は 写し漏れ と読む|domain の設定行が無い|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
写し漏れ|K5 根の設定行の末尾を 1 文字欠いた行を持つ domain の T3 は 写し漏れ と読む|domain の設定行の末尾が欠けた|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
CASES
report_cases_ran CASES "$cases_before"

report "1 行 0 終了コード 2" "$(placed_program_result_of "$zero_count_grep_prefix" grep -c probe "$work/grep-input")" \
  "Z1 zero_count_failing_program_path_prefix で置いた grep は、-c を受けたら 0 の 1 行を出して 2 で終わる"
report "1 行 1:probe 終了コード 0" "$(placed_program_result_of "$zero_count_grep_prefix" grep -n probe "$work/grep-input")" \
  "Z2 zero_count_failing_program_path_prefix で置いた grep は、-c を含まない引数(-n)なら本物の grep に渡す"
report "0 行 '' 終了コード 2" "$(placed_program_result_of "$failing_grep_prefix" grep -c probe "$work/grep-input")" \
  "F1 failing_program_path_prefix で -c を受けたら落ちるように置いた grep は、-c を受けたら何も出さずに 2 で終わる"

exit "$cases_failed"
