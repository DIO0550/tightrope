# shellcheck shell=bash
#
# 決まった名前のものが根の下に無いかを、中身を読まずに名前だけで照らす検査が共有する本体 `show_files_by_name`。何を・なぜ
# 落とすか・避け方・置き場所は、呼ぶ検査の冒頭が持つ。
#
# 読み込むと、根へ移るのに使う隣の `root-directory.sh` も読み込む。この lib の置き場への `cd` に失敗したら、読み込まずに 1 を返す。
# 読み込めなければ、そのパスを `<パス> を読み込めません` で標準エラーへ出して 1 を返す。この行は
# `<検査の名前>: ` の頭を持たない(頭の付いた理由の行は、1 を受けた読み込む側が続けて出す)。
#
# 使う側(どれも source し、標準エラーの理由の頭・見出し・根・名前の一覧を渡して `show_files_by_name` を呼ぶ)
# - toolchain-files.sh: rustup の toolchain ファイルの名前を渡す
# - rustfmt-config-files.sh: rustfmt の設定ファイルの名前を渡す
#
# 拾うもの
# - <根> の下(下の「見ない形」を除く)の、名前が大文字小文字を問わず渡した名前のどれかと同じもの。ファイル・シンボリックリンク
#   (リンク切れを含む)・ディレクトリのどれでも同じで、開かない
#
# 見ない形
# - `<根>/target` と `<根>/.git` の下(commit したものも見ない。cargo の設定のキーの検査と同じ範囲で、範囲を決め直すときは
#   2 つをまとめて直す)
# - 名前の違うディレクトリへのシンボリックリンクの下(`find` は辿らない)

files_by_name_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || return 1
. "$files_by_name_dir/root-directory.sh" ||
  { printf '%s を読み込めません\n' "$files_by_name_dir/root-directory.sh" >&2; return 1; }

# <根> の下で名前が一致するものを探し、見つかれば見出しの下に根からのパスを並べ替えて出す。
#
# 戻り値: 見つからなければ何も出さずに 0、見つかれば 1。検査できないとき(<根> がディレクトリでない / 走査(find か sed)に
# 失敗した)は、理由を `<理由の頭>: <理由>` で標準エラーへ出し、標準出力へは何も出さずに 2。
#
# $1   理由の頭(呼ぶ検査の名前)
# $2   見出し(見つかったときに、パスの並びの前に 1 行で出す)
# $3   根
# $4.. 探す名前(そのまま find の `-iname` に渡す)
show_files_by_name() {
  local prefix="$1" heading="$2" root="$3"
  shift 3
  local name_tests=() name found scan_status
  for name in "$@"; do
    [ "${#name_tests[@]}" -eq 0 ] || name_tests+=(-o)
    name_tests+=(-iname "$name")
  done

  if [ ! -d "$root" ]; then
    printf '%s: %s はディレクトリではありません\n' "$prefix" "$root" >&2
    return 2
  fi

  found="$(
    export LC_ALL=C
    with_root_as_cwd "$root" find . \( -path ./target -o -path ./.git \) -prune -o \( "${name_tests[@]}" \) -print | sed 's|^\./||'
  )"
  scan_status=$?
  if [ "$scan_status" -ne 0 ]; then
    printf '%s: %s の走査に失敗しました(終了コード %s)\n' "$prefix" "$root" "$scan_status" >&2
    return 2
  fi
  [ -n "$found" ] || return 0

  printf '%s\n' "$heading"
  printf '%s\n' "$found" | LC_ALL=C sort
  return 1
}
