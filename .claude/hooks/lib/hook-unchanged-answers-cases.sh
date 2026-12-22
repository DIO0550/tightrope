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

canary_path="$work/canary-path"
empty_path="$work/empty-path"
mkdir -p "$empty_path" || exit 1
place_program "$canary_path/jq" <<<'exit 0' || exit 1
place_program "$canary_path/cargo" <<<'exit 0' || exit 1
git init -q -b claude/issue-51-x "$work/project" || exit 1

fired='hook-canary: このセッションでは PreToolUse のフックが発火しています'
stopped="終了コード 2・$fired"
stopped_without_tools="$stopped / hook-canary: ただし次のコマンドが無く、それを使うフックは黙って素通りします: jq cargo"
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

exit "$cases_failed"
