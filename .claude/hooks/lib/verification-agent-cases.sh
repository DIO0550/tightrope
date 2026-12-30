#!/usr/bin/env bash
#
# 作業ツリーを書き換えるサブエージェントの実行中フラグの判定表。
# `track-verification-agent-activity.sh` と `block-git-during-verification-agent.sh` へ
# Task/Agent と git の呼び出しを順に流し、起動の拒否と git 操作の拒否(拒否文に載る印の場所を
# 含む)が期待どおりかを 1 コマンドで確かめる。
#
# 使い方: bash .claude/hooks/lib/verification-agent-cases.sh
# 出力に `NG` が無ければ期待どおり(前提が成り立たない bash では、前提ごとに 2 件、VA13 の前提では 1 件が `skip`)。`NG` が 1 行でも出たら判定が変わっている。
#
# 2 本を通しで流すのは、守りたいのが片方の判定ではなく「印が残っている間だけ git 操作が
# 止まる」という 2 本の間の約束だから。ケースごとに一時の TMPDIR と session_id を分け、
# 前のケースの印を持ち越さない。
#
# VA1〜VA12 は、command・session_id を JSON の逃がし(`\"`・`\n`・`\t`・`\r`・`\b`・`\u0001`・`\u001f`、戻せない `\q`・`\uzzzz`・
# `\u009 `・`\u0000`・対にならないサロゲート・値の末尾の `\u`)の綴りで書き、2 本が逃がしを戻した値で判定し、戻した session_id を埋めた
# 拒否文も JSON として読めるかを見る。VA12 は、値の `*` に当たるファイルを TMPDIR の下に置き、そこをカレントにして流す。VA13 は、
# `LC_ALL=C.UTF-8` の下で多バイトの字と逃がしを多く含む値を `timeout` を付けて流し、決めた秒数のうちに拒否が返るかを見る。
# `LC_ALL=C.UTF-8` を付けた bash が多バイトの字を 1 字と数えない・`timeout` が無いなら、飛ばしたことを `skip` の行で出す。
# VA14〜VA18 は、session_id・subagent_type・tool_name・hook_event_name の値の末尾を `\n` と逃がした改行にし、2 本が末尾の改行を
# 落とさずに判定するかを、同じ入力で末尾の改行が無いときの判定と対にして見る。
#
# 判定は `cases-report.sh` の `hook_verdict_by_permission`(一時ファイルを書けなくして走らせる 2 件は `verdict_by_permission_of`)。
# カレントディレクトリのファイルを消さないかを見る 1 件だけは、そのファイルが残ったか(`kept` / `removed`)を判定にする。
# 一時ファイルを書けなくして走らせる 2 件は、Task/Agent のフックを一時ファイルを書けなくして `BASH_COMPAT=50` を付けた bash
# (`cases-fixtures.sh` の `run_compat50_bash_with_unwritable_temp_files`)で走らせる。2 件は、同じ bash で 1 行のヒアドキュメントが
# 落ちることを先に確かめ(`heredoc_readable_in_compat50_without_temp_files`)、成り立たなければ飛ばしたことを `skip` の行で出す。
# 受け継いだ nullglob の下で走らせる 2 件は、Task/Agent のフックを環境に `BASHOPTS=nullglob` を付けた bash で、TMPDIR の下に作った
# ディレクトリをカレントにして走らせる。2 件は、その bash が nullglob を立てて走ることを先に確かめ(`cases-fixtures.sh` の
# `shell_option_inherited_from_bashopts`)、成り立たなければ飛ばしたことを `skip` の行で出す。
#
# **Agent / Task の入力は Agent ツールの引数名に合わせて組んだもので、実物の PreToolUse から写していない。**
# Claude Code が `tool_input` に `run_in_background` を載せるかは、この表では確かめられない。
# サブエージェントの中の Bash 呼び出しだけは、実物の入力が持つ `agent_id` / `agent_type` を載せて流す。
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1
. "$lib_dir/cases-report.sh" || exit 1
. "$lib_dir/cases-fixtures.sh" || exit 1

track_hook="$lib_dir/../track-verification-agent-activity.sh"
block_hook="$lib_dir/../block-git-during-verification-agent.sh"

work="$(mktemp -d)" || exit 1
export TMPDIR="$work"
trap 'remove_ignoring_interrupts "$work"' EXIT

# Task/Agent のフックへ流す 1 回分の呼び出しの入力を組む。ツール名は `TOOL_NAME` で
# 差し替えられる(既定は Agent)。
#
# $1 セッション(ケースごとに分ける)
# $2 `PreToolUse` / `PostToolUse`
# $3 tool_input の中身(`{` `}` を除いた JSON)
agent_input() {
  local session="$1" event="$2" tool_input="$3" tool_name="${TOOL_NAME:-Agent}"
  printf '{"session_id":"%s","hook_event_name":"%s","tool_name":"%s","tool_input":{%s}}' \
    "$session" "$event" "$tool_name" "$tool_input"
}

# Task/Agent のフックへ 1 回分の呼び出しを流し、判定を返す。
#
# $1 セッション(`agent_input` と同じ)
# $2 `PreToolUse` / `PostToolUse`
# $3 tool_input の中身(`agent_input` と同じ)
agent_verdict() {
  agent_input "$@" | hook_verdict_by_permission "$track_hook"
}

# 一時ファイルを書けなくして `BASH_COMPAT=50` を付けた bash(`run_compat50_bash_with_unwritable_temp_files`)で、Task/Agent の
# フックへ 1 回分の呼び出しを流し、判定を返す。
# フックの標準エラーは、この判定表の標準エラーへそのまま出る。
#
# $1 セッション(`agent_input` と同じ)
# $2 `PreToolUse` / `PostToolUse`
# $3 tool_input の中身(`agent_input` と同じ)
unwritable_agent_verdict() {
  agent_input "$@" | verdict_by_permission_of run_compat50_bash_with_unwritable_temp_files "$track_hook"
}

# 環境に `BASHOPTS=nullglob` を付けた bash で、Task/Agent のフックへ 1 回分の呼び出しを流す。フックの標準出力は捨てる。
# フックはカレントディレクトリで走る。
#
# $1 セッション(`agent_input` と同じ)
# $2 `PreToolUse` / `PostToolUse`
# $3 tool_input の中身(`agent_input` と同じ)
nullglob_agent_call() {
  agent_input "$@" | env BASHOPTS=nullglob bash "$track_hook" >/dev/null
}

# git コマンドを書いた Bash の呼び出しの入力を組む。
#
# $1 セッション
# $2 コマンド(省くと `git add src`)
# $3 session_id と tool_input の間に挟むフィールド(`,` で終わる JSON。省くと何も挟まない)
git_input() {
  printf '{"session_id":"%s",%s"tool_input":{"command":"%s"}}' "$1" "${3:-}" "${2:-git add src}"
}

# git コマンドを書いた Bash の呼び出しを流し、判定を返す(git は実行しない)。
#
# $1 セッション
# $2 コマンド(省くと `git add src`)
# $3 session_id と tool_input の間に挟むフィールド(`git_input` と同じ)
git_verdict() {
  git_input "$@" | hook_verdict_by_permission "$block_hook"
}

# セッションの印をすべて指定した秒数だけ前の時刻へ戻す。印の有効期間(種類ごとに違う)を
# 確かめるため。`date -d @` は GNU、`date -r` は BSD の綴り。
#
# $1 セッション
# $2 戻す秒数
backdate_markers() {
  local then stamp
  then=$(( $(date +%s) - $2 ))
  stamp="$(date -d "@$then" +%Y%m%d%H%M.%S 2>/dev/null || date -r "$then" +%Y%m%d%H%M.%S)"
  touch -t "$stamp" "$TMPDIR/tightrope-verification-agents-$1"/active.*
}

# セッションの印のディレクトリに、`mktemp` が作る名前と同じ形(`active.<種類>.<6 文字>`)の印を、後ろの 6 文字を決めて置く。
#
# $1 セッション
# $2 サブエージェントの種類
# $3 名前の後ろの 6 文字
place_marker() {
  local dir="$TMPDIR/tightrope-verification-agents-$1"
  mkdir -p "$dir" && : >"$dir/active.$2.$3"
}

foreground_test_reviewer='"subagent_type":"test-reviewer","prompt":"x"'
foreground_plan_reviewer='"subagent_type":"plan-reviewer","prompt":"x"'
background_test_reviewer='"subagent_type":"test-reviewer","prompt":"x","run_in_background":true'
background_plan_reviewer='"subagent_type":"plan-reviewer","prompt":"x","run_in_background":true'
foreground_implementer='"subagent_type":"implementer","prompt":"x"'
background_implementer='"subagent_type":"implementer","prompt":"x","run_in_background":true'

# test-reviewer の印を、1 時間前の古い印と今の新しい印の 2 つ置き、test-reviewer の PostToolUse を流してから、git add の判定を返す。
# 名前の後ろの 6 文字で、2 つの印がグロブで並ぶ順を決める。
#
# $1 セッション
# $2 古い印の名前の後ろの 6 文字
# $3 新しい印の名前の後ろの 6 文字
two_test_reviewer_markers_verdict() {
  place_marker "$1" test-reviewer "$2" || return 1
  backdate_markers "$1" 3600
  place_marker "$1" test-reviewer "$3" || return 1
  agent_verdict "$1" PostToolUse "$foreground_test_reviewer" >/dev/null
  git_verdict "$1"
}

agent_verdict s1 PreToolUse "$foreground_test_reviewer" >/dev/null
report deny "$(git_verdict s1)" "前面で起動した test-reviewer の実行中は git add が拒否される"

report deny "$(git_verdict s1 'git commit -m x')" "前面で起動した test-reviewer の実行中は git commit が拒否される"
report deny "$(git_verdict s1 'git push')" "前面で起動した test-reviewer の実行中は git push が拒否される"

agent_verdict s2 PreToolUse "$foreground_plan_reviewer" >/dev/null
report deny "$(git_verdict s2)" "前面で起動した plan-reviewer の実行中は git add が拒否される"

TOOL_NAME=Task agent_verdict s3 PreToolUse "$foreground_test_reviewer" >/dev/null
report deny "$(git_verdict s3)" "ツール名が Task でも、前面で起動した test-reviewer の実行中は git add が拒否される"

agent_verdict s4 PreToolUse "$foreground_test_reviewer" >/dev/null
agent_verdict s4 PostToolUse "$foreground_test_reviewer" >/dev/null
report pass "$(git_verdict s4)" "前面で起動した test-reviewer が終わると git add が通る"

report deny "$(agent_verdict s5 PreToolUse "$background_test_reviewer")" "run_in_background: true を明示した test-reviewer は起動が拒否される"
report deny "$(agent_verdict s6 PreToolUse "$background_plan_reviewer")" "run_in_background: true を明示した plan-reviewer は起動が拒否される"
report deny "$(TOOL_NAME=Task agent_verdict s7 PreToolUse "$background_test_reviewer")" "ツール名が Task でも、run_in_background: true を明示した test-reviewer は起動が拒否される"
report deny "$(agent_verdict s8 PreToolUse '"subagent_type":"test-reviewer","prompt":"x","run_in_background": true')" "キーと値の間に空白があっても、背景起動は拒否される"

agent_verdict s9 PreToolUse "$background_test_reviewer" >/dev/null
report pass "$(git_verdict s9)" "背景起動が拒否されたときは印が残らず、git add は止まらない"

agent_verdict s10 PreToolUse "$foreground_test_reviewer" >/dev/null
agent_verdict s10 PreToolUse "$background_plan_reviewer" >/dev/null
report deny "$(git_verdict s10)" "前面の test-reviewer の実行中に背景の plan-reviewer が拒否されても、git add は拒否され続ける"

agent_verdict s14 PreToolUse "$foreground_test_reviewer" >/dev/null
report pass "$(agent_verdict s14 PostToolUse "$background_test_reviewer")" "PostToolUse では、背景起動の入力でも拒否を返さない"
report pass "$(git_verdict s14)" "PostToolUse では、背景起動の入力でも印を消す"

agent_verdict s15 PreToolUse "$foreground_implementer" >/dev/null
report deny "$(git_verdict s15)" "前面で起動した implementer の実行中は git add が拒否される"

agent_verdict s16 PreToolUse "$foreground_implementer" >/dev/null
agent_verdict s16 PostToolUse "$foreground_implementer" >/dev/null
report pass "$(git_verdict s16)" "前面で起動した implementer が終わると git add が通る"

report deny "$(agent_verdict s17 PreToolUse "$background_implementer")" "run_in_background: true を明示した implementer は起動が拒否される"

in_subagent_fields="$(subagent_call_fields Bash)"
agent_verdict s26 PreToolUse "$foreground_implementer" >/dev/null
report deny "$(git_verdict s26 'git add --dry-run -- README.md' "$in_subagent_fields")" "implementer の実行中は、サブエージェントの中から呼んだ git add も拒否される"

# 設定は 2 本を `${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/` から呼ぶので、CLAUDE_PROJECT_DIR が空なら
# cwd からの相対パスになる。リポジトリルートに cd して `./` から呼び、その綴りでも動くことを確かめる。
repo_root="$(cd "$lib_dir/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"
relative_git_verdict="$(
  cd "$repo_root" || exit 1
  printf '{"session_id":"s27","hook_event_name":"PreToolUse","tool_name":"Agent","tool_input":{%s}}' "$foreground_test_reviewer" \
    | bash ./.claude/hooks/track-verification-agent-activity.sh >/dev/null
  git_input s27 | hook_verdict_by_permission ./.claude/hooks/block-git-during-verification-agent.sh
)"
report deny "$relative_git_verdict" "リポジトリルートから相対パスで 2 本を呼んでも、前面で起動した test-reviewer の実行中は git add が拒否される"

# 上の 1 件はリポジトリルートを cwd にしているので、共有部品を cwd から辿る実装でも通る。置き場所から
# 辿っていることは、cwd をリポジトリの外(TMPDIR)にして 2 本を絶対パスで呼んで確かめる。
outside_cwd_git_verdict="$(
  cd "$TMPDIR" || exit 1
  agent_verdict s28 PreToolUse "$foreground_test_reviewer" >/dev/null
  git_verdict s28
)"
report deny "$outside_cwd_git_verdict" "リポジトリの外を cwd にして絶対パスで 2 本を呼んでも、前面で起動した test-reviewer の実行中は git add が拒否される"

nullglob_kept_label='受け継いだ nullglob の下でも、印の無い PostToolUse はカレントディレクトリのファイルを消さない'
nullglob_marker_label='受け継いだ nullglob の下でも、PreToolUse の後は印が残って git add が拒否され、PostToolUse がその印を消すと git add が通る'
if shell_option_inherited_from_bashopts nullglob; then
  kept_file_state="$(
    fixture="$(mktemp -d)" || exit 1
    : >"$fixture/kept-file" || exit 1
    cd "$fixture" || exit 1
    nullglob_agent_call s31 PostToolUse "$foreground_test_reviewer"
    state=removed
    [ -e kept-file ] && state=kept
    echo "$state"
  )"
  report kept "$kept_file_state" "$nullglob_kept_label"
  nullglob_marker_verdicts="$(
    fixture="$(mktemp -d)" || exit 1
    cd "$fixture" || exit 1
    nullglob_agent_call s32 PreToolUse "$foreground_test_reviewer"
    running_verdict="$(git_verdict s32)"
    nullglob_agent_call s32 PostToolUse "$foreground_test_reviewer"
    echo "$running_verdict $(git_verdict s32)"
  )"
  report 'deny pass' "$nullglob_marker_verdicts" "$nullglob_marker_label"
else
  report_skipped_bashopts_cases nullglob "$nullglob_kept_label" "$nullglob_marker_label"
fi

# 残った印の種類は有効期間でしか外から見えないので、最後に印を古くして見分ける。implementer の印を
# 先に古くしておくのは、種類を問わず最も古い印を消す実装だと implementer の印が消えるようにするため。
agent_verdict s18 PreToolUse "$foreground_implementer" >/dev/null
backdate_markers s18 3600
agent_verdict s18 PreToolUse "$foreground_test_reviewer" >/dev/null
agent_verdict s18 PostToolUse "$foreground_test_reviewer" >/dev/null
backdate_markers s18 3600
report deny "$(git_verdict s18)" "test-reviewer が終わって消えるのは test-reviewer の印で、先に起動した implementer の印は残る"

agent_verdict s19 PreToolUse "$foreground_implementer" >/dev/null
backdate_markers s19 3600
report deny "$(git_verdict s19)" "implementer の印は 1 時間たっても有効で、git add が拒否される"

agent_verdict s20 PreToolUse "$foreground_test_reviewer" >/dev/null
backdate_markers s20 3600
report pass "$(git_verdict s20)" "test-reviewer の印は 1 時間たつと古い印として無視され、git add が通る"

# 逆の起動順。種類を問わず最も新しい印を消す実装だと implementer の印が消え、残った test-reviewer の
# 印が 1 時間たって無視されて git add が通る。test-reviewer の印を先に古くするのは、どちらが新しいかを
# 作成時刻の細かさに頼らないため。
agent_verdict s22 PreToolUse "$foreground_test_reviewer" >/dev/null
backdate_markers s22 3600
agent_verdict s22 PreToolUse "$foreground_implementer" >/dev/null
agent_verdict s22 PostToolUse "$foreground_test_reviewer" >/dev/null
backdate_markers s22 3600
report deny "$(git_verdict s22)" "test-reviewer が終わって消えるのは test-reviewer の印で、後から起動した implementer の印は残る"

agent_verdict s23 PreToolUse "$foreground_test_reviewer" >/dev/null
agent_verdict s23 PreToolUse "$foreground_test_reviewer" >/dev/null
agent_verdict s23 PostToolUse "$foreground_test_reviewer" >/dev/null
report deny "$(git_verdict s23)" "test-reviewer を 2 件起動して 1 件だけ終わっても、残る 1 件の実行中は git add が拒否される"

report deny "$(two_test_reviewer_markers_verdict s33 aaaaaa zzzzzz)" \
  "test-reviewer の印が 2 つあり、古い印がグロブの順で先にあるとき、消えるのは古いほうで、新しい印の実行中は git add が拒否される"
report deny "$(two_test_reviewer_markers_verdict s34 zzzzzz aaaaaa)" \
  "test-reviewer の印が 2 つあり、古い印がグロブの順で後にあるとき、消えるのは古いほうで、新しい印の実行中は git add が拒否される"

agent_verdict s24 PreToolUse "$foreground_implementer" >/dev/null
backdate_markers s24 10800
report pass "$(git_verdict s24)" "implementer の印は 3 時間たつと古い印として無視され、git add が通る"

# 印の場所は拒否文(JSON の文字列)へ埋まるので、`"` と `\` を含む TMPDIR で綴りを見る。TMPDIR は
# この 2 回の呼び出しだけ差し替え、他のケースの印と同じ場所に置かない。
quoted_tmpdir="$TMPDIR/q\"x\\y"
mkdir -p "$quoted_tmpdir"
TMPDIR="$quoted_tmpdir" agent_verdict s25 PreToolUse "$foreground_test_reviewer" >/dev/null
escaped_marker_location='q\"x\\y/tightrope-verification-agents-s25/active.*'
quoted_output="$(git_input s25 | TMPDIR="$quoted_tmpdir" bash "$block_hook")"
marker_location_in_reason=missing
if [[ "$quoted_output" == *"$escaped_marker_location"* ]]; then
  marker_location_in_reason=escaped
fi
report escaped "$marker_location_in_reason" "TMPDIR に \" と \\ が入っていても、拒否文の印の場所は JSON の文字列としてエスケープされる"

# 印を消す側が印の場所を空白で切らないかを、空白を含む TMPDIR で PreToolUse から PostToolUse まで流し、PreToolUse の後と
# PostToolUse の後の git add の判定の対で見る。TMPDIR はこのケースの呼び出しだけ差し替える。
blank_tmpdir="$TMPDIR/b l a n k"
mkdir -p "$blank_tmpdir"
TMPDIR="$blank_tmpdir" agent_verdict s35 PreToolUse "$foreground_test_reviewer" >/dev/null
blank_running_verdict="$(TMPDIR="$blank_tmpdir" git_verdict s35)"
TMPDIR="$blank_tmpdir" agent_verdict s35 PostToolUse "$foreground_test_reviewer" >/dev/null
report 'deny pass' "$blank_running_verdict $(TMPDIR="$blank_tmpdir" git_verdict s35)" \
  "TMPDIR に空白が入っていても、前面で起動した test-reviewer の実行中は git add が拒否され、終わると通る"

unwritable_deny_label='一時ファイルを書けず、小さなヒアドキュメントも一時ファイルに書く bash でも、run_in_background: true を明示した implementer は起動が拒否される'
unwritable_pass_label='一時ファイルを書けず、小さなヒアドキュメントも一時ファイルに書く bash でも、前面で起動した implementer は拒否されない'
if heredoc_readable_in_compat50_without_temp_files; then
  report_skipped_cases '一時ファイルを書けなくして BASH_COMPAT=50 を付けた bash で、1 行のヒアドキュメントが落ちる、が成り立たない' \
    "$unwritable_deny_label" "$unwritable_pass_label"
else
  report deny "$(unwritable_agent_verdict s29 PreToolUse "$background_implementer")" "$unwritable_deny_label"
  report pass "$(unwritable_agent_verdict s30 PreToolUse "$foreground_implementer")" "$unwritable_pass_label"
fi

report pass "$(agent_verdict s21 PreToolUse '"subagent_type":"planner","prompt":"x","run_in_background":true')" "planner は背景で起動しても拒否されない"
report pass "$(agent_verdict s11 PreToolUse '"subagent_type":"Explore","prompt":"x","run_in_background":true')" "対象外のエージェントは背景で起動しても拒否されない"
report pass "$(agent_verdict s12 PreToolUse '"subagent_type":"test-reviewer","prompt":"x","run_in_background":false')" "run_in_background が false なら拒否されない"
report pass "$(agent_verdict s13 PreToolUse '"subagent_type":"test-reviewer","prompt":"\"run_in_background\":true と書いてある"')" "prompt の本文に run_in_background: true と書いてあっても、前面起動なら拒否されない"

agent_verdict s36 PreToolUse "$foreground_test_reviewer" >/dev/null
report deny "$(git_verdict s36 'cd \"src\" && git add .')" 'VA1 コマンドが逃がした \" を git add の前に含んでも、test-reviewer の実行中は git add が拒否される'
report deny "$(git_verdict s36 'git add\nREADME.md')" 'VA2 git add と引数の間を \n と逃がした改行で区切っても、test-reviewer の実行中は git add が拒否される'
report deny "$(git_verdict s36 'git\tadd src')" 'VA3 git と add の間を \t と逃がしたタブで区切っても、test-reviewer の実行中は git add が拒否される'
report pass "$(git_verdict s36 'echo git\\tadd src')" 'VA4 \\t と逃がした \ と t の 2 字は空白に戻らず、test-reviewer の実行中でも git add ではないコマンドとして通る'
report deny "$(git_verdict s36 'echo \q; git add src')" 'VA6 JSON の文法の外の \q が git add の前にあっても、test-reviewer の実行中は git add が拒否される'
report deny "$(git_verdict s36 'echo \uzzzz; git add .')" 'VA7 \u の後ろが 16 進でない \uzzzz が git add の前にあっても、test-reviewer の実行中は git add が拒否される'
report pass "$(git_verdict s36 'git\u009 add src')" 'VA8 \u の後ろが 16 進 3 桁と空白の \u009 はタブに戻らず、test-reviewer の実行中でも git add ではないコマンドとして通る'
report pass "$(git_verdict s36 'git\u0000 add src')" 'VA9 \u0000 は消えずに字のまま残り、test-reviewer の実行中でも git add ではないコマンドとして通る'
report deny "$(git_verdict s36 'echo \ud83d; git add \udc00')" 'VA10 高サロゲートの \ud83d と低サロゲートの \udc00 の間に字があると対にならず、間の git add が残って、test-reviewer の実行中は拒否される'
report pass "$(git_verdict s36 'echo git add\u')" 'VA11 値の末尾の \u は消えずに字のまま残り、test-reviewer の実行中でも add\u は git add ではないコマンドとして通る'

glob_cwd="$TMPDIR/va12"
mkdir -p "$glob_cwd" && : >"$glob_cwd/echo git add src"
glob_verdict="$(
  cd "$glob_cwd" || exit 1
  git_verdict s36 'echo gi*'
)"
report pass "$glob_verdict" 'VA12 値の * は、カレントに当たるファイル(echo git add src)があっても展開されず、test-reviewer の実行中でも git add ではないコマンドとして通る'

wide_value_label='VA13 LC_ALL=C.UTF-8 の下で、あ と \n を 20000 回ずつ並べた値を git add の後ろに持つコマンドでも、決めた秒数のうちに拒否が返る'
wide_value_timeout_seconds=5
utf8_locale_effective=no
[ "$(LC_ALL=C.UTF-8 bash -c 'printf %s "${#1}"' _ 'あ' 2>/dev/null)" = 1 ] && utf8_locale_effective=yes
if [ "$utf8_locale_effective" != yes ]; then
  report_skipped_cases 'LC_ALL=C.UTF-8 を付けた bash が あ を 1 字と数えない' "$wide_value_label"
elif ! command -v timeout >/dev/null 2>&1; then
  report_skipped_cases 'timeout が無い' "$wide_value_label"
else
  wide_value="$(printf 'あ\\n%.0s' {1..20000})"
  report deny "$(git_input s36 "git add src $wide_value" |
    verdict_by_permission_of env LC_ALL=C.UTF-8 timeout "$wide_value_timeout_seconds" bash "$block_hook")" "$wide_value_label"
fi

escaped_session='s37\nv\tw\u0001x\ry\bz\u001f'
agent_verdict "$escaped_session" PreToolUse "$foreground_test_reviewer" >/dev/null
report deny "$(git_verdict "$escaped_session")" \
  'VA5 session_id が \n・\t・\u0001・\r・\b・\u001f を含むセッションでも、test-reviewer の実行中は git add が拒否され、拒否文は JSON として読める'

agent_verdict 't4\n' PreToolUse "$foreground_test_reviewer" >/dev/null
report 'pass deny' "$(git_verdict t4) $(git_verdict 't4\n')" \
  'VA14 session_id が末尾に \n を持つセッション t4\n で test-reviewer を起動すると、別のセッション t4 の git add は通り、同じセッション t4\n の git add は拒否される'

agent_verdict t5 PreToolUse "$foreground_test_reviewer" >/dev/null
report 'pass deny' "$(git_verdict 't5\n') $(git_verdict t5)" \
  'VA15 セッション t5 で test-reviewer を起動すると、session_id が末尾に \n を持つ別のセッション t5\n の git add は通り、同じセッション t5 の git add は拒否される'

agent_verdict t6 PreToolUse '"subagent_type":"implementer\n","prompt":"x"' >/dev/null
agent_verdict t7 PreToolUse "$foreground_implementer" >/dev/null
report 'pass deny' "$(git_verdict t6) $(git_verdict t7)" \
  'VA16 subagent_type が implementer\n の起動は印を作らず git add が通り、改行の無い implementer の起動の後は git add が拒否される'

TOOL_NAME='Agent\n' agent_verdict t8 PreToolUse "$foreground_test_reviewer" >/dev/null
TOOL_NAME=Agent agent_verdict t9 PreToolUse "$foreground_test_reviewer" >/dev/null
report 'pass deny' "$(git_verdict t8) $(git_verdict t9)" \
  'VA17 tool_name が Agent\n の呼び出しは印を作らず git add が通り、改行の無い Agent の呼び出しの後は git add が拒否される'

agent_verdict t10 'PreToolUse\n' "$foreground_test_reviewer" >/dev/null
agent_verdict t11 PreToolUse "$foreground_test_reviewer" >/dev/null
report 'pass deny' "$(git_verdict t10) $(git_verdict t11)" \
  'VA18 hook_event_name が PreToolUse\n の呼び出しは印を作らず git add が通り、改行の無い PreToolUse の呼び出しの後は git add が拒否される'

exit "$cases_failed"
