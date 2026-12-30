#!/usr/bin/env bash
#
# `.claude/hooks` のフックが、受け継いだ `set -o` のオプション(`SHELLOPTS`・`POSIXLY_CORRECT`)・関数・`FUNCNEST`・`TMOUT`・
# `BASH_ENV` によらず、Claude Code が送る形の入力について受け継がないときと同じ判定(deny / pass)・終了コード・置くもの(印・
# 発火ログ)を返すかの判定表。戻す 6 本
# (`record-firings.sh`・`block-git-during-verification-agent.sh`・`block-parent-session-edit.sh`・
# `track-verification-agent-activity.sh`・`pre-push-check.sh`・`post-merge-review.sh`)を写しで動かして照らし、`.claude/hooks` の
# 直下のフックが頭の 6 行の形を持つかを字句で照らす。
# 6 本のほかのフックは頭の 6 行の形(G1)だけを照らす。受け継いだものの下での振る舞いは、次が見る。
# - `wire-githooks.sh`・`post-edit-rust.sh`: それぞれの `*-test.sh`(`wire-githooks-test.sh`・`post-edit-rust-test.sh`)
# - `hook-canary.sh`・`session-url-notice.sh`: `hook-unchanged-answers-cases.sh`
#
# 写しの組み方
# - 根は一時ディレクトリの下に置き、根とパスは `pwd -P` で組む(physical を受け継いでも、フックが置き場から辿るパスが同じ綴りになる)。
#   PL だけは、本物の根を指す symlink を根にする
# - どの根も、作業ツリーの `.claude/hooks` を根の `.claude/hooks` へ写し、次のものだけを変える
#   - 本物の根: 変えない(I・S・QU・FN・TM・B1・BF・FX・FH・RP と、S4・S5・U・UL・QU・FN・TM・B1・BF・FX・FH・RP・PL・QFN・QFX・QB1 の
#     発火ログを書く `record-firings.sh`)
#   - 部品を消した根: P の行ごとに 1 つ作り、その行の部品を消す(写しに無ければ何もしない)
#   - 偽の根: `lib/inherited-shell-settings.sh` を、何もせずに 0 を返す `reset_inherited_shell_settings` だけを定義する偽の lib にする
#     (QI・QS・QFN・QFX・QB1)
#   - lib の無い根: `lib/inherited-shell-settings.sh` を根の外へ移す(UL)
#   - 起こせない根: `lib/inherited-shell-settings.sh` を、既定を尋ねる bash を起こせない写し(`cases-fixtures.sh` の
#     `place_unstartable_empty_env_bash_copy`)にする(U)。作業ツリーに lib が無ければ置けない
#   - 頭の根: 戻す 6 本を頭の写しにする(C)。頭の写しは、フックの 1 行目から、`reset_inherited_shell_settings || ` を行頭か
#     ` && ` の後ろに持つ最初の行(読んで戻す行)までと、その後ろに続く空行・`#` の行(字下げしたものも)・字下げしない `set` の行に、子の bash
#     (`"$BASH" -c`)の `set +o` を `<第 1 引数>/child-set` へ書く行を足したもの。読んで戻す行が無いフックは置けない
# - QP・QF・QT・QB・QX の素のスクリプト(戻す処理を持たない)は、根と別に、一時ディレクトリの下の素の置き場の直下に置く
# - B1・QB・QB1 と BF が受け継がせる `BASH_ENV` は、一時ディレクトリの下に置く。B1・QB・QB1 のものは、`$0` が `.sh` で終わらない
#   bash でだけ `exit 0` する。BF のものは、export しない関数 `cat`(何もせずに 0 を返す)を定義する
# - ケースごとに、空の TMPDIR と `CLAUDE_PROJECT_DIR` を持つディレクトリを作る。pre-push-check のケースの `CLAUDE_PROJECT_DIR` は
#   git リポジトリで、偽の `harness/githooks/pre-push` を持つ。偽の検査は、ケースの TMPDIR に `check-called` を置き、ケースが決めた
#   終了コードで終わる
# - フックは、根をカレントにして、入力を書いたファイルを標準入力にし、`env -i` で環境を空にしてから `PATH`・`HOME`(ケースの
#   ディレクトリ)・`TMPDIR`・`CLAUDE_PROJECT_DIR`・`GIT_CONFIG_GLOBAL=/dev/null`・`GIT_CONFIG_NOSYSTEM=1` とケースの変数を足し、
#   `"$BASH" <根>/.claude/hooks/<フック>` で走らせる(RP1・RP2 だけは、カレントと呼ぶ綴りをケースの行のとおりに変える)。フックの
#   標準エラーは捨てる。判定は `cases-report.sh` の `verdict_by_permission_of`
# - 既定の `set -o` は、環境を空にして起こした bash の `set +o`。`SHELLOPTS` に並べる並びは `cases-fixtures.sh` の
#   `raised_set_options_of`(以下「並べたもの」)
#
# ケース
# - I1: `SHELLOPTS=errexit` で、track-verification-agent-activity.sh に session_id の無い PostToolUse を流すと 0 で終わる
# - I2: `SHELLOPTS=errexit` で、track-verification-agent-activity.sh に JSON でない入力を流すと 0 で終わる
# - S1: 並べたもので、前面の test-reviewer の PreToolUse を track に流した後の `git add src` は
#   block-git-during-verification-agent.sh が拒み、PostToolUse を流した後は通す(答えは 2 つの判定を空白で並べたもの)
# - S2: 並べたもので、`run_in_background: true` の implementer の PreToolUse を track が拒む
# - S3: 並べたもので、record-firings.sh に SessionStart と implementation-flow の Skill の PostToolUse を流すと、TMPDIR のファイルに
#   見出しと発火の行を書く(答えは、TMPDIR のファイルの行の 2 列目と 3 列目を `:` でつないで空白で並べたもの。無ければ `無し`)
# - S4・S5: 本物の根の record-firings.sh に受け継がずに implementation-flow の発火を書かせた後、並べたもので
#   block-parent-session-edit.sh に流す親の Edit(S4)と、content が 128 KiB を超える親の Write(S5)を拒む
# - S6: 並べたもので、pre-push-check.sh に `git push` を流すと、落ちる偽の検査を走らせて 2 で終わる
#   (答えは `終了コード <n>・検査 <呼んだ / 呼ばない>`)
# - S7: 並べたもので、post-merge-review.sh に `gh pr merge 42` を流すと、0 で終わって PR #42 の振り返りを促す
#   (答えは `終了コード <n>・促し <additionalContext の「のマージを検知」より前 / 無し>`)
# - S8: 並べたもので、prompt が 128 KiB を超える前面の test-reviewer の PreToolUse を track に流した後の `git add src` は、
#   block-git-during-verification-agent.sh が拒む(答えは `git add src` の判定)
# - S9: 受け継がずに前面の test-reviewer の PreToolUse を track に流した後、並べたもので、`git add` に続けて 128 KiB を超える字を
#   並べたコマンドを block-git-during-verification-agent.sh に流すと拒む
# - P:<フック>:<部品>: `POSIXLY_CORRECT=1` で、部品を消した根のフックにふだんの入力(`ordinary_input_of`)を流すと 0 で終わる
#   (pre-push-check の偽の検査は 0 で終わる)
# - QI・QS: 対照。偽の根で I1・S1 と同じものを流すと 1・`broken broken`
# - QP: 対照。素の置き場のスクリプトを `POSIXLY_CORRECT=1` で走らせると、無いファイルを `.` で読む行で終わり、その前の文の `前` だけを
#   出す(P の対照)
# - C:<フック>: 頭の根で、並べたものを付けて頭の写しを走らせると、戻して自分の `set` を立てた後に起こした子の bash の `set +o` は
#   既定と同じ(期待は `無し`。違えば `cases-fixtures.sh` の `differing_answer_of` の形。頭の後まで届かなければ
#   `頭の後まで届かなかった(終了コード <n>)`)
# - U:<フック>: 起こせない根で、ふだんの入力を、拒む・印や発火ログを置く・検査を走らせる状態(実行中の印・implementation-flow の
#   発火ログ・落ちる偽の検査を置いた状態)で流すと、`終了コード 0・標準出力 空・TMPDIR 変えない`(答えの形は
#   `acting_answer_of`)
# - UL:<フック>: lib の無い根で、U と同じものを流すと、U と同じ答え
# - QU:<フック>: 対照。本物の根で U と同じものを流すと、表 `ACTING` のそのフックの答え
# - FN:<フック>: 本物の根で、`FUNCNEST=1` を付けて、pre-push-check.sh・post-merge-review.sh に QU と同じものを流すと、表 `ACTING` の
#   そのフックの答え
# - TM:<フック>: FN の `FUNCNEST=1` を `TMOUT=0.000001` にしても、表 `ACTING` のそのフックの答え
# - B1: 本物の根で、B1 の `BASH_ENV` を付けて pre-push-check.sh に QU と同じものを流すと、検査を走らせて 2 で止める(表 `ACTING`
#   の pre-push-check.sh の答え)
# - BF: 本物の根で、BF の `BASH_ENV` を付けて track-verification-agent-activity.sh に QU と同じものを流すと、印を作る(表 `ACTING`
#   の track の答え)
# - FX:<フック>:<名前>: 本物の根で、何もせずに 0 を返す、その名前の export された関数(`returning_function_entry_of`)を付けて
#   QU と同じものを流すと、表 `ACTING` のそのフックの答え。`FX:pre-push-check.sh:unset・FUNCNEST=1` は関数 `unset` と
#   `FUNCNEST=1` を、`FX:pre-push-check.sh:declare・jq` は関数 `declare` と `jq` を、
#   `FX:track-verification-agent-activity.sh:cat・変数 cat` は関数 `cat` と、同じ名前の変数 `cat=1` を付ける
# - FH:<フック>:<名前>:<値>: 本物の根で、その値(0 か 1)だけを返す、その名前(`cd`・`dirname`・`pwd`・`command`)の export された関数を
#   付けて QU と同じものを流すと、表 `ACTING` のそのフックの答え。`FH:<フック>:素通しする command・FUNCNEST=1` は、
#   pre-push-check.sh・post-merge-review.sh に、引数をそのまま組み込みの `command` へ渡す関数 `command` と `FUNCNEST=1` を付ける
# - RP1・RP2: 本物の根で、implementation-flow の発火ログを書かせた後、1 を返す関数 `cd` を付けて、置き場が相対になる呼び方で
#   block-parent-session-edit.sh に根の下のファイルへの親の Write を流すと拒む。RP1 は根をカレントにして
#   `.claude/hooks/block-parent-session-edit.sh` で呼び、同じ相対パスのディレクトリを持つ `CDPATH` も付ける。RP2 は `.claude/hooks` を
#   カレントにして、`/` を含まない名前で呼ぶ
# - PL: 本物の根を指す symlink を通った置き場から、`SHELLOPTS=physical` で block-parent-session-edit.sh を呼び、symlink の綴りで書いた
#   根の下のファイルへの親の Write を流すと拒む(発火ログは RP と同じ)
# - QF・QT・QB・QX: 対照。素の置き場のスクリプトを、それぞれ FN・TM・B1 の変数と、FX の関数 `cat` と同じものを付けて走らせると、
#   付けたものが効く(答えは標準出力の行を空白で並べたもの)。QF は入れ子の関数の呼び出しの後の文が届かず `終わり`、QT は 1 秒
#   待ってから書くプロセス置換の `read` が時間切れになって `時間切れ`、QB は子の bash が出力せず `親`、QX は `cat` が出力せず `前`
# - QV: 対照。`returning_function_entry_of` の綴りの関数を受け継いだ素の bash で、その関数を呼んだ終了コードは、値を省けば 0、
#   3 を渡せば 3(答えは 2 つの終了コードを空白で並べたもの)
# - QFN・QFX・QB1: 対照。偽の根で、pre-push-check.sh に QU と同じものを、それぞれ `FUNCNEST=1`・FX の関数 `jq`・B1 の `BASH_ENV` を
#   付けて流すと、付けたものが効いて検査を走らせず、`終了コード 0・標準出力 空・TMPDIR 変えない`
# - G0・G1: 字句。下の「字句で照らすもの」
# - KL1〜KL21: 字句の対照。一時ディレクトリの根の `.claude/hooks` に偽のフックを置く。KL21 は拾い方(`*-test.sh` と `lib/` の下を
#   拾わない)を、ほかは G1 の答え(KL1・KL2 は形のそろったフックの 2 つの終わり方、残りは欠けた形ごと)を見る。6 行のどの行にも、
#   その行を照らさなければ G1 の答えが変わる偽のフックが 1 つ以上ある。2・3 行目を入れ替えたもの(KL12)と、2・3 行目の間(KL13)・
#   4・5 行目の間(KL14)・5・6 行目の間(KL18)に別の行を挟んだものもある
# - W1: パイプの容量を超えるフックの並び(どれも無いフック)を、here-string の一時ファイルを書けなくして(`cases-fixtures.sh` の
#   `with_unwritable_here_string`)渡すと、G1 の答えは `照らせない` になる
# - W2: 空の並びを渡すと、G1 の答えは `照らせない` になる
#
# 字句で照らすもの
# - 拾うフック: 根の `.claude/hooks` の直下の `*.sh`(`*-test.sh` を除く)
# - G0: 本物の根から 1 本以上拾う
# - G1: 拾ったフックは、すべて次の 6 行で始まる(期待は `欠け無し`。そうでなければ `<パス>(<欠けた形>)` を空白区切りで並べる)。空行と
#   `#` で始まる行(字下げしたものも)は読み飛ばし、残りの行の最初の 6 行を、次のものと字のまま比べる(行の後ろの空白も違いに数える)
#   - 1 行目(置き場の行): `<名前>` の後ろに `expansion_only_place` を続けた行。`<名前>` は変数の名前なら何でもよい
#   - 2〜4 行目(関数 `command` を消す行): `command_unset_lines` の 3 行
#   - 5 行目(読んで戻す行): `command . "$<1 行目の名前>`・`restore_line_middle`・終わり方をつないだ行。終わり方は `exit 0` か `:` で、
#     そのフックに合うほうかは照らさない(U・UL と、上の 6 本のほかのフックを見るテスト・判定表が落ちる)
#   - 6 行目(自分の set の行): `set -uo pipefail`
#   欠けた形は、ファイルが無い・最初の行が置き場の行でない・関数 command を消す行が置き場の行の直後に無い・読んで戻す行が直後に
#   無い・set -uo pipefail が読んで戻す行の直後に無い、の最初に当たったもの
#
# 使い方: bash .claude/hooks/lib/hook-inherited-shell-settings-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。jq が要る。既定の `set -o` を読めない・`SHELLOPTS` に並べるものが
# 1 つも無ければ、ケースを走らせずに NG の行を出して exit 1。写しを置けなければ exit 1。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd -P && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT
cases_root="$(CDPATH= cd -- "$work" && pwd -P)" || exit 1

hooks_path=.claude/hooks
shell_settings_lib=.claude/hooks/lib/inherited-shell-settings.sh

record_hook=record-firings.sh
block_git_hook=block-git-during-verification-agent.sh
parent_edit_hook=block-parent-session-edit.sh
track_hook=track-verification-agent-activity.sh
push_hook=pre-push-check.sh
merge_hook=post-merge-review.sh

# 戻す 6 本。
restoring_hooks=("$record_hook" "$block_git_hook" "$parent_edit_hook" "$track_hook" "$push_hook" "$merge_hook")

# 外部コマンドを起こさない置き場の行の、名前より後ろ。
expansion_only_place='="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."'

# 外部コマンドを起こさない置き場の行の次に並ぶ、関数 command を消す行。
command_unset_lines="$(cat <<'command_unset_lines'
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command_unset_lines
)"

# 読んで戻す行の、置き場の名前と終わり方の間。
restore_line_middle='/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || '

# U・UL の期待。
unrestorable_expected='終了コード 0・標準出力 空・TMPDIR 変えない'

# S5・S8・S9 の大きな入力の字数(128 KiB を超える)。
oversized_length=140000

# TM・QT が受け継がせる `TMOUT`。
tiny_timeout=0.000001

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


# 写しとケースのディレクトリ

# 作業ツリーの `.claude/hooks` を、根の `.claude/hooks` へ写す。
#
# $1 根
place_hooks_copy() {
  mkdir -p "$1/.claude" || return 1
  cp -R -- "$repo_root/$hooks_path" "$1/$hooks_path"
}

# ケースのディレクトリを、空の TMPDIR(`tmp`)を持たせて作り、そのパスを出す。
#
# $1 ケースのディレクトリの名前
new_case_dir() {
  local case_dir="$cases_root/cases/$1"
  mkdir -p "$case_dir/tmp" || return 1
  printf '%s\n' "$case_dir"
}

# ケースの `CLAUDE_PROJECT_DIR` に git リポジトリを作り、偽の `harness/githooks/pre-push` を置く(偽の検査はこの判定表の冒頭)。
#
# $1 ケースのディレクトリ
# $2 偽の検査の終了コード
place_check_project() {
  git init -q "$1/project" || return 1
  place_program "$1/project/harness/githooks/pre-push" <<CHECK
: >$(printf '%q' "$1/tmp/check-called")
exit $2
CHECK
}

# 頭の写し(この判定表の冒頭)を、根の下の元と同じ根からのパスへ置く。
#
# $1 フックのファイル名
# $2 置く根
#
# 戻り値: 読んで戻す行が無い・置けなければ 1
place_head_copy() {
  {
    awk '
      restored {
        copied = ($0 ~ /^[[:space:]]*(#|$)/ || $0 ~ /^set[[:space:]]/)
        if (copied) { print; next }
        exit
      }
      { print }
      $0 ~ /(^| && )reset_inherited_shell_settings \|\| / { restored = 1 }
      END { exit restored ? 0 : 1 }
    ' "$repo_root/$hooks_path/$1" || return 1
    cat <<'OBSERVING'
"$BASH" -c 'set +o' >"$1/child-set"
OBSERVING
  } >"$2/$hooks_path/$1"
}


# フックを走らせる

# 渡したディレクトリをカレントにして、環境を空にしてからケースの環境を足し(この判定表の冒頭)、渡したコマンドを走らせる。標準エラーは捨てる。
#
# $1   カレントにするディレクトリ
# $2   ケースのディレクトリ
# $3.. `env` に渡す、環境に足す `<名前>=<値>`(無くてもよい)と、その後ろに走らせるコマンドと引数
run_in_case() {
  local root="$1" case_dir="$2"
  shift 2
  (
    cd -- "$root" || exit 1
    exec env -i PATH="$PATH" HOME="$case_dir" TMPDIR="$case_dir/tmp" CLAUDE_PROJECT_DIR="$case_dir/project" \
      GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 "$@" 2>/dev/null
  )
}

# 入力をケースのディレクトリの `input` に書き、それを標準入力にして、根のフックを `run_in_case` で走らせる。
#
# $1   根
# $2   フックのファイル名
# $3   ケースのディレクトリ
# $4   入力
# $5.. 環境に足す `<名前>=<値>`(無くてもよい)
call_hook() {
  local root="$1" hook="$2" case_dir="$3"
  printf '%s' "$4" >"$case_dir/input" || return 1
  shift 4
  run_in_case "$root" "$case_dir" "$@" "$BASH" "$root/$hooks_path/$hook" <"$case_dir/input"
}

# `call_hook` で走らせたフックの終了コードを `終了コード <n>` で出す。
#
# $@ `call_hook` の引数
exit_status_answer_of() {
  call_hook "$@" >/dev/null
  echo "終了コード $?"
}

# `call_hook` で走らせた PreToolUse フックの判定(deny / pass / broken)を出す(`verdict_by_permission_of`)。
#
# $@ `call_hook` の引数
hook_verdict_of() {
  verdict_by_permission_of call_hook "$@"
}


# 入力

# Task/Agent の呼び出しの入力を出す。
#
# $1 セッション
# $2 `PreToolUse` / `PostToolUse`
# $3 サブエージェントの種類
# $4 tool_input の prompt の後ろに足すフィールド(`,` で始まる JSON。省くと何も足さない)
# $5 prompt(省くと `x`)
agent_call_input() {
  printf '{"session_id":"%s","hook_event_name":"%s","tool_name":"Agent","tool_input":{"subagent_type":"%s","prompt":"%s"%s}}' \
    "$1" "$2" "$3" "${5:-x}" "${4:-}"
}

# Bash の呼び出しの入力を出す。
#
# $1 セッション
# $2 `PreToolUse` / `PostToolUse`
# $3 コマンド
bash_call_input() {
  printf '{"session_id":"%s","hook_event_name":"%s","tool_name":"Bash","tool_input":{"command":"%s"}}' "$1" "$2" "$3"
}

# 文字列を JSON の文字列の中身へ逃がして出す。逃がすのは `\` と `"` だけで、制御文字は逃がさない(制御文字まで逃がす同じ名前の関数は
# `block-git-during-verification-agent.sh` が持つ)。根のパスが受け継いだ TMPDIR の `\`・`"` を含んでも、入力が JSON として正しい
# 綴りになるように使う。
#
# $1 逃がす文字列
# 出力: 逃がした文字列(前後の `"` は付けない)
json_string_body_of() {
  local body="${1//\\/\\\\}"
  printf '%s' "${body//\"/\\\"}"
}

# 親の Write の PreToolUse の入力を出す。
#
# $1 セッション
# $2 file_path(`json_string_body_of` で逃がして入れる)
# $3 content
parent_write_input() {
  printf '{"session_id":"%s","hook_event_name":"PreToolUse","tool_name":"Write","tool_input":{"file_path":"%s","content":"%s"}}' \
    "$1" "$(json_string_body_of "$2")" "$3"
}

# SessionStart の入力を出す。
#
# $1 セッション
session_start_input() {
  printf '{"session_id":"%s","hook_event_name":"SessionStart"}' "$1"
}

# Skill の PostToolUse の入力を出す。
#
# $1 セッション
# $2 スキル
skill_call_input() {
  printf '{"session_id":"%s","hook_event_name":"PostToolUse","tool_name":"Skill","tool_input":{"skill":"%s"}}' "$1" "$2"
}

# 戻す 6 本のふだんの入力を出す。record-firings は SessionStart、block-git は `git add src`、block-parent は根の下のファイルへの
# 親の Write、track は前面の implementer の PreToolUse、pre-push-check は `git push`、post-merge-review は `gh pr merge 42`。
#
# $1 フックのファイル名
# $2 根
# $3 セッション
#
# 戻り値: 6 本のほかのフックなら何も出さずに 1
ordinary_input_of() {
  case "$1" in
    "$record_hook") session_start_input "$3" ;;
    "$block_git_hook") bash_call_input "$3" PreToolUse 'git add src' ;;
    "$parent_edit_hook") parent_write_input "$3" "$2/src/probe.ts" x ;;
    "$track_hook") agent_call_input "$3" PreToolUse implementer ;;
    "$push_hook") bash_call_input "$3" PreToolUse 'git push' ;;
    "$merge_hook") bash_call_input "$3" PostToolUse 'gh pr merge 42' ;;
    *) return 1 ;;
  esac
}

# 本物の根の record-firings.sh に、受け継がずに SessionStart と implementation-flow の Skill の PostToolUse を流し、ケースの TMPDIR に
# implementation-flow の中の発火ログを書かせる。
#
# $1 ケースのディレクトリ
# $2 セッション
write_flow_log() {
  call_hook "$real_root" "$record_hook" "$1" "$(session_start_input "$2")" >/dev/null
  call_hook "$real_root" "$record_hook" "$1" "$(skill_call_input "$2" implementation-flow)" >/dev/null
}


# 答え

# S1・QS の答え。前面の test-reviewer の PreToolUse を track に流してから `git add src` の判定を取り、PostToolUse を流してから
# もう一度取り、2 つを空白で並べて出す。
#
# $1   根
# $2   ケースのディレクトリ
# $3.. 環境に足す `<名前>=<値>`
marker_sequence_answer_of() {
  local root="$1" case_dir="$2" while_running after_finished
  shift 2
  call_hook "$root" "$track_hook" "$case_dir" "$(agent_call_input s1 PreToolUse test-reviewer)" "$@" >/dev/null
  while_running="$(hook_verdict_of "$root" "$block_git_hook" "$case_dir" "$(bash_call_input s1 PreToolUse 'git add src')" "$@")"
  call_hook "$root" "$track_hook" "$case_dir" "$(agent_call_input s1 PostToolUse test-reviewer)" "$@" >/dev/null
  after_finished="$(hook_verdict_of "$root" "$block_git_hook" "$case_dir" "$(bash_call_input s1 PreToolUse 'git add src')" "$@")"
  echo "$while_running $after_finished"
}

# ケースの TMPDIR のファイルの行の 2 列目と 3 列目(タブ区切り)を `:` でつなぎ、空白で並べて出す。行が無ければ `無し`。
#
# $1 ケースのディレクトリ
tmp_rows_answer_of() {
  local rows
  rows="$(find "$1/tmp" -type f -exec cat {} + | awk -F '\t' '{ print $2 ":" $3 }' | paste -sd ' ' -)"
  echo "${rows:-無し}"
}

# S6 の答え `終了コード <n>・検査 <呼んだ / 呼ばない>`。
#
# $@ `call_hook` の引数
check_run_answer_of() {
  local status called=呼ばない
  call_hook "$@" >/dev/null
  status=$?
  [ -e "$3/tmp/check-called" ] && called=呼んだ
  echo "終了コード $status・検査 $called"
}

# S7 の答え `終了コード <n>・促し <additionalContext の「のマージを検知」より前 / 無し>`。
#
# $@ `call_hook` の引数
merge_prompt_answer_of() {
  local output status context prompt=無し
  output="$(call_hook "$@")"
  status=$?
  context="$(printf '%s\n' "$output" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null | head -n 1)"
  [ -n "$context" ] && prompt="${context%% のマージを検知*}"
  echo "終了コード $status・促し $prompt"
}

# 標準出力の種類を出す。空白だけか空なら `空`、`hookSpecificOutput.permissionDecision` が `deny` の JSON なら `deny`、ほかは `ほか`。
#
# $1 標準出力
stdout_kind_of() {
  if [ -z "${1//[[:space:]]/}" ]; then
    echo 空
    return 0
  fi
  if printf '%s\n' "$1" | jq -e '.hookSpecificOutput.permissionDecision == "deny"' >/dev/null 2>&1; then
    echo deny
    return 0
  fi
  echo ほか
}

# U・UL・QU・FN・TM・B1・BF・FX・FH・QFN・QFX・QB1 の答え。ケースのディレクトリに、拒む・印や発火ログを置く・検査を走らせる状態(セッション u の
# 実行中の印・implementation-flow の発火ログ・1 で終わる偽の検査)を受け継がずに置いてから、根のフックにふだんの入力を流し、
# `終了コード <n>・標準出力 <空 / deny / ほか>・TMPDIR <変えない / 変えた>` を出す。フックを走らせる前か後の TMPDIR の中身を
# 読めなければ、比べずに `TMPDIR の中身を読めなかった` を出す。
#
# $1   根
# $2   フックのファイル名
# $3   ケースのディレクトリ
# $4.. 入力を流すときに環境に足す `<名前>=<値>`(無くてもよい)
acting_answer_of() {
  local root="$1" hook="$2" case_dir="$3" output status before after tmp_answer=変えない
  shift 3
  mkdir -p "$case_dir/tmp/tightrope-verification-agents-u" || return 1
  : >"$case_dir/tmp/tightrope-verification-agents-u/active.implementer.aaaaaa" || return 1
  write_flow_log "$case_dir" u
  place_check_project "$case_dir" 1 || return 1
  before="$(tree_snapshot_of "$case_dir/tmp")" || {
    echo "TMPDIR の中身を読めなかった"
    return 0
  }
  output="$(call_hook "$root" "$hook" "$case_dir" "$(ordinary_input_of "$hook" "$root" u)" "$@")"
  status=$?
  after="$(tree_snapshot_of "$case_dir/tmp")" || {
    echo "TMPDIR の中身を読めなかった"
    return 0
  }
  [ "$before" = "$after" ] || tmp_answer=変えた
  echo "終了コード $status・標準出力 $(stdout_kind_of "$output")・TMPDIR $tmp_answer"
}

# 表 ACTING のそのフックの答えを出す。表に無ければ何も出さずに 1 を返す。
#
# $1 フックのファイル名
acting_expected_of() {
  row_rest_of "$1" <<<"$acting_answers"
}

# QP・QF・QT・QB・QX の答え。素の置き場のスクリプトを、標準入力を空にして `run_in_case` で走らせ、標準出力の行を空白で並べて出す。
# 何も出さなければ `無し`。
#
# $1   素の置き場
# $2   スクリプトのファイル名(素の置き場の直下)
# $3   ケースのディレクトリ
# $4.. 環境に足す `<名前>=<値>`
bare_script_answer_of() {
  local root="$1" script="$2" case_dir="$3" output
  shift 3
  output="$(run_in_case "$root" "$case_dir" "$@" "$BASH" "$root/$script" </dev/null | paste -sd ' ' -)"
  echo "${output:-無し}"
}

# C の答え。頭の根で、並べたものを付けて頭の写しを走らせ、子の bash の `set +o` の、既定と違うオプションを `differing_answer_of`
# の形で出す。子の `set +o` が無ければ `頭の後まで届かなかった(終了コード <n>)`。
#
# $1 根
# $2 フックのファイル名
# $3 ケースのディレクトリ
child_set_answer_of() {
  local status
  run_in_case "$1" "$3" SHELLOPTS="$raised_set_options" "$BASH" "$1/$hooks_path/$2" "$3" </dev/null >/dev/null
  status=$?
  if [ ! -f "$3/child-set" ]; then
    echo "頭の後まで届かなかった(終了コード $status)"
    return 0
  fi
  differing_answer_of "$(differing_options_of "$default_set_options" "$(cat "$3/child-set")")"
}


# 字句

# 根の `.claude/hooks` の直下の `*.sh`(`*-test.sh` を除く)を、根からのパスで並べ替えて 1 行 1 つ出す。
#
# $1 根
hooks_of() {
  local path
  for path in "$1/$hooks_path"/*.sh; do
    [ -f "$path" ] || continue
    case "$path" in
      *-test.sh) continue ;;
    esac
    printf '%s\n' "${path#"$1"/}"
  done | LC_ALL=C sort
}

# フックの頭の 6 行(この判定表の冒頭の G1)の、最初に当たった欠けた形を出す。欠けが無ければ何も出さない。
#
# $1 フックのパス
restoration_gap_of() {
  if [ ! -f "$1" ]; then
    echo ファイルが無い
    return 0
  fi
  EXPANSION_ONLY_PLACE="$expansion_only_place" COMMAND_UNSET_LINES="$command_unset_lines" RESTORE_LINE_MIDDLE="$restore_line_middle" awk '
    BEGIN {
      split(ENVIRON["COMMAND_UNSET_LINES"], unset_lines, "\n")
      gaps[1] = "最初の行が置き場の行でない"
      gaps[2] = gaps[3] = gaps[4] = "関数 command を消す行が置き場の行の直後に無い"
      gaps[5] = "読んで戻す行が直後に無い"
      gaps[6] = "set -uo pipefail が読んで戻す行の直後に無い"
      line = 1
    }
    /^[[:space:]]*(#|$)/ { next }
    line == 1 {
      place_name = $0
      sub(/=.*/, "", place_name)
      restore_line_before_ending = "command . \"$" place_name ENVIRON["RESTORE_LINE_MIDDLE"]
      matched = (place_name ~ /^[A-Za-z_][A-Za-z0-9_]*$/ && $0 == place_name ENVIRON["EXPANSION_ONLY_PLACE"])
    }
    { is_command_unset_line = (line >= 2 && line <= 4) }
    is_command_unset_line { matched = ($0 == unset_lines[line - 1]) }
    line == 5 { matched = ($0 == restore_line_before_ending "exit 0" || $0 == restore_line_before_ending ":") }
    line == 6 { matched = ($0 == "set -uo pipefail") }
    !matched { exit }
    { line++ }
    line > 6 { exit }
    END { if (line <= 6) print gaps[line] }
  ' "$1"
}

# 根の下のフックごとに頭の 6 行の形を照らし、欠けを `<パス>(<欠けた形>)` で 1 行 1 つ出す。
# フックを 1 つも読めなければ `照らせない` を出す。
#
# $1 根
# $2 フック(根からのパス。1 行 1 つ)
restoration_gaps_of() {
  local hook gap
  local scanned=0
  while IFS= read -r hook; do
    [ -n "$hook" ] || continue
    scanned=$((scanned + 1))
    gap="$(restoration_gap_of "$1/$hook")" || gap='照らせない'
    [ -z "$gap" ] || printf '%s(%s)\n' "$hook" "$gap"
  done <<<"$2"
  [ "$scanned" -gt 0 ] || echo 照らせない
}

# 偽のフックの表の行ごとに、根の `.claude/hooks` の下のそのフックの欠けた形を照らして `report` する(KL)。
#
# $1 根
# $2 表(1 行 `<ケース>|<フックのファイル名>|<期待>|<文>`)
report_gap_cases() {
  local root="$1" label hook expected sentence gap
  while IFS='|' read -r label hook expected sentence; do
    [ -n "$sentence" ] || continue
    gap="$(restoration_gap_of "$root/$hooks_path/$hook")" || gap='照らせない'
    report "$expected" "${gap:-欠け無し}" "$label 対照: $sentence"
  done <<<"$2"
}

# 欠けの並びを、空なら `欠け無し`、そうでなければ空白区切りで 1 行にして出す。
#
# $1 欠け(1 行 1 つ)
gap_decision_of() {
  if [ -z "$1" ]; then
    echo 欠け無し
    return 0
  fi
  printf '%s\n' "$1" | paste -sd ' ' -
}


# 根を置く

real_root="$cases_root/real"
fake_root="$cases_root/fake"
unstartable_root="$cases_root/unstartable"
head_root="$cases_root/head"
lib_less_root="$cases_root/lib-less"
for root in "$real_root" "$fake_root" "$unstartable_root" "$lib_less_root" "$head_root"; do
  place_hooks_copy "$root" || exit 1
done
printf '%s\n' 'reset_inherited_shell_settings() { return 0; }' >"$fake_root/$shell_settings_lib" || exit 1
mv -- "$lib_less_root/$shell_settings_lib" "$cases_root/moved-lib" || exit 1
unstartable_placed=yes
place_unstartable_empty_env_bash_copy "$repo_root/$shell_settings_lib" "$unstartable_root/$shell_settings_lib" 2>/dev/null ||
  unstartable_placed=no

child_exit_bash_env="$cases_root/bash-env/child-exit"
own_cat_bash_env="$cases_root/bash-env/own-cat"
place_file_under "$cases_root" bash-env/child-exit <<'BASH_ENV' || exit 1
case "$0" in
  *.sh) ;;
  *) exit 0 ;;
esac
BASH_ENV
place_file_under "$cases_root" bash-env/own-cat <<'BASH_ENV' || exit 1
cat() { return 0; }
BASH_ENV

bare_root="$cases_root/bare"
place_program "$bare_root/nested-function.sh" <<'SH' || exit 1
inner() { :; }
outer() {
  inner
  echo 入れ子の後
}
outer
echo 終わり
SH
place_program "$bare_root/slow-read.sh" <<'SH' || exit 1
if read -r line < <(sleep 1; echo x); then
  echo 読めた
else
  echo 時間切れ
fi
SH
place_program "$bare_root/child-bash.sh" <<'SH' || exit 1
"$BASH" -c 'echo 子'
echo 親
SH
place_program "$bare_root/absent-part.sh" <<'SH' || exit 1
echo 前
. ./absent.sh
echo 後
SH
place_program "$bare_root/piped-cat.sh" <<'SH' || exit 1
echo 前
echo 後 | cat
SH


# 受け継いだ errexit

case_dir="$(new_case_dir i1)" || exit 1
report '終了コード 0' \
  "$(exit_status_answer_of "$real_root" "$track_hook" "$case_dir" \
    '{"hook_event_name":"PostToolUse","tool_name":"Agent","tool_input":{"subagent_type":"implementer","prompt":"x"}}' SHELLOPTS=errexit)" \
  "I1 errexit を受け継いでも、session_id の無い PostToolUse を流した $track_hook は 0 で終わる"

case_dir="$(new_case_dir i2)" || exit 1
report '終了コード 0' "$(exit_status_answer_of "$real_root" "$track_hook" "$case_dir" 'not json' SHELLOPTS=errexit)" \
  "I2 errexit を受け継いでも、JSON でない入力を流した $track_hook は 0 で終わる"


# 並べたものを受け継いだときの振る舞い

case_dir="$(new_case_dir s1)" || exit 1
report 'deny pass' "$(marker_sequence_answer_of "$real_root" "$case_dir" SHELLOPTS="$raised_set_options")" \
  'S1 受け継いだ set -o の下でも、前面の test-reviewer の実行中は git add が拒否され、終わると通る'

case_dir="$(new_case_dir s2)" || exit 1
report deny "$(hook_verdict_of "$real_root" "$track_hook" "$case_dir" \
  "$(agent_call_input s2 PreToolUse implementer ',"run_in_background":true')" SHELLOPTS="$raised_set_options")" \
  'S2 受け継いだ set -o の下でも、背景起動の implementer は拒否される'

case_dir="$(new_case_dir s3)" || exit 1
call_hook "$real_root" "$record_hook" "$case_dir" "$(session_start_input s3)" SHELLOPTS="$raised_set_options" >/dev/null
call_hook "$real_root" "$record_hook" "$case_dir" "$(skill_call_input s3 implementation-flow)" SHELLOPTS="$raised_set_options" >/dev/null
report 'session:s3 skill:implementation-flow' "$(tmp_rows_answer_of "$case_dir")" \
  'S3 受け継いだ set -o の下でも、record-firings は SessionStart の見出しと implementation-flow の起動を書く'

case_dir="$(new_case_dir s4)" || exit 1
write_flow_log "$case_dir" s4
report deny "$(hook_verdict_of "$real_root" "$parent_edit_hook" "$case_dir" \
  "{\"session_id\":\"s4\",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$(json_string_body_of "$real_root/src/probe.ts")\",\"old_string\":\"a\",\"new_string\":\"b\"}}" \
  SHELLOPTS="$raised_set_options")" \
  'S4 受け継いだ set -o の下でも、flow の中の親の Edit は拒否される'

case_dir="$(new_case_dir s5)" || exit 1
write_flow_log "$case_dir" s5
oversized_text="$(printf "%${oversized_length}s" '' | tr ' ' x)"
report deny "$(hook_verdict_of "$real_root" "$parent_edit_hook" "$case_dir" \
  "$(parent_write_input s5 "$real_root/src/probe.ts" "$oversized_text")" SHELLOPTS="$raised_set_options")" \
  'S5 受け継いだ set -o の下でも、128 KiB を超える content の親の Write は拒否される'

case_dir="$(new_case_dir s6)" || exit 1
place_check_project "$case_dir" 1 || exit 1
report '終了コード 2・検査 呼んだ' "$(check_run_answer_of "$real_root" "$push_hook" "$case_dir" \
  "$(bash_call_input s6 PreToolUse 'git push')" SHELLOPTS="$raised_set_options")" \
  'S6 受け継いだ set -o の下でも、pre-push-check は git push で検査を走らせ、落ちたら 2 で止める'

case_dir="$(new_case_dir s7)" || exit 1
report '終了コード 0・促し PR #42' "$(merge_prompt_answer_of "$real_root" "$merge_hook" "$case_dir" \
  "$(bash_call_input s7 PostToolUse 'gh pr merge 42')" SHELLOPTS="$raised_set_options")" \
  'S7 受け継いだ set -o の下でも、post-merge-review は gh pr merge 42 の後に振り返りを促す'

case_dir="$(new_case_dir s8)" || exit 1
call_hook "$real_root" "$track_hook" "$case_dir" "$(agent_call_input s8 PreToolUse test-reviewer '' "$oversized_text")" \
  SHELLOPTS="$raised_set_options" >/dev/null
report deny "$(hook_verdict_of "$real_root" "$block_git_hook" "$case_dir" "$(bash_call_input s8 PreToolUse 'git add src')" \
  SHELLOPTS="$raised_set_options")" \
  'S8 受け継いだ set -o の下でも、prompt が 128 KiB を超える前面の test-reviewer の実行中は git add が拒否される'

case_dir="$(new_case_dir s9)" || exit 1
call_hook "$real_root" "$track_hook" "$case_dir" "$(agent_call_input s9 PreToolUse test-reviewer)" >/dev/null
report deny "$(hook_verdict_of "$real_root" "$block_git_hook" "$case_dir" \
  "$(bash_call_input s9 PreToolUse "git add $oversized_text")" SHELLOPTS="$raised_set_options")" \
  'S9 受け継いだ set -o の下でも、前面の test-reviewer の実行中は 128 KiB を超える git add のコマンドが拒否される'


# 受け継いだ posix で部品を読めないとき

index=0
cases_before=$cases_reported
while IFS='|' read -r hook part; do
  [ -n "$part" ] || continue
  index=$((index + 1))
  parts_root="$cases_root/parts/$index"
  place_hooks_copy "$parts_root" || exit 1
  rm -f -- "$parts_root/$hooks_path/$part" || exit 1
  case_dir="$(new_case_dir "p$index")" || exit 1
  place_check_project "$case_dir" 0 || exit 1
  report '終了コード 0' \
    "$(exit_status_answer_of "$parts_root" "$hook" "$case_dir" "$(ordinary_input_of "$hook" "$parts_root" p)" POSIXLY_CORRECT=1)" \
    "P:$hook:$part posix を受け継いでも、$part を読めない $hook は 0 で終わる"
done <<'PARTS'
record-firings.sh|lib/hook-input.sh
record-firings.sh|lib/inherited-shell-settings.sh
block-git-during-verification-agent.sh|lib/hook-input.sh
block-git-during-verification-agent.sh|lib/inherited-shell-settings.sh
block-parent-session-edit.sh|lib/hook-input.sh
block-parent-session-edit.sh|lib/inherited-shell-settings.sh
track-verification-agent-activity.sh|lib/hook-input.sh
track-verification-agent-activity.sh|lib/inherited-shell-settings.sh
pre-push-check.sh|lib/git-push-command.sh
pre-push-check.sh|lib/inherited-shell-settings.sh
post-merge-review.sh|lib/gh-pr-merge-command.sh
post-merge-review.sh|lib/inherited-shell-settings.sh
PARTS
report_cases_ran PARTS "$cases_before"


# 対照: 戻す関数が何もしないとき・戻す処理を持たないとき

case_dir="$(new_case_dir qi)" || exit 1
report '終了コード 1' \
  "$(exit_status_answer_of "$fake_root" "$track_hook" "$case_dir" \
    '{"hook_event_name":"PostToolUse","tool_name":"Agent","tool_input":{"subagent_type":"implementer","prompt":"x"}}' SHELLOPTS=errexit)" \
  "QI 何もしない偽の lib では、errexit を受け継いで session_id の無い PostToolUse を流した $track_hook は 1 で終わる(I1 の対照)"

case_dir="$(new_case_dir qs)" || exit 1
report 'broken broken' "$(marker_sequence_answer_of "$fake_root" "$case_dir" SHELLOPTS="$raised_set_options")" \
  'QS 何もしない偽の lib では、受け継いだ set -o の下で git add の判定がどちらも broken になる(S1 の対照)'

case_dir="$(new_case_dir qp)" || exit 1
report 前 "$(bare_script_answer_of "$bare_root" absent-part.sh "$case_dir" POSIXLY_CORRECT=1)" \
  'QP 対照: posix を受け継いだ素のスクリプトでは、読めない部品を `.` で読む行の後の文が届かない(P の対照)'


# 戻した後に起こした子の bash

index=0
cases_before=$cases_reported
for hook in "${restoring_hooks[@]}"; do
  index=$((index + 1))
  answer='読んで戻す行が無い'
  case_dir="$(new_case_dir "c$index")" || exit 1
  place_head_copy "$hook" "$head_root" && answer="$(child_set_answer_of "$head_root" "$hook" "$case_dir")"
  report 無し "$answer" \
    "C:$hook 受け継いだ set -o を戻して自分の set を立てた後に起こした子の bash は、既定と違う set -o を持たない"
done
report_cases_ran 戻す6本 "$cases_before"


# 戻せないとき

# 表 ACTING。戻す 6 本ごとの、受け継がないときの `acting_answer_of` の答え。1 行 `<フックのファイル名>|<答え>`。
acting_answers="$(cat <<'ACTING'
record-firings.sh|終了コード 0・標準出力 空・TMPDIR 変えた
block-git-during-verification-agent.sh|終了コード 0・標準出力 deny・TMPDIR 変えない
block-parent-session-edit.sh|終了コード 0・標準出力 deny・TMPDIR 変えない
track-verification-agent-activity.sh|終了コード 0・標準出力 空・TMPDIR 変えた
pre-push-check.sh|終了コード 2・標準出力 空・TMPDIR 変えた
post-merge-review.sh|終了コード 0・標準出力 ほか・TMPDIR 変えない
ACTING
)"

index=0
cases_before=$cases_reported
while IFS='|' read -r hook acting_expected; do
  [ -n "$acting_expected" ] || continue
  index=$((index + 1))
  answer='bash を起こせない lib の写しを置けない'
  case_dir="$(new_case_dir "u$index")" || exit 1
  [ "$unstartable_placed" = yes ] && answer="$(acting_answer_of "$unstartable_root" "$hook" "$case_dir")"
  report "$unrestorable_expected" "$answer" \
    "U:$hook 既定の set -o を読めない lib では、$hook は拒否も印・ログ・検査もせずに 0 で終わる"
  case_dir="$(new_case_dir "ul$index")" || exit 1
  report "$unrestorable_expected" "$(acting_answer_of "$lib_less_root" "$hook" "$case_dir")" \
    "UL:$hook lib/inherited-shell-settings.sh の無い $hook は拒否も印・ログ・検査もせずに 0 で終わる"
  case_dir="$(new_case_dir "qu$index")" || exit 1
  report "$acting_expected" "$(acting_answer_of "$real_root" "$hook" "$case_dir")" \
    "QU:$hook 本物の lib では、U と同じ入力で $hook が拒否・印・ログ・検査・促しのどれかをする(U の対照)"
done <<<"$acting_answers"
report_cases_ran ACTING "$cases_before"


# 受け継いだ FUNCNEST・TMOUT・BASH_ENV・関数・CDPATH・physical

index=0
for hook in "$push_hook" "$merge_hook"; do
  index=$((index + 1))
  case_dir="$(new_case_dir "f$index")" || exit 1
  report "$(acting_expected_of "$hook")" "$(acting_answer_of "$real_root" "$hook" "$case_dir" FUNCNEST=1)" \
    "FN:$hook FUNCNEST=1 を受け継いでも、$hook は表 ACTING の答えを返す"
  case_dir="$(new_case_dir "t$index")" || exit 1
  report "$(acting_expected_of "$hook")" "$(acting_answer_of "$real_root" "$hook" "$case_dir" TMOUT="$tiny_timeout")" \
    "TM:$hook TMOUT=$tiny_timeout を受け継いでも、$hook は表 ACTING の答えを返す"
done

case_dir="$(new_case_dir b1)" || exit 1
report "$(acting_expected_of "$push_hook")" \
  "$(acting_answer_of "$real_root" "$push_hook" "$case_dir" BASH_ENV="$(bash_env_value_of "$child_exit_bash_env")")" \
  "B1 \$0 が .sh で終わらない bash でだけ exit 0 する BASH_ENV を受け継いでも、$push_hook は検査を走らせて 2 で止める"

case_dir="$(new_case_dir bf)" || exit 1
report "$(acting_expected_of "$track_hook")" \
  "$(acting_answer_of "$real_root" "$track_hook" "$case_dir" BASH_ENV="$(bash_env_value_of "$own_cat_bash_env")")" \
  "BF 自身が読む BASH_ENV が export しない関数 cat を定義しても、$track_hook は印を作る"

index=0
cases_before=$cases_reported
while IFS='|' read -r hook function_name; do
  [ -n "$function_name" ] || continue
  index=$((index + 1))
  case_dir="$(new_case_dir "x$index")" || exit 1
  report "$(acting_expected_of "$hook")" \
    "$(acting_answer_of "$real_root" "$hook" "$case_dir" "$(returning_function_entry_of "$function_name")")" \
    "FX:$hook:$function_name 0 を返す関数 $function_name を受け継いでも、$hook は表 ACTING の答えを返す"
done <<'INHERITED_FUNCTIONS'
record-firings.sh|cat
record-firings.sh|.
record-firings.sh|exec
block-git-during-verification-agent.sh|cat
block-git-during-verification-agent.sh|stat
block-git-during-verification-agent.sh|exec
block-parent-session-edit.sh|cat
block-parent-session-edit.sh|grep
block-parent-session-edit.sh|exec
track-verification-agent-activity.sh|cat
track-verification-agent-activity.sh|mktemp
track-verification-agent-activity.sh|exec
pre-push-check.sh|jq
pre-push-check.sh|bash
pre-push-check.sh|exec
post-merge-review.sh|jq
post-merge-review.sh|source
post-merge-review.sh|exec
INHERITED_FUNCTIONS
report_cases_ran INHERITED_FUNCTIONS "$cases_before"

index=0
cases_before=$cases_reported
for hook in "${restoring_hooks[@]}"; do
  for function_name in cd dirname pwd command; do
    for value in 0 1; do
      index=$((index + 1))
      case_dir="$(new_case_dir "h$index")" || exit 1
      report "$(acting_expected_of "$hook")" \
        "$(acting_answer_of "$real_root" "$hook" "$case_dir" "$(returning_function_entry_of "$function_name" "$value")")" \
        "FH:$hook:$function_name:$value $value を返す関数 $function_name を受け継いでも、$hook は表 ACTING の答えを返す"
    done
  done
done
report_cases_ran 決まった値を返す関数 "$cases_before"

index=0
for hook in "$push_hook" "$merge_hook"; do
  index=$((index + 1))
  case_dir="$(new_case_dir "passing$index")" || exit 1
  report "$(acting_expected_of "$hook")" \
    "$(acting_answer_of "$real_root" "$hook" "$case_dir" "$(passing_command_entry)" FUNCNEST=1)" \
    "FH:$hook:素通しする command・FUNCNEST=1 素通しする関数 command と FUNCNEST=1 を受け継いでも、$hook は表 ACTING の答えを返す"
done

cd_returns_1="$(returning_function_entry_of cd 1)"
case_dir="$(new_case_dir relative)" || exit 1
write_flow_log "$case_dir" r
mkdir -p "$case_dir/cdpath/$hooks_path" || exit 1
ordinary_input_of "$parent_edit_hook" "$real_root" r >"$case_dir/input" || exit 1
report deny "$(verdict_by_permission_of run_in_case "$real_root" "$case_dir" CDPATH="$case_dir/cdpath" "$cd_returns_1" \
  "$BASH" "$hooks_path/$parent_edit_hook" <"$case_dir/input")" \
  "RP1 相対パスで呼ばれ、同じ相対パスのディレクトリを持つ CDPATH と 1 を返す関数 cd を受け継いでも、$parent_edit_hook は親の Write を拒否する"
report deny "$(verdict_by_permission_of run_in_case "$real_root/$hooks_path" "$case_dir" "$cd_returns_1" \
  "$BASH" "$parent_edit_hook" <"$case_dir/input")" \
  "RP2 / を含まない名前で呼ばれ、1 を返す関数 cd を受け継いでも、$parent_edit_hook は親の Write を拒否する"

linked_root="$cases_root/linked"
ln -s "$real_root" "$linked_root" || exit 1
case_dir="$(new_case_dir linked)" || exit 1
write_flow_log "$case_dir" l
report deny "$(hook_verdict_of "$linked_root" "$parent_edit_hook" "$case_dir" \
  "$(ordinary_input_of "$parent_edit_hook" "$linked_root" l)" SHELLOPTS=physical)" \
  "PL physical を受け継ぎ、symlink を通った置き場から呼ばれても、$parent_edit_hook は symlink の綴りの親の Write を拒否する"

case_dir="$(new_case_dir x-unset)" || exit 1
report "$(acting_expected_of "$push_hook")" \
  "$(acting_answer_of "$real_root" "$push_hook" "$case_dir" "$(returning_function_entry_of unset)" FUNCNEST=1)" \
  "FX:$push_hook:unset・FUNCNEST=1 0 を返す関数 unset と FUNCNEST=1 を受け継いでも、$push_hook は表 ACTING の答えを返す"

case_dir="$(new_case_dir x-declare)" || exit 1
report "$(acting_expected_of "$push_hook")" \
  "$(acting_answer_of "$real_root" "$push_hook" "$case_dir" "$(returning_function_entry_of declare)" "$(returning_function_entry_of jq)")" \
  "FX:$push_hook:declare・jq 0 を返す関数 declare と jq を受け継いでも、$push_hook は表 ACTING の答えを返す"

case_dir="$(new_case_dir x-cat-variable)" || exit 1
report "$(acting_expected_of "$track_hook")" \
  "$(acting_answer_of "$real_root" "$track_hook" "$case_dir" "$(returning_function_entry_of cat)" cat=1)" \
  "FX:$track_hook:cat・変数 cat 0 を返す関数 cat と、同じ名前の変数 cat を受け継いでも、$track_hook は表 ACTING の答えを返す"

case_dir="$(new_case_dir qf)" || exit 1
report 終わり "$(bare_script_answer_of "$bare_root" nested-function.sh "$case_dir" FUNCNEST=1)" \
  'QF 対照: FUNCNEST=1 を受け継いだ素のスクリプトでは、入れ子の関数の呼び出しの後の文が届かない'

case_dir="$(new_case_dir qt)" || exit 1
report 時間切れ "$(bare_script_answer_of "$bare_root" slow-read.sh "$case_dir" TMOUT="$tiny_timeout")" \
  "QT 対照: TMOUT=$tiny_timeout を受け継いだ素のスクリプトでは、1 秒待ってから書くプロセス置換の read が時間切れになる"

case_dir="$(new_case_dir qb)" || exit 1
report 親 "$(bare_script_answer_of "$bare_root" child-bash.sh "$case_dir" BASH_ENV="$(bash_env_value_of "$child_exit_bash_env")")" \
  'QB 対照: B1 の BASH_ENV を受け継いだ素のスクリプトでは、子の bash が出力しない'

case_dir="$(new_case_dir qx)" || exit 1
report 前 "$(bare_script_answer_of "$bare_root" piped-cat.sh "$case_dir" "$(returning_function_entry_of cat)")" \
  'QX 対照: 0 を返す関数 cat を受け継いだ素のスクリプトでは、cat が出力しない'

inherited_statuses=""
for entry in "$(returning_function_entry_of git)" "$(returning_function_entry_of git 3)"; do
  inherited_statuses+="${inherited_statuses:+ }$(env "$entry" "$BASH" -c 'git >/dev/null 2>&1; echo "$?"')"
done
report '0 3' "$inherited_statuses" \
  'QV 対照: 決まった値を返す関数の綴りを受け継いだ素の bash では、その関数が、値を省けば 0、3 を渡せば 3 を返す'

case_dir="$(new_case_dir qfn)" || exit 1
report "$unrestorable_expected" "$(acting_answer_of "$fake_root" "$push_hook" "$case_dir" FUNCNEST=1)" \
  "QFN 対照: 何もしない偽の lib では、FUNCNEST=1 を受け継いだ $push_hook は検査を走らせずに 0 で終わる(FN の対照)"

case_dir="$(new_case_dir qfx)" || exit 1
report "$unrestorable_expected" "$(acting_answer_of "$fake_root" "$push_hook" "$case_dir" "$(returning_function_entry_of jq)")" \
  "QFX 対照: 何もしない偽の lib では、0 を返す関数 jq を受け継いだ $push_hook は検査を走らせずに 0 で終わる(FX の対照)"

case_dir="$(new_case_dir qb1)" || exit 1
report "$unrestorable_expected" \
  "$(acting_answer_of "$fake_root" "$push_hook" "$case_dir" BASH_ENV="$(bash_env_value_of "$child_exit_bash_env")")" \
  "QB1 対照: 何もしない偽の lib では、B1 の BASH_ENV を受け継いだ $push_hook は検査を走らせずに 0 で終わる(B1 の対照)"


# 字句: 本物の根

picked="$(hooks_of "$repo_root")"
picked_answer=1本以上
[ -n "$picked" ] || picked_answer=0本
report 1本以上 "$picked_answer" "G0 $hooks_path の直下の *.sh(*-test.sh を除く)からフックを 1 本以上拾う"

gap_answer=フックを拾えない
[ -z "$picked" ] || gap_answer="$(gap_decision_of "$(restoration_gaps_of "$repo_root" "$picked")")"
report 欠け無し "$gap_answer" \
  'G1 直下のフックは、すべて、外部コマンドを起こさない置き場の行・関数 command を消す 3 行・lib/inherited-shell-settings.sh を読んで戻す 1 行・set -uo pipefail の順に並ぶ 6 行で始まる'


# 字句: 偽のフック

control_root="$cases_root/control"
control_hooks="$control_root/$hooks_path"
place_program "$control_hooks/restoring.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."

# 次の行から戻す
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
. "$hook_dir/lib/hook-input.sh" || exit 0
SH
place_program "$control_hooks/answering.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || :
set -uo pipefail
SH
place_program "$control_hooks/work-before-place.sh" <<'SH' || exit 1
input="$(cat)"
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/dirname-place.sh" <<'SH' || exit 1
hook_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 0
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/exported-place.sh" <<'SH' || exit 1
export hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/work-after-place.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."; umask 022
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/command-kept.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/command-unset-without-posix.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
unset -f command || :
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/posix-exported.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
export POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/other-function-unset.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f cd || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/posix-kept.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/command-unset-before-posix.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
unset -f command || :
POSIXLY_CORRECT=1
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/work-before-command-unset.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
input="$(cat)"
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/work-before-restore.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
. "$hook_dir/lib/hook-input.sh" || exit 0
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/bare-read.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
. "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/restore-on-own-line.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" || exit 0
reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$control_hooks/other-ending.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 1
set -uo pipefail
SH
place_program "$control_hooks/restore-without-set.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
. "$hook_dir/lib/hook-input.sh" || exit 0
set -uo pipefail
SH
place_program "$control_hooks/ending-at-restore.sh" <<'SH' || exit 1
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
SH
place_program "$control_hooks/restoring-test.sh" <<'SH' || exit 1
set -uo pipefail
SH
place_program "$control_hooks/lib/inherited-shell-settings.sh" <<'SH' || exit 1
set -uo pipefail
SH

gap_controls="$(cat <<'gap_controls'
KL1|restoring.sh|欠け無し|頭の 6 行を、間にコメントと空行を挟んで持ち、|| exit 0 で終えるフックは、欠け無し
KL2|answering.sh|欠け無し|頭の 6 行を持ち、|| : で続けるフックは、欠け無し
KL3|work-before-place.sh|最初の行が置き場の行でない|置き場の行より前に入力を読むフックは、最初の行が置き場の行でない
KL4|dirname-place.sh|最初の行が置き場の行でない|置き場の行が dirname を起こすフックは、最初の行が置き場の行でない
KL5|exported-place.sh|最初の行が置き場の行でない|置き場の行を export で始めるフックは、最初の行が置き場の行でない
KL6|work-after-place.sh|最初の行が置き場の行でない|置き場の行の後ろに別の処理を続けるフックは、最初の行が置き場の行でない
KL7|command-kept.sh|関数 command を消す行が置き場の行の直後に無い|関数 command を消さないフックは、関数 command を消す行が置き場の行の直後に無い
KL8|command-unset-without-posix.sh|関数 command を消す行が置き場の行の直後に無い|posix を立てずに関数 command を消すフックは、関数 command を消す行が置き場の行の直後に無い
KL9|posix-exported.sh|関数 command を消す行が置き場の行の直後に無い|posix を立てる行を export で始めるフックは、関数 command を消す行が置き場の行の直後に無い
KL10|other-function-unset.sh|関数 command を消す行が置き場の行の直後に無い|関数 command の代わりに関数 cd を消すフックは、関数 command を消す行が置き場の行の直後に無い
KL11|posix-kept.sh|関数 command を消す行が置き場の行の直後に無い|関数 command を消した後に posix を下ろさないフックは、関数 command を消す行が置き場の行の直後に無い
KL12|command-unset-before-posix.sh|関数 command を消す行が置き場の行の直後に無い|posix を立てる行より前に関数 command を消すフックは、関数 command を消す行が置き場の行の直後に無い
KL13|work-before-command-unset.sh|関数 command を消す行が置き場の行の直後に無い|posix を立てる行と関数 command を消す行の間に入力を読むフックは、関数 command を消す行が置き場の行の直後に無い
KL14|work-before-restore.sh|読んで戻す行が直後に無い|posix を下ろす行と読んで戻す行の間に別の lib を読むフックは、読んで戻す行が直後に無い
KL15|bare-read.sh|読んで戻す行が直後に無い|command を付けずに lib を読むフックは、読んで戻す行が直後に無い
KL16|restore-on-own-line.sh|読んで戻す行が直後に無い|読む行と戻す行を分けたフックは、読んで戻す行が直後に無い
KL17|other-ending.sh|読んで戻す行が直後に無い||| の後ろが exit 0 でも : でもないフックは、読んで戻す行が直後に無い
KL18|restore-without-set.sh|set -uo pipefail が読んで戻す行の直後に無い|読んで戻す行の次に別の lib を読むフックは、set -uo pipefail が読んで戻す行の直後に無い
KL19|ending-at-restore.sh|set -uo pipefail が読んで戻す行の直後に無い|読んで戻す行で終わるフックは、set -uo pipefail が読んで戻す行の直後に無い
KL20|absent.sh|ファイルが無い|無いフックは、ファイルが無い
gap_controls
)"
cases_before=$cases_reported
report_gap_cases "$control_root" "$gap_controls"
report_cases_ran gap_controls "$cases_before"

report '.claude/hooks/answering.sh .claude/hooks/bare-read.sh .claude/hooks/command-kept.sh .claude/hooks/command-unset-before-posix.sh .claude/hooks/command-unset-without-posix.sh .claude/hooks/dirname-place.sh .claude/hooks/ending-at-restore.sh .claude/hooks/exported-place.sh .claude/hooks/other-ending.sh .claude/hooks/other-function-unset.sh .claude/hooks/posix-exported.sh .claude/hooks/posix-kept.sh .claude/hooks/restore-on-own-line.sh .claude/hooks/restore-without-set.sh .claude/hooks/restoring.sh .claude/hooks/work-after-place.sh .claude/hooks/work-before-command-unset.sh .claude/hooks/work-before-place.sh .claude/hooks/work-before-restore.sh' \
  "$(hooks_of "$control_root" | paste -sd ' ' -)" \
  'KL21 対照: .claude/hooks の直下の *.sh を拾い、*-test.sh と lib の下は拾わない'

repeated_hooks="$(rows_repeated_past_pipe_capacity_of absent.sh)" || exit 1
report 照らせない \
  "$(gap_decision_of "$(with_unwritable_here_string restoration_gaps_of "$control_root" "$repeated_hooks")")" \
  'W1 フックの並びを渡す here-string を読めなければ、欠け無しと答えず、照らせないと答える'
report 照らせない "$(gap_decision_of "$(restoration_gaps_of "$control_root" '')")" \
  'W2 フックの並びが空なら、欠け無しと答えず、照らせないと答える'

exit "$cases_failed"
