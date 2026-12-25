#!/usr/bin/env bash
#
# スキル・サブエージェントの発火をセッション別のログへ書き出す
# (SessionStart / PostToolUse: Skill・Task・Agent 兼用)。
#
# 対応する規約: harness-record スキル Step 1「スキル・サブエージェントの発火」。
# 記録の材料のうち発火だけは記憶(自己申告)からしか取れなかった。指摘の出どころは
# サブエージェントが見落としたことしか言えず、そもそも起動していなかったのかを
# 区別できない。発火の瞬間に機械で書き出せば、harness-record が最後にログを読むだけで済む。
# 同じログを block-parent-session-edit.sh も読み、implementation-flow の中かどうかを決める。
#
# **SessionStart でセッション見出しを先に書く。** フックはフェイルオープンかつ
# サイレント(.claude/hooks/README.md「強制力の序列」)なので、ログが空のとき
# 「起動しなかった」と「フックが発火しなかった」を区別できない。エージェントは、見出しが
# あって発火行が無いときに「本当に起動していない」と言える。スキルは、Skill ツールを通らない
# 起動だと発火行が書かれないので言い切れない(.claude/hooks/README.md「カバー範囲と残る穴」)。
# 見出しが無いログは計測対象外として扱う(読み方は harness-record スキル)。
#
# **外部コマンドに依存しない。** jq の無い環境で黙って落ちると見出しも消え、
# そのセッションは計測対象外になり、ログを読む block-parent-session-edit.sh も
# 素通りになる。jq があるだけで精度が変わる状態を作らないため、判定は bash の組み込み
# だけで完結させる(session-url-notice.sh と同じ理由)。
#
# **タブか改行を含む名前の発火と、タブか改行を含む session_id の見出しは書かない。** `extracted_value_of` は値の逃がしを戻すので、
# 名前・session_id にタブ・改行が入りうる。そのまま書くと、ログの行がタブ区切りの 3 列の形を崩す(harness-record が読む形で、
# 外へ出る区切りの行を差し込めば block-parent-session-edit.sh が親の編集を通す)。区切りになる名前はどれもタブも改行も
# 含まないので、捨てても block-parent-session-edit.sh の判定は変わらない。
#
# リポジトリ内へログを置かないのは、作業ツリーが汚れて git status・pre-push 検査の
# ノイズになる。ログはセッションと同じ寿命でよい(別セッションからの復元は
# harness-record が「不明」と書く既存の扱いのまま)ので tmp に置く。

# 受け継いだシェルの設定を消して戻す。行の形は lib/inherited-shell-settings.sh の冒頭の「呼ぶ側との約束」、終わり方は「何もせずに終える終わり方」。
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail
. "$hook_dir/lib/hook-input.sh" || exit 0
. "$hook_dir/lib/firings-log.sh" || exit 0

input="$(cat)"

# `extracted_value_of` は最初の一致を採る。PostToolUse の tool_input は tool_response より前に来るので、
# 応答本文に同名のキー文字列が含まれていても取り違えない。値はコマンド置換で受けず `extracted_value_of` の変数で受ける
# (コマンド置換は末尾の改行を落とし、末尾だけが `\n` の名前・session_id が、改行の無い別の名前・セッションに化ける)。
extracted_value_of session_id
session_id="$extracted_value"
log_file="$(firings_log_path "$session_id")"
timestamp="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || true)"

log_row_separator_pattern=$'[\t\n]'

extracted_value_of hook_event_name
event_name="$extracted_value"
if [ "$event_name" = "SessionStart" ]; then
  [[ "$session_id" =~ $log_row_separator_pattern ]] && exit 0
  printf '%s\tsession\t%s\n' "$timestamp" "${session_id:-unknown}" >> "$log_file" 2>/dev/null || true
  exit 0
fi

extracted_value_of tool_name
tool_name="$extracted_value"
case "$tool_name" in
  Skill)
    extracted_value_of skill
    fired="$extracted_value"
    kind="skill"
    ;;
  Task | Agent)
    # サブエージェントの起動。ツール名は CLI では Task、リモート実行環境では Agent
    extracted_value_of subagent_type
    fired="$extracted_value"
    kind="agent"
    ;;
  *)
    exit 0
    ;;
esac

[ -n "$fired" ] || exit 0
[[ "$fired" =~ $log_row_separator_pattern ]] && exit 0
printf '%s\t%s\t%s\n' "$timestamp" "$kind" "$fired" >> "$log_file" 2>/dev/null || true
exit 0
