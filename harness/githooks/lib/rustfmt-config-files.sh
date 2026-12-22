#!/usr/bin/env bash
#
# rustfmt の設定ファイル(`rustfmt.toml` / `.rustfmt.toml`)が無いかの検査。rustfmt は crate の根(`src/lib.rs`・`tests/<名前>.rs`
# など)のディレクトリから上へ探したこのファイルで整形の流儀を決め、`disable_all_formatting = true` で整形を止めるので、PR が
# 入れたファイル 1 つで fmt の検査が通る。中身は読まず、名前だけで落とす。
#
# 使い方: bash harness/githooks/lib/rustfmt-config-files.sh [<根>]   (<根> の既定は .)
# 探し方・出力・終了コードは `files-by-name.sh` の `show_files_by_name`(理由の頭は `rustfmt-config-files`)。隣の
# `files-by-name.sh` を読み込めないときと、既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)ときも、
# そのことを同じ形で標準エラーへ出して exit 2。
#
# 拾う名前: `rustfmt.toml` / `.rustfmt.toml`(大文字小文字を問わない。拾う種類と見ない場所は `files-by-name.sh` の冒頭)
#
# 漏れの倒れる向き
# - 中身と種類を見ずに落とす。キーの一覧を持たないので、キーの書き方・nightly だけのキーが増えても通る側に漏れない
# - 大文字小文字を区別しない。区別しないファイルシステムでは、rustfmt が別の綴りのファイルを読みうる
# - rustfmt が探す場所の一覧を持たず、<根> の下を全部見る
#
# 落とす側へ倒した代償と、避け方
# - 整形の流儀を変えたい → 許すキーの一覧を持つ形へ、この検査を同じ差分で変える(`cargo-config-keys.sh` の `allowed_keys` の形)
# - 手元だけで流儀を変えたい → 避け方は無い(変えるなら 1 つ目)。ホームディレクトリか利用者の設定ディレクトリに置くとこの検査の
#   外になるが、その設定は手元の fmt の検査と編集後のフックには効き、CI には効かないので、流儀を変えた形は CI で落ちる
# - 流儀を変えないファイル・rustfmt が読まない場所のファイル・ディレクトリ → 1 つ目と同じ
#
# 見ない形
# - `files-by-name.sh` の冒頭「見ない形」の場所。そのうち `<根>/target` の下の設定ファイルは、crate の根をそこに置いた
#   workspace のメンバーなら rustfmt が読む
# - <根> より上の階層・ホームディレクトリ・利用者の設定ディレクトリのファイル(どれもリポジトリの中のファイルではない)
# - 検査より後に、PR のコード(build.rs・テスト・proc macro)が作るファイル
# - PR がこの検査・`files-by-name.sh`・pre-push を書き換えて外す形
#
# 置き場所
# - pre-push の、cargo が無ければ飛ばす区間より前。fmt の後に走る clippy / doc / test は PR の build.rs・proc macro・テストを
#   走らせるので、cargo を起動した後に走らせると、fmt を通した設定ファイルを消して exit 0 で終われる
# - CI では harness ジョブの pre-push で走る。check ジョブと pre-commit には置かない(設定ファイルは cargo を差し替えないので、
#   check ジョブの fmt が通っても harness ジョブが落とす)

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "rustfmt-config-files: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'rustfmt-config-files: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state rustfmt-config-files || exit 2
set -uo pipefail
if ! . "$here/files-by-name.sh"; then
  printf 'rustfmt-config-files: %s を読み込めません\n' "$here/files-by-name.sh" >&2
  exit 2
fi

show_files_by_name rustfmt-config-files \
  'rustfmt の設定ファイルがあります(cargo fmt の既定の流儀で整形してください):' \
  "${1:-.}" rustfmt.toml .rustfmt.toml
