#!/usr/bin/env bash
#
# `check-pr-closing-issue.sh` の判定表。問い合わせ結果を模した JSON を食わせ、
# 結果が期待どおりかを 1 コマンドで確かめる。
#
# 使い方: bash .github/scripts/check-pr-closing-issue-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 配線は層 2(`pre-push`)と CI(`rust.yml` の `harness`)の両方
# (層 2 にも置いた理由は `.claude/hooks/README.md`「カバー範囲と残る穴」)。判定は終了コードで見る
# (問い合わせの節だけは結果の種別で見る。読めないときの節は終了コード・標準出力・理由の行と待ちの行の
# 件数・スタブの呼び出しの回数をまとめて見る。理由はそれぞれの節)。
#
# 差し替えるのは、問い合わせ結果の JSON(ファイルで渡すか、`gh` のスタブに返させる)・jq(1 つの呼び出しだけで
# 落ちる偽物)・script を走らせる bash(一時ファイルを書けなくして `BASH_COMPAT=50` を付けたもの)・受け継いだシェルの状態
# (`env` で足す `FUNCNEST`・export した関数 `jq`)で、差し替え方はそれぞれの節が持つ。
#
# **表をここへ置くのは、CI の run が流れると判定の根拠が残らないため。** 覆うのは
# 「問い合わせ結果 → 終了コード」「5xx のときの再試行」「未反映のときの問い合わせ直し」
# 「イベント種別が無いときに問い合わせずに落ちること」「問い合わせ結果を読めないとき」
# 「受け継いだシェルの状態(`FUNCNEST`・export した関数 `jq`)によらず同じ答えになること」の 6 つ。GraphQL のクエリ本体
# (フィールド名)とワークフローの配線は覆えないので、そこは CI で実際に叩いて確かめる。
#
# **件数(`totalCount`)と中身(`nodes`)は別々に渡す。** クエリは `files(first: 1)` なので
# GitHub は 2 ファイル以上の PR でも `nodes` を 1 件しか返さない。`nodes` の数から
# `totalCount` を作ると、その切り詰められた形を表で 1 度も踏めなくなる。
set -uo pipefail

script="$(dirname "$0")/check-pr-closing-issue.sh"
here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"
failed=0

source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1
work="$(mktemp -d)" || exit 1
export TMPDIR="$work"
trap 'remove_ignoring_interrupts "$work"' EXIT

# 問い合わせ結果を組み立てる。閉じる Issue・変更ファイルの総数・返ってきた 1 件目を差し替える
result_json() {
  jq -n --argjson closing "$1" --argjson total "$2" --argjson files "$3" '{
    data: { repository: { pullRequest: {
      closingIssuesReferences: { nodes: $closing },
      files: { totalCount: $total, nodes: $files }
    } } }
  }'
}

run_case() {
  local expected="$1" closing="$2" total="$3" files="$4" label="$5"
  local json actual=0

  json="$(mktemp)" || exit 1
  result_json "$closing" "$total" "$files" >"$json"
  bash "$script" "$json" >/dev/null 2>&1 || actual=$?
  rm -f "$json"

  if [ "$actual" = "$expected" ]; then
    printf 'ok   exit=%s  %s\n' "$actual" "$label"
    return
  fi
  printf 'NG   exit=%s (期待 %s)  %s\n' "$actual" "$expected" "$label"
  failed=1
}

no_issue='[]'
one_issue='[{"number":517}]'
record='[{"path":"harness/records/pr-1.md","changeType":"ADDED"}]'
record_modified='[{"path":"harness/records/pr-1.md","changeType":"MODIFIED"}]'
sibling_folder='[{"path":"harness/records-old/pr-1.md","changeType":"ADDED"}]'
nested_path='[{"path":"docs/harness/records/pr-1.md","changeType":"ADDED"}]'
records_readme='[{"path":"harness/records/README.md","changeType":"ADDED"}]'

run_case 0 "$no_issue"  1 "$record"          '記録 PR(新規 1 ファイル)は閉じる Issue が無くても通る'
run_case 0 "$one_issue" 1 "$record"          '記録 PR に閉じる Issue があっても落とさない'
run_case 1 "$no_issue"  2 "$record"          '1 件目が記録でも、2 ファイル以上あるなら閉じる Issue が要る'
run_case 0 "$one_issue" 2 "$record"          '記録以外を含んでも閉じる Issue があれば通る'
run_case 1 "$no_issue"  1 "$record_modified" '記録ファイルの変更だけの PR は記録 PR ではない'
run_case 1 "$no_issue"  1 "$sibling_folder"  'harness/records- で始まる別フォルダは記録 PR ではない'
run_case 1 "$no_issue"  1 "$nested_path"     'パスの途中に harness/records/ を含むだけのものは記録 PR ではない'
run_case 1 "$no_issue"  1 "$records_readme"  'harness/records/ でも pr-<番号>.md でなければ記録 PR ではない'
run_case 0 "$one_issue" null null            'C1 閉じる Issue があれば、変更したファイルの件数と中身が null でも通す'

# --- 問い合わせの再試行と問い合わせ直し ---
#
# `gh` を差し替えて、GitHub の API が 5xx を返したとき・閉じる Issue がまだ反映されて
# いないときの振る舞いを固定する。スタブが語ごとに何を返すかは `place_gh_stub` の doc が持つ。
# 待ち時間は `PR_CLOSING_ISSUE_LINK_WAIT=0` と `PR_CLOSING_ISSUE_RETRY_WAIT=0` で消す。
# いちばん守りたいのは「3 回とも駄目なら赤」。ここが黙って通るようになると、
# 問い合わせに失敗しただけの PR・閉じ忘れた PR が緑になる。
#
# 期待は終了コードではなく結果の種別で書く(`pass` = 通った / `missing` = 閉じ忘れとして
# 赤 / `fetch-failed` = 閉じ忘れの案内を出さずに赤)。どちらの赤も exit 1 なので、
# 終了コードだけでは問い合わせの失敗が空の結果として判定へ流れても区別できない。
# C2 は R18 の、C3 は R19 の対照(変更したファイルの件数が 1 でなければ、1 件目が無くても閉じ忘れの赤)で、閉じ忘れの赤と
# 読めない赤を区別するためにこの節の照らし方を使う。
#
# `PR_ACTION` は各行で必ず与える。ここで既定値を埋めると、イベント種別が空の経路を
# 表から踏めなくなる。
not_record='[{"path":"AGENTS.md","changeType":"MODIFIED"}]'

# `gh` のスタブを置き場の `bin/` に置き、スタブが返す `empty.json`(閉じる Issue が空)・`linked.json`(閉じる Issue あり)を
# 置き場の直下に置く。スタブは呼び出しごとに `STUB_REPLIES` の語を 1 つずつ読み(語が尽きたら `linked`)、`fail` なら 5xx で
# 落ち、それ以外の語なら置き場の `<語>.json` を返す(`empty`・`linked` の外の語のファイルは呼ぶ側が置く)。
# 変更したファイルは `STUB_FILES_TOTAL`(既定 9)と `STUB_FILES`(既定は記録でない 1 件)で差し替える。
# 置けなければ 1 を返す。
#
# $1 置き場のディレクトリ
place_gh_stub() {
  local dir="$1"
  place_program "$dir/bin/gh" <<'STUB' || return 1
calls=$(( $(cat "$STUB_COUNT_FILE" 2>/dev/null || echo 0) + 1 ))
echo "$calls" >"$STUB_COUNT_FILE"
read -ra replies <<<"$STUB_REPLIES"
reply="${replies[$((calls - 1))]:-linked}"
if [ "$reply" = fail ]; then
  echo "gh: HTTP 502" >&2
  exit 1
fi
cat "$STUB_DIR/$reply.json"
STUB
  result_json "$no_issue" "${STUB_FILES_TOTAL:-9}" "${STUB_FILES:-$not_record}" >"$dir/empty.json" || return 1
  result_json "$one_issue" "${STUB_FILES_TOTAL:-9}" "${STUB_FILES:-$not_record}" >"$dir/linked.json"
}

# `place_gh_stub` で置いたスタブを PATH の先頭に置き、待ちを 0 にし、問い合わせ先と `PR_ACTION` を渡してコマンドを走らせる。
# スタブが返す語は `STUB_REPLIES`(空白区切り)、呼び出しの回数は置き場の `count` に書く。
#
# $1   スタブの置き場のディレクトリ
# $2.. 走らせるコマンドと引数
with_stubbed_gh() {
  local dir="$1"
  shift
  PATH="$dir/bin:$PATH" STUB_COUNT_FILE="$dir/count" STUB_REPLIES="${STUB_REPLIES:-}" \
    PR_CLOSING_ISSUE_LINK_WAIT=0 PR_CLOSING_ISSUE_RETRY_WAIT=0 STUB_DIR="$dir" GITHUB_REPOSITORY=owner/repo PR_NUMBER=1 PR_ACTION="$PR_ACTION" \
    "$@"
}

run_fetch_case() {
  local expected="$1" expected_calls="$2" label="$3"
  local dir output status=0 actual calls

  dir="$(mktemp -d)" || exit 1
  place_gh_stub "$dir" || exit 1

  output="$(with_stubbed_gh "$dir" bash "$script" 2>/dev/null)" || status=$?
  calls="$(cat "$dir/count" 2>/dev/null || echo 0)"
  rm -rf "$dir"

  if [ "$status" = 0 ]; then
    actual=pass
  elif grep -q 'マージ時に閉じる Issue がありません' <<<"$output"; then
    actual=missing
  else
    actual=fetch-failed
  fi

  if [ "$actual" = "$expected" ] && [ "$calls" = "$expected_calls" ]; then
    printf 'ok   %s 呼び出し=%s  %s\n' "$actual" "$calls" "$label"
    return
  fi
  printf 'NG   %s 呼び出し=%s (期待 %s 呼び出し=%s)  %s\n' \
    "$actual" "$calls" "$expected" "$expected_calls" "$label"
  failed=1
}

PR_ACTION=synchronize run_fetch_case pass 1 '問い合わせが通れば再試行しない'
PR_ACTION=synchronize STUB_REPLIES='fail' run_fetch_case pass 2 '一時的な 5xx は再試行して通る'
PR_ACTION=synchronize STUB_REPLIES='fail fail fail' run_fetch_case fetch-failed 3 \
  '3 回とも失敗したら赤にする（握りつぶさない）'
PR_ACTION='' run_fetch_case fetch-failed 0 \
  'イベント種別が渡らなければ、問い合わせずに赤にする'

PR_ACTION=opened STUB_REPLIES='empty' run_fetch_case pass 2 \
  'PR を作った直後に閉じる Issue が未反映でも、問い合わせ直して反映されれば通る'
PR_ACTION=opened STUB_REPLIES='empty empty empty empty linked' run_fetch_case pass 5 \
  'PR を作った直後に閉じる Issue が 4 回空でも、5 回目で反映されれば通る'
PR_ACTION=opened STUB_REPLIES='empty empty empty empty empty empty' run_fetch_case missing 6 \
  'PR を作った直後でも、問い合わせ直しを尽くして閉じる Issue が空なら閉じ忘れとして赤にする'
PR_ACTION=opened STUB_REPLIES='empty fail fail fail' run_fetch_case fetch-failed 4 \
  '問い合わせ直しの途中で 5xx が 3 回続いたら、閉じ忘れではなく問い合わせ失敗として赤にする'
PR_ACTION=synchronize STUB_REPLIES='empty' run_fetch_case missing 1 \
  'PR を作った直後でなければ、閉じる Issue が空でも問い合わせ直さずに赤にする'
PR_ACTION=edited STUB_REPLIES='empty' run_fetch_case missing 1 \
  '本文を編集しただけなら、閉じる Issue が空でも問い合わせ直さずに赤にする'
PR_ACTION=opened STUB_REPLIES='empty' STUB_FILES_TOTAL=1 \
  STUB_FILES="$record" run_fetch_case pass 1 \
  '記録 PR は PR を作った直後でも問い合わせ直さずに通す'
PR_ACTION=synchronize STUB_REPLIES='empty' STUB_FILES_TOTAL=2 \
  STUB_FILES='[null]' run_fetch_case missing 1 \
  'C2 変更したファイルが 2 件なら、1 件目が null でも読めないとせず、閉じ忘れとして赤にする'
PR_ACTION=synchronize STUB_REPLIES='empty' STUB_FILES_TOTAL=0 \
  STUB_FILES='[]' run_fetch_case missing 1 \
  'C3 変更したファイルが 0 件なら、1 件目が無くても読めないとせず、閉じ忘れとして赤にする'

# --- 問い合わせ結果を読めないとき ---
#
# 問い合わせ結果を読めないとき(どんな形を読めないとするかは `check-pr-closing-issue.sh` 冒頭の doc)に、閉じ忘れの案内を
# 出さず、問い合わせ直しもせずに、何を読めなかったかを理由の行として標準エラーにちょうど 1 件出して exit 1 で終えることを
# 固定する。終了コードだけでは閉じ忘れの赤と区別できない(問い合わせの節と同じ)ので、照らす形は `run_unreadable_case` が持つ。
#
# R1・R2 は一時ファイルを書けなくして `BASH_COMPAT=50` を付けた bash(`cases-fixtures.sh` の
# `run_compat50_bash_with_unwritable_temp_files`)で走らせる。同じ bash で 1 行のヒアドキュメントが落ちることを先に確かめ
# (`heredoc_readable_in_compat50_without_temp_files`)、成り立たなければ飛ばしたことを `skip` の行で出す。R2 ではスタブも
# 同じ bash で走り、`STUB_REPLIES` を読む here-string が落ちるので、スタブは常に `linked` を返す(`STUB_REPLIES` は効かない)。
# 呼び出しの回数ファイルも書けないので、R2 は問い合わせ直しを待ちの行の件数だけで見る。
# R3・R4・R6・R7 は、配列の位置に文字列を置いた問い合わせ結果で実物の jq を落とす(変更したファイルの `nodes`・閉じる Issue の
# `nodes`)。R5 だけは、記録 PR と判定できた結果から同じ式で記録のパスを読むので実物の jq では落とせず、その呼び出しの綴りで
# だけ落ちる偽物(`cases-fixtures.sh` の `failing_program_path_prefix`)を PATH の先頭に足して走らせる。
# R8〜R22 は、読み手が期待する形でない問い合わせ結果を実物の jq に渡す。本文が空(R8。0 バイトのファイル)・本文が空白だけ(R9)・
# JSON の値が 2 つ(R17)・`pullRequest` が null(R16)・閉じる Issue の `nodes` がオブジェクト(R15)・その要素の `number` が null(R14)
# なら閉じる Issue を、閉じる Issue が空で、変更したファイルが null(R10・R11)・その `nodes` が null(R12)・`totalCount` が null(R13)、
# または件数が 1 なのに 1 件目が null(R18・R20)・1 件目が無い(R19)・1 件目の `changeType` が数(R21)・`path` が数(R22)
# なら変更したファイルを読めないとする。R9・R11・R20 は PR を作った直後にスタブが返す結果。R9・R11 はスタブの語 `blank`・`files-null` が
# 返すファイルをそれぞれの置き場に置き、R20 は `place_gh_stub` の `empty` の結果の変更したファイルを `STUB_FILES` で差し替える。R20 はスタブが毎回同じ結果を返し、問い合わせ直しの経路と最後の判定が共有する読み手
# (`is_record_pull_request`)で 1 件目を確かめることを守る(最後の判定の前にだけ確かめると、R20 だけが問い合わせ直しを尽くしてから落ちる)。
# R23・R24 は、R10 と同じ問い合わせ結果のファイルを、受け継いだシェルの状態を `env` で足して走らせる。R23 は `FUNCNEST=1`、R24 は
# `#9` を出すだけの関数 `jq` を export した環境で、どちらも R10 と同じ答えになるかを照らす。
unreadable_work="$(mktemp -d)" || exit 1

closing_unreadable='問い合わせ結果から「閉じる Issue」を読めないので確かめられない'
files_unreadable='問い合わせ結果から「変更したファイル」を読めないので確かめられない'
record_path_unreadable='問い合わせ結果から「記録のファイルのパス」を読めないので確かめられない'

# コマンドを走らせ、`exit=<終了コード> 標準出力=<空|あり> 理由=<理由の行の件数> 待ち=<待ちの行の件数>` に、
# スタブの呼び出しの回数ファイルを渡したときだけ ` 問い合わせ=<呼び出しの回数>` を足した形にまとめ、`expected` と照らす。
# 理由の行の件数は、標準エラーの行のうち理由の行と完全に一致するものの件数(偽の jq も標準エラーに書くので、
# 標準エラー全体の行数では照らさない)。待ちの行の件数は、標準エラーの「閉じる Issue がまだ反映されていない」で
# 始まる行の件数で、スタブが回数を書けないケースでも問い合わせ直しを数えられる。
#
# $1   スタブの呼び出しの回数ファイル。スタブを使わないとき・スタブが回数を書けないときは空
# $2   理由の行
# $3   ケース名
# $4.. 走らせるコマンドと引数
run_unreadable_case() {
  local count_file="$1" reason_line="$2" label="$3" captured status=0 printed=空 reasons waits actual
  local expected='exit=1 標準出力=空 理由=1 待ち=0'
  shift 3

  captured="$(mktemp -d)" || exit 1
  "$@" >"$captured/stdout" 2>"$captured/stderr" || status=$?
  [ -s "$captured/stdout" ] && printed=あり
  reasons="$(grep -cxF "$reason_line" "$captured/stderr")"
  waits="$(grep -c '^閉じる Issue がまだ反映されていない' "$captured/stderr")"
  rm -rf "$captured"
  actual="exit=$status 標準出力=$printed 理由=$reasons 待ち=$waits"
  if [ -n "$count_file" ]; then
    expected+=' 問い合わせ=1'
    actual+=" 問い合わせ=$(cat "$count_file" 2>/dev/null || echo 0)"
  fi

  if [ "$actual" = "$expected" ]; then
    printf 'ok   %s  %s\n' "$actual" "$label"
    return
  fi
  printf 'NG   %s (期待 %s)  %s\n' "$actual" "$expected" "$label"
  failed=1
}

result_json "$one_issue" 9 "$not_record" >"$unreadable_work/linked.json" || exit 1
result_json "$no_issue" 1 "$record" >"$unreadable_work/record.json" || exit 1
result_json "$no_issue" 1 '"x"' >"$unreadable_work/garbled-files.json" || exit 1

compat_labels=(
  'R1 一時ファイルを書けなくして BASH_COMPAT=50 を付けた bash では、閉じる Issue のある PR でも、閉じる Issue を読めないことを出して落とす'
  'R2 同じ bash で PR を作った直後に問い合わせると、閉じる Issue を読めないことを出し、問い合わせ直しを待たずに落とす'
)
if heredoc_readable_in_compat50_without_temp_files; then
  report_skipped_cases '一時ファイルを書けなくして BASH_COMPAT=50 を付けた bash で、1 行のヒアドキュメントが落ちる、が成り立たない' \
    "${compat_labels[@]}"
else
  run_unreadable_case '' "$closing_unreadable" "${compat_labels[0]}" \
    run_compat50_bash_with_unwritable_temp_files "$script" "$unreadable_work/linked.json"
  place_gh_stub "$unreadable_work/R2" || exit 1
  PR_ACTION=opened run_unreadable_case '' "$closing_unreadable" "${compat_labels[1]}" \
    with_stubbed_gh "$unreadable_work/R2" run_compat50_bash_with_unwritable_temp_files "$script"
fi

run_unreadable_case '' "$files_unreadable" \
  'R3 記録 PR でも、変更したファイルを読めなければ閉じ忘れとせず、そのことを出して落とす' \
  bash "$script" "$unreadable_work/garbled-files.json"

STUB_FILES_TOTAL=1 STUB_FILES='"x"' place_gh_stub "$unreadable_work/R4" || exit 1
PR_ACTION=opened STUB_REPLIES='empty' run_unreadable_case "$unreadable_work/R4/count" "$files_unreadable" \
  'R4 PR を作った直後の記録 PR で変更したファイルを読めなければ、問い合わせ直さずにそのことを出して落とす' \
  with_stubbed_gh "$unreadable_work/R4" bash "$script"

record_path_jq_prefix="$(
  failing_program_path_prefix "$unreadable_work/R5" jq '.data.repository.pullRequest.files.nodes[0].path'
)" || exit 1
PATH="$record_path_jq_prefix$PATH" run_unreadable_case '' "$record_path_unreadable" \
  'R5 記録 PR で記録のファイルのパスを読めなければ、通さずにそのことを出して落とす' \
  bash "$script" "$unreadable_work/record.json"

place_gh_stub "$unreadable_work/R6" || exit 1
result_json '"x"' 9 "$not_record" >"$unreadable_work/R6/garbled.json" || exit 1
PR_ACTION=opened STUB_REPLIES='garbled' run_unreadable_case "$unreadable_work/R6/count" "$closing_unreadable" \
  'R6 PR を作った直後に閉じる Issue を読めなければ、問い合わせ直しを待たずにそのことを出して落とす' \
  with_stubbed_gh "$unreadable_work/R6" bash "$script"

place_gh_stub "$unreadable_work/R7" || exit 1
result_json '"x"' 9 "$not_record" >"$unreadable_work/R7/garbled.json" || exit 1
PR_ACTION=synchronize STUB_REPLIES='garbled' run_unreadable_case "$unreadable_work/R7/count" "$closing_unreadable" \
  'R7 PR を作った直後でなくても、閉じる Issue を読めなければ、そのことを出して落とす' \
  with_stubbed_gh "$unreadable_work/R7" bash "$script"

: >"$unreadable_work/no-body.json" || exit 1
run_unreadable_case '' "$closing_unreadable" \
  'R8 問い合わせ結果の本文が空なら、閉じ忘れとせず、閉じる Issue を読めないことを出して落とす' \
  bash "$script" "$unreadable_work/no-body.json"

place_gh_stub "$unreadable_work/R9" || exit 1
printf '  ' >"$unreadable_work/R9/blank.json" || exit 1
PR_ACTION=opened STUB_REPLIES='blank' run_unreadable_case "$unreadable_work/R9/count" "$closing_unreadable" \
  'R9 PR を作った直後に問い合わせ結果の本文が空白だけなら、問い合わせ直しを待たずに、閉じる Issue を読めないことを出して落とす' \
  with_stubbed_gh "$unreadable_work/R9" bash "$script"

result_json "$no_issue" 1 "$record" | jq '.data.repository.pullRequest.files = null' \
  >"$unreadable_work/files-null.json" || exit 1
run_unreadable_case '' "$files_unreadable" \
  'R10 閉じる Issue が空で変更したファイルが null なら、閉じ忘れとせず、変更したファイルを読めないことを出して落とす' \
  bash "$script" "$unreadable_work/files-null.json"

place_gh_stub "$unreadable_work/R11" || exit 1
cp "$unreadable_work/files-null.json" "$unreadable_work/R11/files-null.json" || exit 1
PR_ACTION=opened STUB_REPLIES='files-null' run_unreadable_case "$unreadable_work/R11/count" "$files_unreadable" \
  'R11 PR を作った直後に閉じる Issue が空で変更したファイルが null なら、問い合わせ直さずに、変更したファイルを読めないことを出して落とす' \
  with_stubbed_gh "$unreadable_work/R11" bash "$script"

result_json "$no_issue" 1 null >"$unreadable_work/files-nodes-null.json" || exit 1
run_unreadable_case '' "$files_unreadable" \
  'R12 閉じる Issue が空で変更したファイルの中身が null なら、閉じ忘れとせず、変更したファイルを読めないことを出して落とす' \
  bash "$script" "$unreadable_work/files-nodes-null.json"

result_json "$no_issue" null "$record" >"$unreadable_work/files-total-null.json" || exit 1
run_unreadable_case '' "$files_unreadable" \
  'R13 閉じる Issue が空で変更したファイルの件数が null なら、閉じ忘れとせず、変更したファイルを読めないことを出して落とす' \
  bash "$script" "$unreadable_work/files-total-null.json"

result_json '[{"number":null}]' 9 "$not_record" >"$unreadable_work/issue-number-null.json" || exit 1
run_unreadable_case '' "$closing_unreadable" \
  'R14 閉じる Issue の番号が null なら、通さずに、閉じる Issue を読めないことを出して落とす' \
  bash "$script" "$unreadable_work/issue-number-null.json"

result_json '{"first":{"number":517}}' 9 "$not_record" >"$unreadable_work/issue-nodes-object.json" || exit 1
run_unreadable_case '' "$closing_unreadable" \
  'R15 閉じる Issue の並びが配列でなくオブジェクトなら、通さずに、閉じる Issue を読めないことを出して落とす' \
  bash "$script" "$unreadable_work/issue-nodes-object.json"

jq -n '{data: {repository: {pullRequest: null}}}' >"$unreadable_work/pull-request-null.json" || exit 1
run_unreadable_case '' "$closing_unreadable" \
  'R16 PR が null なら、閉じる Issue を空と読まずに、読めないことを出して落とす' \
  bash "$script" "$unreadable_work/pull-request-null.json"

cat "$unreadable_work/linked.json" "$unreadable_work/linked.json" >"$unreadable_work/two-results.json" || exit 1
run_unreadable_case '' "$closing_unreadable" \
  'R17 問い合わせ結果に JSON の値が 2 つ並んでいたら、通さずに、閉じる Issue を読めないことを出して落とす' \
  bash "$script" "$unreadable_work/two-results.json"

result_json "$no_issue" 1 '[null]' >"$unreadable_work/first-file-null.json" || exit 1
run_unreadable_case '' "$files_unreadable" \
  'R18 閉じる Issue が空で変更したファイルが 1 件なのに 1 件目が null なら、閉じ忘れとせず、変更したファイルを読めないことを出して落とす' \
  bash "$script" "$unreadable_work/first-file-null.json"

result_json "$no_issue" 1 '[]' >"$unreadable_work/first-file-missing.json" || exit 1
run_unreadable_case '' "$files_unreadable" \
  'R19 閉じる Issue が空で変更したファイルが 1 件なのに 1 件目が返らなければ、閉じ忘れとせず、変更したファイルを読めないことを出して落とす' \
  bash "$script" "$unreadable_work/first-file-missing.json"

STUB_FILES_TOTAL=1 STUB_FILES='[null]' place_gh_stub "$unreadable_work/R20" || exit 1
PR_ACTION=opened STUB_REPLIES='empty empty empty empty empty empty' \
  run_unreadable_case "$unreadable_work/R20/count" "$files_unreadable" \
  'R20 PR を作った直後に変更したファイルが 1 件なのに 1 件目が null なら、問い合わせ直さずに、変更したファイルを読めないことを出して落とす' \
  with_stubbed_gh "$unreadable_work/R20" bash "$script"

result_json "$no_issue" 1 '[{"path":"harness/records/pr-1.md","changeType":1}]' \
  >"$unreadable_work/first-file-change-type-number.json" || exit 1
run_unreadable_case '' "$files_unreadable" \
  'R21 閉じる Issue が空で変更したファイルが 1 件、1 件目が記録のパスで変更の種類が数なら、閉じ忘れとせず、変更したファイルを読めないことを出して落とす' \
  bash "$script" "$unreadable_work/first-file-change-type-number.json"

result_json "$no_issue" 1 '[{"path":1,"changeType":"MODIFIED"}]' \
  >"$unreadable_work/first-file-path-number.json" || exit 1
run_unreadable_case '' "$files_unreadable" \
  'R22 閉じる Issue が空で変更したファイルが 1 件、1 件目のパスが数なら、変更の種類が ADDED でなくても閉じ忘れとせず、変更したファイルを読めないことを出して落とす' \
  bash "$script" "$unreadable_work/first-file-path-number.json"

run_unreadable_case '' "$files_unreadable" \
  'R23 FUNCNEST=1 を受け継いでも、閉じる Issue が空で変更したファイルが null なら、変更したファイルを読めないことを出して落とす' \
  env FUNCNEST=1 bash "$script" "$unreadable_work/files-null.json"

run_unreadable_case '' "$files_unreadable" \
  'R24 #9 を出す関数 jq を export して受け継いでも、閉じる Issue が空で変更したファイルが null なら、通さずに変更したファイルを読めないことを出して落とす' \
  env 'BASH_FUNC_jq%%=() { echo "#9"; }' bash "$script" "$unreadable_work/files-null.json"

exit "$failed"
