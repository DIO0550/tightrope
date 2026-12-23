#!/usr/bin/env bash
#
# 受け継いだシェルの設定があっても、`hook-canary.sh` と `session-url-notice.sh` が決まった答えを返すかの判定表。
#
# 走らせ方と答え(「ケース」の項が別のことを書いていれば、そのケースは項のとおり)
# - 作業ツリーの本物のフックを、環境を空にしてから `PATH`・`HOME`(一時ディレクトリ)・`GIT_CONFIG_GLOBAL=/dev/null`・
#   `GIT_CONFIG_NOSYSTEM=1` とケースの変数を足して、`"$BASH"` に絶対パスを渡して走らせる
# - hook-canary.sh には、何もしない偽の `jq`・`cargo` だけを置いた PATH で、コマンドが `echo hook-canary` の PreToolUse の入力を渡す
# - session-url-notice.sh には、この判定表の PATH のまま、ブランチ `claude/issue-51-x` の空のリポジトリを指す `CLAUDE_PROJECT_DIR` と
#   `CLAUDE_CODE_REMOTE_SESSION_ID=cse_abc` を渡し、標準入力は空にする
# - 「PATH に何も無い」ケースは、空のディレクトリを PATH にする
# - 答えは `answer_of` の形(終了コードと、標準出力と標準エラーを合わせた行)。期待は、同じ PATH と入力で何も受け継がないときに
#   返すはずの答え
#
# ケース
# - N1〜N3: 対照。何も受け継がないとき。N2 はコマンドが `echo hello` の入力を渡す
# - H1〜H7: 決まった値を返すだけの export された関数を受け継いだ hook-canary.sh。H3 はコマンドが `echo hello` の入力を渡す
# - H8: `TMOUT=0.000001` を受け継いだ hook-canary.sh。入力は、1 秒待ってから書く
# - H9: hook-canary.sh の置き場をカレントにして、`/` を含まない名前で走らせる
# - U1〜U4: 決まった値を返すだけの export された関数を受け継いだ session-url-notice.sh
# - K1・K2: `cases-fixtures.sh` の `raised_set_options_of` が並べる `set -o` を `SHELLOPTS` で受け継いだ 2 本。xtrace・verbose が
#   標準エラーへ行を足すので、K1 は終了コードだけ、K2 は標準出力だけを見る。戻さなくても同じ答えになる特性で、戻す行が消えても
#   落ちない
# - F1・F2: 素通しする関数 `command` と `FUNCNEST=1` を受け継いだ 2 本
# - P1・P2・S: `SHELLOPTS=errexit` を受け継ぎ、一時ディレクトリをカレントにして走らせる 2 本の写し。隣の `lib/inherited-shell-settings.sh` は、P1 では無く、P2 では構文が
#   壊れていて、S では既定の `set -o` を尋ねる bash を起こせない。hook-canary.sh は、止めた理由の後に、何もせずに
#   終えるフックが素通りすることを知らせる行も出す(M・L1・C1 も同じ)。答えから bash 自身のエラーの行を除く(`without_bash_errors_of`)
# - M: `PATH` に何も無く、何も受け継がずに走らせる、P1 の hook-canary.sh の写し。答えから bash 自身のエラーの行を除く
#   (`without_bash_errors_of`)
# - L1・L2: 何も受け継がずに走らせる、P1 の hook-canary.sh の写し。L1 は標準出力を捨て、終了コードと標準エラーだけを見る。L2 は
#   コマンドが `echo hello` の入力を渡す。答えから bash 自身のエラーの行を除く(`without_bash_errors_of`)
# - C1・C2: 標準入力を読み切って 1 行出し 0 で終わる `reset_inherited_shell_settings` という名前のコマンドを置いた PATH で、
#   何も受け継がずに走らせる、P1 の 2 本の写し。C1 の PATH は、そのコマンド・偽の `jq`・`cargo`・この判定表の PATH の順、
#   C2 の PATH は、そのコマンド・この判定表の PATH の順。答えから bash 自身のエラーの行を除く(`without_bash_errors_of`)
# - E1・E2: 何も受け継がず、標準入力を空にして走らせる、P2 の 2 本の写し。答えは、標準エラーに bash 自身が出した
#   `lib/inherited-shell-settings.sh` のエラーの行があるか(`settings_lib_error_answer_of`)
# - Q1〜Q3: 対照。戻す関数が何もしない lib を置いた写しで、H1・H8・U1 と同じものを受け継ぐと、答えが変わる
# - Q4・Q5: 対照。素の bash に受け継がせると、決まった値を返す関数の綴りは渡した値を返し(Q4)、素通しする関数 `command` の綴りは
#   関数として取り込まれて、引数のコマンドを走らせる(Q5)
#
# 使い方: bash .claude/hooks/lib/hook-unchanged-answers-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。前提を置けなければ exit 1。git が要る。

set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)" || exit 1
hooks_dir="${lib_dir%/*}"

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# フックを、この判定表の冒頭のとおりに環境を空にしてから、ケースの環境を足して走らせる。
#
# $1   フックのパス
# $2   PATH
# $3.. 環境に足す `<名前>=<値>`(無くてもよい)
run_hook() {
  local hook="$1" path="$2"
  shift 2
  env -i PATH="$path" HOME="$work" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 "$@" "$BASH" "$hook"
}

# session-url-notice.sh を、この判定表の冒頭の `CLAUDE_PROJECT_DIR` と `CLAUDE_CODE_REMOTE_SESSION_ID` を足して `run_hook` で走らせる。
#
# $1   PATH
# $2.. 環境に足す `<名前>=<値>`(無くてもよい)
run_url_hook() {
  local path="$1"
  shift
  run_hook "$hooks_dir/session-url-notice.sh" "$path" CLAUDE_PROJECT_DIR="$work/project" CLAUDE_CODE_REMOTE_SESSION_ID=cse_abc "$@"
}

# フックを走らせるコマンドの答えを、`終了コード <n>・<出力>` の 1 行で出す。出力は、標準出力と標準エラーを合わせた行を ` / ` で
# つないだもの。入力はプロセス置換で渡し、フックが読む前に終わっても、書き手の終了コードを見ず、書き手の標準エラー(SIGPIPE を
# 無視した環境での `write error: Broken pipe`)を出力に混ぜない。
#
# $1   入力を書き始めるまで待つ秒数
# $2   入力
# $3.. 走らせるコマンドと引数(`run_hook` か `run_url_hook` の呼び出し)
answer_of() {
  local delay="$1" input="$2" output status
  shift 2
  output="$("$@" 2>&1 < <(sleep "$delay"; printf '%s' "$input" 2>/dev/null))"
  status=$?
  echo "終了コード $status・${output//$'\n'/ / }"
}

# コマンドを、標準出力を捨てて走らせる。`answer_of` に渡すと、答えの出力が標準エラーだけになる。
#
# $@ 走らせるコマンドと引数(`run_hook` か `run_url_hook` の呼び出し)
run_without_stdout() {
  "$@" >/dev/null
}

# hook-canary.sh の `answer_of`。
#
# $1   PATH
# $2   Bash のコマンド
# $3.. 環境に足す `<名前>=<値>`(無くてもよい)
canary_answer_of() {
  local path="$1" command="$2"
  shift 2
  answer_of 0 "$(canary_input_of "$command")" run_hook "$hooks_dir/hook-canary.sh" "$path" "$@"
}

# hook-canary.sh に渡す PreToolUse の入力を出す。
#
# $1 Bash のコマンド
canary_input_of() {
  printf '{"tool_name":"Bash","tool_input":{"command":"%s"}}' "$1"
}

# session-url-notice.sh の `answer_of`。
#
# $1   PATH
# $2.. 環境に足す `<名前>=<値>`(無くてもよい)
url_answer_of() {
  answer_of 0 '' run_url_hook "$@"
}

# 決まった値を返すだけの、その名前の export された関数を受け継がせる環境の `<名前>=<値>` を出す。
#
# $1 関数の名前
# $2 返す値
returning_function_entry_of() {
  printf 'BASH_FUNC_%s%%%%=() { return %s; }\n' "$1" "$2"
}

# session-url-notice.sh を `run_url_hook` で走らせ、標準出力の行だけを ` / ` でつないで出す。
#
# $1   PATH
# $2.. 環境に足す `<名前>=<値>`(無くてもよい)
url_stdout_of() {
  local output
  output="$(run_url_hook "$@" </dev/null 2>/dev/null)"
  echo "${output//$'\n'/ / }"
}

# `answer_of` の答えから、bash 自身が標準エラーへ出した `<ファイル>: line <行>: …` の行を除いて出す。
#
# $1 `answer_of` の答え
without_bash_errors_of() {
  local head="${1%%・*}" lines
  lines="${1#*・}"
  lines="$(printf '%s\n' "${lines// \/ /$'\n'}" | grep -vE '^.+: line [0-9]+: ')"
  echo "$head・${lines//$'\n'/ / }"
}

# フックを標準入力を空にして走らせ、標準エラーに `<…/lib/inherited-shell-settings.sh>: line <行>: …` の行(bash 自身が出す、lib の
# エラーの行)が 1 行以上あれば `エラーの行 あり`、無ければ `エラーの行 無し` を出す。
#
# $@ 走らせるコマンドと引数(`run_hook` か `run_url_hook` の呼び出し)
settings_lib_error_answer_of() {
  local errors found=無し
  errors="$("$@" 2>&1 >/dev/null </dev/null)"
  [[ $errors == *"/$settings_lib: line "* ]] && found=あり
  echo "エラーの行 $found"
}

canary_path="$work/canary-path"
empty_path="$work/empty-path"
mkdir -p "$empty_path" || exit 1
place_program "$canary_path/jq" <<<'exit 0' || exit 1
place_program "$canary_path/cargo" <<<'exit 0' || exit 1
git init -q -b claude/issue-51-x "$work/project" || exit 1

fired='hook-canary: このセッションでは PreToolUse のフックが発火しています'
stopped="終了コード 2・$fired"
stopped_without_tools="$stopped / hook-canary: ただし次のコマンドが無く、それを使うフックは黙って素通りします: jq cargo"
unrestorable_notice='hook-canary: ただし lib/inherited-shell-settings.sh を読めないか、受け継いだ設定を戻せず、そのとき何もせずに終えるフックは黙って素通りします'
passed='終了コード 0・'
url_only='終了コード 0・このセッションの URL: https://claude.ai/code/session_abc'
url_with_issue="$url_only / ブランチ claude/issue-51-x の対象: Issue #51。着手した時点で、この Issue へセッションの URL をコメントする"

read_returns_0="$(returning_function_entry_of read 0)"
printf_returns_0="$(returning_function_entry_of printf 0)"
git_returns_0="$(returning_function_entry_of git 0)"
cd_dirname_pwd_return_1=("$(returning_function_entry_of cd 1)" "$(returning_function_entry_of dirname 1)" "$(returning_function_entry_of pwd 1)")
command_unset_return_1=("$(returning_function_entry_of command 1)" "$(returning_function_entry_of unset 1)")


# 何も受け継がないとき(下のケースの期待の元)

report "$stopped" "$(canary_answer_of "$canary_path" 'echo hook-canary')" \
  'N1 何も受け継がなければ、hook-canary は echo hook-canary を 2 で止める'
report "$passed" "$(canary_answer_of "$canary_path" 'echo hello')" \
  'N2 何も受け継がなければ、hook-canary は echo hello を何も出さずに通す'
report "$url_with_issue" "$(url_answer_of "$PATH")" \
  'N3 何も受け継がなければ、session-url-notice は URL と Issue の行を出して 0 で終わる'


# 受け継いだ関数・TMOUT

report "$stopped" "$(canary_answer_of "$canary_path" 'echo hook-canary' "$read_returns_0")" \
  'H1 0 を返す関数 read を受け継いでも、echo hook-canary を 2 で止める'
report "$stopped" "$(canary_answer_of "$canary_path" 'echo hook-canary' "$(returning_function_entry_of exit 0)")" \
  'H2 0 を返す関数 exit を受け継いでも、echo hook-canary を 2 で止める'
report "$passed" "$(canary_answer_of "$canary_path" 'echo hello' "$(returning_function_entry_of exit 0)")" \
  'H3 0 を返す関数 exit を受け継いでも、echo hello を何も出さずに通す'
report "$stopped" "$(canary_answer_of "$canary_path" 'echo hook-canary' "$printf_returns_0")" \
  'H4 0 を返す関数 printf を受け継いでも、止めた理由を出す'
report "$stopped" "$(canary_answer_of "$canary_path" 'echo hook-canary' "$(returning_function_entry_of '[' 0)")" \
  'H5 0 を返す関数 [ を受け継いでも、揃っているコマンドを無いと言わない'
report "$stopped" "$(canary_answer_of "$canary_path" 'echo hook-canary' "${command_unset_return_1[@]}")" \
  'H6 1 を返す関数 command・unset を受け継いでも、揃っているコマンドを無いと言わない'
report "$stopped_without_tools" \
  "$(canary_answer_of "$empty_path" 'echo hook-canary' "${cd_dirname_pwd_return_1[@]}" "$read_returns_0")" \
  'H7 PATH に何も無く、1 を返す関数 cd・dirname・pwd と 0 を返す関数 read を受け継いでも、echo hook-canary を 2 で止める'
report "$stopped" \
  "$(answer_of 1 "$(canary_input_of 'echo hook-canary')" run_hook "$hooks_dir/hook-canary.sh" "$canary_path" TMOUT=0.000001)" \
  'H8 TMOUT=0.000001 を受け継いで、入力が 1 秒遅れて届いても、echo hook-canary を 2 で止める'
report "$stopped" \
  "$(cd -- "$hooks_dir" && answer_of 0 "$(canary_input_of 'echo hook-canary')" run_hook hook-canary.sh "$canary_path" "$read_returns_0")" \
  'H9 / を含まない名前で呼ばれて 0 を返す関数 read を受け継いでも、echo hook-canary を 2 で止める'

report "$url_with_issue" "$(url_answer_of "$PATH" "$printf_returns_0")" \
  'U1 0 を返す関数 printf を受け継いでも、URL と Issue の行を出す'
report "$url_with_issue" "$(url_answer_of "$PATH" "$(returning_function_entry_of exit 1)")" \
  'U2 1 を返す関数 exit を受け継いでも、0 で終わる'
report "$url_with_issue" "$(url_answer_of "$PATH" "$git_returns_0" "${command_unset_return_1[@]}")" \
  'U3 0 を返す関数 git と 1 を返す関数 command・unset を受け継いでも、Issue の行を出す'
report "$url_only" "$(url_answer_of "$empty_path" "${cd_dirname_pwd_return_1[@]}" "$printf_returns_0")" \
  'U4 PATH に何も無く、1 を返す関数 cd・dirname・pwd と 0 を返す関数 printf を受け継いでも、URL の行を出す'


# 受け継いだ set -o と FUNCNEST

raised_set_options="$(raised_set_options_of "$(exec -c "$BASH" -c 'set +o')")"
if [ -z "$raised_set_options" ]; then
  echo 'NG   SHELLOPTS に並べる set -o のオプションが 1 つも無い'
  exit 1
fi
raised_canary_answer="$(canary_answer_of "$canary_path" 'echo hook-canary' SHELLOPTS="$raised_set_options")"
report '終了コード 2' "${raised_canary_answer%%・*}" \
  'K1 既定で立っていない set -o を並べて受け継いでも、echo hook-canary を 2 で止める(特性)'
report "${url_with_issue#*・}" "$(url_stdout_of "$PATH" SHELLOPTS="$raised_set_options")" \
  'K2 既定で立っていない set -o を並べて受け継いでも、session-url-notice は URL と Issue の行を標準出力へ出す(特性)'

passing_command='BASH_FUNC_command%%=() { builtin command "$@"; }'
report "$stopped" "$(canary_answer_of "$canary_path" 'echo hook-canary' "$passing_command" FUNCNEST=1)" \
  'F1 素通しする関数 command と FUNCNEST=1 を受け継いでも、echo hook-canary を 2 で止める'
report "$url_with_issue" "$(url_answer_of "$PATH" "$passing_command" FUNCNEST=1)" \
  'F2 素通しする関数 command と FUNCNEST=1 を受け継いでも、session-url-notice は URL と Issue の行を出す'


# lib を読めない・戻せない写しと、戻す関数が何もしない写し

settings_lib=lib/inherited-shell-settings.sh
for copy in lib-less broken unstartable idle; do
  mkdir -p "$work/$copy/lib" || exit 1
  cp -- "$hooks_dir/hook-canary.sh" "$hooks_dir/session-url-notice.sh" "$work/$copy/" || exit 1
done
printf '%s\n' 'reset_inherited_shell_settings() {' >"$work/broken/$settings_lib" || exit 1
printf '%s\n' 'reset_inherited_shell_settings() { return 0; }' >"$work/idle/$settings_lib" || exit 1
place_unstartable_empty_env_bash_copy "$hooks_dir/$settings_lib" "$work/unstartable/$settings_lib" || exit 1

cases_before=$cases_reported
while IFS='|' read -r label copy sentence; do
  [ -n "$sentence" ] || continue
  canary_answer="$(cd -- "$work" && hooks_dir="$work/$copy" && canary_answer_of "$canary_path" 'echo hook-canary' SHELLOPTS=errexit)"
  report "$stopped / $unrestorable_notice" "$(without_bash_errors_of "$canary_answer")" \
    "$label:hook-canary.sh errexit を受け継ぎ、$sentence hook-canary も、echo hook-canary を 2 で止め、何もせずに終えるフックの素通りを知らせる"
  url_answer="$(cd -- "$work" && hooks_dir="$work/$copy" && url_answer_of "$PATH" SHELLOPTS=errexit)"
  report "$url_with_issue" "$(without_bash_errors_of "$url_answer")" \
    "$label:session-url-notice.sh errexit を受け継ぎ、$sentence session-url-notice も、URL と Issue の行を出して 0 で終わる"
done <<'UNRESTORABLE'
P1|lib-less|lib/inherited-shell-settings.sh の無い
P2|broken|lib/inherited-shell-settings.sh の構文が壊れた
S|unstartable|既定の set -o を尋ねる bash を起こせない
UNRESTORABLE
report_cases_ran UNRESTORABLE "$cases_before"

canary_answer="$(hooks_dir="$work/lib-less" && canary_answer_of "$empty_path" 'echo hook-canary')"
report "$stopped_without_tools / $unrestorable_notice" "$(without_bash_errors_of "$canary_answer")" \
  'M PATH に何も無く lib/inherited-shell-settings.sh も無い hook-canary は、無いコマンドと lib の両方を知らせる'

canary_answer="$(answer_of 0 "$(canary_input_of 'echo hook-canary')" run_without_stdout run_hook "$work/lib-less/hook-canary.sh" "$canary_path")"
report "$stopped / $unrestorable_notice" "$(without_bash_errors_of "$canary_answer")" \
  'L1 lib/inherited-shell-settings.sh の無い hook-canary は、止めた理由も、何もせずに終えるフックの素通りも、標準エラーへ出す'
canary_answer="$(hooks_dir="$work/lib-less" && canary_answer_of "$canary_path" 'echo hello')"
report "$passed" "$(without_bash_errors_of "$canary_answer")" \
  'L2 lib/inherited-shell-settings.sh の無い hook-canary も、echo hello を何も知らせずに通す'

same_name_path="$work/same-name-path"
place_program "$same_name_path/reset_inherited_shell_settings" <<'SH' || exit 1
cat >/dev/null
echo '同じ名前のコマンドの行'
SH
canary_answer="$(hooks_dir="$work/lib-less" && canary_answer_of "$same_name_path:$canary_path:$PATH" 'echo hook-canary')"
report "$stopped / $unrestorable_notice" "$(without_bash_errors_of "$canary_answer")" \
  'C1 lib/inherited-shell-settings.sh の無い hook-canary は、戻す関数と同じ名前のコマンドが PATH にあっても、echo hook-canary を 2 で止め、何もせずに終えるフックの素通りを知らせる'
url_answer="$(hooks_dir="$work/lib-less" && url_answer_of "$same_name_path:$PATH")"
report "$url_with_issue" "$(without_bash_errors_of "$url_answer")" \
  'C2 lib/inherited-shell-settings.sh の無い session-url-notice は、戻す関数と同じ名前のコマンドが PATH にあっても、URL と Issue の行だけを出す'

report 'エラーの行 あり' "$(settings_lib_error_answer_of run_hook "$work/broken/hook-canary.sh" "$canary_path")" \
  'E1 lib/inherited-shell-settings.sh の構文が壊れた hook-canary は、lib のエラーの行を標準エラーに残す'
report 'エラーの行 あり' "$(hooks_dir="$work/broken" && settings_lib_error_answer_of run_url_hook "$PATH")" \
  'E2 lib/inherited-shell-settings.sh の構文が壊れた session-url-notice は、lib のエラーの行を標準エラーに残す'

report "$passed" "$(hooks_dir="$work/idle" && canary_answer_of "$canary_path" 'echo hook-canary' "$read_returns_0")" \
  'Q1 対照: 戻す関数が何もしない lib では、0 を返す関数 read を受け継ぐと echo hook-canary を通す(H1 の対照)'
report "$passed" "$(answer_of 1 "$(canary_input_of 'echo hook-canary')" run_hook "$work/idle/hook-canary.sh" "$canary_path" TMOUT=0.000001)" \
  'Q2 対照: 戻す関数が何もしない lib では、TMOUT=0.000001 を受け継いで入力が 1 秒遅れて届くと echo hook-canary を通す(H8 の対照)'
report "$passed" "$(hooks_dir="$work/idle" && url_answer_of "$PATH" "$printf_returns_0")" \
  'Q3 対照: 戻す関数が何もしない lib では、0 を返す関数 printf を受け継ぐと session-url-notice は何も出さない(U1 の対照)'

report 3 "$(env "$(returning_function_entry_of git 3)" "$BASH" -c 'git >/dev/null 2>&1; echo "$?"')" \
  'Q4 対照: 3 を返す関数 git を受け継いだ素の bash では、git が 3 を返す'
report 'function 素通し' "$(env "$passing_command" "$BASH" -c 'echo "$(type -t command) $(command echo 素通し)"')" \
  'Q5 対照: 素通しする関数 command を受け継いだ素の bash では、command が関数で、引数のコマンドを走らせる'

exit "$cases_failed"
