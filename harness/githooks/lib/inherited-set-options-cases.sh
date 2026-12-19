#!/usr/bin/env bash
#
# 直接走る使う側(`harness/githooks/lib/default-shell-options.sh` の冒頭の `# 使う側` の一覧の項。`cases-fixtures.sh` の `lib_users_of`)が、
# 受け継いだ `SHELLOPTS`・`POSIXLY_CORRECT` によらず、戻す行の後を既定の `set -o` と自分の `set` の行だけで走り、lib を読めないときの
# 終了コードの約束を守るかの判定表。
#
# 使う側ごとに「頭の写し」を作り、一時ディレクトリの根に、元と同じ根からのパスで置く。頭の写しは、使う側の 1 行目から、字下げしない
# `restore_default_shell_options` で始まる最初の行(戻す行)までと、その後ろに続く空行・`#` の行(字下げしたものも)・字下げしない
# `set` の行。その後ろに次の 3 行を足す(`$1` は書き出し場所)。`set +o` はコマンド置換の中では取らない。
# - 自分のシェルの `set +o` を `own-set` へ
# - 子の bash(`"$BASH" -c`)の `set +o` を `child-set` へ
# - 子の bash の `POSIXLY_CORRECT` の値(無ければ `未設定`)を `child-posixly-correct` へ
# 写しは、戻す行の後ろの、それ以外の行(`shopt` の行・別の lib を読む行・代入など)で止まる。止まった行より後ろは写さないので、そこで
# 変えるもの(shopt・別の lib が変えるもの)は照らさない(見逃しへ倒れる)。止まった行より後ろの `set` の行も写さないので、そうした
# 使う側は R で落ちる(落とす側へ倒れる)。戻す行が無い使う側は、ケースを走らせずに、そのことを NG の行で出す。
#
# 根は 3 つ。どれも頭の写しを置き、lib だけを変える。
# - 本物の根: lib を元と同じ根からのパスへ写す(O・C・P・R・A)
# - 読めない根: lib を置かない(N)
# - 偽の根: lib の代わりに、何もせずに 0 を返す `restore_default_shell_options` だけを定義する偽の lib を置く(対照の Q)
# 頭の写しは、根をカレントにして、標準入力を空にし、`SHELLOPTS`・`POSIXLY_CORRECT`・`BASHOPTS` を外した環境にケースの変数を足して、
# `"$BASH" <根からのパス> <書き出し場所>` で走らせる(A・QA は `"$BASH"` の後ろにコマンドラインのオプションを足す)。既定の `set -o` は、
# 環境を空にして起こした bash の `set +o`。`SHELLOPTS` に並べる並びは `cases-fixtures.sh` の `raised_set_options_of`。
#
# A・QA のコマンドラインのオプションは、下の表 `command_line_set_options` の行(`set -o <名前>` か `set +o <名前>`)から `set` を除いた
# `-o <名前>` / `+o <名前>`。emacs はコマンドラインの `-o emacs` では対話でない bash に立たない(bash 5.2 で確かめた)ので、
# `SHELLOPTS=emacs` を足して立てる。
#
# ケース
# - L1: lib の `# 使う側` の一覧から使う側を 1 本以上読む
# - N:<パス>: 読めない根で `SHELLOPTS=posix` を付けて走らせても、付けずに走らせたときと同じ終了コード・同じ標準エラーの最後の行で
#   終わり、付けずに走らせたときの終了コードは 2 か 127(lib を読めないときの約束)。答えは
#   `受け継がない側 終了コード <n>(2・127 に<届いた / 届かない>)・posix の側 <同じ / 違う(…)>`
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
#
# 使い方: bash harness/githooks/lib/inherited-set-options-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。既定の `set -o` を読めない・`SHELLOPTS` に並べるものが 1 つも無ければ、
# ケースを走らせずに NG の行を出して exit 1。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

lib_path=harness/githooks/lib/default-shell-options.sh

# R の期待が `2 個(nounset,pipefail)` でない使う側。1 行 `<根からのパス>|<頭の後の自分の set -o の、既定と違うもの>`。
own_set_options="$(cat <<'own_set_options'
.github/scripts/check-duplicate-issue-pr.sh|3 個(errexit,nounset,pipefail)
own_set_options
)"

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
printf '%s\n' 'restore_default_shell_options() { return 0; }' >"$fake_root/$lib_path" || exit 1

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
      $0 ~ /^restore_default_shell_options[[:space:]]/ { restored = 1 }
      END { exit restored ? 0 : 1 }
    ' "$repo_root/$1" || return 1
    cat <<'OBSERVING'
set +o >"$1/own-set"
"$BASH" -c 'set +o' >"$1/child-set"
"$BASH" -c 'printf "%s\n" "${POSIXLY_CORRECT-未設定}"' >"$1/child-posixly-correct"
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
unreadable_lib_answer_of() {
  local plain_status posix_status plain_line posix_line reached=届かない posix_answer
  plain_status="$(cat "$1/status")"
  posix_status="$(cat "$2/status")"
  plain_line="$(tail -n 1 "$1/stderr")"
  posix_line="$(tail -n 1 "$2/stderr")"
  case "$plain_status" in
    2 | 127) reached=届いた ;;
  esac
  posix_answer="違う(終了コード $posix_status・標準エラーの最後の行 $posix_line)"
  [ "$plain_status/$plain_line" = "$posix_status/$posix_line" ] && posix_answer=同じ
  printf '受け継がない側 終了コード %s(2・127 に%s)・posix の側 %s\n' "$plain_status" "$reached" "$posix_answer"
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
#
# $1 書き出し場所
# $2 `set +o` の行(1 行 1 つ)
set_lines_reached_answer_of() {
  local line missing=()
  if [ ! -f "$1/own-set" ]; then
    unreached_answer_of "$1"
    return 0
  fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    grep -qxF "$line" "$1/own-set" || missing+=("${line##* }")
  done <<<"$2"
  if [ "${#missing[@]}" -eq 0 ]; then
    echo 届く
    return 0
  fi
  printf '届かない(%s)\n' "$(IFS=,; echo "${missing[*]}")"
}

# QO の答え。`raised_set_options` に並べたオプションのうち、`own-set` で立っていないものが無ければ `届く`、あれば
# `届かない(<名前>,…)`。`own-set` が無ければ `unreached_answer_of` の答え。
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

# R の期待。表 `own_set_options` の使う側の行の値か、表に無ければ `2 個(nounset,pipefail)`。
#
# $1 使う側の根からのパス
expected_own_set_options_of() {
  local path value
  while IFS='|' read -r path value; do
    [ "$path" = "$1" ] || continue
    echo "$value"
    return 0
  done <<<"$own_set_options"
  echo '2 個(nounset,pipefail)'
}

# 本物の根(この判定表の根)をカレントにして `lib-users.sh` を走らせ、`終了コード <n>・出力 <行数> 行` を出す(出力は標準出力と標準
# エラーを合わせたもの)。
#
# $@ 環境に足す `<名前>=<値>`(無くてもよい)
lib_users_answer_of() {
  local output status lines=0
  output="$(cd "$repo_root" && env -u SHELLOPTS -u POSIXLY_CORRECT -u BASHOPTS "$@" "$BASH" harness/githooks/lib/lib-users.sh </dev/null 2>&1)"
  status=$?
  [ -n "$output" ] && lines="$(wc -l <<<"$output")"
  printf '終了コード %s・出力 %s 行\n' "$status" "${lines//[[:space:]]/}"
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
  plain_status="$(cat "$observed/unreadable-plain/status")"
  report "受け継がない側 終了コード $plain_status(2・127 に届いた)・posix の側 同じ" \
    "$(unreadable_lib_answer_of "$observed/unreadable-plain" "$observed/unreadable-posix")" \
    "N:$user SHELLOPTS=posix を受け継いで lib を読めない使う側は、受け継がないときと同じ終了コード 2 か 127・同じ最後の行で終わる"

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
done <<<"$users"
report_cases_ran '# 使う側 の一覧' "$before"

qp_label="QP 何もしない偽の lib では、POSIXLY_CORRECT=1 を受け継いだ使う側は頭の後も posix で、子の bash の POSIXLY_CORRECT は 1(P の対照)"
if [ -n "$first_user" ]; then
  run_head_copy "$fake_root" "$first_user" "$work/observed/fake-posixly-correct" POSIXLY_CORRECT=1
  report 'posix on・子の POSIXLY_CORRECT 1' "$(posix_answer_of "$work/observed/fake-posixly-correct")" "$qp_label"
else
  report 'posix on・子の POSIXLY_CORRECT 1' '使う側を読めない' "$qp_label"
fi

report "$(lib_users_answer_of)" "$(lib_users_answer_of SHELLOPTS=noglob)" \
  "E1 SHELLOPTS=noglob を受け継いで本物の根で走らせた lib-users.sh は、受け継がないときと同じ終了コード・同じ行数を出す"

exit "$cases_failed"
