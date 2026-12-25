#!/usr/bin/env bash
#
# 作業ツリーを書き換えるサブエージェントの実行中に、git add / commit / push を拒否する
# PreToolUse フック(matcher: Bash)。マーカーは track-verification-agent-activity.sh が置き、
# どのエージェントが対象かもそちらが持つ。
#
# test-reviewer がミューテーションを当てている最中や implementer が実装を書いている最中に
# git add が走ると、その瞬間の書き換えをコミットへ取り込んで CI が落ちる。印がある間は、呼び出し元
# (親かサブエージェントか)を問わず止める。印がいつ消えるかは track-verification-agent-activity.sh、
# 前面・背景それぞれで実行中に誰の git が走りうるかの実測は harness/case-law/process.md。
#
# CI / git hooks(層1・2)では代替できない。この競合はセッションの実行タイミングだけが原因で、
# コミット後のリポジトリの状態には痕跡が残らない。block-npx.sh と同じ「セッション中の
# 行為の禁止」であり、push の時点では代替できない
# (.claude/hooks/README.md「カバー範囲と残る穴」)。層3(ここ)止まりで、発火しない
# 実行環境では効かないことを許容する(block-npx.sh と同じ扱い)。
#
# 外部コマンドに依存しない(hook-canary.sh と同じ理由: jq の無い環境で
# フェイルオープンになるとしても、判定自体は bash の組み込みだけで完結させる)。

# 受け継いだシェルの設定を消して戻す。行の形は lib/inherited-shell-settings.sh の冒頭の「呼ぶ側との約束」、終わり方は「何もせずに終える終わり方」。
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
. "$hook_dir/lib/hook-input.sh" || exit 0

input="$(cat)"

command_text="$(extract command)"
[[ "$command_text" =~ git[[:space:]]+(add|commit|push)([[:space:]]|$) ]] || exit 0

# session_id はコマンド置換で受けず、track-verification-agent-activity.sh と同じく `extracted_value_of` の変数で受ける(末尾の改行を
# 落とすと、末尾だけが違う別のセッションの印を見る)。
extracted_value_of session_id
session_id="$extracted_value"
lock_dir="${TMPDIR:-/tmp}/tightrope-verification-agents-${session_id:-unknown}"
[ -d "$lock_dir" ] || exit 0

# 実行が異常終了して消し忘れたマーカーで恒久的にブロックし続けないよう、
# 一定時間より古いマーカーは無視する(フェイルオープン側へ倒す)。implementer だけ長いのは
# 長い実装を想定した値で(実測ではない)、1800 秒では実装の途中で git add が通りうるため。全体を
# 長くしないのは、中断で PostToolUse が来なかった検証エージェントの印まで長く git を止めるから。
#
# $1 マーカーのパス(`active.<subagent_type>.XXXXXX`)
# 出力: そのマーカーの種類の有効期間(秒)
stale_seconds_of() {
  local name="${1##*/}"
  local rest="${name#active.}"
  case "${rest%%.*}" in
    implementer) echo 7200 ;;
    *) echo 1800 ;;
  esac
}

now="$(date +%s)"
active=0
for marker in "$lock_dir"/active.*; do
  [ -e "$marker" ] || continue
  mtime="$(stat -c %Y "$marker" 2>/dev/null || stat -f %m "$marker" 2>/dev/null || printf '0')"
  if [ $(( now - mtime )) -le "$(stale_seconds_of "$marker")" ]; then
    active=$(( active + 1 ))
  fi
done

[ "$active" -gt 0 ] || exit 0

# 文字列を JSON の文字列の中身へ逃がして出す。`\` と `"` を `\\` と `\"` に、U+0001〜U+001F と U+007F を `\u00XX` に逃がす
# (U+007F は JSON が逃がしを求めない字だが、逃がしても同じ字に読まれる)。U+0000 は bash の変数に入らないので扱わない。
#
# $1 逃がす文字列
# 出力: 逃がした文字列(前後の `"` は付けない)
json_string_body_of() {
  local body="$1" code control escaped
  body="${body//\\/\\\\}"
  body="${body//\"/\\\"}"
  for code in {1..31} 127; do
    printf -v control '\\x%02x' "$code"
    printf -v control "$control"
    printf -v escaped '\\u%04x' "$code"
    body="${body//"$control"/"$escaped"}"
  done
  printf '%s' "$body"
}

# 中断で残った印を利用者が探せるよう、拒否文に印の場所を出す。session_id は extract が逃がしを戻した値で `\`・`"`・改行・
# タブなどの制御文字を含みうり、TMPDIR は制約されないので、JSON の文字列の中身へ逃がしてから埋める。
lock_dir_json="$(json_string_body_of "$lock_dir")"
reason="作業ツリーを書き換えるサブエージェントが実行中です(分類: harness。移植元の design-composer で同じ形が CI を落としています)。ミューテーション実測や実装の途中でコミットすると、その瞬間の書き換えが取り込まれます。サブエージェントの完了を待ってから git add / commit / push を実行してください。実行中の印は ${lock_dir_json}/active.* にあります。該当するサブエージェントが動いていないなら、中断で残った印です。消すかどうかは利用者に確認してください。"
printf '{\n  "hookSpecificOutput": {\n    "hookEventName": "PreToolUse",\n    "permissionDecision": "deny",\n    "permissionDecisionReason": "%s"\n  }\n}\n' "$reason"
