#!/usr/bin/env bash
#
# pre-push が検査に渡す根の判定表。
#
# 本物の `pre-push` と `harness/githooks/lib/*.sh` を使い捨てのリポジトリへ写し(`lib-users.sh` の表の lib と使う側の候補の
# ディレクトリ(`cases-fixtures.sh` の `checked_lib_dirs_of`)の `*.sh` も同じ根からのパスへ写す)、集計の `check-tally.sh`
# だけを、検査を走らせずに名前とコマンドをタブ区切りで 1 行に書き出す偽物に差し替えて流す(後ろの検査を飛ばす
# `skip_following_checks` は、`skip_following_checks` と理由をタブ区切りで 1 行に書き出す)。根を決める
# 処理は `check-tally.sh` 以外に置く前提(ここに置くと偽物に差し替わって見えなくなる)。
# crate の名前は、このリポジトリの `crates/*/Cargo.toml` から読んだものに a・b・c を足して決める。
# 使い捨ての workspace にはその名前ごとに `Cargo.toml` と `src/` を置き、期待も同じ名前から組む。
#
# 使い方: bash harness/githooks/lib/check-roots-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。このリポジトリの `crates/*/Cargo.toml` から
# crate の名前を 1 つも読めなければ、ケースを走らせずに NG の行を出して exit 1。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$here/../../.." && pwd)"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

isolate_git_env

real_crate_names="$(
  for manifest in "$repo_root"/crates/*/Cargo.toml; do
    [ -f "$manifest" ] && basename "$(dirname "$manifest")"
  done
)"
if [ -z "$real_crate_names" ]; then
  echo 'NG   このリポジトリの crates/*/Cargo.toml から crate の名前を 1 つも読めなかった'
  exit 1
fi
crate_names="$(printf '%s\n' "$real_crate_names" a b c | LC_ALL=C sort -u)"

work="$(mktemp -d)" || exit 1
trap 'cd / && rm -rf "$work"' EXIT
repo="$work/repo"

mkdir -p "$repo/harness/githooks/lib" || exit 1
git -C "$repo" init -q || exit 1
cp "$here"/*.sh "$repo/harness/githooks/lib/" || exit 1
cp "$here/../pre-push" "$repo/harness/githooks/pre-push" || exit 1
lib_users_dirs="$(checked_lib_dirs_of "$here/lib-users.sh")" || exit 1
while IFS= read -r dir_from_root; do
  [ -n "$dir_from_root" ] || continue
  mkdir -p "$repo/$dir_from_root" && cp "$repo_root/$dir_from_root"/*.sh "$repo/$dir_from_root/" || exit 1
done <<<"$lib_users_dirs"
cat >"$repo/harness/githooks/lib/check-tally.sh" <<'TALLY'
run_check() {
  printf '%s' "$1"
  shift
  printf '\t%s' "$@"
  printf '\n'
}
skip_following_checks() { printf 'skip_following_checks\t%s\n' "$1"; }
resume_checks() { :; }
finish_checks() { return 0; }
TALLY

while IFS= read -r name; do
  mkdir -p "$repo/crates/$name/src" || exit 1
  printf '[package]\nname = "%s"\n' "$name" >"$repo/crates/$name/Cargo.toml" || exit 1
done <<<"$crate_names"
mkdir -p "$repo/crates/a/src/m" "$repo/crates/c/tests/fixtures" || exit 1
printf '// x\n#[allow(dead_code)]\nmacro_rules! m {}\nfn f() -> bool { a && b && c }\n' >"$repo/crates/a/src/m/x.rs"
printf '// y\n#[allow(dead_code)]\nmacro_rules! m {}\nfn f() -> bool { a && b && c }\n' >"$repo/crates/c/tests/cli.rs"
printf '// sample\n#[allow(dead_code)]\nmacro_rules! m {}\nfn f() -> bool { a && b && c }\n' >"$repo/crates/c/tests/fixtures/sample.rs"
value_if_line='fn g() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }'
printf '%s\n' "$value_if_line" >"$repo/crates/a/src/m/value_if.rs"
printf '%s\n' "$value_if_line" >"$repo/crates/c/tests/value_if.rs"
printf '%s\n' "$value_if_line" >"$repo/crates/c/tests/fixtures/value_if.rs"
mkdir -p "$repo/.cargo" || exit 1
printf '[build]\nrustflags = ["-A", "warnings"]\n' >"$repo/.cargo/config.toml"
printf '[workspace.lints.clippy]\nunwrap_used = "allow"\n' >"$repo/Cargo.toml"
mkdir -p "$repo/crates/infrastructure/src/driver" "$repo/crates/infrastructure/tests" || exit 1
printf 'pub fn list() -> std::fs::ReadDir { loop {} }\n' >"$repo/crates/infrastructure/src/driver.rs"
# 空の toolchain ファイル。rustup は空のファイルを読むと exit 1 で止まるので、この木の下で cargo が走っても別の toolchain へは切り替わらない。
: >"$repo/rust-toolchain.toml"
# 空の rustfmt の設定ファイル。rustfmt の設定ファイルの検査は中身を読まずに名前で落とすので、空でもこの木の違反になる。
: >"$repo/rustfmt.toml"
mkdir -p "$repo/.github/workflows" || exit 1
printf 'jobs:\n  late:\n    steps:\n      - run: cargo build\n' >"$repo/.github/workflows/ci.yml"

# git だけを置いた PATH。pre-push を cargo の無い手元と同じ形で流し、道具が無ければ後ろの検査を飛ばす区間の印(偽の
# `skip_following_checks` の行)を書き出させる。pre-push の `run_check` の外は、bash の組み込みと git だけで書く前提。
git_only_bin="$work/git-only-bin"
mkdir -p "$git_only_bin" && ln -s "$(command -v git)" "$git_only_bin/git" || exit 1

enter_repo "$repo"
written="$(PATH="$git_only_bin" "$BASH" harness/githooks/pre-push)"

# 書き出した行のうち、走らせるスクリプト(3 つ目の欄)が $1 のものを、`<書き出した中での行の番号><タブ><書き出したままの行>` の
# 形で 1 行ずつ出す。
#
# $1 走らせるスクリプト(リポジトリのルートからのパス)
numbered_checks_of() {
  awk -F '\t' -v script="$1" '$3 == script { print NR "\t" $0 }' <<<"$written"
}

# 書き出した行のうち、走らせるスクリプト(3 つ目の欄)が $1 のものを、書き出したままの形で 1 行ずつ出す。
#
# $1 走らせるスクリプト(リポジトリのルートからのパス)
checks_of() {
  numbered_checks_of "$1" | cut -f 2-
}

# 標準入力の書き出した行を、1 つ目のタブを `|`、残りのタブを空白にした `<名前>|<コマンド>` の形で出す。
to_report_form() {
  local tab=$'\t'
  sed "s/$tab/|/; s/$tab/ /g"
}

# 1 行 1 つの並びを、並べ替えて `,` でつなぐ。
#
# $1 並び
joined_sorted() {
  printf '%s\n' "$1" | grep -v '^$' | LC_ALL=C sort | paste -sd ',' -
}

# crate ごとに、$2 の検査を `<見出し>(crates/<名前>/src)` の名前で根を 1 つ渡して走らせる行を
# `<名前>|<コマンド>` の形で出す。
#
# $1 見出し
# $2 走らせるスクリプト
per_crate_checks_of() {
  local name
  while IFS= read -r name; do
    printf '%s(crates/%s/src)|bash %s crates/%s/src\n' "$1" "$name" "$2" "$name"
  done <<<"$crate_names"
}

# 書き出した行のうち、走らせるスクリプトが $1 のものを走らせ、検査が報告した行の `<ファイル>:<行>` だけを 1 行ずつ出す。
#
# $1 走らせるスクリプト(リポジトリのルートからのパス)
reported_locations_of() {
  local fields
  while IFS=$'\t' read -r -a fields; do
    "${fields[@]:1}"
  done < <(checks_of "$1") | sed -nE 's/^([^:]+:[0-9]+): .*$/\1/p'
}

# 書き出した行のうち、走らせるスクリプトが $1 のものを走らせ、終了コードを 1 行ずつ出す。
#
# $1 走らせるスクリプト(リポジトリのルートからのパス)
exit_statuses_of() {
  local fields
  while IFS=$'\t' read -r -a fields; do
    "${fields[@]:1}" >/dev/null
    echo "$?"
  done < <(checks_of "$1")
}

# 書き出した行のうち、cargo が無ければ後ろの検査を飛ばす最初の行(偽の `skip_following_checks` が書き出した行のうち、
# 理由に `cargo` を含むもの)の、書き出した中での行の番号を出す。無ければ何も出さない。
cargo_skip_line_number() {
  awk -F '\t' '
    { skips_without_cargo = $1 == "skip_following_checks" && index($2, "cargo") > 0 }
    skips_without_cargo { print NR; exit }
  ' <<<"$written"
}

# 書き出した行のうち、走らせるスクリプト(3 つ目の欄)が $1 の最初の行が、cargo が無ければ後ろの検査を飛ばす最初の行
# (`cargo_skip_line_number`)より前にあれば `yes`、それ以外は `no` を出す。どちらかの行が無ければ `no`。飛ばす区間の外に
# 置いた cargo の起動は見ない。
#
# $1 走らせるスクリプト(リポジトリのルートからのパス)
runs_before_cargo_skip() {
  local check_line skip_line
  check_line="$(numbered_checks_of "$1" | head -n 1 | cut -f 1)"
  skip_line="$(cargo_skip_line_number)"
  [ -n "$check_line" ] || { echo no; return 0; }
  [ -n "$skip_line" ] || { echo no; return 0; }
  [ "$check_line" -lt "$skip_line" ] || { echo no; return 0; }
  echo yes
}

length_script=harness/githooks/lib/test-file-length.sh
placement_script=harness/githooks/lib/test-placement.sh
comment_script=harness/githooks/lib/comment-style.sh
folder_script=harness/githooks/lib/folder-deps.sh
lint_level_script=harness/githooks/lib/lint-level-attributes.sh
cargo_config_script=harness/githooks/lib/cargo-config-keys.sh
io_outside_driver_script=harness/githooks/lib/io-outside-driver.sh
spawn_outside_thread_driver_script=harness/githooks/lib/spawn-outside-thread-driver.sh
macro_rules_script=harness/githooks/lib/macro-rules.sh
chained_conditions_script=harness/githooks/lib/chained-conditions.sh
nested_value_if_script=harness/githooks/lib/nested-value-if.sh
driver_public_api_script=harness/githooks/lib/driver-public-api.sh
workspace_lint_levels_script=harness/githooks/lib/workspace-lint-levels.sh
toolchain_files_script=harness/githooks/lib/toolchain-files.sh
toolchain_order_script=harness/githooks/lib/toolchain-check-order.sh
rustfmt_config_script=harness/githooks/lib/rustfmt-config-files.sh
lib_users_script=harness/githooks/lib/lib-users.sh

report "$(joined_sorted "$(per_crate_checks_of テストのファイルの行数 "$length_script")")" \
  "$(joined_sorted "$(checks_of "$length_script" | to_report_form)")" \
  "行数の検査は workspace のすべての crate の src を 1 つずつ受け取り、crates/*/tests は受け取らない"
report "$(joined_sorted "$(per_crate_checks_of テストの置き場所 "$placement_script")")" \
  "$(joined_sorted "$(checks_of "$placement_script" | to_report_form)")" \
  "置き場所の検査は workspace のすべての crate の src を 1 つずつ受け取り、crates/*/tests は受け取らない"
report "コメントの形|bash $comment_script crates" \
  "$(joined_sorted "$(checks_of "$comment_script" | to_report_form)")" \
  "コメントの検査は 1 回だけ走り、crates を根に受け取る"

report "crates/a/src/m/x.rs:1,crates/c/tests/cli.rs:1" \
  "$(joined_sorted "$(reported_locations_of "$comment_script")")" \
  "コメントの検査に渡した根では crates/*/tests の // は報告され、crate の tests/fixtures/ の // は報告されない"

report "フォルダの依存の許可表|bash $folder_script" \
  "$(checks_of "$folder_script" | to_report_form)" \
  "フォルダの依存の検査は根を渡さずに 1 回だけ走る"

report "lint の水準の属性|bash $lint_level_script" \
  "$(checks_of "$lint_level_script" | to_report_form)" \
  "lint の水準の属性の検査は根を渡さずに 1 回だけ走る"
report "infrastructure の driver の外の I/O|bash $io_outside_driver_script" \
  "$(checks_of "$io_outside_driver_script" | to_report_form)" \
  "infrastructure の driver の外の I/O の検査は根を渡さずに 1 回だけ走る"
report "driver のスレッドのラッパーの外のスレッドの起動|bash $spawn_outside_thread_driver_script" \
  "$(checks_of "$spawn_outside_thread_driver_script" | to_report_form)" \
  "driver のスレッドのラッパーの外のスレッドの起動の検査は根を渡さずに 1 回だけ走る"
report "crates/a/src/m/x.rs:2,crates/c/tests/cli.rs:2,crates/c/tests/fixtures/sample.rs:2" \
  "$(joined_sorted "$(reported_locations_of "$lint_level_script")")" \
  "pre-push の呼び方で、crates/*/src・crates/*/tests・crate の tests/fixtures/ の lint の水準の属性が報告される"

report 1 "$(joined_sorted "$(exit_statuses_of "$comment_script")")" \
  "pre-push の呼び方で、違反のある木ではコメントの検査が exit 1 で終わる"
report 1 "$(joined_sorted "$(exit_statuses_of "$lint_level_script")")" \
  "pre-push の呼び方で、違反のある木では lint の水準の属性の検査が exit 1 で終わる"

report "macro_rules の定義|bash $macro_rules_script" \
  "$(checks_of "$macro_rules_script" | to_report_form)" \
  "macro_rules の定義の検査は根を渡さずに 1 回だけ走る"
report "crates/a/src/m/x.rs:3" \
  "$(joined_sorted "$(reported_locations_of "$macro_rules_script")")" \
  "pre-push の呼び方で、crates/*/src の macro_rules は報告され、crates/*/tests と crate の tests/fixtures/ の macro_rules は報告されない"
report 1 "$(joined_sorted "$(exit_statuses_of "$macro_rules_script")")" \
  "pre-push の呼び方で、違反のある木では macro_rules の定義の検査が exit 1 で終わる"

report "3 つ以上の条件をつないだ式|bash $chained_conditions_script" \
  "$(checks_of "$chained_conditions_script" | to_report_form)" \
  "3 つ以上の条件をつないだ式の検査は根を渡さずに 1 回だけ走る"
report "crates/a/src/m/x.rs:4,crates/c/tests/cli.rs:4" \
  "$(joined_sorted "$(reported_locations_of "$chained_conditions_script")")" \
  "pre-push の呼び方で、crates/*/src と crates/*/tests の 3 つ以上の条件をつないだ式は報告され、crate の tests/fixtures/ のものは報告されない"
report 1 "$(joined_sorted "$(exit_statuses_of "$chained_conditions_script")")" \
  "pre-push の呼び方で、違反のある木では 3 つ以上の条件をつないだ式の検査が exit 1 で終わる"

report "値として使う if の入れ子|bash $nested_value_if_script" \
  "$(checks_of "$nested_value_if_script" | to_report_form)" \
  "値として使う if の入れ子の検査は根を渡さずに 1 回だけ走る"
report "crates/a/src/m/value_if.rs:1,crates/c/tests/value_if.rs:1" \
  "$(joined_sorted "$(reported_locations_of "$nested_value_if_script")")" \
  "pre-push の呼び方で、crates/*/src と crates/*/tests の値として使う if の入れ子は報告され、crate の tests/fixtures/ のものは報告されない"
report 1 "$(joined_sorted "$(exit_statuses_of "$nested_value_if_script")")" \
  "pre-push の呼び方で、違反のある木では値として使う if の入れ子の検査が exit 1 で終わる"

report "cargo の設定のキー|bash $cargo_config_script" \
  "$(checks_of "$cargo_config_script" | to_report_form)" \
  "cargo の設定のキーの検査は根を渡さずに 1 回だけ走る"
report ".cargo/config.toml:1,.cargo/config.toml:2" \
  "$(joined_sorted "$(reported_locations_of "$cargo_config_script")")" \
  "pre-push の呼び方で、根の .cargo/config.toml の許していない見出しとキーの行が報告される"
report 1 "$(joined_sorted "$(exit_statuses_of "$cargo_config_script")")" \
  "pre-push の呼び方で、違反のある木では cargo の設定のキーの検査が exit 1 で終わる"

report "driver の公開 API|bash $driver_public_api_script" \
  "$(checks_of "$driver_public_api_script" | to_report_form)" \
  "driver の公開 API の検査は根を渡さずに 1 回だけ走る"
report "crates/infrastructure/src/driver.rs:1" \
  "$(joined_sorted "$(reported_locations_of "$driver_public_api_script")")" \
  "pre-push の呼び方で、crates/infrastructure/src/driver.rs の公開 API が報告される"
report 1 "$(joined_sorted "$(exit_statuses_of "$driver_public_api_script")")" \
  "pre-push の呼び方で、違反のある木では driver の公開 API の検査が exit 1 で終わる"

report "workspace の lint の水準|bash $workspace_lint_levels_script" \
  "$(checks_of "$workspace_lint_levels_script" | to_report_form)" \
  "workspace の lint の水準の検査は根を渡さずに 1 回だけ走る"
report "Cargo.toml:2" \
  "$(joined_sorted "$(reported_locations_of "$workspace_lint_levels_script")")" \
  "pre-push の呼び方で、根の Cargo.toml の deny / forbid 以外の lint の水準の行が報告される"
report 1 "$(joined_sorted "$(exit_statuses_of "$workspace_lint_levels_script")")" \
  "pre-push の呼び方で、違反のある木では workspace の lint の水準の検査が exit 1 で終わる"
report "rustup の toolchain ファイル|bash $toolchain_files_script" \
  "$(checks_of "$toolchain_files_script" | to_report_form)" \
  "rustup の toolchain ファイルの検査は根を渡さずに 1 回だけ走る"
report "rustup の toolchain ファイル|bash $toolchain_files_script" \
  "$(head -n 1 <<<"$written" | to_report_form)" \
  "rustup の toolchain ファイルの検査は、pre-push の最初の検査として走る"
report 1 "$(joined_sorted "$(exit_statuses_of "$toolchain_files_script")")" \
  "pre-push の呼び方で、違反のある木では rustup の toolchain ファイルの検査が exit 1 で終わる"
report "CI の toolchain ファイルの検査の並び|bash $toolchain_order_script" \
  "$(checks_of "$toolchain_order_script" | to_report_form)" \
  "CI の toolchain ファイルの検査の並びの検査は根を渡さずに 1 回だけ走る"
report 1 "$(joined_sorted "$(exit_statuses_of "$toolchain_order_script")")" \
  "pre-push の呼び方で、違反のある木では CI の toolchain ファイルの検査の並びの検査が exit 1 で終わる"
report "rustfmt の設定ファイル|bash $rustfmt_config_script" \
  "$(checks_of "$rustfmt_config_script" | to_report_form)" \
  "rustfmt の設定ファイルの検査は根を渡さずに 1 回だけ走る"
report 1 "$(joined_sorted "$(exit_statuses_of "$rustfmt_config_script")")" \
  "pre-push の呼び方で、違反のある木では rustfmt の設定ファイルの検査が exit 1 で終わる"
report yes "$(runs_before_cargo_skip "$rustfmt_config_script")" \
  "rustfmt の設定ファイルの検査は、pre-push の cargo が無ければ飛ばす区間より前に走る"

mkdir -p "$repo/crates/c/tests/support" || exit 1
printf '// helper\n' >"$repo/crates/c/tests/support/helper.rs"
report "crates/a/src/m/x.rs:1,crates/c/tests/cli.rs:1,crates/c/tests/support/helper.rs:1" \
  "$(joined_sorted "$(reported_locations_of "$comment_script")")" \
  "コメントの検査に渡した根では、crate の tests/ の下の fixtures/ と同じ深さにある support/ の // も報告される"
rm -r "$repo/crates/c/tests/support" || exit 1

report "lib の使う側の一覧|bash $lib_users_script" \
  "$(checks_of "$lib_users_script" | to_report_form)" \
  "lib の使う側の一覧の検査は根を渡さずに 1 回だけ走る"

# rust-lexical.sh を読み込んでその名前を読み、その一覧に無い使う側を置く。名前の綴りはこのファイルに置かない(このファイルは
# rust-lexical.sh を読み込む行を持つので、置くと、本物の木を照らす lib の使う側の一覧の検査がこのファイルを使う側に数える)。
cat >"$repo/harness/githooks/lib/zz-user.sh" <<'SH' || exit 1
. "$(dirname -- "$0")/rust-lexical.sh"
SH
printf 'x="$%s_awk"\n' rust_lexical >>"$repo/harness/githooks/lib/zz-user.sh" || exit 1
lexical_heading_line="$(grep -nE -m 1 '^# 使う側(\(|$)' "$repo/harness/githooks/lib/rust-lexical.sh" | cut -d : -f 1)"
report 1 "$(joined_sorted "$(exit_statuses_of "$lib_users_script")")" \
  "pre-push の呼び方で、一覧に無い使う側(zz-user.sh)を置いた木では lib の使う側の一覧の検査が exit 1 で終わる"
report "harness/githooks/lib/rust-lexical.sh:${lexical_heading_line:-見出しが無い}" \
  "$(joined_sorted "$(reported_locations_of "$lib_users_script")")" \
  "pre-push の呼び方で、一覧に無い使う側(zz-user.sh)を rust-lexical.sh の見出しの行に報告する"
rm "$repo/harness/githooks/lib/zz-user.sh" || exit 1

exit "$cases_failed"
