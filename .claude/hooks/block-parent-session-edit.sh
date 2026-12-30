#!/usr/bin/env bash
#
# implementation-flow の中で、親セッションがリポジトリの中のファイルを Edit / Write するのを拒否する
# PreToolUse フック(matcher: Edit|Write)。サブエージェントの編集と、リポジトリの外のファイルと、
# implementation-flow の外(Skill ツールで起動した harness-record / harness-growth)での親の編集は止めない。
#
# 対応する規約: implementation-flow「役割の分担」の「親はリポジトリの中のファイルを編集しない」。
#
# 親とサブエージェントは入力の `agent_id` で見分ける。サブエージェントの中の Edit / Write の PreToolUse には
# `agent_id` / `agent_type` が載り、親の呼び出しには無く、`session_id` は共通だった(移植元の
# design-composer での実測)。PostToolUse に
# `agent_id` が載るかは測っていないので、PreToolUse に置く。
#
# implementation-flow の中かどうかは、record-firings.sh が書く発火ログの区切りで決める。中に入る区切りは
# スキル implementation-flow とエージェント planner / implementer の起動、外へ出る区切りはスキル
# harness-record / harness-growth の起動で、最後に当たった区切りが中に入る側なら拒否する。ログが無い・
# 区切りが 1 つも無い・session_id が無いなら外として通す(区切りが見えないまま止めると、フローの外の
# 編集まで止まる)。
#
# file_path は lib/hook-input.sh の extract が JSON の逃がしを戻した値で、リポジトリのルートとの前方一致を見る。戻せない逃がし
# (lib/hook-input.sh の冒頭)は字のまま残るので、それがルートの部分にあってルートの実際の綴りと違えば前方一致から外れ、リポジトリの外として通す
# (判定できないときは通す、下の共有部品を読めないときと同じ向き)。
#
# planner / implementer を呼ぶのは implementation-flow だけ(planner はフェーズ 3・4、implementer は 5〜7)なので、
# 起動されていれば flow の中と言える。Skill ツールを通らない起動(手順を読んで進める回・打ったスラッシュコマンド)は、
# スキルの起動がログに残らない(.claude/hooks/README.md「カバー範囲と残る穴」)。
# flow の始まりに Skill ツールでの起動を規約で求める案は採らない(指示頼みで、まさにそこが守られない)。
#
# リポジトリのルートは CLAUDE_PROJECT_DIR ではなく、このファイルの置き場所から辿る。セッションの中で
# 見た CLAUDE_PROJECT_DIR は空だった(フックのプロセスから見た値は測っていない)。
#
# 層 3(ここ)にしか置けない。誰が編集したかはコミットに残らないので、git hooks と CI では代替できない
# (.claude/hooks/README.md「カバー範囲と残る穴」)。
#
# 共有部品を読めなければ通す(受け継いだ set -o を戻せないときも同じ)。読めないまま止める側に倒すと、サブエージェントか
# どうかも判定できずに全員の Edit / Write を止める。

# 受け継いだシェルの設定を消して戻す。行の形は lib/inherited-shell-settings.sh の冒頭の「呼ぶ側との約束」、終わり方は「何もせずに終える終わり方」。
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
repo_root="$(CDPATH= cd -- "$hook_dir/../.." && pwd && printf x)" || exit 0
repo_root="${repo_root%?x}"
. "$hook_dir/lib/hook-input.sh" || exit 0
. "$hook_dir/lib/firings-log.sh" || exit 0

input="$(cat)"

# 本文(content / new_string / old_string)に同じ綴りがあっても、JSON 文字列の中では引用符が \" に
# エスケープされるのでこの形には当たらない。
in_subagent_pattern='"agent_id"[[:space:]]*:'
[[ "$input" =~ $in_subagent_pattern ]] && exit 0

# repo_root は絶対パスなので、空・相対の file_path もこの前方一致で外れる。
file_path="$(extract file_path)"
[[ "$file_path" == "$repo_root"/* ]] || exit 0

# session_id はコマンド置換で受けず、record-firings.sh と同じく `extracted_value_of` の変数で受ける(末尾の改行を落とすと、末尾だけが
# 違う別のセッションの発火ログを読む)。
extracted_value_of session_id
session_id="$extracted_value"
[ -n "$session_id" ] || exit 0
log_file="$(firings_log_path "$session_id")"
[ -f "$log_file" ] || exit 0

flow_entry_pattern=$'\t(skill\timplementation-flow|agent\t(planner|implementer))$'
flow_exit_pattern=$'\tskill\t(harness-record|harness-growth)$'
last_flow_boundary="$(grep -E -e "$flow_entry_pattern" -e "$flow_exit_pattern" "$log_file" 2>/dev/null | tail -n 1)"
[[ "$last_flow_boundary" =~ $flow_entry_pattern ]] || exit 0

# 拒否の JSON を変数から出す理由は .claude/hooks/README.md「拒否の JSON をヒアドキュメントで出さない」。
deny_json='{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "deny",
    "permissionDecisionReason": "implementation-flow の中で、親セッションがリポジトリの中のファイルを編集しようとしています(分類: subagent-control)。implementation-flow では親は指示役で、編集は implementer が担います(implementation-flow「役割の分担」)。この Edit / Write は implementer に渡してください。"
  }
}'
printf '%s\n' "$deny_json"
exit 0
