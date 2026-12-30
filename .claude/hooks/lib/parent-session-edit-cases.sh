#!/usr/bin/env bash
#
# `block-parent-session-edit.sh` の判定表。発火ログを本物の `record-firings.sh` に書かせてから
# Edit / Write の PreToolUse を流し、親の編集の拒否と素通りが期待どおりかを 1 コマンドで確かめる。
#
# 使い方: bash .claude/hooks/lib/parent-session-edit-cases.sh
# 出力に `NG` が無ければ期待どおり(前提が成り立たない bash では 2 件が `skip`)。`NG` が 1 行でも出たら判定が変わっている。
#
# ログを手で書かずに `record-firings.sh` へ SessionStart と Skill / Agent の PostToolUse を流すのは、守りたいのが
# 「書く側の綴りを読む側が読める」という 2 本の間の約束だから。ログを書き足さないケースは同じセッションを
# 共有し、区切りを書くケースはそれぞれ新しいセッションにして、前のケースのログを持ち越さない。file_path は
# リポジトリのルートの下に組む(ファイルは作らない)。判定は
# `cases-report.sh` の `hook_verdict_by_permission`(一時ファイルを書けなくして走らせる 2 件は `verdict_by_permission_of`)。
#
# フックは置き場所のまま走らせる。ただし file_path を JSON の逃がしの綴りで書くケース(PE1〜PE23・PC1)のうち、ルートの名前に
# 特別な字が要るものは、その字を名前の真ん中に含む根を `$work/roots/` の下に作り(`hook_root_named`)、`cases-fixtures.sh` の
# `place_script_dir_copies` で本物の根の `.claude/hooks`・`.claude/hooks/lib` の `*.sh` を写して、写しのフックへ流す
# (`escaped_edit_verdict`。写しのフックは写しの根をリポジトリのルートと読む)。名前の末尾に置くと、根のパスを `$(...)` で受け取るときに
# 末尾の改行が落ちる。ルートの名前に特別な字が要らないものは本物のフックへ流し、PE3・PE9・PE10 は本物のルートの綴りを逃がし、PC1 は
# ルートの部分を逃がさずに後ろだけを逃がす。PE18・PE20 は戻せない逃がし(`\ud800`・`\udc00\udc00`)をルートの名前の綴りどおりに書き、
# PE21〜PE23 は UTF-8 のバイト数が変わる境界(U+0080・U+0800・U+10000)の字をルートの名前に含む。
# 入力に埋めるパスのうち TMPDIR から組んだ部分(`$work/roots`・`$TMPDIR/outside.ts`)は、受け継いだ TMPDIR が `\`・`"` を含んでも
# 入力が JSON として正しい綴りになるよう、`json_string_body_of` で逃がしてから埋める。
# PR1〜PR3 は、戻すと改行・タブになる逃がしでスキルの名前・session_id に外へ出る区切りの綴りを書き、`record-firings.sh` がそれを発火ログの
# 行として差し込まないかを、親の Edit の判定で見る。PR4 は発火ログの行の形(タブ区切りの 3 列)を、ログのパスをリテラルで組んで直接読む。
# PR5・PR6 は、スキルの名前・session_id の末尾だけを、戻すと改行になる逃がしにし、`record-firings.sh` がその改行を落として外へ出る区切りの
# 名前・別のセッションの発火ログとして読み違えないかを、親の Edit の判定で見る。
#
# 一時ファイルを書けなくして走らせる 2 件は、発火ログを書かせた後に、フックを一時ファイルを書けなくして `BASH_COMPAT=50` を
# 付けた bash(`cases-fixtures.sh` の `run_compat50_bash_with_unwritable_temp_files`)で走らせる。2 件は、同じ bash で 1 行の
# ヒアドキュメントが落ちることを先に確かめ(`heredoc_readable_in_compat50_without_temp_files`)、成り立たなければ飛ばしたことを
# `skip` の行で出す。
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1
. "$lib_dir/cases-report.sh" || exit 1
. "$lib_dir/cases-fixtures.sh" || exit 1

hook="$lib_dir/../block-parent-session-edit.sh"
record_hook="$lib_dir/../record-firings.sh"
repo_root="$(cd "$lib_dir/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

work="$(mktemp -d)" || exit 1
export TMPDIR="$work"
trap 'remove_ignoring_interrupts "$work"' EXIT

# セッションの見出しを発火ログに書かせ、続けて起動したものを順に書かせる。
#
# $1 セッション
# $2 以降 起動したもの(起動した順。`agent:<subagent_type>` はサブエージェント、それ以外はスキル)
write_firings_log() {
  local session="$1" fired
  shift
  printf '{"session_id":"%s","hook_event_name":"SessionStart"}' "$session" | bash "$record_hook"
  for fired in "$@"; do
    if [[ "$fired" == agent:* ]]; then
      printf '{"session_id":"%s","hook_event_name":"PostToolUse","tool_name":"Agent","tool_input":{"subagent_type":"%s","prompt":"x"}}' \
        "$session" "${fired#agent:}" | bash "$record_hook"
      continue
    fi
    printf '{"session_id":"%s","hook_event_name":"PostToolUse","tool_name":"Skill","tool_input":{"skill":"%s"}}' \
      "$session" "$fired" | bash "$record_hook"
  done
}

# Edit / Write の PreToolUse の入力を組む。
#
# $1 セッション
# $2 session_id と tool_input の間に挟むフィールド(`tool_name` を含み、`,` で終わる JSON)
# $3 tool_input の中身(`{` `}` を除いた JSON)
edit_input() {
  printf '{"session_id":"%s",%s"tool_input":{%s}}' "$1" "$2" "$3"
}

# Edit / Write の PreToolUse を 1 回流し、判定を返す。
#
# $1 セッション
# $2 session_id と tool_input の間に挟むフィールド(`edit_input` と同じ)
# $3 tool_input の中身(`edit_input` と同じ)
edit_verdict() {
  edit_input "$@" | hook_verdict_by_permission "$hook"
}

# 一時ファイルを書けなくして `BASH_COMPAT=50` を付けた bash(`run_compat50_bash_with_unwritable_temp_files`)で、Edit / Write の
# PreToolUse を 1 回流し、判定を返す。
# フックの標準エラーは、この判定表の標準エラーへそのまま出る。
#
# $1 セッション
# $2 session_id と tool_input の間に挟むフィールド(`edit_input` と同じ)
# $3 tool_input の中身(`edit_input` と同じ)
unwritable_edit_verdict() {
  edit_input "$@" | verdict_by_permission_of run_compat50_bash_with_unwritable_temp_files "$hook"
}

# 文字列を JSON の文字列の中身へ逃がして出す。逃がすのは `\` と `"` だけで、制御文字は逃がさない(制御文字まで逃がす同じ名前の関数は
# `block-git-during-verification-agent.sh` が持つ)。TMPDIR から組んだパスが受け継いだ TMPDIR の `\`・`"` を含んでも、入力が JSON として
# 正しい綴りになるように使う。
#
# $1 逃がす文字列
# 出力: 逃がした文字列(前後の `"` は付けない)
json_string_body_of() {
  local body="${1//\\/\\\\}"
  printf '%s' "${body//\"/\\\"}"
}

parent_edit='"hook_event_name":"PreToolUse","tool_name":"Edit",'
parent_write='"hook_event_name":"PreToolUse","tool_name":"Write",'
subagent_edit="$(subagent_call_fields Edit)"
subagent_write="$(subagent_call_fields Write)"
agent_id_only_edit='"agent_id":"ab90e859b438c06a1","hook_event_name":"PreToolUse","tool_name":"Edit",'

in_repo="$repo_root/src/parent-session-edit-probe.ts"
edit_in_repo="\"file_path\":\"$in_repo\",\"old_string\":\"a\",\"new_string\":\"b\""
write_in_repo="\"file_path\":\"$in_repo\",\"content\":\"x\""

write_firings_log s1 implementation-flow
report deny "$(edit_verdict s1 "$parent_edit" "$edit_in_repo")" "implementation-flow の中で、親がリポジトリの中のファイルを Edit すると拒否される"
report deny "$(edit_verdict s1 "$parent_write" "$write_in_repo")" "implementation-flow の中で、親がリポジトリの中のファイルを Write すると拒否される"
report pass "$(edit_verdict s1 "$subagent_edit" "$edit_in_repo")" "implementation-flow の中でも、サブエージェントの Edit は通る"
report pass "$(edit_verdict s1 "$subagent_write" "$write_in_repo")" "implementation-flow の中でも、サブエージェントの Write は通る"
report pass "$(edit_verdict s1 "$agent_id_only_edit" "$edit_in_repo")" "agent_type が無く agent_id だけが載った Edit も、サブエージェントの呼び出しとして通る"
report pass "$(edit_verdict s1 "$parent_write" "\"file_path\":\"$(json_string_body_of "$TMPDIR/outside.ts")\",\"content\":\"x\"")" "implementation-flow の中でも、親がリポジトリの外のファイルへ Write するのは通る"
report pass "$(edit_verdict s1 "$parent_write" "\"file_path\":\"$repo_root-other/x.ts\",\"content\":\"x\"")" "リポジトリのルートと同じ綴りで始まる別のフォルダへの Write は、リポジトリの外として通る"
report pass "$(edit_verdict s1 "$parent_write" '"content":"x"')" "file_path の無い入力は通る"
report pass "$(edit_verdict s1 "$parent_write" '"file_path":"","content":"x"')" "file_path が空の入力は通る"
report pass "$(edit_verdict s1 "$parent_write" '"file_path":"src/a.ts","content":"x"')" "file_path が相対パスの入力は通る"

# 設定はフックを `${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/` から呼ぶので、CLAUDE_PROJECT_DIR が空なら
# cwd からの相対パスになる。リポジトリルートに cd して `./` から呼び、その綴りでも動くことを確かめる。
relative_verdict="$(
  cd "$repo_root" || exit 1
  edit_input s1 "$parent_edit" "$edit_in_repo" | hook_verdict_by_permission ./.claude/hooks/block-parent-session-edit.sh
)"
report deny "$relative_verdict" "リポジトリルートから相対パスでフックを呼んでも、implementation-flow の中の親の Edit は拒否される"

# 上の 1 件はリポジトリルートを cwd にしているので、ルートや共有部品を cwd から辿る実装でも通る。
# 置き場所から辿っていることは、cwd をリポジトリの外(file_path が cwd の下に無い TMPDIR)にして
# フックを絶対パスで呼んで確かめる。読む側と書く側を 1 件ずつに分け、どちらが cwd に頼ったかを見分ける。
outside_cwd_verdict="$(
  cd "$TMPDIR" || exit 1
  edit_verdict s1 "$parent_edit" "$edit_in_repo"
)"
report deny "$outside_cwd_verdict" "リポジトリの外を cwd にして絶対パスでフックを呼んでも、implementation-flow の中の親の Edit は拒否される"

(
  cd "$TMPDIR" || exit 1
  write_firings_log s19 implementation-flow
)
report deny "$(edit_verdict s19 "$parent_edit" "$edit_in_repo")" "リポジトリの外を cwd にして絶対パスで発火ログを書かせても、implementation-flow の中の親の Edit は拒否される"

write_firings_log s2 implementation-flow harness-record
report pass "$(edit_verdict s2 "$parent_edit" "$edit_in_repo")" "implementation-flow の後に harness-record を起動したら、親の Edit は通る"

write_firings_log s3 implementation-flow harness-growth
report pass "$(edit_verdict s3 "$parent_edit" "$edit_in_repo")" "implementation-flow の後に harness-growth を起動したら、親の Edit は通る"

write_firings_log s4 harness-record implementation-flow
report deny "$(edit_verdict s4 "$parent_edit" "$edit_in_repo")" "harness-record の後に implementation-flow を起動したら、親の Edit は拒否される"

write_firings_log s5 implementation-flow claim-verification pr-explain
report deny "$(edit_verdict s5 "$parent_edit" "$edit_in_repo")" "implementation-flow の後に区切りでないスキルを起動しても、親の Edit は拒否され続ける"

write_firings_log s6 implementation-flow harness-record claim-verification
report pass "$(edit_verdict s6 "$parent_edit" "$edit_in_repo")" "harness-record の後に区切りでないスキルを起動しても、親の Edit は通り続ける"

report pass "$(edit_verdict s7 "$parent_edit" "$edit_in_repo")" "発火ログが無いセッションでは、親の Edit は通る"

write_firings_log s8
report pass "$(edit_verdict s8 "$parent_edit" "$edit_in_repo")" "発火ログが見出しだけのセッションでは、親の Edit は通る"

write_firings_log s9 implementation-flow
write_firings_log s10
report pass "$(edit_verdict s10 "$parent_edit" "$edit_in_repo")" "別のセッションで implementation-flow を起動していても、このセッションの親の Edit は通る"

write_firings_log s11 implementation-flow
report deny "$(edit_verdict s11 "$parent_write" "\"file_path\":\"$in_repo\",\"content\":\"{\\\"agent_id\\\":\\\"x\\\"}\"")" "Write の content に agent_id の綴りがあっても、親の Write は拒否される"
report deny "$(edit_verdict s11 "$parent_edit" "\"file_path\":\"$in_repo\",\"old_string\":\"a\",\"new_string\":\"{\\\"agent_id\\\":\\\"x\\\"}\"")" "Edit の new_string に agent_id の綴りがあっても、親の Edit は拒否される"
report deny "$(edit_verdict s11 "$parent_edit" "\"file_path\":\"$in_repo\",\"old_string\":\"{\\\"agent_id\\\":\\\"x\\\"}\",\"new_string\":\"b\"")" "Edit の old_string に agent_id の綴りがあっても、親の Edit は拒否される"

write_firings_log s12 x-implementation-flow
report pass "$(edit_verdict s12 "$parent_edit" "$edit_in_repo")" "名前が implementation-flow で終わるだけの別のスキルは区切りにならず、親の Edit は通る"

write_firings_log s13 agent:planner
report deny "$(edit_verdict s13 "$parent_edit" "$edit_in_repo")" "planner を起動した後は、implementation-flow のスキルの起動が無くても親の Edit は拒否される"

write_firings_log s14 agent:implementer
report deny "$(edit_verdict s14 "$parent_edit" "$edit_in_repo")" "implementer を起動した後は、implementation-flow のスキルの起動が無くても親の Edit は拒否される"

write_firings_log s15 agent:planner harness-record
report pass "$(edit_verdict s15 "$parent_edit" "$edit_in_repo")" "planner の後に harness-record を起動したら、親の Edit は通る"

write_firings_log s16 harness-record agent:implementer
report deny "$(edit_verdict s16 "$parent_edit" "$edit_in_repo")" "harness-record の後に implementer を起動したら、親の Edit は拒否される"

write_firings_log s17 agent:x-planner agent:x-implementer
report pass "$(edit_verdict s17 "$parent_edit" "$edit_in_repo")" "名前が planner / implementer で終わるだけの別のエージェントは区切りにならず、親の Edit は通る"

# s12 / s17 の対で、後ろに付いた綴りを見る。
write_firings_log s20 implementation-flow-x
report pass "$(edit_verdict s20 "$parent_edit" "$edit_in_repo")" "名前が implementation-flow で始まるだけの別のスキルは区切りにならず、親の Edit は通る"

write_firings_log s21 agent:planner-x agent:implementer-x
report pass "$(edit_verdict s21 "$parent_edit" "$edit_in_repo")" "名前が planner / implementer で始まるだけの別のエージェントは区切りにならず、親の Edit は通る"

write_firings_log s22 implementation-flow harness-record-x harness-growth-x
report deny "$(edit_verdict s22 "$parent_edit" "$edit_in_repo")" "名前が harness-record / harness-growth で始まるだけの別のスキルは外へ出る区切りにならず、親の Edit は拒否され続ける"

write_firings_log s18 agent:plan-reviewer agent:test-reviewer agent:Explore
report pass "$(edit_verdict s18 "$parent_edit" "$edit_in_repo")" "planner / implementer 以外のエージェントを起動しただけでは、親の Edit は通る"

write_firings_log s23 implementation-flow
write_firings_log s24 implementation-flow harness-record
unwritable_deny_label='一時ファイルを書けず、小さなヒアドキュメントも一時ファイルに書く bash でも、implementation-flow の中の親の Edit は拒否される'
unwritable_pass_label='一時ファイルを書けず、小さなヒアドキュメントも一時ファイルに書く bash でも、implementation-flow の後に harness-record を起動したら、親の Edit は通る'
if heredoc_readable_in_compat50_without_temp_files; then
  report_skipped_cases '一時ファイルを書けなくして BASH_COMPAT=50 を付けた bash で、1 行のヒアドキュメントが落ちる、が成り立たない' \
    "$unwritable_deny_label" "$unwritable_pass_label"
else
  report deny "$(unwritable_edit_verdict s23 "$parent_edit" "$edit_in_repo")" "$unwritable_deny_label"
  report pass "$(unwritable_edit_verdict s24 "$parent_edit" "$edit_in_repo")" "$unwritable_pass_label"
fi

# session_id の無い入力のログは、書く側では `unknown` のパスに落ちる。そこに区切りがあっても読まない。
write_firings_log unknown implementation-flow
report pass "$(printf '{%s"tool_input":{%s}}' "$parent_edit" "$edit_in_repo" | hook_verdict_by_permission "$hook")" "session_id の無い入力は通る"

# 拒否文は implementer へ渡すことだけを伝え、区切りになるスキルの名前を出さない。
reason_mentions_harness_skill=no
[[ "$(edit_input s1 "$parent_edit" "$edit_in_repo" | bash "$hook")" == *harness-* ]] && reason_mentions_harness_skill=yes
report no "$reason_mentions_harness_skill" "拒否文に、区切りになるスキル(harness-)の名前が出ない"

# 名前に特別な字を含む根を `$work/roots/` の下に作り、本物の根の `.claude/hooks`・`.claude/hooks/lib` の `*.sh` を同じ根からのパスへ写す。
#
# $1 根の名前(`$(...)` で受け取ると末尾の改行が落ちるので、特別な字は真ん中に置く)
# 出力: 写した根のパス。写せなければ何も出さずに 1 を返す
hook_root_named() {
  local root="$work/roots/$1"
  place_script_dir_copies "$repo_root" "$root" .claude/hooks .claude/hooks/lib || return 1
  printf '%s' "$root"
}

# 根の `block-parent-session-edit.sh` へ、implementation-flow の中(セッション s25)の親の Edit の PreToolUse を 1 回流し、判定を返す。
#
# $1 根(`hook_root_named` の出力か、本物のリポジトリのルート)
# $2 file_path の JSON の文字列の中身の綴り(逃がしを含めて、そのまま入力へ入れる)
escaped_edit_verdict() {
  edit_input s25 "$parent_edit" "\"file_path\":\"$2\",\"old_string\":\"a\",\"new_string\":\"b\"" |
    hook_verdict_by_permission "$1/.claude/hooks/block-parent-session-edit.sh"
}

# 発火ログの行の形を答えにする。
#
# $1 発火ログのパス
# 出力: `3 列でない行=<数>`(タブ区切りの 3 列でない行の数)。ログが無ければ `ログが無い`、3 列の行が 1 行も無ければ `3 列の行が無い`
firings_log_shape_of() {
  local row three_column_rows=0 other_rows=0
  local three_column_pattern=$'^[^\t]*\t[^\t]*\t[^\t]*$'
  if [ ! -f "$1" ]; then
    echo 'ログが無い'
    return 0
  fi
  while IFS= read -r row || [ -n "$row" ]; do
    if [[ "$row" =~ $three_column_pattern ]]; then
      three_column_rows=$((three_column_rows + 1))
      continue
    fi
    other_rows=$((other_rows + 1))
  done <"$1"
  if [ "$three_column_rows" -eq 0 ]; then
    echo '3 列の行が無い'
    return 0
  fi
  echo "3 列でない行=$other_rows"
}

write_firings_log s25 implementation-flow
escaped_path_tail='\/src\/probe.ts'
escaped_roots="$(json_string_body_of "$work/roots")"

root="$(hook_root_named 'pe1"x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe1\\\"x/src/probe.ts")" \
  'PE1 ルートの名前が " を含み、file_path でそれを \" と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named 'pe2\x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe2\\\\x/src/probe.ts")" \
  'PE2 ルートの名前が \ を含み、file_path でそれを \\ と逃がしても、implementation-flow の中の親の Edit は拒否される'

report deny "$(escaped_edit_verdict "$repo_root" "${repo_root//\//\\/}$escaped_path_tail")" \
  'PE3 file_path の / をすべて \/ と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe4\bx')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe4\\bx/src/probe.ts")" \
  'PE4 ルートの名前がバックスペースを含み、file_path でそれを \b と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe5\fx')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe5\\fx/src/probe.ts")" \
  'PE5 ルートの名前が改ページを含み、file_path でそれを \f と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe6\nx')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe6\\nx/src/probe.ts")" \
  'PE6 ルートの名前が改行を含み、file_path でそれを \n と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe7\rx')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe7\\rx/src/probe.ts")" \
  'PE7 ルートの名前が復帰を含み、file_path でそれを \r と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe8\tx')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe8\\tx/src/probe.ts")" \
  'PE8 ルートの名前がタブを含み、file_path でそれを \t と逃がしても、implementation-flow の中の親の Edit は拒否される'

report deny "$(escaped_edit_verdict "$repo_root" "${in_repo//\//\\u002f}")" \
  'PE9 file_path の / をすべて \u002f と逃がしても、implementation-flow の中の親の Edit は拒否される'

report deny "$(escaped_edit_verdict "$repo_root" "${in_repo//\//\\u002F}")" \
  'PE10 file_path の / をすべて大文字の 16 進の \u002F と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe11\001x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe11\\u0001x/src/probe.ts")" \
  'PE11 ルートの名前が U+0001 を含み、file_path でそれを \u0001 と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe12\xc3\xa9x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe12\\u00e9x/src/probe.ts")" \
  'PE12 ルートの名前が é を含み、file_path でそれを \u00e9 と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe13\xe3\x81\x82x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe13\\u3042x/src/probe.ts")" \
  'PE13 ルートの名前が あ を含み、file_path でそれを \u3042 と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe14\xf0\x9f\x98\x80x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe14\\ud83d\\ude00x/src/probe.ts")" \
  'PE14 ルートの名前が U+1F600 を含み、file_path でそれをサロゲートの対 \ud83d\ude00 と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named 'pe15\u002fx')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe15\\\\u002fx/src/probe.ts")" \
  'PE15 ルートの名前が \u002f の 6 字を含み、file_path でそれを \\u002f と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named 'pe16\nx')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe16\\\\nx/src/probe.ts")" \
  'PE16 ルートの名前が \n の 2 字を含み、file_path でそれを \\n と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe17\xef\xbc\x81x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe17\\uff01x/src/probe.ts")" \
  'PE17 ルートの名前が全角の ！ を含み、file_path でそれを \uff01 と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named 'pe18\ud800x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe18\\ud800x/src/probe.ts")" \
  'PE18 ルートの名前が \ud800 の 6 字を含み、file_path でも対にならないサロゲートの \ud800 と書くと、字のまま残って implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named 'pe19&x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe19\\u0026x/src/probe.ts")" \
  'PE19 ルートの名前が & を含み、file_path でそれを \u0026 と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named 'pe20\udc00\udc00x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe20\\udc00\\udc00x/src/probe.ts")" \
  'PE20 ルートの名前が \udc00\udc00 の 12 字を含み、file_path でも低サロゲートが 2 つ並ぶ \udc00\udc00 と書くと、1 字にまとまらず字のまま残って implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe21\xc2\x80x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe21\\u0080x/src/probe.ts")" \
  'PE21 ルートの名前が 2 バイトの UTF-8 で最小の U+0080 を含み、file_path でそれを \u0080 と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe22\xe0\xa0\x80x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe22\\u0800x/src/probe.ts")" \
  'PE22 ルートの名前が 3 バイトの UTF-8 で最小の U+0800 を含み、file_path でそれを \u0800 と逃がしても、implementation-flow の中の親の Edit は拒否される'

root="$(hook_root_named $'pe23\xf0\x90\x80\x80x')" || exit 1
report deny "$(escaped_edit_verdict "$root" "$escaped_roots/pe23\\ud800\\udc00x/src/probe.ts")" \
  'PE23 ルートの名前が 4 バイトの UTF-8 で最小の U+10000 を含み、file_path でそれをサロゲートの対 \ud800\udc00 と逃がしても、implementation-flow の中の親の Edit は拒否される'

report pass "$(escaped_edit_verdict "$repo_root" "$repo_root\\u002dother/x.ts")" \
  'PC1 file_path の \u002d を戻すとリポジトリのルートと同じ綴りで始まる別のフォルダになるなら、親の Edit は通る'

outside_file_path_json="{\"file_path\":\"$(json_string_body_of "$TMPDIR/outside.ts")\"}"
report deny "$(edit_verdict s25 "$parent_write" "\"content\":\"$(json_string_body_of "$outside_file_path_json")\",\"file_path\":\"$in_repo\"")" \
  'PC2 file_path より前の content にリポジトリの外を指す \"file_path\" の綴りがあっても、implementation-flow の中の親の Write は拒否される'

write_firings_log s26 implementation-flow 'pr1\n2026-01-01T00:00:00Z\tskill\tharness-record'
report deny "$(edit_verdict s26 "$parent_edit" "$edit_in_repo")" \
  'PR1 implementation-flow の後に、名前に \n と外へ出る区切りの綴りを持つスキルを起動しても、親の Edit は拒否され続ける'

write_firings_log s27 implementation-flow 'pr2\tskill\tharness-record'
report deny "$(edit_verdict s27 "$parent_edit" "$edit_in_repo")" \
  'PR2 implementation-flow の後に、名前に \t と外へ出る区切りの綴りを持つスキルを起動しても、親の Edit は拒否され続ける'

escaped_session='s28\n2026-01-01T00:00:00Z\tskill\tharness-record'
write_firings_log "$escaped_session" implementation-flow
printf '{"session_id":"%s","hook_event_name":"SessionStart"}' "$escaped_session" | bash "$record_hook"
report deny "$(edit_verdict "$escaped_session" "$parent_edit" "$edit_in_repo")" \
  'PR3 session_id に \n と外へ出る区切りの綴りを持つセッションで、implementation-flow の後に SessionStart がもう 1 度来ても、親の Edit は拒否され続ける'

write_firings_log s29 claim-verification 'pr4\nx'
report '3 列でない行=0' "$(firings_log_shape_of "$TMPDIR/tightrope-firings-s29.log")" \
  'PR4 名前に \n を含むスキルを起動しても、発火ログにタブ区切りの 3 列でない行ができない'

write_firings_log s30 implementation-flow 'harness-record\n'
report deny "$(edit_verdict s30 "$parent_edit" "$edit_in_repo")" \
  'PR5 implementation-flow の後に、外へ出る区切りの名前の末尾だけに \n を足した名前のスキルを起動しても、親の Edit は拒否され続ける'

write_firings_log 's31\n' implementation-flow
write_firings_log s31 harness-record
report deny "$(edit_verdict 's31\n' "$parent_edit" "$edit_in_repo")" \
  'PR6 session_id の末尾だけが \n のセッションで implementation-flow を起動した後、末尾の \n だけが違うセッションが外へ出る区切りのスキルを起動しても、親の Edit は拒否され続ける'

exit "$cases_failed"
