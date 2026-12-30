#!/usr/bin/env bash
#
# 単体テストのファイルが読めないほど大きくなっていないかの検査
# (`rules/testing.md`「段をまたぐテストと単体のテストを分ける」)。
#
# 使い方: bash harness/githooks/lib/test-file-length.sh <根>   (<根> は crate の src のディレクトリ)
# 上限の行数を超えたテストのファイルを見出しの下に `<根>/<相対パス>: <行数> 行` で並べて exit 1。
# 無ければ何も出さずに exit 0。<根> を 1 つ渡していない(0 個・2 個以上)・<根> が空・<根> がディレクトリでない・
# 走査に失敗した・違反の行の並べ替えに失敗した・共有のファイル(test-file-path.sh・crate-src-root.sh)が読めない・
# 既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)ときは、理由を
# `test-file-length: <理由>` で標準エラーへ出して exit 2。
#
# 測るのは `test-file-path.sh` の一覧に当たる `*.rs`(一覧を共有する使う側は `test-file-path.sh` の冒頭)。行数は物理行で数え、
# 末尾に改行の無い最後の行も 1 行、0 バイトのファイルは 0 行とする。上限は引数・環境変数で変えさせない。

check_name=test-file-length

here="$(CDPATH= cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)" || { echo "test-file-length: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf '%s: %s を読み込めません\n' "$check_name" "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state test-file-length || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf '%s: %s\n' "$check_name" "$1" >&2
  exit 2
}

. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"
. "$here/crate-src-root.sh" || exit_unavailable "$here/crate-src-root.sh を読み込めません"

# 1 つのテストの観点を読み切れる量。テストの観点の数そのものはレビューが見る。
max_lines=100

assign_crate_src_root root "$check_name" "$@" || exit 2
if [ ! -d "$root" ]; then
  exit_unavailable "$root はディレクトリではありません"
fi

over="$(awk_rs_files_under "$root" -v max="$max_lines" "$test_file_path_awk"'
  FNR == 1 {
    path = relative_path_of(FILENAME)
    measured = is_test_file_path(path)
  }
  measured { lines[path] = FNR }
  END {
    for (p in lines) {
      if (lines[p] > max) print p ": " lines[p] " 行"
    }
  }
')"
scan_status=$?

if [ "$scan_status" -ne 0 ]; then
  exit_unavailable "$root の走査に失敗しました(終了コード $scan_status)"
fi

if [ -z "$over" ]; then
  exit 0
fi

sorted_over="$(printf '%s\n' "$over" | LC_ALL=C sort)"
sort_status=$?

if [ "$sort_status" -ne 0 ]; then
  exit_unavailable "$root の違反の行の並べ替えに失敗しました(終了コード $sort_status)"
fi

printf 'テストのファイルが %s 行を超えています(%s の下)。`<名前>/tests.rs` には `mod <観点>;` だけを置いて、テストを `<名前>/tests/<観点>.rs` へテストの観点ごとに分けてください。1 つのテストの観点だけで超えるなら、そのテストの観点をさらに細かく分けるか、長い入力をクレート直下の `tests/fixtures/` へ出して読みます(assert を含む、テストに依存するヘルパーを共有するなら `<名前>/tests/<ヘルパー>.rs` に `pub(super)` で置けます):\n' "$max_lines" "$root"
rooted_lines_of "$root" "$sorted_over"
exit 1
