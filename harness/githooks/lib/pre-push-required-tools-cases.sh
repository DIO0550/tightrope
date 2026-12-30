#!/usr/bin/env bash
#
# 道具(`tools`)が無いときに pre-push が飛ばす検査の判定表。
#
# 本物の `pre-push`・`inherited-shell-state.sh`・`check-tally.sh` を使い捨てのリポジトリへ写し、`check-tally.sh` の写しの末尾にだけ、
# 検査を走らせずに、届いた検査のコマンドと飛ばす区間の中かを書き出す `run_check` と `finish_checks` の上書きを足す(区間の開け閉めは
# 本物のまま)。それを、git と中身の無い道具だけを置いた PATH で、欠く道具を変えて流す。
#
# 見ないもの:
# - 道具の要る検査を、表 `REQUIRED_TOOLS` に行を足さずに区間の外へ足した形
# - 道具以外の条件(環境変数・ファイルの有無)で飛ばす形のうち、この表が流す環境と使い捨てのリポジトリでは飛ばないもの
# - 道具を 2 つか 3 つ欠いたときにだけ飛び、すべて欠くと飛ばない形
# - `run_check` を通さずに直に呼ぶ検査
# - 飛ばす理由の文
# - 表の行そのものの誤り(道具の要らない検査を区間に入れて、表にも行を足した形)。行を足す前に、その道具を欠いて検査を走らせ、落ちるのを
#   確かめる
#
# 使い方: bash harness/githooks/lib/pre-push-required-tools-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

# pre-push が飛ばす区間の条件に使う道具。
tools=(cargo curl jq rustup)

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT
repo="$work/repo"

mkdir -p "$repo/harness/githooks/lib" || exit 1
git -C "$repo" init -q || exit 1
cp "$here/../pre-push" "$repo/harness/githooks/pre-push" || exit 1
cp "$here/inherited-shell-state.sh" "$repo/harness/githooks/lib/" || exit 1
cp "$here/check-tally.sh" "$repo/harness/githooks/lib/" || exit 1
cat >>"$repo/harness/githooks/lib/check-tally.sh" <<'TALLY' || exit 1

run_check() {
  local state=走らせた
  [ -z "$skip_reason" ] || state=飛ばした
  shift
  printf '%s\t%s\n' "$state" "$*"
}
finish_checks() { run_check 最後の文 finish_checks; }
TALLY

place_program_links "$work/bin/git" git || exit 1
for tool in "${tools[@]}"; do
  place_program "$work/bin/$tool/$tool" </dev/null || exit 1
done

# 渡した道具だけが無い PATH で pre-push を流し、届いた検査を、届いた順に `<回の名前><タブ><走らせた / 飛ばした><タブ><コマンド>` の行で
# 出す。pre-push の最後の文は、コマンド `finish_checks` の検査として出る。pre-push が 0 以外で終われば、終了コードの行を足す。
#
# $1   回の名前
# $2.. 無い道具(無くてもよい)
reached_rows_of() {
  local run="$1" path="$work/bin/git" tool
  shift
  for tool in "${tools[@]}"; do
    [[ " $* " == *" $tool "* ]] || path+=":$work/bin/$tool"
  done
  {
    PATH="$path" "$BASH" harness/githooks/pre-push || printf '走らせた\t終了コード %s で終わった\n' "$?"
  } | awk -v run="$run" '{ print run "\t" $0 }'
}

enter_repo "$repo"

# 道具をすべて置いた回(`無し`)・1 つずつ欠いた回(道具の名前)・すべて欠いた回(`すべて`)の `reached_rows_of` の行。
reached_rows="$(
  reached_rows_of 無し
  for tool in "${tools[@]}"; do
    reached_rows_of "$tool" "$tool"
  done
  reached_rows_of すべて "${tools[@]}"
)"

# 回で届いた検査のコマンドを、届いた順に 1 行ずつ出す。pre-push が 0 以外で終わった回では、`reached_rows_of` が足した終了コードの行も
# 最後に出る。
#
# $1 `reached_rows_of` の行の並び
# $2 回の名前
# $3 `走らせた` か `飛ばした`(渡せば、その検査だけを出す)
reached_checks_in() {
  awk -F '\t' -v run="$2" -v state="${3:-}" '$1 == run && (state == "" || $2 == state) { print $3 }' <<<"$1"
}

# 回で飛ばした検査のコマンドを、届いた順に 1 行ずつ出す。
#
# $1 `reached_rows_of` の行の並び
# $2 回の名前
skipped_checks_in() {
  reached_checks_in "$1" "$2" 飛ばした
}

# 欠いた回で検査が飛んだ道具を、`tools` の順に空白でつないで出す。同じ回で走りもした(2 箇所に書いてあり、片方だけが飛んだ)道具には
# `(走る行もある)` を付ける。
#
# $1 `reached_rows_of` の行の並び
# $2 検査のコマンド
tools_skipping() {
  local tool skipping=""
  for tool in "${tools[@]}"; do
    grep -qxF -- "$2" <<<"$(skipped_checks_in "$1" "$tool")" || continue
    skipping+="${skipping:+ }$tool"
    grep -qxF -- "$2" <<<"$(reached_checks_in "$1" "$tool" 走らせた)" && skipping+="(走る行もある)"
  done
  echo "$skipping"
}

# 道具を 1 つ欠いた回で飛んだ検査のうち、一覧に無いものを、`<コマンド>(<欠いた道具>)` を `,` でつないで出す。無ければ `無し`。
#
# $1 `reached_rows_of` の行の並び
# $2 検査のコマンドの一覧(1 行 1 つ)
unlisted_skipped_checks_answer_of() {
  local tool command unlisted=""
  for tool in "${tools[@]}"; do
    while IFS= read -r command; do
      [ -n "$command" ] || continue
      grep -qxF -- "$command" <<<"$2" || unlisted+="${unlisted:+,}$command($tool)"
    done <<<"$(skipped_checks_in "$1" "$tool")"
  done
  echo "${unlisted:-無し}"
}

# 2 つの行の並びが同じなら `無し`、違えば `違う(<diff の < と > の行>)` を出す。
#
# $1 行の並び
# $2 照らす行の並び
line_differences_answer_of() {
  if [ "$1" = "$2" ]; then
    echo 無し
    return 0
  fi
  printf '違う(%s)\n' "$(diff <(printf '%s\n' "$1") <(printf '%s\n' "$2") | grep '^[<>]' | paste -sd ',' -)"
}

# 2 つの行の並びを、並べ替えて重複を除いてから照らした `line_differences_answer_of` の答えを出す。どちらかを `sorted_unique_lines_of` が
# 並べられなければ(空でない行が 1 つも無いときを含む)`並べられない`。
#
# $1 行の並び
# $2 照らす行の並び
sorted_line_differences_answer_of() {
  local lines compared_lines
  lines="$(sorted_unique_lines_of "$1")" || { echo 並べられない; return 0; }
  compared_lines="$(sorted_unique_lines_of "$2")" || { echo 並べられない; return 0; }
  line_differences_answer_of "$lines" "$compared_lines"
}

# 上の関数の対照。pre-push の実物に依らない行の並びを渡し、`無し` や空でない答えを出すことを見る。
report '違う(< a,> c)' "$(line_differences_answer_of $'a\nb' $'b\nc')" "対照: 違う行の並びは、両方の側の違う行を出す"
report '違う(< a,> c)' "$(sorted_line_differences_answer_of $'b\na' $'c\nb')" "対照: 並べ替えて照らしても、両方の側の違う行を出す"
sample_rows=$'無し\t走らせた\ta\n無し\t走らせた\tb'
sample_rows+=$'\ncargo\t飛ばした\ta\ncargo\t飛ばした\tb'
sample_rows+=$'\njq\t飛ばした\ta\njq\t走らせた\ta'
sample_rows+=$'\nrustup\t飛ばした\tb'
report b "$(reached_checks_in "$sample_rows" rustup | paste -sd ',' -)" "対照: 届いた検査は、渡した回のものだけを出す"
report 'cargo jq(走る行もある)' "$(tools_skipping "$sample_rows" a)" "対照: 飛んだ回で走りもした検査は、その道具に印を付ける"
report 'b(cargo),b(rustup)' "$(unlisted_skipped_checks_answer_of "$sample_rows" a)" "対照: 一覧に無いのに飛んだ検査は、欠いた道具ごとに出す"

skipped_with_all_tools="$(skipped_checks_in "$reached_rows" 無し | paste -sd ',' -)"
report 無し "${skipped_with_all_tools:-無し}" "道具がすべてあれば、pre-push はどの検査も飛ばさない"

reached_with_all_tools="$(reached_checks_in "$reached_rows" 無し)"
report finish_checks "$(tail -n 1 <<<"$reached_with_all_tools")" "道具がすべてあれば、pre-push は finish_checks まで届いて終わる"
cases_before=$cases_reported
for run in "${tools[@]}" すべて; do
  run_label="$run を欠いた回"
  [ "$run" != すべて ] || run_label=道具をすべて欠いた回
  report 無し "$(line_differences_answer_of "$reached_with_all_tools" "$(reached_checks_in "$reached_rows" "$run")")" \
    "${run_label}も、届く検査の並びは道具がすべてあるときと変わらない"
done
report_cases_ran "道具を欠いた回の、届く検査の並び" "$cases_before"

listed_commands=""
cases_before=$cases_reported
while IFS='|' read -r required command; do
  listed_commands+="$command"$'\n'
  report "$required" "$(tools_skipping "$reached_rows" "$command")" "$command は、欠くと飛ぶ道具が $required だけ"
done <<'REQUIRED_TOOLS'
cargo|bash harness/githooks/lib/rust-checks.sh fmt
cargo|bash harness/githooks/lib/rust-checks.sh clippy
cargo|bash harness/githooks/lib/rust-checks.sh doc
cargo|bash harness/githooks/lib/rust-checks.sh test
cargo|bash harness/githooks/lib/rust-checks-cases.sh
cargo|bash harness/githooks/lib/rust-checks-cases-cases.sh
cargo|bash harness/githooks/lib/clippy-config-cases.sh
cargo|bash harness/githooks/lib/io-outside-driver.sh
cargo|bash harness/githooks/lib/io-outside-driver-cases.sh
cargo|bash harness/githooks/lib/spawn-outside-thread-driver.sh
cargo|bash harness/githooks/lib/spawn-outside-thread-driver-cases.sh
cargo jq|bash harness/githooks/lib/folder-deps.sh
cargo jq|bash harness/githooks/lib/folder-deps-cases.sh
jq|bash .claude/hooks/lib/verification-agent-cases.sh
jq|bash .claude/hooks/lib/parent-session-edit-cases.sh
jq|bash .claude/hooks/lib/hook-inherited-shell-settings-cases.sh
jq|bash .claude/hooks/lib/cases-report-cases.sh
jq|bash .claude/hooks/lib/hook-inherited-shell-settings-cases-cases.sh
jq|bash .claude/hooks/pre-push-check-test.sh
jq|bash .claude/hooks/post-merge-review-test.sh
jq|bash .claude/hooks/lib/hook-test-stdin-cases.sh
jq|bash .claude/hooks/lib/hook-test-stdin-cases-cases.sh
jq|bash .github/scripts/check-pr-closing-issue-cases.sh
jq|bash .github/scripts/check-duplicate-issue-pr-cases.sh
jq|bash .github/scripts/upsert-sticky-comment-cases.sh
jq|bash .github/scripts/check-timeout-minutes-cases.sh
curl jq|bash harness/deps/tool-cooldown-cases.sh
curl jq|bash harness/deps/tool-cooldown-cases-cases.sh
curl jq|bash .github/scripts/lock-publish-age-cases.sh
curl jq|bash .github/scripts/lock-publish-age-cases-cases.sh
cargo jq|bash .claude/hooks/post-edit-rust-test.sh
cargo jq|bash harness/githooks/lib/crate-deps.sh
cargo jq|bash harness/githooks/lib/crate-deps-cases.sh
cargo jq|bash harness/githooks/lib/crate-deps-cases-cases.sh
cargo jq|bash harness/githooks/lib/lints-inheritance.sh
cargo jq|bash harness/githooks/lib/lints-inheritance-cases.sh
cargo jq|bash harness/githooks/lib/root-spellings-cases.sh
cargo jq|bash harness/githooks/lib/checked-lib-dir-copies-cases.sh
cargo rustup|bash harness/githooks/lib/rust-checks-toolchain-cases.sh
REQUIRED_TOOLS
report_cases_ran REQUIRED_TOOLS "$cases_before"

skipped_with_one_tool_missing="$(
  for tool in "${tools[@]}"; do
    skipped_checks_in "$reached_rows" "$tool"
  done
)"
report 無し "$(sorted_line_differences_answer_of "$skipped_with_one_tool_missing" "$(skipped_checks_in "$reached_rows" すべて)")" \
  "道具をすべて欠いて飛ぶ検査は、道具を 1 つずつ欠いて飛ぶ検査の全部と同じ"
report 無し "$(unlisted_skipped_checks_answer_of "$reached_rows" "$listed_commands")" \
  "表に無い検査と pre-push の最後の文は、どの道具を欠いても飛ばない"

exit "$cases_failed"
