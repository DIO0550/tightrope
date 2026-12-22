#!/usr/bin/env bash
#
# rustup の toolchain ファイル(`rust-toolchain.toml` / 旧名 `rust-toolchain`)が無いかの検査。rustup はカレントディレクトリから
# 上へ探したこのファイルで toolchain を選び、`[toolchain]` の `path` で任意のディレクトリの cargo・cargo-clippy・rustfmt・rustdoc を
# 起動するので、PR が入れたファイル 1 つで検査の道具がすべて差し替わる。中身は読まず、名前だけで落とす。
#
# 使い方: bash harness/githooks/lib/toolchain-files.sh [<根>]   (<根> の既定は .)
# 探し方・出力・終了コードは `files-by-name.sh` の `show_files_by_name`(理由の頭は `toolchain-files`)。隣の `files-by-name.sh` を
# 読み込めないときと、既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)ときも、
# そのことを同じ形で標準エラーへ出して exit 2。
#
# 拾う名前: `rust-toolchain.toml` / `rust-toolchain`(大文字小文字を問わない。拾う種類と見ない場所は `files-by-name.sh` の冒頭)
#
# 漏れの倒れる向き
# - 中身(`path` / `channel`)と種類を見ずに落とす。読み分けの一覧を持たないので、rustup が読む書き方が増えても通る側に漏れない
# - 大文字小文字を区別しない。区別しないファイルシステム(macOS の既定)では、rustup が別の綴りのファイルを読みうる
#
# 落とす側へ倒した代償と、避け方
# - 手元の toolchain を選びたい → `rustup override set <toolchain>` か `RUSTUP_TOOLCHAIN` で選ぶ(どちらもリポジトリに残らない)
# - stable を指すだけのファイル・crate の下のファイル → 1 つ目と同じ
#
# 見ない形
# - `files-by-name.sh` の冒頭「見ない形」の場所
# - <根> より上の階層のファイル・`rustup override`・`RUSTUP_TOOLCHAIN`・`cargo +<toolchain>`(どれもリポジトリの中のファイルではない)
# - 検査より後に、PR のコード(build.rs・テスト・proc macro)が作るファイル
# - PR がこの検査・`files-by-name.sh`・pre-push・CI のワークフローを書き換えて外す形(`toolchain-check-order.sh` の冒頭「守る範囲」)
#
# 置き場所
# - pre-push の最初の検査と、CI のジョブのうち pre-push を走らせずに cargo を起動するものの、cargo より前のステップ。
#   cargo を起動した後に走らせると、差し替わった cargo がこのファイルを消して exit 0 で終われる。CI のジョブで、`cargo` の
#   綴りを含む行がこの検査より前に無いかは `toolchain-check-order.sh` が落とす(綴りの出ない起動は見ない)
# - CI では checkout の直後(rustup の行より前)に置く。`path` の toolchain では `rustup component add` が先に落ち、どの
#   ファイルが原因かを出さない

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "toolchain-files: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'toolchain-files: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state toolchain-files || exit 2
set -uo pipefail
if ! . "$here/files-by-name.sh"; then
  printf 'toolchain-files: %s を読み込めません\n' "$here/files-by-name.sh" >&2
  exit 2
fi

show_files_by_name toolchain-files \
  'rustup の toolchain ファイルがあります(手元の toolchain は rustup override set か RUSTUP_TOOLCHAIN で選んでください):' \
  "${1:-.}" rust-toolchain.toml rust-toolchain
