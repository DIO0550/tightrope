#!/usr/bin/env bash
#
# crate の src の Rust に `macro_rules` が無いかの検査(`rules/architecture.md`「依存方向のルール（必須要件）」)。
# `disallowed-clippy.sh`(を使う検査)・`folder-deps.sh` の「見ない形」のマクロの項を、crate の src でマクロを定義させない
# ことで塞ぐ。
#
# 使い方: bash harness/githooks/lib/macro-rules.sh [<workspace の根>]   (<workspace の根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に `<ファイル>:<行>: <行の中身>` を並べ替えて出し、exit 1。<ファイル> は根からの
# パス(`crates/…`)。
# 検査できないときは、理由を `macro-rules: <理由>` で標準エラーへ出して exit 2。理由は
# 隣の `test-file-path.sh` を読み込めない / `<根>/crates` がディレクトリでない / 走査(find・xargs・awk・sort)に失敗した /
# 既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)、のどれか。
#
# 拾う行
# - `<根>/crates/<crate>/src` の下のすべての `.rs`(単体テストの `tests.rs` と `tests/<観点>.rs` を含む)で、
#   部分文字列 `macro_rules` を含む行。`<crate>` は `<根>/crates` の直下のディレクトリのすべてで、crate の一覧を
#   持たない(後から足した crate も照らす)
# - `macro_rules !` と、`!` の前で改行した定義も `macro_rules` の行で拾う。doc・`//` のコメント・文字列の中も
#   読み分けずに拾う
#
# 照らさない場所
# - crate の src の外(`tests/` の結合テストとその `fixtures/`・`build.rs`・`examples/`・`benches/`・`<根>/crates` の
#   直下のファイル)と、src の無い crate。どれも lib とは別の crate としてコンパイルされるか、どの crate にも入らないか、
#   依存されても lib を持たないので、取り込まれなければ src へマクロを出せない
# - `.rs` 以外のファイル。コードとして読むには `#[path]` か `include!` が要る
# - 上の 2 つを src へ取り込む経路は `folder-deps.sh` が落とす。`#[path]`・`include!`・シンボリックリンクは読めない参照の
#   形として落とす。Cargo.toml の target の `path =`(`[lib]` など)と `[package]` の `build =` は、cargo がそれらの指定
#   無しで見つける場所の外を指すものだけを、検査できないとして落とす
#
# 落とす側へ倒した代償と、避け方
# - doc・コメント・文字列の中の語と、語を含む識別子(`my_macro_rules`) → 言い換える
# - src の中のテストで Rust のソースを入力にする(構文解析のテストのサンプル) → `.rs` 以外の拡張子
#   (`<名前>.rs.txt`)のファイルに置き、`include_str!` で読む(`include_str!` は `folder-deps.sh` が落とさない。
#   落とすのは `include!`・`#[path]` などの読めない参照の形)
#
# 見ない形
# - シンボリックリンク(`find -type f` は辿らない)。`<根>/crates` の下のリンクは `folder-deps.sh` が落とす
#   (`tests/fixtures/` の下は直下の `main.rs` と `mod.rs` だけを落とすが、そこは src の外)
# - `macro` の定義(decl_macro)。stable の rustc ではコンパイルできない
# - 外部 crate のマクロ(`macro_rules` も手続きマクロも)。`crate-deps.sh` は依存してよい外部 crate を名前で
#   照らすだけでマクロの中身を見ず、許可表の `tree-sitter-*` に当たる crate は行を足さずに依存できる
# - workspace に足した手続きマクロの crate。`crate-deps.sh` は許可表に行の無い crate と、行の無い依存を落とすが、
#   行を足せば通る
# - `folder-deps.sh` の見ない形に当たる書き方で src の外のファイルを取り込む経路(行頭が `//` の行の中の
#   `include!` など)

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "macro-rules: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'macro-rules: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state macro-rules || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'macro-rules: %s\n' "$1" >&2
  exit 2
}

. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"

root="${1:-.}"

heading='crates の src の Rust に macro_rules があります(マクロを通すと、展開した先を他の検査が見ないため。どの検査かは harness/githooks/lib/macro-rules.sh の冒頭。語はコメント・文字列の中でも落とします)'

# crate の src の下の行のうち、`macro_rules` を含む行を `crates/<パス>:<行>: <行の中身>` で出す awk。
# crate の src の下かは、`<根>/crates` からのパスが `<crate>/src/` で始まるかで決める。
found_awk='
FNR == 1 {
  in_crate_source = relative_path_of(FILENAME) ~ "^[^/]+/src/"
}
!in_crate_source {
  next
}
index($0, "macro_rules") {
  print "crates/" relative_path_of(FILENAME) ":" FNR ": " $0
}
'

if [ ! -d "$root/crates" ]; then
  exit_unavailable "$root/crates はディレクトリではありません"
fi

found="$(awk_rs_files_under "$root/crates" "$test_file_path_awk$found_awk" | LC_ALL=C sort)"
scan_status=$?
if [ "$scan_status" -ne 0 ]; then
  exit_unavailable "$root/crates の走査に失敗しました(終了コード $scan_status)"
fi

if [ -z "$found" ]; then
  exit 0
fi

printf '%s\n' "$heading" "$found"
exit 1
