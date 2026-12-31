#!/usr/bin/env bash
#
# 判定表・テストのスクリプト(`*-cases.sh` / `*-test.sh`)が受け継いだ関数の判定表。`cases-fixtures.sh` を読んだスクリプトが、受け継いだ
# export された関数より PATH の先頭に置いた偽のプログラムを呼ぶかを、小さなスクリプトと代表の本物 2 本で見る。
#
# 使い方: bash .claude/hooks/lib/inherited-functions-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# P1・P2・C1 は、`関数の find` と出す関数 `find` を export したサブシェルで、`cases-fixtures.sh` を読むスクリプトを走らせる。T1・T2・CT は、
# 本物を絶対パスで呼ぶ同じ名前の関数を受け継がせる環境の綴り(`absolute_path_function_entry_of`)を `env` で足して、本物の判定表と bash を
# 起こす(中の表の標準エラーは捨てる)。T1・T2 の答えは `終了コード <n>・NG <行数> 行・ok の行 <ケース名…>`
# (`table_run_answer_with_ok_cases_of`)。B1・B2 は、PATH に同じ名前のプログラムの無い関数 `cases_probe_tool` を export したサブシェルで、
# `cases-fixtures.sh` を読んだ後に `place_program` で同じ名前の偽物を置く。B3〜B8 は、`cases-fixtures.sh` を読んだ後に関数を定義して
# (B8 のほかは export して)、偽物を置く補助を同じシェルで呼び、PATH の先頭に足して名前で呼ぶ(B3・B4 は `find`、ほかは `cases_probe_tool`)。
#
# ケース
# - P1: `cases-fixtures.sh` を読んだスクリプトは、find という関数を export した下でも、PATH の先頭に置いた偽の find を呼ぶ
# - P2: 同じ下で、読んだスクリプトが起こした bash には関数 find が見えない
# - C1: 対照: P1 と同じ下で、読む前のスクリプトには関数 find が見える(P1・P2 が関数を export した下で走ったこと)
# - T1: 本物を絶対パスで呼ぶ find の関数を export した下でも、本物の `test-file-path-cases.sh` は 0 で終わり、NG の行を出さず、F7・F8 の
#   ok の行を出す
# - T2: 本物を絶対パスで呼ぶ find・grep・awk・sort の関数を export した下でも、本物の `skipped-case-lines-cases.sh` は 0 で終わり、NG の行を
#   出さず、E1〜E6 の ok の行を出す
# - CT: 対照: T1・T2 と同じ綴りを足した bash で、`偽物` と出す同じ名前の偽物を PATH の先頭に置いてそれぞれの名前を呼ぶと、偽物ではなく
#   関数が答える(T1・T2 が、偽物に勝つ関数を渡した下で走ったこと)
# - B1: PATH に無い名前 `cases_probe_tool` の関数を export した下で、読んだ後に `place_program` で同じ名前の偽物を置くと、偽物が呼ばれる
# - B2: 境界: 同じ下で、`$(…)` の中で `place_program` で置いた偽物は、関数に負ける
# - B3: 読んだ後に関数 `find` を export して、`listed_then_failing_find_path_prefix_of` で偽の `find` を置くと、偽物が一覧を出して 2 で終わる
# - B4: 読んだ後に関数 `find` を export して、`sorted_find_path_prefix_of` で偽の `find` を置くと、偽物が一覧を出して 0 で終わる
# - B5: 読んだ後に関数を export して、`place_program_with_stderr_text` で同じ名前の偽物を置くと、偽物が呼ばれる
# - B6: 読んだ後に関数を export して、`place_program` で置いてあった同じ名前のプログラムに `add_lines_after_shebang` で行を足すと、
#   偽物が呼ばれる
# - B7: 読んだ後に関数を export して、`place_program_running` で同じ名前の偽物を置くと、偽物が呼ばれる
# - B8: 対照: 読んだ後に export せずに定義した関数は、`place_program` で同じ名前の偽物を置いた後も残る
# - B9: PATH に無い名前の関数を export し、読む前の行で trace の属性も付けた(`declare -ft`)下でも、読んだ後に `place_program` で同じ名前の
#   偽物を置くと、偽物が呼ばれる
# - B10: 対照: 大文字の名前の関数 `CASES_PROBE_TOOL` を export し、読む前の行で nocasematch を立てた下で、読んだ後に export せずに定義した
#   関数 `cases_probe_tool` は、`place_program` で同じ名前の偽物を置いた後も残る
# - O1: 呼ばれたら印を残す関数 `git` を export した下で読むと、読めて、関数 `git` は呼ばれない
# - L1: 読む前に PATH の先頭へ足したディレクトリにだけあるプログラムと同じ名前の関数は、export されていれば読んだ後に消える
# - P3: `-` を含む名前の関数 `run-parts` を export した下でも、読んだスクリプトは PATH の先頭に置いた偽の `run-parts` を呼ぶ(PATH に
#   `run-parts` が無ければ飛ばす)
# - Q1: `unset` を関数にして export した下で読むと、理由の行を出して 1 で終わる
# - Q2: `type` を関数にして export した下で読むと、理由の行を出して 1 で終わる
# - Q3: `type` を関数にして export し、読む前の行で trace の属性も付けた下で読むと、理由の行を出して 1 で終わる
# - Q4: 対照: 大文字の名前の関数 `TYPE` を export し、読む前の行で nocasematch を立てた下で読むと、0 で終わる
# - K1: 組み込みと同じ名前の関数 `printf` と、PATH に同じ名前のプログラムが無い関数 `cases_inherited_probe` は、export されていても読んだ後に
#   残る
# - K2: 読む前にスクリプトが export せずに定義したプログラム名の関数 `find` と、先に読んだ `cases-report.sh` の `decide` は、読んだ後に残る
# - K3: `builtin` を関数にする `BASH_ENV` の下で読んでも、読んだ後の `$-` と IFS は読む前と同じ
# - C3: 対照: K3 と同じ `BASH_ENV` の下で起こした bash には、関数 `builtin` が見える(K3 が `BASH_ENV` を読んだ下で走ったこと)
# - K4: export して readonly にした find を `BASH_ENV` で定義した下でも、`set -e` で `||` を付けずに読んだスクリプトは読んだ後の行へ進む
# - C4: 対照: K4 と同じ `BASH_ENV` の下で起こした bash では、関数 `find` を消せずに残る(K4 が `BASH_ENV` を読んだ下で走ったこと)
# - K5: `BASH_ENV` が export せずに定義した find は、読んだ後に残る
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

# 渡した名前の、置いた時点の PATH で見つかる本物を絶対パスで呼ぶ関数を受け継がせる環境の綴り(`BASH_FUNC_<名前>%%=…`)を出す。PATH に
# その名前のプログラムが無ければ、何も出さずに 1 を返す。
#
# $1 関数の名前
absolute_path_function_entry_of() {
  local real_program
  real_program="$(type -P "$1")" || return 1
  printf 'BASH_FUNC_%s%%%%=() { %q "$@"; }\n' "$1" "$real_program"
}

# 判定表を 1 本走らせた答えを `終了コード <n>・NG <行数> 行・ok の行 <ケース名…>` の 1 行で出す。ok の行に出たケース名は、渡した順に
# 並べる(1 つも無ければ `無し`)。
#
# $1   判定表の標準出力
# $2   判定表の終了コード
# $3.. 見るケース名
table_run_answer_with_ok_cases_of() {
  local output="$1" status="$2" case_name ok_cases=""
  shift 2
  for case_name in "$@"; do
    if grep -qE "^ok .* $case_name " <<<"$output"; then
      ok_cases+=" $case_name"
    fi
  done
  echo "$(finished_table_run_answer_of "$output" "$status")・ok の行${ok_cases:- 無し}"
}

# 本物を絶対パスで呼ぶ関数を渡した名前ごとに足した環境で、根を cwd にして判定表を走らせた答え(`table_run_answer_with_ok_cases_of`)を出す。
# 関数の綴りを組めなければ、何も出さずに 1 を返す。
#
# $1 根からの判定表のパス
# $2 関数にする名前(空白区切り)
# $3 見るケース名(空白区切り)
table_run_answer_under_absolute_path_functions_of() {
  local name entries=() output status
  for name in $2; do
    entries+=("$(absolute_path_function_entry_of "$name")") || return 1
  done
  output="$(cd -- "$repo_root" && env "${entries[@]}" bash "$1" 2>/dev/null)"
  status=$?
  table_run_answer_with_ok_cases_of "$output" "$status" $3
}

# `偽物` と出す偽物を渡した名前ごとに `$work/over-fakes-bin/` に置き、本物を絶対パスで呼ぶ関数を同じ名前ごとに足した環境で起こした
# bash で、その置き場を PATH の先頭に足してそれぞれの名前を `--version` で呼んだ答えを `<名前>=<関数 / 偽物>` の空白区切りで出す(標準
# 出力が `偽物` なら `偽物`、ほかは `関数`)。偽物を置けない・関数の綴りを組めなければ、何も出さずに 1 を返す。
#
# $1 関数にする名前(空白区切り)
answers_over_fakes_under_absolute_path_functions_of() {
  local name entries=() answers
  for name in $1; do
    place_program "$work/over-fakes-bin/$name" <<<'echo 偽物' || return 1
    entries+=("$(absolute_path_function_entry_of "$name")") || return 1
  done
  answers="$(env "${entries[@]}" bash -c '
    PATH="$1:$PATH"
    shift
    for name in "$@"; do
      if [ "$("$name" --version </dev/null 2>/dev/null)" = 偽物 ]; then
        echo "$name=偽物"
      else
        echo "$name=関数"
      fi
    done
  ' _ "$work/over-fakes-bin" $1)"
  echo "${answers//$'\n'/ }"
}

place_program "$work/fake-bin/find" <<<'echo 偽の find' || exit 1

place_program "$work/find-reader" <<'SH' || exit 1
seen_before="$(declare -F find || echo 無し)"
source "$1" || exit 1
case "$2" in
  before) echo "$seen_before" ;;
  call) PATH="$3:$PATH" find ;;
  child) bash -c 'declare -F find' || echo 無し ;;
esac
SH

place_program "$work/placing-reader" <<'SH' || exit 1
source "$1" || exit 1
case "$2" in
  same-shell)
    place_program "$3/cases_probe_tool" <<<'echo 偽物' || exit 1
    PATH="$3:$PATH" cases_probe_tool
    ;;
  substitution)
    prefix="$(place_program "$3/cases_probe_tool" <<<'echo 偽物' && echo "$3:")" || exit 1
    PATH="$prefix$PATH" cases_probe_tool
    ;;
esac
SH

place_program "$work/later-function-placer" <<'SH' || exit 1
source "$1" || exit 1
mode="$2" dir="$3"
export_probe_function() {
  cases_probe_tool() { echo 関数; }
  export -f cases_probe_tool
}
case "$mode" in
  listed-find | sorted-find)
    find() { echo 関数; }
    export -f find
    mkdir -p "$dir/tree" || exit 1
    if [ "$mode" = listed-find ]; then
      listed_then_failing_find_path_prefix_of "$dir" >"$dir/prefix" || exit 1
    else
      sorted_find_path_prefix_of "$dir/sorted-find-bin" >"$dir/prefix" || exit 1
    fi
    prefix="$(<"$dir/prefix")"
    listing="$(PATH="$prefix$PATH" find "$dir/tree")"
    status=$?
    if [ "$listing" = "$dir/tree" ]; then
      echo "一覧 終了コード $status"
    else
      echo "$listing 終了コード $status"
    fi
    ;;
  stderr-text)
    export_probe_function
    place_program_with_stderr_text "$dir/cases_probe_tool" 0 偽物 || exit 1
    PATH="$dir:$PATH" cases_probe_tool 2>&1
    ;;
  add-lines)
    place_program "$dir/cases_probe_tool" <<<':' || exit 1
    export_probe_function
    add_lines_after_shebang "$dir/cases_probe_tool" <<<'echo 偽物' || exit 1
    PATH="$dir:$PATH" cases_probe_tool
    ;;
  running)
    place_file_under "$dir" fake.sh <<<'echo 偽物' || exit 1
    export_probe_function
    place_program_running "$dir/cases_probe_tool" "$dir/fake.sh" || exit 1
    PATH="$dir:$PATH" cases_probe_tool
    ;;
  unexported)
    cases_probe_tool() { echo 関数; }
    place_program "$dir/cases_probe_tool" <<<'echo 偽物' || exit 1
    declare -F cases_probe_tool || echo 無し
    ;;
esac
SH

place_program "$work/reading-only" <<'SH' || exit 1
source "$1" || exit 1
echo 読めた
SH

place_program "$work/path-reader" <<'SH' || exit 1
PATH="$2:$PATH"
source "$1" || exit 1
declare -F cases_probe_tool || echo 無し
SH

place_program "$work/hyphen-reader" <<'SH' || exit 1
source "$1" || exit 1
PATH="$2:$PATH" run-parts
SH

place_program "$work/path-only-bin/cases_probe_tool" <<<'echo プログラム' || exit 1
place_program "$work/hyphen-bin/run-parts" <<<'echo 偽の run-parts' || exit 1

place_program "$work/status-reader" <<'SH' || exit 1
eval "$2"
source "$1"
echo "終了コード $?"
SH

place_program "$work/prepared-placer" <<'SH' || exit 1
eval "$2"
source "$1" || exit 1
eval "$4"
place_program "$3/cases_probe_tool" <<<'echo 偽物' || exit 1
PATH="$3:$PATH" cases_probe_tool
SH

place_program "$work/kept-reader" <<'SH' || exit 1
find() { :; }
source "$2" || exit 1
source "$1" || exit 1
declare -F $3
SH

place_program "$work/shell-state-reader" <<'SH' || exit 1
before="$- $(printf %q "$IFS")"
source "$1" || exit 1
after="$- $(printf %q "$IFS")"
if [ "$before" = "$after" ]; then
  echo 同じ
else
  echo "前 $before / 後 $after"
fi
SH

place_program "$work/errexit-reader" <<'SH' || exit 1
set -euo pipefail
source "$1"
echo 読んだ後へ進んだ
SH

place_program "$work/after-reading" <<'SH' || exit 1
source "$1" || exit 1
declare -F find || echo 無し
SH

place_file_under "$work" builtin-wrapper.sh <<<'builtin() { command builtin "$@" || return; }' || exit 1
place_file_under "$work" readonly-find.sh <<'SH' || exit 1
find() { :; }
export -f find
readonly -f find
SH
place_file_under "$work" unexported-find.sh <<<'find() { echo 関数; }' || exit 1

# `関数の find` と出す関数 `find` を export したサブシェルで、`cases-fixtures.sh` を読むスクリプトに問いを渡して走らせた標準出力を出す。
#
# $1 問い(`before`: 読む前に見えた関数 find / `call`: 読んだ後に PATH の先頭に偽の find を置いて呼んだ出力 / `child`: 読んだ後に起こした
#    bash に見える関数 find)
find_reader_answer_of() {
  (
    find() { echo 関数の find; }
    export -f find
    bash "$work/find-reader" "$fixtures" "$1" "$work/fake-bin" 2>/dev/null
  )
}

# `関数` と出す関数 `cases_probe_tool` を export したサブシェルで、`cases-fixtures.sh` を読んだ後に同じ名前の偽物を置いて呼んだ標準出力を出す。
#
# $1 偽物の置き方(`same-shell`: 同じシェルで置く / `substitution`: `$(…)` の中で置く)
# $2 偽物を置くディレクトリ
placing_reader_answer_of() {
  (
    cases_probe_tool() { echo 関数; }
    export -f cases_probe_tool
    bash "$work/placing-reader" "$fixtures" "$1" "$2" 2>/dev/null
  )
}

# 渡した名前を、同じ名前の組み込みへ渡す関数にして export したサブシェルで、読む前の行を走らせてから `cases-fixtures.sh` を読んだ、標準
# エラーと読んだ終了コードの行を ` / ` でつないで出す。
#
# $1 関数の名前
# $2 読む前に `eval` で走らせる行(省けば何もしない)
status_reader_answer_of() {
  local answer
  answer="$(
    eval "$1() { builtin $1 \"\$@\"; }"
    export -f "$1"
    bash "$work/status-reader" "$fixtures" "${2:-:}" 2>&1
  )"
  echo "${answer//$'\n'/ / }"
}

# `関数` と出す関数を export したサブシェルで、読む前の行を走らせてから `cases-fixtures.sh` を読み、読んだ後の行を走らせてから
# `cases_probe_tool` の偽物を `place_program` で置いて、PATH の先頭に足して `cases_probe_tool` を呼んだ標準出力を出す(`prepared-placer`)。
#
# $1 export する関数の名前
# $2 読む前に `eval` で走らせる行
# $3 読んだ後に `eval` で走らせる行
# $4 偽物を置くディレクトリ
prepared_placer_answer_of() {
  (
    eval "$1() { echo 関数; }"
    export -f "$1"
    bash "$work/prepared-placer" "$fixtures" "$2" "$4" "$3" 2>/dev/null
  )
}

# 組み込みと同じ名前の関数 `printf` と、PATH に同じ名前のプログラムが無い関数 `cases_inherited_probe` を export したサブシェルで、
# `cases-report.sh` と `cases-fixtures.sh` を読んだ後に見える関数を空白区切りで出す。
#
# $1 見る関数の名前(空白区切り)
kept_reader_answer_of() {
  local seen
  seen="$(
    printf() { builtin printf "$@"; }
    cases_inherited_probe() { :; }
    export -f printf cases_inherited_probe
    bash "$work/kept-reader" "$fixtures" "$lib_dir/cases-report.sh" "$1" 2>/dev/null
  )"
  echo "${seen//$'\n'/ }"
}

# `cases-fixtures.sh` を読んだ後に関数を定義して偽物を置き、名前で呼んだ答えを出す(`later-function-placer`)。
#
# $1 置き方(`listed-find` / `sorted-find` / `stderr-text` / `add-lines` / `running` / `unexported`)
later_function_placer_answer_of() {
  mkdir -p "$work/later/$1" || return 1
  bash "$work/later-function-placer" "$fixtures" "$1" "$work/later/$1" 2>/dev/null
}

# 呼ばれたら印のファイルに 1 行足してから本物の git を絶対パスで呼ぶ関数 `git` を受け継がせて `cases-fixtures.sh` を読み、
# `<読んだスクリプトの標準出力>・<呼ばれた / 呼ばれなかった>` を出す。PATH に git が無ければ、何も出さずに 1 を返す。
reading_under_marking_git_answer_of() {
  local real_git mark="$work/git-called" output called=呼ばれなかった
  real_git="$(type -P git)" || return 1
  output="$(env "BASH_FUNC_git%%=() { echo 呼ばれた >>$(printf '%q' "$mark"); $(printf '%q' "$real_git") \"\$@\"; }" \
    bash "$work/reading-only" "$fixtures" 2>/dev/null)"
  [ ! -e "$mark" ] || called=呼ばれた
  echo "$output・$called"
}

# `プログラムではなく関数` と出す関数 `cases_probe_tool` を export したサブシェルで、読む前に `$work/path-only-bin` を PATH の先頭へ足して
# `cases-fixtures.sh` を読んだ後に見える関数 `cases_probe_tool`(無ければ `無し`)を出す。
path_reader_answer_of() {
  (
    cases_probe_tool() { echo プログラムではなく関数; }
    export -f cases_probe_tool
    bash "$work/path-reader" "$fixtures" "$work/path-only-bin" 2>/dev/null
  )
}

# `関数の run-parts` と出す関数 `run-parts` を export したサブシェルで、`cases-fixtures.sh` を読んだ後に `$work/hyphen-bin` を PATH の
# 先頭に足して `run-parts` を呼んだ標準出力を出す。
hyphen_reader_answer_of() {
  (
    run-parts() { echo 関数の run-parts; }
    export -f run-parts
    bash "$work/hyphen-reader" "$fixtures" "$work/hyphen-bin" 2>/dev/null
  )
}

p1_label='P1 cases-fixtures.sh を読んだスクリプトは、find という関数を export した下でも、PATH の先頭に置いた偽の find を呼ぶ'
p2_label='P2 find という関数を export した下で、cases-fixtures.sh を読んだスクリプトが起こした bash には、関数 find が見えない'
c1_label='C1 find という関数を export した下で、cases-fixtures.sh を読む前のスクリプトには、関数 find が見える'
t1_label='T1 本物を絶対パスで呼ぶ find の関数を export した下でも、本物の test-file-path-cases.sh は 0 で終わり、NG の行を出さず、F7・F8 の ok の行を出す'
t2_label='T2 本物を絶対パスで呼ぶ find・grep・awk・sort の関数を export した下でも、本物の skipped-case-lines-cases.sh は 0 で終わり、NG の行を出さず、E1〜E6 の ok の行を出す'
ct_label='CT T1・T2 と同じ綴りを足した bash で、同じ名前の偽物を PATH の先頭に置いて呼ぶと、偽物ではなく関数が答える'
b1_label='B1 PATH に無い名前の関数を export した下で、cases-fixtures.sh を読んだ後に place_program で同じ名前の偽物を置くと、偽物が呼ばれる'
b2_label='B2 PATH に無い名前の関数を export した下で、$(…) の中で place_program で置いた偽物は、関数に負ける'
q1_label='Q1 unset を関数にして export した下で cases-fixtures.sh を読むと、理由の行を出して 1 で終わる'
q2_label='Q2 type を関数にして export した下で cases-fixtures.sh を読むと、理由の行を出して 1 で終わる'
q3_label='Q3 type を関数にして export し、読む前に trace の属性も付けた下で cases-fixtures.sh を読むと、理由の行を出して 1 で終わる'
q4_label='Q4 大文字の名前の関数 TYPE を export し、読む前に nocasematch を立てた下で cases-fixtures.sh を読むと、0 で終わる'
b9_label='B9 PATH に無い名前の関数を export し、読む前に trace の属性も付けた下でも、cases-fixtures.sh を読んだ後に place_program で同じ名前の偽物を置くと、偽物が呼ばれる'
b10_label='B10 大文字の名前の関数を export し、読む前に nocasematch を立てた下で、cases-fixtures.sh を読んだ後に export せずに定義した小文字の名前の関数は、place_program で同じ名前の偽物を置いた後も残る'
c3_label='C3 builtin を関数にする BASH_ENV の下で起こした bash には、関数 builtin が見える'
c4_label='C4 export して readonly にした find を定義する BASH_ENV の下で起こした bash では、関数 find を消せずに残る'
k1_label='K1 組み込みと同じ名前の関数と、PATH に同じ名前のプログラムが無い関数は、export されていても cases-fixtures.sh を読んだ後に残る'
k2_label='K2 読む前に export せずに定義したプログラム名の関数と、先に読んだ cases-report.sh の関数は、cases-fixtures.sh を読んだ後に残る'
k3_label='K3 builtin を関数にする BASH_ENV の下で cases-fixtures.sh を読んでも、読んだ後の $- と IFS は読む前と同じ'
k4_label='K4 export して readonly にした find を BASH_ENV で定義した下でも、set -e で || を付けずに cases-fixtures.sh を読んだスクリプトは、読んだ後の行へ進む'
b3_label='B3 読んだ後に関数 find を export して、listed_then_failing_find_path_prefix_of で偽の find を置くと、偽物が一覧を出して 2 で終わる'
b4_label='B4 読んだ後に関数 find を export して、sorted_find_path_prefix_of で偽の find を置くと、偽物が一覧を出して 0 で終わる'
b5_label='B5 読んだ後に関数を export して、place_program_with_stderr_text で同じ名前の偽物を置くと、偽物が呼ばれる'
b6_label='B6 読んだ後に関数を export して、置いてあった同じ名前のプログラムに add_lines_after_shebang で行を足すと、偽物が呼ばれる'
b7_label='B7 読んだ後に関数を export して、place_program_running で同じ名前の偽物を置くと、偽物が呼ばれる'
b8_label='B8 読んだ後に export せずに定義した関数は、place_program で同じ名前の偽物を置いた後も残る'
o1_label='O1 呼ばれたら印を残す関数 git を export した下で cases-fixtures.sh を読むと、読めて、関数 git は呼ばれない'
l1_label='L1 読む前に PATH の先頭へ足したディレクトリにだけあるプログラムと同じ名前の関数は、export されていれば cases-fixtures.sh を読んだ後に消える'
p3_label='P3 - を含む名前の関数 run-parts を export した下でも、cases-fixtures.sh を読んだスクリプトは PATH の先頭に置いた偽の run-parts を呼ぶ'
k5_label='K5 BASH_ENV が export せずに定義した find は、cases-fixtures.sh を読んだ後に残る'

report '偽の find' "$(find_reader_answer_of call)" "$p1_label"
report 無し "$(find_reader_answer_of child)" "$p2_label"
report find "$(find_reader_answer_of before)" "$c1_label"
report '終了コード 0・NG 0 行・ok の行 F7 F8' \
  "$(table_run_answer_under_absolute_path_functions_of harness/githooks/lib/test-file-path-cases.sh find 'F7 F8')" "$t1_label"
report '終了コード 0・NG 0 行・ok の行 E1 E2 E3 E4 E5 E6' \
  "$(table_run_answer_under_absolute_path_functions_of harness/githooks/lib/skipped-case-lines-cases.sh 'find grep awk sort' \
    'E1 E2 E3 E4 E5 E6')" "$t2_label"
report 'find=関数 / find=関数 grep=関数 awk=関数 sort=関数' \
  "$(answers_over_fakes_under_absolute_path_functions_of find) / $(answers_over_fakes_under_absolute_path_functions_of 'find grep awk sort')" \
  "$ct_label"
report 偽物 "$(placing_reader_answer_of same-shell "$work/same-shell-bin")" "$b1_label"
report 関数 "$(placing_reader_answer_of substitution "$work/substitution-bin")" "$b2_label"
report '一覧 終了コード 2' "$(later_function_placer_answer_of listed-find)" "$b3_label"
report '一覧 終了コード 0' "$(later_function_placer_answer_of sorted-find)" "$b4_label"
report 偽物 "$(later_function_placer_answer_of stderr-text)" "$b5_label"
report 偽物 "$(later_function_placer_answer_of add-lines)" "$b6_label"
report 偽物 "$(later_function_placer_answer_of running)" "$b7_label"
report cases_probe_tool "$(later_function_placer_answer_of unexported)" "$b8_label"
report '読めた・呼ばれなかった' "$(reading_under_marking_git_answer_of)" "$o1_label"
report 無し "$(path_reader_answer_of)" "$l1_label"
if type -P run-parts >/dev/null; then
  report '偽の run-parts' "$(hyphen_reader_answer_of)" "$p3_label"
else
  report_skipped_cases 'PATH に run-parts が無い' "$p3_label"
fi
report 'cases-fixtures.sh: 読んだ時点で export されている関数 unset があり、受け継いだ関数を消せません / 終了コード 1' \
  "$(status_reader_answer_of unset)" "$q1_label"
report 'cases-fixtures.sh: 読んだ時点で export されている関数 type があり、受け継いだ関数を消せません / 終了コード 1' \
  "$(status_reader_answer_of type)" "$q2_label"
report 'cases-fixtures.sh: 読んだ時点で export されている関数 type があり、受け継いだ関数を消せません / 終了コード 1' \
  "$(status_reader_answer_of type 'declare -ft type')" "$q3_label"
report '終了コード 0' "$(status_reader_answer_of TYPE 'shopt -s nocasematch')" "$q4_label"
report 偽物 "$(prepared_placer_answer_of cases_probe_tool 'declare -ft cases_probe_tool' : "$work/traced-bin")" "$b9_label"
report 関数 "$(prepared_placer_answer_of CASES_PROBE_TOOL 'shopt -s nocasematch' 'cases_probe_tool() { echo 関数; }' \
  "$work/nocasematch-bin")" "$b10_label"
report 'printf cases_inherited_probe' "$(kept_reader_answer_of 'printf cases_inherited_probe')" "$k1_label"
report 'find decide' "$(kept_reader_answer_of 'find decide')" "$k2_label"
report 同じ "$(
  find() { :; }
  export -f find
  BASH_ENV="$(bash_env_value_of "$work/builtin-wrapper.sh")" bash "$work/shell-state-reader" "$fixtures" 2>/dev/null
)" "$k3_label"
report builtin "$(BASH_ENV="$(bash_env_value_of "$work/builtin-wrapper.sh")" bash -c 'declare -F builtin' 2>/dev/null)" "$c3_label"
report 読んだ後へ進んだ \
  "$(BASH_ENV="$(bash_env_value_of "$work/readonly-find.sh")" bash "$work/errexit-reader" "$fixtures" 2>/dev/null)" "$k4_label"
report find "$(BASH_ENV="$(bash_env_value_of "$work/readonly-find.sh")" bash -c 'unset -f find; declare -F find' 2>/dev/null)" \
  "$c4_label"
report find \
  "$(BASH_ENV="$(bash_env_value_of "$work/unexported-find.sh")" bash "$work/after-reading" "$fixtures" 2>/dev/null)" "$k5_label"

exit "$cases_failed"
