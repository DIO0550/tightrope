# shellcheck shell=bash
#
# crate の src のディレクトリを根に 1 つだけ受け取る検査が、受け取った引数から根を決める関数 `assign_crate_src_root` と、
# 根からのパスの行に根を付けて出す関数 `rooted_lines_of`。
#
# 使う側(どれも source し、`assign_crate_src_root root <検査の名前> "$@" || exit 2` で根を受け取り、違反の行を `rooted_lines_of` で出す)
# - test-placement.sh: テストの置き場所を照らす crate の src を受け取り、<根> がディレクトリかは自分で見る
# - test-file-length.sh: テストのファイルの行数を照らす crate の src を受け取り、<根> がディレクトリかは自分で見る。行は並べ替えてから渡す

# 根を受け取れないときに、何を渡すかを伝える文。
crate_src_root_usage='根に crate の src のディレクトリ(crates/<crate>/src)を 1 つ渡してください'

# 引数がちょうど 1 つで空でなければ、それを根として、名前を渡された変数へそのまま入れて 0 を返す(コマンド置換を通さないので、
# 根の名前の末尾の改行も落とさない)。
# 0 個・2 個以上なら受け取った根の数を、空なら空だったことを、何を渡すかと合わせて
# `<検査の名前>: ` から始めて標準エラーへ出し、変数を変えずに 2 を返す。
#
# $1   入れる変数の名前
# $2   検査の名前(標準エラーの行の接頭辞)
# $3.. 検査が受け取った引数
assign_crate_src_root() {
  if [ "$#" -ne 3 ]; then
    printf '%s: %s（受け取った根の数: %s）\n' "$2" "$crate_src_root_usage" "$(($# - 2))" >&2
    return 2
  fi
  if [ -z "$3" ]; then
    printf '%s: %s（受け取った根: 空）\n' "$2" "$crate_src_root_usage" >&2
    return 2
  fi
  printf -v "$1" '%s' "$3"
}

# 行ごとに、頭に `<根>/`(根が `/` で終わればその 1 つを除く)を付けて標準出力へ出す。根も行も書いたとおりに出す(根の中の改行・
# `\` と、行の頭と行末の空白・`\` を変えない)。根が改行を含んでも、その後ろのパスと同じ並びのまま出る(並べ替えは、根を付ける前の
# 行で行う)。行の区切りは改行だけなので、名前が改行を含むファイルの 1 件は 2 行に割れ、2 行目の頭にも根が付く(見ない形)。
#
# $1 根
# $2 根からのパスで始まる行(1 行 1 件。1 行以上)
rooted_lines_of() {
  printf '%s\n' "$2" | while IFS= read -r rooted_line; do
    printf '%s/%s\n' "${1%/}" "$rooted_line"
  done
}
