#!/usr/bin/env bash
#
# rustup の toolchain ファイル(`rust-toolchain.toml` / 旧名 `rust-toolchain`)が無いかの検査。rustup はカレントディレクトリから
# 上へ探したこのファイルで toolchain を選び、`[toolchain]` の `path` で任意のディレクトリの cargo・cargo-clippy・rustfmt・rustdoc を
# 起動するので、PR が入れたファイル 1 つで検査の道具がすべて差し替わる。中身は読まず、名前だけで落とす。
#
# 使い方: bash harness/githooks/lib/toolchain-files.sh [<根>]   (<根> の既定は .)
# 見つからなければ何も出さずに exit 0。
# 見つかれば、見出しの下に根からのパスを並べ替えて出し、exit 1。
# 検査できないときは、理由を `toolchain-files: <理由>` で標準エラーへ出して exit 2。理由は <根> がディレクトリでない /
# 走査(find か sed)に失敗した、のどちらか。
#
# 拾うもの
# - <根> の下(下の「見ない形」の 1 つ目を除く)の、名前が大文字小文字を問わず `rust-toolchain.toml` か `rust-toolchain` の
#   もの。ファイル・シンボリックリンク(リンク切れを含む)・ディレクトリのどれでも同じで、開かない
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
# - `<根>/target` と `<根>/.git` の下(commit したものも見ない。`cargo-config-keys.sh` と同じ範囲)
# - <根> より上の階層のファイル・`rustup override`・`RUSTUP_TOOLCHAIN`・`cargo +<toolchain>`(どれもリポジトリの中のファイルではない)
# - 名前の違うディレクトリへのシンボリックリンクの下(`find` は辿らない)
# - 検査より後に、PR のコード(build.rs・テスト・proc macro)が作るファイル
# - PR がこの検査・pre-push・CI のワークフローを書き換えて外す形(`toolchain-check-order.sh` の冒頭「守る範囲」)
#
# 置き場所
# - pre-push の最初の検査と、CI のジョブのうち pre-push を走らせずに cargo を起動するものの、cargo より前のステップ。
#   cargo を起動した後に走らせると、差し替わった cargo がこのファイルを消して exit 0 で終われる。CI のジョブで、`cargo` の
#   綴りを含む行がこの検査より前に無いかは `toolchain-check-order.sh` が落とす(綴りの出ない起動は見ない)
# - CI では checkout の直後(rustup の行より前)に置く。`path` の toolchain では `rustup component add` が先に落ち、どの
#   ファイルが原因かを出さない

set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'toolchain-files: %s\n' "$1" >&2
  exit 2
}

root="${1:-.}"
[ -d "$root" ] || exit_unavailable "$root はディレクトリではありません"

found="$(
  export LC_ALL=C
  CDPATH= cd -- "$root" &&
    find . \( -path ./target -o -path ./.git \) -prune -o \
      \( -iname rust-toolchain.toml -o -iname rust-toolchain \) -print | sed 's|^\./||'
)"
scan_status=$?
[ "$scan_status" -eq 0 ] || exit_unavailable "$root の走査に失敗しました(終了コード $scan_status)"
[ -n "$found" ] || exit 0

echo 'rustup の toolchain ファイルがあります(手元の toolchain は rustup override set か RUSTUP_TOOLCHAIN で選んでください):'
printf '%s\n' "$found" | LC_ALL=C sort
exit 1
