# shellcheck shell=bash
#
# crates の Rust を `rust-tokens.sh` の `rust_token_check_awk` で照らす検査が共有する外枠 `show_pair_brackets_check_violations`。
# 外枠は、隣の `test-file-path.sh`・`rust-lexical.sh`・`rust-tokens.sh` の読み込み・根・照らすファイル・`<根>/crates` の有無・
# 走査とその失敗・出力の形。ファイルごとに字句の列を溜めて照らす骨組み(括弧の対の表と読めない形の報告を含む)は
# `rust-tokens.sh` の `rust_token_check_awk` が持ち、この lib は持たない。何を・なぜ落とすか・直し方・数え方は、呼ぶ検査の冒頭が
# 持つ。
#
# Why(外枠を検査ごとに持たず、この lib に置く): 検査ごとに、読み込めないと検査できない隣の lib が 1 つ(この lib)増える代わりに、
# 隣の 3 lib の読み込みと、読み込めないときの文が 1 か所になる。
#
# 照らすファイル: `<根>/crates` の下のすべての `.rs`(src・単体テスト・結合テスト・`build.rs` など。crate の一覧を持たない)の
# うち、`test-file-path.sh` の `is_crate_fixtures_path` に当たらないもの。字句は `rust-tokens.sh` の `rust_tokens_awk` で分ける
# (doc・コメント・文字列・raw 文字列の中は字句にならない)。
#
# 読めない形: 違反の行の `読めない形(<形>)` の <形> は 文字 / shebang / 閉じない文字列かコメント / 閉じない括弧 / 余分な閉じ括弧
# (どの形をどの行に出すかは `rust-tokens.sh` の冒頭の `rust_tokens_awk` と `rust_token_check_awk`)。
#
# 見ない形
# - `<根>/crates` の外・`.rs` 以外のファイル・シンボリックリンク(`find -type f` は辿らない。`<根>/crates` の下のシンボリック
#   リンクは、フォルダ間の依存の検査(`rules/architecture.md`「依存方向のルール（必須要件）」の表)が落とす)
# - crate の `tests/fixtures/` の下(結合テストが入力に使う置き場。直下の `main.rs` と `mod.rs` も照らさない。この 2 つは
#   フォルダ間の依存の検査が落とす)。字句にも分けないので、読めない形も出さない
# - 括弧の種類の食い違い(`(` を `]` で閉じる。括弧の読み方は `rust-tokens.sh` の冒頭の `rust_token_check_awk`)
# - doc のコードブロック(doctest)の中・マクロの展開先(crate の src の `macro_rules` は、同じ表の検査が落とす)
#
# 使う側との約束
# - この lib を source して `show_pair_brackets_check_violations` を呼ぶ。source した時点で、この lib のディレクトリを、そこへ
#   `cd` して `pwd` が出す綴りで `pair_brackets_check_dir` に持つ(求められなければ source が 0 以外で終わる)。隣の 3 lib は、
#   source した時点ではなく関数を呼んだときに、そのディレクトリから読み込む(source した後にカレントディレクトリを移しても
#   変わらない)
# - 使う側の awk は、`rust-tokens.sh` の冒頭の「`rust_token_check_awk` と使う側の約束」が定義を求める 2 つの関数のうち
#   `check_tokens()` だけを定義し、`is_checked_file` は定義しない(この関数が上の照らすファイルで定義する)。その約束のほかの
#   項は、そのまま使う側の awk にかかる
# - 隣の 3 lib と、`test-file-path.sh` が読み込む `root-directory.sh` と、この lib が行頭で定義する名前を定義し直さない
#   (関数を呼ぶと、隣の 3 lib と `root-directory.sh` の名前が大域に入る)
#
# 使う側(どれも source して `show_pair_brackets_check_violations` を呼ぶ)
# - chained-conditions.sh: 自分の検査の名前・見出し・awk と、受け取った引数を渡す。使う側の awk で、論理演算子でつないだ条件を
#   式ごとに数える
# - nested-value-if.sh: 自分の検査の名前・見出し・awk と、受け取った引数を渡す。使う側の awk で、値として使う if の範囲と、
#   その中の if と、戻り値の型を書いた関数の本体を読む
# - cases-pair-brackets-check.sh: 判定表の F9 で、この lib を相対パスで読み込んでから根へ移り、根を省いて呼ぶ
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

pair_brackets_check_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || return 1

# 検査できなかった理由を `<検査の名前>: <理由>` で標準エラーへ出す。
#
# $1 検査の名前
# $2 理由
show_pair_brackets_check_unavailable_reason() {
  printf '%s: %s\n' "$1" "$2" >&2
}

# `<根>/crates` の下の照らすファイルを使う側の awk で照らし、違反があれば見出しの下に違反の行を並べ替えて(同じ行は 1 行に
# まとめて)出す。違反の行は `<ファイル>:<行>: <文>` で、<ファイル> は根からのパス(`crates/…`)。<文> は使う側の awk が
# `report` に渡したものか、`rust-tokens.sh` の `rust_token_check_awk` が出す `読めない形(<形>)`(<形> は冒頭の「読めない形」)。
#
# 戻り値: 違反が無ければ何も出さずに 0、あれば 1。検査できないとき(隣の `test-file-path.sh` / `rust-lexical.sh` /
# `rust-tokens.sh` を読み込めない / `<根>/crates` がディレクトリでない / 走査(find・xargs・awk・sort)に失敗した)は、理由を
# `<検査の名前>: <理由>` で標準エラーへ出し、標準出力へは何も出さずに 2。読み込めない lib は、`pair_brackets_check_dir` の
# 下のパスで出す。
#
# $1 検査の名前(標準エラーの理由の頭)
# $2 見出し(違反があるときに、違反の行の前に 1 行で出す)
# $3 使う側の awk(`rust_token_check_awk` の後ろに連結する)
# $4 workspace の根(省くか空なら .)
show_pair_brackets_check_violations() {
  local check_name="$1" heading="$2" violations_awk="$3" root="${4:-.}" found scan_status
  local checked_file_awk='
function is_checked_file(p) { return !is_crate_fixtures_path(p) }
'
  . "$pair_brackets_check_dir/test-file-path.sh" ||
    { show_pair_brackets_check_unavailable_reason "$check_name" "$pair_brackets_check_dir/test-file-path.sh を読み込めません"; return 2; }
  . "$pair_brackets_check_dir/rust-lexical.sh" ||
    { show_pair_brackets_check_unavailable_reason "$check_name" "$pair_brackets_check_dir/rust-lexical.sh を読み込めません"; return 2; }
  . "$pair_brackets_check_dir/rust-tokens.sh" ||
    { show_pair_brackets_check_unavailable_reason "$check_name" "$pair_brackets_check_dir/rust-tokens.sh を読み込めません"; return 2; }

  if [ ! -d "$root/crates" ]; then
    show_pair_brackets_check_unavailable_reason "$check_name" "$root/crates はディレクトリではありません"
    return 2
  fi

  found="$(
    set -o pipefail
    RUST_TOKENS_WHITESPACE="$rustc_whitespace_pattern" LC_ALL=C awk_rs_files_under "$root/crates" \
      "$test_file_path_awk$rust_lexical_awk$rust_tokens_awk$rust_token_check_awk$checked_file_awk$violations_awk" | LC_ALL=C sort -u
  )"
  scan_status=$?
  if [ "$scan_status" -ne 0 ]; then
    show_pair_brackets_check_unavailable_reason "$check_name" "$root/crates の走査に失敗しました(終了コード $scan_status)"
    return 2
  fi
  [ -n "$found" ] || return 0

  printf '%s\n' "$heading" "$found"
  return 1
}
