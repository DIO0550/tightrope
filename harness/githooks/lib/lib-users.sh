#!/usr/bin/env bash
#
# 下の表 `checked_libs` に並べた lib の「使う側」の一覧(lib の冒頭の `# 使う側` の一覧の見出しに続く項)を、その lib を読み込んで
# lib が定義する名前を読むファイルと照らす検査。使う側の名前と数は一覧にだけ書き、一覧の外の行(Why など)へ書き戻さない。
#
# 使い方: bash harness/githooks/lib/lib-users.sh [<根>]   (<根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、報告の見出しの下に違反の行を並べ替えて出し、exit 1。<lib> は表の lib の根からのパス。<名前> は使う側のファイルで、
# lib と同じディレクトリのファイルならファイル名、それ以外のディレクトリのファイルなら根からのパス(一覧の項と同じ綴り)。
# 違反の行は次の形。
#   <lib>:<行>: 一覧に無い使う側 <名前>
#     行は一覧の見出しの行。<名前> は下の規則 A で使う側に数えたのに、一覧の項に無いファイル。一覧が途中の行(`#` だけの行・
#     折った項)で終わったときも、その後ろの項の使う側はこれで出る
#   <lib>:<行>: 使っていない項
#     行は、規則 A で使う側に数えないファイルの項の行
#   <lib>:<行>: 2 回目の項
#     行は、同じ名前の項が 2 回目に出た行
#   <lib>:<行>: 一覧の外の使う側の名前 <名前>
#     行は、下の規則 B に当たる行。<名前> は語幹で当たっても `.sh` 付きで出す
#   <lib>:1: 見出し `# 使う側` が無い
#     一覧の見出しが無い lib は、規則 A の報告をこの 1 行にまとめる
# 検査できないときは、理由を `lib-users: <理由>` で標準エラーへ出して exit 2。理由は
# 隣の `root-directory.sh` を読み込めない / 表 `checked_libs` を読めない / 根を 2 つ以上受け取った / 表 `checked_libs` が空 /
# 表 `checked_libs` から lib を 1 つも読めない / 表の行の照らすディレクトリを読めない / 表の行が照らすディレクトリを持たない /
# 表の照らすディレクトリが `<根>` の下のディレクトリでない / 表の lib が無い / 表の lib から行頭で定義する名前を 1 つも読めない /
# 走査(awk・sort)に失敗した /
# 既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)、のどれか。
# 照らすディレクトリをすべて確かめてから lib を確かめる。
#
# 照らすもの
# - lib が定義する名前: lib の行のうち、行頭で `<名前>=`(変数)か `<名前>()`(関数)と定義する名前
# - 一覧の見出し: lib の行のうち、`# 使う側` だけの行か `# 使う側(` で始まる行の最初の 1 つ(`# 使う側との約束` は一覧の
#   見出しでない)
# - 一覧: 一覧の見出しの次の行から続く、項と、その続きの行(項の後ろの、`#` の後に空白 3 つで始まる行)。それ以外の行で
#   一覧を終える。項は `# - ` で始まり、その後ろから最初の `: ` の前まで(<名前>)が `.sh` で終わる行。<名前> は空白を含んで
#   よく、`.sh` の前に 1 字以上要る。<名前> は、lib と同じディレクトリの使う側ならファイル名、それ以外のディレクトリの使う側
#   なら根からのパスで書く(同じディレクトリの使う側を根からのパスで書くと、その項は使っていない項、その使う側は一覧に無い
#   使う側として出る)
# - 規則 A(使う側): 表のその lib の行の照らすディレクトリの、実体が通常のファイルの `*.sh`(シンボリックリンクはリンク先で
#   見る。lib 自身を除く。表の別の lib も含む)のうち、`#` で始まらない行に lib を読み込む行を持ち、かつ `#` で始まらない行に lib が定義する
#   名前を 1 つでも書いたファイル。2 つの行はどちらが先でもよく、同じ行でもよい
#   - lib を読み込む行: 行頭か `;` `&` `|` `!` `(` `{` 空白・タブの直後に `.` か `source` と空白かタブが続き、その後ろに lib の
#     ファイル名を書いた行(`if ! . "$here/<lib>"`・`x && . "$here/<lib>"` も読む。ファイル名の前のパスは見ない)。ファイル名の前後にファイル名の字(英数字と
#     `_` と `-`)が続く綴り(`x<lib>`)は、その lib と読まない
#   - lib が定義する名前: 名前の前後に識別子の字(英数字と `_`)が続く綴り(`<名前>_x`・`x<名前>`)は、その名前と読まない
# - 規則 B(一覧の外の名前): lib の行のうち、一覧の項と続きの行を除く行(一覧の見出しの行と、コードの行を含む)に、使う側の
#   ファイル名(`.sh` 付き)か語幹(`.sh` を除いたもの)を書いた行。根からのパスで書いても、そのファイル名で当たる。ファイル名・
#   語幹の前後にファイル名の字(英数字と `_` と `-`)が続く綴りは当たらない。使う側は、表のすべての lib の、規則 A で使う側に
#   数えたファイルと一覧の項(ファイル名だけの項は、その lib のディレクトリのファイルと読む)の和(別の lib の使う側も当たる)
#   から、表の lib を除いたもの(表の lib は、規則 A で別の表の lib の使う側になっても、lib として言及したものと読む)。出す
#   <名前> は、当たった行の lib から見た綴り(上の違反の行の <名前>)
#
# 漏れの倒れる向き
# - 表 `checked_libs` は許可リストで、表に無い lib の一覧は照らさない(見逃しへ倒れる。表を空にすると検査できない)
# - 表の行の照らすディレクトリも許可リストで、表に無いディレクトリのファイルは使う側に数えない。そこにある使う側は見逃しへ、
#   そこを指す項は「使っていない項」として落とす側へ倒れる(行の照らすディレクトリを空にすると検査できない)
# - 規則 A は綴りで当て、その名前が lib のものか(自前の同じ名前でないか)を見ないので、lib を読み込むファイルの中では落とす側へ
#   倒れる
# - lib を読み込む行は、lib のファイル名を書いた行だけを読む。読めない形(パスを変数に入れた `. "$lib_path"` など)で読み込む
#   ファイルと、lib を読み込まずに名前を読むファイルは使う側に数えないので、一覧に載せたものは「使っていない項」として落とす側へ、
#   一覧に無いものは見逃しへ倒れる
#
# 落とす側へ倒した代償と、避け方
# - コードの行の後ろのコメント(`echo x # $<名前>`・`echo x # . <lib>`)か、字下げした `#` の行にだけ lib が定義する名前か lib を
#   読み込む行を書いたファイルを、もう片方を持てば使う側に数える → コメントから外すか、字下げの無い `#` の行へ移す
# - ヒアドキュメント・文字列の中の、lib を読み込む行の形の綴り(`. "$x/<lib>"` の行を書き出す判定表など)も lib を読み込む行と
#   読み、lib が定義する名前も書いたファイルを使う側に数える → 名前を `printf` で組み立て、その綴りをファイルに書かない
# - `.` を引数に取る別のコマンドの後ろに lib のファイル名を書いた行(`find . -name <lib>` など)も lib を読み込む行と読み、
#   lib が定義する名前も書いたファイルを使う側に数える → `.` を `./` と書く(`find ./ -name <lib>`)
# - lib を読み込むファイルが、lib が定義する名前と同じ名前の自前の変数・関数(`local <名前>=…`)を持つと使う側に数える
#   → 自前の名前を変える
# - lib を読み込む行は lib のファイル名で当てるので、lib と同じファイル名の別のファイル(`sub/<lib>` など)を読み込み、lib が
#   定義する名前も書いた照らすディレクトリのファイルを使う側に数える → 別のファイルを lib と違うファイル名にする
# - 規則 B はファイル名と語幹で当てるので、ファイル名が同じで別のディレクトリにある使う側(`<d1>/x.sh`・`<d2>/x.sh`)は、
#   一覧の外の行にどちらか一方を書いても両方を出す → 一覧の外の行から名前を消す(両方とも消える)
# - 名前に `: ` を含むファイルを使う側に数えると、上の「照らすもの」の一覧の項の <名前> に書けないので、一覧に無い使う側と
#   出る。項に書くとその行で一覧が終わり(`: ` の前が `.sh` で終わるなら、その名前の項と読む)、後ろの項の使う側も一覧に無い
#   使う側・一覧の外の使う側の名前として出る → ファイル名から `: ` を外す
#
# 見ない形
# - 表に無い lib(`# 使う側` の一覧の見出しを持っていても照らさない)
# - lib の照らすディレクトリの外(下のディレクトリ・上のディレクトリと、照らすディレクトリでなければ lib のディレクトリ)の
#   ファイルと、`.sh` 以外のファイル
# - 実体が通常のファイルでない `*.sh`(ディレクトリ・壊れたシンボリックリンクなど)
# - lib が字下げして定義する名前(関数の中の変数)と、`#` で始まる行(字下げの無いもの)にだけ書いた lib が定義する名前と lib を
#   読み込む行
# - lib を介した読み込み(読み込んだ別の lib が lib を読み込んでも、その lib を読み込んだとは読まない)
# - awk の関数の水準でしか頼らない lib どうしの関係(連結した awk の中で別の lib の関数を呼ぶ)。lib が定義する名前は行頭の
#   `<名前>=`・`<名前>()` の形だけなので、awk の関数(`function <名前>(…)`)は名前に入らない
# - 2 つ目の一覧の見出しの下の項(一覧と読まず、規則 B の行として読む)
# - 一覧の項の中身(何を呼ぶか・倒れ方)。項を持つかだけを照らす
# - 一覧の外の行に書いた使う側の数(「3 つとも」のような)と、使う側を名前以外で言い換えた行(「連結して渡す検査」のような
#   役割の言い換え)
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "lib-users: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'lib-users: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state lib-users || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'lib-users: %s\n' "$1" >&2
  exit 2
}

. "$here/root-directory.sh" || exit_unavailable "$here/root-directory.sh を読み込めません"

# 照らす lib。1 行 1 つで `<lib の根からのパス>|<照らすディレクトリ>…`。照らすディレクトリは、使う側を探すディレクトリの
# 根からのパスを空白で区切って 1 つ以上並べ、末尾に `/` を付けない。
checked_libs="$(cat <<'checked_libs'
.github/scripts/lib/commit-range.sh|.github/scripts
.github/scripts/lib/usage.sh|.github/scripts
harness/deps/lib/publish-age.sh|harness/deps .github/scripts
harness/githooks/lib/cargo-metadata.sh|harness/githooks/lib
harness/githooks/lib/crate-src-root.sh|harness/githooks/lib
harness/githooks/lib/inherited-shell-state.sh|harness/githooks/lib harness/deps harness/records .github/scripts
harness/githooks/lib/disallowed-clippy.sh|harness/githooks/lib
harness/githooks/lib/files-by-name.sh|harness/githooks/lib
harness/githooks/lib/io-places.sh|harness/githooks/lib
harness/githooks/lib/listed-place.sh|harness/githooks/lib
harness/githooks/lib/pair-brackets-check.sh|harness/githooks/lib
harness/githooks/lib/rust-lexical.sh|harness/githooks/lib
harness/githooks/lib/root-directory.sh|harness/githooks/lib
harness/githooks/lib/rust-tokens.sh|harness/githooks/lib
harness/githooks/lib/test-file-path.sh|harness/githooks/lib
checked_libs
)" || exit_unavailable '照らす lib の表 checked_libs を読めません'

# 走査の awk が、行頭で定義する名前を 1 つも読めない lib を見つけたときの終了コード(標準出力はその lib のパス)。
no_definitions_status=3

[ "$#" -le 1 ] || exit_unavailable "根は 1 つだけ渡してください(受け取った数: $#)"
root="${1:-.}"

[ -n "$checked_libs" ] || exit_unavailable "照らす lib の表 checked_libs が空です"

newline=$'\n'
lib_paths=()
scan_dirs=()
scan_dirs_text=''

# 照らすディレクトリを `scan_dirs` に 1 つ覚える。既に覚えたディレクトリなら何もしない。
#
# $1 照らすディレクトリの根からのパス
remember_scan_dir() {
  case "$newline$scan_dirs_text$newline" in
    *"$newline$1$newline"*) return 0 ;;
  esac
  scan_dirs+=("$1")
  scan_dirs_text="$scan_dirs_text$newline$1"
}

read_lib=no
while IFS='|' read -r lib dirs_text; do
  read_lib=yes
  read -r -a dirs <<<"$dirs_text" || exit_unavailable "照らす lib の表 checked_libs の $lib の行の照らすディレクトリを読めません"
  [ "${#dirs[@]}" -gt 0 ] || exit_unavailable "照らす lib の表 checked_libs の $lib の行に、照らすディレクトリがありません"
  lib_paths+=("$lib")
  for dir in "${dirs[@]}"; do
    [ -d "$root/$dir" ] || exit_unavailable "照らすディレクトリの $root/$dir がディレクトリではありません"
    remember_scan_dir "$dir"
  done
done <<<"$checked_libs"
[ "$read_lib" = yes ] || exit_unavailable "照らす lib の表 checked_libs から lib を 1 つも読めません"

for lib in "${lib_paths[@]}"; do
  [ -f "$root/$lib" ] || exit_unavailable "照らす lib の $root/$lib がありません"
done

read_paths=("${lib_paths[@]}")
for dir in "${scan_dirs[@]}"; do
  for candidate in "$root/$dir"/*.sh; do
    [ -f "$candidate" ] || continue
    read_paths+=("$dir/${candidate##*/}")
  done
done

heading="lib の使う側の一覧が、lib を読み込んで lib が定義する名前を読むファイルと食い違っています(使う側の名前は表の lib の冒頭の「# 使う側」の一覧にだけ書きます。照らし方は harness/githooks/lib/lib-users.sh の冒頭)"

# 引数の前に並べた表の lib を lib として読み(表にある根からのパスを初めて読むとき)、続く照らすディレクトリの、実体が通常の
# ファイルの `*.sh`(表の lib ももう一度)を使う側の候補として読んで、違反の行を `<lib>:<行>: <文>` で 1 件 1 行に出す awk。
# 引数のパスは根からのパスで、表は環境変数 `CHECKED_LIBS` で受け取る。行頭で定義する名前を 1 つも読めない lib があれば、
# 違反の行の代わりにそのパスを出して `NO_DEFINITIONS_STATUS` の終了コードで終える。
scan_awk='
function is_shell_name_char(c) { return c ~ /[A-Za-z0-9_]/ }
function is_file_name_char(c) { return c ~ /[A-Za-z0-9_-]/ }
function base_name_of(path) {
  sub(/.*\//, "", path)
  return path
}
function stem_of(name) {
  sub(/\.sh$/, "", name)
  return name
}
function has_word(line, word, shell_name_only,   offset, at, start, before, after, bounded) {
  offset = 0
  while ((at = index(substr(line, offset + 1), word)) > 0) {
    start = offset + at
    before = ""
    if (start > 1) before = substr(line, start - 1, 1)
    after = substr(line, start + length(word), 1)
    if (shell_name_only) bounded = !is_shell_name_char(before) && !is_shell_name_char(after)
    else bounded = !is_file_name_char(before) && !is_file_name_char(after)
    if (bounded) return 1
    offset = start
  }
  return 0
}
function dir_of(path) {
  if (!match(path, /.*\//)) return ""
  return substr(path, 1, RLENGTH - 1)
}
function list_name_of(lib, path) {
  if (dir_of(path) == dir_of(lib)) return base_name_of(path)
  return path
}
function item_path_of(lib, name) {
  if (index(name, "/") > 0) return name
  return dir_of(lib) "/" name
}
function report(lib, ln, message) { print lib ":" ln ": " message }
function is_list_heading(line) { return line == "# 使う側" || index(line, "# 使う側(") == 1 }
function item_name_of(line,   rest, name_end, name) {
  if (index(line, "# - ") != 1) return ""
  rest = substr(line, 5)
  name_end = index(rest, ": ")
  if (name_end == 0) return ""
  name = substr(rest, 1, name_end - 1)
  if (name !~ /.\.sh$/) return ""
  return name
}
function is_item_continuation(lib, line) { return item_count[lib] > 0 && index(line, "#   ") == 1 }
function remember_definition(lib, line,   name) {
  if (!match(line, /^[A-Za-z_][A-Za-z0-9_]*(=|\(\))/)) return
  name = substr(line, 1, RLENGTH)
  sub(/(=|\(\))$/, "", name)
  defined_count[lib]++
  defined_name[lib, defined_count[lib]] = name
}
function remember_item(lib, name) {
  item_count[lib]++
  item_name[lib, item_count[lib]] = name
  item_line[lib, item_count[lib]] = FNR
}
function read_lib_line(lib, line,   name, continues_list, opens_list) {
  remember_definition(lib, line)
  name = item_name_of(line)
  continues_list = in_list[lib] && (name != "" || is_item_continuation(lib, line))
  if (continues_list) {
    if (name != "") remember_item(lib, name)
    return
  }
  in_list[lib] = 0
  opens_list = !(lib in list_heading_line) && is_list_heading(line)
  if (opens_list) {
    list_heading_line[lib] = FNR
    in_list[lib] = 1
  }
  outside_list_count[lib]++
  outside_list_text[lib, outside_list_count[lib]] = line
  outside_list_line[lib, outside_list_count[lib]] = FNR
}
function sources_lib(line, lib) {
  if (!match(line, /(^|[;&|!({ \t])(\.|source)[ \t]/)) return 0
  return has_word(substr(line, RSTART + RLENGTH), base_name_of(lib), 0)
}
function reads_definition(lib, line,   j) {
  for (j = 1; j <= defined_count[lib]; j++) if (has_word(line, defined_name[lib, j], 1)) return 1
  return 0
}
function remember_sourcing(lib, file, line) {
  if ((lib, file) in sourced) return
  if (sources_lib(line, lib)) sourced[lib, file] = 1
}
function remember_reading(lib, file, line) {
  if ((lib, file) in reads) return
  if (reads_definition(lib, line)) reads[lib, file] = 1
}
function read_candidate_line(file, dir, line,   k, lib) {
  if (index(line, "#") == 1) return
  for (k = 1; k <= lib_total; k++) {
    lib = lib_at[k]
    if (lib == file) continue
    if (!((lib, dir) in scans)) continue
    remember_sourcing(lib, file, line)
    remember_reading(lib, file, line)
  }
}
function remember_users(   k, j, lib, file, uses) {
  for (k = 1; k <= lib_total; k++) {
    lib = lib_at[k]
    for (j = 1; j <= candidate_total; j++) {
      file = candidate_at[j]
      uses = ((lib, file) in sourced) && ((lib, file) in reads)
      if (!uses) continue
      user[lib, file] = 1
      user_named[lib, list_name_of(lib, file)] = 1
    }
  }
}
function first_lib_without_definitions(   k) {
  for (k = 1; k <= lib_total; k++) if (defined_count[lib_at[k]] == 0) return lib_at[k]
  return ""
}
function remember_user_name(path) {
  if (path in is_lib) return
  if (path in user_name_seen) return
  user_name_seen[path] = 1
  user_name_total++
  user_name_at[user_name_total] = path
}
function check_list(lib,   k, name, listed, unlisted) {
  for (k = 1; k <= item_count[lib]; k++) {
    name = item_name[lib, k]
    if (name in listed) { report(lib, item_line[lib, k], "2 回目の項"); continue }
    listed[name] = 1
    if (!((lib, name) in user_named)) report(lib, item_line[lib, k], "使っていない項")
  }
  for (k = 1; k <= candidate_total; k++) {
    name = list_name_of(lib, candidate_at[k])
    unlisted = ((lib, candidate_at[k]) in user) && !(name in listed)
    if (unlisted) report(lib, list_heading_line[lib], "一覧に無い使う側 " name)
  }
}
function check_outside_list_lines(lib,   k, j, path, text) {
  for (k = 1; k <= outside_list_count[lib]; k++) {
    text = outside_list_text[lib, k]
    for (j = 1; j <= user_name_total; j++) {
      path = user_name_at[j]
      if (has_word(text, stem_of(base_name_of(path)), 0)) report(lib, outside_list_line[lib, k], "一覧の外の使う側の名前 " list_name_of(lib, path))
    }
  }
}
function remember_table_line(line,   bar, lib, field, field_total, j) {
  bar = index(line, "|")
  lib = substr(line, 1, bar - 1)
  lib_total++
  lib_at[lib_total] = lib
  is_lib[lib] = 1
  field_total = split(substr(line, bar + 1), field, " ")
  for (j = 1; j <= field_total; j++) scans[lib, field[j]] = 1
}
BEGIN {
  table_total = split(ENVIRON["CHECKED_LIBS"], table_line, "\n")
  for (k = 1; k <= table_total; k++) remember_table_line(table_line[k])
}
FNR == 1 {
  file = FILENAME
  file_dir = dir_of(file)
  reading_lib = (file in is_lib) && !(file in read_as_lib)
  if (reading_lib) read_as_lib[file] = 1
  if (!reading_lib) { candidate_total++; candidate_at[candidate_total] = file }
}
reading_lib { read_lib_line(file, $0); next }
{ read_candidate_line(file, file_dir, $0) }
END {
  without_definitions = first_lib_without_definitions()
  if (without_definitions != "") { print without_definitions; exit ENVIRON["NO_DEFINITIONS_STATUS"] }
  remember_users()
  for (k = 1; k <= lib_total; k++) {
    lib = lib_at[k]
    for (j = 1; j <= item_count[lib]; j++) remember_user_name(item_path_of(lib, item_name[lib, j]))
    for (j = 1; j <= candidate_total; j++) if ((lib, candidate_at[j]) in user) remember_user_name(candidate_at[j])
  }
  for (k = 1; k <= lib_total; k++) {
    lib = lib_at[k]
    if (lib in list_heading_line) check_list(lib)
    else report(lib, 1, "見出し `# 使う側` が無い")
    check_outside_list_lines(lib)
  }
}
'

found="$(
  export CHECKED_LIBS="$checked_libs" NO_DEFINITIONS_STATUS="$no_definitions_status" LC_ALL=C
  with_root_as_cwd "$root" awk "$scan_awk" "${read_paths[@]}"
)"
scan_status=$?
if [ "$scan_status" -eq "$no_definitions_status" ]; then
  exit_unavailable "照らす lib の $found から、行頭で定義する名前を 1 つも読めません"
fi
[ "$scan_status" -eq 0 ] || exit_unavailable "lib と使う側の候補を読む走査に失敗しました(awk)"

[ -n "$found" ] || exit 0

sorted="$(printf '%s\n' "$found" | LC_ALL=C sort -t : -k 1,1 -k 2,2n)" || exit_unavailable "違反の行の並べ替え(sort)に失敗しました"
printf '%s\n' "$heading" "$sorted"
exit 1
