#!/usr/bin/env bash
#
# 直接走る使う側(`harness/githooks/lib/inherited-shell-state.sh` の冒頭の `# 使う側` の一覧の項。`cases-fixtures.sh` の `lib_users_of`)が、
# 受け継いだ `SHELLOPTS`・`POSIXLY_CORRECT` によらず、戻す行の後を既定の `set -o` と自分の `set` の行だけで走り、受け継いだ関数・
# `FUNCNEST`・`TMOUT`・`BASH_ENV`(子の bash が読むもの)を戻す行の後に持たず、lib を読めないときの終了コードと理由の行の約束を守るかの
# 判定表。
#
# 使う側ごとに「頭の写し」を作り、一時ディレクトリの根に、元と同じ根からのパスで置く。頭の写しは、使う側の 1 行目から、字下げしない
# `reset_inherited_shell_state` で始まる最初の行(戻す行)までと、その後ろに続く空行・`#` の行(字下げしたものも)・字下げしない
# `set` の行。その後ろに次の行を足す(`$1` は書き出し場所。値は、無ければ `未設定`)。`set +o` はコマンド置換の中では取らない。関数の
# 一覧は、`declare` と同じ名前の関数を受け継いでも読めるように `builtin declare -F` で読む。
# - 自分のシェルの `set +o` を `own-set` へ
# - 子の bash(`"$BASH" -c`)の `set +o` を `child-set` へ
# - 子の bash の `POSIXLY_CORRECT` の値を `child-posixly-correct` へ
# - 自分のシェルと子の bash の関数の一覧を `own-functions`・`child-functions` へ
# - 自分のシェルと子の bash の `FUNCNEST`・`TMOUT` の値を `・` でつないで `own-limits`・`child-limits` へ
# - 子の bash の環境に `BASH_ENV` があれば `有り`、無ければ `未設定` を `child-bash-env` へ
# 写しは、戻す行の後ろの、それ以外の行(`shopt` の行・別の lib を読む行・代入など)で止まる。止まった行より後ろは写さないので、そこで
# 変えるもの(shopt・別の lib が変えるもの)は照らさない(見逃しへ倒れる)。止まった行より後ろの `set` の行も写さないので、そうした
# 使う側は R で落ちる(落とす側へ倒れる)。戻す行が無い使う側は、ケースを走らせずに、そのことを NG の行で出す。
#
# 根は 3 つ。どれも頭の写しを置き、lib だけを変える。
# - 本物の根: lib を元と同じ根からのパスへ写す(O・C・P・R・A・FN・FX・BE・FG)
# - 読めない根: lib を置かない(N)
# - 偽の根: lib の代わりに、何もせずに 0 を返す `reset_inherited_shell_state` だけを定義する偽の lib を置く(対照の Q)
# 頭の写しは、根をカレントにして、標準入力を空にし、`SHELLOPTS`・`POSIXLY_CORRECT`・`BASHOPTS` を外した環境にケースの変数を足して、
# `"$BASH" <根からのパス> <書き出し場所>` で走らせる(A・QA は `"$BASH"` の後ろにコマンドラインのオプションを足す)。既定の `set -o` は、
# 環境を空にして起こした bash の `set +o`。`SHELLOPTS` に並べる並びは `cases-fixtures.sh` の `raised_set_options_of`。
#
# A・QA のコマンドラインのオプションは、下の表 `command_line_set_options` の行(`set -o <名前>` か `set +o <名前>`)から `set` を除いた
# `-o <名前>` / `+o <名前>`。emacs はコマンドラインの `-o emacs` では対話でない bash に立たない(bash 5.2 で確かめた)ので、
# `SHELLOPTS=emacs` を足して立てる。
#
# FX・QFX が受け継がせる export された関数は、何もしない `function_from_environment`(環境の
# `BASH_FUNC_function_from_environment%%`)で、同じ名前の変数 `function_from_environment=1` も一緒に付ける。BE・QBE が受け継がせる
# `BASH_ENV` は、一時ディレクトリの下に置いた、export しない関数 `function_from_bash_env` を定義するファイル。FG・QFG が受け継がせる
# export された関数は、名前にパターンの字を持つ、何もしない `a*`(環境の `BASH_FUNC_a*%%`)。
#
# ケース
# - L1: lib の `# 使う側` の一覧から使う側を 1 本以上読む
# - N:<パス>: 読めない根で `SHELLOPTS=posix` を付けて走らせても、付けずに走らせたときと同じ終了コード・同じ標準エラーの最後の行で
#   終わる。付けずに走らせたときは(lib を読めないときの約束)、下の表 `reasonless_users` に無い使う側では終了コードが 2 で、標準エラーの
#   最後の行が理由の行(`<頭>: ` で始まる行。頭は使う側のファイル名から `.sh` を除いたもの)。表の使う側では終了コードが 127 で、最後の
#   行が理由の行でない。答えは `受け継がない側 終了コード <n>・理由の行 <有り / 無し>・posix の側 <同じ / 違う(…)>`
# - O:<パス>: 本物の根で `raised_set_options_of` の並びを `SHELLOPTS` に付けて走らせても、頭の後の自分の `set -o` は付けずに
#   走らせたときと同じ(期待は `無し`。違えば違うオプションを `cases-fixtures.sh` の `differing_answer_of` の形で出す)
# - C:<パス>: 本物の根で `SHELLOPTS=noglob` を付けて走らせても、頭の後に起こした子の bash は既定と違う `set -o` を持たない
# - P:<パス>: 本物の根で `POSIXLY_CORRECT=1` を付けて走らせても、頭の後は posix でなく、子の bash の環境に `POSIXLY_CORRECT` が無い
#   (答えは `posix <on / off>・子の POSIXLY_CORRECT <値>`)
# - E1: `SHELLOPTS=noglob` を付けて本物の根(この判定表の根)をカレントにして走らせた `lib-users.sh` は、付けずに走らせたときと同じ
#   終了コード・同じ行数を出す
# - R:<パス>: 本物の根で何も付けずに走らせた頭の後の自分の `set -o` の、既定と違うものは、下の表 `own_set_options` の値(表に無い
#   使う側は `2 個(nounset,pipefail)`)
# - A:<パス>: 本物の根で、コマンドラインのオプションと `SHELLOPTS=emacs` を付けて走らせても、頭の後の自分の `set -o` は何も付けずに
#   走らせたときと同じ(期待は `無し`。答えの形は O と同じ)
# - FN:<パス>: 本物の根で `FUNCNEST=1`・`TMOUT=5` を付けて走らせても、頭の後の自分のシェルにも子の bash の環境にも、どちらも無い
#   (答えは `自身 <FUNCNEST>・<TMOUT> / 子 <FUNCNEST>・<TMOUT>`)
# - FX:<パス>: 本物の根で、export された関数とそれと同じ名前の変数を付けて走らせても、頭の後の自分のシェルも子の bash もその関数を
#   持たない(答えは `自身 <有り / 無し> / 子 <有り / 無し>`)
# - FX:<一覧の最初の使う側>:unset・declare・local・set: 本物の根で、何もしない `unset`・`declare`・`local`・`set` の export された
#   関数と、`function_from_environment` とそれと同じ名前の変数と、`a*` を付け、`BASHOPTS=nullglob` と、`IFS` を `_` にする `BASH_ENV`
#   も付けて走らせても、頭の後の自分のシェルも子の bash も `function_from_environment`・`a*` を持たない(答えは
#   `自身 <持つ名前 / 無し> / 子 <持つ名前 / 無し>`。持つ名前は並べ替えて `,` でつなぐ)
# - BE:<パス>: 本物の根で `BASH_ENV` を付けて走らせても、頭の後の自分のシェルはそれが定義した関数を持たず、子の bash の環境に
#   `BASH_ENV` が無い(答えは `自身の関数 <有り / 無し>・子の BASH_ENV <有り / 未設定>`)
# - FG:<一覧の最初の使う側>:<nullglob / failglob>: 本物の根で、`a*` と、`BASHOPTS=nullglob`・`BASHOPTS=failglob` のそれぞれを付けて
#   走らせても、頭の後の自分のシェルも子の bash も `a*` を持たない(答えは FX と同じ形)
# - E2・E3: E1 の `SHELLOPTS=noglob` を `FUNCNEST=1`(E2)・`TMOUT=0.000001`(E3)にしても、付けずに走らせたときと同じ終了コード・同じ
#   行数を出す
# 頭の後まで届かなかった(書き出し場所に答えのファイルが無い)ケースは、`頭の後まで届かなかった(終了コード <n>・標準エラーの最後の行
# <行>)` と答える。
#
# 対照の Q は、偽の根で同じように走らせ、受け継いだものが頭の後まで届くことを示す。
#
# | 対照 | どのケースの | 仕様の文 |
# | --- | --- | --- |
# | QO:<パス> | O | `raised_set_options_of` の並びを `SHELLOPTS` に付けて走らせると、頭の後の自分のシェルは並べたオプションをすべて立てている |
# | QC:<パス> | C | `SHELLOPTS=noglob` を付けて走らせると、頭の後に起こした子の bash は noglob を立てている |
# | QA:<パス> | A | コマンドラインのオプションと `SHELLOPTS=emacs` を付けて走らせると、頭の後の自分の `set +o` は表 `command_line_set_options` の行と `set -o emacs` をすべて持つ |
# | QP | P | 一覧の最初の使う側を `POSIXLY_CORRECT=1` を付けて走らせると、頭の後は posix で、子の bash の `POSIXLY_CORRECT` は 1 |
# | QFN:<パス> | FN | `FUNCNEST=1`・`TMOUT=5` を付けて走らせると、頭の後の自分のシェルも子の bash もそれぞれ 1・5 を持つ |
# | QFX:<パス> | FX | export された関数とそれと同じ名前の変数を付けて走らせると、頭の後の自分のシェルも子の bash もその関数を持つ |
# | QFX:<一覧の最初の使う側>:unset・declare・local・set | FX:<一覧の最初の使う側>:unset・declare・local・set | 同じものを付けて走らせると、頭の後の自分のシェルも子の bash も `function_from_environment`・`a*` を持つ |
# | QBE:<パス> | BE | `BASH_ENV` を付けて走らせると、頭の後の自分のシェルはそれが定義した関数を持ち、子の bash の環境に `BASH_ENV` がある |
# | QFG:<一覧の最初の使う側>:<nullglob / failglob> | FG | 同じものを付けて走らせると、頭の後の自分のシェルも子の bash も `a*` を持つ |
#
# E2・E3 の対照の QE2・QE3 は、偽の lib を置いたディレクトリに `lib-users.sh` とそれが読む `root-directory.sh` を写し、本物の根(この
# 判定表の根)をカレントにして走らせ、`FUNCNEST=1`(QE2)・`TMOUT=0.000001`(QE3)を付けたときの答えが、付けずに走らせたときの答えと
# 違う(`違う`。同じなら `同じ`)ことを示す。
#
# W1・W2 は、パイプの容量を超える並びを、here-string の一時ファイルを書けなくして(`cases-fixtures.sh` の
# `with_unwritable_here_string`)渡し、QA(W1)・QO(W2)の答えが `照らせない` になることを見る。`own-set` は、並びのどのオプションも
# 立っていないもの。W2 が書けなくするのは、`raised_set_options` を行に分ける here-string。
#
# 使い方: bash harness/githooks/lib/inherited-shell-state-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。既定の `set -o` を読めない・`SHELLOPTS` に並べるものが 1 つも無ければ、
# ケースを走らせずに NG の行を出して exit 1。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

lib_path=harness/githooks/lib/inherited-shell-state.sh

# R の期待が `2 個(nounset,pipefail)` でない使う側。1 行 `<根からのパス>|<頭の後の自分の set -o の、既定と違うもの>`。
own_set_options="$(cat <<'own_set_options'
.github/scripts/check-duplicate-issue-pr.sh|3 個(errexit,nounset,pipefail)
.github/scripts/check-pr-closing-issue.sh|3 個(errexit,nounset,pipefail)
harness/deps/resolve.sh|3 個(errexit,nounset,pipefail)
harness/records/count.sh|3 個(errexit,nounset,pipefail)
own_set_options
)"

# lib を読めないときに理由の行を出さずに 127 で終わる使う側(表に無い使う側は、理由の行を出して 2 で終わる)。1 行 `<根からのパス>`。
reasonless_users="$(cat <<'reasonless_users'
.github/scripts/check-duplicate-issue-pr.sh
.github/scripts/check-pr-closing-issue.sh
.github/scripts/check-red-commits.sh
.github/scripts/check-timeout-minutes.sh
.github/scripts/lock-publish-age.sh
.github/scripts/red-commits.sh
.github/scripts/upsert-sticky-comment.sh
reasonless_users
)"

# FX・QFX が受け継がせる export された関数と、それと同じ名前の変数。
exported_function="$(silent_function_entry_of function_from_environment)"
exported_function_namesake=function_from_environment=1

# `FX:<一覧の最初の使う側>:unset・declare・local・set`・`QFX:<一覧の最初の使う側>:unset・declare・local・set` が一緒に受け継がせる、
# 何もしない組み込みと同じ名前の export された関数。
silent_unset="$(silent_function_entry_of unset)"
silent_declare="$(silent_function_entry_of declare)"
silent_local="$(silent_function_entry_of local)"
silent_set="$(silent_function_entry_of set)"

# FG・QFG と `FX:<一覧の最初の使う側>:unset・declare・local・set` が受け継がせる、名前にパターンの字を持つ export された関数と、その名前。
glob_named_function="$(silent_function_entry_of 'a*')"
glob_named_function_name='a*'

# A・QA で bash のコマンドラインのオプションにする `set -o` のオプション。1 行 `set -o <名前>`(既定で立っていないものを立てる)か
# `set +o <名前>`(既定で立っているものを下ろす)。
command_line_set_options="$(cat <<'command_line_set_options'
set -o xtrace
set -o verbose
set -o errexit
set -o errtrace
set -o functrace
set +o braceexpand
set +o hashall
command_line_set_options
)"
command_line_options=()
while read -r _ option_flag option_name; do
  command_line_options+=("$option_flag" "$option_name")
done <<<"$command_line_set_options"

default_set_options="$(exec -c "$BASH" -c 'set +o')"
if [ -z "$default_set_options" ]; then
  echo 'NG   環境を空にして起こした bash から既定の set -o のオプションを読めなかった'
  exit 1
fi
raised_set_options="$(raised_set_options_of "$default_set_options")"
if [ -z "$raised_set_options" ]; then
  echo 'NG   既定で立っていない set -o のオプションのうち、SHELLOPTS に並べるものが 1 つも無い'
  exit 1
fi

real_root="$work/real"
unreadable_root="$work/unreadable"
fake_root="$work/fake"
mkdir -p "$real_root/${lib_path%/*}" "$unreadable_root" "$fake_root/${lib_path%/*}" || exit 1
cp -- "$repo_root/$lib_path" "$real_root/$lib_path" || exit 1
printf '%s\n' 'reset_inherited_shell_state() { return 0; }' >"$fake_root/$lib_path" || exit 1
bash_env_file="$work/bash-env"
printf '%s\n' 'function_from_bash_env() { :; }' >"$bash_env_file" || exit 1
underscore_ifs_bash_env_file="$work/underscore-ifs-bash-env"
printf '%s\n' 'IFS=_' >"$underscore_ifs_bash_env_file" || exit 1
fake_lib_users_dir="$work/fake-lib-users"
mkdir -p "$fake_lib_users_dir" || exit 1
cp -- "$repo_root/harness/githooks/lib/lib-users.sh" "$repo_root/harness/githooks/lib/root-directory.sh" "$fake_lib_users_dir/" || exit 1
cp -- "$fake_root/$lib_path" "$fake_lib_users_dir/${lib_path##*/}" || exit 1

# 使う側の頭の写しを、根の下の元と同じ根からのパスへ置く(写し方はこの判定表の冒頭)。
#
# $1 使う側の根からのパス
# $2 置く根
#
# 戻り値: 戻す行が無い・置けなければ 1
place_head_copy() {
  mkdir -p "$(dirname -- "$2/$1")" || return 1
  {
    awk '
      restored {
        copied = ($0 ~ /^[[:space:]]*(#|$)/ || $0 ~ /^set[[:space:]]/)
        if (copied) { print; next }
        exit
      }
      { print }
      $0 ~ /^reset_inherited_shell_state[[:space:]]/ { restored = 1 }
      END { exit restored ? 0 : 1 }
    ' "$repo_root/$1" || return 1
    cat <<'OBSERVING'
set +o >"$1/own-set"
"$BASH" -c 'set +o' >"$1/child-set"
"$BASH" -c 'printf "%s\n" "${POSIXLY_CORRECT-未設定}"' >"$1/child-posixly-correct"
builtin declare -F >"$1/own-functions"
"$BASH" -c 'builtin declare -F' >"$1/child-functions"
printf '%s\n' "${FUNCNEST-未設定}・${TMOUT-未設定}" >"$1/own-limits"
"$BASH" -c 'printf "%s\n" "${FUNCNEST-未設定}・${TMOUT-未設定}"' >"$1/child-limits"
"$BASH" -c 'if [ -n "${BASH_ENV+set}" ]; then echo 有り; else echo 未設定; fi' >"$1/child-bash-env"
OBSERVING
  } >"$2/$1"
}

# 根をカレントにして頭の写しを走らせ(走らせ方はこの判定表の冒頭)、終了コードを書き出し場所の `status`、標準出力を `stdout`、標準
# エラーを `stderr` へ書く。
#
# $1 根
# $2 使う側の根からのパス
# $3 書き出し場所(無ければ作る)
# $4.. 環境に足す `<名前>=<値>`(無くてもよい)
run_head_copy() {
  local root="$1" user="$2" observed="$3"
  shift 3
  run_head_copy_started_by "$root" "$user" "$observed" "$@" "$BASH"
}

# `run_head_copy` と同じように頭の写しを走らせる。頭の写しを起こすコマンドは呼ぶ側が渡す。
#
# $1   根
# $2   使う側の根からのパス
# $3   書き出し場所(無ければ作る)
# $4.. `env` に渡す、環境に足す `<名前>=<値>`(無くてもよい)と、その後ろに起こす bash とそのオプション
run_head_copy_started_by() {
  local root="$1" user="$2" observed="$3"
  shift 3
  mkdir -p "$observed" || return 1
  (
    cd "$root" || exit 1
    env -u SHELLOPTS -u POSIXLY_CORRECT -u BASHOPTS "$@" "$user" "$observed" </dev/null >"$observed/stdout" 2>"$observed/stderr"
  )
  echo "$?" >"$observed/status"
}

# 頭の後まで届かなかったときの答え `頭の後まで届かなかった(終了コード <n>・標準エラーの最後の行 <行>)` を出す。
#
# $1 書き出し場所
unreached_answer_of() {
  printf '頭の後まで届かなかった(終了コード %s・標準エラーの最後の行 %s)\n' "$(cat "$1/status")" "$(tail -n 1 "$1/stderr")"
}

# 書き出し場所の `set +o` のファイルの、既定(渡した `set +o` の出力)と違うオプションを `differing_answer_of` の形で出す。ファイルが
# 無ければ `unreached_answer_of` の答え。
#
# $1 書き出し場所
# $2 ファイル名(`own-set` か `child-set`)
# $3 比べる相手の `set +o` の出力
set_differences_answer_of() {
  if [ ! -f "$1/$2" ]; then
    unreached_answer_of "$1"
    return 0
  fi
  differing_answer_of "$(differing_options_of "$3" "$(cat "$1/$2")")"
}

# O の答え。付けずに走らせた側と付けて走らせた側の `own-set` を比べ、違うオプションを `differing_answer_of` の形で出す。どちらかが
# 頭の後まで届かなければ、届かなかった側の `unreached_answer_of` の答え(付けずに走らせた側は頭に `受け継がない側 ` を付ける)。
#
# $1 付けずに走らせた書き出し場所
# $2 付けて走らせた書き出し場所
own_set_change_answer_of() {
  if [ ! -f "$1/own-set" ]; then
    echo "受け継がない側 $(unreached_answer_of "$1")"
    return 0
  fi
  set_differences_answer_of "$2" own-set "$(cat "$1/own-set")"
}

# N の答え(形はこの判定表の冒頭)。
#
# $1 付けずに走らせた書き出し場所
# $2 `SHELLOPTS=posix` を付けて走らせた書き出し場所
# $3 使う側の根からのパス
unreadable_lib_answer_of() {
  local plain_status posix_status plain_line posix_line reason_line=無し posix_answer head
  plain_status="$(cat "$1/status")"
  posix_status="$(cat "$2/status")"
  plain_line="$(tail -n 1 "$1/stderr")"
  posix_line="$(tail -n 1 "$2/stderr")"
  head="${3##*/}"
  head="${head%.sh}"
  [[ "$plain_line" == "$head: "* ]] && reason_line=有り
  posix_answer="違う(終了コード $posix_status・標準エラーの最後の行 $posix_line)"
  [ "$plain_status/$plain_line" = "$posix_status/$posix_line" ] && posix_answer=同じ
  printf '受け継がない側 終了コード %s・理由の行 %s・posix の側 %s\n' "$plain_status" "$reason_line" "$posix_answer"
}

# N の期待の、受け継がない側の終了コードと理由の行 `終了コード <n>・理由の行 <有り / 無し>`。表 `reasonless_users` にある使う側なら
# `終了コード 127・理由の行 無し`、無ければ `終了コード 2・理由の行 有り`。表を読めなければ
# `表 reasonless_users を読めない`(どの答えとも一致しない)。
#
# $1 使う側の根からのパス
unreadable_lib_expectation_of() {
  local reasonless_rows
  reasonless_rows="$(row_count_of "$reasonless_users" "$1")" || {
    echo '表 reasonless_users を読めない'
    return 0
  }
  if [ "$reasonless_rows" = 0 ]; then
    echo '終了コード 2・理由の行 有り'
    return 0
  fi
  echo '終了コード 127・理由の行 無し'
}

# P・QP の答え `posix <on / off>・子の POSIXLY_CORRECT <値>`。どちらかのファイルが無ければ `unreached_answer_of` の答え。
#
# $1 書き出し場所
posix_answer_of() {
  local posix=off both_written=no
  [ -f "$1/own-set" ] && [ -f "$1/child-posixly-correct" ] && both_written=yes
  if [ "$both_written" = no ]; then
    unreached_answer_of "$1"
    return 0
  fi
  grep -qx 'set -o posix' "$1/own-set" && posix=on
  printf 'posix %s・子の POSIXLY_CORRECT %s\n' "$posix" "$(cat "$1/child-posixly-correct")"
}

# 渡した `set +o` の行のうち、`own-set` に無いものが無ければ `届く`、あれば `届かない(<名前>,…)`(名前は行の 3 語目)。`own-set` が
# 無ければ `unreached_answer_of` の答え。
# 渡した行を 1 つも読めなければ `照らせない`。
#
# $1 書き出し場所
# $2 `set +o` の行(1 行 1 つ)
set_lines_reached_answer_of() {
  local line missing=()
  local scanned=0
  if [ ! -f "$1/own-set" ]; then
    unreached_answer_of "$1"
    return 0
  fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    scanned=$((scanned + 1))
    grep -qxF "$line" "$1/own-set" || missing+=("${line##* }")
  done <<<"$2"
  [ "$scanned" -gt 0 ] || { echo 照らせない; return 0; }
  if [ "${#missing[@]}" -eq 0 ]; then
    echo 届く
    return 0
  fi
  printf '届かない(%s)\n' "$(IFS=,; echo "${missing[*]}")"
}

# QO の答え。`raised_set_options` に並べたオプションのうち、`own-set` で立っていないものが無ければ `届く`、あれば
# `届かない(<名前>,…)`。`own-set` が無ければ `unreached_answer_of` の答え。並べたオプションを 1 つも読めなければ `照らせない`。
#
# $1 書き出し場所
raised_reached_answer_of() {
  set_lines_reached_answer_of "$1" "$(tr ':' '\n' <<<"$raised_set_options" | sed 's/^/set -o /')"
}

# QC の答え。`child-set` で noglob が立っていれば `届く`、いなければ `届かない`。`child-set` が無ければ `unreached_answer_of` の答え。
#
# $1 書き出し場所
noglob_reached_answer_of() {
  if [ ! -f "$1/child-set" ]; then
    unreached_answer_of "$1"
    return 0
  fi
  if grep -qx 'set -o noglob' "$1/child-set"; then
    echo 届く
    return 0
  fi
  echo 届かない
}

# 書き出し場所に渡したファイルがすべてあれば 0、1 つでも無ければ `unreached_answer_of` の答えを出して 1 を返す。
#
# $1   書き出し場所
# $2.. ファイル名
written_or_unreached_answer_of() {
  local observed="$1" name
  shift
  for name in "$@"; do
    if [ ! -f "$observed/$name" ]; then
      unreached_answer_of "$observed"
      return 1
    fi
  done
  return 0
}

# FN・QFN の答え `自身 <FUNCNEST>・<TMOUT> / 子 <FUNCNEST>・<TMOUT>`。どちらかのファイルが無ければ `unreached_answer_of` の答え。
#
# $1 書き出し場所
limits_answer_of() {
  written_or_unreached_answer_of "$1" own-limits child-limits || return 0
  printf '自身 %s / 子 %s\n' "$(cat "$1/own-limits")" "$(cat "$1/child-limits")"
}

# 書き出し場所の関数の一覧のファイルが、渡した名前の関数を持てば `有り`、持たなければ `無し` を出す。
#
# $1 関数の名前
# $2 関数の一覧のファイル(`builtin declare -F` の出力)
has_function_answer_of() {
  local answer=無し
  awk -v name="$1" '$3 == name { found = 1 } END { exit found ? 0 : 1 }' "$2" && answer=有り
  echo "$answer"
}

# FX・QFX・FG・QFG の答え `自身 <有り / 無し> / 子 <有り / 無し>`(渡した名前の関数を持つか)。どちらかのファイルが無ければ
# `unreached_answer_of` の答え。
#
# $1 書き出し場所
# $2 関数の名前
function_presence_answer_of() {
  written_or_unreached_answer_of "$1" own-functions child-functions || return 0
  printf '自身 %s / 子 %s\n' "$(has_function_answer_of "$2" "$1/own-functions")" "$(has_function_answer_of "$2" "$1/child-functions")"
}

# 関数の一覧のファイルが持つ関数のうち、渡した名前のものを並べ替えて `,` でつないで出す。1 つも無ければ `無し`。
#
# $1   関数の一覧のファイル(`builtin declare -F` の出力)
# $2.. 関数の名前
listed_functions_in() {
  local file="$1" names
  shift
  names="$(
    awk 'NR == FNR { listed[$0] = 1; next } $3 in listed { print $3 }' <(printf '%s\n' "$@") "$file" | LC_ALL=C sort -u | paste -sd ',' -
  )"
  echo "${names:-無し}"
}

# `FX:<一覧の最初の使う側>:unset・declare・local・set`・`QFX:<一覧の最初の使う側>:unset・declare・local・set` の答え
# `自身 <持つ名前 / 無し> / 子 <持つ名前 / 無し>`(`listed_functions_in` の形)。どちらかのファイルが無ければ `unreached_answer_of` の答え。
#
# $1   書き出し場所
# $2.. 関数の名前
kept_functions_answer_of() {
  local observed="$1"
  shift
  written_or_unreached_answer_of "$observed" own-functions child-functions || return 0
  printf '自身 %s / 子 %s\n' "$(listed_functions_in "$observed/own-functions" "$@")" "$(listed_functions_in "$observed/child-functions" "$@")"
}

# BE・QBE の答え `自身の関数 <有り / 無し>・子の BASH_ENV <有り / 未設定>`(自身が関数 `function_from_bash_env` を持つか)。どちらかの
# ファイルが無ければ `unreached_answer_of` の答え。
#
# $1 書き出し場所
bash_env_answer_of() {
  written_or_unreached_answer_of "$1" own-functions child-bash-env || return 0
  printf '自身の関数 %s・子の BASH_ENV %s\n' \
    "$(has_function_answer_of function_from_bash_env "$1/own-functions")" "$(cat "$1/child-bash-env")"
}

# R の期待。表 `own_set_options` の使う側の行の値か、表に無ければ `2 個(nounset,pipefail)`。
#
# $1 使う側の根からのパス
expected_own_set_options_of() {
  row_rest_of "$1" <<<"$own_set_options" || echo '2 個(nounset,pipefail)'
}

# 本物の根(この判定表の根)をカレントにして `lib-users.sh` を走らせ、`終了コード <n>・出力 <行数> 行` を出す(出力は標準出力と標準
# エラーを合わせたもの)。
#
# $1   走らせる `lib-users.sh` のパス(本物の根からのパスか絶対パス)
# $2.. 環境に足す `<名前>=<値>`(無くてもよい)
lib_users_answer_of() {
  local script="$1" output status lines=0
  shift
  output="$(cd "$repo_root" && env -u SHELLOPTS -u POSIXLY_CORRECT -u BASHOPTS "$@" "$BASH" "$script" </dev/null 2>&1)"
  status=$?
  [ -n "$output" ] && lines="$(wc -l <<<"$output")"
  printf '終了コード %s・出力 %s 行\n' "$status" "${lines//[[:space:]]/}"
}

# QE2・QE3 の答え。偽の lib を読む `lib-users.sh` を、渡した `<名前>=<値>` を足して走らせた `lib_users_answer_of` の答えが、足さずに
# 走らせた答えと同じなら `同じ`、違えば `違う` を出す。
#
# $@ 環境に足す `<名前>=<値>`
fake_lib_users_change_answer_of() {
  if [ "$(lib_users_answer_of "$fake_lib_users_dir/lib-users.sh" "$@")" = "$(lib_users_answer_of "$fake_lib_users_dir/lib-users.sh")" ]; then
    echo 同じ
    return 0
  fi
  echo 違う
}

users="$(lib_users_of "$repo_root" "$lib_path")"
users_answer=読めない
[ -n "$users" ] && users_answer=読めた
report 読めた "$users_answer" "L1 $lib_path の # 使う側 の一覧から使う側を 1 本以上読む"

first_user=""
index=0
before=$cases_reported
while IFS= read -r user; do
  [ -n "$user" ] || continue
  index=$((index + 1))
  [ -n "$first_user" ] || first_user="$user"
  observed="$work/observed/$index"
  placed=yes
  for root in "$real_root" "$unreadable_root" "$fake_root"; do
    place_head_copy "$user" "$root" || placed=no
  done
  if [ "$placed" = no ]; then
    report 置けた "戻す行が無いか、頭の写しを置けなかった" "H:$user 頭の写しを置く"
    continue
  fi

  run_head_copy "$unreadable_root" "$user" "$observed/unreadable-plain"
  run_head_copy "$unreadable_root" "$user" "$observed/unreadable-posix" SHELLOPTS=posix
  report "受け継がない側 $(unreadable_lib_expectation_of "$user")・posix の側 同じ" \
    "$(unreadable_lib_answer_of "$observed/unreadable-plain" "$observed/unreadable-posix" "$user")" \
    "N:$user SHELLOPTS=posix を受け継いで lib を読めない使う側は、受け継がないときと同じ終了コード・同じ最後の行で終わり、受け継がないときは表 reasonless_users の使う側なら理由の行無しの 127、それ以外は理由の行有りの 2"

  run_head_copy "$real_root" "$user" "$observed/plain"
  run_head_copy "$real_root" "$user" "$observed/raised" SHELLOPTS="$raised_set_options"
  report 無し "$(own_set_change_answer_of "$observed/plain" "$observed/raised")" \
    "O:$user 既定で立っていない set -o を SHELLOPTS で受け継いでも、頭の後の自分の set -o は受け継がないときと同じ"

  run_head_copy "$real_root" "$user" "$observed/noglob" SHELLOPTS=noglob
  report 無し "$(set_differences_answer_of "$observed/noglob" child-set "$default_set_options")" \
    "C:$user SHELLOPTS=noglob を受け継いでも、頭の後に起こした子の bash は既定と違う set -o を持たない"

  run_head_copy "$real_root" "$user" "$observed/posixly-correct" POSIXLY_CORRECT=1
  report 'posix off・子の POSIXLY_CORRECT 未設定' "$(posix_answer_of "$observed/posixly-correct")" \
    "P:$user POSIXLY_CORRECT=1 を受け継いでも、頭の後は posix でなく、子の bash の環境に POSIXLY_CORRECT は無い"

  report "$(expected_own_set_options_of "$user")" "$(set_differences_answer_of "$observed/plain" own-set "$default_set_options")" \
    "R:$user 受け継がない使う側の頭の後の自分の set -o の、既定と違うものは、使う側の set の行が立てたもの"

  run_head_copy_started_by "$real_root" "$user" "$observed/command-line" SHELLOPTS=emacs "$BASH" "${command_line_options[@]}"
  report 無し "$(own_set_change_answer_of "$observed/plain" "$observed/command-line")" \
    "A:$user コマンドラインのオプションと SHELLOPTS=emacs で set -o を立て・下ろして起こされても、頭の後の自分の set -o は何も付けずに起こしたときと同じ"

  run_head_copy "$fake_root" "$user" "$observed/fake-raised" SHELLOPTS="$raised_set_options"
  report 届く "$(raised_reached_answer_of "$observed/fake-raised")" \
    "QO:$user 何もしない偽の lib では、SHELLOPTS に並べた set -o が頭の後の自分のシェルまで届く(O の対照)"

  run_head_copy "$fake_root" "$user" "$observed/fake-noglob" SHELLOPTS=noglob
  report 届く "$(noglob_reached_answer_of "$observed/fake-noglob")" \
    "QC:$user 何もしない偽の lib では、受け継いだ noglob が頭の後に起こした子の bash まで届く(C の対照)"

  run_head_copy_started_by "$fake_root" "$user" "$observed/fake-command-line" SHELLOPTS=emacs "$BASH" "${command_line_options[@]}"
  report 届く "$(set_lines_reached_answer_of "$observed/fake-command-line" "$command_line_set_options"$'\n''set -o emacs')" \
    "QA:$user 何もしない偽の lib では、コマンドラインのオプションと SHELLOPTS=emacs で立て・下ろした set -o が頭の後の自分のシェルまで届く(A の対照)"

  run_head_copy "$real_root" "$user" "$observed/limits" FUNCNEST=1 TMOUT=5
  report '自身 未設定・未設定 / 子 未設定・未設定' "$(limits_answer_of "$observed/limits")" \
    "FN:$user FUNCNEST=1・TMOUT=5 を受け継いでも、頭の後の自分のシェルにも子の bash の環境にも FUNCNEST・TMOUT は無い"

  run_head_copy "$real_root" "$user" "$observed/exported-function" "$exported_function" "$exported_function_namesake"
  report '自身 無し / 子 無し' "$(function_presence_answer_of "$observed/exported-function" function_from_environment)" \
    "FX:$user export された関数とそれと同じ名前の変数を受け継いでも、頭の後の自分のシェルも子の bash もその関数を持たない"

  run_head_copy "$real_root" "$user" "$observed/bash-env" BASH_ENV="$(bash_env_value_of "$bash_env_file")"
  report '自身の関数 無し・子の BASH_ENV 未設定' "$(bash_env_answer_of "$observed/bash-env")" \
    "BE:$user BASH_ENV を受け継いでも、頭の後の自分のシェルはそれが定義した関数を持たず、子の bash の環境に BASH_ENV は無い"

  run_head_copy "$fake_root" "$user" "$observed/fake-limits" FUNCNEST=1 TMOUT=5
  report '自身 1・5 / 子 1・5' "$(limits_answer_of "$observed/fake-limits")" \
    "QFN:$user 何もしない偽の lib では、受け継いだ FUNCNEST=1・TMOUT=5 が頭の後の自分のシェルにも子の bash にも届く(FN の対照)"

  run_head_copy "$fake_root" "$user" "$observed/fake-exported-function" "$exported_function" "$exported_function_namesake"
  report '自身 有り / 子 有り' "$(function_presence_answer_of "$observed/fake-exported-function" function_from_environment)" \
    "QFX:$user 何もしない偽の lib では、受け継いだ export された関数が頭の後の自分のシェルにも子の bash にも届く(FX の対照)"

  run_head_copy "$fake_root" "$user" "$observed/fake-bash-env" BASH_ENV="$(bash_env_value_of "$bash_env_file")"
  report '自身の関数 有り・子の BASH_ENV 有り' "$(bash_env_answer_of "$observed/fake-bash-env")" \
    "QBE:$user 何もしない偽の lib では、BASH_ENV が定義した関数が頭の後の自分のシェルに残り、子の bash の環境に BASH_ENV がある(BE の対照)"
done <<<"$users"
report_cases_ran '# 使う側 の一覧' "$before"

qp_label="QP 何もしない偽の lib では、POSIXLY_CORRECT=1 を受け継いだ使う側は頭の後も posix で、子の bash の POSIXLY_CORRECT は 1(P の対照)"
if [ -n "$first_user" ]; then
  run_head_copy "$fake_root" "$first_user" "$work/observed/fake-posixly-correct" POSIXLY_CORRECT=1
  report 'posix on・子の POSIXLY_CORRECT 1' "$(posix_answer_of "$work/observed/fake-posixly-correct")" "$qp_label"
else
  report 'posix on・子の POSIXLY_CORRECT 1' '使う側を読めない' "$qp_label"
fi

builtin_named_label="FX:$first_user:unset・declare・local・set 何もしない unset・declare・local・set の export された関数と、IFS を _ にする BASH_ENV と BASHOPTS=nullglob と一緒に受け継いでも、頭の後の自分のシェルも子の bash も、一緒に受け継いだ export された関数 function_from_environment・a* を持たない"
fake_builtin_named_label="QFX:$first_user:unset・declare・local・set 何もしない偽の lib では、FX:$first_user:unset・declare・local・set と同じものと一緒に受け継いだ function_from_environment・a* が頭の後の自分のシェルにも子の bash にも届く(FX:$first_user:unset・declare・local・set の対照)"
fake_builtin_named_expected="自身 $glob_named_function_name,function_from_environment / 子 $glob_named_function_name,function_from_environment"
builtin_named_inherited=(
  BASHOPTS=nullglob BASH_ENV="$(bash_env_value_of "$underscore_ifs_bash_env_file")" "$silent_unset" "$silent_declare" "$silent_local" "$silent_set"
  "$glob_named_function" "$exported_function" "$exported_function_namesake"
)
if [ -n "$first_user" ]; then
  run_head_copy "$real_root" "$first_user" "$work/observed/builtin-named" "${builtin_named_inherited[@]}"
  report '自身 無し / 子 無し' \
    "$(kept_functions_answer_of "$work/observed/builtin-named" function_from_environment "$glob_named_function_name")" "$builtin_named_label"
  run_head_copy "$fake_root" "$first_user" "$work/observed/fake-builtin-named" "${builtin_named_inherited[@]}"
  report "$fake_builtin_named_expected" \
    "$(kept_functions_answer_of "$work/observed/fake-builtin-named" function_from_environment "$glob_named_function_name")" \
    "$fake_builtin_named_label"
else
  report '自身 無し / 子 無し' '使う側を読めない' "$builtin_named_label"
  report "$fake_builtin_named_expected" '使う側を読めない' "$fake_builtin_named_label"
fi

for glob_option in nullglob failglob; do
  glob_label="FG:$first_user:$glob_option 名前にパターンの字を持つ export された関数 a* を BASHOPTS=$glob_option と受け継いでも、頭の後の自分のシェルも子の bash も a* を持たない"
  fake_glob_label="QFG:$first_user:$glob_option 何もしない偽の lib では、BASHOPTS=$glob_option と受け継いだ a* が頭の後の自分のシェルにも子の bash にも届く(FG:$first_user:$glob_option の対照)"
  if [ -z "$first_user" ]; then
    report '自身 無し / 子 無し' '使う側を読めない' "$glob_label"
    report '自身 有り / 子 有り' '使う側を読めない' "$fake_glob_label"
    continue
  fi
  run_head_copy "$real_root" "$first_user" "$work/observed/glob-$glob_option" BASHOPTS="$glob_option" "$glob_named_function"
  report '自身 無し / 子 無し' "$(function_presence_answer_of "$work/observed/glob-$glob_option" "$glob_named_function_name")" "$glob_label"
  run_head_copy "$fake_root" "$first_user" "$work/observed/fake-glob-$glob_option" BASHOPTS="$glob_option" "$glob_named_function"
  report '自身 有り / 子 有り' "$(function_presence_answer_of "$work/observed/fake-glob-$glob_option" "$glob_named_function_name")" \
    "$fake_glob_label"
done

real_lib_users=harness/githooks/lib/lib-users.sh
report "$(lib_users_answer_of "$real_lib_users")" "$(lib_users_answer_of "$real_lib_users" SHELLOPTS=noglob)" \
  "E1 SHELLOPTS=noglob を受け継いで本物の根で走らせた lib-users.sh は、受け継がないときと同じ終了コード・同じ行数を出す"

lib_users_plain_answer="$(lib_users_answer_of "$real_lib_users")"
report "$lib_users_plain_answer" "$(lib_users_answer_of "$real_lib_users" FUNCNEST=1)" \
  "E2 FUNCNEST=1 を受け継いで本物の根で走らせた lib-users.sh は、受け継がないときと同じ終了コード・同じ行数を出す"
report "$lib_users_plain_answer" "$(lib_users_answer_of "$real_lib_users" TMOUT=0.000001)" \
  "E3 TMOUT=0.000001 を受け継いで本物の根で走らせた lib-users.sh は、受け継がないときと同じ終了コード・同じ行数を出す"
report 違う "$(fake_lib_users_change_answer_of FUNCNEST=1)" \
  "QE2 偽の lib を読む lib-users.sh は、FUNCNEST=1 を受け継ぐと、受け継がないときと違う答えを出す(E2 の対照)"
report 違う "$(fake_lib_users_change_answer_of TMOUT=0.000001)" \
  "QE3 偽の lib を読む lib-users.sh は、TMOUT=0.000001 を受け継ぐと、受け継がないときと違う答えを出す(E3 の対照)"

unset_observed="$work/observed/unset"
place_file_under "$unset_observed" own-set <<<'set +o noglob' || exit 1
repeated_set_lines="$(rows_repeated_past_pipe_capacity_of 'set -o noglob')" || exit 1
report 照らせない \
  "$(with_unwritable_here_string set_lines_reached_answer_of "$unset_observed" "$repeated_set_lines")" \
  "W1 set +o の行の並びを渡す here-string を読めなければ、届くと答えず、照らせないと答える"
repeated_set_options="$(rows_repeated_past_pipe_capacity_of noglob | paste -sd ':' -)" || exit 1
report 照らせない \
  "$(raised_set_options="$repeated_set_options"
    with_unwritable_here_string raised_reached_answer_of "$unset_observed")" \
  "W2 SHELLOPTS に並べた並びを行に分ける here-string を読めなければ、届くと答えず、照らせないと答える"

exit "$cases_failed"
