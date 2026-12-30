#!/usr/bin/env bash
#
# .claude/hooks/post-edit-rust.sh のテスト。
#
# 使い捨てのクレートを実際に作って end-to-end で走らせる
# （rules/testing.md「モックは使わない」「依存は実物を使い、結果の状態・戻り値を検証する」）。
# ターゲットのディレクトリは、受け継いだ置き場を外して各クレートの下に置く。
#
# 使い方: bash .claude/hooks/post-edit-rust-test.sh
set -euo pipefail
unset CARGO_TARGET_DIR CARGO_BUILD_TARGET_DIR

here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1
hook="$here/post-edit-rust.sh"
source "$here/lib/cases-fixtures.sh"
workspace="$(make_crate_workdir)"
trap 'remove_ignoring_interrupts "$workspace"' EXIT

failures=0

# PostToolUse が stdin に渡す JSON のうち、フックが読む部分だけを組み立てる。
payload_of() {
  jq -n --arg path "$1" '{tool_name: "Edit", tool_input: {file_path: $path}}'
}

# 期待する終了コードと、出力に出るべき文言・出てはいけない文言を突き合わせる。
# 落ちたテストの出力をそのまま出す（どの検査で落ちたのかを読み違えないため）。
# 6 番目からはフックの環境に足す `<名前>=<値>`（無くてもよい）。呼ぶ前に `hook_timeout_seconds` に秒数を入れておけば、
# フックを `timeout` を付けて走らせ、その秒数で止める(止めたら終了コードは timeout の 124)。
# 出力に文言があるかの見方は `.claude/hooks/README.md`「`*-test.sh` が出力に文言を探す形」。
# フックへ標準入力を渡す形は `.claude/hooks/README.md`「`*-test.sh` がフックへ標準入力を渡す形」。
#
# Why（終了コードだけを見ない）: fmt で落ちても clippy で落ちても終了コードは 2 で揃うので、
# どちらの段で落ちたのかを見ないと「fmt が落ちたら clippy を走らせない」を確かめられない。
expect_result() {
  local name="$1"
  local expected="$2"
  local expected_message="$3"
  local unexpected_message="$4"
  local payload="$5"
  shift 5

  local actual=0
  local output
  output="$(CLAUDE_PROJECT_DIR="$workspace" env "$@" ${hook_timeout_seconds:+timeout "$hook_timeout_seconds"} bash "$hook" \
    <<<"$payload" 2>&1)" || actual=$?

  local unexpected_shown=no
  [ -n "$unexpected_message" ] && [[ $output == *"$unexpected_message"* ]] && unexpected_shown=yes

  local reason=""
  if [ "$actual" -ne "$expected" ]; then
    reason="終了コードが ${expected} ではなく ${actual}"
  elif ! [[ $output == *"$expected_message"* ]]; then
    reason="出力に「${expected_message}」が無い"
  elif [ "$unexpected_shown" = "yes" ]; then
    reason="出力に「${unexpected_message}」が出た"
  fi

  if [ -z "$reason" ]; then
    echo "ok   ${name}"
    return 0
  fi

  failed_test_line_of "$name" "$reason"
  printf '%s\n' "$output" | sed 's/^/     | /'
  failures=$((failures + 1))
}

# 1 行で ok / FAIL を出す。FAIL なら続けて理由を出す。
#
# $1 名前
# $2 食い違った理由(空なら ok)
report() {
  if [ -z "$2" ]; then
    echo "ok   $1"
    return 0
  fi
  failed_test_line_of "$1" "$2"
  failures=$((failures + 1))
}

# clippy の警告（`needless_return`）を 1 件持つ、整形済みのソース。
# 警告の名前で突き合わせるので、dead_code など別の警告で落ちた実装は通らない。
warned_source='pub fn one() -> i32 {
    return 1;
}
'

clean_source='pub fn one() -> i32 {
    1
}
'

# --- クレートの外側と、その中に置いた別のクレート ---
outer="${workspace}/outer"
inner="${outer}/nested/inner"
place_locked_crate "$outer"
place_locked_crate "$inner"
printf '%s' "$clean_source" > "${outer}/src/lib.rs"
printf '%s' "$warned_source" > "${inner}/src/lib.rs"

# 外側のクレートに警告を 1 件置いておく。.rs 以外を編集して 0 で返るのが、
# 「何も走らせなかった」からであって「走らせて通った」からではないことを確かめるため
# （rules/testing.md「『出ない』を確かめるときは、対照を 1 件置く」）。
warned="${workspace}/warned"
place_locked_crate "$warned"
printf '%s' "$warned_source" > "${warned}/src/lib.rs"
printf 'note\n' > "${warned}/README.md"

expect_result ".rs 以外のファイルを編集したら何も走らせない" \
  0 "" "needless_return" "$(payload_of "${warned}/README.md")"

expect_result "clippy の警告があれば診断を返して 2 で終わる" \
  2 "needless_return" "" "$(payload_of "${warned}/src/lib.rs")"

expect_result "編集したファイルから最も近い Cargo.toml のクレートを検査する（内側）" \
  2 "needless_return" "" "$(payload_of "${inner}/src/lib.rs")"

expect_result "編集したファイルから最も近い Cargo.toml のクレートを検査する（外側）" \
  0 "" "needless_return" "$(payload_of "${outer}/src/lib.rs")"

expect_result "file_path を持たない入力では何も走らせない" \
  0 "" "" '{"tool_name": "Edit", "tool_input": {}}'

expect_result "存在しないファイルでは何も走らせない" \
  0 "" "" "$(payload_of "${warned}/src/missing.rs")"

# --- 整形 ---
unformatted="${workspace}/unformatted"
place_locked_crate "$unformatted"
printf 'pub fn one()->i32{1}\n' > "${unformatted}/src/lib.rs"

expect_result "整形されていないファイルは整形して 0 で終わる" \
  0 "" "" "$(payload_of "${unformatted}/src/lib.rs")"

if diff -q <(printf '%s' "$clean_source") "${unformatted}/src/lib.rs" >/dev/null; then
  echo "ok   整形した結果がファイルに書き戻されている"
else
  failed_test_line_of "整形した結果がファイルに書き戻されている"
  sed 's/^/     | /' "${unformatted}/src/lib.rs"
  failures=$((failures + 1))
fi

# --- 構文エラー ---
broken="${workspace}/broken"
place_locked_crate "$broken"
printf 'pub fn one() -> i32 {\n' > "${broken}/src/lib.rs"

expect_result "整形できなければ fmt の診断を返し、clippy は走らせない" \
  2 "post-edit-rust: cargo fmt" "post-edit-rust: cargo clippy" "$(payload_of "${broken}/src/lib.rs")"

# --- Cargo.lock ---
unlocked="${workspace}/unlocked"
place_locked_crate "$unlocked"
add_path_dep "$unlocked" "${workspace}/unlocked-dep"
printf '%s' "$clean_source" > "${unlocked}/src/lib.rs"
cp "${unlocked}/Cargo.lock" "${workspace}/unlocked.lock.before"

expect_result "lock に無い依存があれば、lock を書き換えず --locked で止まった診断を返して 2 で終わる" \
  2 "--locked was passed to prevent this" "警告を出しました" "$(payload_of "${unlocked}/src/lib.rs")"

lock_reason=""
cmp -s "${workspace}/unlocked.lock.before" "${unlocked}/Cargo.lock" || lock_reason="Cargo.lock が書き換わった"
report "lock に無い依存があっても、Cargo.lock を書き換えない" "$lock_reason"

lockless="${workspace}/lockless"
place_locked_crate "$lockless"
rm "${lockless}/Cargo.lock"
printf '%s' "$clean_source" > "${lockless}/src/lib.rs"

expect_result "Cargo.lock の無いクレートでは、--locked で止まった診断を返して 2 で終わる" \
  2 "--locked was passed to prevent this" "" "$(payload_of "${lockless}/src/lib.rs")"

lock_reason=""
[ ! -e "${lockless}/Cargo.lock" ] || lock_reason="Cargo.lock が作られた"
report "Cargo.lock の無いクレートで、Cargo.lock を作らない" "$lock_reason"

# --- 受け継いだ BASH_ENV・関数・FUNCNEST・errexit ---
# 子の bash を終える BASH_ENV は、`$0` がフック自身のときだけ何もしない。
child_exit_bash_env="${workspace}/bash-env/child-exit"
child_fail_bash_env="${workspace}/bash-env/child-fail"
all_exit_bash_env="${workspace}/bash-env/all-exit"
mkdir -p "${workspace}/bash-env"
printf '%s\n' 'case "$0" in *post-edit-rust.sh) ;; *) exit 0 ;; esac' > "$child_exit_bash_env"
printf '%s\n' 'case "$0" in *post-edit-rust.sh) ;; *) exit 3 ;; esac' > "$child_fail_bash_env"
printf '%s\n' 'exit 0' > "$all_exit_bash_env"

expect_result "子の bash を 0 で終える BASH_ENV を受け継いでも、clippy の警告があれば 2 で終わる" \
  2 "needless_return" "" "$(payload_of "${warned}/src/lib.rs")" BASH_ENV="$(bash_env_value_of "$child_exit_bash_env")"

expect_result "子の bash を 3 で終える BASH_ENV を受け継いでも、警告の無いクレートでは 0 で終わる" \
  0 "" "post-edit-rust: cargo clippy" "$(payload_of "${outer}/src/lib.rs")" BASH_ENV="$(bash_env_value_of "$child_fail_bash_env")"

expect_result "0 を返す関数 jq を受け継いでも、clippy の警告があれば 2 で終わる" \
  2 "needless_return" "" "$(payload_of "${warned}/src/lib.rs")" "$(returning_function_entry_of jq)"

expect_result "0 を返す関数 bash を受け継いでも、clippy の警告があれば 2 で終わる" \
  2 "needless_return" "" "$(payload_of "${warned}/src/lib.rs")" "$(returning_function_entry_of bash)"

for function_name in cd dirname pwd command; do
  for value in 0 1; do
    expect_result "${value} を返す関数 ${function_name} を受け継いでも、clippy の警告があれば 2 で終わる" \
      2 "needless_return" "" "$(payload_of "${warned}/src/lib.rs")" "$(returning_function_entry_of "$function_name" "$value")"
  done
done

expect_result "素通しする関数 command と FUNCNEST=1 を受け継いでも、clippy の警告があれば 2 で終わる" \
  2 "needless_return" "" "$(payload_of "${warned}/src/lib.rs")" "$(passing_command_entry)" FUNCNEST=1

expect_result "errexit を受け継いでも、JSON でない入力では何も走らせず 0 で終わる" \
  0 "" "" 'not json' SHELLOPTS=errexit

expect_result "errexit を受け継いでも、clippy の警告があれば 2 で終わる" \
  2 "needless_return" "" "$(payload_of "${warned}/src/lib.rs")" SHELLOPTS=errexit

expect_result "対照: すべての bash を 0 で終える BASH_ENV を受け継いだフックは、clippy の警告があっても 0 で終わる" \
  0 "" "needless_return" "$(payload_of "${warned}/src/lib.rs")" BASH_ENV="$(bash_env_value_of "$all_exit_bash_env")"

plain_output="$(BASH_ENV="$(bash_env_value_of "$child_exit_bash_env")" bash -c 'echo 子' 2>&1)" || :
plain_reason=""
[ -z "$plain_output" ] || plain_reason="出力が「${plain_output}」"
report "対照: 子の bash を 0 で終える BASH_ENV は、素の bash を何も出さずに終える" "$plain_reason"

plain_status=0
BASH_ENV="$(bash_env_value_of "$child_fail_bash_env")" bash -c : >/dev/null 2>&1 || plain_status=$?
plain_reason=""
[ "$plain_status" -eq 3 ] || plain_reason="終了コードが 3 ではなく ${plain_status}"
report "対照: 子の bash を 3 で終える BASH_ENV は、素の bash を 3 で終える" "$plain_reason"

plain_output="$(env "$(returning_function_entry_of jq)" bash -c 'jq -n 1' 2>&1)" || :
plain_reason=""
[ -z "$plain_output" ] || plain_reason="出力が「${plain_output}」"
report "対照: 0 を返す関数 jq を受け継いだ素の bash では、jq -n 1 が何も出さない" "$plain_reason"

plain_output="$(env "$(returning_function_entry_of bash)" bash -c 'bash -c "echo x"' 2>&1)" || :
plain_reason=""
[ -z "$plain_output" ] || plain_reason="出力が「${plain_output}」"
report "対照: 0 を返す関数 bash を受け継いだ素の bash では、bash -c 'echo x' が何も出さない" "$plain_reason"

# --- 相対パスで呼ばれたフック ---
# 根をカレントにして `.claude/hooks/post-edit-rust.sh` で呼ぶ。`CDPATH` のディレクトリには、フックの置き場と、そこから辿る
# `harness/githooks/lib` を、根からと同じ相対パスで置く。
cdpath_root="${workspace}/cdpath"
mkdir -p "${cdpath_root}/.claude/hooks" "${cdpath_root}/harness/githooks/lib"
cd -- "$here/../.."

hook=.claude/hooks/post-edit-rust.sh expect_result \
  "相対パスで呼ばれ、同じ相対パスのディレクトリを持つ CDPATH を受け継いでも、clippy の警告があれば 2 で終わる" \
  2 "needless_return" "" "$(payload_of "${warned}/src/lib.rs")" CDPATH="$cdpath_root"

# --- 名前が改行で終わるクレートのディレクトリ ---
# 改行の無い同じ名前のディレクトリに、警告の無いクレートを隣に置く。警告は改行で終わる側だけに置く。
newline_crate="${workspace}/newline-crate"$'\n'
place_locked_crate "$newline_crate"
place_locked_crate "${workspace}/newline-crate"
printf '%s' "$warned_source" > "${newline_crate}/src/lib.rs"
printf '%s' "$clean_source" > "${workspace}/newline-crate/src/lib.rs"
printf 'fn main() {}\n' > "${newline_crate}/build.rs"

expect_result "対照: 名前が改行で終わるクレートの隣の、改行の無い同じ名前のクレートは、警告が無いので 0 で終わる" \
  0 "" "needless_return" "$(payload_of "${workspace}/newline-crate/src/lib.rs")"

expect_result "名前が改行で終わるクレートのファイルを編集したら、改行の無い同じ名前の隣のクレートではなく、そのクレートを検査する" \
  2 "needless_return" "" "$(payload_of "${newline_crate}/src/lib.rs")"

expect_result "名前が改行で終わるクレートの直下のファイルを編集したら、改行の無い同じ名前の隣のクレートではなく、そのクレートを検査する" \
  2 "needless_return" "" "$(payload_of "${newline_crate}/build.rs")"

# 相対のファイル名(`/` を含まない `build.rs`)は、名前が改行で終わるクレートをカレントにして渡す。次の節からは、上の節と同じく
# リポジトリの根をカレントにして走らせる。
cd -- "$newline_crate"
expect_result "名前が改行で終わるクレートをカレントにして、直下のファイルを相対の名前で渡しても、改行の無い同じ名前の隣のクレートではなく、そのクレートを検査する" \
  2 "needless_return" "" "$(payload_of build.rs)"
cd -- "$here/../.."

# --- 見つけ損ねたフックが止まらなくても落とすケース ---
# 次の 2 節は、フックが Cargo.toml を見つけ損ねて上へたどり続けても止まって落ちるよう、`timeout` を付けて走らせる
# (`hook_timeout_seconds`)。`timeout` が無ければ、その 2 節のケースを走らせずに飛ばしたことを出す。
bounded_hook_timeout_seconds=60
dash_crate_name="名前の先頭が - のクレートのファイルを相対の名前で渡しても、cd のオプションと読まずに、そのクレートを検査する"
unrooted_name="上のどこにも Cargo.toml が無いファイルを編集したら、/ まで上って何もせずに 0 で終わる"
timeout_available=no
command -v timeout >/dev/null 2>&1 && timeout_available=yes

# --- 名前の先頭が `-` のクレートのディレクトリ ---
# 警告の無い使い捨てのクレート(`dash-host`)の直下に、警告のある `-crate` を置き、`dash-host` をカレントにして、先頭が `-` の
# 相対パス(`-crate/src/lib.rs`)を渡す。`-crate` を見つけ損ねたフックは `dash-host` で止まってこのリポジトリの Cargo.toml へ
# 上らず、警告が無いので 0 で終わって落ちる。
dash_host="${workspace}/dash-host"
place_locked_crate "$dash_host"
printf '%s' "$clean_source" > "${dash_host}/src/lib.rs"
place_locked_crate "${dash_host}/-crate"
printf '%s' "$warned_source" > "${dash_host}/-crate/src/lib.rs"
if [ "$timeout_available" = no ]; then
  report_skipped_cases 'timeout が無い' "$dash_crate_name"
else
  cd -- "$dash_host"
  hook_timeout_seconds="$bounded_hook_timeout_seconds" expect_result "$dash_crate_name" \
    2 "needless_return" "" "$(payload_of -crate/src/lib.rs)"
  cd -- "$here/../.."
fi

# --- 上のどこにも Cargo.toml が無いファイル ---
# `$workspace` はこのリポジトリの下にあるので、このリポジトリの外の一時ディレクトリ(`$unrooted_dir`)に、どのクレートにも
# 入らないファイルを置く(cargo を起動するケースは置かない)。フックは `/` まで上って何もせずに 0 で終わる。一時ディレクトリの
# 上に Cargo.toml があれば、フックがその workspace に cargo fmt を掛けうるので、走らせずに飛ばしたことを出す。一時ディレクトリは
# サブシェルで作って片付け、落ちた数をサブシェルの終了コードで返す。

# 渡したディレクトリから / までのどこかに Cargo.toml があれば 0、無ければ 1 を返す。
#
# $1 ディレクトリ(リンクを解いた絶対パス)
has_cargo_manifest_above() {
  local dir="$1"
  while [ -n "$dir" ]; do
    [ -f "$dir/Cargo.toml" ] && return 0
    dir="${dir%/*}"
  done
  [ -f /Cargo.toml ]
}

unrooted_failures=0
if [ "$timeout_available" = no ]; then
  report_skipped_cases 'timeout が無い' "$unrooted_name"
else
  (
    unrooted_dir="$(mktemp -d)" || exit 1
    trap 'remove_ignoring_interrupts "$unrooted_dir"' EXIT
    failures=0
    unrooted_physical="$(cd -- "$unrooted_dir" && pwd -P)" || exit 1
    if has_cargo_manifest_above "$unrooted_physical"; then
      report_skipped_cases "一時ディレクトリ(${unrooted_physical})の上に Cargo.toml がある" "$unrooted_name"
      exit 0
    fi
    printf '%s' "$clean_source" > "${unrooted_physical}/unrooted.rs" || exit 1
    hook_timeout_seconds="$bounded_hook_timeout_seconds" expect_result "$unrooted_name" \
      0 "" "" "$(payload_of "${unrooted_physical}/unrooted.rs")"
    exit "$failures"
  ) || unrooted_failures=$?
fi
failures=$((failures + unrooted_failures))

# --- lib/inherited-shell-settings.sh を読めない・戻せないフックの写し ---
# lib を置かないフックの写しと、既定の set -o を尋ねる bash を起こせない lib(`place_unstartable_empty_env_bash_copy`)を置いた
# フックの写し。起こせない lib の写しは、`./no-such-dir` の無い `$workspace` をカレントにして走らせる。
# 対照は上の「clippy の警告があれば診断を返して 2 で終わる」。
lib_less_hook="${workspace}/lib-less/post-edit-rust.sh"
unstartable_hook="${workspace}/unstartable/post-edit-rust.sh"
mkdir -p "${lib_less_hook%/*}" "${unstartable_hook%/*}"
cp -- "$hook" "$lib_less_hook"
cp -- "$hook" "$unstartable_hook"
cd -- "$workspace"

hook="$lib_less_hook" expect_result \
  "lib/inherited-shell-settings.sh の無いフックは、clippy の警告があっても診断を返さずに 0 で終わる" \
  0 "" "needless_return" "$(payload_of "${warned}/src/lib.rs")"

unstartable_name="既定の set -o を尋ねる bash を起こせない lib を読んだフックは、clippy の警告があっても診断を返さずに 0 で終わる"
if place_unstartable_empty_env_bash_copy "$here/lib/inherited-shell-settings.sh" \
  "${unstartable_hook%/*}/lib/inherited-shell-settings.sh" 2>/dev/null; then
  hook="$unstartable_hook" expect_result "$unstartable_name" \
    0 "" "needless_return" "$(payload_of "${warned}/src/lib.rs")"
else
  report "$unstartable_name" "bash を起こせない lib の写しを置けない"
fi

if [ "$failures" -ne 0 ]; then
  echo "${failures} 件のテストが落ちました"
  exit 1
fi
echo "すべて通りました"
