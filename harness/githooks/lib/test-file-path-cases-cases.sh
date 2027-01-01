#!/usr/bin/env bash
#
# <根> の下の `*.rs` を awk へ渡す走査の判定表(`test-file-path-cases.sh`)の判定表。`xargs` の関数を定義する印の下で走らせても、F9 が
# 置いた偽の `xargs` が自分を起こし続けず、F9 が根の下の `*.rs` をすべて読んだと照らすかを確かめる。F9 が置いた偽の `xargs` から
# `-r` を拒む行を消した写しで、`test-file-path-cases.sh` が落ちるかも確かめる。実装の `xargs` に、空の入力でコマンドを走らせない選択肢を
# `-r` と違う綴り・並びで足した写しで、`test-file-path-cases.sh` が落ちるかも確かめ、`-0` と同じ働きの選択肢・選択肢の終わりの印を
# 足した写しでは落ちないかも確かめる。
#
# 使い方: bash harness/githooks/lib/test-file-path-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# R1〜R3 は写しを作らず、本物の `test-file-path-cases.sh` を、自分を起こし続けるスクリプトを止める印(`cases-fixtures.sh` の
# `place_self_call_stopper`)に `xargs` を渡して、`command` で素通しする関数 `xargs` も定義させた印を `run_with_self_call_stopper` で
# `BASH_ENV` に渡して 1 回走らせる。同じ下で `cases-fixtures.sh` を読んだ bash に、関数 `xargs` が見えるかも見る。印は `BASH_ENV` を読まない `/bin/sh` の偽物を止めないので、下の CPU 時間の上限を掛ける。
#
# D1・DS1 は、`harness/githooks/lib` と `.claude/hooks/lib` の `*.sh` を `cases-fixtures.sh` の `place_script_dir_copies` で
# `$work/D1` の下へ写し、写しの `test-file-path-cases.sh` を、本物から F9 が置く偽の `xargs` の `-r` を拒む行を sed で消したものに
# 置き換える。写しの `test-file-path-cases.sh` は、関数を export しないサブシェルで 1 回走らせる。
#
# D2〜D8 は、D1 と同じ `*.sh` を `place_script_dir_copies` で `$work/D<n>` の下へ写し、写しの `test-file-path.sh` を、本物の
# `    xargs -0 sh -c ` で始まる行の `-0` をケースごとの選択肢の並びに sed で置き換えたものにする(実装のその行を変えたら sed の式も直す)。
# 写しの `test-file-path-cases.sh` は本物のまま、関数を export しないサブシェルで 1 回走らせ、`NG` になったケースのケース ID(ケース名の先頭の語)の
# 並びと終了コードだけを照らす。そのサブシェルでは PATH の先頭に、GNU の `xargs` の長い選択肢(`--null` と `--no-run-if-empty`、その略記)を
# 短い形(`-0`・`-r`)に直してから本物の `xargs` へ渡す偽の `xargs` を置き、ホストの `xargs` が長い選択肢を受け付けなくても(macOS・BSD)
# D2〜D8 の答えが変わらないようにする。写しの F9・F12 が置く偽の `xargs` は、その上に置かれて元の綴りの引数を照らし、この偽の `xargs` へ渡す。
#
# R1〜R3 と D1〜D8 は CPU 時間の上限(`cpu_seconds` 秒)を掛けたサブシェルで走らせ、その中で走らせたものの標準エラーは捨てる(R1・R3 で印を
# 渡す `run_with_self_call_stopper` はそのサブシェルの外で走るので、それが標準エラーへ出すものは捨てない)。掛けられなければサブシェルは理由を
# 標準エラーへ出し、何も走らせずに 3 で終わる。そのとき出力は空で、R1(`該当 0 行`)・R3(空)・D1(`終了コード 3・NG 0 行`)・
# D2〜D8(`終了コード 3・NG のケース 無し`)が `NG` になって 1 で終わり、R2 は記録が空のまま `ok`、DS1 は `ok` と出る。
#
# C1・C2 は `run_under_cpu_limit` を直に呼び、その標準エラーをファイルへ受けて照らす。C2 は `cpu_seconds` を数でない値にしたサブシェルで呼び、
# 標準エラーの最後の行を照らす(その前の行には bash の `ulimit` が出すものが出る)。`cpu_seconds` 秒の上限を掛けられないときは、C1 も
# `NG` になり、C2 は `ok` と出る。
#
# ケース
# - R1: F9 の行が照らした答えは `0:2`
# - R2: 印の記録に名前が無く(`cases-fixtures.sh` の `self_called_programs_of` が `無し` を出す)、偽の `xargs` は自分を起こし続けない。
#   偽の `xargs` が bash のまま `command -v` で本物を引く形に戻すと、記録に `xargs` が入り落ちる。偽の `xargs` が `/bin/sh` で
#   `command -v` で本物を引く形なら、印を読まないので R2 は落ちず、R1 だけが落ちる
# - R3: 同じ印の下で `cases-fixtures.sh` を読んだ bash には、関数 `xargs` が見える(R1・R2 が関数の効いた下で走ったことの対照)
# - D1: 写しの `test-file-path-cases.sh` は、`NG` の行を 2 行出して 1 で終わる
# - DS1: D1 の写しの `test-file-path-cases.sh` は、本物から、F9 が偽の `xargs` を置く行(`xargs_without_r_prefix=` で始まる行)の
#   後の `    -r) exit 1 ;;` の行だけを消したもの(D1 の対照)
# - D2: 実装の `xargs` を `xargs -0r` にした写しの `test-file-path-cases.sh` に期待するのは、F12 を `NG` にして 1 で終わること
# - D3: 実装の `xargs` を `xargs --no-run-if-empty -0` にした写しの `test-file-path-cases.sh` に期待するのは、F12 を `NG` にして
#   1 で終わること
# - D4: 実装の `xargs` を `xargs -r -0` にした写しの `test-file-path-cases.sh` に期待するのは、F9 と F12 を `NG` にして 1 で終わること
# - D5: 実装の `xargs` を `xargs -0 -r` にした写しの `test-file-path-cases.sh` に期待するのは、F9 と F12 を `NG` にして 1 で終わること
# - D6: 実装の `xargs` を `xargs -0 --no`(GNU の `xargs` では `--no-run-if-empty` の略記)にした写しの `test-file-path-cases.sh` に
#   期待するのは、F12 を `NG` にして 1 で終わること
# - D7: 実装の `xargs` を `xargs --null` にした写しの `test-file-path-cases.sh` に期待するのは、どのケースも `NG` にせず 0 で終わること
# - D8: 実装の `xargs` を `xargs -0 --` にした写しの `test-file-path-cases.sh` に期待するのは、どのケースも `NG` にせず 0 で終わること
# - C1: `run_under_cpu_limit` は、`cpu_seconds` 秒をソフトとハードの上限に掛けてコマンドを走らせ、その標準出力と終了コードを返し、標準エラーを捨てる
# - C2: `cpu_seconds` が数でなければ、`run_under_cpu_limit` はコマンドを走らせずに、理由を標準エラーの最後の行に出して 3 を返す
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# R1〜R3 と D1〜D8 を走らせるサブシェルに掛ける CPU 時間の上限(秒)。
cpu_seconds=5

r1_label='R1 xargs の関数を定義する印の下で走らせても、test-file-path-cases.sh の F9 は根の下の *.rs をすべて読んだと照らす'
r2_label='R2 xargs の関数を定義する印の下で走らせても、test-file-path-cases.sh の偽の xargs は自分を起こし続けない'
r3_label='R3 xargs の関数を定義する印の下で cases-fixtures.sh を読んだ bash には、関数 xargs が見える'
f9_label='F9 xargs が -r を受け付けなくても、根の下の *.rs をすべて読む'
d1_label='D1 F9 の偽の xargs から -r を拒む行を消した写しの test-file-path-cases.sh は、NG の行を 2 行出して 1 で終わる'
ds1_label='DS1 D1 の写しの test-file-path-cases.sh は、本物から、F9 が偽の xargs を置く行(xargs_without_r_prefix= で始まる行)の後の -r) exit 1 ;; の行だけを消したもの'
d2_label='D2 実装の xargs を xargs -0r にした写しの test-file-path-cases.sh は、F12 を NG にして 1 で終わる'
d3_label='D3 実装の xargs を xargs --no-run-if-empty -0 にした写しの test-file-path-cases.sh は、F12 を NG にして 1 で終わる'
d4_label='D4 実装の xargs を xargs -r -0 にした写しの test-file-path-cases.sh は、F9 と F12 を NG にして 1 で終わる'
d5_label='D5 実装の xargs を xargs -0 -r にした写しの test-file-path-cases.sh は、F9 と F12 を NG にして 1 で終わる'
d6_label='D6 実装の xargs を xargs -0 --no にした写しの test-file-path-cases.sh は、F12 を NG にして 1 で終わる'
d7_label='D7 実装の xargs を xargs --null にした写しの test-file-path-cases.sh は、どのケースも NG にせず 0 で終わる'
d8_label='D8 実装の xargs を xargs -0 -- にした写しの test-file-path-cases.sh は、どのケースも NG にせず 0 で終わる'
c1_label='C1 run_under_cpu_limit は、cpu_seconds 秒をソフトとハードの上限に掛けてコマンドを走らせ、標準出力と終了コードを返し、標準エラーを捨てる'
c2_label='C2 run_under_cpu_limit は、cpu_seconds が数でなければ、コマンドを走らせずに理由を標準エラーの最後に出して 3 を返す'

# `harness/githooks/lib` と `.claude/hooks/lib` の `*.sh` を `place_script_dir_copies` で渡した写しの根の下へ写し、写しの `test-file-path.sh` を、
# 本物の `    xargs -0 sh -c ` で始まる行の `-0` を渡した選択肢の並びに置き換えたものにして、写しの `test-file-path-cases.sh` を、
# 長い選択肢を短い形に直す偽の `xargs`(下)を PATH の先頭に置いた下で `run_under_cpu_limit` で 1 回走らせる。偽の `xargs` は写しの根の
# `xargs-with-short-options/` に置き、コマンドより前の引数のうち、`--nu` 以上の長さで `--null` の先頭と一致するものを `-0` に、`--no` 以上の
# 長さで `--no-run-if-empty` の先頭と一致するものを `-r` に直し(`--` と、`-` で始まらない最初の引数から後ろは直さない)、置いた時点の
# PATH で見つかる本物の `xargs` へ exec する。答えは `終了コード <n>・NG のケース <ケース ID の並び>` の 1 行で、ケース ID は `NG ` で始まる行の
# ケース名(空白 2 つの後ろ)の先頭の語で、それを出力の順に空白でつなぐ。`NG ` で始まる行が無ければケース ID の並びを `無し` にする。写せなければ
# 何も出さずに 1 を返す。
#
# $1 写しの根
# $2 `-0` に代える選択肢の並び(sed の置き換えの文字列に入るので、`/`・`&`・`\` を含めない)
broken_implementation_table_answer_of() {
  local short_options_xargs_prefix output status line label case_ids=()
  place_script_dir_copies "$repo_root" "$1" harness/githooks/lib .claude/hooks/lib || return 1
  LC_ALL=C sed "s/^    xargs -0 sh -c /    xargs $2 sh -c /" "$here/test-file-path.sh" \
    >"$1/harness/githooks/lib/test-file-path.sh" || return 1
  short_options_xargs_prefix="$(intercepting_program_path_prefix_in "$1/xargs-with-short-options" xargs <<'SH'
translating=yes
for argument in "$@"; do
  shift
  if [ "$translating" = yes ]; then
    case "$argument" in
      --) translating=no ;;
      --nu* | --no*)
        [[ --null != "$argument"* ]] || argument=-0
        [[ --no-run-if-empty != "$argument"* ]] || argument=-r
        ;;
      -*) ;;
      *) translating=no ;;
    esac
  fi
  set -- "$@" "$argument"
done
SH
)" || return 1
  output="$(
    PATH="$short_options_xargs_prefix$PATH"
    run_under_cpu_limit bash "$1/harness/githooks/lib/test-file-path-cases.sh"
  )"
  status=$?
  while IFS= read -r line; do
    [[ "$line" == 'NG '* ]] || continue
    label="${line##*  }"
    case_ids+=("${label%% *}")
  done <<<"$output"
  [ "${#case_ids[@]}" -gt 0 ] || case_ids=(無し)
  echo "終了コード $status・NG のケース ${case_ids[*]}"
}

# CPU 時間の上限(`cpu_seconds` 秒)を掛けたサブシェルで、渡したコマンドを渡した引数のまま走らせる(標準エラーは捨てる)。終了コードは
# そのコマンドのもの。上限を掛けられなければ、コマンドを走らせず、何も出力せずに理由を標準エラーへ出して 3 を返す。
#
# $1   コマンド
# $2.. コマンドに渡す引数
run_under_cpu_limit() {
  (
    if ! ulimit -t "$cpu_seconds"; then
      printf 'CPU 時間の上限(%s 秒)を掛けられない\n' "$cpu_seconds" >&2
      exit 3
    fi
    "$@" 2>/dev/null
  )
}

# 2 つのファイルの違いを `diff -U0` で読み、違いのまとまりごとに、その前に `xargs_without_r_prefix=` で始まる行があれば
# `xargs_without_r_prefix=` だけ(行の残りは出さない)と、消えた行(先頭に `-`)・足された行(先頭に `+`)を、`,` でつないだ 1 行を
# 出す。違いが無ければ `無し`、比べられなければ `比べられない`。
#
# $1 元のファイル
# $2 照らすファイル
differing_lines_of() {
  local heading='xargs_without_r_prefix=' differences
  differences="$(LC_ALL=C diff -U0 -F "^$heading" -- "$1" "$2" 2>/dev/null)"
  case "$?" in
    0) echo 無し; return 0 ;;
    1) ;;
    *) echo 比べられない; return 0 ;;
  esac
  LC_ALL=C sed -n -e '1,2d' -e "/^@@ [^@]* @@ $heading/s/.*/$heading/p" -e '/^[-+]/p' <<<"$differences" | paste -sd ',' -
}

place_self_call_stopper "$work/self-call-stopper" "$work/self-called-programs" xargs || exit 1
exported_output="$(run_with_self_call_stopper "$work/self-call-stopper" run_under_cpu_limit bash "$here/test-file-path-cases.sh")"
report 0:2 "$(reported_decision_of_case "$exported_output" "$f9_label")" "$r1_label"
report 無し "$(self_called_programs_of "$work/self-called-programs")" "$r2_label"
report xargs "$(run_with_self_call_stopper "$work/self-call-stopper" \
  run_under_cpu_limit bash -c 'source "$1" || exit 1; declare -F xargs' _ "$repo_root/.claude/hooks/lib/cases-fixtures.sh")" "$r3_label"

d1_cases_path="$work/D1/harness/githooks/lib/test-file-path-cases.sh"
place_script_dir_copies "$repo_root" "$work/D1" harness/githooks/lib .claude/hooks/lib || exit 1
LC_ALL=C sed '/^xargs_without_r_prefix=/,/^SH$/{/^    -r) exit 1 ;;$/d;}' "$here/test-file-path-cases.sh" >"$d1_cases_path" || exit 1
d1_output="$(run_under_cpu_limit bash "$d1_cases_path")"
d1_status=$?
report '終了コード 1・NG 2 行' "$(finished_table_run_answer_of "$d1_output" "$d1_status")" "$d1_label"
report 'xargs_without_r_prefix=,-    -r) exit 1 ;;' \
  "$(differing_lines_of "$here/test-file-path-cases.sh" "$d1_cases_path")" "$ds1_label"

report '終了コード 1・NG のケース F12' "$(broken_implementation_table_answer_of "$work/D2" -0r)" "$d2_label"
report '終了コード 1・NG のケース F12' "$(broken_implementation_table_answer_of "$work/D3" '--no-run-if-empty -0')" "$d3_label"
report '終了コード 1・NG のケース F9 F12' "$(broken_implementation_table_answer_of "$work/D4" '-r -0')" "$d4_label"
report '終了コード 1・NG のケース F9 F12' "$(broken_implementation_table_answer_of "$work/D5" '-0 -r')" "$d5_label"
report '終了コード 1・NG のケース F12' "$(broken_implementation_table_answer_of "$work/D6" '-0 --no')" "$d6_label"
report '終了コード 0・NG のケース 無し' "$(broken_implementation_table_answer_of "$work/D7" --null)" "$d7_label"
report '終了コード 0・NG のケース 無し' "$(broken_implementation_table_answer_of "$work/D8" '-0 --')" "$d8_label"

limited_stdout="$(run_under_cpu_limit bash -c 'echo "$(ulimit -t):$(ulimit -Ht)"; echo 標準エラーへ >&2; exit 5' 2>"$work/limited-stderr")"
report "終了コード 5・標準出力 $cpu_seconds:$cpu_seconds・標準エラー " \
  "終了コード $?・標準出力 $limited_stdout・標準エラー $(cat "$work/limited-stderr")" "$c1_label"
unlimited_stdout="$(cpu_seconds=数でない; run_under_cpu_limit echo 走った 2>"$work/unlimited-stderr")"
report '終了コード 3・標準出力 ・理由 CPU 時間の上限(数でない 秒)を掛けられない' \
  "終了コード $?・標準出力 $unlimited_stdout・理由 $(tail -n 1 "$work/unlimited-stderr")" "$c2_label"

exit "$cases_failed"
