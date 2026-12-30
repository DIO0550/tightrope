#!/usr/bin/env bash
#
# `check-timeout-minutes.sh` の判定表。`gh` を差し替え、jobs・注釈・PR・run の一覧・コメントの答えと失敗のさせ方を置いて
# 走らせ、終了コードと出した行・`gh` の呼ばれ方・書き込んだ本文・output が期待どおりかを 1 コマンドで確かめる。
#
# 使い方: bash .github/scripts/check-timeout-minutes-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら振る舞いが変わっている。
#
# スクリプトはワークフローのファイルを自分の置き場から見た根で読むので、置き場の写しの根(`$work/root`)に、スクリプトと、
# それが読む `upsert-sticky-comment.sh`・`lib/usage.sh`・`harness/githooks/lib/inherited-shell-state.sh` を写して走らせる。
# `upsert-sticky-comment.sh` の終わり方を照らすケースは、それを差し替えた別の根(`$work/fake-upsert-root`)で走らせる。差し替えは
# 呼ばれた PR と `--if-missing` を置き場の `upserts` へ `<PR の番号> <--if-missing の値>` で残し、`UPSERT_STATUS`(既定 0)で終わる。
# スクリプトが無くても表を止めない(どのケースも食い違い、終了コードを照らすケースの答えは `exit=127` で始まる)。
#
# 差し替えた `gh` は、呼ばれ方を置き場の `calls` へ `<メソッド> <パス>` で 1 行ずつ残す。パスは `repos/owner/repo/` と `?` から
# 後ろを除いたもの。失敗させた呼び出しは `<メソッド>-FAILED <パス>`。答えは置き場のファイル(注釈は `annotations/<id>.json`、
# PR は `pulls.json`、run の一覧は `runs.json` の先頭から `per_page` 件、jobs は `jobs/<run の id>.json`、コメントは
# `comments.json`)に `--jq` を当てたもので、ファイルが無ければ失敗させる。run の一覧は、問い合わせに `status=completed` が
# 無ければ失敗させる。`--paginate` を渡されたら、答えのファイルの後ろに `<同じ名前>.<n>.json`(n は 2 から)のページを並べて
# ページごとに `--jq` を当てる。書き込み(POST / PATCH)は `body=@<file>` の先を置き場の `body` に残す。`FAIL_ANNOTATIONS`・`FAIL_PULLS`・
# `FAIL_RUNS`・`FAIL_JOBS`・`FAIL_COMMENTS`・`FAIL_POST`・`FAIL_PATCH` に n を渡すと、その種類の最初の n 回を失敗させる
# (種類ごとに別に数える)。
#
# 差し替えた `sleep` は、渡された秒を置き場の `sleeps` へ 1 行ずつ残し、待たずに戻る。待ちの既定も `TIMEOUT_MINUTES_RETRY_WAIT=0`・
# `STICKY_COMMENT_RETRY_WAIT=0` で消す。本物の `gh` へ届かないよう PATH の先頭に差し替えを置く。呼び出しの環境の `GITHUB_OUTPUT` は
# 外し、ケースが渡したときだけ置き場の `output` を渡す。
set -uo pipefail

scripts_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1
repo_root="$(cd "$scripts_dir/../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1
work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

root="$work/root"
script="$root/.github/scripts/check-timeout-minutes.sh"
place_file_under "$root" .github/scripts/check-timeout-minutes.sh <"$scripts_dir/check-timeout-minutes.sh"
place_file_under "$root" .github/scripts/upsert-sticky-comment.sh <"$scripts_dir/upsert-sticky-comment.sh" || exit 1
place_file_under "$root" .github/scripts/lib/usage.sh <"$scripts_dir/lib/usage.sh" || exit 1
place_file_under "$root" harness/githooks/lib/inherited-shell-state.sh \
  <"$repo_root/harness/githooks/lib/inherited-shell-state.sh" || exit 1

fake_upsert_root="$work/fake-upsert-root"
fake_upsert_script="$fake_upsert_root/.github/scripts/check-timeout-minutes.sh"
place_file_under "$fake_upsert_root" .github/scripts/check-timeout-minutes.sh <"$scripts_dir/check-timeout-minutes.sh"
place_file_under "$fake_upsert_root" .github/scripts/lib/usage.sh <"$scripts_dir/lib/usage.sh" || exit 1
place_file_under "$fake_upsert_root" harness/githooks/lib/inherited-shell-state.sh \
  <"$repo_root/harness/githooks/lib/inherited-shell-state.sh" || exit 1
place_program "$fake_upsert_root/.github/scripts/upsert-sticky-comment.sh" <<'FAKE' || exit 1
if_missing="" prev=""
for arg in "$@"; do
  [ "$prev" = --if-missing ] && if_missing="$arg"
  prev="$arg"
done
printf '%s %s\n' "$PR_NUMBER" "$if_missing" >>"$STUB_DIR/upserts"
exit "${UPSERT_STATUS:-0}"
FAKE

sha="$(printf 'a%.0s' $(seq 1 40))"
other_sha="$(printf 'b%.0s' $(seq 1 40))"
marker='<!-- sticky-comment: timeout-minutes 42 -->'
limit_note='The job has exceeded the maximum execution time of 5m0s'
canceled_note='The operation was canceled.'
concurrency_note='Canceling since a higher priority waiting request for Rust-refs/pull/1/merge exists'

place_program "$work/bin/gh" <<'STUB' || exit 1
method=GET path="" filter="" prev="" body="" paginate=false
for arg in "$@"; do
  case "$prev" in
    -X | --method) method="$arg" ;;
    --jq) filter="$arg" ;;
  esac
  case "$arg" in
    repos/*) path="$arg" ;;
    body=@*) body="$(cat "${arg#body=@}")" ;;
    --paginate) paginate=true ;;
  esac
  prev="$arg"
done
short="${path#repos/*/*/}"
short="${short%%\?*}"
per_page=100
case "$path" in
  *per_page=*) per_page="${path##*per_page=}"; per_page="${per_page%%&*}" ;;
esac
completed_only=false
case "$path" in
  *'status=completed'*) completed_only=true ;;
esac
source_file=""
case "$method:$short" in
  GET:check-runs/*/annotations) kind=ANNOTATIONS; id="${short#check-runs/}"; source_file="$STUB_DIR/annotations/${id%/annotations}.json" ;;
  GET:commits/*/pulls) kind=PULLS; source_file="$STUB_DIR/pulls.json" ;;
  GET:actions/workflows/*/runs) kind=RUNS; source_file="$STUB_DIR/runs.json" ;;
  GET:actions/runs/*/jobs) kind=JOBS; id="${short#actions/runs/}"; source_file="$STUB_DIR/jobs/${id%/jobs}.json" ;;
  GET:issues/*/comments) kind=COMMENTS; source_file="$STUB_DIR/comments.json" ;;
  POST:issues/*/comments) kind=POST ;;
  PATCH:issues/comments/*) kind=PATCH ;;
  *) kind=UNKNOWN ;;
esac
count_file="$STUB_DIR/count-$kind"
count=$(($(cat "$count_file" 2>/dev/null || echo 0) + 1))
echo "$count" >"$count_file"
fails_var="FAIL_$kind"
failing=false
[ "$kind" = UNKNOWN ] && failing=true
[ "$count" -le "${!fails_var:-0}" ] && failing=true
[ -n "$source_file" ] && [ ! -f "$source_file" ] && failing=true
[ "$kind" = RUNS ] && [ "$completed_only" = false ] && failing=true
if [ "$failing" = true ]; then
  echo "$method-FAILED $short" >>"$STUB_DIR/calls"
  echo "gh: HTTP 502" >&2
  exit 1
fi
echo "$method $short" >>"$STUB_DIR/calls"
if [ "$method" != GET ]; then
  printf '%s' "$body" >"$STUB_DIR/body"
  echo '{}'
  exit 0
fi
if [ "$kind" = RUNS ]; then
  jq --argjson n "$per_page" '.workflow_runs |= .[:$n]' "$source_file" | jq -r "${filter:-.}"
  exit
fi
pages=("$source_file")
if [ "$paginate" = true ]; then
  for extra in "${source_file%.json}".[0-9]*.json; do
    [ -f "$extra" ] && pages+=("$extra")
  done
fi
for page in "${pages[@]}"; do
  jq -r "${filter:-.}" "$page" || exit 1
done
STUB

place_program "$work/bin/sleep" <<'SLEEP' || exit 1
[ -n "${STUB_DIR:-}" ] || exit 1
printf '%s\n' "$*" >>"$STUB_DIR/sleeps"
SLEEP

# ケースの置き場を作る。置き場のパスは、呼んだ側の変数 `dir` に入れる。置き場を作れなければ、表ごと終了コード 1 で止める
# (`$(new_case)` と呼ぶと、サブシェルしか止まらず、`dir` も入らない)。
new_case() {
  dir="$(mktemp -d "$work/case-XXXXXX")" || exit 1
  mkdir -p "$dir/annotations" "$dir/jobs"
  : >"$dir/calls"
}

# ファイル $1 の、行 $2 と等しい最初の行($4 を渡せば、行 `  $4:` より後で最初のもの)を $3 に置き換える($3 が空なら消す)。
# 置き換える行が無いか、書けなければ、表ごと終了コード 1 で止める。
replace_line() {
  local file="$1"
  OLD="$2" NEW="$3" AFTER="${4:+  $4:}" awk '
    BEGIN { armed = ENVIRON["AFTER"] == "" }
    { target = armed && !done && $0 == ENVIRON["OLD"] }
    target { done = 1; if (ENVIRON["NEW"] != "") print ENVIRON["NEW"]; next }
    $0 == ENVIRON["AFTER"] { armed = 1 }
    { print }
    END { exit !done }' "$file" >"$file.new" || exit 1
  mv "$file.new" "$file" || exit 1
}

# ジョブ 1 つの JSON を出す。
# $1 id
# $2 名前
# $3 所要の秒(`-` なら completed_at を null にする)
# $4 conclusion
job_json() {
  jq -n --argjson id "$1" --arg name "$2" --arg seconds "$3" --arg conclusion "$4" '
    "2026-01-01T00:00:00Z" as $start
    | {id: $id, name: $name, conclusion: $conclusion, started_at: $start,
       completed_at: (if $seconds == "-" then null else ($start | fromdateiso8601) + ($seconds | tonumber) | todateiso8601 end)}'
}

# 渡したジョブの JSON を配列にして、置き場 $1 の `jobs.json` に置く。
# $2.. ジョブの JSON
place_jobs() {
  local target="$1"
  shift
  printf '%s\n' "$@" | jq -s '.' >"$target/jobs.json"
}

# 渡したジョブの JSON を jobs の API の答えの形にして、置き場 $1 の `jobs/<run の id>.json` に置く。
# $2 run の id
# $3.. ジョブの JSON
place_run_jobs() {
  local target="$1" run="$2"
  shift 2
  printf '%s\n' "$@" | jq -s '{jobs: .}' >"$target/jobs/$run.json"
}

# 注釈の JSON の配列を、置き場 $1 の `annotations/<id>.json` に置く。
# $2 ジョブの id
# $3.. 注釈の文(並べた順に置く)
place_annotation() {
  local target="$1" id="$2"
  shift 2
  jq -n '$ARGS.positional | map({message: .})' --args "$@" >"$target/annotations/$id.json"
}

# 注釈の 2 ページ目からのページを、置き場 $1 の `annotations/<id>.<ページ>.json` に置く。
# $2 ジョブの id
# $3 ページの番号(2 から)
# $4.. 注釈の文(並べた順に置く)
place_annotation_page() {
  local target="$1" id="$2" page="$3"
  shift 3
  jq -n '$ARGS.positional | map({message: .})' --args "$@" >"$target/annotations/$id.$page.json"
}

# ワークフローのジョブ 1 つの行を出す。ステップには、照合が読まない `name:`・`timeout-minutes:` をステップと `with:` の下に置く。
# $1 id
# $2 name の値(`-` なら name の行を置かない)
# $3 timeout-minutes の値(`-` なら行を置かない)
# $4 設計上の待ちの秒(`-` なら行を置かない)
# $5 所要の見積もりの秒(`-` なら行を置かない)
workflow_job() {
  printf '  %s:\n' "$1"
  [ "$2" = - ] || printf '    name: %s\n' "$2"
  printf '    runs-on: ubuntu-latest\n'
  [ "$4" = - ] || printf '    # 設計上の待ち: %s 秒\n' "$4"
  [ "$5" = - ] || printf '    # 所要の見積もり: %s 秒\n' "$5"
  [ "$3" = - ] || printf '    timeout-minutes: %s\n' "$3"
  printf '    steps:\n      - name: step\n        timeout-minutes: 1\n        uses: actions/step@v1\n'
  printf '        with:\n          name: step\n          timeout-minutes: 1\n'
}

# 根 $1 の下のパス $2 に、標準入力のジョブの行を `jobs:` の下に並べたワークフローを置く。
place_workflow() {
  { printf 'name: W\n\non:\n  push:\n\njobs:\n' && cat; } | place_file_under "$1" "$2"
}

# 置き場 $1 でスクリプトを走らせ、標準出力を置き場の `stdout`、標準エラーを `stderr` に残す。$2 から `--` の前までは環境の
# 差し替えで、`-u <名前>` はその変数を既定の値からも外し、`<名前>=<値>` は既定の値に足す・上書きする。`--` の後ろはスクリプトへの引数。
run_script() {
  local target="$1" unset_flags=(-u GITHUB_OUTPUT) assignments=() defaults=() kept=() default
  shift
  defaults=(GITHUB_REPOSITORY=owner/repo RUN_CONCLUSION=success RUN_URL=https://example.test/run/1 HEAD_SHA="$sha"
    HEAD_REPOSITORY=owner/repo RUN_EVENT=pull_request WORKFLOW_ID=42 TIMEOUT_MINUTES_RETRY_WAIT=0)
  while [ $# -gt 0 ] && [ "$1" != -- ]; do
    if [ "$1" = -u ]; then
      unset_flags+=(-u "$2")
      kept=()
      for default in "${defaults[@]}"; do
        [ "${default%%=*}" = "$2" ] || kept+=("$default")
      done
      defaults=(${kept[@]+"${kept[@]}"})
      shift 2
      continue
    fi
    assignments+=("$1")
    shift
  done
  shift
  env "${unset_flags[@]}" STUB_DIR="$target" PATH="$work/bin:$PATH" \
    STICKY_COMMENT_RETRY_WAIT=0 GITHUB_STEP_SUMMARY="$target/summary" \
    ${defaults[@]+"${defaults[@]}"} ${assignments[@]+"${assignments[@]}"} \
    bash "$script" "$@" >"$target/stdout" 2>"$target/stderr"
}

# 置き場 $1 の `calls` を `;` でつないで出す。
calls_of() {
  paste -sd ';' "$1/calls"
}

# 置き場 $1 のファイル $2 の行を `;` でつないで出す(ファイルが無ければ `(無し)`)。
lines_of() {
  if [ -f "$1/$2" ]; then
    paste -sd ';' "$1/$2"
    return
  fi
  printf '(無し)'
}

# 置き場 $1 の `stdout` の行の種類とジョブ名を `<種類>:<ジョブ名>` にして `,` でつないで出す。
rows_of() {
  awk -F '\t' '{ printf "%s%s:%s", separator, $1, $2; separator = "," }' "$1/stdout"
}

# 置き場 $1 の `stdout` の行の詳細を `,` でつないで出す。
details_of() {
  awk -F '\t' '{ printf "%s%s", separator, $3; separator = "," }' "$1/stdout"
}

# 置き場 $1 で照合の形を走らせ、`exit=<終了コード> rows=<行> calls=<呼ばれ方>` を出す。$2 からは `run_script` の残りの引数。
judge_answer() {
  local target="$1" status
  shift
  run_script "$target" "$@"
  status=$?
  printf 'exit=%s rows=%s calls=%s' "$status" "$(rows_of "$target")" "$(calls_of "$target")"
}

# 置き場 $1 で照合の形・`--recent-runs` の形を走らせ、`judge_answer` の後ろに ` details=<詳細>` を足して出す。
judge_answer_with_details() {
  local answer
  answer="$(judge_answer "$@")"
  printf '%s details=%s' "$answer" "$(details_of "$1")"
}

# 置き場 $1 で `--comment` の形・使い方の誤りを走らせ、`exit=<終了コード> calls=<呼ばれ方>` を出す。$2 からは `run_script` の残りの引数。
calls_answer() {
  local target="$1" status
  shift
  run_script "$target" "$@"
  status=$?
  printf 'exit=%s calls=%s' "$status" "$(calls_of "$target")"
}

# `upsert-sticky-comment.sh` を差し替えた根で、置き場 $1 の `rows.tsv` を `--comment` に渡して走らせ、
# `exit=<終了コード> upserts=<差し替えの呼ばれ方を ; でつないだもの>` を出す。$2 からは `run_script` の環境の差し替え。
fake_upsert_answer() {
  local target="$1" status script="$fake_upsert_script"
  shift
  run_script "$target" "$@" -- --comment "$target/rows.tsv"
  status=$?
  printf 'exit=%s upserts=%s' "$status" "$(lines_of "$target" upserts)"
}

# 置き場 $1 の標準エラーが空でなければ `あり`、空なら `無し` を出す。
stderr_presence_of() {
  local presence=無し
  [ -s "$1/stderr" ] && presence=あり
  printf '%s' "$presence"
}

# 置き場 $1 の標準出力に `::error::` で始まる行があれば `あり`、無ければ `無し` を出す。
error_presence_of() {
  local presence=無し
  grep -q '^::error::' "$1/stdout" 2>/dev/null && presence=あり
  printf '%s' "$presence"
}

# 置き場 $1 の Step Summary に、行 $2 とちょうど等しい行があれば `あり`、無ければ `無し` を出す。
summary_line_presence_of() {
  local presence=無し
  grep -qxF -- "$2" "$1/summary" 2>/dev/null && presence=あり
  printf '%s' "$presence"
}

# 置き場 $1 に最後に書き込んだ本文に、行 $2 とちょうど等しい行があれば `あり`、無ければ `無し` を出す。
body_line_presence_of() {
  local presence=無し
  grep -qxF -- "$2" "$1/body" 2>/dev/null && presence=あり
  printf '%s' "$presence"
}

# 置き場 $1 に最後に書き込んだ本文を出す(書き込みが無ければ `(無し)`)。
written_body_of() {
  if [ -f "$1/body" ]; then
    cat "$1/body"
    return
  fi
  printf '(無し)'
}

workflow=.github/workflows/w.yml

# 置き場を作り、渡したジョブの行のワークフローを置く。照合の引数は呼んだ側の配列 `judge` に入れる。
# $@ ワークフローのジョブの行(`workflow_job` の引数を `|` でつないだもの)
new_judge_case() {
  local job_line
  new_case
  for job_line in "$@"; do
    IFS='|' read -r -a job_fields <<<"$job_line"
    workflow_job "${job_fields[@]}"
  done | place_workflow "$root" "$workflow"
  judge=(-- "$dir/jobs.json" "$workflow")
}

# --- 照らす(照合) ---

new_judge_case 'a|a|5|0|-' 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 10 a 201 success)" "$(job_json 11 b 200 success)"
report 'exit=1 rows=上回る:a calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'T1 成功した run で、所要の 1.5 倍に待ちを足した値が、置いた値の 5 分単位の上限を超えるジョブだけを知らせる'
report "$(printf '上回る\ta\t所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分')" "$(head -n 1 "$dir/stdout")" \
  'T1d 上回る行は、所要・待ちと、決め方の値・置いた値を分で出す'

new_judge_case 'a|a|5|4|-' 'b|b|5|3|-'
place_jobs "$dir" "$(job_json 10 a 198 success)" "$(job_json 11 b 198 success)"
report 'exit=1 rows=上回る:a calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'T2 待ちを足して初めて超えるジョブを知らせ、待ちを 1.5 倍しない'

new_judge_case 'a|a|7|0|-' 'b|b|7|0|-'
place_jobs "$dir" "$(job_json 10 a 201 success)" "$(job_json 11 b 200 success)"
report 'exit=1 rows=上回る:a calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'T3 置いた値が 5 の倍数でないときも、5 分単位の値で比べる'

new_judge_case 'a|a|5|0|201' 'b|b|5|0|200'
place_jobs "$dir" "$(job_json 10 a 10 success)" "$(job_json 11 b 10 success)"
report 'exit=1 rows=上回る:a calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'T4 見積もりが所要より大きければ見積もりで照らす(足さない)'
report "$(printf '上回る\ta\t所要 10 秒・見積もり 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分')" "$(head -n 1 "$dir/stdout")" \
  'T4d 見積もりのある上回る行は、見積もりも出す'

new_judge_case 'a|a|5|0|10' 'b|b|5|0|10'
place_jobs "$dir" "$(job_json 10 a 201 success)" "$(job_json 11 b 200 success)"
report 'exit=1 rows=上回る:a calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'T4b 所要が見積もりより大きければ所要で照らす'

new_judge_case 'a|a|5|0|-' 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 10 a 1000 success)" "$(job_json 11 b 300 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
report 'exit=1 rows=切られた:b calls=GET check-runs/11/annotations' \
  "$(judge_answer "$dir" RUN_CONCLUSION=cancelled "${judge[@]}")" \
  'T5 取り消された run では、成功したジョブを所要で照らさない'

new_judge_case 'a|a|5|0|-' 'b|b|5|0|-' 'c|c|5|0|-'
place_jobs "$dir" "$(job_json 10 a 1000 success)" "$(job_json 12 c 30 failure)" "$(job_json 11 b 300 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
place_annotation "$dir" 12 "$limit_note" "$canceled_note"
report 'exit=1 rows=切られた:b calls=GET check-runs/11/annotations' \
  "$(judge_answer "$dir" RUN_CONCLUSION=failure "${judge[@]}")" \
  'T5f 失敗した run でも、成功したジョブを所要で照らさず、失敗したジョブの注釈は引かない'

new_judge_case 'b|b|5|0|-' 'd|d|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled)" "$(job_json 13 d 30 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
place_annotation "$dir" 13 "$concurrency_note" "$canceled_note"
report 'exit=1 rows=切られた:b calls=GET check-runs/11/annotations;GET check-runs/13/annotations' \
  "$(judge_answer "$dir" RUN_CONCLUSION=cancelled "${judge[@]}")" \
  'T6 上限切れの注釈がある取り消しだけを知らせ、concurrency の取り消しは知らせない'

new_judge_case 'b|b|5|0|-' 'd|d|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled)" "$(job_json 13 d 30 cancelled)"
place_annotation "$dir" 11 "$canceled_note" "$limit_note"
place_annotation "$dir" 13 "$canceled_note" "$concurrency_note"
report 'exit=1 rows=切られた:b calls=GET check-runs/11/annotations;GET check-runs/13/annotations' \
  "$(judge_answer "$dir" RUN_CONCLUSION=cancelled "${judge[@]}")" \
  'T6o 上限切れの注釈が 2 つ目にあっても切られたと読む'

new_judge_case 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled)" "$(job_json 19 z 300 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
place_annotation "$dir" 19 "$limit_note" "$canceled_note"
report 'exit=1 rows=切られた:b calls=GET check-runs/11/annotations' \
  "$(judge_answer "$dir" RUN_CONCLUSION=cancelled "${judge[@]}")" \
  'T6x ワークフローのファイルに無い名前の取り消されたジョブは、注釈を引かない'

new_judge_case 'b|b|5|0|-' 'd|d|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled)" "$(job_json 13 d 30 cancelled)"
place_annotation "$dir" 11 "$canceled_note"
place_annotation_page "$dir" 11 2 "$limit_note"
place_annotation "$dir" 13 "$canceled_note"
place_annotation_page "$dir" 13 2 "$concurrency_note"
report 'exit=1 rows=切られた:b calls=GET check-runs/11/annotations;GET check-runs/13/annotations' \
  "$(judge_answer "$dir" RUN_CONCLUSION=cancelled "${judge[@]}")" \
  'T6p 上限切れの注釈が 2 ページ目にしか無くても、ページを送って切られたと読む'

new_judge_case 'f|fmt / clippy / test|5|0|-'
fmt_jobs=()
for id in 31 32 33 34 35; do fmt_jobs+=("$(job_json "$id" 'fmt / clippy / test' 300 cancelled)"); done
place_jobs "$dir" "${fmt_jobs[@]}"
for id in 31 32 33 34 35; do place_annotation "$dir" "$id" "$limit_note" "$canceled_note"; done
report 'exit=1 rows=切られた:fmt / clippy / test,照らせない:fmt / clippy / test calls=GET check-runs/31/annotations details=所要 300 秒で上限で切られた,取り消されたジョブが main の yml の同じ名前のジョブの数(1)より多い(残りの 4 件は注釈を引かない)' \
  "$(judge_answer_with_details "$dir" RUN_CONCLUSION=cancelled "${judge[@]}")" \
  'T6d 同じ名前の取り消されたジョブが main の yml のその名前のジョブの数より多ければ、超えた分は注釈を引かずに照らせないの 1 行にまとめる'

new_judge_case 'x1|x|5|0|-' 'x2|x|5|0|-'
place_jobs "$dir" "$(job_json 41 x 300 cancelled)" "$(job_json 42 x 300 cancelled)" "$(job_json 43 x 300 cancelled)"
for id in 41 42 43; do place_annotation "$dir" "$id" "$limit_note" "$canceled_note"; done
report 'exit=1 rows=切られた:x,切られた:x,照らせない:x calls=GET check-runs/41/annotations;GET check-runs/42/annotations details=所要 300 秒で上限で切られた,所要 300 秒で上限で切られた,取り消されたジョブが main の yml の同じ名前のジョブの数(2)より多い(残りの 1 件は注釈を引かない)' \
  "$(judge_answer_with_details "$dir" RUN_CONCLUSION=cancelled "${judge[@]}")" \
  'T6e main の yml に同じ名前のジョブが 2 つあれば、その名前の取り消されたジョブは 2 件まで注釈を引く'

new_judge_case 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
report 'exit=1 rows=注釈を読めない:b calls=GET-FAILED check-runs/11/annotations;GET-FAILED check-runs/11/annotations;GET-FAILED check-runs/11/annotations' \
  "$(judge_answer "$dir" RUN_CONCLUSION=cancelled FAIL_ANNOTATIONS=9 "${judge[@]}")" \
  'T7 取り消されたジョブの注釈を 3 回とも読めなければ、読めないと知らせる'

new_judge_case 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
report 'exit=1 rows=切られた:b calls=GET-FAILED check-runs/11/annotations;GET check-runs/11/annotations' \
  "$(judge_answer "$dir" RUN_CONCLUSION=cancelled FAIL_ANNOTATIONS=1 "${judge[@]}")" \
  'T7r 注釈の問い合わせが一時的に失敗しても、やり直して読む'

new_judge_case 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled)"
printf '{"message": "not an array"}' >"$dir/annotations/11.json"
report 'exit=1 rows=注釈を読めない:b calls=GET check-runs/11/annotations' \
  "$(judge_answer "$dir" RUN_CONCLUSION=cancelled "${judge[@]}")" \
  'T7u 注釈の答えを注釈の配列として読めなければ、読めないと知らせる'

new_judge_case 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled | jq '.id = "x11"')"
report 'exit=1 rows=注釈を読めない:b calls=' \
  "$(judge_answer "$dir" RUN_CONCLUSION=cancelled "${judge[@]}")" \
  'T7n 取り消されたジョブの id が数字でなければ、注釈を引かずに読めないと知らせる'

new_judge_case 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
run_script "$dir" RUN_CONCLUSION=cancelled FAIL_ANNOTATIONS=9 TIMEOUT_MINUTES_RETRY_WAIT=3 "${judge[@]}"
report 'sleeps=3;6' "sleeps=$(lines_of "$dir" sleeps)" \
  'T7w 問い合わせの n 回目の失敗の後に、n × TIMEOUT_MINUTES_RETRY_WAIT 秒待ち、3 回目の失敗の後は待たない'

new_judge_case 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 11 b 300 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
run_script "$dir" -u TIMEOUT_MINUTES_RETRY_WAIT RUN_CONCLUSION=cancelled FAIL_ANNOTATIONS=9 "${judge[@]}"
report 'sleeps=2;4' "sleeps=$(lines_of "$dir" sleeps)" \
  'T7d TIMEOUT_MINUTES_RETRY_WAIT が無ければ、待ちは 2 秒ずつ延びる'

new_judge_case 'a|a|5|0|-' 'n|n|5|0|-'
place_jobs "$dir" "$(job_json 10 a 201 success)" "$(job_json 14 s 0 skipped)" "$(job_json 15 n - success)"
report 'exit=1 rows=上回る:a calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'T8 skipped のジョブと終わりの時刻の無いジョブは照らさない'

new_judge_case 'a|a|5|0|-' 'm|m|5|0|-'
place_jobs "$dir" "$(job_json 10 a 201 success)" "$(job_json 17 m 201 success | jq '.started_at = null')"
report 'exit=1 rows=上回る:a calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'T8s 始まりの時刻の無いジョブは照らさない'

new_judge_case 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 11 b 200 success)"
report 'exit=0 rows= calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'T0 知らせることが無ければ何も出さずに 0'

new_judge_case 'a|a|4|0|-' 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 10 a 1 success)" "$(job_json 11 b 200 success)"
report 'exit=1 rows=上回る:a calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'T9 置いた値が 5 分より短ければ、所要 1 秒でも知らせる'

# --- 照らせない(知らせる側に倒れる)。どれも同じ run に、照らせて当たらない b を置く ---

b_job='b|b|5|0|-'
b_and_x_jobs=("$(job_json 16 x 10 success)" "$(job_json 11 b 10 success)")
not_in_main='main の yml に無い(この PR で足した・名前を変えたジョブなら、マージの後に照らされる)'

new_judge_case "$b_job"
place_jobs "$dir" "${b_and_x_jobs[@]}"
report "exit=1 rows=照らせない:x calls= details=$not_in_main" "$(judge_answer_with_details "$dir" "${judge[@]}")" \
  'U1 ジョブ名が main の yml に無ければ知らせ、詳細はマージの後に照らされることを言う'

new_judge_case 'x|x|-|0|-' "$b_job"
place_jobs "$dir" "${b_and_x_jobs[@]}"
report 'exit=1 rows=照らせない:x calls= details=timeout-minutes が無い' "$(judge_answer_with_details "$dir" "${judge[@]}")" \
  'U2 timeout-minutes が無いジョブを知らせる'

new_judge_case 'x|x|${{ inputs.minutes }}|0|-' "$b_job"
place_jobs "$dir" "${b_and_x_jobs[@]}"
report 'exit=1 rows=照らせない:x calls= details=timeout-minutes が整数でない' "$(judge_answer_with_details "$dir" "${judge[@]}")" \
  'U3 timeout-minutes が整数でないジョブを知らせる'

new_judge_case 'x|x|5|-|-' "$b_job"
place_jobs "$dir" "${b_and_x_jobs[@]}"
report 'exit=1 rows=照らせない:x calls= details=設計上の待ちの行が無い' "$(judge_answer_with_details "$dir" "${judge[@]}")" \
  'U4 設計上の待ちの行が無いジョブを知らせる(0 と読まない)'

new_judge_case 'x|x|5|-|-' "$b_job"
replace_line "$root/$workflow" '    runs-on: ubuntu-latest' $'    runs-on: ubuntu-latest\n    # この行は 設計上の待ち: 0 秒 の書き方を説明する'
place_jobs "$dir" "${b_and_x_jobs[@]}"
report 'exit=1 rows=照らせない:x calls= details=設計上の待ちの行が無い' "$(judge_answer_with_details "$dir" "${judge[@]}")" \
  'U4m 説明の文の途中に設計上の待ちの語がある行を、待ちの行と読まない'

new_judge_case 'x|x|5|-|-' "$b_job"
replace_line "$root/$workflow" '    runs-on: ubuntu-latest' $'    runs-on: ubuntu-latest\n    # 設計上の待ち: 0 秒です'
place_jobs "$dir" "${b_and_x_jobs[@]}"
report 'exit=1 rows=照らせない:x calls= details=設計上の待ちの行が無い' "$(judge_answer_with_details "$dir" "${judge[@]}")" \
  'U4a 秒の後ろに文字が続く行を、待ちの行と読まない'

new_judge_case 'x|x|5|0|-' "$b_job"
replace_line "$root/$workflow" '    # 設計上の待ち: 0 秒' $'    # 設計上の待ち: 0 秒\n    # 設計上の待ち: 0 秒'
place_jobs "$dir" "${b_and_x_jobs[@]}"
report 'exit=1 rows=照らせない:x calls= details=設計上の待ちの行が 2 つ以上ある' \
  "$(judge_answer_with_details "$dir" "${judge[@]}")" \
  'U5 設計上の待ちの行が 2 つあるジョブを知らせる'

new_judge_case 'x|x|5|0|10' "$b_job"
replace_line "$root/$workflow" '    # 所要の見積もり: 10 秒' $'    # 所要の見積もり: 10 秒\n    # 所要の見積もり: 10 秒'
place_jobs "$dir" "${b_and_x_jobs[@]}"
report 'exit=1 rows=照らせない:x calls= details=所要の見積もりの行が 2 つ以上ある' \
  "$(judge_answer_with_details "$dir" "${judge[@]}")" \
  'U5e 所要の見積もりの行が 2 つあるジョブを知らせる'

new_judge_case 'x1|x|5|0|-' 'x2|x|5|0|-' "$b_job"
place_jobs "$dir" "${b_and_x_jobs[@]}"
report 'exit=1 rows=照らせない:x calls= details=main の yml に同じ名前のジョブが 2 つ以上ある' \
  "$(judge_answer_with_details "$dir" "${judge[@]}")" \
  'U6 同じ名前のジョブが yml に 2 つあれば知らせる'

unreadable='ワークフローのファイルを読めない'

new_case
place_jobs "$dir" "${b_and_x_jobs[@]}"
report "exit=1 rows=照らせない:x,照らせない:b calls= details=$unreadable,$unreadable" \
  "$(judge_answer_with_details "$dir" -- "$dir/jobs.json" .github/workflows/missing.yml)" \
  'U7 ワークフローのファイルが無ければ、照らすジョブをすべて読めないと知らせる'

new_case
{
  workflow_job x x 5 0 -
  workflow_job b b 5 0 -
} | place_workflow "$root" .github/x.yml
place_jobs "$dir" "${b_and_x_jobs[@]}"
report "exit=1 rows=照らせない:x,照らせない:b calls= details=$unreadable,$unreadable" \
  "$(judge_answer_with_details "$dir" -- "$dir/jobs.json" .github/workflows/../x.yml)" \
  'U8 パスが .github/workflows/ の直下の名前の形でなければ、ファイルを読まずに読めないと知らせる'

new_judge_case 'x|-|5|0|-' "$b_job"
place_jobs "$dir" "$(job_json 16 x 201 success)" "$(job_json 11 b 10 success)"
report 'exit=1 rows=上回る:x calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'U9 name: の無いジョブは id で合わせる'

new_judge_case "$b_job"
printf '{"jobs": []}' >"$dir/jobs.json"
report 'exit=1 rows= calls= stderr=あり' "$(judge_answer "$dir" "${judge[@]}") stderr=$(stderr_presence_of "$dir")" \
  'U10 jobs の JSON が配列でなければ、理由を標準エラーに出して 1 で終わり、gh を呼ばない'

new_judge_case "q|'q y'|5|0|-" 'r|"r z"|5|0|-' "$b_job"
place_jobs "$dir" "$(job_json 20 'q y' 201 success)" "$(job_json 21 'r z' 201 success)" "$(job_json 11 b 10 success)"
report 'exit=1 rows=上回る:q y,上回る:r z calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'U11 引用符で囲んだ name: は、引用符を除いた名前で合わせる'

new_judge_case 'x|x # 説明|5|0|-' "$b_job"
place_jobs "$dir" "$(job_json 16 x 201 success)" "$(job_json 11 b 10 success)"
report 'exit=1 rows=上回る:x calls=' "$(judge_answer "$dir" "${judge[@]}")" \
  'U12 name: の行末のコメントは名前に入れない'

# --- 照らして output に渡す(--to-output)。jobs は jobs/77.json に置き、GITHUB_OUTPUT は置き場の output ---

to_output=(-- --to-output 77 "$workflow")
jobs_77_get='GET actions/runs/77/jobs'

# 置き場 $1 で `--to-output` を走らせ、`judge_answer` の後ろに ` output=<output のキーを , でつないだもの(無ければ (無し))>` を
# 足して出す。$2 からは `run_script` の残りの引数。
to_output_answer() {
  local target="$1" answer keys='(無し)'
  answer="$(judge_answer "$@")"
  [ -f "$target/output" ] && keys="$(sed 's/=.*//' "$target/output" | paste -sd ',' -)"
  printf '%s output=%s' "$answer" "$keys"
}

# 置き場 $1 の output の `rows=` の値を base64 から戻して出す。
output_rows_of() {
  sed -n 's/^rows=//p' "$1/output" 2>/dev/null | jq -j -R '@base64d'
}

new_judge_case 'a|a|5|0|-' 'b|b|5|0|-'
place_run_jobs "$dir" 77 "$(job_json 10 a 201 success)" "$(job_json 11 b 200 success)"
report "exit=0 rows=上回る:a calls=$jobs_77_get output=rows,judged summary=あり" \
  "$(to_output_answer "$dir" GITHUB_OUTPUT="$dir/output" "${to_output[@]}") summary=$(summary_line_presence_of "$dir" '| 上回る | `a` | 所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分 |')" \
  'O1 行があっても 0 で終わり、行を出して Step Summary に書き、output に rows と judged を書く'
report "$(printf '上回る\ta\t所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分')" "$(output_rows_of "$dir")" \
  'O1d output の rows は、照合の行を base64 にしたもの'

new_judge_case 'b|b|5|0|-'
place_run_jobs "$dir" 77 "$(job_json 11 b 200 success)"
report "exit=0 rows= calls=$jobs_77_get output=rows=;judged=true" \
  "$(judge_answer "$dir" GITHUB_OUTPUT="$dir/output" "${to_output[@]}") output=$(lines_of "$dir" output)" \
  'O2 行が無ければ、rows を空にして judged を書く'

new_judge_case 'b|b|5|0|-'
place_run_jobs "$dir" 77 "$(job_json 11 b 200 success)"
report "exit=1 rows= calls=GET-FAILED actions/runs/77/jobs;GET-FAILED actions/runs/77/jobs;GET-FAILED actions/runs/77/jobs output=(無し)" \
  "$(to_output_answer "$dir" GITHUB_OUTPUT="$dir/output" FAIL_JOBS=9 "${to_output[@]}")" \
  'O3 jobs を 3 回とも引けなければ、output を書かずに 1'

new_judge_case 'b|b|5|0|-'
printf '{"jobs": [1]}' >"$dir/jobs/77.json"
report "exit=1 rows= calls=$jobs_77_get output=(無し)" \
  "$(to_output_answer "$dir" GITHUB_OUTPUT="$dir/output" "${to_output[@]}")" \
  'O3u jobs をジョブの配列として読めなければ、output を書かずに 1'

new_judge_case 'b|b|5|0|-'
place_run_jobs "$dir" 77 "$(job_json 11 b 300 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
run_script "$dir" RUN_CONCLUSION=cancelled GITHUB_OUTPUT="$dir/output" "${to_output[@]}"
to_output_rows="$(output_rows_of "$dir")"
pr_7="$(jq -n --arg sha "$sha" --arg other "$other_sha" '{number: 7, head: {sha: $sha, repo: {full_name: "owner/repo"}}, merge_commit_sha: $other}')"
new_case
printf '%s\n' "$to_output_rows" >"$dir/rows.tsv"
printf '[%s]' "$pr_7" >"$dir/pulls.json"
printf '[]' >"$dir/comments.json"
round_trip_answer="$(calls_answer "$dir" RUN_CONCLUSION=cancelled -- --comment "$dir/rows.tsv")"
report "exit=0 calls=GET commits/$sha/pulls;GET issues/7/comments;POST issues/7/comments line=あり" \
  "$round_trip_answer line=$(body_line_presence_of "$dir" '- 切られた `b`: 所要 300 秒で上限で切られた')" \
  'O4 output の rows を戻して --comment に渡すと、切られた行を貼る(2 つの形の行の形が合う)'

# --- 知らせる(--comment)。rows のファイルは照合の出力の形で置く ---

above_row="$(printf '上回る\ta\t所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分')"
pr_9="$(jq -n --arg sha "$sha" --arg other "$other_sha" '{number: 9, head: {sha: $sha, repo: {full_name: "owner/repo"}}, merge_commit_sha: $other}')"
pulls_get="GET commits/$sha/pulls"
comments_get='GET issues/7/comments'
comment_post='POST issues/7/comments'

# 置き場を作り、rows のファイル(`rows.tsv`)・PR の一覧・コメントの一覧を置く。
# $1 rows のファイルの中身(空なら行の無いファイル)
# $2 `pulls.json` の中身
# $3 `comments.json` の中身
new_comment_case() {
  new_case
  if [ -n "$1" ]; then printf '%s\n' "$1" >"$dir/rows.tsv"; else : >"$dir/rows.tsv"; fi
  printf '%s' "$2" >"$dir/pulls.json"
  printf '%s' "$3" >"$dir/comments.json"
}

# 知らせる本文を出す。
# $1 行の 1 行
# $2 種類の 1 文
notice_body_with() {
  printf '%s\nCI の上限の照合(https://example.test/run/1)で、ci-trace.yml の冒頭の決め方と食い違うジョブがある。\n\n%s\n\n%s' \
    "$marker" "$1" "$2"
}

above_body="$(notice_body_with '- 上回る `a`: 所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分' \
  'ci-trace.yml の冒頭の決め方で上限を出し直す。置いた値は main の yml の値で、この PR で上限を直しているならマージの後は当たらない。')"
resolved_body="$(printf '%s\n直近の run(https://example.test/run/1)では、上限と食い違うジョブは無い。' "$marker")"
actions_user='{login: "github-actions[bot]", type: "Bot"}'
sticky_101="$(jq -n --arg body "$marker"$'\n前の知らせ' "[{id: 101, user: $actions_user, body: \$body}]")"

new_comment_case "$above_row" "[$pr_7]" '[]'
report "exit=0 calls=$pulls_get;$comments_get;$comment_post" "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N1 行があれば、コミットに結び付く PR へ、ワークフローの id を入れた marker で貼る'
report "$above_body" "$(written_body_of "$dir")" \
  'N1b 貼る本文は、marker の行・見出し・行ごとの種類とジョブ名と詳細・種類ごとの 1 文の順に並ぶ'

new_comment_case "$(printf '切られた\tb\t所要 300 秒で上限で切られた')" "[$pr_7]" '[]'
report "exit=0 calls=$pulls_get;$comments_get;$comment_post" \
  "$(calls_answer "$dir" RUN_CONCLUSION=cancelled -- --comment "$dir/rows.tsv")" \
  'N1c 取り消された run でも、切られた行があれば貼る'
report "$(notice_body_with '- 切られた `b`: 所要 300 秒で上限で切られた' 'ci-trace.yml の冒頭「切られたら」の順で扱う。')" \
  "$(written_body_of "$dir")" \
  'N1k 切られた行を貼る本文は、「切られたら」の順で扱うことを言う'

new_comment_case "$(printf '照らせない\tx\ttimeout-minutes が無い')" "[$pr_7]" '[]'
calls_answer "$dir" -- --comment "$dir/rows.tsv" >/dev/null
report "$(notice_body_with '- 照らせない `x`: timeout-minutes が無い' 'yml の書き方を ci-trace.yml の冒頭の決め方に合わせる。')" \
  "$(written_body_of "$dir")" \
  'N1u 照らせない行を貼る本文は、yml の書き方を決め方に合わせることを言う'

new_comment_case "$(printf '注釈を読めない\tb\t取り消されたジョブの注釈を読めない')" "[$pr_7]" '[]'
calls_answer "$dir" RUN_CONCLUSION=cancelled -- --comment "$dir/rows.tsv" >/dev/null
report "$(notice_body_with '- 注釈を読めない `b`: 取り消されたジョブの注釈を読めない' 'ci-trace.yml の照合のジョブの権限(checks: read)を確かめる。')" \
  "$(written_body_of "$dir")" \
  'N1n 注釈を読めない行を貼る本文は、照合のジョブの権限を確かめることを言う'

new_comment_case '' "[$pr_7]" "$sticky_101"
report "exit=0 calls=$pulls_get;$comments_get;PATCH issues/comments/101" "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N2a 成功した run で行が無く、marker のコメントがあれば、解消の文で差し替える'
report "$resolved_body" "$(written_body_of "$dir")" \
  'N2ab 解消の文で差し替える本文は、marker の行と解消の文'

new_comment_case '' "[$pr_7]" '[]'
report "exit=0 calls=$pulls_get;$comments_get" "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N2b 成功した run で行が無く、marker のコメントが無ければ貼らない'

new_comment_case '' "[$pr_7]" "$sticky_101"
report 'exit=0 calls=' "$(calls_answer "$dir" RUN_CONCLUSION=cancelled -- --comment "$dir/rows.tsv")" \
  'N2c 成功しなかった run で行が無ければ、PR を引かず何も書かない'

new_comment_case '' '[]' "$sticky_101"
report "exit=0 calls=$pulls_get" "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N2d 成功した run で行が無く、結び付く PR が無ければ 0'

pr_7_merged="$(jq -n --arg sha "$sha" --arg other "$other_sha" '{number: 7, head: {sha: $other, repo: {full_name: "owner/repo"}}, merge_commit_sha: $sha}')"
new_comment_case "$above_row" "[$pr_7_merged]" '[]'
report "exit=0 calls=$pulls_get;$comments_get;$comment_post" \
  "$(calls_answer "$dir" RUN_EVENT=push -- --comment "$dir/rows.tsv")" \
  'N3 push の run は、コミットを merge_commit_sha に持つ PR へ貼る'

new_comment_case "$above_row" "[$pr_7]" '[]'
report "exit=1 calls=$pulls_get" "$(calls_answer "$dir" RUN_EVENT=push -- --comment "$dir/rows.tsv")" \
  'N3p push の run は、head.sha だけがコミットと合う PR に結び付けない'

new_comment_case "$above_row" '[]' '[]'
report "exit=1 calls=$pulls_get summary=あり error=あり" \
  "$(calls_answer "$dir" -- --comment "$dir/rows.tsv") summary=$(summary_line_presence_of "$dir" '| 上回る | `a` | 所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分 |') error=$(error_presence_of "$dir")" \
  'N4 行があって結び付く PR が無ければ、Summary と ::error:: に書いて 1'

new_comment_case "$(printf '上回る\ta|b\tx|y')" '[]' '[]'
calls_answer "$dir" -- --comment "$dir/rows.tsv" >/dev/null
report あり "$(summary_line_presence_of "$dir" '| 上回る | `ab` | xy |')" \
  'N4s Step Summary の表では、ジョブ名と詳細から | を除く'

pr_7_unrelated="$(jq -n --arg other "$other_sha" '{number: 7, head: {sha: $other, repo: {full_name: "owner/repo"}}, merge_commit_sha: $other}')"
new_comment_case "$above_row" "[$pr_7_unrelated]" '[]'
report "exit=1 calls=$pulls_get" "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N5 返った PR の head.sha も merge_commit_sha もコミットと違えば結び付けない'

pr_8_fork="$(jq -n --arg sha "$sha" --arg other "$other_sha" '{number: 8, head: {sha: $sha, repo: {full_name: "fork/repo"}}, merge_commit_sha: $other}')"
new_comment_case "$above_row" "[$pr_8_fork, $pr_7]" '[]'
report "exit=0 calls=$pulls_get;$comments_get;$comment_post" "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N5f pull_request の run で、head.sha が合っても head のリポジトリが違う PR には貼らない'

new_comment_case "$above_row" "[$pr_7, $pr_9]" '[]'
report "exit=0 calls=$pulls_get;$comments_get;$comment_post;GET issues/9/comments;POST issues/9/comments" \
  "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N5m 結び付く PR が 2 つあれば、どちらにも貼る'

new_comment_case "$above_row" "[$pr_7]" "$sticky_101"
report "exit=0 calls=$pulls_get;$comments_get;PATCH issues/comments/101" "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N6 同じワークフローの marker のコメントは差し替える'

sticky_102_other="$(jq -n "[{id: 102, user: $actions_user, body: \"<!-- sticky-comment: timeout-minutes 43 -->\\n別のワークフロー\"}]")"
new_comment_case "$above_row" "[$pr_7]" "$sticky_102_other"
report "exit=0 calls=$pulls_get;$comments_get;$comment_post" "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N6o 別のワークフローの marker のコメントは差し替えず、新しく貼る'

human_sticky_103="$(jq -n --arg body "$marker"$'\n人の投稿' '[{id: 103, user: {login: "someone", type: "User"}, body: $body}]')"
new_comment_case "$above_row" "[$pr_7]" "$human_sticky_103"
report "exit=0 calls=$pulls_get;$comments_get;$comment_post" "$(calls_answer "$dir" -- --comment "$dir/rows.tsv")" \
  'N6h 同じ marker で始まっても github-actions[bot] でないコメントは差し替えず、新しく貼る'

new_comment_case "$above_row" "[$pr_7]" '[]'
report "exit=1 calls=$pulls_get;$comments_get;POST-FAILED issues/7/comments;$comments_get;POST-FAILED issues/7/comments;$comments_get;POST-FAILED issues/7/comments" \
  "$(calls_answer "$dir" FAIL_POST=9 -- --comment "$dir/rows.tsv")" \
  'N7 コメントの書き込みが 3 回とも失敗したら 1'

new_comment_case "$(printf '上回る\ta`b|c\\td\\ne\\rf\\\\g\t所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分')" "[$pr_7]" '[]'
calls_answer "$dir" -- --comment "$dir/rows.tsv" >/dev/null
report あり "$(body_line_presence_of "$dir" '- 上回る `abcdef\g`: 所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分')" \
  'N8 ジョブ名のバッククォート・|・タブ・改行・CR は本文に出さず、\ はエスケープを戻して出す'

long_name="$(printf 'n%.0s' $(seq 1 120))"
shown_long_name="$(printf 'n%.0s' $(seq 1 100))"
new_comment_case "$(printf '上回る\t%s\t所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分' "$long_name")" "[$pr_7]" '[]'
calls_answer "$dir" -- --comment "$dir/rows.tsv" >/dev/null
report あり "$(body_line_presence_of "$dir" "- 上回る \`$shown_long_name\`: 所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分")" \
  'N8l 本文のジョブ名は 100 字に切る'

many_rows="$(for row in $(seq 1 21); do printf '上回る\tj%s\t所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分\n' "$row"; done)"
new_comment_case "$many_rows" "[$pr_7]" '[]'
calls_answer "$dir" -- --comment "$dir/rows.tsv" >/dev/null
listed_lines="$(grep -c '^- 上回る `j' "$dir/body" 2>/dev/null)"
report '20 ほか=あり' "${listed_lines:-0} ほか=$(body_line_presence_of "$dir" '- ほか 1 件')" \
  'N10 知らせる行が 21 件以上なら、20 件と残りの件数だけを出す'

upper_case_comment_label='N11 BASHOPTS で nocasematch を受け継いで呼んでも、大文字の --COMMENT を --comment と読まず、gh を呼ばずに使い方の誤りで終わる'
if nocasematch_inherited_from_bashopts; then
  new_comment_case "$above_row" "[$pr_7]" '[]'
  report 'exit=2 calls=' "$(calls_answer "$dir" BASHOPTS=nocasematch -- --COMMENT "$dir/rows.tsv")" "$upper_case_comment_label"
else
  report_skipped_nocasematch_cases "$upper_case_comment_label"
fi

new_comment_case "$above_row" "[$pr_7]" '[]'
report "exit=1 calls=GET-FAILED commits/$sha/pulls;GET-FAILED commits/$sha/pulls;GET-FAILED commits/$sha/pulls summary=あり error=あり" \
  "$(calls_answer "$dir" FAIL_PULLS=9 -- --comment "$dir/rows.tsv") summary=$(summary_line_presence_of "$dir" '| 上回る | `a` | 所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分 |') error=$(error_presence_of "$dir")" \
  'N9 PR を 3 回とも引けなければ、Summary と ::error:: に書いて 1'

new_judge_case 'a|a|5|0|-' 'b|b|5|0|-'
place_jobs "$dir" "$(job_json 10 a 201 success)" "$(job_json 11 b 200 success)"
run_script "$dir" "${judge[@]}"
judged_rows="$(cat "$dir/stdout")"
new_comment_case "$judged_rows" "[$pr_7]" '[]'
judged_comment_answer="$(calls_answer "$dir" -- --comment "$dir/rows.tsv")"
report "exit=0 calls=$pulls_get;$comments_get;$comment_post line=あり" \
  "$judged_comment_answer line=$(body_line_presence_of "$dir" '- 上回る `a`: 所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分')" \
  'N12 照合の出力をそのまま渡すと貼る(2 つの形の行の形が合う)'

for upsert_status in 1 2 3 127; do
  new_comment_case "$above_row" "[$pr_7, $pr_9]" '[]'
  expected_upserts='7 post'
  upsert_label="N13-$upsert_status upsert-sticky-comment.sh が $upsert_status で終われば、残りの PR に貼らずにその値で終わる"
  if [ "$upsert_status" = 1 ]; then
    expected_upserts='7 post;9 post'
    upsert_label='N13-1 upsert-sticky-comment.sh が 1 で終わっても残りの PR に貼り、1 で終わる'
  fi
  report "exit=$upsert_status upserts=$expected_upserts" "$(fake_upsert_answer "$dir" UPSERT_STATUS="$upsert_status")" "$upsert_label"
done

new_comment_case '' "[$pr_7]" "$sticky_101"
report 'exit=0 upserts=7 skip' "$(fake_upsert_answer "$dir")" \
  'N13s 成功した run で行が無ければ、upsert-sticky-comment.sh に --if-missing skip を渡す'

# --- 前の run を照らす(--recent-runs)。ワークフローは ci-trace.yml、件数 5、runs の一覧に run 1〜6 を置く ---

{
  workflow_job trace 'build trace' 5 0 -
  workflow_job notify '上限の知らせ' 5 0 -
} | place_workflow "$root" .github/workflows/ci-trace.yml
recent=(-- --recent-runs .github/workflows/ci-trace.yml 5)
runs_get='GET actions/workflows/ci-trace.yml/runs'

# 置き場を作り、run 1〜6(conclusion は success。$1 の番号の run だけ $2)と、run ごとに build trace のジョブ 1 つを置く。
# ジョブの id は 100 + run の番号、所要は 10 秒($3 の番号の run だけ $4 秒、conclusion は run のもの)。
new_recent_case() {
  local run conclusion seconds
  new_case
  for run in 1 2 3 4 5 6; do
    conclusion=success seconds=10
    [ "$run" = "$1" ] && conclusion="$2"
    [ "$run" = "$3" ] && seconds="$4"
    jq -n --argjson id "$run" --arg conclusion "$conclusion" \
      '{id: $id, conclusion: $conclusion, html_url: "https://example.test/runs/\($id)"}'
    place_run_jobs "$dir" "$run" "$(job_json $((100 + run)) 'build trace' "$seconds" "$conclusion")"
  done | jq -s '{workflow_runs: .}' >"$dir/runs.json"
}

jobs_get_of() {
  local run separator=""
  for run in "$@"; do
    printf '%sGET actions/runs/%s/jobs' "$separator" "$run"
    separator=';'
  done
}

new_recent_case - - 3 201
recent_answer="$(judge_answer_with_details "$dir" "${recent[@]}")"
run_3_url=無し
[[ "$recent_answer" == *'https://example.test/runs/3'* ]] && run_3_url=あり
report "exit=1 rows=上回る:build trace calls=$runs_get;$(jobs_get_of 1 2 3 4 5) url=あり" \
  "${recent_answer% details=*} url=$run_3_url" \
  'P1 直近の終わった run を件数ぶん、すべて照らす(1 件だけにしない)'

new_recent_case 2 cancelled - -
place_annotation "$dir" 102 "$limit_note" "$canceled_note"
report "exit=1 rows=切られた:build trace calls=$runs_get;$(jobs_get_of 1 2);GET check-runs/102/annotations;$(jobs_get_of 3 4 5)" \
  "$(judge_answer "$dir" "${recent[@]}")" \
  'P2 成功しなかった run の切られたジョブも出す'

new_recent_case - - - -
report "exit=1 rows= calls=GET-FAILED actions/workflows/ci-trace.yml/runs;GET-FAILED actions/workflows/ci-trace.yml/runs;GET-FAILED actions/workflows/ci-trace.yml/runs" \
  "$(judge_answer "$dir" FAIL_RUNS=9 "${recent[@]}")" \
  'P3 一覧を 3 回とも引けなければ、理由を出して 1'

new_recent_case - - 1 201
report "exit=1 rows=上回る:build trace calls=$runs_get;GET-FAILED actions/runs/1/jobs;$(jobs_get_of 1 2 3 4 5)" \
  "$(judge_answer "$dir" FAIL_JOBS=1 "${recent[@]}")" \
  'P4 jobs が一時的に引けなくても、やり直して照らす'

new_recent_case - - 2 201
unread_jobs_answer="$(judge_answer_with_details "$dir" FAIL_JOBS=3 "${recent[@]}")"
unread_jobs_detail=無し
[[ "${unread_jobs_answer#* details=}" == *'jobs を読めない'*'https://example.test/runs/1'*,* ]] && unread_jobs_detail=あり
report "exit=1 rows=照らせない:-,上回る:build trace calls=$runs_get;GET-FAILED actions/runs/1/jobs;GET-FAILED actions/runs/1/jobs;GET-FAILED actions/runs/1/jobs;$(jobs_get_of 2 3 4 5) detail=あり" \
  "${unread_jobs_answer% details=*} detail=$unread_jobs_detail" \
  'P5 ある run の jobs を 3 回とも引けなければ、その run を照らせないとし、残りの run は照らす'

new_recent_case 2 failure 3 201
place_run_jobs "$dir" 2 "$(job_json 102 'build trace' 201 success)"
report "exit=1 rows=上回る:build trace calls=$runs_get;$(jobs_get_of 1 2 3 4 5) details=所要 201 秒・待ち 0 秒で決め方の値は 10 分、置いた値は 5 分(run: https://example.test/runs/3)" \
  "$(judge_answer_with_details "$dir" "${recent[@]}")" \
  'P6 失敗した run の成功したジョブは、所要が上限を超えても照らさない'

new_recent_case - - - -
report "exit=0 rows= calls=$runs_get;$(jobs_get_of 1 2 3 4 5)" "$(judge_answer "$dir" "${recent[@]}")" \
  'P0 どの run も当たらなければ 0'

# --- 行が揃っているか(--check-workflows)。根に ci-trace.yml(workflows: に A・B。ジョブは trace・judge・recent・notify)と
# a.yml(name: A)・b.yml(name: B)・c.yml(name: C。対象外)を置く ---

# 根を作り、ワークフローを置く。根のパスは呼んだ側の変数 `check_root`、ci-trace.yml のパスは `trace_file` に入れる。
# $1 a.yml のジョブの行(`workflow_job` の引数を `|` でつないだもの。`;` で区切って 2 つ以上)
# $2 c.yml の m の設計上の待ち
new_check_root() {
  local job_line
  check_root="$(mktemp -d "$work/check-XXXXXX")" || exit 1
  trace_file="$check_root/.github/workflows/ci-trace.yml"
  place_file_under "$check_root" .github/workflows/ci-trace.yml <<'YAML'
name: CI Trace

on:
  workflow_run:
    workflows:
      - A
      - B
    types: [completed]

permissions: {}

jobs:
  trace:
    name: build trace
    runs-on: ubuntu-latest
    permissions:
      actions: read
    # 設計上の待ち: 0 秒
    timeout-minutes: 5
    steps:
      - run: echo
  judge:
    name: 照合
    runs-on: ubuntu-latest
    permissions:
      actions: read
      checks: read
      contents: read
    outputs:
      judged: ${{ steps.judge.outputs.judged }}
    # 設計上の待ち: 18 秒
    timeout-minutes: 5
    steps:
      - uses: actions/checkout@0123456789abcdef0123456789abcdef01234567 # v6.0.2
        with:
          persist-credentials: false
      - id: judge
        env:
          RUN_CONCLUSION: ${{ github.event.workflow_run.conclusion }}
        run: bash .github/scripts/check-timeout-minutes.sh --to-output "$RUN_ID" "$WORKFLOW_PATH"
  recent:
    name: 直近
    runs-on: ubuntu-latest
    permissions:
      actions: read
    # 設計上の待ち: 156 秒
    timeout-minutes: 5
    steps:
      - run: bash .github/scripts/check-timeout-minutes.sh --recent-runs .github/workflows/ci-trace.yml 5
  notify:
    runs-on: ubuntu-latest
    needs: judge
    if: ${{ !cancelled() && needs.judge.outputs.judged == 'true' }}
    permissions:
      contents: read
      pull-requests: write
    # 設計上の待ち: 0 秒
    timeout-minutes: 5
    steps:
      - uses: actions/checkout@0123456789abcdef0123456789abcdef01234567 # v6.0.2
        with:
          persist-credentials: false
      - env:
          RUN_CONCLUSION: ${{ github.event.workflow_run.conclusion }}
          HEAD_REPOSITORY: ${{ github.event.workflow_run.head_repository.full_name }}
        run: bash .github/scripts/check-timeout-minutes.sh --comment rows.tsv
YAML
  [ -f "$trace_file" ] || exit 1
  IFS=';' read -r -a a_jobs <<<"$1"
  {
    printf 'name: A\n\njobs:\n'
    for job_line in "${a_jobs[@]}"; do
      IFS='|' read -r -a job_fields <<<"$job_line"
      workflow_job "${job_fields[@]}"
    done
  } | place_file_under "$check_root" .github/workflows/a.yml
  { printf 'name: B\n\njobs:\n' && workflow_job k - 5 0 -; } | place_file_under "$check_root" .github/workflows/b.yml
  { printf 'name: C\n\njobs:\n' && workflow_job m - 5 "$2" -; } | place_file_under "$check_root" .github/workflows/c.yml
}

# 根 $1 で `--check-workflows` を走らせ、`exit=<終了コード> lines=<標準出力の行を ; でつないだもの>` を出す。
check_answer() {
  local status lines
  lines="$(env PATH="$work/bin:$PATH" bash "$script" --check-workflows "$1" 2>"$1/stderr")"
  status=$?
  printf 'exit=%s lines=%s' "$status" "$(printf '%s\n' "$lines" | paste -sd ';' -)"
}

good_j='j|-|5|0|-'
a_file() { printf '%s/.github/workflows/a.yml' "$check_root"; }

new_check_root "$good_j" 0
report 'exit=0 lines=' "$(check_answer "$check_root")" \
  'W0 対象のワークフローと ci-trace.yml の全ジョブ・権限・checkout・env・照合の行が揃えば、何も出さずに 0'

new_check_root 'j|-|5|-|-' 0
report 'exit=1 lines=a.yml: j: 設計上の待ちの行が無い' "$(check_answer "$check_root")" \
  'W1 対象のワークフローのジョブに待ちの行が無ければ出す'

new_check_root 'j|-|-|0|-' 0
report 'exit=1 lines=a.yml: j: timeout-minutes が無い' "$(check_answer "$check_root")" \
  'W2 timeout-minutes が無いジョブを出す'

new_check_root 'j|-|${{ inputs.minutes }}|0|-' 0
report 'exit=1 lines=a.yml: j: timeout-minutes が整数でない' "$(check_answer "$check_root")" \
  'W2i timeout-minutes が整数でないジョブを出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '    # 設計上の待ち: 0 秒' '' notify
report 'exit=1 lines=ci-trace.yml: notify: 設計上の待ちの行が無い' "$(check_answer "$check_root")" \
  'W3 ci-trace.yml 自身のジョブも見る'

new_check_root "$good_j" 0
rm "$check_root/.github/workflows/b.yml"
report 'exit=1 lines=ci-trace.yml: workflows: B: その名前のワークフローが無い' "$(check_answer "$check_root")" \
  'W4 workflows: の名前のワークフローが無ければ出す'

new_check_root "$good_j" 0
cp "$check_root/.github/workflows/b.yml" "$check_root/.github/workflows/b2.yml"
report 'exit=1 lines=ci-trace.yml: workflows: B: その名前のワークフローが 2 つ以上ある' "$(check_answer "$check_root")" \
  'W4d workflows: の名前のワークフローが 2 つあれば出す'

new_check_root 'j|-|5|-|-' -
report 'exit=1 lines=a.yml: j: 設計上の待ちの行が無い' "$(check_answer "$check_root")" \
  'W5 対象外のワークフローのジョブは見ない'

new_check_root 'j1|j|5|0|-;j2|j|5|0|-' 0
report 'exit=1 lines=a.yml: j: 同じ名前のジョブが 2 つ以上ある' "$(check_answer "$check_root")" \
  'W6 同じ名前のジョブが 2 つあれば出す'

new_check_root 'j|-|5|0|10' 0
replace_line "$(a_file)" '    # 所要の見積もり: 10 秒' $'    # 所要の見積もり: 10 秒\n    # 所要の見積もり: 10 秒'
report 'exit=1 lines=a.yml: j: 所要の見積もりの行が 2 つ以上ある' "$(check_answer "$check_root")" \
  'W7 見積もりの行が 2 つあれば出す'

new_check_root "$good_j" 0
rm "$trace_file"
report 'exit=2 lines= stderr=あり' "$(check_answer "$check_root") stderr=$(stderr_presence_of "$check_root")" \
  'W8 根に ci-trace.yml が無ければ、理由を出して 2'

new_check_root "$good_j" 0
printf 'name: A\n\non:\n  push:\n' >"$(a_file)"
report 'exit=1 lines=a.yml: jobs: ジョブを読めない' "$(check_answer "$check_root")" \
  'W9 ジョブを 1 つも読めないワークフローを出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '      - B' $'      # 照らす名前\n\n      - B'
replace_line "$check_root/.github/workflows/b.yml" '    # 設計上の待ち: 0 秒' ''
report 'exit=1 lines=b.yml: k: 設計上の待ちの行が無い' "$(check_answer "$check_root")" \
  'W10 workflows: の名前の間のコメント行と空行を読み飛ばし、後ろの名前も見る'

new_check_root "$good_j" 0
replace_line "$(a_file)" '    runs-on: ubuntu-latest' $'    runs-on: ubuntu-latest\n    strategy:\n      matrix:\n        x: [1]'
report 'exit=1 lines=a.yml: j: 照らせない書き方(strategy:)' "$(check_answer "$check_root")" \
  'W11 strategy: を持つジョブは、照らせない書き方として出す'

new_check_root "$good_j" 0
replace_line "$(a_file)" '    runs-on: ubuntu-latest' $'    uses: ./.github/workflows/b.yml'
report 'exit=1 lines=a.yml: j: 照らせない書き方(uses:)' "$(check_answer "$check_root")" \
  'W12 uses: でワークフローを呼ぶジョブは、照らせない書き方として出す'

new_check_root 'j|j # 説明|5|0|-' 0
report 'exit=1 lines=a.yml: j: 照らせない書き方(name: の行末のコメント)' "$(check_answer "$check_root")" \
  'W13 name: の行末にコメントがあるジョブは、照らせない書き方として出す'

# --- ci-trace.yml の権限・checkout・env・notify の条件・照合の行と待ち(--check-workflows) ---

new_check_root "$good_j" 0
replace_line "$trace_file" 'permissions: {}' 'permissions: read-all'
report 'exit=1 lines=ci-trace.yml: permissions: ワークフローの permissions が {} でない' "$(check_answer "$check_root")" \
  'S1 ワークフローの permissions が {} でなければ出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '      checks: read' '      checks: write' judge
report 'exit=1 lines=ci-trace.yml: jobs.judge: checks に write を渡している(書き込みは jobs.notify の pull-requests だけ)' \
  "$(check_answer "$check_root")" \
  'S2 notify でないジョブに write を渡せば出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '    permissions:' '    permissions: write-all' trace
report 'exit=1 lines=ci-trace.yml: jobs.trace: permissions に write を渡している(書き込みは jobs.notify の pull-requests だけ)' \
  "$(check_answer "$check_root")" \
  'S2i ジョブの permissions を 1 行の write で書けば出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '      contents: read' '      contents: write' notify
report 'exit=1 lines=ci-trace.yml: jobs.notify: contents に write を渡している(書き込みは jobs.notify の pull-requests だけ)' \
  "$(check_answer "$check_root")" \
  'S2c notify でも pull-requests でない write は出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '      checks: read' '      checks: write # 説明' judge
report 'exit=1 lines=ci-trace.yml: jobs.judge: checks に write を渡している(書き込みは jobs.notify の pull-requests だけ)' \
  "$(check_answer "$check_root")" \
  'S2m 行末にコメントを置いた write も出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '      checks: read' '      checks: admin' judge
report 'exit=1 lines=ci-trace.yml: jobs.judge: checks の値 admin を照らせない(read・none のほかは jobs.notify の pull-requests の write だけ)' \
  "$(check_answer "$check_root")" \
  'S2v read・none・notify の pull-requests の write のどれでもない値は出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '    permissions:' '    permissions: write-all # 説明' trace
report 'exit=1 lines=ci-trace.yml: jobs.trace: permissions に write を渡している(書き込みは jobs.notify の pull-requests だけ)' \
  "$(check_answer "$check_root")" \
  'S2im 1 行の permissions に行末のコメントを置いた write-all も出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '    permissions:' '    permissions: admin-all' trace
report 'exit=1 lines=ci-trace.yml: jobs.trace: permissions の値 admin-all を照らせない({}・read-all かスコープごとに書く)' \
  "$(check_answer "$check_root")" \
  'S2iv 1 行の permissions が {}・read-all でも write でもなければ出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '      checks: read' '      checks: read # 説明' judge
replace_line "$trace_file" '      pull-requests: write' '      pull-requests: write # 説明' notify
replace_line "$trace_file" 'permissions: {}' 'permissions: {} # 説明'
report 'exit=0 lines=' "$(check_answer "$check_root")" \
  'S2r 行末のコメントを除いた値が許す値なら出さない'

new_check_root "$good_j" 0
replace_line "$trace_file" '          persist-credentials: false' \
  $'          persist-credentials: false\n          ref: ${{ github.event.workflow_run.head_sha }}' notify
report 'exit=1 lines=ci-trace.yml: jobs.notify: checkout に ref を渡している' "$(check_answer "$check_root")" \
  'S3 checkout に ref を渡せば出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '          RUN_CONCLUSION: ${{ github.event.workflow_run.conclusion }}' \
  '          RUN_CONCLUSION: ${{ github.event.workflow_run.head_branch }}' notify
report 'exit=1 lines=ci-trace.yml: jobs.notify: RUN_CONCLUSION が ${{ github.event.workflow_run.conclusion }} でない' \
  "$(check_answer "$check_root")" \
  'S4 RUN_CONCLUSION が workflow_run の conclusion でなければ出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '          HEAD_REPOSITORY: ${{ github.event.workflow_run.head_repository.full_name }}' \
  '          HEAD_REPOSITORY: ${{ github.repository }}' notify
report 'exit=1 lines=ci-trace.yml: jobs.notify: HEAD_REPOSITORY が ${{ github.event.workflow_run.head_repository.full_name }} でない' \
  "$(check_answer "$check_root")" \
  'S5 HEAD_REPOSITORY が workflow_run の head_repository.full_name でなければ出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '          HEAD_REPOSITORY: ${{ github.event.workflow_run.head_repository.full_name }}' '' notify
report 'exit=1 lines=ci-trace.yml: jobs.notify: env に HEAD_REPOSITORY が無い' "$(check_answer "$check_root")" \
  'S5m notify の env に HEAD_REPOSITORY が無ければ出す'

new_check_root "$good_j" 0
replace_line "$trace_file" "    if: \${{ !cancelled() && needs.judge.outputs.judged == 'true' }}" '    if: ${{ !cancelled() }}' notify
report "exit=1 lines=ci-trace.yml: jobs.notify: if が needs.judge.outputs.judged == 'true' を見ない" "$(check_answer "$check_root")" \
  'S6 notify の if が照合のジョブの judged を見なければ出す'

new_check_root "$good_j;k2|-|5|0|-" 0
replace_line "$trace_file" '    # 設計上の待ち: 18 秒' '    # 設計上の待ち: 17 秒' judge
report 'exit=1 lines=ci-trace.yml: jobs.judge: 設計上の待ち 17 秒が、--to-output の問い合わせのやり直しの待ち 18 秒より短い' \
  "$(check_answer "$check_root")" \
  'S7 --to-output のジョブの待ちが、照らすワークフローのジョブの数の最大で決まる待ちより短ければ出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '    # 設計上の待ち: 156 秒' '    # 設計上の待ち: 155 秒' recent
report 'exit=1 lines=ci-trace.yml: jobs.recent: 設計上の待ち 155 秒が、--recent-runs の問い合わせのやり直しの待ち 156 秒より短い' \
  "$(check_answer "$check_root")" \
  'S8 --recent-runs のジョブの待ちが、件数と ci-trace.yml のジョブの数で決まる待ちより短ければ出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '      - run: bash .github/scripts/check-timeout-minutes.sh --recent-runs .github/workflows/ci-trace.yml 5' \
  '      - run: bash .github/scripts/check-timeout-minutes.sh --recent-runs .github/workflows/ci-trace.yml 6' recent
report 'exit=1 lines=ci-trace.yml: jobs.recent: 設計上の待ち 156 秒が、--recent-runs の問い合わせのやり直しの待ち 186 秒より短い' \
  "$(check_answer "$check_root")" \
  'S8n --recent-runs の待ちは、行の件数で決める'

new_check_root "$good_j" 0
replace_line "$trace_file" '      - run: bash .github/scripts/check-timeout-minutes.sh --recent-runs .github/workflows/ci-trace.yml 5' \
  '      - run: bash .github/scripts/check-timeout-minutes.sh --recent-runs .github/workflows/a.yml 5' recent
report 'exit=1 lines=ci-trace.yml: --recent-runs: ci-trace.yml を照らす行がちょうど 1 つでない' "$(check_answer "$check_root")" \
  'S9 ci-trace.yml を照らす --recent-runs の行が無ければ出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '        run: bash .github/scripts/check-timeout-minutes.sh --to-output "$RUN_ID" "$WORKFLOW_PATH"' '' judge
report 'exit=1 lines=ci-trace.yml: --to-output: 照合の行がちょうど 1 つでない' "$(check_answer "$check_root")" \
  'S10 --to-output の行が無ければ出す'

new_check_root "$good_j" 0
replace_line "$trace_file" '  notify:' '  tell:'
report 'exit=1 lines=ci-trace.yml: jobs.notify: ジョブが無い;ci-trace.yml: jobs.tell: pull-requests に write を渡している(書き込みは jobs.notify の pull-requests だけ)' \
  "$(check_answer "$check_root")" \
  'S11 notify のジョブが無ければ出し、ほかのジョブの pull-requests の write も出す'

# --- 使い方(gh を呼ぶ前に 2) ---

new_judge_case "$b_job"
place_jobs "$dir" "$(job_json 11 b 10 success)"
usage_answer="$(calls_answer "$dir" -- --unknown "$workflow")"
usage_shown=無し
grep -qF 'check-timeout-minutes.sh --check-workflows [<根>]' "$dir/stderr" && usage_shown=あり
report 'exit=2 calls= usage=あり' "$usage_answer usage=$usage_shown" \
  'E1 照合と同じ数の引数でも、知らないオプションは 2 で終わり、冒頭の使い方を標準エラーへ出す'

new_judge_case "$b_job"
place_jobs "$dir" "$(job_json 11 b 10 success)"
report 'exit=2 calls=' "$(calls_answer "$dir" -- "$dir/jobs.json")" \
  'E1n 引数の数が違えば 2 で終わる'

new_judge_case "$b_job"
place_jobs "$dir" "$(job_json 11 b 10 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
report 'exit=2 calls=' "$(calls_answer "$dir" -u RUN_CONCLUSION "${judge[@]}")" \
  'E2 照合で RUN_CONCLUSION が無ければ 2'

new_judge_case "$b_job"
place_jobs "$dir" "$(job_json 11 b 10 cancelled)"
place_annotation "$dir" 11 "$limit_note" "$canceled_note"
report 'exit=2 calls=' "$(calls_answer "$dir" -u GITHUB_REPOSITORY "${judge[@]}")" \
  'E2r 照合で GITHUB_REPOSITORY が無ければ 2'

new_comment_case "$above_row" "[$pr_7]" '[]'
report 'exit=2 calls=' "$(calls_answer "$dir" HEAD_SHA=abc -- --comment "$dir/rows.tsv")" \
  'E3 --comment で HEAD_SHA が 40 桁の 16 進でなければ 2'

new_comment_case "$above_row" "[$pr_7]" '[]'
report 'exit=2 calls=' "$(calls_answer "$dir" WORKFLOW_ID=abc -- --comment "$dir/rows.tsv")" \
  'E3w --comment で WORKFLOW_ID が数字でなければ 2'

new_comment_case "$above_row" "[$pr_7]" '[]'
report 'exit=2 calls=' "$(calls_answer "$dir" HEAD_REPOSITORY=repo -- --comment "$dir/rows.tsv")" \
  'E3h --comment で HEAD_REPOSITORY が owner/repo の形でなければ 2'

new_comment_case "$above_row" "[$pr_7]" '[]'
report 'exit=2 calls=' "$(calls_answer "$dir" -u RUN_EVENT -- --comment "$dir/rows.tsv")" \
  'E3e --comment で RUN_EVENT が無ければ 2'

new_recent_case - - 3 201
report 'exit=2 calls=' "$(calls_answer "$dir" -- --recent-runs .github/workflows/ci-trace.yml 0)" \
  'E4 --recent-runs の件数が正の整数でなければ 2'

new_recent_case - - 3 201
report 'exit=2 calls=' "$(calls_answer "$dir" -- --comment "$dir/runs.json" --recent-runs .github/workflows/ci-trace.yml 5)" \
  'E4c --recent-runs を --comment と併せれば 2'

new_judge_case "$b_job"
place_run_jobs "$dir" 77 "$(job_json 11 b 10 success)"
report 'exit=2 calls=' "$(calls_answer "$dir" "${to_output[@]}")" \
  'E5 --to-output で GITHUB_OUTPUT が無ければ 2'

new_judge_case "$b_job"
place_run_jobs "$dir" 77 "$(job_json 11 b 10 success)"
report 'exit=2 calls=' "$(calls_answer "$dir" GITHUB_OUTPUT="$dir/output" -- --to-output 7x "$workflow")" \
  'E5i --to-output で run の id が数字でなければ 2'

exit "$cases_failed"
