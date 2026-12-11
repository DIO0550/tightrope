#!/usr/bin/env bash
#
# `cases-fixtures.sh` の、ディレクトリの `*.sh` を写す `place_script_copies` と、`lib-users.sh` の表のディレクトリの `*.sh` を写す
# `place_checked_lib_dir_copies` の判定表。どちらも一時ディレクトリに置いた元を直に写させ、終了コードと、写し先のパスに何が
# あるかを照らす。写し先のパスの答えは `通常のファイル:<中身>`・`リンク`・`ディレクトリ`・`無い` のどれか(`entry_of`)。
#
# ケース
# - S0〜S6: 通常のファイル `real.sh`・通常のファイルを指すリンク `link.sh`・ディレクトリを指すリンク `dirlink.sh`・壊れたリンク
#   `broken.sh`・ディレクトリ `dir.sh/`・通常のファイル `note.txt` を置いた元を写す。0 で終わり、`real.sh` と、リンク先の中身の
#   `link.sh` だけが通常のファイルとして写る
# - C1: 写し先に `a.sh/` ディレクトリを置いた元の `a.sh` を写すと、写せずに 1 を返す
# - N1・N2: 元が通常のファイル・無いパスなら、そのパスを標準エラーに出して 1 を返す
# - E1: 元に `*.sh` が 1 つも無くても 0 で終わり、写し先を空のディレクトリとして作る
# - F1・R0〜R2: lib のパスが `/` で始まり、表のディレクトリに空の行が出る表(F1 で確かめる)で、0 で終わり、照らすディレクトリ
#   `sub` の `*.sh` は写り、元の根の直下の `*.sh` は写らない
# - L1: `lib-users.sh` が無ければ 1 を返す
#
# 使い方: bash .claude/hooks/lib/cases-fixtures-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

source "$here/cases-report.sh" || exit 1
source "$here/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT

# パスに何があるかを出す。リンクなら `リンク`、通常のファイルなら `通常のファイル:<中身>`、ディレクトリなら `ディレクトリ`、
# 何も無ければ `無い`。
#
# $1 照らすパス
entry_of() {
  if [ -L "$1" ]; then
    echo リンク
    return 0
  fi
  if [ -f "$1" ]; then
    echo "通常のファイル:$(cat "$1")"
    return 0
  fi
  if [ -d "$1" ]; then
    echo ディレクトリ
    return 0
  fi
  echo 無い
}

# ディレクトリの直下にあるもの(`.` で始まる名前を含む)の数を出す。
#
# $1 ディレクトリ
entry_count_of() (
  shopt -s nullglob dotglob
  local entries=("$1"/*)
  echo "${#entries[@]}"
)

# 表 `checked_libs` に渡した行を並べた `lib-users.sh` を置く。
#
# $1 置くパス
# $2 表の行(1 行 1 つ)
place_checked_libs_table() {
  printf '%s\n' "checked_libs=\"\$(cat <<'checked_libs'" "$2" checked_libs ')"' | place_file_under "$(dirname -- "$1")" "$(basename -- "$1")"
}


# 実体が通常のファイルの `*.sh` だけを写す

mkdir -p "$work/targets" "$work/kinds/dir.sh" || exit 1
printf 'linked' >"$work/targets/file.txt" || exit 1
printf 'real' >"$work/kinds/real.sh" || exit 1
printf 'note' >"$work/kinds/note.txt" || exit 1
ln -s "$work/targets/file.txt" "$work/kinds/link.sh" || exit 1
ln -s "$work/targets" "$work/kinds/dirlink.sh" || exit 1
ln -s "$work/nowhere" "$work/kinds/broken.sh" || exit 1

kinds_status=0
place_script_copies "$work/kinds" "$work/kinds-copy" || kinds_status=$?
report 0 "$kinds_status" "S0 リンク・ディレクトリ・.sh 以外のファイルが混ざっていても、写して 0 で終わる"
report 通常のファイル:linked "$(entry_of "$work/kinds-copy/link.sh")" "S1 通常のファイルを指すリンクの .sh は、リンク先の中身の通常のファイルとして写る"
report 通常のファイル:real "$(entry_of "$work/kinds-copy/real.sh")" "S2 通常のファイルの .sh は、そのまま写る"
report 無い "$(entry_of "$work/kinds-copy/dirlink.sh")" "S3 ディレクトリを指すリンクの .sh は写らない"
report 無い "$(entry_of "$work/kinds-copy/broken.sh")" "S4 壊れたリンクの .sh は写らない"
report 無い "$(entry_of "$work/kinds-copy/dir.sh")" "S5 名前が .sh で終わるディレクトリは写らない"
report 無い "$(entry_of "$work/kinds-copy/note.txt")" "S6 .sh 以外の通常のファイルは写らない"


# 写せなければ 1 を返す

mkdir -p "$work/blocked" "$work/blocked-copy/a.sh" || exit 1
printf 'a' >"$work/blocked/a.sh" || exit 1
blocked_status=0
place_script_copies "$work/blocked" "$work/blocked-copy" 2>/dev/null || blocked_status=$?
report 1 "$blocked_status" "C1 写し先に同じ名前のディレクトリがあって写せなければ、1 を返す"


# 元がディレクトリでなければ理由を出して 1、*.sh が無くても写し先を作る

# 写す元を渡して `place_script_copies` を呼び、`終了コード <終了コード>` に、元のパスが標準エラーに出たかを `・理由あり` /
# `・理由なし` で足して出す。
#
# $1 写す元
# $2 写し先
source_error_answer_of() {
  local status=0 stderr
  place_script_copies "$1" "$2" 2>"$work/source-error.stderr" || status=$?
  stderr="$(cat "$work/source-error.stderr")"
  if grep -qF -- "$1" <<<"$stderr"; then
    echo "終了コード $status・理由あり"
    return 0
  fi
  echo "終了コード $status・理由なし"
}

printf 'file' >"$work/not-a-dir" || exit 1
report 終了コード\ 1・理由あり "$(source_error_answer_of "$work/not-a-dir" "$work/not-a-dir-copy")" "N1 元が通常のファイルなら、そのパスを標準エラーに出して 1 を返す"
report 終了コード\ 1・理由あり "$(source_error_answer_of "$work/missing" "$work/missing-copy")" "N2 元が無ければ、そのパスを標準エラーに出して 1 を返す"

mkdir -p "$work/no-scripts" || exit 1
printf 'note' >"$work/no-scripts/note.txt" || exit 1
no_scripts_status=0
place_script_copies "$work/no-scripts" "$work/no-scripts-copy" || no_scripts_status=$?
no_scripts_answer="終了コード $no_scripts_status・$(entry_of "$work/no-scripts-copy")・中身 $(entry_count_of "$work/no-scripts-copy") 件"
report "終了コード 0・ディレクトリ・中身 0 件" "$no_scripts_answer" "E1 元に .sh が 1 つも無くても 0 で終わり、写し先を空のディレクトリとして作る"


# 表のディレクトリを同じ根からのパスへ写す

mkdir -p "$work/rows/src/sub" || exit 1
printf 'top' >"$work/rows/src/top.sh" || exit 1
printf 'sub' >"$work/rows/src/sub/s.sh" || exit 1
place_checked_libs_table "$work/rows/lib-users.sh" '/top-lib.sh|sub' || exit 1
rows_dirs="$(checked_lib_dirs_of "$work/rows/lib-users.sh")"
report ,sub "${rows_dirs//$'\n'/,}" "F1 表の行 /top-lib.sh|sub から、表のディレクトリとして空の行と sub が出る(, 区切り)"

rows_status=0
place_checked_lib_dir_copies "$work/rows/lib-users.sh" "$work/rows/src" "$work/rows/dst" || rows_status=$?
report 0 "$rows_status" "R0 表のディレクトリに空の行があっても、写して 0 で終わる"
report 通常のファイル:sub "$(entry_of "$work/rows/dst/sub/s.sh")" "R1 表の照らすディレクトリの .sh は、元の根からと同じパスへ写る"
report 無い "$(entry_of "$work/rows/dst/top.sh")" "R2 表のディレクトリの空の行からは、元の根の直下の .sh を写さない"

unreadable_status=0
place_checked_lib_dir_copies "$work/no-lib-users.sh" "$work/rows/src" "$work/unreadable-dst" 2>/dev/null || unreadable_status=$?
report 1 "$unreadable_status" "L1 lib-users.sh が無ければ、1 を返す"

exit "$cases_failed"
