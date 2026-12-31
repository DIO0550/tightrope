#!/usr/bin/env bash
#
# 判定表・テストのスクリプト(`*-cases.sh` / `*-test.sh`)が受け継いだ `BASH_ENV` の判定表。`cases-fixtures.sh` を、readonly でない
# 空でない `BASH_ENV` の下で読むと、読まずに理由の行を出して 1 で終わり、readonly にした・空の `BASH_ENV` の下では読めるかを、小さな
# スクリプトと代表の本物 1 本(`test-file-path-cases.sh`)で見る。
#
# 使い方: bash .claude/hooks/lib/inherited-bash-env-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# R1・R3〜R6・C1・C3・K1・K3 は、`BASH_ENV` に渡したファイルの下で小さなスクリプトか bash を起こし、標準出力と標準エラーを ` / ` でつないだ
# 答え(`answer_under_bash_env_of`)を照らす。R3・R4・C3 は、何もしない関数 `find` を受け継がせる環境の綴り(`cases-fixtures.sh` の
# `silent_function_entry_of`)を `env` で足す。R2・R7 は、根を cwd にして本物の `test-file-path-cases.sh` を走らせ、
# `終了コード <n>・NG <行数> 行・標準エラー <最初の行。無ければ 無し>`(`table_run_answer_under_bash_env_of`)を照らす。K2 は、空の
# `BASH_ENV` の下で読むスクリプトの標準出力と標準エラーを照らす。理由の行は `bash_env_reason_of` が出す。
#
# ケース
# - R1: export せずに find を定義する `BASH_ENV` の下で読むと、理由の行を出して 1 で終わる
# - R2: 本物を絶対パスで呼ぶ find を定義する `BASH_ENV` の下で走らせた本物の `test-file-path-cases.sh` は、`NG` の行を出さず、理由の行を
#   出して 1 で終わる
# - R3: export せずに `unset` を何もしない関数にする `BASH_ENV` の下で、find を export した下で読むと、関数 find を残さず、理由の行を
#   出して 1 で終わる
# - R4: export せずに `unset` を 0 で終わる(`exit 0`)関数にする `BASH_ENV` の下で、find を export した下で読むと、理由の行を出して 1 で
#   終わる(読んだ時点で、`unset` を呼ぶより先に止める)
# - R5: export せずに `unset` を 1 を返す関数にし、find を定義する `BASH_ENV` の下で読むと、関数 find を残さず、理由の行を出して 1 で
#   終わる(readonly かを `unset` で見ない)
# - R6: export せずに `declare` を `declare -r BASH_ENV` と出す関数にし、find を定義する `BASH_ENV` の下で読むと、関数 find を残さず、
#   理由の行を出して 1 で終わる(readonly かを `declare` で見ない)
# - R7: export せずに `echo` を 0 で終わる(`exit 0`)関数にする `BASH_ENV` の下で走らせた本物の `test-file-path-cases.sh` は、`NG` の行を
#   出さず、0 で終わらずに 1 で終わる(理由の行を出す `echo` が、読んだスクリプトを終わらせない)
# - C1: 対照: R1 と同じ `BASH_ENV` の下で起こした bash には、関数 find がある(R1 が `BASH_ENV` を読んだ下で走ったこと)
# - C3: 対照: R3 と同じ下で起こした bash で `unset -f find` しても、関数 find は残る(R3 の `unset` が消しを空振りさせること)
# - K1: readonly にした `BASH_ENV` が export せずに定義した find は、読んだ後に残る
# - K2: 空の `BASH_ENV` の下では読める
# - K3: `BASH_ENV` が自分を unset してから定義した find は、読んだ後に残る
#
# `BASH_ENV` に渡すパスは、`cases-fixtures.sh` の `bash_env_value_of` で、bash が展開して元のパスへ戻る値にする。
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1
repo_root="$(cd -- "$lib_dir/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

fixtures="$lib_dir/cases-fixtures.sh"

# readonly でない `BASH_ENV` の下で `cases-fixtures.sh` を読んだスクリプトが標準エラーへ出す理由の行を出す。
#
# $1 読んだスクリプトの `$0`
bash_env_reason_of() {
  echo "cases-fixtures.sh: readonly でない BASH_ENV の下では読めません。BASH_ENV を外して走らせてください(env -u BASH_ENV bash $1)"
}

# 渡したファイルを `BASH_ENV` に渡してコマンドを走らせ、標準出力と標準エラーの行を ` / ` でつないで出す。
#
# $1   `BASH_ENV` に渡すファイルの絶対パス
# $2   コマンド
# $3.. コマンドに渡す引数
answer_under_bash_env_of() {
  local bash_env answer
  bash_env="$(bash_env_value_of "$1")"
  shift
  answer="$(BASH_ENV="$bash_env" "$@" 2>&1)"
  echo "${answer//$'\n'/ / }"
}

# 渡したファイルを `BASH_ENV` に渡して、根を cwd にして判定表を走らせた答えを
# `終了コード <n>・NG <行数> 行・標準エラー <標準エラーの最初の行。無ければ 無し>` の 1 行で出す(前半は `finished_table_run_answer_of`)。
#
# $1 根からの判定表のパス
# $2 `BASH_ENV` に渡すファイルの絶対パス
table_run_answer_under_bash_env_of() {
  local output status errors first_error
  output="$(cd -- "$repo_root" && BASH_ENV="$(bash_env_value_of "$2")" bash "$1" 2>"$work/table-stderr")"
  status=$?
  errors="$(cat -- "$work/table-stderr" 2>/dev/null)"
  first_error="${errors%%$'\n'*}"
  echo "$(finished_table_run_answer_of "$output" "$status")・標準エラー ${first_error:-無し}"
}

place_program "$work/status-reader" <<'SH' || exit 1
source "$1"
echo "終了コード $?"
SH

place_program "$work/function-reader" <<'SH' || exit 1
source "$1" || { echo 読めなかった; exit 1; }
declare -F find || echo 無し
SH

place_program "$work/reading-only" <<'SH' || exit 1
source "$1" || exit 1
echo 読めた
SH

place_file_under "$work" unexported-find.sh <<<'find() { echo 関数; }' || exit 1
real_find="$(type -P find)" || exit 1
printf 'find() { %q "$@"; }\n' "$real_find" | place_file_under "$work" absolute-find.sh || exit 1
place_file_under "$work" ignoring-unset.sh <<<'unset() { :; }' || exit 1
place_file_under "$work" exiting-unset.sh <<<'unset() { exit 0; }' || exit 1
place_file_under "$work" exiting-echo.sh <<<'echo() { exit 0; }' || exit 1
place_file_under "$work" failing-unset-find.sh <<'SH' || exit 1
unset() { return 1; }
find() { echo 関数; }
SH
place_file_under "$work" readonly-claiming-declare-find.sh <<'SH' || exit 1
declare() { echo "declare -r BASH_ENV"; }
find() { echo 関数; }
SH
place_file_under "$work" readonly-bash-env-find.sh <<'SH' || exit 1
readonly BASH_ENV
find() { echo 関数; }
SH
place_file_under "$work" self-unsetting-find.sh <<'SH' || exit 1
find() { echo 関数; }
unset BASH_ENV
SH

r1_label='R1 export せずに find を定義する BASH_ENV の下で cases-fixtures.sh を読むと、理由の行を出して 1 で終わる'
r2_label='R2 本物を絶対パスで呼ぶ find を定義する BASH_ENV の下で走らせた本物の test-file-path-cases.sh は、NG の行を出さず、理由の行を出して 1 で終わる'
r3_label='R3 export せずに unset を何もしない関数にする BASH_ENV の下で、find を export した下で cases-fixtures.sh を読むと、関数 find を残さず、理由の行を出して 1 で終わる'
r4_label='R4 export せずに unset を 0 で終わる関数にする BASH_ENV の下で、find を export した下で cases-fixtures.sh を読むと、理由の行を出して 1 で終わる'
r5_label='R5 export せずに unset を 1 を返す関数にし、find を定義する BASH_ENV の下で cases-fixtures.sh を読むと、関数 find を残さず、理由の行を出して 1 で終わる'
r6_label='R6 export せずに declare を declare -r BASH_ENV と出す関数にし、find を定義する BASH_ENV の下で cases-fixtures.sh を読むと、関数 find を残さず、理由の行を出して 1 で終わる'
r7_label='R7 export せずに echo を 0 で終わる関数にする BASH_ENV の下で走らせた本物の test-file-path-cases.sh は、NG の行を出さず、0 で終わらずに 1 で終わる'
c1_label='C1 export せずに find を定義する BASH_ENV の下で起こした bash には、関数 find がある'
c3_label='C3 export せずに unset を何もしない関数にする BASH_ENV の下で、find を export した下で起こした bash で unset -f find しても、関数 find は残る'
k1_label='K1 readonly にした BASH_ENV が export せずに定義した find は、cases-fixtures.sh を読んだ後に残る'
k2_label='K2 空の BASH_ENV の下では cases-fixtures.sh を読める'
k3_label='K3 BASH_ENV が自分を unset してから定義した find は、cases-fixtures.sh を読んだ後に残る'

report "$(bash_env_reason_of "$work/status-reader") / 終了コード 1" \
  "$(answer_under_bash_env_of "$work/unexported-find.sh" bash "$work/status-reader" "$fixtures")" "$r1_label"
report "終了コード 1・NG 0 行・標準エラー $(bash_env_reason_of harness/githooks/lib/test-file-path-cases.sh)" \
  "$(table_run_answer_under_bash_env_of harness/githooks/lib/test-file-path-cases.sh "$work/absolute-find.sh")" "$r2_label"
report "$(bash_env_reason_of "$work/function-reader") / 読めなかった" \
  "$(answer_under_bash_env_of "$work/ignoring-unset.sh" env "$(silent_function_entry_of find)" bash "$work/function-reader" "$fixtures")" \
  "$r3_label"
report "$(bash_env_reason_of "$work/function-reader") / 読めなかった" \
  "$(answer_under_bash_env_of "$work/exiting-unset.sh" env "$(silent_function_entry_of find)" bash "$work/function-reader" "$fixtures")" \
  "$r4_label"
report "$(bash_env_reason_of "$work/function-reader") / 読めなかった" \
  "$(answer_under_bash_env_of "$work/failing-unset-find.sh" bash "$work/function-reader" "$fixtures")" "$r5_label"
report "$(bash_env_reason_of "$work/function-reader") / 読めなかった" \
  "$(answer_under_bash_env_of "$work/readonly-claiming-declare-find.sh" bash "$work/function-reader" "$fixtures")" "$r6_label"
report '終了コード 1・NG 0 行・標準エラー 無し' \
  "$(table_run_answer_under_bash_env_of harness/githooks/lib/test-file-path-cases.sh "$work/exiting-echo.sh")" "$r7_label"
report find "$(answer_under_bash_env_of "$work/unexported-find.sh" bash -c 'declare -F find')" "$c1_label"
report find "$(answer_under_bash_env_of "$work/ignoring-unset.sh" env "$(silent_function_entry_of find)" bash -c 'unset -f find; declare -F find')" \
  "$c3_label"
report find "$(answer_under_bash_env_of "$work/readonly-bash-env-find.sh" bash "$work/function-reader" "$fixtures")" "$k1_label"
report 読めた "$(BASH_ENV= bash "$work/reading-only" "$fixtures" 2>&1)" "$k2_label"
report find "$(answer_under_bash_env_of "$work/self-unsetting-find.sh" bash "$work/function-reader" "$fixtures")" "$k3_label"

exit "$cases_failed"
