#!/usr/bin/env bash
#
# .claude/hooks/wire-githooks.sh のテスト。
#
# ケースごとに使い捨ての git リポジトリを作り、作業ツリーの `harness/githooks/set-hooks-path.sh` を写して
# `CLAUDE_PROJECT_DIR` にし、フックを end-to-end で走らせて、終了コードとそのリポジトリの `core.hooksPath` を突き合わせる。
#
# 使い方: bash .claude/hooks/wire-githooks-test.sh
set -euo pipefail

hook="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/wire-githooks.sh" || exit 1
set_hooks_path="${hook%/*}/../../harness/githooks/set-hooks-path.sh"
source "${hook%/*}/lib/cases-fixtures.sh"
workspace="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$workspace"' EXIT

failures=0

# ケースのディレクトリに git リポジトリを作って `harness/githooks/set-hooks-path.sh` を写し、それを `CLAUDE_PROJECT_DIR` にして
# フックを走らせ、答え `終了コード <n>・core.hooksPath <そのリポジトリの値 / 無し>` を出す。フックは、環境を空にしてから
# `PATH`・`HOME`(ケースのディレクトリ)・`TMPDIR`・`CLAUDE_PROJECT_DIR`・`GIT_CONFIG_GLOBAL=/dev/null`・`GIT_CONFIG_NOSYSTEM=1` と
# 渡した変数を足し、標準入力を `/dev/null` にして走らせる。
#
# $@ フックの環境に足す `<名前>=<値>`(無くてもよい)
hooks_path_answer_of() {
  local case_dir status=0 hooks_path_value
  case_dir="$(mktemp -d "$workspace/case.XXXXXX")" || return 1
  git init -q "$case_dir/project" || return 1
  mkdir -p "$case_dir/project/harness/githooks" "$case_dir/tmp" || return 1
  cp -- "$set_hooks_path" "$case_dir/project/harness/githooks/set-hooks-path.sh" || return 1
  env -i PATH="$PATH" HOME="$case_dir" TMPDIR="$case_dir/tmp" CLAUDE_PROJECT_DIR="$case_dir/project" \
    GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 "$@" bash "$hook" </dev/null >/dev/null 2>&1 || status=$?
  hooks_path_value="$(git -C "$case_dir/project" config core.hooksPath)" || hooks_path_value=無し
  echo "終了コード $status・core.hooksPath $hooks_path_value"
}

# 1 行で ok / FAIL を出す。FAIL なら続けて期待と実際を出す。
#
# $1 期待する答え
# $2 実際の答え
# $3 名前
report() {
  if [ "$2" = "$1" ]; then
    echo "ok   $3"
    return 0
  fi
  failed_test_line_of "$3" "「$1」ではなく「$2」"
  failures=$((failures + 1))
}

# 子の bash を終える BASH_ENV は、`$0` がフック自身のときだけ何もしない。
child_exit_bash_env="${workspace}/bash-env/child-exit"
all_exit_bash_env="${workspace}/bash-env/all-exit"
mkdir -p "${workspace}/bash-env"
printf '%s\n' 'case "$0" in *wire-githooks.sh) ;; *) exit 0 ;; esac' >"$child_exit_bash_env"
printf '%s\n' 'exit 0' >"$all_exit_bash_env"

wired='終了コード 0・core.hooksPath harness/githooks'
unwired='終了コード 0・core.hooksPath 無し'

report "$wired" "$(hooks_path_answer_of)" \
  "対照: 何も受け継がなければ、core.hooksPath を harness/githooks へ向けて 0 で終わる"

report "$wired" "$(hooks_path_answer_of BASH_ENV="$(bash_env_value_of "$child_exit_bash_env")")" \
  "子の bash を 0 で終える BASH_ENV を受け継いでも、core.hooksPath を harness/githooks へ向けて 0 で終わる"

report "$wired" "$(hooks_path_answer_of "$(returning_function_entry_of git)")" \
  "0 を返す関数 git を受け継いでも、core.hooksPath を harness/githooks へ向けて 0 で終わる"

report "$wired" "$(hooks_path_answer_of "$(returning_function_entry_of bash)")" \
  "0 を返す関数 bash を受け継いでも、core.hooksPath を harness/githooks へ向けて 0 で終わる"

for function_name in cd dirname pwd command; do
  for value in 0 1; do
    report "$wired" "$(hooks_path_answer_of "$(returning_function_entry_of "$function_name" "$value")")" \
      "${value} を返す関数 ${function_name} を受け継いでも、core.hooksPath を harness/githooks へ向けて 0 で終わる"
  done
done

report "$unwired" "$(hooks_path_answer_of BASH_ENV="$(bash_env_value_of "$all_exit_bash_env")")" \
  "対照: すべての bash を 0 で終える BASH_ENV を受け継いだフックは、core.hooksPath を向けずに 0 で終わる"

plain_output="$(env -i PATH="$PATH" HOME="$workspace" BASH_ENV="$(bash_env_value_of "$all_exit_bash_env")" bash -c 'echo 素' </dev/null 2>&1)" || :
report "" "$plain_output" "対照: すべての bash を 0 で終える BASH_ENV は、素の bash を何も出さずに終える"

plain_output="$(env -i PATH="$PATH" HOME="$workspace" BASH_ENV="$(bash_env_value_of "$child_exit_bash_env")" bash -c 'echo 子' </dev/null 2>&1)" || :
report "" "$plain_output" "対照: 子の bash を 0 で終える BASH_ENV は、素の bash を何も出さずに終える"

plain_output="$(env -i PATH="$PATH" HOME="$workspace" "$(returning_function_entry_of git)" \
  bash -c 'git --version' </dev/null 2>&1)" || :
report "" "$plain_output" "対照: 0 を返す関数 git を受け継いだ素の bash では、git --version が何も出さない"

plain_output="$(env -i PATH="$PATH" HOME="$workspace" "$(returning_function_entry_of bash)" \
  bash -c "bash -c 'echo x'" </dev/null 2>&1)" || :
report "" "$plain_output" "対照: 0 を返す関数 bash を受け継いだ素の bash では、bash -c 'echo x' が何も出さない"

# 既定で立っていない set -o を並べた SHELLOPTS(`raised_set_options_of`)。並べるものが無ければ空。
raised_set_options="$(raised_set_options_of "$(exec -c "$BASH" -c 'set +o')")"
raised_answer='並べる set -o が無い'
[ -z "$raised_set_options" ] || raised_answer="$(hooks_path_answer_of SHELLOPTS="$raised_set_options")"
report "$wired" "$raised_answer" \
  "既定で立っていない set -o を並べて受け継いでも、core.hooksPath を harness/githooks へ向けて 0 で終わる"

# lib を置かないフックの写しと、既定の set -o を尋ねる bash を起こせない lib(`place_unstartable_empty_env_bash_copy`)を置いた
# フックの写し。起こせない lib の写しは、`./no-such-dir` の無い `$workspace` をカレントにして走らせる。
lib_less_hook="${workspace}/lib-less/wire-githooks.sh"
unstartable_hook="${workspace}/unstartable/wire-githooks.sh"
mkdir -p "${lib_less_hook%/*}" "${unstartable_hook%/*}"
cp -- "$hook" "$lib_less_hook"
cp -- "$hook" "$unstartable_hook"

report "$unwired" "$(hook="$lib_less_hook" && hooks_path_answer_of)" \
  "lib/inherited-shell-settings.sh の無いフックは、core.hooksPath を向けずに 0 で終わる"

unstartable_answer='bash を起こせない lib の写しを置けない'
if place_unstartable_empty_env_bash_copy "${hook%/*}/lib/inherited-shell-settings.sh" \
  "${unstartable_hook%/*}/lib/inherited-shell-settings.sh" 2>/dev/null; then
  unstartable_answer="$(cd -- "$workspace" && hook="$unstartable_hook" && hooks_path_answer_of)"
fi
report "$unwired" "$unstartable_answer" \
  "既定の set -o を尋ねる bash を起こせない lib を読んだフックは、core.hooksPath を向けずに 0 で終わる"

if [ "$failures" -ne 0 ]; then
  echo "${failures} 件のテストが落ちました"
  exit 1
fi
echo "すべて通りました"
