#!/usr/bin/env bash
#
# 下の表 `checked_libs` に並べた lib の「使う側」の一覧(lib の冒頭の `# 使う側` の見出しに続く項)を、その lib の名前を
# 読むファイルと照らす検査。使う側の名前と数は一覧にだけ書き、一覧の外の行(Why など)へ書き戻さない。
#
# 使い方: bash harness/githooks/lib/lib-users.sh [<根>]   (<根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に違反の行を並べ替えて出し、exit 1。<lib> は根からのパス(`harness/githooks/lib/…`)。
# 違反の行は次の形。
#   <lib>:<行>: 一覧に無い使う側 <名前>
#     行は見出しの行。<名前> は下の規則 A で使う側に数えたのに、一覧の項に無いファイル
#   <lib>:<行>: 使っていない項
#     行は、規則 A で使う側に数えないファイルの項の行
#   <lib>:<行>: 2 回目の項
#     行は、同じ名前の項が 2 回目に出た行
#   <lib>:<行>: 一覧の外の使う側の名前 <名前>
#     行は、下の規則 B に当たる行。<名前> は語幹で当たっても `.sh` 付きで出す
#   <lib>:1: 見出し `# 使う側` が無い
#     見出しが無い lib は、規則 A の報告をこの 1 行にまとめる
# 検査できないときは、理由を `lib-users: <理由>` で標準エラーへ出して exit 2。理由は
# 根を 2 つ以上受け取った / 表 `checked_libs` が空 / `<根>/harness/githooks/lib` がディレクトリでない / 表の lib が無い /
# 表の lib から行頭で定義する名前を 1 つも読めない / 走査(awk・sort)に失敗した、のどれか。
#
# 照らすもの
# - lib の名前: lib の行のうち、行頭で `<名前>=`(変数)か `<名前>()`(関数)と定義する名前
# - 見出し: lib の行のうち、`# 使う側` だけの行か `# 使う側(` で始まる行の最初の 1 つ(`# 使う側との約束` は見出しでない)
# - 一覧: 見出しの次の行から続く、項(`# - <名前>.sh: ` で始まる行)と、その続きの行(`#` の後に空白 3 つで始まる行)。
#   それ以外の行で一覧を終える
# - 規則 A(使う側): lib と同じディレクトリの `*.sh`(lib 自身を除く)のうち、`#` で始まらない行に lib の名前を 1 つでも
#   書いたファイル。名前の前後に識別子の字(英数字と `_`)が続く綴り(`<名前>_x`・`x<名前>`)は、その名前と読まない
# - 規則 B(一覧の外の名前): lib の行のうち、一覧の項と続きの行を除く行(見出しの行と、コードの行を含む)に、使う側の
#   名前(`.sh` 付き)か語幹(`.sh` を除いたもの)を書いた行。名前の前後にファイル名の字(英数字と `_` と `-`)が続く綴りは
#   当たらない。使う側の名前は、表のすべての lib の、規則 A で使う側に数えたファイルと一覧の項の和(別の lib の使う側の
#   名前も当たる)
#
# 漏れの倒れる向き
# - 表 `checked_libs` は許可リストで、表に無い lib の一覧は照らさない(見逃しへ倒れる。表を空にすると検査できない)
# - 規則 A は綴りで当て、読み込み方(source の行)も、その名前が lib のものかも見ないので、落とす側へ倒れる
#
# 落とす側へ倒した代償と、避け方
# - コードの行の後ろのコメント(`echo x # $<名前>`)か、字下げした `#` の行にだけ lib の名前を書いたファイルを使う側に数える
#   → コメントから名前を外すか、字下げの無い `#` の行へ移す
# - lib の名前と同じ名前の自前の変数・関数(`local <名前>=…`)を持つファイルを使う側に数える → 自前の名前を変える
#
# 見ない形
# - 表に無い lib(`# 使う側` の見出しを持っていても照らさない)
# - lib と同じディレクトリの外(下のディレクトリ・上のディレクトリ)のファイルと、`.sh` 以外のファイル
# - lib が字下げして定義する名前(関数の中の変数)と、`#` で始まる行(字下げの無いもの)にだけ書いた lib の名前
# - 2 つ目の見出しの下の項(一覧と読まず、規則 B の行として読む)
# - 一覧の項の中身(何を呼ぶか・倒れ方)。項を持つかだけを照らす
# - 使う側を名前以外で言い換えた一覧の外の行(「連結して渡す検査」のような役割の言い換え)
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'lib-users: %s\n' "$1" >&2
  exit 2
}

# 照らす lib。1 行 1 つで、`harness/githooks/lib` からのファイル名。
checked_libs="$(cat <<'checked_libs'
rust-lexical.sh
rust-tokens.sh
test-file-path.sh
checked_libs
)"

# 走査の awk が、行頭で定義する名前を 1 つも読めない lib を見つけたときの終了コード(標準出力はその lib のパス)。
nameless_lib_status=3

[ "$#" -le 1 ] || exit_unavailable "根は 1 つだけ渡してください(受け取った数: $#)"
root="${1:-.}"
lib_dir_from_root=harness/githooks/lib
lib_dir="$root/$lib_dir_from_root"

[ -n "$checked_libs" ] || exit_unavailable "照らす lib の表 checked_libs が空です"
[ -d "$lib_dir" ] || exit_unavailable "$lib_dir がディレクトリではありません"

lib_paths=()
while IFS= read -r lib; do
  [ -f "$lib_dir/$lib" ] || exit_unavailable "照らす lib の $lib_dir/$lib がありません"
  lib_paths+=("$lib_dir/$lib")
done <<<"$checked_libs"

heading="lib の使う側の一覧が、lib の名前を読むファイルと食い違っています(使う側の名前は $lib_dir_from_root の lib の冒頭の「# 使う側」の一覧にだけ書きます。照らし方は harness/githooks/lib/lib-users.sh の冒頭)"

# 引数の前に並べた表の lib を lib として読み(表にあるファイル名を初めて読むとき)、続く同じディレクトリの `*.sh`(表の lib も
# もう一度)を使う側の候補として読んで、違反の行を `<lib>:<行>: <文>` で 1 件 1 行に出す awk。表は環境変数 `CHECKED_LIBS`、
# 違反の行の <lib> の前に付けるディレクトリは `REPORT_DIR` で受け取る。名前を 1 つも読めない lib があれば、違反の行の代わりに
# そのパスを出して `NAMELESS_LIB_STATUS` の終了コードで終える。
scan_awk='
function is_ident_char(c) { return c ~ /[A-Za-z0-9_]/ }
function is_file_name_char(c) { return c ~ /[A-Za-z0-9_-]/ }
function base_name_of(path) {
  sub(/.*\//, "", path)
  return path
}
function stem_of(name) {
  sub(/\.sh$/, "", name)
  return name
}
function has_word(line, word, ident_only,   offset, at, start, before, after, bounded) {
  offset = 0
  while ((at = index(substr(line, offset + 1), word)) > 0) {
    start = offset + at
    before = ""
    if (start > 1) before = substr(line, start - 1, 1)
    after = substr(line, start + length(word), 1)
    if (ident_only) bounded = !is_ident_char(before) && !is_ident_char(after)
    else bounded = !is_file_name_char(before) && !is_file_name_char(after)
    if (bounded) return 1
    offset = start
  }
  return 0
}
function report(lib, ln, message) { print report_dir "/" lib ":" ln ": " message }
function is_heading(line) { return line == "# 使う側" || index(line, "# 使う側(") == 1 }
function item_name_of(line,   rest) {
  if (line !~ /^# - [^ :]+\.sh: /) return ""
  rest = substr(line, 5)
  return substr(rest, 1, index(rest, ": ") - 1)
}
function read_list_line(lib, line,   name) {
  name = item_name_of(line)
  if (name != "") {
    item_count[lib]++
    item_name[lib, item_count[lib]] = name
    item_line[lib, item_count[lib]] = FNR
    return 1
  }
  return item_count[lib] > 0 && index(line, "#   ") == 1
}
function read_lib_line(lib, line,   name) {
  if (match(line, /^[A-Za-z_][A-Za-z0-9_]*(=|\(\))/)) {
    name = substr(line, 1, RLENGTH)
    sub(/(=|\(\))$/, "", name)
    name_count[lib]++
    lib_name[lib, name_count[lib]] = name
  }
  if (in_list[lib] && read_list_line(lib, line)) return
  in_list[lib] = 0
  if (!(lib in heading_line) && is_heading(line)) {
    heading_line[lib] = FNR
    in_list[lib] = 1
  }
  other_count[lib]++
  other_text[lib, other_count[lib]] = line
  other_line[lib, other_count[lib]] = FNR
}
function read_candidate_line(file, line,   k, lib, j, already_known) {
  if (index(line, "#") == 1) return
  for (k = 1; k <= lib_total; k++) {
    lib = lib_at[k]
    already_known = lib == file || ((lib, file) in user)
    if (already_known) continue
    for (j = 1; j <= name_count[lib]; j++) {
      if (!has_word(line, lib_name[lib, j], 1)) continue
      user[lib, file] = 1
      break
    }
  }
}
function first_nameless_lib(   k) {
  for (k = 1; k <= lib_total; k++) if (name_count[lib_at[k]] == 0) return lib_at[k]
  return ""
}
function remember_user_name(name) {
  if (name in user_name_seen) return
  user_name_seen[name] = 1
  user_name_total++
  user_name_at[user_name_total] = name
}
function check_items(lib,   k, name, listed, unlisted) {
  for (k = 1; k <= item_count[lib]; k++) {
    name = item_name[lib, k]
    if (name in listed) { report(lib, item_line[lib, k], "2 回目の項"); continue }
    listed[name] = 1
    if (!((lib, name) in user)) report(lib, item_line[lib, k], "使っていない項")
  }
  for (k = 1; k <= candidate_total; k++) {
    name = candidate_at[k]
    unlisted = ((lib, name) in user) && !(name in listed)
    if (unlisted) report(lib, heading_line[lib], "一覧に無い使う側 " name)
  }
}
function check_other_lines(lib,   k, j, name, text, written) {
  for (k = 1; k <= other_count[lib]; k++) {
    text = other_text[lib, k]
    for (j = 1; j <= user_name_total; j++) {
      name = user_name_at[j]
      written = has_word(text, name, 0) || has_word(text, stem_of(name), 0)
      if (written) report(lib, other_line[lib, k], "一覧の外の使う側の名前 " name)
    }
  }
}
BEGIN {
  lib_total = split(ENVIRON["CHECKED_LIBS"], lib_at, "\n")
  for (k = 1; k <= lib_total; k++) is_lib[lib_at[k]] = 1
  report_dir = ENVIRON["REPORT_DIR"]
}
FNR == 1 {
  file = base_name_of(FILENAME)
  reading_lib = (file in is_lib) && !(file in read_as_lib)
  if (reading_lib) read_as_lib[file] = 1
  if (!reading_lib) { candidate_total++; candidate_at[candidate_total] = file }
}
reading_lib { read_lib_line(file, $0); next }
{ read_candidate_line(file, $0) }
END {
  nameless = first_nameless_lib()
  if (nameless != "") { print report_dir "/" nameless; exit ENVIRON["NAMELESS_LIB_STATUS"] }
  for (k = 1; k <= lib_total; k++) {
    lib = lib_at[k]
    for (j = 1; j <= item_count[lib]; j++) remember_user_name(item_name[lib, j])
    for (j = 1; j <= candidate_total; j++) if ((lib, candidate_at[j]) in user) remember_user_name(candidate_at[j])
  }
  for (k = 1; k <= lib_total; k++) {
    lib = lib_at[k]
    if (lib in heading_line) check_items(lib)
    else report(lib, 1, "見出し `# 使う側` が無い")
    check_other_lines(lib)
  }
}
'

found="$(CHECKED_LIBS="$checked_libs" REPORT_DIR="$lib_dir_from_root" NAMELESS_LIB_STATUS="$nameless_lib_status" LC_ALL=C \
  awk "$scan_awk" "${lib_paths[@]}" "$lib_dir"/*.sh)"
scan_status=$?
if [ "$scan_status" -eq "$nameless_lib_status" ]; then
  exit_unavailable "照らす lib の $found から、行頭で定義する名前を 1 つも読めません"
fi
[ "$scan_status" -eq 0 ] || exit_unavailable "lib と使う側の候補を読む走査に失敗しました(awk)"

[ -n "$found" ] || exit 0

sorted="$(printf '%s\n' "$found" | LC_ALL=C sort -t : -k 1,1 -k 2,2n)" || exit_unavailable "違反の行の並べ替え(sort)に失敗しました"
printf '%s\n' "$heading" "$sorted"
exit 1
