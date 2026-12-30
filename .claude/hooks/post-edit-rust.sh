#!/usr/bin/env bash
#
# PostToolUse（Edit / Write / MultiEdit）で `.rs` を編集したら、そのクレートに
# `cargo fmt` をかけ、`cargo clippy` の診断を Claude へ返す。
#
# ここはゲートではない（AGENTS.md「強制力の序列」の層 3）。発火しない環境では
# 即時性だけが失われ、同じ検査は push 前（harness/githooks/pre-push）と CI が拾う。
#
# 終了コード: 0 = 何もしなかった（lib/inherited-shell-settings.sh を読めない・受け継いだシェルの設定を戻せないときを含む）/
# 通った。2 = 診断を stderr に出した（PostToolUse の exit 2 は stderr を Claude に渡す。編集は取り消されない）。

# 受け継いだシェルの設定を消して戻す。行の形は lib/inherited-shell-settings.sh の冒頭の「呼ぶ側との約束」、終わり方は「何もせずに終える終わり方」。
hook_dir="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}."
POSIXLY_CORRECT=1
unset -f command || :
unset POSIXLY_CORRECT
command . "$hook_dir/lib/inherited-shell-settings.sh" && reset_inherited_shell_settings || exit 0
set -uo pipefail

# jq と cargo が無い環境では黙って通す。検査できないことを理由に編集を止めても、
# 検査の質は上がらない（harness/githooks/pre-push と同じ扱い）。
if ! command -v jq >/dev/null 2>&1 || ! command -v cargo >/dev/null 2>&1; then
  exit 0
fi

file_path="$(jq -r '.tool_input.file_path // empty' 2>/dev/null)"

if [ -z "$file_path" ] || [ "${file_path##*.}" != "rs" ] || [ ! -f "$file_path" ]; then
  exit 0
fi

# 編集したファイルから上へ、最も近い Cargo.toml を探す。
#
# Why not（プロジェクトの根の Cargo.toml に固定する）: テストのフィクスチャなど別のクレートを
# 編集したとき、根で走らせるとそのファイルを fmt も clippy も見ない。
#
# ディレクトリの名前の末尾の改行を落とさないよう、親は `dirname` のコマンド置換でなく `%/*` で取り、`pwd` は後ろに 1 字足して
# 受け取り、その字と `pwd` の改行を除く。相対の親には `./` を付けて `cd --` に渡す(`-` で始まる名前をオプションや OLDPWD と
# 読ませず、CDPATH も引かせない。harness/githooks/lib/root-directory.sh の `with_root_as_cwd` と同じ形)。
case "$file_path" in
  */*) file_dir="${file_path%/*}" ;;
  *) file_dir=. ;;
esac
case "$file_dir" in
  '' | /*) ;;
  *) file_dir="./$file_dir" ;;
esac
crate_dir="$(cd -- "${file_dir:-/}" && pwd && printf x)"
crate_dir="${crate_dir%?x}"
while [ ! -f "${crate_dir}/Cargo.toml" ]; do
  if [ "$crate_dir" = "/" ]; then
    exit 0
  fi
  crate_dir="${crate_dir%/*}"
  crate_dir="${crate_dir:-/}"
done
manifest="${crate_dir}/Cargo.toml"

# Why not（`rustfmt --edition 2024 <file>`）: 版を Cargo.toml と二重に持つことになる。
# クレート全体にかけても、CI が fmt を無条件に通しているので編集していないファイルは変わらない。
#
# 整形できないのは構文が壊れているときで、clippy は同じエラーを重ねて出すだけなので走らせない。
if ! fmt_output="$(cargo fmt --manifest-path "$manifest" 2>&1)"; then
  {
    echo "post-edit-rust: cargo fmt が失敗しました（${file_path}）"
    printf '%s\n' "$fmt_output"
  } >&2
  exit 2
fi

# 引数と lock の扱いは harness/githooks/lib/rust-checks.sh が持つ。
rust_checks="$(CDPATH= cd -- "$hook_dir/../../harness/githooks/lib" && pwd)/rust-checks.sh"
if ! clippy_output="$(cd "$crate_dir" && CARGO_TERM_QUIET=true bash "$rust_checks" clippy 2>&1)"; then
  {
    echo "post-edit-rust: cargo clippy が通りませんでした（${file_path}）"
    printf '%s\n' "$clippy_output"
  } >&2
  exit 2
fi

exit 0
