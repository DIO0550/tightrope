#!/usr/bin/env bash
#
# `.claude/hooks` のフックが、受け継いだ `set -o` のオプション(`SHELLOPTS`・`POSIXLY_CORRECT`)・関数・`FUNCNEST`・`TMOUT`・
# `BASH_ENV` によらず、Claude Code が送る形の入力について受け継がないときと同じ判定(deny / pass)・終了コード・置くもの(印・
# 発火ログ)を返すかの判定表。戻す 6 本
# (`record-firings.sh`・`block-git-during-verification-agent.sh`・`block-parent-session-edit.sh`・
# `track-verification-agent-activity.sh`・`pre-push-check.sh`・`post-merge-review.sh`)を写しで動かして照らし、`.claude/hooks` の
# 直下のフックが `lib/inherited-shell-settings.sh` を読んで戻す行の形を持つかを字句で照らす。
#
# 写しの組み方
# - 根は一時ディレクトリの下に置き、根とパスは `pwd -P` で組む(physical を受け継いでも、フックが置き場から辿るパスが同じ綴りになる)
# - どの根も、作業ツリーの `.claude/hooks` を根の `.claude/hooks` へ写し、次のものだけを変える
#   - 本物の根: 変えない(I・S・K・QU・FN・TM・B1・BF・FX と、S4・S5・U・QU・FN・TM・B1・BF・FX・QFN・QFX・QB1 の発火ログを書く
#     `record-firings.sh`)
#   - 部品を消した根: P の行ごとに 1 つ作り、その行の部品を消す(写しに無ければ何もしない)
#   - 偽の根: `lib/inherited-shell-settings.sh` を、何もせずに 0 を返す `reset_inherited_shell_settings` だけを定義する偽の lib にする
#     (QI・QS・QFN・QFX・QB1)。QP の偽の根は、さらに `lib/hook-input.sh` を消す
#   - 起こせない根: `lib/inherited-shell-settings.sh` を、既定を尋ねる bash を起こせない写し(`cases-fixtures.sh` の
#     `place_unstartable_empty_env_bash_copy`)にする(U)。作業ツリーに lib が無ければ置けない
#   - 頭の根: 戻す 6 本を頭の写しにする(C)。頭の写しは、フックの 1 行目から、字下げしない `reset_inherited_shell_settings` で始まる
#     最初の行(戻す行)までと、その後ろに続く空行・`#` の行(字下げしたものも)・字下げしない `set` の行に、子の bash
#     (`"$BASH" -c`)の `set +o` を `<第 1 引数>/child-set` へ書く行を足したもの。戻す行が無いフックは置けない
# - QF・QT・QB・QX の素のスクリプト(戻す処理を持たない)は、根と別に、一時ディレクトリの下の素の置き場の直下に置く
# - B1・QB・QB1 と BF が受け継がせる `BASH_ENV` は、一時ディレクトリの下に置く。B1・QB・QB1 のものは、`$0` が `.sh` で終わらない
#   bash でだけ `exit 0` する。BF のものは、export しない関数 `cat`(何もせずに 0 を返す)を定義する
# - ケースごとに、空の TMPDIR と `CLAUDE_PROJECT_DIR` を持つディレクトリを作る。pre-push-check のケースの `CLAUDE_PROJECT_DIR` は
#   git リポジトリで、偽の `harness/githooks/pre-push` を持つ。偽の検査は、ケースの TMPDIR に `check-called` を置き、ケースが決めた
#   終了コードで終わる
# - フックは、根をカレントにして、入力を書いたファイルを標準入力にし、`env -i` で環境を空にしてから `PATH`・`HOME`(ケースの
#   ディレクトリ)・`TMPDIR`・`CLAUDE_PROJECT_DIR`・`GIT_CONFIG_GLOBAL=/dev/null`・`GIT_CONFIG_NOSYSTEM=1` とケースの変数を足し、
#   `"$BASH" <根>/.claude/hooks/<フック>` で走らせる。フックの標準エラーは捨てる。判定は `cases-report.sh` の
#   `verdict_by_permission_of`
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
# - K1: 並べたもので、hook-canary.sh は `echo hook-canary` を 2 で止める(戻さないフックの特性)
# - K2: 並べたもので、session-url-notice.sh は `CLAUDE_CODE_REMOTE_SESSION_ID=cse_abc` から URL の行を出す(戻さないフックの特性)
# - K3: 並べたもので、wire-githooks.sh は、`harness/githooks/set-hooks-path.sh` を写した git リポジトリの `CLAUDE_PROJECT_DIR` の
#   `core.hooksPath` を `harness/githooks` へ向けて 0 で終わる(戻さないフックの特性。答えは
#   `終了コード <n>・core.hooksPath <値 / 無し>`)
# - QI・QS・QP: 対照。偽の根で I1・S1 と同じものを流すと 1・`broken broken`、QP の偽の根で `POSIXLY_CORRECT=1` で
#   track にふだんの入力を流すと 1
# - C:<フック>: 頭の根で、並べたものを付けて頭の写しを走らせると、戻して自分の `set` を立てた後に起こした子の bash の `set +o` は
#   既定と同じ(期待は `無し`。違えば `cases-fixtures.sh` の `differing_answer_of` の形。頭の後まで届かなければ
#   `頭の後まで届かなかった(終了コード <n>)`)
# - U:<フック>: 起こせない根で、ふだんの入力を、拒む・印や発火ログを置く・検査を走らせる状態(実行中の印・implementation-flow の
#   発火ログ・落ちる偽の検査を置いた状態)で流すと、`終了コード 0・標準出力 空・TMPDIR 変えない`(答えの形は
#   `acting_answer_of`)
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
# - QF・QT・QB・QX: 対照。素の置き場のスクリプトを、それぞれ FN・TM・B1 の変数と、FX の関数 `cat` と同じものを付けて走らせると、
#   付けたものが効く(答えは標準出力の行を空白で並べたもの)。QF は入れ子の関数の呼び出しの後の文が届かず `終わり`、QT は 1 秒
#   待ってから書くプロセス置換の `read` が時間切れになって `時間切れ`、QB は子の bash が出力せず `親`、QX は `cat` が出力せず `前`
# - QFN・QFX・QB1: 対照。偽の根で、pre-push-check.sh に QU と同じものを、それぞれ `FUNCNEST=1`・FX の関数 `jq`・B1 の `BASH_ENV` を
#   付けて流すと、付けたものが効いて検査を走らせず、`終了コード 0・標準出力 空・TMPDIR 変えない`
# - G0・T・X・R・G1: 字句。下の「字句で照らすもの」
# - KL1〜KL10: 字句の対照。一時ディレクトリの根の `.claude/hooks` に偽のフックを置き、KL1〜KL7・KL9・KL10 は欠けた形ごとの答えを、
#   KL8 は拾い方(`*-test.sh` と `lib/` の下を拾わない)を見る。KL9・KL10・KR の偽のフックは、KL8 の根と別の根に置く
# - KR: 字句の対照。`.`・`source`・`command .` で lib の下を読む行を 1 つずつと、lib の下を読むコメントの行と、lib の下を bash で
#   走らせる行を持つ偽のフックの、R の答えを見る
#
# 字句で照らすもの
# - 拾うフック: 根の `.claude/hooks` の直下の `*.sh`(`*-test.sh` を除く)。戻すフックは、そのうち下の表 `excluded_hooks`(理由を
#   付けて外す)に無いもの
# - G0: 本物の根から 1 本以上拾う。T:<パス>・X:<パス>: 外す表のフックは、拾ったフックで(`report_picked_rows_cases`)、理由を持つ
#   (`report_reasoned_rows_cases`)
# - R:<パス>: 外す表の理由に「部品を読まない」を含むフックは、lib の下を読む行を持たない(期待は `無し`。そうでなければ
#   `<行数> 行`、ファイルが無ければ `ファイルが無い`)。lib の下を読む行は、`#` で始まる行(字下げしたものも)を除き、行頭か `;`・
#   `&`・`|`・`(`・`{` の後に(空白を挟んでよい)、`.`・`source`・`command .`・`command source` と空白が続き、その後ろの綴り(`"` で
#   始めてよく、その後ろは空白と `"` を含まない)が `lib/` を含む行
# - G1: 戻すフックは、すべて次の形を持つ(期待は `欠け無し`。そうでなければ `<パス>(<欠けた形>)` を空白区切りで並べる)。空行と
#   `#` で始まる行(字下げしたものも)は読み飛ばし、残りの行を並びとして読む
#   - 置き場の行: `<名前>="$(CDPATH= cd -- "$(dirname ` で始まる最初の行。その前に、読み飛ばす行のほかの行を持たない
#   - 読む行: 置き場の行の次の行が、字下げに続けて `command` と空白・`.` か `source` と空白が続き
#     `"…/lib/inherited-shell-settings.sh"` を読む行
#   - 戻す行: 読む行の次の行が、字下げに続けて `reset_inherited_shell_settings` と空白・`||` が続き、その後ろに空白でも `#` でもない
#     字がある行
#   - 自分の set の行: 戻す行の次の行が、字下げしない `set -uo pipefail`(後ろに空白だけを続けてよい)の行
#   欠けた形は、ファイルが無い・置き場の行が無い・置き場の行より前に set の行がある(字下げしない `set` の行)・置き場の行より前に
#   別の行がある・読む行が command で読まない(置き場の行の次の行が、`command` を付けずに `.` か `source` で
#   `"…/lib/inherited-shell-settings.sh"` を読む)・読む行が直後に無い・戻す行が直後に無い・set -uo pipefail が戻す行の直後に無い、の
#   最初に当たったもの
#
# 使い方: bash .claude/hooks/lib/hook-inherited-shell-settings-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。jq が要る。既定の `set -o` を読めない・`SHELLOPTS` に並べるものが
# 1 つも無ければ、ケースを走らせずに NG の行を出して exit 1。写しを置けなければ exit 1。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd -P)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT
cases_root="$(CDPATH= cd -- "$work" && pwd -P)" || exit 1

isolate_git_env

# 戻さないフックと、戻さない理由。1 行 `<根からのパス>|<理由>`。理由に `partless_reason` を含む行は R が照らす。
excluded_hooks="$(cat <<'excluded_hooks'
.claude/hooks/hook-canary.sh|部品を読まない。受け継いだ set -o を 1 つ立てても(noexec・onecmd を除く)、echo hook-canary を 2 で止め、ほかの入力を 0 で通す
.claude/hooks/session-url-notice.sh|部品を読まない。受け継いだ set -o を 1 つ立てても(noexec・onecmd を除く)、出す行と終了コード 0 は変わらない
.claude/hooks/wire-githooks.sh|部品を読まない。受け継いだ set -o を 1 つ立てても(noexec・onecmd を除く)、向ける core.hooksPath と終了コード 0 は変わらない
.claude/hooks/post-edit-rust.sh|JSON でない入力を errexit の下で受けたときだけ、0 でなく 5 で終わる。PostToolUse のフックは、2 で終わっても編集を取り消さず診断を Claude に返すだけで、2 のほかの終了コードは Claude にも返さない
excluded_hooks
)"

hooks_path=.claude/hooks
shell_settings_lib=.claude/hooks/lib/inherited-shell-settings.sh

record_hook=record-firings.sh
block_git_hook=block-git-during-verification-agent.sh
parent_edit_hook=block-parent-session-edit.sh
track_hook=track-verification-agent-activity.sh
push_hook=pre-push-check.sh
merge_hook=post-merge-review.sh

# 外す表の理由のうち、R が lib の下を読む行を持たないかを照らす行の印。
partless_reason='部品を読まない'

# lib の下を読む行の拡張正規表現(この判定表の冒頭の R)。
lib_read_pattern='(^|[;&|({])[[:space:]]*(command[[:space:]]+)?(\.|source)[[:space:]]+"?[^"[:space:]]*lib/'

# 自分の set の行の拡張正規表現。
own_set_pattern='^set -uo pipefail[[:space:]]*$'

# 読む行の拡張正規表現。
shell_settings_read_pattern='^[[:space:]]*command[[:space:]]+(\.|source)[[:space:]]+"[^"]*/lib/inherited-shell-settings\.sh"'

# command を付けずに読む行の拡張正規表現。
bare_read_pattern='^[[:space:]]*(\.|source)[[:space:]]+"[^"]*/lib/inherited-shell-settings\.sh"'

# 戻す行の拡張正規表現。
restore_pattern='^[[:space:]]*reset_inherited_shell_settings[[:space:]]+\|\|[[:space:]]*[^[:space:]#]'

# U の期待。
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
: >"$1/tmp/check-called"
exit $2
CHECK
}

# ケースの `CLAUDE_PROJECT_DIR` に git リポジトリを作り、作業ツリーの `harness/githooks/set-hooks-path.sh` を写す(K3)。
#
# $1 ケースのディレクトリ
place_hooks_path_project() {
  git init -q "$1/project" || return 1
  mkdir -p "$1/project/harness/githooks" || return 1
  cp -- "$repo_root/harness/githooks/set-hooks-path.sh" "$1/project/harness/githooks/set-hooks-path.sh"
}

# 頭の写し(この判定表の冒頭)を、根の下の元と同じ根からのパスへ置く。
#
# $1 フックのファイル名
# $2 置く根
#
# 戻り値: 戻す行が無い・置けなければ 1
place_head_copy() {
  {
    awk '
      restored {
        copied = ($0 ~ /^[[:space:]]*(#|$)/ || $0 ~ /^set[[:space:]]/)
        if (copied) { print; next }
        exit
      }
      { print }
      $0 ~ /^reset_inherited_shell_settings([[:space:]]|$)/ { restored = 1 }
      END { exit restored ? 0 : 1 }
    ' "$repo_root/$hooks_path/$1" || return 1
    cat <<'OBSERVING'
"$BASH" -c 'set +o' >"$1/child-set"
OBSERVING
  } >"$2/$hooks_path/$1"
}


# フックを走らせる

# 根をカレントにして、環境を空にしてからケースの環境を足し(この判定表の冒頭)、渡したコマンドを走らせる。標準エラーは捨てる。
#
# $1   根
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

# 親の Write の PreToolUse の入力を出す。
#
# $1 セッション
# $2 file_path
# $3 content
parent_write_input() {
  printf '{"session_id":"%s","hook_event_name":"PreToolUse","tool_name":"Write","tool_input":{"file_path":"%s","content":"%s"}}' \
    "$1" "$2" "$3"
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

# K3 の答え `終了コード <n>・core.hooksPath <ケースの CLAUDE_PROJECT_DIR の値 / 無し>`。
#
# $@ `call_hook` の引数
hooks_path_answer_of() {
  local status hooks_path_value
  call_hook "$@" >/dev/null
  status=$?
  hooks_path_value="$(git -C "$3/project" config core.hooksPath)" || hooks_path_value=無し
  echo "終了コード $status・core.hooksPath $hooks_path_value"
}

# K2 の答え。フックの標準出力の 1 行目。
#
# $@ `call_hook` の引数
first_output_line_of() {
  call_hook "$@" | head -n 1
}

# ケースの TMPDIR の中身(パスと、ファイルの cksum)を、並べ替えて出す。
#
# $1 ケースのディレクトリ
tmp_snapshot_of() {
  (
    cd -- "$1/tmp" || exit 1
    find . -mindepth 1 | LC_ALL=C sort
    find . -type f -exec cksum {} + | LC_ALL=C sort
  )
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

# U・QU・FN・TM・B1・BF・FX・QFN・QFX・QB1 の答え。ケースのディレクトリに、拒む・印や発火ログを置く・検査を走らせる状態(セッション u の
# 実行中の印・implementation-flow の発火ログ・1 で終わる偽の検査)を受け継がずに置いてから、根のフックにふだんの入力を流し、
# `終了コード <n>・標準出力 <空 / deny / ほか>・TMPDIR <変えない / 変えた>` を出す。
#
# $1   根
# $2   フックのファイル名
# $3   ケースのディレクトリ
# $4.. 入力を流すときに環境に足す `<名前>=<値>`(無くてもよい)
acting_answer_of() {
  local root="$1" hook="$2" case_dir="$3" output status before tmp_answer=変えない
  shift 3
  mkdir -p "$case_dir/tmp/tightrope-verification-agents-u" || return 1
  : >"$case_dir/tmp/tightrope-verification-agents-u/active.implementer.aaaaaa" || return 1
  write_flow_log "$case_dir" u
  place_check_project "$case_dir" 1 || return 1
  before="$(tmp_snapshot_of "$case_dir")"
  output="$(call_hook "$root" "$hook" "$case_dir" "$(ordinary_input_of "$hook" "$root" u)" "$@")"
  status=$?
  [ "$(tmp_snapshot_of "$case_dir")" = "$before" ] || tmp_answer=変えた
  echo "終了コード $status・標準出力 $(stdout_kind_of "$output")・TMPDIR $tmp_answer"
}

# 表 ACTING のそのフックの答えを出す。表に無ければ何も出さない。
#
# $1 フックのファイル名
acting_expected_of() {
  local hook answer
  while IFS='|' read -r hook answer; do
    [ "$hook" = "$1" ] || continue
    printf '%s\n' "$answer"
    return 0
  done <<<"$acting_answers"
}

# 何もせずに 0 を返す、その名前の export された関数を受け継がせる環境の `<名前>=<値>` を出す。
#
# $1 関数の名前
returning_function_entry_of() {
  printf 'BASH_FUNC_%s%%%%=() { return 0; }\n' "$1"
}

# QF・QT・QB・QX の答え。素の置き場のスクリプトを、標準入力を空にして `run_in_case` で走らせ、標準出力の行を空白で並べて出す。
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

# 拾ったフックのうち、表 `excluded_hooks` に無いもの(戻すフック)を 1 行 1 つ出す。
#
# $1 拾ったフック(1 行 1 つ)
restoring_hooks_of() {
  local hook
  while IFS= read -r hook; do
    [ -n "$hook" ] || continue
    [ "$(row_count_of "$excluded_hooks" "$hook")" = 0 ] || continue
    printf '%s\n' "$hook"
  done <<<"$1"
}

# フックの戻す行の形の、最初に当たった欠けた形を出す。欠けが無ければ何も出さない。
#
# $1 フックのパス
restoration_gap_of() {
  if [ ! -f "$1" ]; then
    echo ファイルが無い
    return 0
  fi
  SHELL_SETTINGS_READ_PATTERN="$shell_settings_read_pattern" BARE_READ_PATTERN="$bare_read_pattern" RESTORE_PATTERN="$restore_pattern" \
    OWN_SET_PATTERN="$own_set_pattern" awk '
    /^[[:space:]]*#/ { next }
    /^[[:space:]]*$/ { next }
    stage == 0 {
      if ($0 ~ /^[A-Za-z_][A-Za-z0-9_]*="\$\(CDPATH= cd -- "\$\(dirname /) {
        stage = 1
        next
      }
      line_before = 1
      if ($0 ~ /^set([[:space:]]|$)/) set_before = 1
      next
    }
    line_before { exit }
    stage == 1 {
      if ($0 ~ ENVIRON["BARE_READ_PATTERN"]) bare_read = 1
      if ($0 !~ ENVIRON["SHELL_SETTINGS_READ_PATTERN"]) exit
      stage = 2
      next
    }
    stage == 2 {
      if ($0 !~ ENVIRON["RESTORE_PATTERN"]) exit
      stage = 3
      next
    }
    stage == 3 {
      if ($0 ~ ENVIRON["OWN_SET_PATTERN"]) stage = 4
      exit
    }
    END {
      read_without_command = (stage == 1 && bare_read)
      if (stage == 0) print "置き場の行が無い"
      else if (set_before) print "置き場の行より前に set の行がある"
      else if (line_before) print "置き場の行より前に別の行がある"
      else if (read_without_command) print "読む行が command で読まない"
      else if (stage == 1) print "読む行が直後に無い"
      else if (stage == 2) print "戻す行が直後に無い"
      else if (stage == 3) print "set -uo pipefail が戻す行の直後に無い"
    }
  ' "$1"
}

# 根の下のフックごとに戻す行の形を照らし、欠けを `<パス>(<欠けた形>)` で 1 行 1 つ出す。
#
# $1 根
# $2 フック(根からのパス。1 行 1 つ)
restoration_gaps_of() {
  local hook gap
  while IFS= read -r hook; do
    [ -n "$hook" ] || continue
    gap="$(restoration_gap_of "$1/$hook")" || gap='照らせない'
    [ -z "$gap" ] || printf '%s(%s)\n' "$hook" "$gap"
  done <<<"$2"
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

# フックの、lib の下を読む行(この判定表の冒頭の R)の数を出す。無ければ `無し`、あれば `<行数> 行`、フックが無ければ
# `ファイルが無い`、照らせなければ `照らせない`。
#
# $1 フックのパス
lib_read_answer_of() {
  local count
  if [ ! -f "$1" ]; then
    echo ファイルが無い
    return 0
  fi
  count="$(LIB_READ_PATTERN="$lib_read_pattern" awk '
    /^[[:space:]]*#/ { next }
    $0 ~ ENVIRON["LIB_READ_PATTERN"] { count++ }
    END { print count + 0 }
  ' "$1")" || count=''
  case "$count" in
    '') echo 照らせない ;;
    0) echo 無し ;;
    *) echo "$count 行" ;;
  esac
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
fake_without_input_root="$cases_root/fake-without-input"
unstartable_root="$cases_root/unstartable"
head_root="$cases_root/head"
for root in "$real_root" "$fake_root" "$fake_without_input_root" "$unstartable_root" "$head_root"; do
  place_hooks_copy "$root" || exit 1
done
for root in "$fake_root" "$fake_without_input_root"; do
  printf '%s\n' 'reset_inherited_shell_settings() { return 0; }' >"$root/$shell_settings_lib" || exit 1
done
rm -f -- "$fake_without_input_root/$hooks_path/lib/hook-input.sh" || exit 1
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
  "{\"session_id\":\"s4\",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$real_root/src/probe.ts\",\"old_string\":\"a\",\"new_string\":\"b\"}}" \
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


# 戻さないフックの特性

case_dir="$(new_case_dir k1)" || exit 1
report '終了コード 2' "$(exit_status_answer_of "$real_root" hook-canary.sh "$case_dir" \
  '{"tool_name":"Bash","tool_input":{"command":"echo hook-canary"}}' SHELLOPTS="$raised_set_options")" \
  'K1 受け継いだ set -o の下でも、hook-canary は echo hook-canary を 2 で止める(特性)'

case_dir="$(new_case_dir k2)" || exit 1
report 'このセッションの URL: https://claude.ai/code/session_abc' \
  "$(first_output_line_of "$real_root" session-url-notice.sh "$case_dir" '{"hook_event_name":"SessionStart"}' \
    SHELLOPTS="$raised_set_options" CLAUDE_CODE_REMOTE_SESSION_ID=cse_abc)" \
  'K2 受け継いだ set -o の下でも、session-url-notice は cse_abc から URL を組む(特性)'

case_dir="$(new_case_dir k3)" || exit 1
place_hooks_path_project "$case_dir" || exit 1
report '終了コード 0・core.hooksPath harness/githooks' \
  "$(hooks_path_answer_of "$real_root" wire-githooks.sh "$case_dir" '{"hook_event_name":"SessionStart"}' \
    SHELLOPTS="$raised_set_options")" \
  'K3 受け継いだ set -o の下でも、wire-githooks は core.hooksPath を harness/githooks へ向ける(特性)'


# 対照: 戻す関数が何もしないとき

case_dir="$(new_case_dir qi)" || exit 1
report '終了コード 1' \
  "$(exit_status_answer_of "$fake_root" "$track_hook" "$case_dir" \
    '{"hook_event_name":"PostToolUse","tool_name":"Agent","tool_input":{"subagent_type":"implementer","prompt":"x"}}' SHELLOPTS=errexit)" \
  "QI 何もしない偽の lib では、errexit を受け継いで session_id の無い PostToolUse を流した $track_hook は 1 で終わる(I1 の対照)"

case_dir="$(new_case_dir qs)" || exit 1
report 'broken broken' "$(marker_sequence_answer_of "$fake_root" "$case_dir" SHELLOPTS="$raised_set_options")" \
  'QS 何もしない偽の lib では、受け継いだ set -o の下で git add の判定がどちらも broken になる(S1 の対照)'

case_dir="$(new_case_dir qp)" || exit 1
report '終了コード 1' \
  "$(exit_status_answer_of "$fake_without_input_root" "$track_hook" "$case_dir" \
    "$(ordinary_input_of "$track_hook" "$fake_without_input_root" qp)" POSIXLY_CORRECT=1)" \
  "QP 何もしない偽の lib では、posix を受け継いで lib/hook-input.sh を読めない $track_hook は 1 で終わる(P の対照)"


# 戻した後に起こした子の bash

index=0
cases_before=$cases_reported
for hook in "$record_hook" "$block_git_hook" "$parent_edit_hook" "$track_hook" "$push_hook" "$merge_hook"; do
  index=$((index + 1))
  answer='戻す行が無い'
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
  case_dir="$(new_case_dir "qu$index")" || exit 1
  report "$acting_expected" "$(acting_answer_of "$real_root" "$hook" "$case_dir")" \
    "QU:$hook 本物の lib では、U と同じ入力で $hook が拒否・印・ログ・検査・促しのどれかをする(U の対照)"
done <<<"$acting_answers"
report_cases_ran ACTING "$cases_before"


# 受け継いだ FUNCNEST・TMOUT・BASH_ENV・関数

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
  "$(acting_answer_of "$real_root" "$push_hook" "$case_dir" BASH_ENV="$child_exit_bash_env")" \
  "B1 \$0 が .sh で終わらない bash でだけ exit 0 する BASH_ENV を受け継いでも、$push_hook は検査を走らせて 2 で止める"

case_dir="$(new_case_dir bf)" || exit 1
report "$(acting_expected_of "$track_hook")" \
  "$(acting_answer_of "$real_root" "$track_hook" "$case_dir" BASH_ENV="$own_cat_bash_env")" \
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
report 親 "$(bare_script_answer_of "$bare_root" child-bash.sh "$case_dir" BASH_ENV="$child_exit_bash_env")" \
  'QB 対照: B1 の BASH_ENV を受け継いだ素のスクリプトでは、子の bash が出力しない'

case_dir="$(new_case_dir qx)" || exit 1
report 前 "$(bare_script_answer_of "$bare_root" piped-cat.sh "$case_dir" "$(returning_function_entry_of cat)")" \
  'QX 対照: 0 を返す関数 cat を受け継いだ素のスクリプトでは、cat が出力しない'

case_dir="$(new_case_dir qfn)" || exit 1
report "$unrestorable_expected" "$(acting_answer_of "$fake_root" "$push_hook" "$case_dir" FUNCNEST=1)" \
  "QFN 対照: 何もしない偽の lib では、FUNCNEST=1 を受け継いだ $push_hook は検査を走らせずに 0 で終わる(FN の対照)"

case_dir="$(new_case_dir qfx)" || exit 1
report "$unrestorable_expected" "$(acting_answer_of "$fake_root" "$push_hook" "$case_dir" "$(returning_function_entry_of jq)")" \
  "QFX 対照: 何もしない偽の lib では、0 を返す関数 jq を受け継いだ $push_hook は検査を走らせずに 0 で終わる(FX の対照)"

case_dir="$(new_case_dir qb1)" || exit 1
report "$unrestorable_expected" \
  "$(acting_answer_of "$fake_root" "$push_hook" "$case_dir" BASH_ENV="$child_exit_bash_env")" \
  "QB1 対照: 何もしない偽の lib では、B1 の BASH_ENV を受け継いだ $push_hook は検査を走らせずに 0 で終わる(B1 の対照)"


# 字句: 本物の根

picked="$(hooks_of "$repo_root")"
picked_answer=1本以上
[ -n "$picked" ] || picked_answer=0本
report 1本以上 "$picked_answer" "G0 $hooks_path の直下の *.sh(*-test.sh を除く)からフックを 1 本以上拾う"

report_picked_rows_cases "$picked" "$excluded_hooks" '外す表のフックは、拾ったフック' excluded_hooks
report_reasoned_rows_cases "$excluded_hooks"

gap_answer=戻すフックを拾えない
restoring_hooks="$(restoring_hooks_of "$picked")"
[ -z "$restoring_hooks" ] || gap_answer="$(gap_decision_of "$(restoration_gaps_of "$repo_root" "$restoring_hooks")")"
report 欠け無し "$gap_answer" \
  'G1 外す表に無いフックは、すべて置き場の行より前に読み飛ばす行のほかの行を持たず、置き場の行の次の行で command を付けて lib/inherited-shell-settings.sh を読み、その次の行で reset_inherited_shell_settings || を呼び、その次の行で set -uo pipefail を立てる'

cases_before=$cases_reported
while IFS='|' read -r hook reason; do
  [[ "$reason" == *"$partless_reason"* ]] || continue
  report 無し "$(lib_read_answer_of "$repo_root/$hook")" \
    "R:$hook 外す表の理由に「$partless_reason」と書いたフックは、lib の下を読む行を持たない"
done <<<"$excluded_hooks"
report_cases_ran partless_reason "$cases_before"


# 字句: 偽のフック

control_root="$cases_root/control"
control_hooks="$control_root/$hooks_path"
place_program "$control_hooks/restoring.sh" <<'SH' || exit 1
hook_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 0

# 次の行で戻す lib を読む
command . "$hook_dir/lib/inherited-shell-settings.sh" || exit 0
reset_inherited_shell_settings || exit 0
set -uo pipefail
. "$hook_dir/lib/hook-input.sh" || exit 0
SH
place_program "$control_hooks/unplaced.sh" <<'SH' || exit 1
command . "lib/inherited-shell-settings.sh" || exit 0
reset_inherited_shell_settings || exit 0
SH
place_program "$control_hooks/set-first.sh" <<'SH' || exit 1
set -uo pipefail
hook_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 0
command . "$hook_dir/lib/inherited-shell-settings.sh" || exit 0
reset_inherited_shell_settings || exit 0
SH
place_program "$control_hooks/bare-read.sh" <<'SH' || exit 1
hooks_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
. "$hooks_dir/lib/inherited-shell-settings.sh" || exit 0
reset_inherited_shell_settings || exit 0
SH
place_program "$control_hooks/other-lib-first.sh" <<'SH' || exit 1
hook_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 0
. "$hook_dir/lib/hook-input.sh" || exit 0
command . "$hook_dir/lib/inherited-shell-settings.sh" || exit 0
reset_inherited_shell_settings || exit 0
SH
place_program "$control_hooks/work-before-restore.sh" <<'SH' || exit 1
hook_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 0
command . "$hook_dir/lib/inherited-shell-settings.sh" || exit 0
input="$(cat)"
reset_inherited_shell_settings || exit 0
SH
place_program "$control_hooks/restoring-test.sh" <<'SH' || exit 1
set -uo pipefail
SH
place_program "$control_hooks/lib/inherited-shell-settings.sh" <<'SH' || exit 1
set -uo pipefail
SH

gap_controls="$(cat <<'gap_controls'
KL1|restoring.sh|欠け無し|置き場の行・コメント・読む行・戻す行・set の行・別の lib を読む行の順に持つフックは、欠け無し
KL2|unplaced.sh|置き場の行が無い|置き場の行を持たないフックは、置き場の行が無い
KL3|set-first.sh|置き場の行より前に set の行がある|置き場の行より前に set の行を持つフックは、置き場の行より前に set の行がある
KL4|bare-read.sh|読む行が command で読まない|置き場の行の次の行で command を付けずに lib を読むフックは、読む行が command で読まない
KL5|other-lib-first.sh|読む行が直後に無い|置き場の行の次に別の lib を読むフックは、読む行が直後に無い
KL6|work-before-restore.sh|戻す行が直後に無い|読む行と戻す行の間に別の処理があるフックは、戻す行が直後に無い
KL7|absent.sh|ファイルが無い|無いフックは、ファイルが無い
gap_controls
)"
cases_before=$cases_reported
report_gap_cases "$control_root" "$gap_controls"
report_cases_ran gap_controls "$cases_before"

report '.claude/hooks/bare-read.sh .claude/hooks/other-lib-first.sh .claude/hooks/restoring.sh .claude/hooks/set-first.sh .claude/hooks/unplaced.sh .claude/hooks/work-before-restore.sh' \
  "$(hooks_of "$control_root" | paste -sd ' ' -)" \
  'KL8 対照: .claude/hooks の直下の *.sh を拾い、*-test.sh と lib の下は拾わない'

ordering_control_root="$cases_root/control-ordering"
ordering_control_hooks="$ordering_control_root/$hooks_path"
place_program "$ordering_control_hooks/work-before-place.sh" <<'SH' || exit 1
input="$(cat)"
hook_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 0
command . "$hook_dir/lib/inherited-shell-settings.sh" || exit 0
reset_inherited_shell_settings || exit 0
set -uo pipefail
SH
place_program "$ordering_control_hooks/restore-without-set.sh" <<'SH' || exit 1
hook_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 0
command . "$hook_dir/lib/inherited-shell-settings.sh" || exit 0
reset_inherited_shell_settings || exit 0
. "$hook_dir/lib/hook-input.sh" || exit 0
set -uo pipefail
SH
place_program "$ordering_control_hooks/lib-reader.sh" <<'SH' || exit 1
# . "$hook_dir/lib/commented.sh"
hook_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 0
. "$hook_dir/lib/a.sh" || exit 0
  source "$hook_dir/lib/b.sh"
[ -d "$hook_dir" ] && command . "$hook_dir/lib/c.sh"
bash "$hook_dir/lib/run.sh"
SH

ordering_gap_controls="$(cat <<'ordering_gap_controls'
KL9|work-before-place.sh|置き場の行より前に別の行がある|置き場の行より前に入力を読む行を持つフックは、置き場の行より前に別の行がある
KL10|restore-without-set.sh|set -uo pipefail が戻す行の直後に無い|戻す行の次の行で別の lib を読むフックは、set -uo pipefail が戻す行の直後に無い
ordering_gap_controls
)"
cases_before=$cases_reported
report_gap_cases "$ordering_control_root" "$ordering_gap_controls"
report_cases_ran ordering_gap_controls "$cases_before"

report '3 行' "$(lib_read_answer_of "$ordering_control_hooks/lib-reader.sh")" \
  'KR 対照: .・source・command . で lib の下を読む行を数え、コメントの行と bash で走らせる行は数えない'

exit "$cases_failed"
