#!/usr/bin/env bash
#
# driver の公開 API の検査(`driver-public-api.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`。cargo は走らせない)、検査を走らせる。どのケースも `place_tree`
# が置く基準の木(今の driver の公開面と、そこに出る名前を結ぶ use を 1 つにまとめた `crates/infrastructure/src/driver.rs`、
# 空の `driver/control.rs`、`translation.rs`、空の `crates/infrastructure/tests/`)に手を入れて組む。多くのケースは
# `driver/r1.rs` に形を 1 つ置き(`place_case`)、違反の行は `r1` の行と名前で書く。見出し「出さない」の下のケース(P130・P152・P183・P191・P194・P195 を
# 除く)と E1・R412 は `driver/control.rs` の 1 行目に対照を置き(`place_control`)、その 1 行(`control_line`)だけが報告されるかで
# 照らす。P130・P152 は対照を置かず、`driver/r2.rs` の最後の行の `std::fs::File` の 1 行だけが報告されるかで照らす。P183・P191・P194・P195 は
# control.rs に対照を置かず、`driver/r2.rs` に置いた対照の行と最後の行の `std::fs::File` だけが報告されるかで照らす。P35・P36・
# P38〜P41 は対照に加えて、`driver/r1.rs` の 2 行目に置いた対照(`-> std::fs::File`)の行も、P42 は 1 行目に置いた同じ対照の行も
# 報告されるかで照らす。
# P43〜P46・P48〜P56 は対照に加えて、`driver/r1.rs` の最後の行に置いた同じ対照(`pub fn g() -> std::fs::File { loop {} }`)の
# 行も(P55 はフィールドの型の行も)報告されるかで照らす。P49〜P52 のコメントは inline の mod の項目の並びの終わりに来る形で
# 置き、P49 は `mod m {` の次の行に置いて、その次の行の `}` で閉じ、P50〜P52 は `mod m { <コメント> }` の 1 行に置く。P54 の
# コメントは、inline の mod の本体の内側の属性の前(`mod m { <コメント> #![allow(dead_code)] }`)に置く。
# P58〜P66・P70・P75・P80〜P129・P131〜P151・P153〜P156・P158〜P182・P184〜P190・P192・P193・P196〜P202 も対照に加えて、`driver/r1.rs` の最後の行に置いた同じ対照(`pub fn g() -> std::fs::File { loop {} }`)の行も
# 報告されるかで照らす。P69 は対照に加えて、項目の並びの終わりに出す既存の 読めない形(項目でない字句 ) の `r1`・`r2` の行も
# 報告されるかで照らす。
# P172 は対照と最後の行に加えて、`driver/r1.rs` の impl の行の 読めない形(項目の並びの外の impl) も、P174 は対照と最後の行に加えて、
# `driver/r1.rs` の名前の無い fn の行の 読めない形(項目でない字句 fn) も報告されるかで照らす。
# P157 は対照に加えて、`driver/r1.rs` の 1 行目の項目の見出しの中の名前(fn・g・u8)の行も報告されるかで照らす。
# P72・P73 も対照に加えて、`driver/r1.rs` の最後の行の項目の `std::fs::File` の行も報告されるかで照らす。
# P74 は対照に加えて、`driver/r1.rs` の 1 行目の項目の pub なフィールドの `std::fs::ReadDir` の行も報告されるかで照らす。
# P148・P154 は 2 つの対照に加えて、`driver/r1.rs` の impl の行の 読めない形(項目の並びの外の impl) も、P153 は 2 つの対照に加えて、
# 可視性の直後の外側の doc コメントの行の 読めない形(項目でない字句 ) も報告されるかで照らす。
# `driver/r2.rs` は、2 つ目のファイルが要るケース(前のファイルで読んだ状態を次のファイルへ持ち越さないかを照らすものなど)が
# 使い(`driver/r1.rs` と同じ 2 行を置くものは `place_unclosed_pair`)、違反の行は `r1` と `r2` の行と名前で書く。
# 1 ケースの判定の綴りと、それをどう照らすかは `cases-allowlist.sh` の `decision_of`。期待の違反の行は、このファイルに直に書く。
# 走らせ方は、ケースの `run_case` / `run_unavailable_case` の後ろに渡すコマンド(多くは根を引数に渡す `run_with_root`)。
# 許可表を変えるケース(P3・P11・P24・P28・U9・U10・U12・U17・U19・U20・D259)は、`script_copy_of` で置いた検査の写しを呼ぶ。U4〜U6・U13・U14・U21 は
# `run_without_neighbor_case` で呼ぶ(除くのはそれぞれ `test-file-path.sh`・`io-places.sh`・`rust-lexical.sh`・`rust-tokens.sh`・
# `root-directory.sh`・`listed-place.sh`)。
# E1 は根をカレントにして引数なしで呼び(`run_in_root`)、E2 は対照を置いた木を名前が改行で終わる `$work/tree<改行>` へ移し、
# 改行の無い同じ名前の `$work/tree` に基準の木を置き直して、`$work/tree<改行>` を渡す。U1 は根を 2 つ、U2 は空の根、U3 は無い根を渡し、U8 は
# 失敗する awk を PATH の先頭に置いて呼ぶ。U3b は U3 と同じ根を渡し、標準エラーが根に移れないことの 1 行だけかを照らす。
# U15 は対照を置いた木(`place_control`)で、失敗する sort を PATH の先頭に置いて呼ぶ。
# R376・R418〜R421・R450・R454・R483・P130 は、find の一覧を `sort -z` で並べ替える偽の find を PATH の先頭に置いて呼び(`cases-fixtures.sh` の `sorted_find_path_prefix_of`)、r1 を r2 より先に読ませる。
# R506・R589・R827・R862・R863・R898・P152・P183・P191・P194・P195 も同じ偽の find を PATH の先頭に置いて呼ぶ。
# U16 は対照を置いた木で、隣の `io-places.sh` の `io_places` を空にした写しを呼ぶ。U17 は `exposable_spellings` を空にした写しを
# 呼ぶ。P37 は対照を置いた木で、隣の `io-places.sh` の `io_places` の中身を、パイプの容量を超えるまで繰り返した
# (`cases-allowlist.sh` の `script_copy_with_neighbor_table_past_capacity_of`)写しを呼び、U18 は同じ写しを一時ファイルを書けなくして
# (`cases-fixtures.sh` の `run_with_unwritable_temp_files`)呼ぶ。U18 は、一時ファイルを書けなくした bash で、繰り返した後の `io_places` の中身の
# here-string が落ちることを先に確かめ(`io_places` はヒアドキュメントだが、一時ファイルを書けない bash でヒアドキュメントと
# here-string が落ちる大きさの境目は同じ)、成り立たなければ飛ばしたことを `skip` の行で出す。
# U19 は `exposable_spellings` に 20000 字の名前の行 2 つと `fmt::Result prelude` を足した写しを呼び、U20 は同じ写しを一時ファイルを
# 書けなくして呼ぶ。U20 は、一時ファイルを書けなくした bash で、足した後の `exposable_spellings` の中身の here-string が通り、
# それを 2 つ並べた here-string が落ちることを先に確かめ、成り立たなければ飛ばしたことを `skip` の行で出す。
# D104・D105・D107・D108・D109・D234・D236・D238・D242・D243・D244・D250〜D253・D261・R139・R142・R145・R147・R151・R152・R421・P156 は、検査と検査が起こすプロセスに CPU 時間の上限を掛けて呼ぶ(`run_with_root_within_cpu_seconds`)。
# D240・D245〜D249・D260・D262〜D274・D278 は、mawk を awk の名前で PATH の先頭に置いたうえで、同じ上限を掛けて呼ぶ(`run_with_mawk_within_cpu_seconds`)。
# D233 は、検査と検査が起こすプロセスに仮想メモリの上限を掛けて呼ぶ(`run_with_root_within_virtual_memory_kib`)。`ulimit -v` で
# 上限を掛けられなければ飛ばしたことを `skip` の行で出す。
# D254 は、mawk を awk の名前で PATH の先頭に置き、検査と検査が起こすプロセスに CPU 時間の上限と仮想メモリの上限を掛けて呼ぶ
# (`run_within_virtual_memory_kib` で `run_with_mawk_within_cpu_seconds` を呼ぶ)。PATH に mawk が無いときと、`ulimit -v` で上限を
# 掛けられないときは、飛ばしたことを `skip` の行で出す。
# D255 も D254 と同じに呼び、同じときに飛ばす。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。見出し「見ない形」の下のケースは検査が見ない形で、期待は `miss`。見出し「許可表の照合」の下の
# C1 は、`exposable_spellings` の行を 1 つずつ外した検査の写しを、このリポジトリの根で走らせて照らす。
# ケースに置く ASCII 以外の字は `printf` の 8 進のエスケープで書く。
#
# D135・D136・D224〜D227・D232 は inline の mod・trait・impl・extern のブロックを入れ子にした中身(`nested_blocks_of`)を、D235・D237 は fn の戻り値の型と use の木を
# 続けた中身を、D239〜D241・D260 は fn の本体の中でブロック・fn・クロージャの本体・inline の mod を入れ子にした中身(`nested_blocks_of`)を、
# D245〜D249・R783〜R786 は型・式・パターンの括弧と型の引数の <…> と初期化式のブロックを 10 万段に入れ子にした中身(`repeated_lines_of`)を、
# D254 は use の木の波括弧を深さ 5 万に入れ子にした中身を、D255 は use の接頭辞に段(`a::`)を 5 万個続けた中身(どちらも `repeated_lines_of`)を、
# D262 は fn の本体の中の属性(`#[a`)を 10 万段に入れ子にした中身を、D263 は属性の `=` の後ろに `+ 1` を 10 万個続けた中身を、D264 は fn の本体の中で
# ラベルの綴りが `fn` の loop を 2 万段に入れ子にした中身を、D265 は属性の `unsafe(` を 10 万段に入れ子にした中身を、D266 は fn の本体の中で被演算子の後ろに
# 外側の属性を 10 万個並べた中身を、D267 は match の腕にガードの if を持つ腕を 2 万個並べた中身を、D268 は fn の本体の中で if を 10 万個続けた
# 中身を、D269 は let のパターンのタプル構造体のパターンを 5 万段に入れ子にした中身を、D270 は let の型の型の引数を 5 万段に入れ子にした
# 中身を、D271 は let の型の頭に外側の属性を 10 万個並べた中身を、D272 は構造体のパターン・構造体の式・型の付いた閉包を持つ let の文を
# 1 万個並べた中身を、D273 は型の付いた引数の閉包を 5 万段に入れ子にした中身を、D274 は型の配列の長さの式の被演算子の位置に外側の
# 属性を 2 万 5 千個並べた中身を 2 つ、D278 は pub な fn の型引数の並びの名前の位置と引数の頭に外側の属性を 2 万 5 千個ずつ並べた中身を(どれも
# `repeated_lines_of`)置き、
# mawk を awk の名前で PATH の先頭に置いて呼ぶ。
# PATH に mawk が無ければ飛ばしたことを `skip` の行で出す。
#
# 使い方: bash harness/githooks/lib/driver-public-api-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"
script="$here/driver-public-api.sh"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

tree="$work/tree"

# 検査が違反を報告するときの見出し。
heading='^infrastructure の driver の公開 API に出せない形があります'

# 基準の木の infrastructure の crate のディレクトリ。
infrastructure="$tree/crates/infrastructure"

# 多くのケースが形を置くファイルの、根からのパス。
r1='crates/infrastructure/src/driver/r1.rs'

# 2 つのファイルに同じ形を置くケース(`place_unclosed_pair`)が、2 つ目の形を置くファイルの、根からのパス。
r2='crates/infrastructure/src/driver/r2.rs'

# `place_control` が置く対照を報告する行。
control_line='crates/infrastructure/src/driver/control.rs:1: std::fs::ReadDir'

# 検査の `exposable_spellings` の中身(1 行 1 件)。検査のスクリプトが無ければ空。
exposable_rows="$(heredoc_of "$script" exposable_spellings 2>/dev/null)"

# 前のケースの木を消し、基準の木を置く。
place_tree() {
  rm -rf "$tree" || return 1
  mkdir -p "$infrastructure/src/driver" "$infrastructure/tests" || return 1
  printf 'pub mod driver;\npub mod translation;\n' >"$infrastructure/src/lib.rs"
  cat >"$infrastructure/src/driver.rs" <<'RS'
use std::error::Error;
use std::fmt;
use std::io;
use std::path::{Path, PathBuf};

pub mod control;

pub fn config_text_of(root: &Path) -> Result<Option<String>, ConfigFileError> {
    loop {}
}

#[derive(Debug)]
pub enum ConfigFileError {
    FileUnreadable { kind: io::ErrorKind, message: String },
}

impl fmt::Display for ConfigFileError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        Ok(())
    }
}

impl Error for ConfigFileError {}

pub fn typescript_paths_of(root: &Path) -> Result<Vec<PathBuf>, CodebaseError> {
    loop {}
}

#[derive(Debug)]
pub enum CodebaseError {
    DirectoryUnreadable { directory: PathBuf, kind: io::ErrorKind, message: String },
}

impl fmt::Display for CodebaseError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        Ok(())
    }
}

impl Error for CodebaseError {}

pub fn run_detached(task: impl FnOnce() + Send + 'static) -> Result<(), ThreadError> {
    loop {}
}

#[derive(Debug)]
pub enum ThreadError {
    NotSpawned { kind: io::ErrorKind, message: String },
}

impl fmt::Display for ThreadError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        Ok(())
    }
}

impl Error for ThreadError {}
RS
  : >"$infrastructure/src/driver/control.rs"
  printf 'pub fn translated(text: &str) -> usize {\n    text.len()\n}\n' >"$infrastructure/src/translation.rs"
}

# `driver/control.rs` の 1 行目に、`std::fs::ReadDir` を返す pub な fn を置く(報告は `control_line`)。
place_control() {
  printf 'pub fn control() -> std::fs::ReadDir { loop {} }\n' >"$infrastructure/src/driver/control.rs"
}

# `driver/r1.rs` を置き、driver.rs の末尾に `pub mod r1;` を足す。中身は標準入力から読んだもの。
place_case() {
  place_file_under "$infrastructure/src/driver" r1.rs || return 1
  printf 'pub mod r1;\n' >>"$infrastructure/src/driver.rs"
}

# ブロックを入れ子にした中身(開く行の並び $2 を $1 回、$3 が空でなければその行の並び、`}` を開いた行の数だけ)を出す。
#
# $1 開く行の並びを繰り返す回数
# $2 開く行の並び。1 行ごとにブロックを 1 段開く
# $3 最も内側に置く行の並び(改行で区切って何行でもよい)。空なら何も置かない
nested_blocks_of() {
  local newlines="${2//[!$'\n']/}"
  repeated_lines_of "$1" "$2" || return 1
  if [ -n "$3" ]; then
    printf '%s\n' "$3" || return 1
  fi
  repeated_lines_of "$(($1 * (${#newlines} + 1)))" '}'
}

# `driver/r1.rs` と `driver/r2.rs` に、1 行目が `std::fs::ReadDir` を返す pub な fn、2 行目が開いたままの字句で終わる
# pub な const の同じ 2 行を置き、driver.rs の末尾に `pub mod r1;` と `pub mod r2;` を足す。
#
# $1 2 行目の `pub const S: String = ` の後ろに置く、開いたままの字句
place_unclosed_pair() {
  local file
  for file in r1.rs r2.rs; do
    printf 'pub fn a() -> std::fs::ReadDir { loop {} }\npub const S: String = %s\n' "$1" |
      place_file_under "$infrastructure/src/driver" "$file" || return 1
  done
  printf 'pub mod r1;\npub mod r2;\n' >>"$infrastructure/src/driver.rs"
}

# 検査の写しを置き、その `exposable_spellings` を、今の中身に行を 1 つ足したものにして、写しのパスを出す。
#
# $1 写しを置くディレクトリ
# $2 足す行
script_copy_with_row_of() {
  script_copy_of "$1" exposable_spellings "$exposable_rows"$'\n'"$2"
}

# 1 行 1 件の行のうち、$2 で終わる行があるか。
#
# $1 行
# $2 行の終わりの綴り
has_line_ending_with() {
  local line
  while IFS= read -r line; do
    [[ "$line" == *"$2" ]] && return 0
  done <<<"$1"
  return 1
}

# `exposable_spellings` の行を 1 つずつ外した検査の写しをこのリポジトリの根で走らせ、外した行の綴り(行から最後の語を除いたもの)
# で終わる違反の行(`: <綴り>`)が 1 行も出なかった綴りを `,` でつないで出す。どの綴りも出れば `なし`。
# `exposable_spellings` を読めなければ `読めない`、行を外す前の写しが標準出力か標準エラーへ 1 バイトでも(改行・NUL だけでも)
# 出すか、終了コードが 0 でなければ `外す前から出る`(1 バイトかで見る理由は `cases-allowlist.sh` の `decision_of`)、
# 行を外した写しの終了コードが 0 でも 1 でもなければ `外した写しが検査できない`、`exposable_spellings` の行をループへ渡せなければ
# (行を回す here-string を一時ファイルに書けないときなど)`行をループへ渡せない`。
unused_exposable_spellings_of() {
  local copy output status=0 reported_before_removal=no row spelling rest unused='' removed_copy_status removed_copy_checked
  local read_row=no
  if [ -z "$exposable_rows" ]; then
    echo 読めない
    return 0
  fi
  copy="$(script_copy_of "$work/c1-whole")" || return 1
  bash "$copy" "$repo_root" >"$work/c1-whole-output" 2>&1 || status=$?
  { [ "$status" -ne 0 ] || [ -s "$work/c1-whole-output" ]; } && reported_before_removal=yes
  if [ "$reported_before_removal" = yes ]; then
    echo 外す前から出る
    return 0
  fi
  while IFS= read -r row; do
    read_row=yes
    [ -n "$row" ] || continue
    spelling="${row% *}"
    rest="$(printf '%s\n' "$exposable_rows" | grep -vxF -- "$row")"
    copy="$(script_copy_of "$work/c1-without" exposable_spellings "$rest")" || return 1
    removed_copy_status=0
    output="$(bash "$copy" "$repo_root" 2>/dev/null)" || removed_copy_status=$?
    removed_copy_checked=no
    { [ "$removed_copy_status" -eq 0 ] || [ "$removed_copy_status" -eq 1 ]; } && removed_copy_checked=yes
    if [ "$removed_copy_checked" = no ]; then
      echo 外した写しが検査できない
      return 0
    fi
    has_line_ending_with "$output" ": $spelling" || unused="$unused$spelling"$'\n'
  done <<<"$exposable_rows"
  if [ "$read_row" = no ]; then
    echo 行をループへ渡せない
    return 0
  fi
  if [ -z "$unused" ]; then
    echo なし
    return 0
  fi
  printf '%s' "$unused" | paste -sd ',' -
}

# 根を渡し、mawk を awk の名前で PATH の先頭に置き(`$work/mawk-as-awk-bin`)、検査と検査が起こすプロセスのそれぞれに CPU 時間の
# 上限を掛けて走らせる。終了コードは `run_with_root_within_cpu_seconds` と同じ。
#
# $1 CPU 時間の上限(秒)
# $2 workspace の根
run_with_mawk_within_cpu_seconds() (
  PATH="$work/mawk-as-awk-bin:$PATH"
  run_with_root_within_cpu_seconds "$1" "$2"
)

# 根を渡し、検査と検査が起こすプロセスのそれぞれに仮想メモリの上限を掛けて走らせる。上限を超えて確保しようとした awk は
# 止まり、検査は unavailable(exit 2)になる。上限を掛けられなければ exit 3(判定表には終了コードだけが出る)。
#
# $1 仮想メモリの上限(KiB)
# $2 workspace の根
run_with_root_within_virtual_memory_kib() (
  run_within_virtual_memory_kib "$1" bash "$script" "$2"
)

# `driver/r1.rs` の行 $1 から $2 までのそれぞれに出す「許可表と違うパスへ結んだ名前 Path」の行を、1 行 1 件で出す。
#
# $1 最初の行
# $2 最後の行
rebound_path_lines_of() {
  local line
  for ((line = $1; line <= $2; line++)); do
    printf '%s\n' "$r1:$line: 許可表と違うパスへ結んだ名前 Path"
  done
}

entries_script="$(script_copy_with_row_of "$work/entries-script" 'Entries driver')" || exit 1
display_script="$(script_copy_with_row_of "$work/display-script" 'dyn fmt::Display std::fmt')" || exit 1

past_capacity_places_script="$(script_copy_with_neighbor_table_past_capacity_of "$work/past-capacity-places" io-places.sh io_places)" ||
  exit 1
past_capacity_places="$(heredoc_of "$work/past-capacity-places/io-places.sh" io_places)"

# 出さない

place_tree && place_control || exit 1
run_case deny "$control_line" 'P1 今の公開面(基準の木の driver.rs)は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn list(p: &Path) -> io::Result<ReadDir> { loop {} }' || exit 1
run_case deny "$control_line" 'P2 private な fn の -> io::Result<ReadDir> は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
use std::path::PathBuf;
pub struct Entries(Vec<PathBuf>);
impl Iterator for Entries {
    type Item = PathBuf;
    fn next(&mut self) -> Option<PathBuf> {
        self.0.pop()
    }
}
RS
run_case deny "$control_line" \
  'P3 driver で定義して許可表に足した型(写しに Entries driver)と、その impl Iterator(type Item = PathBuf)は出さない' \
  bash "$entries_script" "$tree"

place_tree && place_control || exit 1
printf '#[cfg(test)]\nmod tests;\n' | place_case || exit 1
place_file_under "$infrastructure/src/driver" r1/tests.rs <<<'pub fn helper() -> File { loop {} }' || exit 1
run_case deny "$control_line" 'P4 #[cfg(test)] mod tests; が取り込む driver/r1/tests.rs の pub fn helper() -> File は出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub fn x() -> File { loop {} }\n' >>"$infrastructure/src/translation.rs"
printf 'pub fn x() -> File { loop {} }\n' >"$infrastructure/tests/x.rs"
run_case deny "$control_line" 'P5 translation.rs と crates/infrastructure/tests/x.rs の pub fn x() -> File は出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
pub fn opened(p: &Path) -> Option<String> {
    let f: File = loop {};
    None
}
RS
run_case deny "$control_line" 'P6 fn の本体の中の型名(let f: File = …)は出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'pub struct Holder { file: File }' || exit 1
run_case deny "$control_line" 'P7 pub な struct(driver の名前でないもの)の pub でないフィールドの File は出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'use std::fs::File as Handle;\nfn opened() -> Handle { loop {} }\n' | place_case || exit 1
run_case deny "$control_line" \
  'P8 最初の段でない名前への別名(use std::fs::File as Handle;)を pub な項目で使わなければ出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn paths() -> impl Iterator<Item = PathBuf> { std::iter::empty() }' || exit 1
run_case deny "$control_line" \
  'P9 private な fn の -> impl Iterator<Item = PathBuf>(項目の並びの中の impl の字句)は、読めない形にしない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'pub fn label() -> String { let s = "{ impl X for Y {} }"; s.to_string() }' || exit 1
run_case deny "$control_line" 'P10 文字列の中の "{ impl X for Y {} }" は、読めない形にしない' run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub fn pair() -> [PathBuf; 2] { loop {} }\npub struct Entries(pub [PathBuf; 0x10]);\n' | place_case || exit 1
run_case deny "$control_line" \
  'P11 配列の長さの数([PathBuf; 2] と、写しに Entries driver を足した pub struct Entries(pub [PathBuf; 0x10]))は名前として出さない' \
  bash "$entries_script" "$tree"

place_tree && place_control || exit 1
printf '#[cfg(test)]\npub mod tests {\n    pub mod list;\n}\n' | place_case || exit 1
place_file_under "$infrastructure/src/driver" r1/tests/list.rs <<<'pub fn entries_of(p: &Path) -> std::io::Result<std::fs::ReadDir> { loop {} }' || exit 1
run_case deny "$control_line" \
  'P12 #[cfg(test)] pub mod tests { pub mod list; } は出さず、それが取り込む driver/r1/tests/list.rs も照らさない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'use ::std::path::Path;\nuse std::io::Read as _;\npub fn f(p: &Path) {}\n' | place_case || exit 1
run_case deny "$control_line" \
  'P13 先頭の :: を外して結ぶものと照らし(use ::std::path::Path;)、as _ は何も結ばない(use std::io::Read as _;)ので出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "use std::path::Path;\npub fn f<'a>(p: &'a Path) -> &'a Path { p }\n" | place_case || exit 1
run_case deny "$control_line" "P14 ライフタイムだけの宣言(pub fn f<'a>(p: &'a Path) -> &'a Path)は型引数として出さない" \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
use std::path::PathBuf;
impl Opened for CodebaseError {
    type Path = PathBuf;
}
RS
run_case deny "$control_line" \
  'P16 impl の中の関連型の名前(impl Opened for CodebaseError の type Path)は、許可表の名前を定義した項目として出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'mod inner { impl CodebaseError {} }' || exit 1
run_case deny "$control_line" \
  'P17 inline の mod の中の impl(mod inner { impl CodebaseError {} })は項目の並びの中の impl として読み、読めない形にしない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'async fn a() {}' || exit 1
run_case deny "$control_line" 'P18 private な async fn a() {} は impl Future を出さない' run_with_root "$tree"

place_tree && place_control || exit 1
printf 'async fn a() {}\npub fn b() {}\n' | place_case || exit 1
run_case deny "$control_line" \
  'P19 private な async fn a() {} の async を次の項目(pub fn b() {})へ持ち越さず、impl Future を出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'pub use std::io::Write as _;' || exit 1
run_case deny "$control_line" 'P20 pub use std::io::Write as _; は何も結ばないので出さない' run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub\tfn\tf() -> Path { loop {} }\r\nfn\tg()\t{}\r\n' | place_case || exit 1
run_case deny "$control_line" \
  'P21 タブと CR を空白と読み、タブで区切って CRLF で終えた行(pub<TAB>fn<TAB>f() -> Path { loop {} }<CR>)を読めない形にしない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<"fn a() -> u8 { let _ = '{'; let _ = '\\''; 0 }" || exit 1
run_case deny "$control_line" "P22 文字のリテラル '{' と '\\'' をそれぞれ 1 字句に読み、読めない形にしない" run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'pub struct Holder { pub value: Result<String, PathBuf>, file: std::fs::File }' || exit 1
run_case deny "$control_line" \
  'P23 pub なフィールドの型の <…> を閉じたところで終え(Result<String, PathBuf>)、pub でない次のフィールドの std::fs::File は出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
use std::fmt;
pub fn shown(value: &(dyn fmt::Display + 'static)) {}
RS
run_case deny "$control_line" \
  "P24 dyn で始まる許可表の綴り(写しに dyn fmt::Display std::fmt)は、後ろの + 'static ごと出さない(&(dyn fmt::Display + 'static))" \
  bash "$display_script" "$tree"

place_tree && place_control || exit 1
place_case <<<'fn f() -> ret! {} { loop {} }' || exit 1
run_case deny "$control_line" \
  'P25 private な fn の戻り値の型の位置のマクロ(fn f() -> ret! {} { loop {} })の {} を本体と読まず、何も出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub fn f() -> ! { loop {} }\nfn g() -> u8 { 0 }\n' | place_case || exit 1
run_case deny "$control_line" \
  'P26 never 型の戻り値(pub fn f() -> ! { loop {} })の後ろの { … } は本体と読み、次の行の private な fn も照らさない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'impl ::std::marker::Unpin for CodebaseError {}' || exit 1
run_case deny "$control_line" \
  'P27 :: で始まる trait のパスの impl(impl ::std::marker::Unpin for CodebaseError {})は、trait のパスを名前として照らさず何も出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'pub fn f() -> impl ::m::T { loop {} }' || exit 1
copied_script="$(script_copy_with_row_of "$work/leading-colons-script" 'impl ::m::T driver')" || exit 1
run_case deny "$control_line" \
  'P28 :: で始まる許可表の綴り(写しに impl ::m::T driver)の impl(pub fn f() -> impl ::m::T)は、impl の綴りも後ろのパスも出さない' \
  bash "$copied_script" "$tree"

place_tree && place_control || exit 1
place_case <<<'fn f<const>() {}' || exit 1
run_case deny "$control_line" \
  'P29 pub でない fn の名前の無い const 引数(fn f<const>() {})は照らさず、読めない形(名前の無い const 引数)を出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn f<fn>() {}' || exit 1
run_case deny "$control_line" \
  'P30 pub でない fn の名前の位置がキーワードの型引数(fn f<fn>() {})は照らさず、fn も 読めない形(名前の無い型引数)も出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'fn f<1>() {}' || exit 1
run_case deny "$control_line" \
  'P31 pub でない fn の名前の位置が数の型引数(fn f<1>() {})は照らさず、読めない形(名前の無い型引数)を出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'pub fn f<>() {}' || exit 1
run_case deny "$control_line" \
  'P32 空の型引数の並び(pub fn f<>() {})は、並びを閉じる > を名前の位置と読まず、読めない形(名前の無い型引数)を出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<"pub fn f<'a,>() {}" || exit 1
run_case deny "$control_line" \
  "P33 末尾に , の付いたライフタイムの型引数の並び(pub fn f<'a,>() {})は、, の後ろを空の引数と読まず、読めない形(名前の無い型引数)を出さない" \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'#![allow(dead_code)]' || exit 1
run_case deny "$control_line" \
  'P34 内側の属性(#![allow(dead_code)])だけのファイルは、読めない形(項目でない字句 )を出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m { #![allow(dead_code)] #![allow(unused)] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P35 内側の属性を 2 つ並べただけの inline の mod(mod m { #![allow(dead_code)] #![allow(unused)] })は、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'impl CodebaseError { #![allow(dead_code)] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P36 内側の属性だけを持つ impl の本体(impl CodebaseError { #![allow(dead_code)] })は、読めない形(項目でない字句 )を出さず、impl の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
run_case deny "$control_line" \
  'P37 隣の io-places.sh の io_places の中身をパイプの容量を超えるまで繰り返しても、照らす場所を読めて、対照の 1 行だけを出す' \
  bash "$past_capacity_places_script" "$tree"

place_tree && place_control || exit 1
printf 'unsafe extern "C" { fn f(); }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P38 extern のブロック(unsafe extern "C" { fn f(); })は項目の並びと読み、読めない形(項目でない字句 {)を出さず、ブロックの外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'unsafe extern "C" { fn f() -> std::fs::File; }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P39 extern のブロックの中の pub でない fn(unsafe extern "C" { fn f() -> std::fs::File; })は照らさず、ブロックの外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'unsafe extern { fn f(); }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P40 ABI の無い extern のブロック(unsafe extern { fn f(); })も項目の並びと読み、読めない形(項目でない字句 extern・項目でない字句 {)を出さず、ブロックの外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[link(name = "c")] unsafe extern "C" { #![allow(dead_code)] }\npub fn g() -> std::fs::File { loop {} }\n' |
  place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P41 外側の属性を付けた、内側の属性だけを持つ extern のブロック(#[link(name = "c")] unsafe extern "C" { #![allow(dead_code)] })は、読めない形(項目でない字句 {・項目でない字句 )を出さず、ブロックの外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub fn g() -> std::fs::File { loop {} }\nunsafe extern "C" { fn f(); }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:1: std::fs::File" \
  'P42 項目の後ろの行の extern のブロック(pub fn g() -> std::fs::File { loop {} }<改行>unsafe extern "C" { fn f(); })も項目の並びと読み、読めない形(項目でない字句 {)を出さず、前の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '/// d\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P43 項目の前の doc コメント(/// d<改行>pub fn g() -> std::fs::File { loop {} })は、読めない形(項目でない字句 )を出さず、後ろの項目の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {\n/// d\nfn f() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P44 inline の mod の本体の項目の前の doc コメント(mod m {<改行>/// d<改行>fn f() {}<改行>})は、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {\n#[a]\n/// d\n#[b]\nfn f() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:7: std::fs::File" \
  'P45 外側の属性の間の doc コメント(mod m {<改行>#[a]<改行>/// d<改行>#[b]<改行>fn f() {}<改行>})は、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'unsafe extern "C" {\n/// d\nfn f();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P46 extern のブロックの項目の前の doc コメント(unsafe extern "C" {<改行>/// d<改行>fn f();<改行>})は、読めない形(項目でない字句 )を出さず、ブロックの外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '//! d\n#![allow(dead_code)]\n' | place_case || exit 1
run_case deny "$control_line" \
  'P47 内側の doc コメントの後ろの内側の属性だけのファイル(//! d<改行>#![allow(dead_code)])は、外側の doc コメントと読まず、読めない形(項目でない字句 )を出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m { //! d\n#![allow(dead_code)] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:3: std::fs::File" \
  'P48 内側の doc コメントの後ろの内側の属性だけを持つ inline の mod(mod m { //! d<改行>#![allow(dead_code)] })は、外側の doc コメントと読まず、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {\n//// d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P49 / を 4 つ並べた普通のコメント(//// d)で終わる inline の mod の本体は、doc コメントと読まず、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m { /**/ }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P50 空のブロックコメント(/**/)で終わる inline の mod の本体は、doc コメントと読まず、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m { /*** d */ }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P51 * を 3 つ並べて始まるブロックコメント(/*** d */)で終わる inline の mod の本体は、doc コメントと読まず、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m { /* /** d */ */ }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P52 ブロックコメントの中の /** を持つコメント(/* /** d */ */)で終わる inline の mod の本体は、doc コメントと読まず、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {}\nfn f() {}\n/// d\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'mod n { /// e\nfn h() {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P53 前のファイルの doc コメントの位置を次のファイルへ持ち越さず、項目の前の doc コメント(r1 の /// d と r2 の /// e)のどちらにも 読めない形(項目でない字句 )を出さず、r1 の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m { /*! d */ #![allow(dead_code)] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P54 内側のブロックの doc コメントの後ろの内側の属性だけを持つ inline の mod(mod m { /*! d */ #![allow(dead_code)] })は、外側の doc コメントと読まず、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub struct S {\n/// d\npub a: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:3: u8"$'\n'"$r1:5: std::fs::File" \
  'P55 struct のフィールドの前の doc コメント(pub struct S {<改行>/// d<改行>pub a: u8,<改行>})は、項目の並びの終わりと読まず、読めない形(項目でない字句 )を出さず、後ろのフィールドの u8 と次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub fn f() { m! {\n/// d\n} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P56 fn の本体のマクロの括弧の中の doc コメント(pub fn f() { m! {<改行>/// d<改行>} })は、項目の並びの終わりと読まず、読めない形(項目でない字句 )を出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {\n//! d\nfn f() {}\n}\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'use a;\nfn b() {}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$control_line" \
  'P57 前のファイルの内側の doc コメントの位置を次のファイルへ持ち越さず、inline の mod の本体の先頭の内側の doc コメント(r1 の mod m {<改行>//! d<改行>fn f() {}<改行>})にも、r2 の項目の後ろの項目(use a;<改行>fn b() {})にも 読めない形(項目でない字句 )を出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '//! m\n/// d\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:3: std::fs::File" \
  'P58 並びの先頭の内側の doc コメントの後ろの doc コメント(//! m<改行>/// d)は、内側の doc コメントを並びの先頭から並ぶものと読み、読めない形(項目でない字句 )を出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '/*! b */ /** a */ pub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:1: std::fs::File" \
  'P59 同じ行の並びの先頭の内側のブロックの doc コメントの後ろのブロックの doc コメント(/*! b */ /** a */)は、内側の doc コメントを並びの先頭から並ぶものと読み、読めない形(項目でない字句 )を出さず、同じ行の後ろの -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#![allow(dead_code)]\n//! d\n#![allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P60 並びの先頭から内側の属性と内側の doc コメントだけが並ぶ形(#![allow(dead_code)]<改行>//! d<改行>#![allow(unused)])は、読めない形(項目でない字句 )を出さず、項目の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {\n//! d\nfn f() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P61 inline の mod の本体の先頭の内側の doc コメント(mod m {<改行>//! d<改行>fn f() {}<改行>})は、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'unsafe extern "C" {\n#![allow(dead_code)]\nfn f();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P62 extern のブロックの本体の先頭の内側の属性(unsafe extern "C" {<改行>#![allow(dead_code)]<改行>fn f();<改行>})は、読めない形(項目でない字句 )を出さず、ブロックの外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\n//! d\n#![allow(dead_code)]\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P63 fn の本体の先頭の内側の doc コメントと内側の属性(fn f() {<改行>//! d<改行>#![allow(dead_code)]<改行>})は、項目の並びと読まず、読めない形(項目でない字句 )を出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#![allow(dead_code)]\n#[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:3: std::fs::File" \
  'P64 並びの先頭の内側の属性の後ろの外側の属性(#![allow(dead_code)]<改行>#[allow(unused)])は、読めない形(項目でない字句 )を出さず、項目の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {}\nconst S: &str = r"\n//! d\n";\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P65 項目の後ろの raw 文字列の中の行(fn f() {}<改行>const S: &str = r"<改行>//! d<改行>";)は、内側の doc コメントと読まず、読めない形(項目でない字句 )を出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {\n//! d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P66 内側の doc コメントだけを持つ inline の mod の本体(mod m {<改行>//! d<改行>})は、読めない形(項目でない字句 )を出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '//! d\n' | place_case || exit 1
run_case deny "$control_line" \
  'P67 内側の doc コメントだけのファイル(//! d)は、読めない形(項目でない字句 )を出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '/*! d */\n' | place_case || exit 1
run_case deny "$control_line" \
  'P68 内側のブロックの doc コメントだけのファイル(/*! d */)は、読めない形(項目でない字句 )を出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {\n/// a\n//! b\n}\nuse y;\nmod p {\n//! e\nuse z;\n}\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'mod n {\n//! c\nuse x;\n}\nmod q {\n/// f\n//! g\n}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$control_line"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r2:7: 読めない形(項目でない字句 )" \
  'P69 前のファイルの、doc コメントの後ろの内側の doc コメントの印を、どちらの順に読んでも次のファイルへ持ち越さず、inline の mod の本体の終わりの doc コメントと内側の doc コメント(r1 の mod m {<改行>/// a<改行>//! b<改行>} と r2 の mod q {<改行>/// f<改行>//! g<改行>})の、doc コメントの後ろの内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出し、inline の mod の本体の先頭の内側の doc コメント(r1 の mod p {<改行>//! e<改行>use z;<改行>} と r2 の mod n {<改行>//! c<改行>use x;<改行>})には出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {}\n/* /*! d */ */\n/* x\n/*! e */ */\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P70 項目の後ろのブロックコメントの中の内側のブロックの doc コメントの開き(fn f() {}<改行>/* /*! d */ */<改行>/* x<改行>/*! e */ */)は、同じ行の入れ子も続きの行の入れ子も内側の doc コメントと読まず、読めない形(項目でない字句 )を出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn b() {}\nmod m {\n//! d\nuse c;\n}\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'use a;\nmod n {\n//! e\nuse x;\nuse y;\n}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$control_line" \
  'P71 前のファイルの内側の doc コメントの位置を、どちらの順に読んでも次のファイルへ持ち越さず、inline の mod の本体の先頭の内側の doc コメントと同じ字句の位置に来る相手のファイルの項目(r1 の fn b() {}<改行>mod m {<改行>//! d<改行>use c;<改行>} の mod と、r2 の use a;<改行>mod n {<改行>//! e<改行>use x;<改行>use y;<改行>} の use y)に 読めない形(項目でない字句 )を出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[allow(unused)]\n/// d\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:3: std::fs::File" \
  'P72 外側の属性と可視性のあいだの doc コメント(#[allow(unused)]<改行>/// d<改行>pub fn g() -> std::fs::File { loop {} })は、項目の doc コメントと読み、読めない形(項目でない字句 )を出さず、項目の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '/// d\npub unsafe fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P73 可視性の前の doc コメントの後ろに修飾子が続く形(/// d<改行>pub unsafe fn g() -> std::fs::File { loop {} })は、項目の doc コメントと読み、読めない形(項目でない字句 )を出さず、項目の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<<'pub struct S(std::fs::File, pub std::fs::ReadDir);' || exit 1
run_case deny "$control_line"$'\n'"$r1:1: std::fs::ReadDir" \
  'P74 pub なタプル struct(driver の名前でないもの。pub struct S(std::fs::File, pub std::fs::ReadDir);)の pub でないフィールドの std::fs::File は出さず、pub なフィールドの std::fs::ReadDir は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'trait Tr { fn f() -> std::fs::File; }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P75 pub でない trait の中の fn(trait Tr { fn f() -> std::fs::File; })は照らさず、trait の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub fn f() -> crate!() {}\npub fn h() -> Self!() {}\npub fn i() -> let!() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P80 型の位置の、1 段のキーワードのパスの後ろの !()(pub fn f() -> crate!() {}<改行>pub fn h() -> Self!() {}<改行>pub fn i() -> let!() {})は、型の位置のマクロと読まず、キーワードを名前として照らさないので何も出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\n#![allow(unused)]\n//! d\n#![allow(dead_code)]\nlet _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:7: std::fs::File" \
  'P81 fn の本体の先頭から内側の属性と内側の doc コメントだけが並ぶ区間(fn f() {<改行>#![allow(unused)]<改行>//! d<改行>#![allow(dead_code)]<改行>let _x = 1;<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\n//! a\n/// b\nlet _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P82 fn の本体の先頭の内側の doc コメントの後ろの外側の doc コメント(fn f() {<改行>//! a<改行>/// b<改行>let _x = 1;<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nlet _x = 1;\n{\n#![allow(unused)]\n}\nloop {\n//! d\nbreak;\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:11: std::fs::File" \
  'P83 文の位置のブロックと loop の本体の先頭の内側の属性・内側の doc コメント(fn f() {<改行>let _x = 1;<改行>{<改行>#![allow(unused)]<改行>}<改行>loop {<改行>//! d<改行>break;<改行>}<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nfn g() {\n#![allow(unused)]\n}\nmod m {\n//! d\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:9: std::fs::File" \
  'P84 fn の本体の中の fn の本体と inline の mod の本体の先頭の内側の属性・内側の doc コメント(fn f() {<改行>fn g() {<改行>#![allow(unused)]<改行>}<改行>mod m {<改行>//! d<改行>}<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'impl CodebaseError {\nfn f() {\n#![allow(unused)]\n//! d\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:7: std::fs::File" \
  'P85 impl の本体の fn の本体の先頭の内側の属性・内側の doc コメント(impl CodebaseError {<改行>fn f() {<改行>#![allow(unused)]<改行>//! d<改行>}<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nlet _x = 1;\nm!(a,\n//! d\n#![allow(unused)]\nb);\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:8: std::fs::File" \
  'P86 マクロの呼び出しの括弧の中の内側の doc コメント・内側の属性(fn f() {<改行>let _x = 1;<改行>m!(a,<改行>//! d<改行>#![allow(unused)]<改行>b);<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nlet _x = 1;\nmacro_rules! m {\n() => {\nlet _y = 2;\n//! d\n#![allow(unused)]\n};\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:11: std::fs::File" \
  'P87 fn の本体の中の macro_rules の本体の中の内側の doc コメント・内側の属性(fn f() {<改行>let _x = 1;<改行>macro_rules! m {<改行>() => {<改行>let _y = 2;<改行>//! d<改行>#![allow(unused)]<改行>};<改行>}<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f<\n/// d\nT>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P88 型引数の並びの名前の位置の外側の doc コメント(fn f<<改行>/// d<改行>T>() {})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f<T: Into<u8>,\n/// d\nU>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P89 入れ子の <…> の後ろの型引数の名前の位置の外側の doc コメント(fn f<T: Into<u8>,<改行>/// d<改行>U>() {})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "fn f()\nwhere\nfor<\n/// d\n'a> &'a u8: Copy,\n{}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:7: std::fs::File" \
  "P90 where 句の for<…> の中の外側の doc コメント(fn f()<改行>where<改行>for<<改行>/// d<改行>'a> &'a u8: Copy,<改行>{})は出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub struct S {\n/// d\npub a: String,\n}\npub enum E {\n/// d\nV,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:9: std::fs::File" \
  'P91 構造体のフィールドの頭と enum のバリアントの頭の外側の doc コメント(pub struct S {<改行>/// d<改行>pub a: String,<改行>}<改行>pub enum E {<改行>/// d<改行>V,<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nlet _x = 1;\n/// d\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P92 fn の本体の文の前の外側の doc コメント(fn f() {<改行>let _x = 1;<改行>/// d<改行>let _y = 2;<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub struct S {\npub a: String,\n/// d\npub b: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P93 pub なフィールドの , の後ろの外側の doc コメント(pub struct S {<改行>pub a: String,<改行>/// d<改行>pub b: String,<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {\nfn f() {}\n/// d\nfn h() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P94 inline の mod の本体の 2 つ目の項目の前の外側の doc コメント(mod m {<改行>fn f() {}<改行>/// d<改行>fn h() {}<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub struct S(\n/// d\npub String);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P95 タプル struct のフィールドの頭の、可視性の前の外側の doc コメント(pub struct S(<改行>/// d<改行>pub String);)は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f<\n#[allow(unused)]\nT>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P96 型引数の並びの名前の位置の外側の属性(fn f<<改行>#[allow(unused)]<改行>T>() {})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub struct S(\n#[allow(unused)]\npub String);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P97 タプル struct のフィールドの頭の、可視性の前の外側の属性(pub struct S(<改行>#[allow(unused)]<改行>pub String);)は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'const F: fn(u8) = |#[allow(unused)] x| { let _ = x; };\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P98 const の = より後ろのクロージャの引数の外側の属性(const F: fn(u8) = |#[allow(unused)] x| { let _ = x; };)は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'mod m {\nconst F: fn(u8) = |#[allow(unused)] x| { let _ = x; };\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P99 inline の mod の本体の const の = より後ろのクロージャの引数の外側の属性(mod m {<改行>const F: fn(u8) = |#[allow(unused)] x| { let _ = x; };<改行>})は出さず、mod の外の次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'const F: fn(u8, u8) = |x, #[allow(unused)] y| { let _ = (x, y); };\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: std::fs::File" \
  'P100 const の = より後ろのクロージャの 2 つ目の引数の外側の属性(const F: fn(u8, u8) = |x, #[allow(unused)] y| { let _ = (x, y); };)は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'struct S;\nstruct T(u8);\nconst X: u8 = 0;\nstatic Y: u8 = 0;\ntype A = String;\nuse std::fs;\nextern crate core;\ntrait Tr { fn h(); }\nunsafe extern "C" { fn e(); static Z: u8; }\nfn f() { let _x = 0; }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:11: std::fs::File" \
  'P101 項目の終わりとして読む ;(struct S;<改行>struct T(u8);<改行>const X: u8 = 0;<改行>static Y: u8 = 0;<改行>type A = String;<改行>use std::fs;<改行>extern crate core;<改行>trait Tr { fn h(); }<改行>unsafe extern "C" { fn e(); static Z: u8; })と、fn の本体の文の ;(fn f() { let _x = 0; })は、読めない形(項目でない字句 ;)を出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "fn r#fn() {}\nconst _: u8 = 0;\nstatic mut X: u8 = 0;\nextern crate self as s;\nuse {};\nuse ::{};\nuse crate::x;\nstruct union;\nfn default() {}\nunion U { a: u8 }\nimpl<'a> Send for &'a String {}\nimpl !Send for String {}\nimpl (String,) {}\nimpl [String] {}\nimpl &String {}\nimpl &&String {}\nimpl *const String {}\nimpl ::core::marker::Send for String {}\nimpl String {}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:20: std::fs::File" \
  "P102 名前の位置の識別子(r#fn・_・mut の後ろの名前・extern crate の self・struct の union・fn の default)・use の木の始まりの { と ::・impl の型の始まりの字句(<・!・(・[・&・&&・*・::・識別子)を持つ項目(fn r#fn() {}<改行>const _: u8 = 0;<改行>static mut X: u8 = 0;<改行>extern crate self as s;<改行>use {};<改行>use ::{};<改行>use crate::x;<改行>struct union;<改行>fn default() {}<改行>union U { a: u8 }<改行>impl<'a> Send for &'a String {}<改行>impl !Send for String {}<改行>impl (String,) {}<改行>impl [String] {}<改行>impl &String {}<改行>impl &&String {}<改行>impl *const String {}<改行>impl ::core::marker::Send for String {}<改行>impl String {})は、名前の無い項目と読まず、読めない形を出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn a() {}\nfn b<T>() {}\nstruct S1;\nstruct S2(u8);\nstruct S3 {}\nstruct S4<T>(T);\nstruct S5 where u8: Copy {}\nunion U1 { a: u8 }\nunion U2<T: Copy> { a: T }\nunion U3 where u8: Copy { a: u8 }\nenum E1 {}\nenum E2<T> { A(T) }\nenum E3 where u8: Copy {}\ntrait T1 {}\ntrait T2<T> {}\ntrait T3: Sized {}\ntrait T4 where Self: Sized {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:18: std::fs::File" \
  'P103 名前の後ろの字句が名前の後ろの一覧(fn の <・(、struct の <・{・(・;・where、union と enum の <・{・where、trait の <・:・{・where)に当たる fn・struct・union・enum・trait(fn a() {}<改行>fn b<T>() {}<改行>struct S1;<改行>struct S2(u8);<改行>struct S3 {}<改行>struct S4<T>(T);<改行>struct S5 where u8: Copy {}<改行>union U1 { a: u8 }<改行>union U2<T: Copy> { a: T }<改行>union U3 where u8: Copy { a: u8 }<改行>enum E1 {}<改行>enum E2<T> { A(T) }<改行>enum E3 where u8: Copy {}<改行>trait T1 {}<改行>trait T2<T> {}<改行>trait T3: Sized {}<改行>trait T4 where Self: Sized {})は、名前の後ろに余分な字句のある項目と読まず、読めない形を出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "type A1 = String;\ntype A2<'a> = &'a String;\ntype A3 where String: Send = String;\ntrait T1 { type B; }\ntrait T2 { type C: Send; }\nmod m1 {}\nmod m2;\nconst X1: Option<String> = None;\nstatic Y1: Option<String> = None;\nstatic mut Y2: Option<String> = None;\nextern crate core;\nextern crate alloc as a;\nuse std::fs;\nuse std as s;\nuse ::std::io;\nuse std::{fmt as f};\nuse ::{};\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:18: std::fs::File" \
  "P104 名前の後ろの字句が名前の後ろの一覧(type の <・=・;・:・where、mod の {・;、const と static の :、extern crate の as・;、use の名前の位置の :: の次の字句の後ろの ::・as)に当たる type(trait の中の type を含む)・mod・const・static・extern crate・use(type A1 = String;<改行>type A2<'a> = &'a String;<改行>type A3 where String: Send = String;<改行>trait T1 { type B; }<改行>trait T2 { type C: Send; }<改行>mod m1 {}<改行>mod m2;<改行>const X1: Option<String> = None;<改行>static Y1: Option<String> = None;<改行>static mut Y2: Option<String> = None;<改行>extern crate core;<改行>extern crate alloc as a;<改行>use std::fs;<改行>use std as s;<改行>use ::std::io;<改行>use std::{fmt as f};<改行>use ::{};)は、名前の後ろに余分な字句のある項目と読まず、読めない形を出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "impl &'static String {}\nimpl &mut String {}\nimpl &'static mut String {}\nimpl & &String {}\nimpl &&mut String {}\nimpl &&'static String {}\nimpl *mut String {}\nimpl &*const String {}\nimpl &[String] {}\nimpl &(String,) {}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:11: std::fs::File" \
  "P105 impl の後ろのポインタの前置き(& と && の後ろのライフタイムと mut、*const と *mut。続けて重ねたものを含む)を飛ばした後ろが型の始まりの字句の impl(impl &'static String {}<改行>impl &mut String {}<改行>impl &'static mut String {}<改行>impl & &String {}<改行>impl &&mut String {}<改行>impl &&'static String {}<改行>impl *mut String {}<改行>impl &*const String {}<改行>impl &[String] {}<改行>impl &(String,) {})は、名前の無い項目と読まず、読めない形を出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "fn a<T>() {}\nfn b<T>() -> u8 { 0 }\nfn c<T>() where T: Copy {}\ntrait T0 { fn d<T>(); }\nstruct S1<T>(T);\nstruct S2<T>(T) where T: Copy;\nstruct S3<T> { a: T }\nstruct S4<T> where T: Copy { a: T }\nstruct S5<const N: usize>;\nunion U1<T: Copy> { a: T }\nunion U2<T> where T: Copy { a: T }\nenum E1<T> { A(T) }\nenum E2<T> where T: Copy { A(T) }\ntrait T1<T> {}\ntrait T2<T>: Sized {}\ntrait T3<T> where T: Copy {}\ntype A1<'a> = &'a String;\ntrait T4 { type B<'a>; type C<'a>: Send; type D<'a> where Self: 'a; }\nextern crate core as c;\nextern crate alloc as _;\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:21: std::fs::File" \
  "P106 名前の後ろの <…> の後ろ・fn とタプルの struct の (…) の後ろ・extern crate の as の後ろの名前の後ろの字句が、それぞれの一覧(<…> の後ろは名前の後ろの一覧から < を除いたもの、fn の (…) の後ろは ->・{・;・where、タプルの struct の (…) の後ろは ;・where、as の後ろの名前の後ろは ;)に当たる項目(fn a<T>() {}<改行>fn b<T>() -> u8 { 0 }<改行>fn c<T>() where T: Copy {}<改行>trait T0 { fn d<T>(); }<改行>struct S1<T>(T);<改行>struct S2<T>(T) where T: Copy;<改行>struct S3<T> { a: T }<改行>struct S4<T> where T: Copy { a: T }<改行>struct S5<const N: usize>;<改行>union U1<T: Copy> { a: T }<改行>union U2<T> where T: Copy { a: T }<改行>enum E1<T> { A(T) }<改行>enum E2<T> where T: Copy { A(T) }<改行>trait T1<T> {}<改行>trait T2<T>: Sized {}<改行>trait T3<T> where T: Copy {}<改行>type A1<'a> = &'a String;<改行>trait T4 { type B<'a>; type C<'a>: Send; type D<'a> where Self: 'a; }<改行>extern crate core as c;<改行>extern crate alloc as _;)は、名前の後ろに余分な字句のある項目と読まず、読めない形を出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'impl<T> <T as Tr>::A {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:1: ::A"$'\n'"$r1:1: Tr"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: std::fs::File" \
  'P107 型引数の <…> の後ろの型が < で始まる impl(impl<T> <T as Tr>::A {})は、<…> の後ろの < を impl の型の始まりと読んで名前の無い項目と読まず、読めない形を出さず、impl の型引数 T と、型の Tr と ::A を照らし、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "fn a() where u8: Copy {}\nuse std as s;\nimpl *const String {}\nimpl *mut String {}\nimpl &'static mut String {}\nstatic mut X: u8 = 0;\nextern crate core;\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:8: std::fs::File" \
  "P108 名前の後ろ・(…) の後ろの一覧の語(where・as)と、impl の後ろのポインタの前置きの const・mut、static の後ろの mut、extern の後ろの crate を識別子の字句で書いた項目(fn a() where u8: Copy {}<改行>use std as s;<改行>impl *const String {}<改行>impl *mut String {}<改行>impl &'static mut String {}<改行>static mut X: u8 = 0;<改行>extern crate core;)は、名前の無い項目とも名前の後ろに余分な字句のある項目とも読まず、読めない形を出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f(\n#[allow(unused)]\nx: u8,\n#[allow(unused)]\ny: u8) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P109 fn の引数の並びの頭の外側の属性(fn f(<改行>#[allow(unused)]<改行>x: u8,<改行>#[allow(unused)]<改行>y: u8) {})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f(x: fn(\n#[allow(unused)]\nu8)) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P110 fn ポインタの型の引数の並びの頭の外側の属性(fn f(x: fn(<改行>#[allow(unused)]<改行>u8)) {})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'struct S(u8,\n/// d\n#[allow(unused)]\nu8);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P111 タプル struct の 2 つ目のフィールドの頭の外側の doc コメントと外側の属性(struct S(u8,<改行>/// d<改行>#[allow(unused)]<改行>u8);)は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'enum E {\nV(\n/// d\nu8,\n/// e\nu8),\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:8: std::fs::File" \
  'P112 enum のタプルのバリアントのフィールドの頭の外側の doc コメント(enum E {<改行>V(<改行>/// d<改行>u8,<改行>/// e<改行>u8),<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'struct S<T>(\n/// d\nT);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P113 型引数の <…> の後ろのタプル struct のフィールドの頭の外側の doc コメント(struct S<T>(<改行>/// d<改行>T);)は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'struct S {\n#[allow(unused)]\n/// d\na: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P114 構造体のフィールドの頭の、外側の属性の後ろの外側の doc コメント(struct S {<改行>#[allow(unused)]<改行>/// d<改行>a: u8,<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'enum E {\nV = [\n/// d\n1][0],\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P115 enum の判別値の = の後ろの配列の要素の頭の外側の doc コメント(enum E {<改行>V = [<改行>/// d<改行>1][0],<改行>})は、判別値の中の括弧を型と読まずに出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "impl<'a,\\n/// d\\n'b> Send for &'a &'b String {}\\nimpl<#[allow(unused)]\\n/// e\\n'c> Send for &'c String {}\\npub fn g() -> std::fs::File { loop {} }\\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:7: std::fs::File" \
  "P116 impl の型引数の並びの 2 つ目の引数の頭と、最初の引数の頭の外側の属性の後ろの外側の doc コメント(impl<'a,<改行>/// d<改行>'b> Send for &'a &'b String {}<改行>impl<#[allow(unused)]<改行>/// e<改行>'c> Send for &'c String {})と、名前の位置の属性の中の allow・unused は出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "impl<\\n#[allow(unused)]\\n'a> Send for &'a String {}\\npub fn g() -> std::fs::File { loop {} }\\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  "P117 impl の型引数の並びの最初の引数の頭の外側の属性(impl<<改行>#[allow(unused)]<改行>'a> Send for &'a String {})と、名前の位置の属性の中の allow・unused は出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'const X: (u8, u8) = (1,\n/// d\n2);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P118 const の = の後ろのタプルの式の , の後ろの外側の doc コメント(const X: (u8, u8) = (1,<改行>/// d<改行>2);)は、const の = の後ろの括弧を型と読まずに出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "struct S<\\n/// a\\nT>(T);\\nenum E<\\n/// b\\nT> { V(T) }\\nunion U<\\n/// c\\nT: Copy> { a: T }\\ntrait Tr<\\n/// e\\nT> {}\\ntype A<\\n/// f\\n'a> = &'a String;\\ntrait G {\\ntype B<\\n/// g\\n'a>;\\nfn h<\\n/// i\\nU>();\\n}\\npub fn g() -> std::fs::File { loop {} }\\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:24: std::fs::File" \
  "P119 struct・enum・union・trait・type と、trait の本体の type・fn の型引数の並びの頭の外側の doc コメント(struct S<<改行>/// a<改行>T>(T); から trait G {<改行>type B<<改行>/// g<改行>'a>;<改行>fn h<<改行>/// i<改行>U>();<改行>} まで)は出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'struct S([u8; *&(\n/// d\n1, 2).0]);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P120 配列の型の ; の後ろの式の中のタプルの頭の外側の doc コメント(struct S([u8; *&(<改行>/// d<改行>1, 2).0]);)は、; の後ろの括弧を型と読まずに出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf "struct S {\\na: for<\\n/// d\\n'a> fn(&'a u8),\\n}\\npub fn g() -> std::fs::File { loop {} }\\n" | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  "P121 フィールドの型の for<…> の頭の外側の doc コメント(struct S {<改行>a: for<<改行>/// d<改行>'a> fn(&'a u8),<改行>})は出さず、次の行の -> std::fs::File は出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'const A: u8 = 1;\nconst X: bool = A < (\n/// d\n1, 2).0 && 3 > 2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P122 const の = の後ろの比較の < と > のあいだのタプルの式の頭の外側の doc コメント(const A: u8 = 1;<改行>const X: bool = A < (<改行>/// d<改行>1, 2).0 && 3 > 2;)は、比較の < を型の引数の並びと読まずに出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'struct S {\na: u8 = 1,\n/// d\nb: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P123 既定の値を持つフィールドの次のフィールドの頭の外側の doc コメント(struct S {<改行>a: u8 = 1,<改行>/// d<改行>b: u8,<改行>})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[repr(u8)]\nenum E {\nV = Q::<u8, u8>::f((1,\n/// d\n2)),\nW(u8,\n/// e\nu8),\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:10: std::fs::File" \
  'P124 型の引数に , を含む判別値の式の中のタプルの式の , の後ろと、その後ろのタプルのバリアントの頭の外側の doc コメント(#[repr(u8)]<改行>enum E {<改行>V = Q::<u8, u8>::f((1,<改行>/// d<改行>2)),<改行>W(u8,<改行>/// e<改行>u8),<改行>})は、<…> の中の , で判別値の式の区間を抜けずに出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f(x: <u8 as Tr>::A,\n#[allow(unused)]\ny: u8) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P125 限定パスの型の引数の後ろの、fn の引数の並びの頭の外側の属性(fn f(x: <u8 as Tr>::A,<改行>#[allow(unused)]<改行>y: u8) {})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'async fn f<\n/// d\nT>() {}\nconst fn h<\n/// e\nT>() {}\nunsafe extern "C" fn k<\n/// i\nT>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:10: std::fs::File" \
  'P126 修飾子の付いた fn の型引数の並びの頭の外側の doc コメント(async fn f<<改行>/// d<改行>T>() {}<改行>const fn h<<改行>/// e<改行>T>() {}<改行>unsafe extern "C" fn k<<改行>/// i<改行>T>() {})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f(S {\n/// d\n0: a, 1: b }: S) {}\nfn h(N { a,\n#[allow(unused)]\nref b }: N) {}\nfn k(G::<N> { 0: N {\n/// e\na, b } }: G<N>) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:10: std::fs::File" \
  'P127 fn の引数の構造体のパターンのフィールドの頭の外側の doc コメントと外側の属性(fn f(S {<改行>/// d<改行>0: a, 1: b }: S) {}<改行>fn h(N { a,<改行>#[allow(unused)]<改行>ref b }: N) {}<改行>fn k(G::<N> { 0: N {<改行>/// e<改行>a, b } }: G<N>) {})は出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[repr(u8)]\nenum E {\nA = h::<Option<u8>, u8>(0) + [\n/// d\n1][0],\nV = Q::<Option<u8>, u8>::f((1,\n/// e\n2)),\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:10: std::fs::File" \
  'P128 型の引数の <…> の中に <…> を入れた判別値の式の後ろの配列の式の頭と、その後ろの判別値の式の中のタプルの式の , の後ろの外側の doc コメント(#[repr(u8)]<改行>enum E {<改行>A = h::<Option<u8>, u8>(0) + [<改行>/// d<改行>1][0],<改行>V = Q::<Option<u8>, u8>::f((1,<改行>/// e<改行>2)),<改行>})は、中の <…> を読んでも外の <…> の中の , で判別値の式の区間を抜けずに出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'struct S(u8,\n#[allow(unused)]\n#[allow(unused)]\n/// d\nu8);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P129 タプル struct の 2 つ目のフィールドの頭の、2 つ続く外側の属性の後ろの外側の doc コメント(struct S(u8,<改行>#[allow(unused)]<改行>#[allow(unused)]<改行>/// d<改行>u8);)は、属性を続けて飛ばしてフィールドの頭と読んで出さず、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[allow(unused)]\nstruct A;\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'struct S(u8, u8,\n/// d\nu8);\npub fn g() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r2:4: std::fs::File" \
  'P130 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の属性(#[allow(unused)]<改行>struct A;)の位置を r2 へ持ち越さず、r2 のタプル struct の 3 つ目のフィールドの頭の外側の doc コメント(struct S(u8, u8,<改行>/// d<改行>u8);)は出さず、次の行の -> std::fs::File は出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'fn a1() -> (u8, u8) { (0, 0) }' 'fn a2() -> [u8; 3] { [0; 3] }' 'fn a3() -> ! { loop {} }' 'fn a4() -> impl Fn(u8) -> u8 + '\''static { |x| x }' 'fn a5() -> fn() -> u8 { || 0 }' 'fn a6() -> unsafe extern "C" fn() { loop {} }' 'fn a7() -> for<'\''a> fn(&'\''a u8) -> &'\''a u8 { |x| x }' 'fn a8() -> <u8 as std::ops::Add>::Output { 0 }' 'fn a9() -> &'\''static dyn std::fmt::Debug { &0 }' 'fn a10() -> *const u8 { std::ptr::null() }' 'fn a11() -> Box<dyn Fn() + Send + '\''static> { Box::new(|| ()) }' 'fn a12<'\''a>() -> &'\''a mut [u8] { loop {} }' 'fn a13() -> impl Sized + use<> { 0 }' 'fn a14() -> ::std::string::String { loop {} }' 'fn a15() -> impl for<'\''a> Fn(&'\''a u8) -> &'\''a u8 { |x| x }' 'fn a16() -> &'\''static (dyn std::any::Any + Send) { &0 }' 'fn a17() -> extern "C" fn(u8) -> u8 { loop {} }' 'fn a18() -> *mut u8 { loop {} }' 'fn a19() -> std::vec::Vec::<u8> { loop {} }' 'fn a20() -> impl Fn() -> fn() -> u8 { || || 0 }' 'fn a21() -> m!() { loop {} }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:22: std::fs::File" \
  'P131 fn の戻り値の型の、タプル・配列・never・impl Fn() -> u8 + ライフタイム・fn ポインタ・unsafe extern "C" fn・for<…> fn・限定パス・&'\''static dyn・*const・*mut・Box<dyn … + Send>・impl Sized + use<>・:: で始まるパス・impl for<…> Fn・(dyn … + Send)・extern "C" fn・ターボフィッシュ付きのパス・fn を返す impl Fn(fn a1() -> (u8, u8) { (0, 0) }<改行>fn a2() -> [u8; 3] { [0; 3] }<改行>fn a3() -> ! { loop {} }<改行>fn a4() -> impl Fn(u8) -> u8 + '\''static { |x| x }<改行>fn a5() -> fn() -> u8 { || 0 }<改行>fn a6() -> unsafe extern "C" fn() { loop {} }<改行>fn a7() -> for<'\''a> fn(&'\''a u8) -> &'\''a u8 { |x| x }<改行>fn a8() -> <u8 as std::ops::Add>::Output { 0 }<改行>fn a9() -> &'\''static dyn std::fmt::Debug { &0 }<改行>fn a10() -> *const u8 { std::ptr::null() }<改行>fn a11() -> Box<dyn Fn() + Send + '\''static> { Box::new(|| ()) }<改行>fn a12<'\''a>() -> &'\''a mut [u8] { loop {} }<改行>fn a13() -> impl Sized + use<> { 0 }<改行>fn a14() -> ::std::string::String { loop {} }<改行>fn a15() -> impl for<'\''a> Fn(&'\''a u8) -> &'\''a u8 { |x| x }<改行>fn a16() -> &'\''static (dyn std::any::Any + Send) { &0 }<改行>fn a17() -> extern "C" fn(u8) -> u8 { loop {} }<改行>fn a18() -> *mut u8 { loop {} }<改行>fn a19() -> std::vec::Vec::<u8> { loop {} }<改行>fn a20() -> impl Fn() -> fn() -> u8 { || || 0 }<改行>fn a21() -> m!() { loop {} })は、型の後ろの字句を余分な字句と読まずに出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'fn b1<T>() where T: Default, {}' 'fn b2<T: Copy + ?Sized>() where for<'\''a> &'\''a T: Copy {}' 'fn b3<'\''a, '\''b>() where '\''a: '\''b, '\''b: '\''a + '\''static {}' 'fn b4<T>() where [T; 3]: Copy, (T, T): Copy, T: Fn(u8) -> u8 + Send {}' 'fn b5<T: Iterator>() where T::Item: Copy, <T as Iterator>::Item: Clone {}' 'fn b6() where {}' 'fn b7<T>() where T: , {}' 'fn b8<T: ?Sized>() where T: '\''static + {}' 'fn b9() -> u8 where u8: Copy { 0 }' 'struct B10<T>(T) where T: Copy;' 'struct B11<T> where T: Copy { a: T }' 'struct B12 where u8: Copy;' 'union B13<T: Copy> where T: Copy { a: T }' 'enum B14<T> where T: Copy { A(T) }' 'trait B15 where Self: Sized {}' 'fn b16<T: (Clone)>() where T: (Copy) {}' 'fn b17<T>() where T: ?Sized {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:18: std::fs::File" \
  'P132 where 句の、末尾の ,・for<…> の述語・ライフタイムの述語・配列とタプルの型の述語・関連型のパスと限定パスの述語・空の where 句・空の境界・末尾の +・戻り値の型の後ろの where 句・タプル struct・struct・union・enum・trait の where 句(fn b1<T>() where T: Default, {}<改行>fn b2<T: Copy + ?Sized>() where for<'\''a> &'\''a T: Copy {}<改行>fn b3<'\''a, '\''b>() where '\''a: '\''b, '\''b: '\''a + '\''static {}<改行>fn b4<T>() where [T; 3]: Copy, (T, T): Copy, T: Fn(u8) -> u8 + Send {}<改行>fn b5<T: Iterator>() where T::Item: Copy, <T as Iterator>::Item: Clone {}<改行>fn b6() where {}<改行>fn b7<T>() where T: , {}<改行>fn b8<T: ?Sized>() where T: '\''static + {}<改行>fn b9() -> u8 where u8: Copy { 0 }<改行>struct B10<T>(T) where T: Copy;<改行>struct B11<T> where T: Copy { a: T }<改行>struct B12 where u8: Copy;<改行>union B13<T: Copy> where T: Copy { a: T }<改行>enum B14<T> where T: Copy { A(T) }<改行>trait B15 where Self: Sized {}<改行>fn b16<T: (Clone)>() where T: (Copy) {}<改行>fn b17<T>() where T: ?Sized {})は、出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'trait C1: Send + Sync + '\''static {}' 'trait C2<T>: Iterator<Item = T> where T: Copy {}' 'trait C3: {}' 'trait C4: for<'\''a> Fn(&'\''a u8) {}' 'trait C5: Send + {}' 'trait C6: std::fmt::Debug + Clone {}' 'trait C7 { type A: Send + '\''static where Self: Send; type B; const K: u8; const L: u8 = 1; }' 'type C8 = &'\''static [String];' 'type C9 = *const (String, [Vec<String>; 2]);' 'type C10 = Result<Vec<String>, String>;' 'type C11 = Option<&'\''static mut String>;' 'type C12 where String: Send = Vec<String>;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:13: std::fs::File" \
  'P133 trait の境界の +・<…> の後ろの境界・空の境界・for<…> の境界・末尾の +・パスの境界・trait の中の関連型の境界と where 句・型の無い関連 const・type の右辺の参照・ポインタ・タプル・配列・型の引数(trait C1: Send + Sync + '\''static {}<改行>trait C2<T>: Iterator<Item = T> where T: Copy {}<改行>trait C3: {}<改行>trait C4: for<'\''a> Fn(&'\''a u8) {}<改行>trait C5: Send + {}<改行>trait C6: std::fmt::Debug + Clone {}<改行>trait C7 { type A: Send + '\''static where Self: Send; type B; const K: u8; const L: u8 = 1; }<改行>type C8 = &'\''static [String];<改行>type C9 = *const (String, [Vec<String>; 2]);<改行>type C10 = Result<Vec<String>, String>;<改行>type C11 = Option<&'\''static mut String>;<改行>type C12 where String: Send = Vec<String>;)は、出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const D1: &[&str] = &["a", "b"];' 'const D2: u8 = 1 << 4;' 'const D3: bool = !true;' 'const D4: u8 = -1i8 as u8;' 'const D5: u8 = u8::MAX;' 'const D6: f64 = 1.0e-3;' 'const D7: f64 = 2.;' 'const D8: u8 = if true { 1 } else { 2 };' 'const D9: u8 = match 1 { 1 => 2, _ => 3 };' 'const D10: bool = 1 < 2 && 3 >= 2;' 'const D11: usize = core::mem::size_of::<u64>();' 'const D12: &dyn Fn() = &|| {};' 'const D13: fn(u8) -> u8 = |x| x + 1;' 'const D14: std::ops::RangeFull = ..;' 'const D15: u8 = unsafe { 1 };' 'const D16: u8 = const { 1 };' 'const D17: u8 = loop { break 1 };' 'const D18: u8 = '\''a: { break '\''a 1 };' 'static D19: u8 = 0;' 'const D20: () = { let x = 1u8; let _p = &raw const x; };' 'const D21: i32 = i32::MIN.wrapping_add(1);' 'const D22: u8 = (1, 2).0;' 'const D23: bool = matches!(1, 1);' 'const D24: bool = 1 != 2;' 'const D25: u8 = <u8>::MAX;' 'const D26: bool = if let Some(_) = Some(1) { true } else { false };' 'const D27: u8 = { 1 } + 1;' 'const D28: u8 = if let 1..=5 = 3 { 1 } else { 2 };' 'const D29: u8 = if true && let Some(x) = Some(1) { x } else { 0 };' 'const D30: u8 = match 1 { x @ 1..=5 => x, _ => 0 };' 'const D31: fn() -> u8 = <u8 as Default>::default as fn() -> u8;' 'const D32: S = S { a: 1 };' 'const D33: u8 = { while false {} 1 };' 'const D34: u8 = if unsafe { true } { 1 } else { 2 };' 'const D35: u8 = match const { 1 } { _ => 2 };' 'const D36: u8 = if loop { break true } { 1 } else { 2 };' 'static D37: u8 = 0;' 'const D38: *const u8 = &raw const D37;' 'struct S { a: u8 }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:40: std::fs::File" \
  'P134 const・static の初期化式の、参照・シフト・単項の !・-・as の連なり・関連 const・小数・小数点で終わる小数・if・match・比較の && ・ターボフィッシュの呼び出し・closure・.. ・unsafe と const と loop のブロック・ラベル付きのブロック・&raw const・メソッドの呼び出し・タプルの添字・マクロ・!=・限定パス・if let・ブロックの後ろの +・範囲のパターン・let の連なり・@ のパターン・as の後ろの fn ポインタの型・struct の式・ブロックの中の while(const D1: &[&str] = &["a", "b"];<改行>const D2: u8 = 1 << 4;<改行>const D3: bool = !true;<改行>const D4: u8 = -1i8 as u8;<改行>const D5: u8 = u8::MAX;<改行>const D6: f64 = 1.0e-3;<改行>const D7: f64 = 2.;<改行>const D8: u8 = if true { 1 } else { 2 };<改行>const D9: u8 = match 1 { 1 => 2, _ => 3 };<改行>const D10: bool = 1 < 2 && 3 >= 2;<改行>const D11: usize = core::mem::size_of::<u64>();<改行>const D12: &dyn Fn() = &|| {};<改行>const D13: fn(u8) -> u8 = |x| x + 1;<改行>const D14: std::ops::RangeFull = ..;<改行>const D15: u8 = unsafe { 1 };<改行>const D16: u8 = const { 1 };<改行>const D17: u8 = loop { break 1 };<改行>const D18: u8 = '\''a: { break '\''a 1 };<改行>static D19: u8 = 0;<改行>const D20: () = { let x = 1u8; let _p = &raw const x; };<改行>const D21: i32 = i32::MIN.wrapping_add(1);<改行>const D22: u8 = (1, 2).0;<改行>const D23: bool = matches!(1, 1);<改行>const D24: bool = 1 != 2;<改行>const D25: u8 = <u8>::MAX;<改行>const D26: bool = if let Some(_) = Some(1) { true } else { false };<改行>const D27: u8 = { 1 } + 1;<改行>const D28: u8 = if let 1..=5 = 3 { 1 } else { 2 };<改行>const D29: u8 = if true && let Some(x) = Some(1) { x } else { 0 };<改行>const D30: u8 = match 1 { x @ 1..=5 => x, _ => 0 };<改行>const D31: fn() -> u8 = <u8 as Default>::default as fn() -> u8;<改行>const D32: S = S { a: 1 };<改行>const D33: u8 = { while false {} 1 };<改行>const D34: u8 = if unsafe { true } { 1 } else { 2 };<改行>const D35: u8 = match const { 1 } { _ => 2 };<改行>const D36: u8 = if loop { break true } { 1 } else { 2 };<改行>static D37: u8 = 0;<改行>const D38: *const u8 = &raw const D37;<改行>struct S { a: u8 })は、出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'use std::fs;' 'use std::collections::{HashMap, HashSet as Hs};' 'use ::std::cell::{Cell,};' 'use std::rc as _;' 'use {std::sync::Arc, std::sync::Mutex};' 'use std::sync::{};' 'use std::{collections::{BTreeMap, btree_map::{Entry, self}}, cmp};' 'use crate::m as mm;' 'mod m {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:10: std::fs::File" \
  'P135 use の木の、波括弧の中の as・:: で始まるパスの末尾の , ・as _・波括弧で始まる木・空の波括弧・入れ子の波括弧と self・crate から辿るパス(use std::fs;<改行>use std::collections::{HashMap, HashSet as Hs};<改行>use ::std::cell::{Cell,};<改行>use std::rc as _;<改行>use {std::sync::Arc, std::sync::Mutex};<改行>use std::sync::{};<改行>use std::{collections::{BTreeMap, btree_map::{Entry, self}}, cmp};<改行>use crate::m as mm;<改行>mod m {})は、出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'use std::path::PathBuf;' 'impl Send for &'\''static String {}' 'impl Send for *const String {}' 'impl Send for [String; 2] {}' 'impl Send for (String, PathBuf) {}' 'impl Send for Option<String> where String: Send {}' 'impl<'\''a> Send for &'\''a Vec<String> where '\''a: '\''a, {}' 'impl Send for Result<String, String> {}' 'impl Vec<String> {}' 'impl Send for Vec<String> { type O = String where Self: Send; }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:11: std::fs::File" \
  'P136 impl の、参照・ポインタ・配列・タプル・型の引数の型と where 句・ライフタイムの引数と末尾の , の where 句・固有の impl(use std::path::PathBuf;<改行>impl Send for &'\''static String {}<改行>impl Send for *const String {}<改行>impl Send for [String; 2] {}<改行>impl Send for (String, PathBuf) {}<改行>impl Send for Option<String> where String: Send {}<改行>impl<'\''a> Send for &'\''a Vec<String> where '\''a: '\''a, {}<改行>impl Send for Result<String, String> {}<改行>impl Vec<String> {}<改行>impl Send for Vec<String> { type O = String where Self: Send; })は、出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'mod m1 {' 'fn a() -> impl Fn() -> u8 { || 0 }' 'const K: u8 = if true { 1 } else { 2 };' 'use std::fs;' '}' 'trait T1 {' 'type A: Send + '\''static where Self: Send;' 'fn f(&self) -> (u8, u8) where Self: Sized;' 'const C: u8 = 1 + 2;' '}' 'unsafe extern "C" {' 'safe fn e1(x: u8) -> u8;' 'static E2: u8;' '}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:15: std::fs::File" \
  'P137 inline の mod・trait・unsafe extern のブロックの本体の中の、impl Fn() -> u8 の戻り値・if の初期化式・use・関連型の境界と where 句・where 句付きの fn・関連 const の初期化式・safe fn・型の後ろに初期化式の無い static(mod m1 {<改行>fn a() -> impl Fn() -> u8 { || 0 }<改行>const K: u8 = if true { 1 } else { 2 };<改行>use std::fs;<改行>}<改行>trait T1 {<改行>type A: Send + '\''static where Self: Send;<改行>fn f(&self) -> (u8, u8) where Self: Sized;<改行>const C: u8 = 1 + 2;<改行>}<改行>unsafe extern "C" {<改行>safe fn e1(x: u8) -> u8;<改行>static E2: u8;<改行>})は、出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const P1: u8 = if let None::<u8> = None { 1 } else { 0 };' 'const P2: u8 = if let Some::<u8>(x) = Some(1) { x } else { 0 };' 'const P3: u8 = if let <S3 as Tr3>::C = 1 { 1 } else { 0 };' 'const P4: u8 = if let pm!() = 1u8 { 1 } else { 0 };' 'const P5: () = while let None::<u8> = Some(1) {};' 'const P6: () = for pm!() in [1u8] {};' 'const P7: () = for <S3 as Tr3>::C in [1u8] {};' 'const P8: () = for 1..=5 in [1u8] {};' 'const P9: () = for ..=5 in [1u8] {};' 'const P10: u8 = if let 1.. = 1u8 { 1 } else { 0 };' 'const P11: u8 = if let 1..=5 = 1u8 { 1 } else { 0 };' 'const P12: u8 = if let Option::<u8>::None = None && let x @ Some(_) = Some(1u8) { 1 } else { 0 };' 'const P13: u8 = if let <u8>::MAX | 0 = 1u8 { 1 } else { 0 };' 'const P14: u8 = if let S4::<u8> { b: _ } = (S4 { b: 1u8 }) { 1 } else { 0 };' 'const P15: () = while let pm![] | pm! {} = 2u8 {};' 'const P16: u8 = if let &mut ref x = &mut 1u8 { *x } else { 0 };' 'const P17: u8 = if let crate::K3 | self::K3 = 1u8 { 1 } else { 0 };' 'const P18: u8 = if let true = true { 1 } else { 0 };' 'const P19: u8 = if let Some(pm!()) = Some(1u8) { 1 } else { 0 };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:20: std::fs::File" \
  'P138 if let・while let・let の連なり・for のパターンの、ターボフィッシュ・限定パス・型の位置のマクロ・範囲(..=・.. の後ろの =)・@・|・構造体のパターン・&mut ref・crate と self のパス・true(const P1: u8 = if let None::<u8> = None { 1 } else { 0 };<改行>const P2: u8 = if let Some::<u8>(x) = Some(1) { x } else { 0 };<改行>const P3: u8 = if let <S3 as Tr3>::C = 1 { 1 } else { 0 };<改行>const P4: u8 = if let pm!() = 1u8 { 1 } else { 0 };<改行>const P5: () = while let None::<u8> = Some(1) {};<改行>const P6: () = for pm!() in [1u8] {};<改行>const P7: () = for <S3 as Tr3>::C in [1u8] {};<改行>const P8: () = for 1..=5 in [1u8] {};<改行>const P9: () = for ..=5 in [1u8] {};<改行>const P10: u8 = if let 1.. = 1u8 { 1 } else { 0 };<改行>const P11: u8 = if let 1..=5 = 1u8 { 1 } else { 0 };<改行>const P12: u8 = if let Option::<u8>::None = None && let x @ Some(_) = Some(1u8) { 1 } else { 0 };<改行>const P13: u8 = if let <u8>::MAX | 0 = 1u8 { 1 } else { 0 };<改行>const P14: u8 = if let S4::<u8> { b: _ } = (S4 { b: 1u8 }) { 1 } else { 0 };<改行>const P15: () = while let pm![] | pm! {} = 2u8 {};<改行>const P16: u8 = if let &mut ref x = &mut 1u8 { *x } else { 0 };<改行>const P17: u8 = if let crate::K3 | self::K3 = 1u8 { 1 } else { 0 };<改行>const P18: u8 = if let true = true { 1 } else { 0 };<改行>const P19: u8 = if let Some(pm!()) = Some(1u8) { 1 } else { 0 };)は、パターンとして読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const R1: () = return;' 'const R2: () = break '\''a;' 'const R3: () = break;' 'const R4: u8 = self::K3 + crate::K3;' 'mod m4 { const K: u8 = super::K3; }' 'const R5: u8 = <u8>::MAX - S3::C;' 'const R6: bool = true && !false;' 'const R7: fn() -> u8 = move || 0;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:9: std::fs::File" \
  'P139 初期化式の被演算子の位置の、return・break(ラベル付きを含む)・self と crate と super のパス・限定パス・true と false・move のクロージャ(const R1: () = return;<改行>const R2: () = break '\''a;<改行>const R3: () = break;<改行>const R4: u8 = self::K3 + crate::K3;<改行>mod m4 { const K: u8 = super::K3; }<改行>const R5: u8 = <u8>::MAX - S3::C;<改行>const R6: bool = true && !false;<改行>const R7: fn() -> u8 = move || 0;)は、被演算子として読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const B1: bool = x == &mut y;' 'const B2: u8 = x - &mut y;' 'const B3: u8 = 1 + &raw const X;' 'const B4: u8 = 1 + &raw mut X;' 'const B5: bool = a && &&mut b;' 'const B6: u8 = 1 + *&mut x;' 'const B7: u8 = a + |x: u8| x;' 'const B8: bool = a == || -> u8 { 1 };' 'const B9: bool = x == -1;' 'const B10: bool = a | !b;' 'const B11: u8 = x - -1;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:12: std::fs::File" \
  'P140 初期化式の二項演算子の後ろの前置き(&mut・&raw const・&raw mut・&&mut・*&mut・-・!)とクロージャ(|x: u8| x・|| -> u8 { 1 })(const B1: bool = x == &mut y;<改行>const B2: u8 = x - &mut y;<改行>const B3: u8 = 1 + &raw const X;<改行>const B4: u8 = 1 + &raw mut X;<改行>const B5: bool = a && &&mut b;<改行>const B6: u8 = 1 + *&mut x;<改行>const B7: u8 = a + |x: u8| x;<改行>const B8: bool = a == || -> u8 { 1 };<改行>const B9: bool = x == -1;<改行>const B10: bool = a | !b;<改行>const B11: u8 = x - -1;)は、二項演算子を 1 つだけ読んで後ろを被演算子の位置で読み、何も出さずに最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const T1: u8 = 1. as u8;' 'const T2: u8 = 1. as u8 + 2;' 'const T3: bool = (1 as f32) < 2. as f32;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P141 初期化式の小数点で終わる小数の後ろの as(const T1: u8 = 1. as u8;<改行>const T2: u8 = 1. as u8 + 2;<改行>const T3: bool = (1 as f32) < 2. as f32;)は、as をフィールドと読まずに型変換と読み、何も出さずに最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const O1: u8 = 1 / 2;' 'const O2: u8 = 1 % 2;' 'const O3: u8 = 1 ^ 2;' 'const O4: u8 = 1 & 2;' 'const O5: u8 = 1 | 2;' 'const O6: bool = a || b;' 'const O7: u8 = 1 << 2 >> 1;' 'const O8: bool = 1 <= 2 && 2 >= 1 && 1 != 2 && 1 == 1;' 'const O9: () = x <<= 1;' 'const O10: () = x += 1;' 'const O11: u8 = A[0];' 'const O12: u8 = if a { 1 } else if b { 2 } else { 3 };' 'const O13: u8 = f()?;' 'const O14: u8 = *&1;' 'const O15: &&u8 = &&1;' 'const O16: () = async {};' 'const O17: () = continue;' 'const O18: () = continue '\''a;' 'const O19: fn() -> u8 = || -> u8 { 0 };' 'const O20: u8 = 1 as u8 + 1;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:21: std::fs::File" \
  'P142 初期化式の二項演算子(/・%・^・&・|・||・<< と >>・<= と >= と != と ==・<<=・+=)と、添字・else if・?・*&・&&・async のブロック・continue(ラベル付きを含む)・|| -> u8 { 0 }・as の後ろの +(const O1: u8 = 1 / 2;<改行>const O2: u8 = 1 % 2;<改行>const O3: u8 = 1 ^ 2;<改行>const O4: u8 = 1 & 2;<改行>const O5: u8 = 1 | 2;<改行>const O6: bool = a || b;<改行>const O7: u8 = 1 << 2 >> 1;<改行>const O8: bool = 1 <= 2 && 2 >= 1 && 1 != 2 && 1 == 1;<改行>const O9: () = x <<= 1;<改行>const O10: () = x += 1;<改行>const O11: u8 = A[0];<改行>const O12: u8 = if a { 1 } else if b { 2 } else { 3 };<改行>const O13: u8 = f()?;<改行>const O14: u8 = *&1;<改行>const O15: &&u8 = &&1;<改行>const O16: () = async {};<改行>const O17: () = continue;<改行>const O18: () = continue '\''a;<改行>const O19: fn() -> u8 = || -> u8 { 0 };<改行>const O20: u8 = 1 as u8 + 1;)は、何も出さずに最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'type Y1 = dyn Send + Sync;' 'impl Tr for dyn Send + Sync {}' 'trait Y2 { type A: ?Sized; type B: '\''static; }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:1: Sync"$'\n'"$r1:1: dyn Send"$'\n'"$r1:2: Sync"$'\n'"$r1:2: dyn Send"$'\n'"$r1:3: Sized"$'\n'"$r1:4: std::fs::File" \
  'P143 type の右辺と impl の for の後ろの dyn の境界の並びと、trait の中の関連型の ? の境界とライフタイムの境界(type Y1 = dyn Send + Sync;<改行>impl Tr for dyn Send + Sync {}<改行>trait Y2 { type A: ?Sized; type B: '\''static; })は、型を読み終えて余分な字句を出さず、照らす名前(dyn Send・Sync・Sized)と最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'fn w1<'\''a>() where &'\''a u8: Copy {}' 'fn w2<'\''a>() where &&'\''a u8: Copy {}' 'fn w3() where *const u8: Copy {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P144 where 句の述語の左辺の型を始める &・&&・*(fn w1<'\''a>() where &'\''a u8: Copy {}<改行>fn w2<'\''a>() where &&'\''a u8: Copy {}<改行>fn w3() where *const u8: Copy {})は、型の始まりと読んで余分な字句を出さず、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const Q1: u8 = if let -1 = x { 1 } else { 0 };' 'const Q2: u8 = if let &&x = y { x } else { 0 };' 'const Q3: u8 = if let 1.5 = y { 1 } else { 0 };' 'const Q4: u8 = if let false = y { 1 } else { 0 };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P145 if let のパターンの、負の数・&&・小数・false(const Q1: u8 = if let -1 = x { 1 } else { 0 };<改行>const Q2: u8 = if let &&x = y { x } else { 0 };<改行>const Q3: u8 = if let 1.5 = y { 1 } else { 0 };<改行>const Q4: u8 = if let false = y { 1 } else { 0 };)は、パターンを読み終えて余分な字句を出さず、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const PK1: u8 = if let a @ 1..=3 | a @ 4 = x { 1 } else { 0 };' 'const PK2: u8 = if let 1..=3 | 5..=7 = x { 1 } else { 0 };' 'const PK3: u8 = if let a @ (1..=3 | 5) = x { 1 } else { 0 };' 'const PK4: u8 = if let x @ ..=3 = x { 1 } else { 0 };' 'const PK5: u8 = if let (1..=3 | 4) | 5 = x { 1 } else { 0 };' 'const PK6: u8 = if let Some(a @ 1..=3) | Some(a @ 4) = x { 1 } else { 0 };' 'const PK7: u8 = if let -5..=-1 | 0 = x { 1 } else { 0 };' 'const PK8: u8 = if let '\''a'\''..='\''z'\'' | '\''A'\''..='\''Z'\'' = x { 1 } else { 0 };' 'const PK9: u8 = if let a @ 1..= 3 | a @ 4 = x { 1 } else { 0 };' 'const PK10: u8 = if let 1.. | 0 = x { 1 } else { 0 };' 'const PK11: u8 = if let (1..) | 0 = x { 1 } else { 0 };' 'const PK12: u8 = if let ..=3 | 7 = x { 1 } else { 0 };' 'const PK13: u8 = if let b @ 1..=3 = x { 1 } else { 0 };' 'const PK14: u8 = if let 1..=3 = x { 1 } else { 0 };' 'const PE1: u8 = if let 1.. = x { 1 } else { 0 };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:16: std::fs::File" \
  'P146 if let のパターンの ..= に | と @ を組んだ形と、.. の後ろに離れて続く =(const PK1: u8 = if let a @ 1..=3 | a @ 4 = x { 1 } else { 0 };<改行>const PK2: u8 = if let 1..=3 | 5..=7 = x { 1 } else { 0 };<改行>const PK3: u8 = if let a @ (1..=3 | 5) = x { 1 } else { 0 };<改行>const PK4: u8 = if let x @ ..=3 = x { 1 } else { 0 };<改行>const PK5: u8 = if let (1..=3 | 4) | 5 = x { 1 } else { 0 };<改行>const PK6: u8 = if let Some(a @ 1..=3) | Some(a @ 4) = x { 1 } else { 0 };<改行>const PK7: u8 = if let -5..=-1 | 0 = x { 1 } else { 0 };<改行>const PK8: u8 = if let '\''a'\''..='\''z'\'' | '\''A'\''..='\''Z'\'' = x { 1 } else { 0 };<改行>const PK9: u8 = if let a @ 1..= 3 | a @ 4 = x { 1 } else { 0 };<改行>const PK10: u8 = if let 1.. | 0 = x { 1 } else { 0 };<改行>const PK11: u8 = if let (1..) | 0 = x { 1 } else { 0 };<改行>const PK12: u8 = if let ..=3 | 7 = x { 1 } else { 0 };<改行>const PK13: u8 = if let b @ 1..=3 = x { 1 } else { 0 };<改行>const PK14: u8 = if let 1..=3 = x { 1 } else { 0 };<改行>const PE1: u8 = if let 1.. = x { 1 } else { 0 };)は、.. にじかに続く = を ..= と読み、離れた = でパターンを終えて、何も出さずに最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const PL1: u8 = if let a @ 1..=3 | a @ 4 = x && let '\''a'\''..='\''z'\'' | '\''A'\''..='\''Z'\'' = y { 1 } else { 0 };' 'const PL2: () = while let a @ 1..=3 | a @ 4 = x {};' 'const PL3: () = while let ..=3 = x {};' 'const PL4: () = for a @ 1..=3 | a @ 4 in y {};' 'const PL5: u8 = match x { a @ 1..=3 | a @ 4 => 1, _ => 0 };' 'const PL6: u8 = { let (a @ 1..=3 | a @ 4) = x else { loop {} }; 0 };' 'const PL7: u8 = { let (x @ ..=3) = y; 0 };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:8: std::fs::File" \
  'P147 let の連なり・while let・for・match の腕・let else・let のパターンの ..= に | と @ を組んだ形(const PL1: u8 = if let a @ 1..=3 | a @ 4 = x && let '\''a'\''..='\''z'\'' | '\''A'\''..='\''Z'\'' = y { 1 } else { 0 };<改行>const PL2: () = while let a @ 1..=3 | a @ 4 = x {};<改行>const PL3: () = while let ..=3 = x {};<改行>const PL4: () = for a @ 1..=3 | a @ 4 in y {};<改行>const PL5: u8 = match x { a @ 1..=3 | a @ 4 => 1, _ => 0 };<改行>const PL6: u8 = { let (a @ 1..=3 | a @ 4) = x else { loop {} }; 0 };<改行>const PL7: u8 = { let (x @ ..=3) = y; 0 };)は、何も出さずに最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\n/// d\nfn g(#[allow(unused)] x: u8) {}\nfn h<#[allow(unused)] T>() {}\nstruct S {\n/// d\n#[allow(unused)]\na: u8,\n}\nenum E {\n/// d\nA,\n#[allow(unused)]\nB(#[allow(unused)] u8),\nC {\n/// e\nc: u8 },\n}\nunion U {\n/// d\na: u8 }\nstruct T(\n#[allow(unused)]\nu8);\nmod m {\n#![allow(unused)]\n//! d\n/// e\nfn k() {}\n}\ntrait Z {\n/// d\nfn f(&self);\n}\nunsafe extern "C" {\n/// d\nfn e(#[allow(unused)] x: u8);\n}\nimpl<#[allow(unused)] V> Tr for Option<V> {}\nfn n() {}\n/// d\nlet _x = 1;\nconst K: fn(u8) -> u8 = |#[allow(unused)] x| x;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:39: 読めない形(項目の並びの外の impl)"$'\n'"$r1:45: std::fs::File" \
  'P148 fn の本体の中の、rustc 1.97.0 が受け付ける項目の前・引数と型引数の並びの頭・フィールドとバリアントの頭・inline の mod の本体の先頭の外側と内側の doc コメントと外側の属性と、項目の後ろの文の前の外側の doc コメントと、const の初期化式のクロージャの引数の外側の属性(fn f() {<改行>/// d<改行>fn g(#[allow(unused)] x: u8) {}<改行>fn h<#[allow(unused)] T>() {}<改行>struct S {<改行>/// d<改行>#[allow(unused)]<改行>a: u8,<改行>}<改行>enum E {<改行>/// d<改行>A,<改行>#[allow(unused)]<改行>B(#[allow(unused)] u8),<改行>C {<改行>/// e<改行>c: u8 },<改行>}<改行>union U {<改行>/// d<改行>a: u8 }<改行>struct T(<改行>#[allow(unused)]<改行>u8);<改行>mod m {<改行>#![allow(unused)]<改行>//! d<改行>/// e<改行>fn k() {}<改行>}<改行>trait Z {<改行>/// d<改行>fn f(&self);<改行>}<改行>unsafe extern "C" {<改行>/// d<改行>fn e(#[allow(unused)] x: u8);<改行>}<改行>impl<#[allow(unused)] V> Tr for Option<V> {}<改行>fn n() {}<改行>/// d<改行>let _x = 1;<改行>const K: fn(u8) -> u8 = |#[allow(unused)] x| x;<改行>})は、impl の行に 項目の並びの外の impl だけを出し、ほかの行には出さず、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\n/// d\nconst { 1u8 }.max((|#[allow(unused)] x: u8| x)(2));\nlet _c = async |#[allow(unused)] x: u8| x;\nlet _m = move |#[allow(unused)] x: u8| x;\nunsafe {\n#[allow(unused)]\nlet _y = 1;\n}\nlet union = 1;\n/// d\nlet _u = union;\nlet default = 1;\n#[allow(unused)]\nlet _d = default;\nlet safe = 1;\n/// d\nlet _s = safe;\nlet _a = async move {\n/// d\nlet _z = 1;\n};\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:24: std::fs::File" \
  'P149 fn の本体の中の、項目のキーワード・修飾子と同じ綴りで始まる文(const のブロックのメソッドの呼び出しの引数のクロージャ・async と move のクロージャ・unsafe のブロック・union と default と safe の名前・async move のブロック)の中と前の、rustc 1.97.0 が受け付ける外側の doc コメントと外側の属性(fn f() {<改行>/// d<改行>const { 1u8 }.max((|#[allow(unused)] x: u8| x)(2));<改行>let _c = async |#[allow(unused)] x: u8| x;<改行>let _m = move |#[allow(unused)] x: u8| x;<改行>unsafe {<改行>#[allow(unused)]<改行>let _y = 1;<改行>}<改行>let union = 1;<改行>/// d<改行>let _u = union;<改行>let default = 1;<改行>#[allow(unused)]<改行>let _d = default;<改行>let safe = 1;<改行>/// d<改行>let _s = safe;<改行>let _a = async move {<改行>/// d<改行>let _z = 1;<改行>};<改行>})は、項目と読まずに何も出さず、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nlet _s = S1 {\n#[cfg(all())]\na: 1 };\nmatch 1u8 {\n#[allow(unused)]\n0 => {}\n/// d\n_ => {}\n}\nlet S1 {\n#[cfg(all())]\na: _b } = S1 { a: 1 };\nlet _v = vec![\n#[allow(unused)]\n1];\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:18: std::fs::File" \
  'P150 fn の本体の中の、ブロックでない { }(struct の式・match の本体・struct のパターン)とマクロの呼び出しの括弧の中の、rustc 1.97.0 が受け付ける外側の doc コメントと外側の属性(fn f() {<改行>let _s = S1 {<改行>#[cfg(all())]<改行>a: 1 };<改行>match 1u8 {<改行>#[allow(unused)]<改行>0 => {}<改行>/// d<改行>_ => {}<改行>}<改行>let S1 {<改行>#[cfg(all())]<改行>a: _b } = S1 { a: 1 };<改行>let _v = vec![<改行>#[allow(unused)]<改行>1];<改行>})は、何も出さず、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\n'\''struct S<T>(u8, &\n/// d\nT);\n}\nfn h() {\nstruct S\n}\nfn k() {\n#![allow(unused)]\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:2: 読めない形(キーワードの名前のライフタイム 'struct)"$'\n'"$r1:12: std::fs::File" \
  'P151 fn の本体の中のキーワードと同じ綴りのライフタイムで始まる形('\''struct S<T>(u8, &<改行>/// d<改行>T);。項目と読めば、フィールドの並びの頭でない位置の doc コメントになる)と、見出しの終わりの字句が無いままブロックが閉じる struct(fn h() {<改行>struct S<改行>})の後ろの fn の本体の先頭の内側の属性は、ライフタイムを項目と読まず、閉じたブロックの外に見出しの終わりを探さずに後ろの fn の本体をフィールドの並びと読まず、ライフタイムの行の 読めない形(キーワードの名前のライフタイム '\''struct)(rustc 1.97.0 は拒む)と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nfn h(a: u8, b: u8, c: u8) {}\n}\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'fn f() {\nlet _x = 1;\n/// d\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r2:6: std::fs::File" \
  'P152 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の fn の本体の中の fn の見出し(fn f() {<改行>fn h(a: u8, b: u8, c: u8) {}<改行>})の位置を r2 へ持ち越さず、r2 の fn の本体の中の文の前の外側の doc コメント(fn f() {<改行>let _x = 1;<改行>/// d<改行>let _y = 2;<改行>})は出さず、次の行の -> std::fs::File は出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
printf 'fn f(x: u8) {\nlet union = x;\nmatch x {\n0 => {}\nunion if union > 1 => {\nlet _a = 1;\n/// d\nlet _b = 2;\nlet _c = |#[allow(unused)] y: u8| y;\npub\n/// h\nfn h() {}\n}\nunion if union > 0 => (),\n_ => {\nlet _a = 1;\n/// e\nlet _b = 2;\n}\n}\nconst K: u8 = match 1u8 { union if union > 0 => { let _a = 1;\n/// k\nunion }, _ => 0 };\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:25: std::fs::File" \
  'P153 fn の本体と const の初期化式の中の match で、union という名前の束縛に if のガードが続くアーム(union if union > 1 => {<改行>let _a = 1;<改行>/// d<改行>let _b = 2;<改行>let _c = |#[allow(unused)] y: u8| y;<改行>…<改行>}<改行>union if union > 0 => (),<改行>_ => {<改行>let _a = 1;<改行>/// e<改行>let _b = 2;<改行>}・const K: u8 = match 1u8 { union if union > 0 => { let _a = 1;<改行>/// k<改行>union }, _ => 0 };)は、union の名前の位置の if がキーワードなので union を項目と読まず、アームのブロックの中の文の前の外側の doc コメント・closure の引数の外側の属性・, の後ろの次のアームのブロックの中の外側の doc コメント・初期化式の中の外側の doc コメントを出さず、同じアームのブロックの中の可視性の直後の外側の doc コメント(pub<改行>/// h<改行>fn h() {})と、最後の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nfn g<T, const N: usize>() {}\n/// d\nlet _x = 1;\nfn h(x: impl Copy,\n#[allow(unused)]\ny: u8) {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: 読めない形(項目の並びの外の impl)"$'\n'"$r1:9: std::fs::File" \
  'P154 fn の本体の中の、型引数の並びの , の後ろの const 引数を持つ fn の後ろの文の前の外側の doc コメントと、引数の型の impl の後ろの , の後ろの引数の頭の外側の属性(fn f() {<改行>fn g<T, const N: usize>() {}<改行>/// d<改行>let _x = 1;<改行>fn h(x: impl Copy,<改行>#[allow(unused)]<改行>y: u8) {}<改行>})は、, の後ろを文の始まりと読まず、impl の行に 項目の並びの外の impl だけを出し、ほかの行には出さず、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'fn p1(a: (u8, [u8; 4], &'\''static [u8], &'\''static [(u8,); 2]), b: fn(u8, _: u16, ...) -> u8) {}' 'fn p2(x: Box<dyn Fn(u8, &str) -> (u8, u8) + Send + '\''static>, y: <Vec<u8> as IntoIterator>::Item) {}' 'fn p3<'\''a, T: Iterator<Item = &'\''a u8> + '\''a, const N: usize = 3>(x: [T; N], y: S<'\''a, u8, { N + 1 }, -1, true>) where for<'\''b> &'\''b T: Send {}' 'struct P4<T: ?Sized = u8>(pub(crate) Box<T>, pub (u8, u8)) where T: Send;' 'struct P5 { #[allow(unused)] pub(in crate::driver) a: Option<fn(u8) -> u8>, b: Box<dyn (Tr) + Send> }' 'enum P6 { A, B(u8, Vec<u8>), C { c: (u8,) }, #[allow(unused)] D = 4 }' 'trait P7<A = Self>: Sized where A: Copy { fn f(&self, a: A) -> A; fn g(self: Box<Self>, #[allow(unused)] mut b: u8); fn h(&'\''static mut self); }' 'unsafe extern "C" { fn p8(fmt: *const u8, ...) -> i32; fn p9(a: u8, args: ...); }' 'fn p10(S { a, b: (c, ..), .. }: S, [d, e @ .., f]: [u8; 3], &(ref g, mut h): &(u8, u8)) {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:10: std::fs::File" \
  'P155 括弧・<…> の中の、rustc 1.97.0 が構文で受ける型(タプル・配列・スライス・参照・fn ポインタの名前付きの引数と ...・Fn の引数と戻り値・dyn と + の境界・限定パス・型の引数のライフタイムと const 引数と -1 と true・関連型の束縛)と、型引数の並びの境界と既定の型と const 引数の既定の値と where 句の for<…>、タプルの struct の可視性付きのフィールド、フィールドの属性と pub(in …)、バリアントのフィールドと判別値、trait の fn の self の形と引数の属性、extern のブロックの ... の引数、引数の構造体・スライス・参照のパターン(fn p1(a: (u8, [u8; 4], &'\''static [u8], &'\''static [(u8,); 2]), b: fn(u8, _: u16, ...) -> u8) {}<改行>fn p2(x: Box<dyn Fn(u8, &str) -> (u8, u8) + Send + '\''static>, y: <Vec<u8> as IntoIterator>::Item) {}<改行>fn p3<'\''a, T: Iterator<Item = &'\''a u8> + '\''a, const N: usize = 3>(x: [T; N], y: S<'\''a, u8, { N + 1 }, -1, true>) where for<'\''b> &'\''b T: Send {}<改行>struct P4<T: ?Sized = u8>(pub(crate) Box<T>, pub (u8, u8)) where T: Send;<改行>struct P5 { #[allow(unused)] pub(in crate::driver) a: Option<fn(u8) -> u8>, b: Box<dyn (Tr) + Send> }<改行>enum P6 { A, B(u8, Vec<u8>), C { c: (u8,) }, #[allow(unused)] D = 4 }<改行>trait P7<A = Self>: Sized where A: Copy { fn f(&self, a: A) -> A; fn g(self: Box<Self>, #[allow(unused)] mut b: u8); fn h(&'\''static mut self); }<改行>unsafe extern "C" { fn p8(fmt: *const u8, ...) -> i32; fn p9(a: u8, args: ...); }<改行>fn p10(S { a, b: (c, ..), .. }: S, [d, e @ .., f]: [u8; 3], &(ref g, mut h): &(u8, u8)) {})は、括弧と <…> の中の並びとして読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const Q1: u8 = { let (a, [b, ..]) = (1, [2, 3]); let _f = |x: u8, (y, _): (u8, u8)| x + y; match a { 1 | 2 if b > 0 => {} S { c, .. } => (), _ => {} } let Some(z) = w else { loop {} }; z };' 'const Q2: u8 = { #[allow(unused)] let x = 1; fn g() {} struct S { a: u8 } macro_rules! m { () => {} } m! {} if x < 2 {} [1u8; 2][0] };' 'const Q3: u8 = { match x {}.y; '\''a: loop { break '\''a 1; } };' 'const Q4: [u8; 2] = [f(a < b, c > d), S { a: 1, ..D }.a];' 'const Q5: fn(u8) -> u8 = |x| match x { _ if let Some(y) = z && y > 0 => y, | 0 | 1 => { 1 } _ => 2 };' 'const Q6: u8 = { for i in 0.. { continue; } unreachable!() };' 'static Q7: &[(&str, fn(u8) -> u8)] = &[("a", |x| x), ("b", |x: u8| -> u8 { x })];' 'enum Q8 { A = { let x = 1; x }, B = [1, 2][0] }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:9: std::fs::File" \
  'P156 初期化式の括弧とブロックの中の、rustc 1.97.0 が構文で受ける文と式(パターンのある let・let else・クロージャ・ガードと | の腕・属性の付いた let・ブロックの中の項目と macro_rules とマクロ・ブロックで終わる文の後ろの配列の添字・match の後ろの .・ラベル付きの loop・比較の < と > を並べた引数・struct の式の ..・| で始まる腕・ブロックの腕・範囲の後ろのブロック・判別値のブロック)(const Q1: u8 = { let (a, [b, ..]) = (1, [2, 3]); let _f = |x: u8, (y, _): (u8, u8)| x + y; match a { 1 | 2 if b > 0 => {} S { c, .. } => (), _ => {} } let Some(z) = w else { loop {} }; z };<改行>const Q2: u8 = { #[allow(unused)] let x = 1; fn g() {} struct S { a: u8 } macro_rules! m { () => {} } m! {} if x < 2 {} [1u8; 2][0] };<改行>const Q3: u8 = { match x {}.y; '\''a: loop { break '\''a 1; } };<改行>const Q4: [u8; 2] = [f(a < b, c > d), S { a: 1, ..D }.a];<改行>const Q5: fn(u8) -> u8 = |x| match x { _ if let Some(y) = z && y > 0 => y, | 0 | 1 => { 1 } _ => 2 };<改行>const Q6: u8 = { for i in 0.. { continue; } unreachable!() };<改行>static Q7: &[(&str, fn(u8) -> u8)] = &[("a", |x| x), ("b", |x: u8| -> u8 { x })];<改行>enum Q8 { A = { let x = 1; x }, B = [1, 2][0] })は、文と式の並びとして読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'pub fn f(x: [u8; { async fn g() {} 1 }]) {}' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:1: fn"$'\n'"$r1:1: g"$'\n'"$r1:1: u8" \
  'P157 pub な fn の引数の型の配列の長さのブロックの中の async fn(pub fn f(x: [u8; { async fn g() {} 1 }]) {})は、ブロックの中の項目の修飾子の async を見出しの fn へ持ち越さず、impl Future を出さずに、見出しの中の fn・g・u8 だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const W1: () = match v { | 1 | 2 => {} x @ 3..=5 => {} S { a, ref mut b, .. } => {} [a, .., b] => {} <S3 as Tr3>::C => {} None::<u8> => {} m!() => {} _ => {} };' 'const W2: () = { let (a, b) = v; let [c, d @ ..] = w; let S { e, .. } = x; let &mut (ref f, _) = y; let (A | B) = z; };' 'const W3: () = { let Some(a) = v else { loop {} }; let (b, c): (u8, u8) = w else { return }; };' 'const W4: fn(&(u8, u8)) -> u8 = |&(a, b)| a + b;' 'const W5: fn(u8, u8) -> u8 = |#[allow(unused)] mut a, (b): u8| a;' 'const W6: () = { let h = |x: dyn A + Send| 1; };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:7: std::fs::File" \
  'P158 match の腕・ブロックの中の let と let else・クロージャの引数の、rustc 1.97.0 が構文で受けるパターン(| で始まる腕・@ と範囲・構造体のパターンの ref mut と ..・スライスの ..・限定パス・ターボフィッシュ・マクロ・タプル・括弧の中の | ・let else の型・属性と mut の付いた引数・括弧で囲んだパターンの型・+ の境界を持つ引数の型)(const W1: () = match v { | 1 | 2 => {} x @ 3..=5 => {} S { a, ref mut b, .. } => {} [a, .., b] => {} <S3 as Tr3>::C => {} None::<u8> => {} m!() => {} _ => {} };<改行>const W2: () = { let (a, b) = v; let [c, d @ ..] = w; let S { e, .. } = x; let &mut (ref f, _) = y; let (A | B) = z; };<改行>const W3: () = { let Some(a) = v else { loop {} }; let (b, c): (u8, u8) = w else { return }; };<改行>const W4: fn(&(u8, u8)) -> u8 = |&(a, b)| a + b;<改行>const W5: fn(u8, u8) -> u8 = |#[allow(unused)] mut a, (b): u8| a;<改行>const W6: () = { let h = |x: dyn A + Send| 1; };)は、パターンとして読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const S1: () = match x { 0 => {} ..=5 => {} _ => {} };' 'const S2: () = match x { 0 => unsafe {} ..2 => {} _ => {} };' 'const S3: () = match x { 0 => if c {} else {} ..=5 => {} 1 => loop {} -1 => {} _ => {} };' 'const S4: () = { loop {} ..5; };' 'const S5: () = match x { 0 => m! {}, 1 => {} _ => {} };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P159 match の腕の体がブロックの形で、次の腕が範囲のパターン(..=・..・-1)で始まる形と、ブロックの形の文の後ろの範囲の式の文と、{ で囲むマクロの腕の後ろの ,(rustc 1.97.0 が構文で受ける)(const S1: () = match x { 0 => {} ..=5 => {} _ => {} };<改行>const S2: () = match x { 0 => unsafe {} ..2 => {} _ => {} };<改行>const S3: () = match x { 0 => if c {} else {} ..=5 => {} 1 => loop {} -1 => {} _ => {} };<改行>const S4: () = { loop {} ..5; };<改行>const S5: () = match x { 0 => m! {}, 1 => {} _ => {} };)は、どれも読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'struct N1(S<1.0>, S<-1.5>, S<1.>, S<2.0e3>);' 'fn n2(x: impl Tr<Vec<u8> = u8>, y: impl Tr<A<'\''a>: Copy>, z: impl Tr<A::<u8> = u8>, w: impl Tr<A() = u8>) {}' 'fn g1<'\''a: '\''b, T>() {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P160 const 引数の小数のリテラル(1.0・-1.5・1.・2.0e3)と、型の引数の束縛の左辺の <…>・::<…>・(…) と、型引数の並びのライフタイムの境界(rustc 1.97.0 が構文で受ける)(struct N1(S<1.0>, S<-1.5>, S<1.>, S<2.0e3>);<改行>fn n2(x: impl Tr<Vec<u8> = u8>, y: impl Tr<A<'\''a>: Copy>, z: impl Tr<A::<u8> = u8>, w: impl Tr<A() = u8>) {}<改行>fn g1<'\''a: '\''b, T>() {})は、どれも読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const C1: () = if break {};' 'const C2: () = if return {} {};' 'const C3: () = match return {} {};' 'const C4: () = while break '\''a {};' 'const C5: () = for i in 0.. {};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P161 if・match・while・for の条件の、被演算子を省いた break と範囲(..)の後ろのブロックと、return の後ろのブロック(rustc 1.97.0 が構文で受ける)(const C1: () = if break {};<改行>const C2: () = if return {} {};<改行>const C3: () = match return {} {};<改行>const C4: () = while break '\''a {};<改行>const C5: () = for i in 0.. {};)は、break と範囲の後ろのブロックを条件の後ろのブロックと、return の後ろのブロックを被演算子と読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const D1: Option<u8> = { match v { _ => x }?; None };' 'const D2: u8 = match v { _ => { x }? };' 'const D3: u8 = { #[allow(unused)] {} 2 };' 'const D4: u8 = { '\''a: { 1 } 2 };' 'const D5: u8 = match x { 0 => '\''a: {} 1 => 2 };' 'fn d6(x: impl Iterator<Item: '\''static>) {}' 'const D7: u8 = loop { break { f(); 1 } };' 'const D8: u8 = { ;; 1 };' 'fn d9(x: fn(&a: u8)) {}' 'fn d10(x: Box<(dyn Send +)>) {}' 'fn d11<T: Send +, U>() {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:12: std::fs::File" \
  'P162 ブロックの形で終えた文・腕の後ろの ?・属性とラベルの付いたブロックの文とラベルの付いたブロックの腕・束縛の : の後ろのライフタイムの境界・break の後ろのブロック・空の文の ;・fn ポインタの & の付いた引数の名前・境界の末尾の +(rustc 1.97.0 が構文で受ける)(const D1: Option<u8> = { match v { _ => x }?; None };<改行>const D2: u8 = match v { _ => { x }? };<改行>const D3: u8 = { #[allow(unused)] {} 2 };<改行>const D4: u8 = { '\''a: { 1 } 2 };<改行>const D5: u8 = match x { 0 => '\''a: {} 1 => 2 };<改行>fn d6(x: impl Iterator<Item: '\''static>) {}<改行>const D7: u8 = loop { break { f(); 1 } };<改行>const D8: u8 = { ;; 1 };<改行>fn d9(x: fn(&a: u8)) {}<改行>fn d10(x: Box<(dyn Send +)>) {}<改行>fn d11<T: Send +, U>() {}<改行>pub fn g() -> std::fs::File { loop {} })は、どれも読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const F1: u8 = a[1] + a[i + 1] + a[..].len() + a[1..2][0];' 'const F2: () = { let x; let y: u8 = 1; let Some(z) = (S {}) else { loop {} }; let Some(w) = v[0] else { return }; };' 'const F3: () = { let S { ref a, mut b, ref mut c, d: e, 0: f, .. } = v; S { a, 0: x, b: 1 }; };' 'const F4: () = match x { | 0 | 1 => {} &a => {} None::<u8> => {} -1 => {} a @ 1..=5 => {} [a, rest @ ..] => {} <S as Tr>::C => {} _ => {} };' 'const F5: () = match x { x @ .. => {} };' 'const F6: () = { '\''a: loop { break '\''a; } '\''b: { 1 }; '\''c: while x {} '\''d: for i in x {} };' 'const F7: () = { macro_rules! m { () => {} } macro_rules! n (() => {}); macro_rules! o [() => {}]; };' 'trait F8 { fn f(self, x: u8); fn g(#[a] self); fn h(&'\''a mut self, y: u8); }' 'fn f9<'\''a: '\''b + '\''c, '\''d:, '\''e: '\''f +>() {}' 'const F10: () = { let Self { a } = v; let S { a } = v; };' 'fn f11(x: impl Tr<N = M>, y: impl Iterator<Item = u8>) {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:12: std::fs::File" \
  'P163 添字・let と let else・フィールドのパターンと式の ref / mut と数の名前・腕のパターンの | と & と ::<…> と - と @ と ..・ラベルの付いたブロックと繰り返し・( ) と [ ] の macro_rules と ;・最初の引数の self・ライフタイムの型引数のライフタイムの境界と末尾の +・let の直後の Self { … }・束縛の右辺のパス(rustc 1.97.0 が構文で受ける)(const F1: u8 = a[1] + a[i + 1] + a[..].len() + a[1..2][0];<改行>const F2: () = { let x; let y: u8 = 1; let Some(z) = (S {}) else { loop {} }; let Some(w) = v[0] else { return }; };<改行>const F3: () = { let S { ref a, mut b, ref mut c, d: e, 0: f, .. } = v; S { a, 0: x, b: 1 }; };<改行>const F4: () = match x { | 0 | 1 => {} &a => {} None::<u8> => {} -1 => {} a @ 1..=5 => {} [a, rest @ ..] => {} <S as Tr>::C => {} _ => {} };<改行>const F5: () = match x { x @ .. => {} };<改行>const F6: () = { '\''a: loop { break '\''a; } '\''b: { 1 }; '\''c: while x {} '\''d: for i in x {} };<改行>const F7: () = { macro_rules! m { () => {} } macro_rules! n (() => {}); macro_rules! o [() => {}]; };<改行>trait F8 { fn f(self, x: u8); fn g(#[a] self); fn h(&'\''a mut self, y: u8); }<改行>fn f9<'\''a: '\''b + '\''c, '\''d:, '\''e: '\''f +>() {}<改行>const F10: () = { let Self { a } = v; let S { a } = v; };<改行>fn f11(x: impl Tr<N = M>, y: impl Iterator<Item = u8>) {}<改行>pub fn g() -> std::fs::File { loop {} })は、どれも読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const P1: () = match x { 1. => {} 1. | 2. => {} a @ 1. => {} -1. => {} (1., 2.) => {} 1. if c => {} 1.0..=2. => {} 1. ..=2.0 => {} 1_000. => {} _ => {} };' 'const P2: () = { if let 1. = x {} let S { a: 1., .. } = s else { return }; let (1., ..) = t else { return }; };' 'const P3: fn(f64) -> u8 = |1.: f64| 0;' 'fn p4(1.: f64) {}' 'const P5: f64 = (1.) + (1. * 2.) + [1.][0] + (1.max(2.)) + (1.0.max(2.)) + (1_000.max(2.)) + (1. as f64) + { let r = (1. ..2.); 1. };' 'struct P6(S<1.>, S<{ 1. }>, S<1e3>, S<0x1>, S<1_000.>, S<-1.>);' 'fn p7(self::S(a): self::S) {}' 'fn p8(x: u8, self::S(a): self::S) {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:9: std::fs::File" \
  'P164 小数点で終わる数(1.)と小数(1.0・1_000.)の、パターンの位置(腕・| と @ と - の後ろ・タプル・ガードの前・範囲の両端・if let・let else の構造体のパターン・クロージャと fn の引数)と、式の位置(括弧・配列・メソッドの呼び出し・as・範囲)と、const 引数の位置と、self:: で始まるパスの引数のパターン(rustc 1.97.0 が構文で受ける)(const P1: () = match x { 1. => {} 1. | 2. => {} a @ 1. => {} -1. => {} (1., 2.) => {} 1. if c => {} 1.0..=2. => {} 1. ..=2.0 => {} 1_000. => {} _ => {} };<改行>const P2: () = { if let 1. = x {} let S { a: 1., .. } = s else { return }; let (1., ..) = t else { return }; };<改行>const P3: fn(f64) -> u8 = |1.: f64| 0;<改行>fn p4(1.: f64) {}<改行>const P5: f64 = (1.) + (1. * 2.) + [1.][0] + (1.max(2.)) + (1.0.max(2.)) + (1_000.max(2.)) + (1. as f64) + { let r = (1. ..2.); 1. };<改行>struct P6(S<1.>, S<{ 1. }>, S<1e3>, S<0x1>, S<1_000.>, S<-1.>);<改行>fn p7(self::S(a): self::S) {}<改行>fn p8(x: u8, self::S(a): self::S) {}<改行>pub fn g() -> std::fs::File { loop {} })は、数にじかに続く . を数の続きと読み、self の後ろが :: なら self の形と読まずに読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const P1: () = { let _ = |_: u8||y: u8| y; };' 'const P2: () = { let _ = |_: u8| |y: u8| y; };' 'const P3: () = { let _ = |x||| 1; };' 'const P4: () = { let _ = |x, y||z| z; };' 'const P5: () = { let _ = |x: u8||| x; };' 'const P6: () = { let _ = |(a, b)||c| c; };' 'const P7: () = { let _ = |x||y||z| z; };' 'const P8: () = { let _ = |&x||y| y; };' 'const P9: () = { let _ = |A | B||c| c; };' 'const P10: () = { let _ = |x|||y| y; };' 'const P11: bool = (|x||| 1)(0)() == 1;' 'const P12: () = { let _ = |_: u8||y: u8| -> u8 { y }; };' 'const P13: () = { let _ = |x||| -> u8 { 1 }; };' 'const P14: () = { let _ = |x||#[a] y| y; };' 'const P15: () = { let _ = |x||ref y, z| z; };' 'const P16: () = { let _ = |x|| y| y; };' 'const P17: () = { let _ = move |x||y| y; };' 'const P18: () = { let _ = |x,||y| y; };' 'const P19: () = { let _ = |x,||| 1; };' 'const P20: () = { let _ = | ||x| x; };' 'const P21: () = { let _ = |||x| x; };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:22: std::fs::File" \
  'P165 クロージャの引数を閉じる位置(引数の後ろ・, の後ろ・引数の無い位置)の || と、その後ろの内側のクロージャ(空白を挟む形と挟まない形・型の付いた引数・タプルと & と | のパターン・続けて閉じる |||・3 段の入れ子・戻り値の型・属性と ref の付いた引数・move の後ろ・呼び出し)(rustc 1.97.0 が構文で受ける)(const P1: () = { let _ = |_: u8||y: u8| y; };<改行>const P2: () = { let _ = |_: u8| |y: u8| y; };<改行>const P3: () = { let _ = |x||| 1; };<改行>const P4: () = { let _ = |x, y||z| z; };<改行>const P5: () = { let _ = |x: u8||| x; };<改行>const P6: () = { let _ = |(a, b)||c| c; };<改行>const P7: () = { let _ = |x||y||z| z; };<改行>const P8: () = { let _ = |&x||y| y; };<改行>const P9: () = { let _ = |A | B||c| c; };<改行>const P10: () = { let _ = |x|||y| y; };<改行>const P11: bool = (|x||| 1)(0)() == 1;<改行>const P12: () = { let _ = |_: u8||y: u8| -> u8 { y }; };<改行>const P13: () = { let _ = |x||| -> u8 { 1 }; };<改行>const P14: () = { let _ = |x||#[a] y| y; };<改行>const P15: () = { let _ = |x||ref y, z| z; };<改行>const P16: () = { let _ = |x|| y| y; };<改行>const P17: () = { let _ = move |x||y| y; };<改行>const P18: () = { let _ = |x,||y| y; };<改行>const P19: () = { let _ = |x,||| 1; };<改行>const P20: () = { let _ = | ||x| x; };<改行>const P21: () = { let _ = |||x| x; };<改行>pub fn g() -> std::fs::File { loop {} })は、|| の 1 本目で引数を閉じ、残る 1 本を内側のクロージャの引数の開きと読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'const P1: () = match v { x @ 1..=5 => {} -1 => {} 1..=5 => {} b'\''a'\''..=b'\''z'\'' => {} 1.. => {} ..=5 => {} S(1, 2) => {} [1, ..] => {} &1 => {} _ => {} };' 'const P2: () = match v { 1.0..=2.0 => {} -1.5 => {} '\''a'\''..='\''z'\'' => {} _ => {} };' 'fn p3(x @ 1..=5: u8) {}' 'const P4: () = { let x @ -1 = 1; };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:5: std::fs::File" \
  'P166 パターンの中で、つなぐ字句(@・-・..=・..)の後ろに続くリテラルと、範囲の両端のリテラル(rustc 1.97.0 が構文で受ける)(const P1: () = match v { x @ 1..=5 => {} -1 => {} 1..=5 => {} b'\''a'\''..=b'\''z'\'' => {} 1.. => {} ..=5 => {} S(1, 2) => {} [1, ..] => {} &1 => {} _ => {} };<改行>const P2: () = match v { 1.0..=2.0 => {} -1.5 => {} '\''a'\''..='\''z'\'' => {} _ => {} };<改行>fn p3(x @ 1..=5: u8) {}<改行>const P4: () = { let x @ -1 = 1; };<改行>pub fn g() -> std::fs::File { loop {} })は、パターンの続きと読み終えて、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nm!(a,\n/// d\n);\nm![\n#[allow(unused)]\n];\nm! {\n/// e\n#[allow(unused)]\n}\n/// z\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:14: std::fs::File" \
  'P167 fn の本体の中のマクロの呼び出しの括弧(( )・[ ]・{ })の閉じ括弧の直前の外側の doc コメントと外側の属性(rustc 1.97.0 が受ける)(fn f() {<改行>m!(a,<改行>/// d<改行>);<改行>m![<改行>#[allow(unused)]<改行>];<改行>m! {<改行>/// e<改行>#[allow(unused)]<改行>}<改行>/// z<改行>})は、マクロの呼び出しの括弧の中を読まないので出さず、fn の本体の閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行だけに 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f(#[cfg(all())] x: u8) -> u8 {\n#[cfg(all())]\nlet _a = 1;\nlet _s = S { #[cfg(all())] a: 1 };\nmatch x {\n#[cfg(all())]\n_ => {}\n}\n#[cfg(all())]\nx\n/// z\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:13: std::fs::File" \
  'P168 fn の引数・let の文・struct の式のフィールド・match の腕・ブロックの末尾の式の頭の外側の属性(rustc 1.97.0 が受ける)(fn f(#[cfg(all())] x: u8) -> u8 {<改行>#[cfg(all())]<改行>let _a = 1;<改行>let _s = S { #[cfg(all())] a: 1 };<改行>match x {<改行>#[cfg(all())]<改行>_ => {}<改行>}<改行>#[cfg(all())]<改行>x<改行>/// z<改行>})は、閉じ括弧の直前でないので出さず、fn の本体の閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行だけに 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\n;\nfn g() {};\nstruct Q;;\nm! {};\n/// z\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'P169 fn の本体の空の文の ;・本体を持つ項目の後ろの ;・; で終わる項目の後ろの ;・{ } のマクロの呼び出しの後ろの ;(rustc 1.97.0 が受ける)(fn f() {<改行>;<改行>fn g() {};<改行>struct Q;;<改行>m! {};<改行>/// z<改行>})は、fn の本体を項目の並びと読まないので出さず、閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行だけに 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nconst { () };\nasync {};\nunsafe {};\nlet _c = || {};\n/// z\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'P170 fn の本体の文の位置の const・async・unsafe のブロックとクロージャ(rustc 1.97.0 が受ける)(fn f() {<改行>const { () };<改行>async {};<改行>unsafe {};<改行>let _c = || {};<改行>/// z<改行>})は、const の後ろの { を名前の欠けと読まず、修飾子の後ろの { を ; と読まないので出さず、閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行だけに 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nlet safe = 1;\nsafe;\nlet default = 2;\ndefault;\n#[allow(unused)] safe;\nlet _t = { safe };\nlet _u = { default };\nlet union = 3;\nunion;\nlet auto = 4;\nauto;\nlet macro_rules = 5;\nmacro_rules;\n/// z\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:17: std::fs::File" \
  'P171 fn の本体の、修飾子と同じ綴りの束縛(safe・default)を式の文とブロックの末尾の式に置いたものと、束縛の union・auto・macro_rules の式の文(rustc 1.97.0 が受ける)(fn f() {<改行>let safe = 1;<改行>safe;<改行>let default = 2;<改行>default;<改行>#[allow(unused)] safe;<改行>let _t = { safe };<改行>let _u = { default };<改行>let union = 3;<改行>union;<改行>let auto = 4;<改行>auto;<改行>let macro_rules = 5;<改行>macro_rules;<改行>/// z<改行>})は、safe と default の後ろの ;・} を修飾子の後ろの ;・閉じ括弧と読まないので出さず、閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行だけに 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nmod m {\ndefault!();\nsafe! {}\ndefault![];\n}\ntrait T {\ndefault!();\n}\nimpl S {\nsafe! {}\n}\n/// z\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:10: 読めない形(項目の並びの外の impl)"$'\n'"$r1:13: 読めない形(項目でない字句 )"$'\n'"$r1:15: std::fs::File" \
  'P172 fn の本体の中の inline の mod・trait・impl の本体の、名前が default・safe の項目の位置のマクロ(rustc 1.97.0 が受ける)(fn f() {<改行>mod m {<改行>default!();<改行>safe! {}<改行>default![];<改行>}<改行>trait T {<改行>default!();<改行>}<改行>impl S {<改行>safe! {}<改行>}<改行>/// z<改行>})は、! が続く default・safe を修飾子と読まず、項目の位置のマクロと読んで出さず、impl の行の 項目の並びの外の impl と、閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行の 読めない形(項目でない字句 )だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nmod m {\na::n! {}\n::b::n! {}\n}\n/// z\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'P173 fn の本体の中の inline の mod の本体の、パスで呼ぶ項目の位置のマクロ(rustc 1.97.0 が受ける)(fn f() {<改行>mod m {<改行>a::n! {}<改行>::b::n! {}<改行>}<改行>/// z<改行>})は、:: で始まるものも含めてパスと ! で始まる項目の位置のマクロと読んで出さず、閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行だけに 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nfn ;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'fn g(a: &fn()) {}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs"
run_case deny "$control_line"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: std::fs::File" \
  'P174 driver/r1.rs の fn の本体の名前の無い fn(fn f() {<改行>fn ;<改行>})の後ろで読む driver/r2.rs の、引数の型の fn ポインタ(fn g(a: &fn()) {}。rustc 1.97.0 が受ける)は、r1 で文の始まりとして読み直す位置を r2 へ持ち越さないので出さず、r1 の fn の行の 読めない形(項目でない字句 fn)だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() {\nmod m {\nfn safe() {}\nfn default() {}\nunion U { a: u8 }\nunsafe extern "C" { safe fn g(); }\nfn h() -> u8 { let safe = 1; safe }\nfn i() -> u8 { let default = 2; { default } }\nfn j() -> u8 { let union = 3; union }\nmacro_rules! n { () => {} }\nn!{}\n}\nlet safe = 1;\nlet _a = { safe };\nlet union = 2;\nunion;\n/// z\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:17: 読めない形(項目でない字句 )"$'\n'"$r1:19: std::fs::File" \
  'P175 fn の本体の中の inline の mod の本体の、名前が safe・default の fn・union の項目・extern のブロックの safe な fn・mod の中の fn の本体の末尾の式の束縛の safe・default・union・項目の位置のマクロと、fn の本体の文の位置の束縛の safe・union(rustc 1.97.0 が受ける)(fn f() {<改行>mod m {<改行>fn safe() {}<改行>fn default() {}<改行>union U { a: u8 }<改行>unsafe extern "C" { safe fn g(); }<改行>fn h() -> u8 { let safe = 1; safe }<改行>fn i() -> u8 { let default = 2; { default } }<改行>fn j() -> u8 { let union = 3; union }<改行>macro_rules! n { () => {} }<改行>n!{}<改行>}<改行>let safe = 1;<改行>let _a = { safe };<改行>let union = 2;<改行>union;<改行>/// z<改行>})は、mod の中の fn の本体の safe・default を項目の本体の字句と読まないので出さず、閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行だけに 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f() { #![cfg(all())] ; }\nfn g() {\n#![cfg(all())]\n#![allow(unused)]\n;\n/// z\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'P176 fn の本体の先頭の内側の属性の後ろの空の文の ;(rustc 1.97.0 が受ける)(fn f() { #![cfg(all())] ; }<改行>fn g() {<改行>#![cfg(all())]<改行>#![allow(unused)]<改行>;<改行>/// z<改行>})は、ブロックの先頭の内側の属性を文の前に飛ばした字句と読まないので出さず、閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行だけに 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\n#[derive(Debug,\n/// d\n)]\nstruct S;\n}\n#[cfg_attr(all(), doc = "x")]\nfn h() {}\n#[allow(unused)\n/// z\n]\nfn k() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:14: std::fs::File" \
  'P177 属性の引数の括弧の中の外側の doc コメント(#[cfg(any())] で外した mod の中の #[derive(Debug,<改行>/// d<改行>)])と、引数の括弧の中に属性を書く cfg_attr(#[cfg_attr(all(), doc = "x")])(rustc 1.97.0 が受ける)は、属性の引数の括弧の中を読まないので出さず、対照に置いた属性の閉じ括弧の直前の /// z(#[allow(unused)<改行>/// z<改行>]。rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\n#[doc = /// d\n"x"]\nfn f() {}\n#[doc = #[allow(unused)] "y"]\nfn g() {}\n#[unsafe(export_name = /// e\n"z")]\nextern "C" fn h() {}\n#[a::b = /// f\n"w"]\nfn k() {}\n#[doc = "v"\n/// z\n]\nfn l() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:19: std::fs::File" \
  'P178 #[cfg(any())] で外した mod の中の、属性の = の後ろの値の前の外側の doc コメント・外側の属性(#[doc = /// d<改行>"x"]・#[doc = #[allow(unused)] "y"]・#[unsafe(export_name = /// e<改行>"z")]・パスが 2 段の #[a::b = /// f<改行>"w"])(rustc 1.97.0 が受ける)は、= の後ろでは外側のものを属性の閉じ括弧の直前だけで見るので出さず、対照に置いた = の後ろの閉じ括弧の直前の /// z(#[doc = "v"<改行>/// z<改行>]。rustc 1.97.0 は外した中でも拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'macro_rules! m { ($($t:tt)*) => {}; }\nfn f<'\''union, '\''r#fn>(_x: &'\''static u8, _y: &'\''union u8, _z: &'\''r#fn u8) where '\''static: '\''union {\n'\''safe: loop { break '\''safe; }\nm!('\''fn: loop {});\n}\n#[cfg_attr(any(), allow('\''fn))]\nfn h() {}\nfn k() where '\''static: {}\nmacro_rules! n { ('\''fn: loop {}) => { # '\''static: loop {} }; }\nfn p(_w: &'\''_ u8) -> Option<&'\''static u8> { '\''b: while false { continue '\''b; } None }\nfn l<'\''fn>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:9: 読めない形(項目の位置のマクロ)"$'\n'"$r1:11: 読めない形(キーワードの名前のライフタイム 'fn)"$'\n'"$r1:12: std::fs::File" \
  'P179 rustc 1.97.0 が受ける、キーワードと同じ綴りのライフタイム・ラベル('\''static のライフタイム(where の左辺を含む)・生のライフタイム '\''r#fn・弱いキーワードの '\''union・'\''safe と、マクロの呼び出しの括弧の中と属性の引数の括弧の中の '\''fn)(macro_rules! m { … }<改行>fn f<'\''union, '\''r#fn>(_x: &'\''static u8, _y: &'\''union u8, _z: &'\''r#fn u8) where '\''static: '\''union {<改行>'\''safe: loop { break '\''safe; }<改行>m!('\''fn: loop {});<改行>}<改行>#[cfg_attr(any(), allow('\''fn))]<改行>fn k() where '\''static: {}・macro_rules の本体の '\''fn と '\''static のラベル(macro_rules! n { ('\''fn: loop {}) => { # '\''static: loop {} }; })・ラベルの決まりに当たらない '\''_・'\''static のライフタイムと continue の後ろのラベル(fn p(_w: &'\''_ u8) -> Option<&'\''static u8> { '\''b: while false { continue '\''b; } None }))は、読めない形(キーワードの名前のライフタイム …)と、macro_rules の本体の # の 読めない形(項目でない字句 #)を出さず、2 つの macro_rules の行の項目の位置のマクロと、対照に置いた型引数の '\''fn(fn l<'\''fn>() {}。rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'macro_rules! m { ($($t:tt)*) => {}; }\nfn f() {\nm!(#[allow(unused)\n/// d\n]);\nm!(# x);\n}\nm! { #[a #[b] ] }\n#[allow(unused)\n/// z\n]\nfn k() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:8: 読めない形(項目の位置のマクロ)"$'\n'"$r1:10: 読めない形(項目でない字句 )"$'\n'"$r1:13: std::fs::File" \
  'P180 マクロの呼び出しの括弧の中の、属性の閉じ括弧の直前の外側の doc コメント・外側の属性と、属性を始めない #(fn f() {<改行>m!(#[allow(unused)<改行>/// d<改行>]);<改行>m!(# x);<改行>}<改行>m! { #[a #[b] ] })(rustc 1.97.0 が受ける)は、マクロの括弧の中を読まないので出さず、項目の位置のマクロの行と、マクロの外に対照に置いた属性の閉じ括弧の直前の /// z(rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nlet _a = 1 +\n/// d\n2;\nlet _b = g(\n#[allow(unused)]\n1,\n/// d\n2);\nmatch 1 {\n/// d\n..=5 => {}\n_ => {}\n}\nlet _d = &mut\n#[allow(unused)]\nx;\nlet _k = &raw mut\n#[allow(unused)]\nx;\nlet _m = S { a: 1, ..\n/// d\ns };\nlet _e = !\n#[allow(unused)]\ntrue;\nlet _f = loop { break\n#[allow(unused)]\n1; };\nlet _g = '\''l: loop { break '\''l\n#[allow(unused)]\n2; };\nlet _h = 0..\n#[allow(unused)]\n3;\nlet _i = 0..=\n#[allow(unused)]\n4;\nlet _j = |x: u8|\n/// d\nx;\nmatch 1 {\n/// d\n_ => {}\n}\nmatch 1 {\n#[allow(unused)]\n.. => {}\n}\nreturn\n#[allow(unused)]\n5;\n#[allow(unused)]\n/// d\nlet _l = 1;\nlet _q = &&mut\n#[allow(unused)]\nx;\nlet _r = &&raw mut\n#[allow(unused)]\nx;\nlet _n = S { ..\n/// d\ns };\nif !\n#[allow(unused)]\nc {}\nreturn !\n#[allow(unused)]\nx;\n}\n}\nfn z() {\nlet _y = 1\n/// z\n- 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:77: 読めない形(項目でない字句 )"$'\n'"$r1:80: std::fs::File" \
  'P181 #[cfg(any())] で外した mod の中の fn の本体の、式の始まりの外側の doc コメント・外側の属性(let _a = 1 +<改行>/// d<改行>2;・g(<改行>#[allow(unused)]<改行>1,<改行>/// d<改行>2)・&mut<改行>#[allow(unused)]<改行>x・&raw mut<改行>#[allow(unused)]<改行>x・&&mut と &&raw mut の後ろの #[allow(unused)]・S { a: 1, ..<改行>/// d<改行>s }・S { ..<改行>/// d<改行>s }・!<改行>#[allow(unused)]<改行>true・if ! と return ! の後ろの #[allow(unused)]・break と break '\''l と .. と ..= と return の後ろの #[allow(unused)]・|x: u8|<改行>/// d<改行>x・match の腕の頭の /// d と #[allow(unused)](後ろが ..=5 と ..))(rustc 1.97.0 は受ける)は出さず、外の fn に対照に置いた 1<改行>/// z<改行>- 2(rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nwhile x > 1 {\n#![allow(unused)]\n}\nfor _a in 0..1 {\n//! d\n}\nlet _b = || {\n#![allow(unused)]\n};\nlet _c = '\''l: {\n//! d\n1 };\nif {\n#![allow(unused)]\ntrue } {}\nif match 1 {\n#![allow(unused)]\n_ => true } {}\nif while x {\n//! d\n} == () {}\nif for _d in y {\n#![allow(unused)]\n} == () {}\nif loop {\n#![allow(unused)]\nbreak true } {}\nif unsafe {\n#![allow(unused)]\ntrue } {}\nif let _ = || { 1 } {}\nfn k() {\n#![allow(unused)]\n}\nmatch 1 { _ if true => () }\nfn h() {\n#![allow(unused)]\n}\n}\n}\nfn z() {\nif true {\n#![allow(unused)]\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:46: 読めない形(項目でない字句 )"$'\n'"$r1:49: std::fs::File" \
  'P182 #[cfg(any())] で外した mod の中の fn の本体の、if・else の本体でないブロックの先頭の内側の属性・内側の doc コメント(while x > 1 {・for _a in 0..1 {・|| {・'\''l: {・if の条件のブロックの {・if の条件の match・while・for の本体・if の条件の loop {<改行>#![allow(unused)]<改行>break true } と同じ形の unsafe のブロック・if let _ = || { 1 } {} の後ろの fn k() {<改行>#![allow(unused)]<改行>}・ガードの if の後ろの、match の外の fn の本体)(rustc 1.97.0 は受ける)は出さず、外の fn に対照に置いた if true {<改行>#![allow(unused)]<改行>}(rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() { if x {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'fn g() { a; {\n#![allow(unused)]\n} }\nfn k() { if y {\n//! d\n} }\npub fn h() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r2:5: 読めない形(項目でない字句 )"$'\n'"$r2:7: std::fs::File" \
  'P183 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の if の本体の { の位置(fn f() { if x {} } の 8 番目の字句)を r2 へ持ち越さず、r2 の同じ位置のブロックの文の先頭の内側の属性(fn g() { a; {<改行>#![allow(unused)]<改行>} }。rustc 1.97.0 は受ける)は出さず、r2 に対照に置いた if の本体の先頭の内側の doc コメント(fn k() { if y {<改行>//! d<改行>} }。rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nlet _x = match v {\n_ if c => 1,\n_ => || -> u8 {\n//! d\n1 },\n_ if c => 2,\n_ => || -> u8 {\n#![allow(unused)]\n3 },\n};\nif let _f = || -> u8 {\n#![allow(unused)]\n1 } {}\nif let _g = |x: u8| -> u8 {\n//! d\nx } {}\n}\n}\nfn z() {\nif true {\n//! d\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:27: std::fs::File" \
  'P184 #[cfg(any())] で外した mod の中の fn の本体の、match のガードの if の後ろの腕の閉包の本体と、if let の値の閉包の本体の先頭の内側の doc コメント・内側の属性(_ if c => 1,<改行>_ => || -> u8 {<改行>//! d<改行>1 },・同じ形の #![allow(unused)]・if let _f = || -> u8 {<改行>#![allow(unused)]<改行>1 } {}・if let _g = |x: u8| -> u8 {<改行>//! d<改行>x } {})(rustc 1.97.0 は受ける)は、if の本体を探すのを => と -> でやめて閉包の本体を if の本体と読まずに出さず、外の fn に対照に置いた if true {<改行>//! d<改行>}(rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f(c: bool) {\nlet _x = 1 if c;\nfn h() {\n#![allow(unused)]\n}\nlet _y = 1 if c;\nmod q {\n#![allow(unused)]\n}\nmatch (1 if c) {\n#![allow(unused)]\n_ => {} }\n}\n}\nfn z() {\nif true {\n#![allow(unused)]\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:19: 読めない形(項目でない字句 )"$'\n'"$r1:22: std::fs::File" \
  'P185 #[cfg(any())] で外した mod の中の fn の本体の、本体の無い if(let _x = 1 if c;・match (1 if c) {。rustc 1.97.0 は拒む)は見逃し、if の本体を探すのを ; と閉じ括弧でやめて、後ろの fn h() {<改行>#![allow(unused)]<改行>}・mod q {<改行>#![allow(unused)]<改行>}・括弧の外の match の本体の先頭の #![allow(unused)](rustc 1.97.0 は受ける)を if の本体と読まずに出さず、外の fn に対照に置いた if true {<改行>#![allow(unused)]<改行>}(rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nif #[allow(unused)] {\n#![allow(unused)]\ntrue } {}\nif let _ = #[allow(unused)] {\n#![allow(unused)]\n1 } {}\nif #[allow(unused)] #[allow(unused)] {\n#![allow(unused)]\ntrue } {}\n}\n}\nfn z() {\nif [true][0] {\n#![allow(unused)]\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:17: 読めない形(項目でない字句 )"$'\n'"$r1:20: std::fs::File" \
  'P186 #[cfg(any())] で外した mod の中の fn の本体の、if の条件の属性の直後のブロックの先頭の内側の属性(if #[allow(unused)] {<改行>#![allow(unused)]<改行>true } {}・if let _ = #[allow(unused)] {<改行>#![allow(unused)]<改行>1 } {}・属性を 2 つ重ねた同じ形)(rustc 1.97.0 は受ける)は、属性を閉じる ] を被演算子の終わりと読まず、属性の直後のブロックを if の本体と読まずに出さず、外の fn に対照に置いた添字を閉じる ] の後ろの if の本体(if [true][0] {<改行>#![allow(unused)]<改行>}。rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nreturn\n#[allow(unused)]\n/** d */\n1;\nloop { break\n#[allow(unused)]\n/** d */\n1; }\nlet _ = 0..\n#[allow(unused)]\n/** d */\n2;\n}\n}\nfn z() {\nreturn\n/** d */\n#[allow(unused)]\n1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: std::fs::File" \
  'P187 #[cfg(any())] で外した mod の中の fn の本体の、値を省ける位置(return・break・..)の後ろの属性に続く外側の doc コメント(return<改行>#[allow(unused)]<改行>/** d */<改行>1;・loop { break<改行>#[allow(unused)]<改行>/** d */<改行>1; }・let _ = 0..<改行>#[allow(unused)]<改行>/** d */<改行>2;)(rustc 1.97.0 は受ける)は、並びの先頭が属性なので doc コメントだけの前の字句の一覧を当てずに出さず、外の fn に対照に置いた doc コメントと属性を入れ替えた return<改行>/** d */<改行>#[allow(unused)]<改行>1;(rustc 1.97.0 は拒む)の並びの最後の属性の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nlet _b = (\n/// d\n1, 2);\nlet _c = [\n#[allow(unused)]\n1, 2];\nlet _d: [u8;\n#[allow(unused)]\n3] = a;\nlet _e = &\n#[allow(unused)]\nx;\nlet _f = &&\n#[allow(unused)]\nx;\nlet _g = *\n#[allow(unused)]\nx;\nlet _h = S {\n#[allow(unused)]\na: 1 };\nlet S {\n#[allow(unused)]\na, .. } = s;\nlet _i = match e {\n#[allow(unused)]\nE::A(n) => n, _ => 0 };\nlet _j = match e {\n#[allow(unused)]\n| E::C => 0, _ => 1 };\nlet _k = |\n#[allow(unused)]\nx: u8| x;\nlet _l = |\n/// d\nx: u8| x;\nlet _m: fn(\n#[allow(unused)]\nu8) = h;\nlet _n: fn(\n/// d\nu8) = h;\nlet _o: fn(\n#[allow(unused)]\nx: u8) = h;\nlet _p = '\''l: loop { break '\''l\n#[allow(unused)]\n1 };\nlet _r = f::<{\n#[allow(unused)]\n1 }>();\nif\n#[allow(unused)]\nlet Some(_s) = o {}\nfor _t in\n#[allow(unused)]\ny {}\nlet Some(_u) =\n#[allow(unused)]\no else { return };\nmatch\n#[allow(unused)]\nx { _ => {} }\nlet _v =\n#[allow(unused)]\n'\''l: loop { break '\''l 1 };\n}\n}\nfn z() {\nlet _y:\n/// z\nu8 = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:74: 読めない形(項目でない字句 )"$'\n'"$r1:77: std::fs::File" \
  'P188 #[cfg(any())] で外した mod の中の fn の本体の、式の頭の外側の doc コメント・外側の属性(拒む形と同じ字句 (・[・&・&&・,・| の後ろのもの)と、構造体の式・パターンのフィールドの頭・match の腕の頭・閉包と fn の型の引数の頭・break のラベルの後ろの値の頭・型の配列の長さの式の頭・if と for と match の後ろの式の頭の外側の doc コメント・外側の属性(let _b = (<改行>/// d<改行>1, 2);・let _c = [<改行>#[allow(unused)]<改行>1, 2];・let _d: [u8;<改行>#[allow(unused)]<改行>3] = a;・let _e = &<改行>#[allow(unused)]<改行>x;・let _f = &&<改行>#[allow(unused)]<改行>x;・let _g = *<改行>#[allow(unused)]<改行>x;・let _h = S {<改行>#[allow(unused)]<改行>a: 1 };・let S {<改行>#[allow(unused)]<改行>a, .. } = s;・let _i = match e {<改行>#[allow(unused)]<改行>E::A(n) => n, _ => 0 };・let _j = match e {<改行>#[allow(unused)]<改行>| E::C => 0, _ => 1 };・let _k = |<改行>#[allow(unused)]<改行>x: u8| x;・let _l = |<改行>/// d<改行>x: u8| x;・let _m: fn(<改行>#[allow(unused)]<改行>u8) = h;・let _n: fn(<改行>/// d<改行>u8) = h;・let _o: fn(<改行>#[allow(unused)]<改行>x: u8) = h;・let _p = '\''l: loop { break '\''l<改行>#[allow(unused)]<改行>1 };・let _r = f::<{<改行>#[allow(unused)]<改行>1 }>();・if<改行>#[allow(unused)]<改行>let Some(_s) = o {}・for _t in<改行>#[allow(unused)]<改行>y {}・let Some(_u) =<改行>#[allow(unused)]<改行>o else { return };・match<改行>#[allow(unused)]<改行>x { _ => {} }・let _v =<改行>#[allow(unused)]<改行>'\''l: loop { break '\''l 1 };)(rustc 1.97.0 は受ける)は出さず、外の fn に対照に置いた let _y:<改行>/// z<改行>u8 = 1;(rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nif c {}\n#[allow(unused)]\nlet _a = 1;\nmatch x {}\n/// d\nlet _b = 1;\nunsafe {}\n#[allow(unused)]\nf();\n'\''l: loop {}\n#[allow(unused)]\nf();\nm! {}\n#[allow(unused)]\nlet _c = 1;\nwhile c {}\n/// d\nlet _d = 1;\nfor _e in y {}\n#[allow(unused)]\n{}\n{}\n#[allow(unused)]\nf();\nif c {} else if d {} else {}\n#[allow(unused)]\nf();\nconst {}\n#[allow(unused)]\nf();\nlet _f = match x { A => {}\n#[allow(unused)]\nB => {} };\nlet _g = match x { A => if c {} else {}\n#[allow(unused)]\nB => {} };\nlet _h = match x { A => unsafe {}\n#[allow(unused)]\nB => {} };\nlet _i = match x { A => '\''l: {}\n/// d\nB => {} };\nlet _j = match x { A => loop {}\n#[allow(unused)]\nB => {} };\nlet _k = match x { A => match y {}\n#[allow(unused)]\nB => {} };\nx;\n#[allow(unused)]\ny;\n}\n}\nfn z() {\nlet _y = Vec::<u8>\n#[allow(unused)]\n::new();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:59: 読めない形(項目でない字句 )"$'\n'"$r1:62: std::fs::File" \
  'P189 #[cfg(any())] で外した mod の中の fn の本体の、ブロックの形の式(if・match・unsafe・ラベル付きの loop・波括弧のマクロ・while・for・ブロック・const のブロック)で終わる文の後ろと、ブロックの形の腕の体の後ろの次の文・次の腕の頭の外側の doc コメント・外側の属性(if c {}<改行>#[allow(unused)]<改行>let _a = 1;・match x {}<改行>/// d<改行>let _b = 1;・unsafe {}<改行>#[allow(unused)]<改行>f();・'\''l: loop {}<改行>#[allow(unused)]<改行>f();・m! {}<改行>#[allow(unused)]<改行>let _c = 1;・while c {}<改行>/// d<改行>let _d = 1;・for _e in y {}<改行>#[allow(unused)]<改行>{}・{}<改行>#[allow(unused)]<改行>f();・if c {} else if d {} else {}<改行>#[allow(unused)]<改行>f();・const {}<改行>#[allow(unused)]<改行>f();・let _f = match x { A => {}<改行>#[allow(unused)]<改行>B => {} };・let _g = match x { A => if c {} else {}<改行>#[allow(unused)]<改行>B => {} };・let _h = match x { A => unsafe {}<改行>#[allow(unused)]<改行>B => {} };・let _i = match x { A => '\''l: {}<改行>/// d<改行>B => {} };・let _j = match x { A => loop {}<改行>#[allow(unused)]<改行>B => {} };・let _k = match x { A => match y {}<改行>#[allow(unused)]<改行>B => {} };・x;<改行>#[allow(unused)]<改行>y;)(rustc 1.97.0 は受ける)は出さず、外の fn に対照に置いた let _y = Vec::<u8><改行>#[allow(unused)]<改行>::new();(rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nwhile let S { a } = s {\n#![allow(unused)]\n}\nfor S { a } in v {\n//! d\n}\nmatch s { S { a } => {\n#![allow(unused)]\n} }\nlet _c = async {\n#![allow(unused)]\n1 };\nlet _d = const {\n//! d\n1 };\nlet _e = unsafe {\n#![allow(unused)]\n1 };\nlet _g = (S { a: 1 }).a;\n{\n//! d\n}\nloop {\n#![allow(unused)]\nbreak }\nlet _h = |S { a }: S| {\n#![allow(unused)]\na };\nwhile x > S::C {\n#![allow(unused)]\n}\n}\n}\nfn z() {\nlet _y = S {\n//! z\na: 1 };\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:39: 読めない形(項目でない字句 )"$'\n'"$r1:42: std::fs::File" \
  'P190 #[cfg(any())] で外した mod の中の fn の本体の、構造体のパターン・構造体の式の後ろの、while let・for・match の腕・閉包の本体と、async・const・unsafe のブロック・loop の本体・ブロックの文・条件にパスを含む while の本体の先頭の内側の属性・内側の doc コメント(while let S { a } = s {<改行>#![allow(unused)]<改行>}・for S { a } in v {<改行>//! d<改行>}・match s { S { a } => {<改行>#![allow(unused)]<改行>} }・let _c = async {<改行>#![allow(unused)]<改行>1 };・let _d = const {<改行>//! d<改行>1 };・let _e = unsafe {<改行>#![allow(unused)]<改行>1 };・let _g = (S { a: 1 }).a;<改行>{<改行>//! d<改行>}・loop {<改行>#![allow(unused)]<改行>break }・let _h = |S { a }: S| {<改行>#![allow(unused)]<改行>a };・while x > S::C {<改行>#![allow(unused)]<改行>})(rustc 1.97.0 は受ける)は出さず、外の fn に対照に置いた let _y = S {<改行>//! z<改行>a: 1 };(rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() { let (_a, _b, _c, _d, _e, _f, _g, _h, _i, _j) = t; let _s = S { a: 1 }; }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'fn g() { #[allow(unused)]\nlet _x = !1; a; a; a; a; a; a; a; a; {\n#![allow(unused)]\n} }\nfn k() { let _y:\n/// d\nu8 = 1; }\npub fn h() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r2:6: 読めない形(項目でない字句 )"$'\n'"$r2:8: std::fs::File" \
  'P191 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の fn の本体を読んで拒む位置と読んだ字句の位置(タプルのパターンの要素と , の位置)と構造体の式の波括弧の位置(fn f() { let (_a, …, _j) = t; let _s = S { a: 1 }; } の 35 番目の字句)を r2 へ持ち越さず、r2 の同じ位置の文の頭の外側の属性(fn g() { #[allow(unused)]<改行>let _x = !1; …)とブロックの文の先頭の内側の属性({<改行>#![allow(unused)]<改行>}。どちらも rustc 1.97.0 は受ける)は出さず、r2 に対照に置いた let の型の頭の外側の doc コメント(fn k() { let _y:<改行>/// d<改行>u8 = 1; }。rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
printf 'const X: u8 =\n#[allow(unused)]\n1;\nstatic Y: u8 =\n#[allow(unused)]\n2;\nfn f() {\nconst D: u8 =\n#[allow(unused)]\n4;\nstatic E: u8 =\n#[allow(unused)]\n5;\ntype B =\n#[allow(unused)]\nu8;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: std::fs::File" \
  'P192 const・static の = の後ろの値の頭の外側の属性(項目の並びの段の const X: u8 =<改行>#[allow(unused)]<改行>1;・static Y: u8 =<改行>#[allow(unused)]<改行>2;・fn の本体の中の同じ形の const D・static E。rustc 1.97.0 は #[cfg(any())] で外した中で受ける)は、値が式なので出さず、同じ fn の本体に対照に置いた型の別名の type B =<改行>#[allow(unused)]<改行>u8;(rustc 1.97.0 は外した中でも拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'const X: u8 = { let _a = (\n#[allow(unused)]\n1, 2).0; _a };\nstatic Y: u8 = match 1 {\n#[allow(unused)]\n_ => 2 };\nconst Z: [u8; 2] = [\n/// d\n1, 2];\nconst V: u8 = { let _v = S {\n#[allow(unused)]\na: 1 }; _v.a };\nconst W: u8 = { let _w:\n/// z\nu8 = 1; _w };\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:14: 読めない形(項目でない字句 )"$'\n'"$r1:16: std::fs::File" \
  'P193 const・static の初期化式の中の、式の頭の外側の doc コメント・外側の属性(const X: u8 = { let _a = (<改行>#[allow(unused)]<改行>1, 2).0; _a };・static Y: u8 = match 1 {<改行>#[allow(unused)]<改行>_ => 2 };・const Z: [u8; 2] = [<改行>/// d<改行>1, 2];・構造体の式のフィールドの頭。rustc 1.97.0 は受ける)は出さず、同じファイルに対照に置いた初期化式のブロックの中の let の型の頭の外側の doc コメント(const W: u8 = { let _w:<改行>/// z<改行>u8 = 1; _w };。rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const A: u8 = 1;\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'struct A;\nfn h<\n#[allow(unused)]\nT>() {}\nfn k() { let _y:\n/// d\nu8 = 1; }\npub fn g() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r2:6: 読めない形(項目でない字句 )"$'\n'"$r2:8: std::fs::File" \
  'P194 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の const の初期化式の = の位置(const A: u8 = 1; の 5 番目の字句)を r2 へ持ち越さず、r2 の同じ位置の字句(fn h<<改行>#[allow(unused)]<改行>T>() {} の h)から初期化式と読まないので、型引数の並びの頭の外側の属性(rustc 1.97.0 は受ける)は出さず、r2 に対照に置いた let の型の頭の外側の doc コメント(fn k() { let _y:<改行>/// d<改行>u8 = 1; }。rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'struct B;\nfn a() {}\nfn b() {}\nfn c() {}\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf '#[cfg(any())]\nmod w { fn g() { match 1 {\n/// d\n..=5 => {}\n_ => {} } } }\nfn k() { let _y:\n/// d\nu8 = 1; }\npub fn h() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r2:7: 読めない形(項目でない字句 )"$'\n'"$r2:9: std::fs::File" \
  'P195 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の fn の本体の { の位置(struct B; の後ろの fn a() {}・fn b() {}・fn c() {} の 8・14・20 番目の字句)を r2 へ持ち越さず、r2 の同じ位置の match の本体の {(#[cfg(any())]<改行>mod w { fn g() { match 1 {<改行>/// d<改行>..=5 => {}<改行>_ => {} } } } の 20 番目の字句)を fn の本体と読まないので、match の腕の頭の外側の doc コメント(rustc 1.97.0 は外した中で受ける)は出さず、r2 に対照に置いた let の型の頭の外側の doc コメント(fn k() { let _y:<改行>/// d<改行>u8 = 1; }。rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nlet _a = match x { A => #[allow(unused)] {}\n#[allow(unused)]\nB => {} };\nlet _b = match x { A => #[allow(unused)] unsafe {}\n#[allow(unused)]\nB => {} };\nlet _c = match x { A => #[allow(unused)] if c {} else {}\n/// d\nB => {} };\nlet _d = match x { A => #[allow(unused)] match y {}\n#[allow(unused)]\nB => {} };\nlet _e = match x { A => #[allow(unused)] loop {}\n#[allow(unused)]\nB => {} };\nlet _f = match x { A => #[allow(unused)] '\''l: loop {}\n#[allow(unused)]\nB => {} };\nlet _g = match x { A => #[allow(unused)] '\''l: {}\n/// d\nB => {} };\nlet _h = match x { A => #[allow(unused)] while c {}\n#[allow(unused)]\nB => {} };\nlet _i = match x { A => #[allow(unused)] for _j in y {}\n#[allow(unused)]\nB => {} };\nlet _k = match x { A => #[allow(unused)] const {}\n#[allow(unused)]\nB => {} };\nlet _l = match x { A => #[allow(unused)]\n#[allow(unused)]\n{}\n#[allow(unused)]\nB => {} };\n}\n}\nfn z() {\nlet _y = Vec::<u8>\n#[allow(unused)]\n::new();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:43: 読めない形(項目でない字句 )"$'\n'"$r1:46: std::fs::File" \
  'P196 #[cfg(any())] で外した mod の中の fn の本体の、頭に外側の属性を付けたブロックの形の腕の体(ブロック・unsafe・if else・match・loop・ラベル付きの loop・ラベル付きのブロック・while・for・const のブロック・属性を 2 つ付けたブロック)の後ろで , を省いた次の腕の頭の外側の doc コメント・外側の属性(let _a = match x { A => #[allow(unused)] {}<改行>#[allow(unused)]<改行>B => {} };・let _b = match x { A => #[allow(unused)] unsafe {}<改行>#[allow(unused)]<改行>B => {} };・let _c = match x { A => #[allow(unused)] if c {} else {}<改行>/// d<改行>B => {} };・let _d = match x { A => #[allow(unused)] match y {}<改行>#[allow(unused)]<改行>B => {} };・let _e = match x { A => #[allow(unused)] loop {}<改行>#[allow(unused)]<改行>B => {} };・let _f = match x { A => #[allow(unused)] '\''l: loop {}<改行>#[allow(unused)]<改行>B => {} };・let _g = match x { A => #[allow(unused)] '\''l: {}<改行>/// d<改行>B => {} };・let _h = match x { A => #[allow(unused)] while c {}<改行>#[allow(unused)]<改行>B => {} };・let _i = match x { A => #[allow(unused)] for _j in y {}<改行>#[allow(unused)]<改行>B => {} };・let _k = match x { A => #[allow(unused)] const {}<改行>#[allow(unused)]<改行>B => {} };・let _l = match x { A => #[allow(unused)]<改行>#[allow(unused)]<改行>{}<改行>#[allow(unused)]<改行>B => {} };)(rustc 1.97.0 は受ける)は、腕の体の頭の属性を飛ばしてブロックの形で始まる腕と読むので出さず、外の fn に対照に置いた let _y = Vec::<u8><改行>#[allow(unused)]<改行>::new();(rustc 1.97.0 は拒む)の行と、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '#[cfg(any())]\nmod m {\nconst X: () = match x { A => #[allow(unused)] {}\n#[allow(unused)]\nB => {} };\nstruct S([u8; match x { A => #[allow(unused)] {}\n#[allow(unused)]\nB => 1 }]);\nenum E { V = match x { A => #[allow(unused)] {}\n#[allow(unused)]\nB => 1 } }\ntrait T { fn t(x: [u8; match x { A => #[allow(unused)] {}\n#[allow(unused)]\nB => 1 }]); }\nfn h() -> [u8; match x { A => #[allow(unused)] {}\n#[allow(unused)]\nB => 1 }] { loop {} }\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:19: std::fs::File" \
  'P197 #[cfg(any())] で外した mod の中の、項目の見出しの中の式(const の初期化式・タプルの struct のフィールドの型の配列の長さ・enum の判別値・trait の fn の引数の型の配列の長さ・fn の戻り値の型の配列の長さ)の match の、頭に外側の属性を付けたブロックの腕の体の後ろで , を省いた次の腕(const X: () = match x { A => #[allow(unused)] {}<改行>#[allow(unused)]<改行>B => {} };・struct S([u8; match x { A => #[allow(unused)] {}<改行>#[allow(unused)]<改行>B => 1 }]);・enum E { V = match x { A => #[allow(unused)] {}<改行>#[allow(unused)]<改行>B => 1 } }・trait T { fn t(x: [u8; match x { A => #[allow(unused)] {}<改行>#[allow(unused)]<改行>B => 1 }]); }・fn h() -> [u8; match x { A => #[allow(unused)] {}<改行>#[allow(unused)]<改行>B => 1 }] { loop {} })(rustc 1.97.0 は受ける)は、見出しを読む関数も腕の体の頭の属性を飛ばしてブロックの形で始まる腕と読むので、見出しの字句を項目でない字句として出さず、対照の行と最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub struct T(pub String);\npub struct U;\npub struct V();\npub struct W(pub (String));\nfn f(a: Vec<u8,>, b: (u8,), c: (), d: Vec<>) {}\nfn f<'\''a:, T: Send +>(a: impl Iterator<Item: >, b: impl Send +) where for<'\''b> &'\''b u8: {}\npub trait Tr { type A:; }\nfn f(S { a: _ }: S, S { b, .. }: S, S(..): S, (c, ..): S, S { d: 1.. }: S) {}\nfn f(a: [u8; { return }], b: [u8; { 1.. }], c: [u8; { .. }], d: [u8; { if true {} }], e: [u8; { match 1 {} }]) {}\nfn f(a: [u8; { let g = |a| a; (|b| b)(1) }]) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:11: std::fs::File" \
  'P198 括弧の閉じの直前で型・パターン・式を書かずに終わる、rustc 1.97.0 が #[cfg(any())] で外した中で受ける形(可視性の後ろに型を置いたタプルのフィールド pub struct T(pub String);・ユニット構造体・空のタプル構造体・可視性の括弧と読まない pub (String)・末尾の , と空の <> と ()・空の境界の '\''a: と T: Send + と Item: と impl Send + と where 句の &'\''b u8:・関連型の空の境界 type A:;・パターンの S { a: _ }・S { b, .. }・S(..)・(c, ..)・範囲の 1..・型の配列の長さのブロックの return・1..・..・if true {}・match 1 {} と、閉包の |a| a・(|b| b)(1))は、欠けと読まずに対照の 1 行と最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f(a: [u8; { for x in y {} 1 }], b: [u8; { while let Some(x) = y {} 1 }], c: [u8; { if let Some(x) = y { 1 } else { 2 } }]) {}\nfn f(a: [u8; { (|| -> u8 { 1 })() }], b: [u8; |a: u8, b| a], c: [u8; || 1], d: [u8; { let g = |a, b| a; 1 }]) {}\nfn f<T: ?Sized + for<'\''a> Fn(&'\''a u8)>(a: &dyn for<'\''a> Fn(&'\''a u8), b: impl for<'\''a> Fn(&'\''a u8), c: Box<dyn ?Sized + Send>) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P199 括弧の閉じの直前まで let・for・クロージャ・境界を書き終える、rustc 1.97.0 が #[cfg(any())] で外した中で受ける形(型の配列の長さの for x in y {}・while let と if let の = の後ろの式・戻り値の型と本体を持つクロージャ・型と | で閉じたクロージャの引数・本体だけのクロージャ・?Sized と for<'\''a> の後ろにトレイトのパスを置いた境界・dyn と impl の for<'\''a> Fn・dyn ?Sized + Send)は、見出しの欠けとして出さず、対照と最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'fn f(S { a: 1.. }: S, S { b: 1..=2 }: S, S { c: ..=5 }: S, S { d: -5..=-1 }: S, S { e: '\''a'\''..='\''z'\'' }: S, S { f: X::A..=X::B }: S) {}\nfn f(S { a: ref x }: S, S { b: mut x }: S, S { c: ref mut x }: S, S { ref d, mut e, ref mut g }: S, (ref y, mut z): S, [ref p, mut q]: S, S(ref mut r): S) {}\nfn f(S { a: &mut x }: S, S { b: & mut x }: S, S { c: &&mut x }: S, S { d: &ref x }: S, (x @ 1..=5): S, (ref y @ ..=5): S, [z @ .., 1..=2]: S) {}\nfn f(a: [u8; { let (ref x, mut y) = s; match s { 1..=5 | ..=0 => 1, (1..) => 2, S { a: ref mut b, .. } => 3, _ => 4 } }]) {}\nconst A: u8 = { let (mut x) = s; let (ref y @ 1..=5) = s; 1 };\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line"$'\n'"$r1:6: std::fs::File" \
  'P200 パターンの範囲・ref・mut・&mut・@ を括弧の閉じの直前まで書き終える、rustc 1.97.0 が #[cfg(any())] で外した中で受ける形(右辺の無い 1..・1..=2・..=5・-5..=-1・'\''a'\''..='\''z'\''・X::A..=X::B、ref x・mut x・ref mut x と省略形の ref d・mut e・ref mut g、&mut x・& mut x・&&mut x・&ref x、x @ 1..=5・ref y @ ..=5・z @ ..、型の配列の長さのブロックの let と match の腕、const の初期化式の let)は、パターンの欠けとして出さず、対照と最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
pub fn f<#[cfg(all())] 'a>() {}
pub struct S<#[cfg(all())] 'b>(pub &'b ());
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$control_line"$'\n'"$r1:3: std::fs::File" \
  "P201 ライフタイムの型引数の名前の位置の外側の属性(pub fn f<#[cfg(all())] 'a>() {}<改行>pub struct S<#[cfg(all())] 'b>(pub &'b ());。rustc 1.97.0 は受ける)は、属性の中の all・cfg を名前として出さず、最後の行の -> std::fs::File だけを出す" \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_case <<'RS' || exit 1
fn f<_>() {}
fn k<r#Self>() {}
fn h<#[a] T>() {}
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$control_line"$'\n'"$r1:4: std::fs::File" \
  'P202 照らさない fn の、名前に取れない識別子(_・r#Self)を名前の位置に置いた型引数と、属性の付いた型引数(fn f<_>() {}<改行>fn k<r#Self>() {}<改行>fn h<#[a] T>() {}。rustc 1.97.0 は f と k を #[cfg(any())] で外した中でも拒み、h を外した中で受ける)は、読めない形(名前の無い型引数)も型引数も出さず、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

# 落とす

place_tree || exit 1
place_case <<<'pub fn list(p: &Path) -> Option<ReadDir> { loop {} }' || exit 1
run_case deny "$r1:1: ReadDir" 'D1 pub な fn の -> Option<ReadDir> は ReadDir を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn paths() -> impl Iterator<Item = PathBuf> { std::iter::empty() }' || exit 1
run_case deny "$r1:1: impl Iterator" 'D2 -> impl Iterator<Item = PathBuf> は impl Iterator の 1 行だけを出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn each(f: &mut dyn FnMut()) {}' || exit 1
run_case deny "$r1:1: dyn FnMut" 'D3 pub fn each(f: &mut dyn FnMut()) は dyn FnMut の 1 行だけを出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn each<F: FnOnce(DirEntry)>(f: F) {}' || exit 1
run_case deny "$r1:1: 型引数 F"$'\n'"$r1:1: FnOnce"$'\n'"$r1:1: DirEntry" \
  'D4 <F: FnOnce(DirEntry)> は 型引数 F・FnOnce・DirEntry を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub type Handle = std::fs::File;' || exit 1
run_case deny "$r1:1: std::fs::File" 'D5 pub type Handle = std::fs::File; は std::fs::File を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct Handle { pub file: File }' || exit 1
run_case deny "$r1:1: File" 'D6 pub な struct の pub なフィールドの File を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl Iterator for CodebaseError { type Item = DirEntry; fn next(&mut self) -> Option<Self::Item> { None } }' || exit 1
run_case deny "$r1:1: DirEntry" 'D7 impl の関連型 type Item = DirEntry; を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl Deref for CodebaseError { type Target = ReadDir; fn deref(&self) -> &Self::Target { loop {} } }' || exit 1
run_case deny "$r1:1: ReadDir" 'D8 impl Deref の type Target = ReadDir; を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn list(
    root: &Path,
) -> Option<ReadDir> {
    loop {}
}
RS
run_case deny "$r1:3: ReadDir" 'D9 複数行のシグネチャの 3 行目の ReadDir を、その行で出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn into<T>(t: T) where T: Into<File> {}' || exit 1
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: Into"$'\n'"$r1:1: File" \
  'D10 pub fn into<T>(t: T) where T: Into<File> は 型引数 T・Into・File を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn callback() -> fn() { loop {} }' || exit 1
run_case deny "$r1:1: fn" 'D11 fn ポインタ(-> fn())を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub(crate) fn list() -> ReadDir { loop {} }' || exit 1
run_case deny "$r1:1: ReadDir" 'D12 pub(crate) fn の戻り値も照らす' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub enum Opened { Handle(File) }' || exit 1
run_case deny "$r1:1: File" 'D13 pub な enum のバリアントのフィールドの File を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'use std::fs::File as Path;' || exit 1
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 Path" \
  'D14 use std::fs::File as Path; は 許可表と違うパスへ結んだ名前 Path を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub use std::fs::File;' || exit 1
run_case deny "$r1:1: File" 'D15 pub use std::fs::File; は File を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub use self::fs::File as Handle;' || exit 1
run_case deny "$r1:1: File" 'D16 self:: を通した pub use(pub use self::fs::File as Handle;)は File を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'type Handle = std::fs::File;' || exit 1
run_case deny "$r1:1: std::fs::File" 'D17 private な type の右辺の std::fs::File を出す' run_with_root "$tree"

place_tree || exit 1
printf 'pub mod a;\n' >>"$infrastructure/src/driver.rs"
place_file_under "$infrastructure/src/driver" a.rs <<<'pub mod b;' || exit 1
place_file_under "$infrastructure/src/driver" a/b.rs <<<'pub fn list() -> ReadDir { loop {} }' || exit 1
run_case deny 'crates/infrastructure/src/driver/a/b.rs:1: ReadDir' 'D18 深いファイル(driver/a/b.rs)の公開 API も照らす' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn a() -> String { let s = "}"; let r = r#"}"#; /* } */ s.to_string() } // }
pub fn b() -> ReadDir { loop {} }
RS
run_case deny "$r1:2: ReadDir" \
  'D19 文字列・raw 文字列・ブロックコメント・行末コメントの中の波括弧で項目を終えず、後ろの -> ReadDir を出す' run_with_root "$tree"

place_tree || exit 1
printf 'pub fn a<File>() {}\npub fn b() -> File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 型引数 File"$'\n'"$r1:2: File" \
  'D20 前の項目の型引数(pub fn a<File>)を次の項目へ持ち越さず、型引数 File と次の項目の File を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl<T: Read> CodebaseError {}
impl From<CodebaseError> for std::fs::File { fn from(e: CodebaseError) -> Self { loop {} } }
RS
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: Read"$'\n'"$r1:2: std::fs::File" \
  'D21 impl の境界(impl<T: Read>)と self の型(impl From<CodebaseError> for std::fs::File)を照らし、型引数 T も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub trait Opened { fn opened(&self) -> ReadDir; }' || exit 1
run_case deny "$r1:1: ReadDir" 'D22 pub な trait のメソッドの戻り値の ReadDir を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { fn list(&self) -> ReadDir { loop {} } }' || exit 1
run_case deny "$r1:1: ReadDir" 'D23 impl の中の pub でない fn の戻り値も照らす' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub static HANDLE: Option<File> = None;' || exit 1
run_case deny "$r1:1: File" 'D24 pub static の型の File を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'mod tests;' || exit 1
run_case deny "$r1:1: cfg(test) の無い、テストのパスに当たる mod" \
  'D25 #[cfg(test)] の無い mod tests; を出す' run_with_root "$tree"

place_tree || exit 1
printf 'mod inner {\n    pub fn list() -> ReadDir { loop {} }\n}\n' | place_case || exit 1
run_case deny "$r1:2: ReadDir" 'D26 inline の mod の中の pub な fn も照らす' run_with_root "$tree"

place_tree || exit 1
printf 'pub const fn a() -> Option<std::fs::ReadDir> { None }\npub async fn b() -> Option<PathBuf> { None }\n' |
  place_case || exit 1
run_case deny "$r1:1: std::fs::ReadDir"$'\n'"$r1:2: impl Future" \
  'D27 pub const fn の戻り値を照らし、pub async fn は impl Future を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
const _: () = { impl Iterator for Entries { type Item = std::fs::DirEntry; fn next(&mut self) -> Option<Self::Item> { None } } };
RS
run_case deny "$r1:1: 読めない形(項目の並びの外の impl)" \
  'D28 const _ の初期化式の中の impl は 読めない形(項目の並びの外の impl)を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Opened<T: 'static> { fn opened(&self) -> Option<T> { None } }
impl Opened<std::fs::File> for CodebaseError {}
RS
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:2: std::fs::File" \
  'D29 trait の型引数の宣言(型引数 T)と、impl の trait のパスの型引数(std::fs::File)を出し、trait の名前 Opened は出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub use std::fs::*;' || exit 1
run_case deny "$r1:1: *" 'D30 pub use std::fs::*; は * を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub use std::fs::{File, ReadDir};' || exit 1
run_case deny "$r1:1: File"$'\n'"$r1:1: ReadDir" 'D31 pub use std::fs::{File, ReadDir}; は File と ReadDir の 2 行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub use std::fs;' || exit 1
run_case deny "$r1:1: fs" 'D32 pub use std::fs; は fs を出す(小文字の名前も照らす)' run_with_root "$tree"

place_tree || exit 1
printf '#[cfg(any(test, feature = "x"))]\nmod tests;\n' | place_case || exit 1
run_case deny "$r1:2: cfg(test) の無い、テストのパスに当たる mod" \
  'D33 #[cfg(any(test, feature = "x"))] mod tests; は #[cfg(test)] と数えず、mod の行を出す' run_with_root "$tree"

place_tree || exit 1
printf 'pub mod tests {\n    pub mod list;\n}\n' | place_case || exit 1
place_file_under "$infrastructure/src/driver" r1/tests/list.rs <<<'pub fn entries_of(p: &Path) -> std::io::Result<std::fs::ReadDir> { loop {} }' || exit 1
run_case deny "$r1:1: cfg(test) の無い、テストのパスに当たる mod"$'\n'"$r1:2: cfg(test) の無い、テストのパスに当たる mod" \
  'D34 #[cfg(test)] の無い pub mod tests { pub mod list; } は、inline の mod tests と、取り込む mod list の両方の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Waits {
    async fn wait(&self);
}
impl Waits for CodebaseError {
    async fn wait(&self) {}
}
RS
run_case deny "$r1:2: impl Future"$'\n'"$r1:5: impl Future" \
  'D35 pub な trait の中と trait impl の中の async fn は、それぞれの行に impl Future を出す' run_with_root "$tree"

place_tree || exit 1
printf 'use std::fs::File as r#gen;\npub fn opened(path: &Path) -> Option<r#gen> { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: r#gen" 'D36 キーワードの生の識別子(r#gen)は r# のまま名前として照らし、r#gen を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn opened(path: &Path) -> std::thread::Result<()> { loop {} }' || exit 1
run_case deny "$r1:1: std::thread::Result" \
  'D37 綴りを :: でつないだパス全体で照らし、-> std::thread::Result<()> は std::thread::Result を出す' run_with_root "$tree"

place_tree || exit 1
printf 'use std::thread::Result;\npub fn opened() -> Result<()> { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 Result" \
  'D38 use std::thread::Result; は、use の行に 許可表と違うパスへ結んだ名前 Result を出す' run_with_root "$tree"

place_tree || exit 1
printf 'use std::thread::*;\npub fn opened() -> Result<()> { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: *" 'D39 private な use std::thread::*; も * を出す' run_with_root "$tree"

place_tree || exit 1
printf 'use std::thread as io;\npub fn opened() -> io::ErrorKind { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 io" \
  'D40 use std::thread as io; は 許可表と違うパスへ結んだ名前 io を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::path::Path;
struct Result(pub std::fs::ReadDir);
pub fn entries_of(p: &Path) -> Option<Result> { loop {} }
RS
run_case deny "$r1:2: 許可表の名前を定義した項目 Result" \
  'D41 struct Result(..) は 許可表の名前を定義した項目 Result を出す' run_with_root "$tree"

place_tree || exit 1
printf 'mod io { pub use std::thread::Result; }\npub fn opened() -> io::ErrorKind { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 許可表の名前を定義した項目 io"$'\n'"$r1:1: 許可表と違うパスへ結んだ名前 Result" \
  'D42 mod io { pub use std::thread::Result; } は 許可表の名前を定義した項目 io と 許可表と違うパスへ結んだ名前 Result を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct CodebaseError { payload: std::sync::PoisonError<Box<dyn std::io::Read>> }' || exit 1
run_case deny "$r1:1: std::sync::PoisonError"$'\n'"$r1:1: Box"$'\n'"$r1:1: dyn std::io::Read" \
  'D43 driver の名前(CodebaseError)の private なフィールドも照らし、std::sync::PoisonError・Box・dyn std::io::Read を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"pub fn opened<T: 'static>() -> Option<T> { None }" || exit 1
run_case deny "$r1:1: 型引数 T" "D44 pub fn opened<T: 'static>() -> Option<T> は 型引数 T だけを出す" run_with_root "$tree"

place_tree || exit 1
printf 'impl<T> CodebaseError { pub fn put(&self, t: T) {} }\npub fn b() -> T { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:2: T" \
  'D45 impl の型引数は中の項目から見えるので impl の中の T は出さず、impl の外の T は出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(p: &other::Path) {}' || exit 1
run_case deny "$r1:1: other::Path" 'D46 許可表の綴り(Path)を後ろに持つ別のパス(other::Path)を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<const N: usize>() -> [u8; N] { loop {} }' || exit 1
run_case deny "$r1:1: 型引数 N"$'\n'"$r1:1: usize"$'\n'"$r1:1: u8" \
  'D47 const 引数(pub fn f<const N: usize>)は 型引数 N を出し、usize と u8 も出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Opened {
    fn opened() -> Self;
}
impl Opened for (std::fs::File, [u8; { let _ = stringify!(for); 1 }]) {
    fn opened() -> Self {
        loop {}
    }
}
RS
run_case deny "$r1:4: std::fs::File"$'\n'"$r1:4: u8"$'\n'"$r1:4: _"$'\n'"$r1:4: 読めない形(型の位置のマクロ)" \
  'D48 self の型の中の for の字句([u8; { let _ = stringify!(for); 1 }])を trait と self の型の区切りと取り違えず、self の型を丸ごと照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod std { pub use ::std::thread as io; }\nuse std::io;\npub fn f() -> io::ErrorKind { loop {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs"
printf 'use crate::fake as std;\nuse std::io;\npub fn g() -> io::ErrorKind { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:1: 許可表の名前を定義した項目 std"$'\n'"$r1:1: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:1: thread"$'\n'"crates/infrastructure/src/driver/r2.rs:1: 許可表と違うパスへ結んだ名前 std" \
  'D49 結ぶものに書いたパスの最初の段(std)を結び直す mod std { … } と use crate::fake as std; を出し、mod std の中の pub use ::std::thread as io; は 許可表と違うパスへ結んだ名前 io に加えて葉の thread も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct Hide<F: Fn()> { f: F }\nuse std::thread::Result;\npub fn opened() -> Result<()> { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 Result" \
  'D50 型引数の境界の括弧(struct Hide<F: Fn()>)の後ろの use std::thread::Result; に 許可表と違うパスへ結んだ名前 Result を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
struct Hide<const N: usize = { (1 < 2) as usize }>;
use std::thread::Result;
pub fn opened() -> Result<()> { loop {} }
const _BALANCE: bool = 1 > 0;
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 Result" \
  'D51 型引数の既定値の { (1 < 2) as usize } の中の < を型引数の開きと数えず、後ろの use std::thread::Result; に 許可表と違うパスへ結んだ名前 Result を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl<T> Tr<{ 1 < 2 }> for std::fs::File {}' || exit 1
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: std::fs::File" \
  'D52 trait のパスの型引数の { 1 < 2 } を impl の本体と取り違えず、型引数 T と self の型の std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'enum Path { A(std::fs::File) }\npub fn f(p: &Path) {}\n' | place_case || exit 1
run_case deny "$r1:1: 許可表の名前を定義した項目 Path" \
  'D53 private な enum Path { A(std::fs::File) } は 許可表の名前を定義した項目 Path を出す' run_with_root "$tree"

place_tree || exit 1
printf 'trait Result { fn f(&self) -> std::fs::File; }\npub fn f(e: &dyn Result) {}\n' | place_case || exit 1
run_case deny "$r1:1: 許可表の名前を定義した項目 Result"$'\n'"$r1:2: dyn Result" \
  'D54 private な trait Result { fn f(&self) -> std::fs::File; } は 許可表の名前を定義した項目 Result を出す' run_with_root "$tree"

place_tree || exit 1
printf 'mod inner {\n    struct Path(std::fs::File);\n    pub fn f(p: &Path) {}\n}\n' | place_case || exit 1
run_case deny "$r1:2: 許可表の名前を定義した項目 Path" \
  'D55 inline の mod の中の struct Path(std::fs::File); は 許可表の名前を定義した項目 Path を出す' run_with_root "$tree"

place_tree || exit 1
printf 'use crate::fake::io::{self};\npub fn f() -> io::ErrorKind { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 io" \
  'D56 use crate::fake::io::{self}; は self の前の段 io を結んだとして 許可表と違うパスへ結んだ名前 io を出す' run_with_root "$tree"

place_tree || exit 1
printf '#[cfg(test)]\nfn helper() {}\nmod tests;\n' | place_case || exit 1
run_case deny "$r1:3: cfg(test) の無い、テストのパスに当たる mod" \
  'D57 前の項目(fn helper() {})の #[cfg(test)] を次の mod tests; へ持ち越さず、mod の行を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn a() -> String { "\"{".to_string() }
pub fn b() -> std::fs::ReadDir { loop {} }
RS
run_case deny "$r1:2: std::fs::ReadDir" \
  'D58 文字列の中の \" で文字列を終えず("\"{")、後ろの -> std::fs::ReadDir を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn a() -> String { r#"a"{"#.to_string() }
pub fn b() -> std::fs::ReadDir { loop {} }
RS
run_case deny "$r1:2: std::fs::ReadDir" \
  'D59 raw 文字列の中の " で raw 文字列を終えず(r#"a"{"#)、後ろの -> std::fs::ReadDir を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn a() {} /* /* */ { */
pub fn b() -> std::fs::ReadDir { loop {} }
RS
run_case deny "$r1:2: std::fs::ReadDir" \
  'D60 入れ子のブロックコメントを内側の */ で終えず(/* /* */ { */)、後ろの -> std::fs::ReadDir を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn a() -> String { "
{".to_string() }
pub fn b() -> std::fs::ReadDir { loop {} }
RS
run_case deny "$r1:3: std::fs::ReadDir" \
  'D61 複数行にまたがる文字列の 2 行目を文字列の中として読み、後ろの -> std::fs::ReadDir を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn a() -> String { r"
{".to_string() }
pub fn b() -> std::fs::ReadDir { loop {} }
RS
run_case deny "$r1:3: std::fs::ReadDir" \
  'D62 複数行にまたがる raw 文字列の 2 行目を raw 文字列の中として読み、後ろの -> std::fs::ReadDir を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn a() {} /*
{ */
pub fn b() -> std::fs::ReadDir { loop {} }
RS
run_case deny "$r1:3: std::fs::ReadDir" \
  'D63 複数行にまたがるブロックコメントの 2 行目をコメントの中として読み、後ろの -> std::fs::ReadDir を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl Holder {}' || exit 1
run_case deny "$r1:1: Holder" 'D64 trait でない impl の self の型(impl Holder {})の Holder を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct Opened { pub value: Result<String, std::fs::File> }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D65 pub なフィールドの型の <…> の中の , でフィールドを区切らず、Result<String, std::fs::File> の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct Opened(pub Result<String, std::fs::File>);' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D66 タプルの struct の pub なフィールドの Result<String, std::fs::File> の std::fs::File を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct Opened(pub (String, std::fs::File));' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D67 pub の後ろの ( が可視性の範囲でなければ(pub (String, std::fs::File))飛ばさず、タプルの型の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct Opened(pub(crate) std::fs::File, pub(in crate::driver) std::fs::File);' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: std::fs::File" \
  'D68 可視性の範囲(pub(crate) と pub(in crate::driver))を飛ばし、それぞれのフィールドの std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn config_text(path: &Path) -> io::Result<String> {
    let reader: Box<dyn std::io::Read + Send + Sync> = Box::new(std::io::empty());
    Err(io::Error::other(std::sync::PoisonError::new(reader)))
}
RS
run_case deny "$r1:1: io::Result" \
  'D69 -> io::Result<String> は、型を消して入れた値(io::Error::other(PoisonError::new(reader)))を運べる io::Result を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn paths_of(root: &Path) -> Result<Vec<PathBuf>, CodebaseError> {
    let reader: Box<dyn std::io::Read + Send> = Box::new(std::io::empty());
    let cause = io::Error::other(std::sync::PoisonError::new(std::sync::Mutex::new(reader)));
    Err(CodebaseError::DirectoryUnreadable { directory: root.to_path_buf(), cause })
}
pub enum CodebaseError {
    DirectoryUnreadable { directory: PathBuf, cause: io::Error },
}
RS
run_case deny "$r1:7: io::Error" \
  'D70 driver の名前(CodebaseError)のフィールドの io::Error は、型を消して入れた値(io::Error::other(PoisonError::new(Mutex::new(reader))))を運べるので出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::error::Error;
impl Error for CodebaseError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        None
    }
}
RS
run_case deny "$r1:3: dyn Error" \
  'D71 driver の名前(CodebaseError)の impl Error の source() の dyn Error は、中身を任意の型で運べるので出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(t: impl FnOnce(std::fs::File)) {}\npub fn g(t: impl FnOnce() -> std::fs::File) {}\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:2: std::fs::File" \
  'D72 許可表の impl FnOnce の括弧の中(impl FnOnce(std::fs::File))と -> の後ろ(impl FnOnce() -> std::fs::File)の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: &&std::fs::File) {}' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D73 参照の参照の型(&&std::fs::File)の && を 1 字句に読んでも、後ろの std::fs::File を出す' run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Foo<{ 1 }> { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: Foo"$'\n'"$r1:2: std::fs::File" \
  'D74 戻り値の型の <…> の中の { 1 }(pub fn f() -> Foo<{ 1 }> { loop {} })を本体の開きと読まず、Foo を出して次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() where Foo<{ 1 }>: Sized { loop {} }' || exit 1
run_case deny "$r1:1: Foo"$'\n'"$r1:1: Sized" \
  'D75 fn の where 句の <…> の中の { 1 }(pub fn f() where Foo<{ 1 }>: Sized { loop {} })を本体の開きと読まず、Foo と Sized だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub trait Opened { fn opened() -> Foo<{ 1 }>; fn g() -> std::fs::File; }' || exit 1
run_case deny "$r1:1: Foo"$'\n'"$r1:1: std::fs::File" \
  'D76 trait の中の本体の無い fn の戻り値の型の <…> の中の { 1 }(fn opened() -> Foo<{ 1 }>;)を本体と読まず、; で読み終えて Foo と次の fn の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct Opened where Foo<{ 1 }>: Sized { pub value: u8 }' || exit 1
run_case deny "$r1:1: Foo"$'\n'"$r1:1: Sized"$'\n'"$r1:1: u8" \
  'D77 struct の where 句の <…> の中の { 1 }(pub struct Opened where Foo<{ 1 }>: Sized { pub value: u8 })をフィールドの開きと読まず、Foo・Sized・u8 だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub enum Opened where Foo<{ 1 }>: Sized { A }' || exit 1
run_case deny "$r1:1: Foo"$'\n'"$r1:1: Sized" \
  'D78 enum の where 句の <…> の中の { 1 }(pub enum Opened where Foo<{ 1 }>: Sized { A })をバリアントの開きと読まず、Foo と Sized だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub trait Opened: Foo<{ 1 }> {}' || exit 1
run_case deny "$r1:1: Foo" \
  'D79 trait の境界の <…> の中の { 1 }(pub trait Opened: Foo<{ 1 }> {})を項目の並びの開きと読まず、Foo だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub const B: bool = 1 < 2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: bool"$'\n'"$r1:2: std::fs::File" \
  'D80 const の初期化式(1 < 2)の < を <…> の開きと読まず、次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub union Opened where Foo<{ 1 }>: Sized { pub value: u8 }' || exit 1
run_case deny "$r1:1: Foo"$'\n'"$r1:1: Sized"$'\n'"$r1:1: u8" \
  'D81 union の where 句の <…> の中の { 1 }(pub union Opened where Foo<{ 1 }>: Sized { pub value: u8 })をフィールドの開きと読まず、Foo・Sized・u8 だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() where Foo<u8>: Sized, Bar<{ 2 }>: Sized { loop {} }' || exit 1
run_case deny "$r1:1: Bar"$'\n'"$r1:1: Foo"$'\n'"$r1:1: Sized"$'\n'"$r1:1: Sized"$'\n'"$r1:1: u8" \
  'D82 見出しの 2 つ目の <…> の中の { 2 }(where Foo<u8>: Sized, Bar<{ 2 }>: Sized)も本体の開きと読まず、Bar・Foo・Sized・Sized・u8 だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Foo<Bar<{ 1 }>> { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: Bar"$'\n'"$r1:1: Foo"$'\n'"$r1:2: std::fs::File" \
  'D83 入れ子の <…> の中の { 1 }(pub fn f() -> Foo<Bar<{ 1 }>> { loop {} })を本体の開きと読まず、Bar と Foo を出して次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub const C: Option<Box<dyn Iterator<Item = std::fs::File>>> = None;' || exit 1
run_case deny "$r1:1: Box"$'\n'"$r1:1: dyn Iterator"$'\n'"$r1:1: std::fs::File" \
  'D84 pub const の型の <…> の中の =(Iterator<Item = std::fs::File>)で型を読み終えず、std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub static C: Option<Box<dyn Iterator<Item = std::fs::File>>> = None;' || exit 1
run_case deny "$r1:1: Box"$'\n'"$r1:1: dyn Iterator"$'\n'"$r1:1: std::fs::File" \
  'D85 pub static の型の <…> の中の =(Iterator<Item = std::fs::File>)で型を読み終えず、std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { pub const C: Option<Box<dyn Iterator<Item = std::fs::File>>> = None; }' || exit 1
run_case deny "$r1:1: Box"$'\n'"$r1:1: dyn Iterator"$'\n'"$r1:1: std::fs::File" \
  'D86 impl の関連 const の型の <…> の中の =(Iterator<Item = std::fs::File>)で型を読み終えず、std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub trait Opened { const C: Option<Box<dyn Iterator<Item = std::fs::File>>>; }' || exit 1
run_case deny "$r1:1: Box"$'\n'"$r1:1: dyn Iterator"$'\n'"$r1:1: std::fs::File" \
  'D87 trait の関連 const の型の <…> の中の =(Iterator<Item = std::fs::File>)で型を読み終えず、std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() -> Foo<{ 1 }> { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: std::fs::File" \
  'D88 pub でない fn の戻り値の型の <…> の中の { 1 }(fn f() -> Foo<{ 1 }> { loop {} })を本体の開きと読まず、次の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S where Foo<{ 1 }>: Sized { a: u8 }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: std::fs::File" \
  'D89 pub でない struct の where 句の <…> の中の { 1 }(struct S where Foo<{ 1 }>: Sized { a: u8 })をフィールドの開きと読まず、次の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: [std::fs::File; (M != 0) as usize], y: std::fs::ReadDir) {}' || exit 1
run_case deny "$r1:1: M"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:1: std::fs::ReadDir"$'\n'"$r1:1: usize" \
  'D90 配列の長さの比較(M != 0)の != の ! をマクロの ! と読まず、M と後ろの引数の std::fs::ReadDir も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: impl ::m::T) {}' || exit 1
run_case deny "$r1:1: impl ::m::T" \
  'D91 :: で始まるパスの impl(pub fn f(x: impl ::m::T))は、先頭の :: を含めたパス全体の impl ::m::T の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: &dyn ::m::T) {}' || exit 1
run_case deny "$r1:1: dyn ::m::T" \
  'D92 :: で始まるパスの dyn(pub fn f(x: &dyn ::m::T))は、先頭の :: を含めたパス全体の dyn ::m::T の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: impl ::m::T + ::n::U) {}' || exit 1
run_case deny "$r1:1: impl ::m::T"$'\n'"$r1:1: ::n::U" \
  'D93 impl の後ろの :: で始まる 2 つの境界(impl ::m::T + ::n::U)は、1 つ目を impl ::m::T、+ の後ろを ::n::U として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(x: impl\n::m::T) {}\n' | place_case || exit 1
run_case deny "$r1:1: impl ::m::T" \
  'D94 impl と :: で始まるパスが別の行にある(impl<改行>::m::T)ときは、impl の行に impl ::m::T を 1 行だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: &dyn super::T, y: impl crate::m::U) {}' || exit 1
run_case deny "$r1:1: dyn super::T"$'\n'"$r1:1: impl crate::m::U" \
  'D95 super:: / crate:: で始まるパスの dyn / impl(&dyn super::T・impl crate::m::U)は、パス全体の dyn super::T と impl crate::m::U を 1 行ずつ出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"pub fn f(x: impl 'a + Trait) {}" || exit 1
run_case deny "$r1:1: impl a"$'\n'"$r1:1: Trait" \
  "D96 impl の後ろがライフタイム(impl 'a + Trait)なら、impl a と後ろの Trait の 2 行を出す(落とす側へ倒した代償)" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> impl Self::X { loop {} }' || exit 1
run_case deny "$r1:1: impl Self::X" \
  'D97 Self:: で始まるパスの impl(pub fn f() -> impl Self::X)は、Self:: を含めたパス全体の impl Self::X の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: &dyn Self::X) {}' || exit 1
run_case deny "$r1:1: dyn Self::X" \
  'D98 Self:: で始まるパスの dyn(pub fn f(x: &dyn Self::X))は、Self:: を含めたパス全体の dyn Self::X の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(t: impl ::FnOnce()) {}' || exit 1
run_case deny "$r1:1: impl ::FnOnce" \
  'D99 許可表の impl FnOnce に先頭の :: を付けたパスの impl(pub fn f(t: impl ::FnOnce()))は、許可表の綴りと読まず、impl ::FnOnce の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> impl crate!() { loop {} }' || exit 1
run_case deny "$r1:1: impl crate" \
  'D100 impl の後ろがキーワード 1 つのパスのマクロの呼び出し(pub fn f() -> impl crate!())は、型の位置のマクロと読まず、impl crate の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: &dyn super![]) {}' || exit 1
run_case deny "$r1:1: dyn super" \
  'D101 dyn の後ろがキーワード 1 つのパスのマクロの呼び出し(pub fn f(x: &dyn super![]))は、型の位置のマクロと読まず、dyn super の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> impl ::Self!{} { loop {} }' || exit 1
run_case deny "$r1:1: impl ::Self" \
  'D102 impl の後ろが先頭の :: とキーワード 1 つのパスのマクロの呼び出し(pub fn f() -> impl ::Self!{})は、型の位置のマクロと読まず、先頭の :: を含めた impl ::Self の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> impl Self::Self!() { loop {} }' || exit 1
run_case deny "$r1:1: impl Self::Self" \
  'D103 impl の後ろのパスの最後の段がキーワードのマクロの呼び出し(pub fn f() -> impl Self::Self!())は、型の位置のマクロと読まず、パス全体を綴った impl Self::Self の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
{ repeated_lines_of 8000 'pub enum Ei { A }' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8001: std::fs::File" \
  'D104 `,` の無い enum(pub enum Ei { A })を 8000 行並べたファイルも、プロセスごとの CPU 時間 5 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
{
  repeated_lines_of 4000 $'pub enum Ei { A ]\npub enum Ej { A )' &&
    printf 'pub fn g() -> std::fs::File { loop {} }\n'
} | place_case || exit 1
run_case deny "$r1:8001: std::fs::File" \
  'D105 `{` を `]` / `)` で閉じた enum(括弧の種類を見ずに対にするので何も出さない)を 8000 行並べたファイルも、プロセスごとの CPU 時間 5 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
place_case <<<'pub enum Flags { A = 1 << 2, B(std::fs::File) }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D106 enum の判別式の <<(pub enum Flags { A = 1 << 2, B(std::fs::File) })は <…> の開きと読まず、閉じない < を出さずに、後ろのバリアント B のフィールドの std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
{ repeated_lines_of 8000 'mod m { pub type }' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:8001: std::fs::File" \
  'D107 inline の mod の閉じ括弧で終わる type(mod m { pub type })を 8000 行並べたファイルも、プロセスごとの CPU 時間 5 秒のうちに読み終えて、1 行目に 読めない形(終わらない項目)を、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
{ repeated_lines_of 8000 'pub const X = 1;' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8001: std::fs::File" \
  'D108 型の無い const(pub const X = 1;)を 8000 行並べたファイルも、プロセスごとの CPU 時間 5 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
{ repeated_lines_of 8000 'pub const X;' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8001: std::fs::File" \
  'D109 型も初期化式も無い const(pub const X;)を 8000 行並べたファイルも、プロセスごとの CPU 時間 5 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
printf 'pub const X = 1 < 2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: std::fs::File" \
  'D110 型の無い const の初期化式(pub const X = 1 < 2;)の < を <…> の開きと読まず、閉じない < を出さずに、次の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<r#fn>() {}' || exit 1
run_case deny "$r1:1: 型引数 r#fn" \
  'D111 生の識別子の型引数(pub fn f<r#fn>() {})は、キーワードと読まずに 型引数 r#fn を出し、読めない形(名前の無い型引数)を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<crate>() -> crate::<u8> {}' || exit 1
run_case deny "$r1:1: crate"$'\n'"$r1:1: u8"$'\n'"$r1:1: 読めない形(名前の無い型引数)" \
  'D112 型引数の名前の位置のキーワード(pub fn f<crate>() -> crate::<u8> {})は、読めない形(名前の無い型引数)を出して型引数と宣言せず、戻り値の crate を宣言した型引数と読まずに crate と u8 を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<#[cfg(all())] T>() {}' || exit 1
run_case deny "$r1:1: 型引数 T" \
  'D113 属性の付いた型引数(pub fn f<#[cfg(all())] T>() {})は、属性を飛ばして T を型引数と宣言し、型引数 T だけを出して、属性の中の all・cfg を出さず、読めない形(名前の無い型引数)も出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<\n    T,\n    U: Fn(\n        u8,\n        u16,\n    ),\n>() {}\n' | place_case || exit 1
run_case deny "$r1:2: 型引数 T"$'\n'"$r1:3: Fn"$'\n'"$r1:3: 型引数 U"$'\n'"$r1:4: u8"$'\n'"$r1:5: u16" \
  'D114 型引数の境界の括弧の中の , が行をまたぐ(pub fn f<<改行>T,<改行>U: Fn(<改行>u8,<改行>u16,<改行>),<改行>>() {})ときは、括弧の中の , を型引数の区切りと読まず、型引数 T・U と Fn・u8・u16 だけを出し、読めない形(名前の無い型引数)を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<#[cfg(all())] const N: u8>() {}
pub fn g<T, #[cfg(all())] U>(_x: U) {}
pub fn h<#[cfg(all())] T>(_x: T) -> T { _x }
RS
run_case deny "$r1:1: u8"$'\n'"$r1:1: 型引数 N"$'\n'"$r1:2: 型引数 T"$'\n'"$r1:2: 型引数 U"$'\n'"$r1:3: 型引数 T" \
  'D275 属性の付いた const 引数・, の後ろの属性の付いた型引数・宣言した名前を引数と戻り値に使う属性の付いた型引数(pub fn f<#[cfg(all())] const N: u8>() {}<改行>pub fn g<T, #[cfg(all())] U>(_x: U) {}<改行>pub fn h<#[cfg(all())] T>(_x: T) -> T { _x }。rustc 1.97.0 は受ける)は、属性を飛ばして N・U・T を宣言し、型引数 N・T・U と const 引数の型の u8 だけを出し、属性の中の all・cfg と、宣言した名前の U・T を名前として出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub struct S<#[a] #[b] T>(T);
pub enum E<#[cfg_attr(all(), allow(unused))] T> { A(T) }
pub union U<#[a] T: Copy> { a: T }
pub trait Tr<#[a] T> {}
pub type A<#[a] T> = T;
impl<#[a] T> X for T {}
impl<#[a] 'b> Y<'b> {}
RS
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:2: 型引数 T"$'\n'"$r1:3: Copy"$'\n'"$r1:3: 型引数 T"$'\n'"$r1:4: 型引数 T"$'\n'"$r1:5: 型引数 T"$'\n'"$r1:6: 型引数 T"$'\n'"$r1:7: Y" \
  "D276 struct・enum・union・trait・type・impl の型引数の並びの名前の位置の、続く 2 つの属性・cfg_attr・境界の前の属性・ライフタイムの前の属性(pub struct S<#[a] #[b] T>(T);<改行>pub enum E<#[cfg_attr(all(), allow(unused))] T> { A(T) }<改行>pub union U<#[a] T: Copy> { a: T }<改行>pub trait Tr<#[a] T> {}<改行>pub type A<#[a] T> = T;<改行>impl<#[a] T> X for T {}<改行>impl<#[a] 'b> Y<'b> {}。rustc 1.97.0 は #[cfg(any())] で外した中で受ける)は、属性を飛ばして T を宣言し、項目ごとに 型引数 T と、境界の Copy と self の型の Y だけを出し、属性の中の名前を出さない" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<
/// d
T>() {}
pub fn g<r#union, r#gen>() {}
pub fn h<T>() where for<#[cfg(all())] 'b> &'b T: Copy {}
RS
run_case deny "$r1:3: 型引数 T"$'\n'"$r1:4: 型引数 r#gen"$'\n'"$r1:4: 型引数 union"$'\n'"$r1:5: Copy"$'\n'"$r1:5: 型引数 T" \
  "D277 型引数の並びの名前の位置の外側の doc コメントと、生の識別子の弱いキーワードと予約語の型引数と、where 句の for<…> の並びの属性(pub fn f<<改行>/// d<改行>T>() {}<改行>pub fn g<r#union, r#gen>() {}<改行>pub fn h<T>() where for<#[cfg(all())] 'b> &'b T: Copy {}。rustc 1.97.0 は受ける)は、型引数 T・union・r#gen を宣言して出し、for<…> の並びは型引数を宣言しないが、並びの引数の頭の属性の中の all・cfg は名前として出さない" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f1(#[cfg(all())] _x: u8) {}
pub fn f2(#[a] #[b] _x: u8, #[c] mut _y: u16) {}
pub fn f3(_x: fn(#[cfg(all())] u8)) {}
pub type F4 = for<#[a] 'b> fn(&'b u8);
pub fn f5<T: for<#[a] 'b> Fn(&'b u8)>() {}
pub fn f6(_x: &dyn for<#[a] 'b> Fn(&'b u8)) {}
impl X { pub fn f7(#[a] &self) {} }
unsafe extern "C" { pub fn f8(#[a] x: u8, #[b] ...); }
pub trait T9 { fn f(#[a] x: u8); }
RS
run_case deny "$r1:1: u8"$'\n'"$r1:2: u16"$'\n'"$r1:2: u8"$'\n'"$r1:3: fn"$'\n'"$r1:3: u8"$'\n'"$r1:4: fn"$'\n'"$r1:4: u8"$'\n'"$r1:5: Fn"$'\n'"$r1:5: u8"$'\n'"$r1:5: 型引数 T"$'\n'"$r1:6: Fn"$'\n'"$r1:6: dyn for"$'\n'"$r1:6: u8"$'\n'"$r1:7: X"$'\n'"$r1:8: u8"$'\n'"$r1:9: u8" \
  'D279 fn の引数・fn ポインタの型の引数・for<…> の並びの引数の頭の外側の属性(pub fn f1(#[cfg(all())] _x: u8) {}<改行>pub fn f2(#[a] #[b] _x: u8, #[c] mut _y: u16) {}<改行>pub fn f3(_x: fn(#[cfg(all())] u8)) {}<改行>pub type F4 = for<#[a] '\''b> fn(&'\''b u8);<改行>pub fn f5<T: for<#[a] '\''b> Fn(&'\''b u8)>() {}<改行>pub fn f6(_x: &dyn for<#[a] '\''b> Fn(&'\''b u8)) {}<改行>impl X { pub fn f7(#[a] &self) {} }<改行>unsafe extern "C" { pub fn f8(#[a] x: u8, #[b] ...); }<改行>pub trait T9 { fn f(#[a] x: u8); }。rustc 1.97.0 は #[cfg(any())] で外した中で受ける)は、属性を飛ばして引数を読み、属性の中の all・cfg・a・b・c を名前として出さずに、引数の型と境界の名前と self の型の X だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f1(_x: [u8; { let _c = |#[cfg(all())] _y: u8| 1; 1 }]) {}
pub fn f2(_x: [u8; { #[cfg(all())] let _y = 1; 1 }]) {}
pub fn f3(_x: [u8; match 1 { #[cfg(all())] _ => 1 }]) {}
pub fn f4(_x: [u8; { let S { #[cfg(all())] a } = S { #[cfg(all())] a: 1 }; a }]) {}
pub fn f5(_x: [u8; { #![cfg(all())] 1 }]) {}
pub fn f6(_x: [u8; match 1 { #![cfg(all())] _ => 1 }]) {}
RS
run_case deny "$r1:1: _c"$'\n'"$r1:1: u8"$'\n'"$r1:1: u8"$'\n'"$r1:2: _y"$'\n'"$r1:2: u8"$'\n'"$r1:3: _"$'\n'"$r1:3: u8"$'\n'"$r1:4: S"$'\n'"$r1:4: S"$'\n'"$r1:4: a"$'\n'"$r1:4: a"$'\n'"$r1:4: u8"$'\n'"$r1:5: u8"$'\n'"$r1:6: _"$'\n'"$r1:6: u8" \
  'D280 型の配列の長さの式の中の、クロージャの引数・文・match の腕・構造体のパターンと構造体の式のフィールドの頭の外側の属性と、ブロックと match の腕の並びの頭の内側の属性(pub fn f1(_x: [u8; { let _c = |#[cfg(all())] _y: u8| 1; 1 }]) {}<改行>pub fn f2(_x: [u8; { #[cfg(all())] let _y = 1; 1 }]) {}<改行>pub fn f3(_x: [u8; match 1 { #[cfg(all())] _ => 1 }]) {}<改行>pub fn f4(_x: [u8; { let S { #[cfg(all())] a } = S { #[cfg(all())] a: 1 }; a }]) {}<改行>pub fn f5(_x: [u8; { #![cfg(all())] 1 }]) {}<改行>pub fn f6(_x: [u8; match 1 { #![cfg(all())] _ => 1 }]) {}。rustc 1.97.0 は #[cfg(any())] で外した中で受ける)は、属性の中の all・cfg を名前として出さずに、照らす範囲のほかの名前だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f(_x: S<{ #[cfg(all())] let y = 1; y }>) {}
pub fn g(_x: S<{ let y = 1; y }>) {}
RS
run_case deny "$r1:1: S"$'\n'"$r1:1: y"$'\n'"$r1:1: y"$'\n'"$r1:2: S"$'\n'"$r1:2: y"$'\n'"$r1:2: y" \
  'D281 型の引数のブロックの const 引数の中の文の頭の外側の属性(pub fn f(_x: S<{ #[cfg(all())] let y = 1; y }>) {}。rustc 1.97.0 は pub struct S<const N: u8>; を置けば受ける)は、属性の中の all・cfg を名前として出さず、属性の閉じ括弧の後ろから読み続けて、属性の無い同じ形(pub fn g(_x: S<{ let y = 1; y }>) {})と同じ S・y・y だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub struct S<T: Copy = u8>(T);
pub enum E<T: Copy = u8> { A(T) }
pub union U<T: Copy = u8> { a: T }
pub trait Tr<T: Copy = u8> {}
pub type A<T: Copy = u8> = T;
RS
run_case deny "$r1:1: Copy"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: Copy"$'\n'"$r1:2: u8"$'\n'"$r1:2: 型引数 T"$'\n'"$r1:3: Copy"$'\n'"$r1:3: u8"$'\n'"$r1:3: 型引数 T"$'\n'"$r1:4: Copy"$'\n'"$r1:4: u8"$'\n'"$r1:4: 型引数 T"$'\n'"$r1:5: Copy"$'\n'"$r1:5: u8"$'\n'"$r1:5: 型引数 T" \
  'D282 型引数の境界の最後の trait の後ろに既定の型を置いた struct・enum・union・trait・type(pub struct S<T: Copy = u8>(T);<改行>pub enum E<T: Copy = u8> { A(T) }<改行>pub union U<T: Copy = u8> { a: T }<改行>pub trait Tr<T: Copy = u8> {}<改行>pub type A<T: Copy = u8> = T;。rustc 1.97.0 は受ける)は、後ろの既定の値の = を関連型の束縛と読まず、項目ごとに境界の Copy と既定の型の u8 と 型引数 T を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub struct C1<const N: u8 = 1>;
pub enum C2<const N: bool = true> { A }
pub trait C3<const N: char = 'a'> {}
pub struct C4<const N: usize = { 1 }>;
RS
run_case deny "$r1:1: u8"$'\n'"$r1:1: 型引数 N"$'\n'"$r1:2: bool"$'\n'"$r1:2: 型引数 N"$'\n'"$r1:3: char"$'\n'"$r1:3: 型引数 N"$'\n'"$r1:4: usize"$'\n'"$r1:4: 型引数 N" \
  "D283 const 引数の型の後ろに既定の値を置いた struct・enum・trait(pub struct C1<const N: u8 = 1>;<改行>pub enum C2<const N: bool = true> { A }<改行>pub trait C3<const N: char = 'a'> {}<改行>pub struct C4<const N: usize = { 1 }>;。rustc 1.97.0 は受ける)は、後ろの既定の値の = を関連型の束縛と読まず、項目ごとに const 引数の型の u8・bool・char・usize と 型引数 N を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub struct B1<T: Send + Copy = u8>(T);
pub struct B2<T: ?Sized = u8>(Box<T>);
pub struct B3<'a, T: 'a + Copy = u8>(&'a T);
pub struct B4<T: Fn() -> u8 = fn() -> u8>(T);
pub struct B5<T: Clone + ?Sized = u8>(Box<T>);
pub struct B6<T: for<'a> Copy = u8>(T);
RS
run_case deny "$r1:1: Copy"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: Sized"$'\n'"$r1:2: u8"$'\n'"$r1:2: 型引数 T"$'\n'"$r1:3: Copy"$'\n'"$r1:3: u8"$'\n'"$r1:3: 型引数 T"$'\n'"$r1:4: Fn"$'\n'"$r1:4: fn"$'\n'"$r1:4: u8"$'\n'"$r1:4: u8"$'\n'"$r1:4: 型引数 T"$'\n'"$r1:5: Clone"$'\n'"$r1:5: Sized"$'\n'"$r1:5: u8"$'\n'"$r1:5: 型引数 T"$'\n'"$r1:6: Copy"$'\n'"$r1:6: u8"$'\n'"$r1:6: 型引数 T" \
  "D284 型引数の境界の最後の trait の前が +・?・ライフタイムの後ろの +・Fn の ->・for<…> で、後ろに既定の型を置いた struct(pub struct B1<T: Send + Copy = u8>(T);<改行>pub struct B2<T: ?Sized = u8>(Box<T>);<改行>pub struct B3<'a, T: 'a + Copy = u8>(&'a T);<改行>pub struct B4<T: Fn() -> u8 = fn() -> u8>(T);<改行>pub struct B5<T: Clone + ?Sized = u8>(Box<T>);<改行>pub struct B6<T: for<'a> Copy = u8>(T);。rustc 1.97.0 は受ける)は、既定の型の直前の Copy・Sized と Fn の戻り値の型の u8 と for<…> の後ろの Copy を関連型の束縛と読まずに照らし、許可表の Send を除く境界の名前と既定の型と 型引数 T を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl<T: Copy = u8> X for T {}
pub fn f<T: Copy = u8>() {}
pub fn g<const N: u8 = 1>() {}
pub trait Tr { fn f<T: Copy = u8>(); type G<T: Copy = u8>; }
impl X { pub fn h<T: Copy = u8>() {} }
pub struct C<const N: &u8 = 1>;
pub struct C2<const N: &'static u8 = 1>;
RS
run_case deny "$r1:1: Copy"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: Copy"$'\n'"$r1:2: u8"$'\n'"$r1:2: 型引数 T"$'\n'"$r1:3: u8"$'\n'"$r1:3: 型引数 N"$'\n'"$r1:4: Copy"$'\n'"$r1:4: Copy"$'\n'"$r1:4: u8"$'\n'"$r1:4: u8"$'\n'"$r1:4: 型引数 T"$'\n'"$r1:4: 型引数 T"$'\n'"$r1:5: Copy"$'\n'"$r1:5: X"$'\n'"$r1:5: u8"$'\n'"$r1:5: 型引数 T"$'\n'"$r1:6: u8"$'\n'"$r1:6: 型引数 N"$'\n'"$r1:7: u8"$'\n'"$r1:7: 型引数 N" \
  "D285 #[cfg(any())] で外した中でだけ rustc が既定の値を受ける位置(impl・fn・trait の fn・trait の関連型・impl の fn)の型引数の境界と const 引数の型と、参照の const 引数の型(impl<T: Copy = u8> X for T {}<改行>pub fn f<T: Copy = u8>() {}<改行>pub fn g<const N: u8 = 1>() {}<改行>pub trait Tr { fn f<T: Copy = u8>(); type G<T: Copy = u8>; }<改行>impl X { pub fn h<T: Copy = u8>() {} }<改行>pub struct C<const N: &u8 = 1>;<改行>pub struct C2<const N: &'static u8 = 1>;。rustc 1.97.0 は外さないと、既定の値を置けない位置・const 引数の型にできない型・型の合わない既定の値などで拒み、外した中で受ける)は、後ろの既定の値の = を関連型の束縛と読まず、Copy・u8 と型引数(と impl の self の型の X)を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub struct M1<A = u8, B: Copy = u8>(A, B);
pub struct M2<T: Copy = u8, U = u8>(T, U);
pub struct M3<T: Copy, U: Copy = T>(T, U);
pub struct M4<const N: u8 = { 1 }, T: Copy = u8>(T);
pub struct M5<#[cfg(all())] T: Copy = u8>(T);
pub struct M6<T: r#Copy = u8>(T);
pub type M7<T: Copy = u8, const N: usize = 1> = [T; N];
RS
run_case deny "$r1:1: Copy"$'\n'"$r1:1: u8"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 A"$'\n'"$r1:1: 型引数 B"$'\n'"$r1:2: Copy"$'\n'"$r1:2: u8"$'\n'"$r1:2: u8"$'\n'"$r1:2: 型引数 T"$'\n'"$r1:2: 型引数 U"$'\n'"$r1:3: Copy"$'\n'"$r1:3: Copy"$'\n'"$r1:3: 型引数 T"$'\n'"$r1:3: 型引数 U"$'\n'"$r1:4: Copy"$'\n'"$r1:4: u8"$'\n'"$r1:4: u8"$'\n'"$r1:4: 型引数 N"$'\n'"$r1:4: 型引数 T"$'\n'"$r1:5: Copy"$'\n'"$r1:5: u8"$'\n'"$r1:5: 型引数 T"$'\n'"$r1:6: Copy"$'\n'"$r1:6: u8"$'\n'"$r1:6: 型引数 T"$'\n'"$r1:7: Copy"$'\n'"$r1:7: u8"$'\n'"$r1:7: usize"$'\n'"$r1:7: 型引数 N"$'\n'"$r1:7: 型引数 T" \
  'D286 型引数の並びの 2 つ目の引数・既定の型の後ろの引数・既定の値のブロックの後ろの引数・名前の位置の属性の後ろの引数・生の識別子の境界・type の const 引数の、境界の最後の trait と const 引数の型(pub struct M1<A = u8, B: Copy = u8>(A, B);<改行>pub struct M2<T: Copy = u8, U = u8>(T, U);<改行>pub struct M3<T: Copy, U: Copy = T>(T, U);<改行>pub struct M4<const N: u8 = { 1 }, T: Copy = u8>(T);<改行>pub struct M5<#[cfg(all())] T: Copy = u8>(T);<改行>pub struct M6<T: r#Copy = u8>(T);<改行>pub type M7<T: Copy = u8, const N: usize = 1> = [T; N];。rustc 1.97.0 は受ける)は、後ろの既定の値の = を関連型の束縛と読まずに照らし、Copy(r#Copy も Copy)・u8・usize と型引数を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<T: Iterator<Item = u8>>() {}
RS
run_case deny "$r1:1: Iterator"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 T" \
  'D287 型引数の境界の関連型の束縛(pub fn f<T: Iterator<Item = u8>>() {}。rustc 1.97.0 は受ける)は、束縛の左辺の Item を照らさず、Iterator・u8・型引数 T だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn g<T: std::ops::Add<u8, Output = u8>>() {}
pub struct S<T: Iterator<Item = u8> = std::vec::IntoIter<u8>>(T);
pub struct D<T = Box<dyn Iterator<Item = u8>>>(Box<T>);
pub fn h(_x: impl Iterator<Item = u8>) {}
RS
run_case deny "$r1:1: std::ops::Add"$'\n'"$r1:1: u8"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: Iterator"$'\n'"$r1:2: std::vec::IntoIter"$'\n'"$r1:2: u8"$'\n'"$r1:2: u8"$'\n'"$r1:2: 型引数 T"$'\n'"$r1:3: Box"$'\n'"$r1:3: dyn Iterator"$'\n'"$r1:3: u8"$'\n'"$r1:3: 型引数 T"$'\n'"$r1:4: impl Iterator"$'\n'"$r1:4: u8" \
  'D288 , の後ろの関連型の束縛と、既定の型の前・既定の型の中・引数の impl の中の関連型の束縛(pub fn g<T: std::ops::Add<u8, Output = u8>>() {}<改行>pub struct S<T: Iterator<Item = u8> = std::vec::IntoIter<u8>>(T);<改行>pub struct D<T = Box<dyn Iterator<Item = u8>>>(Box<T>);<改行>pub fn h(_x: impl Iterator<Item = u8>) {}。rustc 1.97.0 は受ける)は、束縛の左辺の Output・Item を照らさず、境界・既定の型・引数の型と型引数だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub struct P1<T: core::marker::Copy = u8>(T);
pub struct P2<T: Copy + 'static = u8>(T);
pub struct P3<T: (Copy) = u8>(T);
pub struct P4<const N: core::primitive::u8 = 1>;
pub struct P5<T: AsRef<str> = String>(T);
RS
run_case deny "$r1:1: core::marker::Copy"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: Copy"$'\n'"$r1:2: u8"$'\n'"$r1:2: 型引数 T"$'\n'"$r1:3: Copy"$'\n'"$r1:3: u8"$'\n'"$r1:3: 型引数 T"$'\n'"$r1:4: core::primitive::u8"$'\n'"$r1:4: 型引数 N"$'\n'"$r1:5: AsRef"$'\n'"$r1:5: str"$'\n'"$r1:5: 型引数 T" \
  "D289 既定の値の前の境界と const 引数の型が、2 段以上のパス・ライフタイムの前の +・括弧・<…> で終わる形(pub struct P1<T: core::marker::Copy = u8>(T);<改行>pub struct P2<T: Copy + 'static = u8>(T);<改行>pub struct P3<T: (Copy) = u8>(T);<改行>pub struct P4<const N: core::primitive::u8 = 1>;<改行>pub struct P5<T: AsRef<str> = String>(T);。rustc 1.97.0 は受ける)は、境界と型を 1 回ずつ出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(_x: [u8; { let mut y = 0; (1, y = 2); 1 }]) {}' || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:1: y"$'\n'"$r1:1: y" \
  'D290 型の配列の長さの式の中の括弧の , の後ろに = が続く名前(pub fn f(_x: [u8; { let mut y = 0; (1, y = 2); 1 }]) {}。rustc 1.97.0 は受ける)は、<…> の中でないので関連型の束縛と読まず、u8 と、let の y と代入の y を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::fs::ReadDir;
pub fn f() where ReadDir: Send {}
RS
run_case deny "$r1:2: ReadDir" \
  'D291 型引数の無い fn の where 句の述語の左の 1 段の型(use std::fs::ReadDir;<改行>pub fn f() where ReadDir: Send {}。rustc 1.97.0 は受ける)は、後ろの : を引数・フィールドの名前と読まずに照らし、ReadDir を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::fs::ReadDir;
pub fn f() where ReadDir: Send {}
pub struct S1 where ReadDir: Send;
pub struct S2(pub u8) where ReadDir: Send;
pub struct S3 where ReadDir: Send { pub a: u8 }
pub enum E where ReadDir: Send { A }
pub union U where ReadDir: Send { a: u8 }
pub trait Tr where ReadDir: Send { fn g() where ReadDir: Send; type A where ReadDir: Send; }
RS
run_case deny "$r1:2: ReadDir"$'\n'"$r1:3: ReadDir"$'\n'"$r1:4: ReadDir"$'\n'"$r1:4: u8"$'\n'"$r1:5: ReadDir"$'\n'"$r1:5: u8"$'\n'"$r1:6: ReadDir"$'\n'"$r1:7: ReadDir"$'\n'"$r1:8: ReadDir"$'\n'"$r1:8: ReadDir"$'\n'"$r1:8: ReadDir" \
  'D292 型引数の無い fn・struct・タプルの struct・フィールドのある struct・enum・union・trait とその中の fn と関連型の where 句の、述語の左の 1 段の型(use std::fs::ReadDir;<改行>pub fn f() where ReadDir: Send {}<改行>pub struct S1 where ReadDir: Send;<改行>pub struct S2(pub u8) where ReadDir: Send;<改行>pub struct S3 where ReadDir: Send { pub a: u8 }<改行>pub enum E where ReadDir: Send { A }<改行>pub union U where ReadDir: Send { a: u8 }<改行>pub trait Tr where ReadDir: Send { fn g() where ReadDir: Send; type A where ReadDir: Send; }。rustc 1.97.0 は受ける)は、後ろの : を引数・フィールドの名前と読まずに照らし、述語ごとに ReadDir を出す(フィールドの u8 も出す)' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::fs::ReadDir;
pub struct S;
pub trait Mk { fn g(); }
impl S where ReadDir: Send {}
impl Mk for S where ReadDir: Send { fn g() {} }
pub type A where ReadDir: Send = u8;
RS
run_case deny "$r1:4: ReadDir"$'\n'"$r1:4: S"$'\n'"$r1:5: ReadDir"$'\n'"$r1:5: S"$'\n'"$r1:6: ReadDir"$'\n'"$r1:6: u8" \
  'D293 impl・trait の impl・type の右辺の前の where 句の、述語の左の 1 段の型(use std::fs::ReadDir;<改行>pub struct S;<改行>pub trait Mk { fn g(); }<改行>impl S where ReadDir: Send {}<改行>impl Mk for S where ReadDir: Send { fn g() {} }<改行>pub type A where ReadDir: Send = u8;。rustc 1.97.0 は受ける)は、後ろの : を引数・フィールドの名前と読まずに照らし、ReadDir と、impl の self の型の S と右辺の u8 を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::fs::ReadDir;
pub fn f1() where for<'a> ReadDir: Send {}
pub fn f2() where &'static ReadDir: Send {}
pub fn f3() where *const ReadDir: Sized {}
pub fn f4() where r#ReadDir: Send {}
pub fn f5() where u8: Copy, ReadDir: Send {}
pub fn f6() where ReadDir: Send, {}
RS
run_case deny "$r1:2: ReadDir"$'\n'"$r1:3: ReadDir"$'\n'"$r1:4: ReadDir"$'\n'"$r1:4: Sized"$'\n'"$r1:5: ReadDir"$'\n'"$r1:6: Copy"$'\n'"$r1:6: ReadDir"$'\n'"$r1:6: u8"$'\n'"$r1:7: ReadDir" \
  "D294 where 句の述語の左の型の前が for<…>・&'static・*const・r# の形と、2 つ目の述語と、末尾の , の前の述語(use std::fs::ReadDir;<改行>pub fn f1() where for<'a> ReadDir: Send {}<改行>pub fn f2() where &'static ReadDir: Send {}<改行>pub fn f3() where *const ReadDir: Sized {}<改行>pub fn f4() where r#ReadDir: Send {}<改行>pub fn f5() where u8: Copy, ReadDir: Send {}<改行>pub fn f6() where ReadDir: Send, {}。rustc 1.97.0 は受ける)は、述語の左の 1 段の型を照らし、ReadDir(r#ReadDir も ReadDir)と u8 と境界の Sized・Copy を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::fs::ReadDir;
pub type A = u8 where ReadDir: Send;
RS
run_case deny "$r1:2: ReadDir"$'\n'"$r1:2: u8" \
  'D295 type の右辺の後ろの where 句の述語の左の 1 段の型(use std::fs::ReadDir;<改行>pub type A = u8 where ReadDir: Send;。rustc 1.97.0 は外さないと where clauses are not allowed after the type for type aliases で拒み、#[cfg(any())] で外した中で受ける)は、括弧と <…> の外の where から後ろの述語の左の型として照らし、u8 と ReadDir を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::fs::ReadDir;
pub trait Lend { type A<'a>; }
pub trait Lend2<'b> { type A<T>; }
pub fn f1(_x: impl Lend<A<'static> = u8>) {}
pub fn f2<T: Lend>() where for<'a> T: Lend<A<'a>: Copy> {}
pub fn f3(_x: impl Lend<A::<'static> = u8>) {}
pub fn f4(_x: impl Lend2<'static, A<u8> = u8>) {}
pub fn f5(_x: impl Lend2<'static, A<ReadDir> = u8>) {}
pub fn f6(_x: Vec<Box<impl Lend2<'static, A<u8> = u8>>>) {}
pub fn f7(_x: impl Lend2<'static, A<Box<u8>> = u8>) {}
RS
run_case deny "$r1:3: 型引数 T"$'\n'"$r1:4: impl Lend"$'\n'"$r1:4: u8"$'\n'"$r1:5: Copy"$'\n'"$r1:5: Lend"$'\n'"$r1:5: Lend"$'\n'"$r1:5: 型引数 T"$'\n'"$r1:6: impl Lend"$'\n'"$r1:6: u8"$'\n'"$r1:7: impl Lend2"$'\n'"$r1:7: u8"$'\n'"$r1:7: u8"$'\n'"$r1:8: ReadDir"$'\n'"$r1:8: impl Lend2"$'\n'"$r1:8: u8"$'\n'"$r1:9: Box"$'\n'"$r1:9: impl Lend2"$'\n'"$r1:9: u8"$'\n'"$r1:9: u8"$'\n'"$r1:10: Box"$'\n'"$r1:10: impl Lend2"$'\n'"$r1:10: u8"$'\n'"$r1:10: u8" \
  "D296 関連型の束縛の左辺に <…>・::<…> が付く形(use std::fs::ReadDir;<改行>pub trait Lend { type A<'a>; }<改行>pub trait Lend2<'b> { type A<T>; }<改行>pub fn f1(_x: impl Lend<A<'static> = u8>) {}<改行>pub fn f2<T: Lend>() where for<'a> T: Lend<A<'a>: Copy> {}<改行>pub fn f3(_x: impl Lend<A::<'static> = u8>) {}<改行>pub fn f4(_x: impl Lend2<'static, A<u8> = u8>) {}<改行>pub fn f5(_x: impl Lend2<'static, A<ReadDir> = u8>) {}<改行>pub fn f6(_x: Vec<Box<impl Lend2<'static, A<u8> = u8>>>) {}<改行>pub fn f7(_x: impl Lend2<'static, A<Box<u8>> = u8>) {}。rustc 1.97.0 は受ける)は、対の > の後ろに = か : が続く左辺の A を型として出さず、左辺の <…> の中の u8・ReadDir・Box は照らし、中に束縛を持つ <…> の対の > の後ろが > の Box(f6)は型として出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f1<T>(_x: T, _y: fn(z: u8)) where T: Iterator<Item: Copy>, for<'a> &'a T: Copy {}
pub fn f2((_a, _b): (u8, u8)) {}
pub fn f3(_x: [u8; { let a: usize = 1; struct L { b: u8 } a }]) {}
pub struct S<T> where T: Copy { pub a: T }
pub fn f4() where [u8; { let a: usize = 1; a }]: Copy {}
pub fn f5() where fn(z: u8): Copy {}
pub fn f6() where for<'a> fn(&'a u8, y: u8): Copy {}
RS
run_case deny "$r1:1: Copy"$'\n'"$r1:1: Copy"$'\n'"$r1:1: Iterator"$'\n'"$r1:1: fn"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: _a"$'\n'"$r1:2: _b"$'\n'"$r1:2: u8"$'\n'"$r1:2: u8"$'\n'"$r1:3: L"$'\n'"$r1:3: a"$'\n'"$r1:3: u8"$'\n'"$r1:3: u8"$'\n'"$r1:3: usize"$'\n'"$r1:4: Copy"$'\n'"$r1:4: 型引数 T"$'\n'"$r1:5: Copy"$'\n'"$r1:5: a"$'\n'"$r1:5: u8"$'\n'"$r1:5: usize"$'\n'"$r1:6: Copy"$'\n'"$r1:6: fn"$'\n'"$r1:6: u8"$'\n'"$r1:7: Copy"$'\n'"$r1:7: fn"$'\n'"$r1:7: u8"$'\n'"$r1:7: u8" \
  "D297 where 句の境界の中の関連型の束縛・宣言した型引数・for<…> の述語と、引数の名前・fn ポインタの引数の名前・型の配列の長さのブロックの中の let とフィールドと、where 句の述語の左の型の中の括弧の中の let(f4)と fn ポインタの型の引数の名前(f5・f6)(pub fn f1<T>(_x: T, _y: fn(z: u8)) where T: Iterator<Item: Copy>, for<'a> &'a T: Copy {}<改行>pub fn f2((_a, _b): (u8, u8)) {}<改行>pub fn f3(_x: [u8; { let a: usize = 1; struct L { b: u8 } a }]) {}<改行>pub struct S<T> where T: Copy { pub a: T }<改行>pub fn f4() where [u8; { let a: usize = 1; a }]: Copy {}<改行>pub fn f5() where fn(z: u8): Copy {}<改行>pub fn f6() where for<'a> fn(&'a u8, y: u8): Copy {}。rustc 1.97.0 は受ける)は、Item・T・_x・_y・z・y・b・a(フィールドと let の名前)を照らさず、引数のパターンの中の _a・_b は出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Tr<X> { type A<T>; }
pub trait Tr2<X> {}
pub fn f1(_x: Box<dyn Tr2<Box<u8>>>) {}
pub fn f2(_x: std::collections::HashMap<Box<u8>, u8>) {}
pub fn f3(_x: impl Tr<u8, A() = u8>) {}
RS
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: 型引数 X"$'\n'"$r1:2: 型引数 X"$'\n'"$r1:3: Box"$'\n'"$r1:3: Box"$'\n'"$r1:3: dyn Tr2"$'\n'"$r1:3: u8"$'\n'"$r1:4: Box"$'\n'"$r1:4: std::collections::HashMap"$'\n'"$r1:4: u8"$'\n'"$r1:4: u8"$'\n'"$r1:5: A"$'\n'"$r1:5: impl Tr"$'\n'"$r1:5: u8"$'\n'"$r1:5: u8" \
  'D298 型の引数の <…> の後ろが > か , の形と、束縛の左辺に (…) が付く形(pub trait Tr<X> { type A<T>; }<改行>pub trait Tr2<X> {}<改行>pub fn f1(_x: Box<dyn Tr2<Box<u8>>>) {}<改行>pub fn f2(_x: std::collections::HashMap<Box<u8>, u8>) {}<改行>pub fn f3(_x: impl Tr<u8, A() = u8>) {}。rustc 1.97.0 は f3 を外さないと parenthesized generic arguments cannot be used in associated type constraints で拒み、#[cfg(any())] で外した中で受ける)は、束縛の左辺と読まずに Box と A を型として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'mod m { pub fn f() -> impl }' || exit 1
run_case deny "$r1:1: impl "$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'D115 impl が inline の mod の閉じ括弧の直前にある(mod m { pub fn f() -> impl })ときは、閉じ括弧を綴りに入れずに 綴りの空の impl と、読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n    pub fn f() -> dyn\n}\n' | place_case || exit 1
run_case deny "$r1:2: dyn "$'\n'"$r1:2: 読めない形(終わらない項目)" \
  'D116 dyn の次の行が inline の mod の閉じ括弧(mod m {<改行>pub fn f() -> dyn<改行>})のときは、閉じ括弧を綴りに入れずに dyn の行に 綴りの空の dyn と、読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> impl;' || exit 1
run_case deny "$r1:1: impl " \
  'D117 impl の後ろが fn のシグネチャの終わりの ;(pub fn f() -> impl;)のときは、; を綴りに入れずに 綴りの空の impl だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S { pub a: dyn }' || exit 1
run_case deny "$r1:1: dyn " \
  'D118 dyn の後ろがフィールドの並びの閉じ括弧(pub struct S { pub a: dyn })のときは、閉じ括弧を綴りに入れずに 綴りの空の dyn だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S #[a] dyn where T: X {}' || exit 1
run_case deny "$r1:1: T"$'\n'"$r1:1: X"$'\n'"$r1:1: a"$'\n'"$r1:1: dyn "$'\n'"$r1:1: 読めない形(項目でない字句 )" \
  'D119 dyn の後ろが struct の見出しの終わりの where(pub struct S #[a] dyn where T: X {})のときは、where を綴りに入れずに 綴りの空の dyn と、where の後ろの X と、宣言していない述語の左の型の T を出す。名前の後ろの属性には、見出しの中の外側の属性の 読めない形(項目でない字句 )と、属性の中の a を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl X for dyn {}' || exit 1
run_case deny "$r1:1: dyn " \
  'D120 dyn の後ろが impl の終わりの {(impl X for dyn {})のときは、{ を綴りに入れずに 綴りの空の dyn だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub const C: dyn = 1;' || exit 1
run_case deny "$r1:1: dyn " \
  'D121 dyn の後ろが const の型の終わりの =(pub const C: dyn = 1;)のときは、= を綴りに入れずに 綴りの空の dyn だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S(pub dyn);' || exit 1
run_case deny "$r1:1: dyn " \
  'D122 dyn の後ろがタプルのフィールドの並びの閉じ括弧(pub struct S(pub dyn);)のときは、閉じ括弧を綴りに入れずに 綴りの空の dyn だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S { pub a: dyn, }' || exit 1
run_case deny "$r1:1: dyn " \
  'D123 dyn の後ろがフィールドの型の終わりの ,(pub struct S { pub a: dyn, })のときは、, を綴りに入れずに 綴りの空の dyn だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: impl) {}' || exit 1
run_case deny "$r1:1: impl )" \
  'D124 impl の後ろが照らす範囲の中の閉じ括弧(pub fn f(x: impl) {})のときは、閉じ括弧を綴りに入れた impl ) を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> impl' || exit 1
run_case deny "$r1:1: impl "$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'D125 impl がファイルの字句の列の最後の字句(pub fn f() -> impl)のときは、綴りの空の impl と、読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl X for dyn where T: Y {}' || exit 1
run_case deny "$r1:1: dyn where"$'\n'"$r1:1: Y" \
  'D126 trait の impl の dyn の後ろが where(impl X for dyn where T: Y {})のときは、where を self の型と同じ範囲の字句と読み、where を綴りに入れた dyn where と、where の後ろの Y を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern "C" { pub fn f() -> std::fs::File; }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D127 extern のブロックの中の pub な fn(unsafe extern "C" { pub fn f() -> std::fs::File; })は、シグネチャの std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern r"C" { pub static S: std::fs::File; }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D128 ABI が raw 文字列の extern のブロックの中の pub な static(unsafe extern r"C" { pub static S: std::fs::File; })は、型の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'unsafe extern "C" {' '    pub safe fn a() -> std::fs::File;' '    pub unsafe fn b() -> std::fs::File;' \
  '    pub safe static C: std::fs::File;' '    pub static mut D: std::fs::File;' '}' | place_case || exit 1
run_case deny "$r1:2: std::fs::File"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: std::fs::File" \
  'D129 extern のブロックの中の pub safe fn・pub unsafe fn・pub safe static・pub static mut(1 行ずつ)は、それぞれの行の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern "C" { pub(crate) fn f() -> std::fs::File; }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D130 extern のブロックの中の範囲付きの可視性の fn(unsafe extern "C" { pub(crate) fn f() -> std::fs::File; })は、シグネチャの std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { unsafe extern "C" { pub fn f() -> std::fs::File; } }\npub fn g() -> std::fs::File { loop {} }\n' |
  place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:2: std::fs::File" \
  'D131 inline の mod の中の extern のブロックの pub な fn(mod m { unsafe extern "C" { pub fn f() -> std::fs::File; } })は std::fs::File を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern "C" { pub fn f() -> std::fs::File; }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D132 unsafe の付かない extern のブロック(extern "C" { pub fn f() -> std::fs::File; })も項目の並びと読み、中の pub な fn のシグネチャの std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub unsafe extern "C" { fn f() -> std::fs::File; }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D133 pub の付いた extern のブロック(pub unsafe extern "C" { fn f() -> std::fs::File; })は、中の pub でない fn のシグネチャの std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern r#"C"# { pub fn f() -> std::fs::File; }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D134 ABI が # を挟む raw 文字列の extern のブロック(unsafe extern r#"C"# { pub fn f() -> std::fs::File; })も項目の並びと読み、中の pub な fn のシグネチャの std::fs::File を出す' \
  run_with_root "$tree"

deep_nesting_labels=(
  'D135 空の inline の pub mod を 1000 段に入れ子にしたファイルも、mawk で走らせて検査できなくならずに読み終え、閉じた後ろに置いた pub な fn の戻り値の std::fs::File を出す'
  'D136 inline の pub mod を 1000 段に入れ子にした最も内側の pub な fn も、mawk で走らせて検査できなくならずに読み、その std::fs::File を出す'
  'D224 inline の pub mod を 1000 段に入れ子にした最も内側の、項目の無いまま可視性と 2 行続く内側の doc コメントと doc コメントで終わる並び(pub<改行>//! a<改行>//! b<改行>/// c)も、mawk で走らせて検査できなくならずに読み、最後の doc コメントの行ではなく、最初の場違いなまとまり(2 行続く内側の doc コメント)の最後の行に 読めない形(項目でない字句 )を出し、閉じた後ろに置いた pub な fn の戻り値の std::fs::File も出す'
  'D225 inline の pub mod を 1000 段に入れ子にした最も内側の項目の位置の ;(;)も、mawk で走らせて検査できなくならずに読み、その行に 読めない形(項目でない字句 ;)を出し、閉じた後ろに置いた pub な fn の戻り値の std::fs::File も出す'
  'D226 inline の pub mod を 1000 段に入れ子にした最も内側の名前の無い fn(fn ;)も、mawk で走らせて検査できなくならずに読み、その行に 読めない形(項目でない字句 fn)・(項目でない字句 ;)を出し、閉じた後ろに置いた pub な fn の戻り値の std::fs::File も出す'
  'D227 inline の mod・trait・impl・extern のブロック(mod m {<改行>trait T {<改行>impl String {<改行>extern "C" {)を順に 250 回(1000 段)入れ子にした最も内側の extern のブロックの pub な fn(pub fn g() -> std::fs::File;)も、mawk で走らせて検査できなくならずに読み、その std::fs::File を出し、閉じた後ろに置いた pub な fn の戻り値の std::fs::File も出す'
  'D232 extern のブロック(extern "C" {)だけを 10 万段に入れ子にしたファイルも、mawk で走らせて検査できなくならずに読み終え、閉じた後ろに置いた pub な fn の戻り値の std::fs::File を出す'
  'D235 fn の戻り値の型の impl Fn() -> を 10 万段に続けた fn(fn f() -><改行>impl Fn() -><改行>…<改行>u8 { loop {} })も、mawk で走らせて検査できなくならずに読み終え、後ろに置いた pub な fn の戻り値の std::fs::File を出す'
  'D237 use の木の波括弧(b::{)を 1000 段に入れ子にした use も、mawk で走らせて検査できなくならずに読み終え、後ろに置いた pub な fn の戻り値の std::fs::File を出す'
  'D239 fn の本体の中でブロック({)を 10 万段に入れ子にした最も内側の、フィールドの並びの頭の外側の doc コメントと引数の並びの頭の外側の属性(struct S {<改行>/// d<改行>a: u8,<改行>}<改行>fn h(#[allow(unused)] x: u8) {})も、mawk で走らせて検査できなくならずに読み、何も出さずに、閉じた後ろに置いた pub な fn の戻り値の std::fs::File だけを出す'
  'D240 fn の本体の中で fn(fn g() {)を 10 万段に入れ子にした最も内側の、フィールドの並びの頭の外側の doc コメントと引数の並びの頭の外側の属性(struct S {<改行>/// d<改行>a: u8,<改行>}<改行>fn h(#[allow(unused)] x: u8) {})も、mawk で走らせて、プロセスごとの CPU 時間 24 秒のうちに検査できなくならずに読み、何も出さずに、閉じた後ろに置いた pub な fn の戻り値の std::fs::File だけを出す'
  'D241 fn の本体の中で fn・クロージャの本体・inline の mod(fn g() {<改行>let _c = || {<改行>mod m {)を順に 3 万回(9 万段)入れ子にした最も内側の、フィールドの並びの頭の外側の doc コメントと引数の並びの頭の外側の属性(struct S {<改行>/// d<改行>a: u8,<改行>}<改行>fn h(#[allow(unused)] x: u8) {})も、mawk で走らせて検査できなくならずに読み、何も出さずに、閉じた後ろに置いた pub な fn の戻り値の std::fs::File だけを出す'
  'D245 fn の戻り値の型の括弧(()を 10 万段に入れ子にした最も内側に u8 を置いた fn も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに括弧の中の型の並びとして読み終え、閉じた後ろに置いた pub な fn の戻り値の std::fs::File だけを出す'
  'D246 const の初期化式の括弧(()を 10 万段に入れ子にした最も内側に 1 を置いた const も、mawk で走らせて、プロセスごとの CPU 時間 10 秒のうちに検査できなくならずに括弧の中の式の並びとして読み終え、後ろに置いた pub な fn の戻り値の std::fs::File だけを出す'
  'D247 type の右辺の型の引数(Option<)を 10 万段に入れ子にした最も内側に u8 を置いた type も、mawk で走らせて、プロセスごとの CPU 時間 10 秒のうちに検査できなくならずに <…> の中の型の引数として読み終え、u8 と、後ろに置いた pub な fn の戻り値の std::fs::File を出す'
  'D248 const の初期化式のブロック({)を 10 万段に入れ子にした最も内側に 1 を置いた const も、mawk で走らせて、プロセスごとの CPU 時間 10 秒のうちに検査できなくならずにブロックの中の文として読み終え、後ろに置いた pub な fn の戻り値の std::fs::File だけを出す'
  'D249 初期化式のブロックの中の let のパターンの括弧(()を 10 万段に入れ子にした最も内側に x を置いた const も、mawk で走らせて、プロセスごとの CPU 時間 10 秒のうちに検査できなくならずに括弧の中のパターンの並びとして読み終え、後ろに置いた pub な fn の戻り値の std::fs::File だけを出す'
  'R783 fn の戻り値の型の括弧(()を 10 万段に入れ子にした最も内側の、型の後ろに項目の続く形(u8 pub fn h() -> std::fs::File {})も、mawk で走らせて検査できなくならずに最も内側まで読み、fn を項目と読まずに次の字句から読み直して、1 行目と 2 行目と本体の { の行の字句を 読めない形(項目でない字句 …)で出し、後ろに置いた pub な fn の戻り値の std::fs::File も出す'
  'R784 const の初期化式のブロック({)を 10 万段に入れ子にした最も内側の、式の文の後ろに項目の続く形(1 pub fn h() -> std::fs::File {})も、mawk で走らせて検査できなくならずに最も内側まで読み、const を項目と読まずに次の字句から読み直して、1 行目と 2 行目と ; の行の字句を 読めない形(項目でない字句 …)で出し、後ろに置いた pub な fn の戻り値の std::fs::File も出す'
  'R785 初期化式のブロックの中の let のパターンの括弧(()を 10 万段に入れ子にした最も内側の、パターンの後ろに項目の続く形(x pub fn h() -> std::fs::File {})も、mawk で走らせて検査できなくならずに最も内側まで読み、const を項目と読まずに次の字句から読み直して、1 行目と ; の行の字句を 読めない形(項目でない字句 …)で出し、後ろに置いた pub な fn の戻り値の std::fs::File も出す'
  'R786 初期化式のブロックの中の let の型の引数(Option<)を 10 万段に入れ子にした最も内側の、型の後ろに項目の続く形(u8 pub fn h() -> std::fs::File {})も、mawk で走らせて検査できなくならずに最も内側まで読み、const を項目と読まずに次の字句から読み直して、1 行目と ; の行の字句を 読めない形(項目でない字句 …)で出し、後ろに置いた pub な fn の戻り値の std::fs::File も出す'
  'D254 use の木の波括弧(b::{)を深さ 5 万に入れ子にした use も、mawk で走らせて、プロセスごとの CPU 時間 10 秒と仮想メモリ 512 MiB の上限のうちに検査できなくならずに読み終え、後ろに置いた pub な fn の戻り値の std::fs::File を出す'
  'D255 段(a::)を 5 万個続けた接頭辞の後ろの波括弧に、許可表の名前の葉(Path,)を 200 個並べた use も、mawk で走らせて、プロセスごとの CPU 時間 5 秒と仮想メモリ 512 MiB の上限のうちに検査できなくならずに読み終え、葉の行それぞれに 許可表と違うパスへ結んだ名前 Path を出し、後ろに置いた pub な fn の戻り値の std::fs::File も出す'
)
deep_use_virtual_memory_kib=524288
mawk_path="$(command -v mawk)"
if [ -z "$mawk_path" ]; then
  report_skipped_cases 'PATH に mawk が無い' "${deep_nesting_labels[@]}"
else
  case "$mawk_path" in
    /*) ;;
    *) mawk_path="$PWD/$mawk_path" ;;
  esac
  mkdir -p "$work/mawk-as-awk-bin" && ln -s "$mawk_path" "$work/mawk-as-awk-bin/awk" || exit 1
  [ -x "$work/mawk-as-awk-bin/awk" ] || exit 1

  place_tree || exit 1
  { nested_blocks_of 1000 'pub mod m {' '' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:2001: std::fs::File" "${deep_nesting_labels[0]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  nested_blocks_of 1000 'pub mod m {' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
  run_case deny "$r1:1001: std::fs::File" "${deep_nesting_labels[1]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { nested_blocks_of 1000 'pub mod m {' $'pub\n//! a\n//! b\n/// c' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:1003: 読めない形(項目でない字句 )"$'\n'"$r1:2005: std::fs::File" "${deep_nesting_labels[2]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { nested_blocks_of 1000 'pub mod m {' ';' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:1001: 読めない形(項目でない字句 ;)"$'\n'"$r1:2002: std::fs::File" "${deep_nesting_labels[3]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { nested_blocks_of 1000 'pub mod m {' 'fn ;' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:1001: 読めない形(項目でない字句 fn)"$'\n'"$r1:1001: 読めない形(項目でない字句 ;)"$'\n'"$r1:2002: std::fs::File" "${deep_nesting_labels[4]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { nested_blocks_of 250 $'mod m {\ntrait T {\nimpl String {\nextern "C" {' 'pub fn g() -> std::fs::File;' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:1001: std::fs::File"$'\n'"$r1:2002: std::fs::File" "${deep_nesting_labels[5]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { nested_blocks_of 100000 'extern "C" {' '' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:200001: std::fs::File" "${deep_nesting_labels[6]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { printf 'fn f() ->\n' && repeated_lines_of 100000 'impl Fn() ->' && printf 'u8 { loop {} }\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:100003: std::fs::File" "${deep_nesting_labels[7]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { printf 'use a::{\n' && repeated_lines_of 999 'b::{' && printf 'c\n' && repeated_lines_of 1000 '}' && printf ';\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:2003: std::fs::File" "${deep_nesting_labels[8]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { printf 'fn f() {\n' && nested_blocks_of 100000 '{' $'struct S {\n/// d\na: u8,\n}\nfn h(#[allow(unused)] x: u8) {}' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:200008: std::fs::File" "${deep_nesting_labels[9]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { printf 'fn f() {\n' && nested_blocks_of 100000 'fn g() {' $'struct S {\n/// d\na: u8,\n}\nfn h(#[allow(unused)] x: u8) {}' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:200008: std::fs::File" "${deep_nesting_labels[10]}" \
    run_with_mawk_within_cpu_seconds 24 "$tree"

  place_tree || exit 1
  { printf 'fn f() {\n' && nested_blocks_of 30000 $'fn g() {\nlet _c = || {\nmod m {' $'struct S {\n/// d\na: u8,\n}\nfn h(#[allow(unused)] x: u8) {}' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:180008: std::fs::File" "${deep_nesting_labels[11]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"
  place_tree || exit 1
  { printf 'fn f() ->\n' && repeated_lines_of 100000 '(' && printf 'u8\n' && repeated_lines_of 100000 ')' && printf '{ loop {} }\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:200004: std::fs::File" "${deep_nesting_labels[12]}" \
    run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf 'const C: u8 =\n' && repeated_lines_of 100000 '(' && printf '1\n' && repeated_lines_of 100000 ')' && printf ';\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:200004: std::fs::File" "${deep_nesting_labels[13]}" \
    run_with_mawk_within_cpu_seconds 10 "$tree"

  place_tree || exit 1
  { printf 'type A =\n' && repeated_lines_of 100000 'Option<' && printf 'u8\n' && repeated_lines_of 100000 '>' && printf ';\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:100002: u8"$'\n'"$r1:200004: std::fs::File" "${deep_nesting_labels[14]}" \
    run_with_mawk_within_cpu_seconds 10 "$tree"

  place_tree || exit 1
  { printf 'const C: u8 =\n' && repeated_lines_of 100000 '{' && printf '1\n' && repeated_lines_of 100000 '}' && printf ';\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:200004: std::fs::File" "${deep_nesting_labels[15]}" \
    run_with_mawk_within_cpu_seconds 10 "$tree"

  place_tree || exit 1
  { printf 'const C: () = { let\n' && repeated_lines_of 100000 '(' && printf 'x\n' && repeated_lines_of 100000 ')' && printf '= v; };\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:200004: std::fs::File" "${deep_nesting_labels[16]}" \
    run_with_mawk_within_cpu_seconds 10 "$tree"

  place_tree || exit 1
  { printf 'fn f() ->\n' && repeated_lines_of 100000 '(' && printf 'u8 pub fn h() -> std::fs::File {}\n' && repeated_lines_of 100000 ')' && printf '{ loop {} }\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:200003: 読めない形(項目でない字句 {)"$'\n'"$r1:200004: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 ()" "${deep_nesting_labels[17]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { printf 'const C: u8 =\n' && repeated_lines_of 100000 '{' && printf '1 pub fn h() -> std::fs::File {}\n' && repeated_lines_of 100000 '}' && printf ';\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 C)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:200003: 読めない形(項目でない字句 ;)"$'\n'"$r1:200004: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 {)" "${deep_nesting_labels[18]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { printf 'const C: () = { let\n' && repeated_lines_of 100000 '(' && printf 'x pub fn h() -> std::fs::File {}\n' && repeated_lines_of 100000 ')' && printf '= v; };\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 C)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:200003: 読めない形(項目でない字句 ;)"$'\n'"$r1:200004: std::fs::File" "${deep_nesting_labels[19]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  place_tree || exit 1
  { printf 'const C: () = { let _x:\n' && repeated_lines_of 100000 'Option<' && printf 'u8 pub fn h() -> std::fs::File {}\n' && repeated_lines_of 100000 '>' && printf '= v; };\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 C)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:200003: 読めない形(項目でない字句 ;)"$'\n'"$r1:200004: std::fs::File" "${deep_nesting_labels[20]}" \
    env PATH="$work/mawk-as-awk-bin:$PATH" bash "$script" "$tree"

  if (ulimit -v "$deep_use_virtual_memory_kib") 2>/dev/null; then
    place_tree || exit 1
    { printf 'use a::{\n' && repeated_lines_of 49999 'b::{' && printf 'c\n' && repeated_lines_of 50000 '}' && printf ';\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
    run_case deny "$r1:100003: std::fs::File" "${deep_nesting_labels[21]}" \
      run_within_virtual_memory_kib "$deep_use_virtual_memory_kib" run_with_mawk_within_cpu_seconds 10 "$tree"

    place_tree || exit 1
    { printf 'use\n' && repeated_lines_of 50000 'a::' && printf '{\n' && repeated_lines_of 200 'Path,' && printf '};\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
    run_case deny "$r1:50204: std::fs::File"$'\n'"$(rebound_path_lines_of 50003 50202)" "${deep_nesting_labels[22]}" \
      run_within_virtual_memory_kib "$deep_use_virtual_memory_kib" run_with_mawk_within_cpu_seconds 5 "$tree"
  else
    report_skipped_cases "ulimit -v で仮想メモリの上限($deep_use_virtual_memory_kib KiB)を掛けられない" "${deep_nesting_labels[@]:21}"
  fi
fi

place_tree || exit 1
printf '#[cfg(test)]\nmod tests {}\nmod x {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: std::fs::File" \
  'D228 #[cfg(test)] の付いた inline の mod tests を閉じた後ろの inline の mod x(#[cfg(test)]<改行>mod tests {}<改行>mod x {}<改行>pub fn g() -> std::fs::File { loop {} })は、パスに tests の段を含めずテストのパスに当たる mod と読まず(cfg(test) の無い、テストのパスに当たる mod を出さず)、最後の行の pub な fn の戻り値の std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'mod m { impl<T> String { extern "C" {} pub fn f(x: T) {} } }' || exit 1
run_case deny "$r1:1: 型引数 T" \
  'D229 inline の mod の中の impl の本体で、extern のブロックを閉じた後ろの pub な fn の引数の型(mod m { impl<T> String { extern "C" {} pub fn f(x: T) {} } })も impl の型引数と読み、型引数 T だけを出して T を出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod tests {\nmod a {}\nmod b {}\n}\n' | place_case || exit 1
run_case deny "$r1:1: cfg(test) の無い、テストのパスに当たる mod"$'\n'"$r1:2: cfg(test) の無い、テストのパスに当たる mod"$'\n'"$r1:3: cfg(test) の無い、テストのパスに当たる mod" \
  'D230 cfg(test) の無い inline の mod tests の中の 2 つの inline の mod(mod tests {<改行>mod a {}<改行>mod b {}<改行>})は、閉じた mod a の後ろの mod b のパスにも tests の段を含め、3 つの mod の行それぞれに cfg(test) の無い、テストのパスに当たる mod を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n#[cfg(test)]\nmod n {\nmod a {}\nmod tests {}\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:8: std::fs::File" \
  'D231 inline の mod の中の #[cfg(test)] の付いた inline の mod の中で、inline の mod を閉じた後ろの mod tests(mod m {<改行>#[cfg(test)]<改行>mod n {<改行>mod a {}<改行>mod tests {}<改行>}<改行>}<改行>pub fn g() -> std::fs::File { loop {} })は、cfg(test) の中と読んで cfg(test) の無い、テストのパスに当たる mod を出さず、最後の行の pub な fn の戻り値の std::fs::File だけを出す' \
  run_with_root "$tree"

d233_label='D233 16 文字の同じ名前の inline の mod(mod abcdefghijklmnop {)を 4000 段に入れ子にしたファイルも、仮想メモリ 256 MiB の上限のうちに読み終え、閉じた後ろに置いた pub な fn の戻り値の std::fs::File を出す'
d233_virtual_memory_kib=262144
if (ulimit -v "$d233_virtual_memory_kib") 2>/dev/null; then
  place_tree || exit 1
  { nested_blocks_of 4000 'mod abcdefghijklmnop {' '' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:8001: std::fs::File" "$d233_label" \
    run_with_root_within_virtual_memory_kib "$d233_virtual_memory_kib" "$tree"
else
  report_skipped_cases "ulimit -v で仮想メモリの上限($d233_virtual_memory_kib KiB)を掛けられない" "$d233_label"
fi

place_tree || exit 1
{ printf 'fn f(\n' && repeated_lines_of 8000 '#[allow(unused)]' && printf 'x: u8) {}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8003: std::fs::File" \
  'D234 fn の引数の並びの頭に外側の属性(#[allow(unused)])を 8000 個続けたファイルも、プロセスごとの CPU 時間 5 秒のうちに読み終えて、属性の行には何も出さず、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
{ repeated_lines_of 8000 'const X: u8 = if true { 1 } else { 2 } + (1 as u8) * u8::MAX;' && printf 'pub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8001: std::fs::File" \
  'D236 初期化式を読む const(const X: u8 = if true { 1 } else { 2 } + (1 as u8) * u8::MAX;)を 8000 行並べたファイルも、プロセスごとの CPU 時間 10 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 10 "$tree"

place_tree || exit 1
{ printf 'fn f() where\n' && repeated_lines_of 8000 "u8: Copy + Fn() -> u8 + 'static," && printf '{}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8003: std::fs::File" \
  "D238 where 句に述語(u8: Copy + Fn() -> u8 + 'static,)を 8000 行続けた fn も、プロセスごとの CPU 時間 5 秒のうちに読み終えて、最後の行の -> std::fs::File を出す" \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
{ printf 'fn f() {\n' && repeated_lines_of 8000 '#[allow(unused)]' && printf 'fn h(#[allow(unused)] x: u8) {}\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8004: std::fs::File" \
  'D242 fn の本体の中の項目の前に外側の属性(#[allow(unused)])を 8000 個続けたファイルも、プロセスごとの CPU 時間 5 秒のうちに読み終えて、属性の行と後ろの fn(fn h(#[allow(unused)] x: u8) {})の行には何も出さず、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
{ printf 'fn f() {\n' && repeated_lines_of 8000 'struct S<T>(T) where T: Copy; let _x = 1; fn h(x: u8) -> u8 { x }' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8003: std::fs::File" \
  'D243 fn の本体の中に項目と文(struct S<T>(T) where T: Copy; let _x = 1; fn h(x: u8) -> u8 { x })を 8000 行並べたファイルも、プロセスごとの CPU 時間 10 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 10 "$tree"

place_tree || exit 1
{ printf 'fn f() {\n' && repeated_lines_of 8000 'const A {} type B {} use c {} struct D m!{}' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8003: std::fs::File" \
  'D244 fn の本体の中に、見出しの終わりの字句が無いまま { } が続く const・type・use と、マクロの呼び出しの括弧が続く struct(const A {} type B {} use c {} struct D m!{})を 8000 行並べたファイルも、前の項目の見出しの中で次の項目の見出しの終わりを探さず、プロセスごとの CPU 時間 5 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
place_case <<<'pub extern "C" fn f() -> std::fs::File { loop {} }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D137 ABI が文字列の、可視性の付いた extern の fn(pub extern "C" fn f() -> std::fs::File { loop {} })は ABI を飛ばして pub な fn と読み、戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub extern r#"C"# fn f() -> std::fs::File { loop {} }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D138 ABI が # を挟む raw 文字列の、可視性の付いた extern の fn(pub extern r#"C"# fn f() -> std::fs::File { loop {} })は ABI を飛ばして pub な fn と読み、戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub extern fn f() -> std::fs::File { loop {} }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D139 ABI の無い、可視性の付いた extern の fn(pub extern fn f() -> std::fs::File { loop {} })は extern を修飾子と読んで pub な fn と読み、戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'struct CodebaseError<T>(T);' || exit 1
run_case deny "$r1:1: 型引数 T" \
  'D140 pub でない driver の名前(CodebaseError)のタプル struct(struct CodebaseError<T>(T);)も照らす項目と読み、型引数 T を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'enum ThreadError<U> { A(U), B { x: std::fs::File } }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 型引数 U" \
  'D141 pub でない driver の名前(ThreadError)の enum(enum ThreadError<U> { A(U), B { x: std::fs::File } })も照らす項目と読み、バリアントのフィールドの std::fs::File と 型引数 U を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'struct CodebaseError<T>(std::fs::File, T);' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 型引数 T" \
  'D142 pub でない driver の名前(CodebaseError)のタプル struct(struct CodebaseError<T>(std::fs::File, T);)は pub でないフィールドも照らし、std::fs::File と 型引数 T を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'union CodebaseError<T> { x: T, y: std::fs::File }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 型引数 T" \
  'D143 pub でない driver の名前(CodebaseError)の union(union CodebaseError<T> { x: T, y: std::fs::File })も照らす項目と読み、pub でないフィールドの std::fs::File と 型引数 T を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'struct CodebaseError<T> { x: T, y: std::fs::File }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 型引数 T" \
  'D144 pub でない driver の名前(CodebaseError)の struct(struct CodebaseError<T> { x: T, y: std::fs::File })は pub でないフィールドも照らし、std::fs::File と 型引数 T を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'struct CodebaseError<T>(T) where T: std::fs::File;' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 型引数 T" \
  'D145 pub でない driver の名前(CodebaseError)のタプル struct のフィールドの後ろの where 句(struct CodebaseError<T>(T) where T: std::fs::File;)も照らし、where 句の std::fs::File と 型引数 T を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'struct CodebaseError<T> where T: std::fs::File { x: T }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 型引数 T" \
  'D146 pub でない driver の名前(CodebaseError)の struct のフィールドの前の where 句(struct CodebaseError<T> where T: std::fs::File { x: T })も照らし、where 句の std::fs::File と 型引数 T を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub const async fn a() -> std::fs::File {}\npub const unsafe fn b() -> std::fs::File {}\npub const extern "C" fn c() -> std::fs::File {}\n' | place_case || exit 1
run_case deny "$r1:1: impl Future"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: std::fs::File" \
  'D147 後ろが async・unsafe・extern の const(pub const async fn a() -> std::fs::File {}<改行>pub const unsafe fn b() -> std::fs::File {}<改行>pub const extern "C" fn c() -> std::fs::File {})は const を修飾子として飛ばして pub な fn と読み、それぞれの行の戻り値の std::fs::File と、async の行の impl Future を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: std::fs::ReadDir" \
  'D149 impl の本体の pub でない trait(impl CodebaseError { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } })は照らす項目の中にある trait と読み、見出しの std::fs::File と、中の fn の戻り値の std::fs::ReadDir を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub trait Outer { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: std::fs::ReadDir" \
  'D150 pub な trait の中の pub でない trait(pub trait Outer { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } })は照らす項目の中にある trait と読み、見出しの std::fs::File と、中の fn の戻り値の std::fs::ReadDir を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub unsafe extern "C" { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: std::fs::ReadDir" \
  'D151 pub な extern のブロックの中の pub でない trait(pub unsafe extern "C" { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } })は照らす項目の中にある trait と読み、見出しの std::fs::File と、中の fn の戻り値の std::fs::ReadDir を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { trait Outer { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } } }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: std::fs::ReadDir" \
  'D152 impl の本体の pub でない trait の中の pub でない trait(impl CodebaseError { trait Outer { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } } })は、照らす項目の中にある trait の中にあるので照らす項目の中にある trait と読み、見出しの std::fs::File と、中の fn の戻り値の std::fs::ReadDir を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { unsafe extern "C" { fn f() -> std::fs::File; } }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D153 impl の本体の pub でない extern のブロック(impl CodebaseError { unsafe extern "C" { fn f() -> std::fs::File; } })は照らす項目の中にある extern のブロックと読み、中の pub でない fn の戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub trait Outer { unsafe extern "C" { fn f() -> std::fs::File; } }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D154 pub な trait の中の pub でない extern のブロック(pub trait Outer { unsafe extern "C" { fn f() -> std::fs::File; } })は照らす項目の中にある extern のブロックと読み、中の pub でない fn の戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub unsafe extern "C" { unsafe extern "C" { fn f() -> std::fs::File; } }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D155 pub な extern のブロックの中の pub でない extern のブロック(pub unsafe extern "C" { unsafe extern "C" { fn f() -> std::fs::File; } })は照らす項目の中にある extern のブロックと読み、中の pub でない fn の戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { trait Outer { unsafe extern "C" { fn f() -> std::fs::File; } } }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D156 impl の本体の pub でない trait の中の pub でない extern のブロック(impl CodebaseError { trait Outer { unsafe extern "C" { fn f() -> std::fs::File; } } })は、照らす項目の中にある trait の中にあるので照らす項目の中にある extern のブロックと読み、中の pub でない fn の戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { unsafe extern "C" { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } } }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: std::fs::ReadDir" \
  'D157 impl の本体の pub でない extern のブロックの中の pub でない trait(impl CodebaseError { unsafe extern "C" { trait Tr: std::fs::File { fn f() -> std::fs::ReadDir; } } })は、照らす項目の中にある extern のブロックの中にあるので照らす項目の中にある trait と読み、見出しの std::fs::File と、中の fn の戻り値の std::fs::ReadDir を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { unsafe extern "C" { unsafe extern "C" { fn f() -> std::fs::File; } } }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D158 impl の本体の pub でない extern のブロックの中の pub でない extern のブロック(impl CodebaseError { unsafe extern "C" { unsafe extern "C" { fn f() -> std::fs::File; } } })は、照らす項目の中にある extern のブロックの中にあるので照らす項目の中にある extern のブロックと読み、中の pub でない fn の戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { trait Tr<T> { async fn f(); fn g<U>(); } }' || exit 1
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: impl Future"$'\n'"$r1:1: 型引数 U" \
  'D159 impl の本体の pub でない trait(impl CodebaseError { trait Tr<T> { async fn f(); fn g<U>(); } })は照らす項目の中にある trait と読み、見出しの 型引数 T と、中の async の fn の impl Future と、中の fn の 型引数 U を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
trait Tr {
const A: std::fs::File;
type T: std::fs::Metadata = std::fs::ReadDir;
}
unsafe extern "C" {
static B: std::fs::File;
}
}
RS
run_case deny "$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::Metadata"$'\n'"$r1:4: std::fs::ReadDir"$'\n'"$r1:7: std::fs::File" \
  'D160 impl の本体の pub でない trait の中の関連 const と関連型と、impl の本体の pub でない extern のブロックの中の static(impl CodebaseError {<改行>trait Tr {<改行>const A: std::fs::File;<改行>type T: std::fs::Metadata = std::fs::ReadDir;<改行>}<改行>unsafe extern "C" {<改行>static B: std::fs::File;<改行>}<改行>})は、照らす項目の中にある trait・extern のブロックの中の pub でない項目として照らし、関連 const の型の std::fs::File と、関連型の境界の std::fs::Metadata と右辺の std::fs::ReadDir と、static の型の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
trait A { trait B { trait C: std::fs::File { fn f() -> std::fs::ReadDir; } } }
trait D { trait E { unsafe extern "C" { fn g() -> std::fs::File; } } }
unsafe extern "C" { unsafe extern "C" { unsafe extern "C" { fn h() -> std::fs::File; } } }
}
RS
run_case deny "$r1:2: std::fs::File"$'\n'"$r1:2: std::fs::ReadDir"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::File" \
  'D161 impl の本体に 3 段に入れ子にした pub でない trait・extern のブロック(impl CodebaseError {<改行>trait A { trait B { trait C: std::fs::File { fn f() -> std::fs::ReadDir; } } }<改行>trait D { trait E { unsafe extern "C" { fn g() -> std::fs::File; } } }<改行>unsafe extern "C" { unsafe extern "C" { unsafe extern "C" { fn h() -> std::fs::File; } } }<改行>})は、どの段も照らす項目の中にある trait・extern のブロックの中にあるので、最も内側の trait・extern のブロックも照らす項目の中にあると読み、2 行目の見出しの std::fs::File と中の fn の戻り値の std::fs::ReadDir と、3 行目・4 行目の中の pub でない fn の戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { unsafe extern "C" { async fn f(); fn g<U>(); } }' || exit 1
run_case deny "$r1:1: impl Future"$'\n'"$r1:1: 型引数 U" \
  'D162 impl の本体の pub でない extern のブロックの中の、async の fn と型引数を宣言した fn(impl CodebaseError { unsafe extern "C" { async fn f(); fn g<U>(); } })は、照らす項目の中にある extern のブロックの中の fn として照らし、async の fn の impl Future と、型引数 U を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
extern { fn f() -> std::fs::File; }
unsafe extern { fn g() -> std::fs::File; }
}
pub trait Tr {
extern { fn h() -> std::fs::File; }
unsafe extern { fn i() -> std::fs::File; }
}
RS
run_case deny "$r1:2: std::fs::File"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: std::fs::File" \
  'D163 impl の本体と pub な trait の中の、ABI の文字列の無い extern のブロック(impl CodebaseError {<改行>extern { fn f() -> std::fs::File; }<改行>unsafe extern { fn g() -> std::fs::File; }<改行>}<改行>pub trait Tr {<改行>extern { fn h() -> std::fs::File; }<改行>unsafe extern { fn i() -> std::fs::File; }<改行>})は照らす項目の中にある extern のブロックと読み、中の pub でない fn の戻り値の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
trait Outer {
trait Tr: std::fs::File { fn f() -> std::fs::File; }
unsafe extern "C" { fn g() -> std::fs::File; }
}
unsafe extern "C" {
trait Tr: std::fs::File { fn h() -> std::fs::File; }
unsafe extern "C" { fn i() -> std::fs::File; }
}
pub fn j() -> std::fs::File { loop {} }
RS
run_case deny "$r1:9: std::fs::File" \
  'D164 pub でない trait と pub でない extern のブロックの中の、pub でない trait・extern のブロック(trait Outer {<改行>trait Tr: std::fs::File { fn f() -> std::fs::File; }<改行>unsafe extern "C" { fn g() -> std::fs::File; }<改行>}<改行>unsafe extern "C" {<改行>trait Tr: std::fs::File { fn h() -> std::fs::File; }<改行>unsafe extern "C" { fn i() -> std::fs::File; }<改行>}<改行>pub fn j() -> std::fs::File { loop {} })は照らす項目の中にあると読まず、見出しの std::fs::File も中の fn の戻り値の std::fs::File も出さず、最後の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { trait Tr where Self: std::fs::File { fn f(); } }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'D165 impl の本体の pub でない trait の見出しの where 節(impl CodebaseError { trait Tr where Self: std::fs::File { fn f(); } })は、照らす項目の中にある trait の見出しとして照らし、where 節の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { struct S<T: std::fs::Metadata>(std::fs::File, pub std::fs::ReadDir, T) where T: std::fs::DirEntry; }' || exit 1
run_case deny "$r1:1: std::fs::Metadata"$'\n'"$r1:1: std::fs::ReadDir"$'\n'"$r1:1: std::fs::DirEntry"$'\n'"$r1:1: 型引数 T" \
  'D166 impl の本体の pub でない、型引数を宣言したタプル struct(impl CodebaseError { struct S<T: std::fs::Metadata>(std::fs::File, pub std::fs::ReadDir, T) where T: std::fs::DirEntry; })は照らす項目と読み、見出しの型引数の境界の std::fs::Metadata と、pub なフィールドの std::fs::ReadDir と、) の後ろの where 節の std::fs::DirEntry と、型引数 T を出し、pub でないフィールドの std::fs::File は出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { union U<V> { a: std::fs::Metadata, pub b: std::fs::File, pub c: V } }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 型引数 V" \
  'D167 impl の本体の pub でない、型引数を宣言した union(impl CodebaseError { union U<V> { a: std::fs::Metadata, pub b: std::fs::File, pub c: V } })は照らす項目と読み、pub なフィールドの std::fs::File と型引数 V を出し、pub でないフィールドの std::fs::Metadata は出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { enum E<T: std::fs::ReadDir> { A(std::fs::Metadata), B { c: std::fs::File }, C(T) } }' || exit 1
run_case deny "$r1:1: std::fs::ReadDir"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:1: std::fs::Metadata"$'\n'"$r1:1: 型引数 T" \
  'D168 impl の本体の pub でない、型引数を宣言した enum(impl CodebaseError { enum E<T: std::fs::ReadDir> { A(std::fs::Metadata), B { c: std::fs::File }, C(T) } })は照らす項目と読み、見出しの型引数の境界の std::fs::ReadDir と、タプルのバリアントのフィールドの std::fs::Metadata と、名前付きフィールドのバリアントのフィールドの std::fs::File と、型引数 T を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
fn f() {}
static A: std::fs::File;
use std::fs::File;
use std::fs::{Metadata, ReadDir};
use ::std::fs::DirEntry;
fn g() {}
static B: ::std::fs::ReadDir;
}
RS
run_case deny "$r1:3: std::fs::File"$'\n'"$r1:4: File"$'\n'"$r1:5: Metadata"$'\n'"$r1:5: ReadDir"$'\n'"$r1:6: DirEntry"$'\n'"$r1:8: ::std::fs::ReadDir" \
  'D169 impl の本体の項目の並びの中ほどにある pub でない static と use と、並びの最後の pub でない static(impl CodebaseError {<改行>fn f() {}<改行>static A: std::fs::File;<改行>use std::fs::File;<改行>use std::fs::{Metadata, ReadDir};<改行>use ::std::fs::DirEntry;<改行>fn g() {}<改行>static B: ::std::fs::ReadDir;<改行>})は照らす項目と読み、static の型の std::fs::File と ::std::fs::ReadDir と、use の葉の File と、{…} の中の葉の Metadata と ReadDir と、:: で始まる use の葉の DirEntry を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Tr {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
pub(crate) trait Tq {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
RS
run_case deny "$r1:2: std::fs::File"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:5: std::fs::Metadata"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: File"$'\n'"$r1:10: std::fs::File"$'\n'"$r1:11: std::fs::File"$'\n'"$r1:12: std::fs::File"$'\n'"$r1:13: std::fs::File"$'\n'"$r1:13: std::fs::Metadata"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:15: File" \
  'D170 pub な trait と pub(crate) な trait の本体に置いた、pub でない struct・タプル struct・#[cfg(test)] を付けた union・enum・static・use の 6 行(struct S { a: std::fs::Metadata, pub b: std::fs::File }<改行>struct T(std::fs::Metadata, pub std::fs::File);<改行>#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }<改行>enum E { A(std::fs::Metadata), B { c: std::fs::File } }<改行>static A: std::fs::File;<改行>use std::fs::File;)(pub trait Tr {<改行><6 行><改行>}<改行>pub(crate) trait Tq {<改行><6 行><改行>})は照らす項目と読み、struct・タプル struct・union の pub なフィールドの std::fs::File と、enum のバリアントのフィールドの std::fs::Metadata と std::fs::File と、static の型の std::fs::File と、use の葉の File を出し、struct・タプル struct・union の pub でないフィールドの std::fs::Metadata は出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
trait Tr {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
trait Ti {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
}
}
RS
run_case deny "$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:6: std::fs::Metadata"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:8: File"$'\n'"$r1:10: std::fs::File"$'\n'"$r1:11: std::fs::File"$'\n'"$r1:12: std::fs::File"$'\n'"$r1:13: std::fs::File"$'\n'"$r1:13: std::fs::Metadata"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:15: File" \
  'D171 impl の本体の pub でない trait の本体と、その中の pub でない trait の本体に置いた D170 の 6 行(impl CodebaseError {<改行>trait Tr {<改行><6 行><改行>trait Ti {<改行><6 行><改行>}<改行>}<改行>})は照らす項目と読み、どちらの 6 行もD170 と同じく struct・タプル struct・union の pub なフィールドの std::fs::File と、enum のバリアントのフィールドの std::fs::Metadata と std::fs::File と、static の型の std::fs::File と、use の葉の File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { struct S<T> where T: std::fs::ReadDir { a: std::fs::Metadata, pub b: std::fs::File, pub(super) c: std::fs::DirEntry, pub(in crate) d: std::fs::Permissions, e: T } }' || exit 1
run_case deny "$r1:1: std::fs::ReadDir"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:1: std::fs::DirEntry"$'\n'"$r1:1: std::fs::Permissions"$'\n'"$r1:1: 型引数 T" \
  'D172 impl の本体の pub でない、where 節を持つ struct(impl CodebaseError { struct S<T> where T: std::fs::ReadDir { a: std::fs::Metadata, pub b: std::fs::File, pub(super) c: std::fs::DirEntry, pub(in crate) d: std::fs::Permissions, e: T } })は照らす項目と読み、where 節の std::fs::ReadDir と、pub・pub(super)・pub(in crate) のフィールドの std::fs::File と std::fs::DirEntry と std::fs::Permissions と、型引数 T を出し、pub でないフィールドの std::fs::Metadata は出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Outer {
trait Tr {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
trait Ti {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
}
}
RS
run_case deny "$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:6: std::fs::Metadata"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:8: File"$'\n'"$r1:10: std::fs::File"$'\n'"$r1:11: std::fs::File"$'\n'"$r1:12: std::fs::File"$'\n'"$r1:13: std::fs::File"$'\n'"$r1:13: std::fs::Metadata"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:15: File" \
  'D173 pub な trait の中の pub でない trait の本体と、その中の pub でない trait の本体(trait の 3 段目)に置いた D170 の 6 行(pub trait Outer {<改行>trait Tr {<改行><6 行><改行>trait Ti {<改行><6 行><改行>}<改行>}<改行>})は照らす項目と読み、どちらの 6 行もD170 と同じく struct・タプル struct・union の pub なフィールドの std::fs::File と、enum のバリアントのフィールドの std::fs::Metadata と std::fs::File と、static の型の std::fs::File と、use の葉の File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
struct PathBuf { pub a: std::fs::File }
union String { pub a: std::fs::File }
enum Path { A(std::fs::File) }
trait Ti {
struct PathBuf { pub a: std::fs::File }
union String { pub a: std::fs::File }
enum Path { A(std::fs::File) }
}
}
pub trait Tp {
struct PathBuf { pub a: std::fs::File }
union String { pub a: std::fs::File }
enum Path { A(std::fs::File) }
trait Tt {
struct PathBuf { pub a: std::fs::File }
union String { pub a: std::fs::File }
enum Path { A(std::fs::File) }
}
}
RS
run_case deny "$r1:2: std::fs::File"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:8: std::fs::File"$'\n'"$r1:12: std::fs::File"$'\n'"$r1:13: std::fs::File"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:17: std::fs::File"$'\n'"$r1:18: std::fs::File" \
  'D174 impl の本体と、impl の本体の pub でない trait と、pub な trait と、pub な trait の中の pub でない trait の本体の 4 か所に置いた、許可表の名前の pub でない struct・union・enum の 3 行(struct PathBuf { pub a: std::fs::File }<改行>union String { pub a: std::fs::File }<改行>enum Path { A(std::fs::File) })(impl CodebaseError {<改行><3 行><改行>trait Ti {<改行><3 行><改行>}<改行>}<改行>pub trait Tp {<改行><3 行><改行>trait Tt {<改行><3 行><改行>}<改行>})は、許可表の名前を定義した項目を出さず、フィールドの std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
struct ConfigFileError { a: std::fs::Metadata, pub b: std::fs::File }
union ThreadError { a: std::fs::Metadata, pub b: std::fs::File }
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
trait Ti {
struct ConfigFileError { a: std::fs::Metadata, pub b: std::fs::File }
union ThreadError { a: std::fs::Metadata, pub b: std::fs::File }
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
}
}
pub trait Tp {
struct ConfigFileError { a: std::fs::Metadata, pub b: std::fs::File }
union ThreadError { a: std::fs::Metadata, pub b: std::fs::File }
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
trait Tt {
struct ConfigFileError { a: std::fs::Metadata, pub b: std::fs::File }
union ThreadError { a: std::fs::Metadata, pub b: std::fs::File }
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
}
}
RS
run_case deny "$r1:2: std::fs::File"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:8: std::fs::File"$'\n'"$r1:12: std::fs::File"$'\n'"$r1:13: std::fs::File"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:17: std::fs::File"$'\n'"$r1:18: std::fs::File" \
  'D175 D174 と同じ 4 か所に置いた、driver の名前の pub でない struct・union・タプル struct の 3 行(struct ConfigFileError { a: std::fs::Metadata, pub b: std::fs::File }<改行>union ThreadError { a: std::fs::Metadata, pub b: std::fs::File }<改行>struct ConfigFileError(std::fs::Metadata, pub std::fs::File);)は、pub でないフィールドの std::fs::Metadata を照らさず、pub なフィールドの std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
trait Tr {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
mod m {
trait Tm {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
}
trait Outer {
trait Ti {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
}
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:29: std::fs::File" \
  'D176 照らさない trait の本体(pub でない trait と、pub でない mod の中の pub でない trait と、pub でない trait の中の pub でない trait)に置いた D170 の 6 行(trait Tr {<改行><6 行><改行>}<改行>mod m {<改行>trait Tm {<改行><6 行><改行>}<改行>}<改行>trait Outer {<改行>trait Ti {<改行><6 行><改行>}<改行>}<改行>pub fn g() -> std::fs::File { loop {} })は照らさず、6 行のどれも出さず、最後の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
fn f() {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
trait Ti {
fn f() {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
}
}
pub trait Tp {
fn f() {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
trait Tt {
fn f() {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
}
}
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:41: std::fs::File" \
  'D177 impl の本体と、impl の本体の pub でない trait と、pub な trait と、pub な trait の中の pub でない trait の、fn の本体の中に置いた D170 の 6 行(impl CodebaseError {<改行>fn f() {<改行><6 行><改行>}<改行>trait Ti {<改行>fn f() {<改行><6 行><改行>}<改行>}<改行>}<改行>pub trait Tp {<改行>fn f() {<改行><6 行><改行>}<改行>trait Tt {<改行>fn f() {<改行><6 行><改行>}<改行>}<改行>}<改行>pub fn g() -> std::fs::File { loop {} })は、項目の並びでないので照らさず、6 行のどれも出さず、最後の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
unsafe extern "C" {
trait Tr {
struct S { a: std::fs::Metadata, pub b: std::fs::File }
struct T(std::fs::Metadata, pub std::fs::File);
#[cfg(test)] union U { a: std::fs::Metadata, pub b: std::fs::File }
enum E { A(std::fs::Metadata), B { c: std::fs::File } }
static A: std::fs::File;
use std::fs::File;
}
}
}
RS
run_case deny "$r1:4: std::fs::File"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:7: std::fs::Metadata"$'\n'"$r1:8: std::fs::File"$'\n'"$r1:9: File" \
  'D178 impl の本体の pub でない extern のブロックの中の pub でない trait の本体に置いた D170 の 6 行(impl CodebaseError {<改行>unsafe extern "C" {<改行>trait Tr {<改行><6 行><改行>}<改行>}<改行>})は照らす項目と読み、D170 と同じく struct・タプル struct・union の pub なフィールドの std::fs::File と、enum のバリアントのフィールドの std::fs::Metadata と std::fs::File と、static の型の std::fs::File と、use の葉の File を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
/// d
static A: std::fs::File;
#[cfg(test)] #[doc(hidden)] static B: std::fs::ReadDir;
enum E {
#[cfg(test)] A(std::fs::File),
/// d
B(std::fs::ReadDir),
}
struct S {
#[cfg(test)] pub a: std::fs::File,
/// d
pub b: std::fs::ReadDir,
}
}
RS
run_case deny "$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::ReadDir"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:8: std::fs::ReadDir"$'\n'"$r1:11: std::fs::File"$'\n'"$r1:13: std::fs::ReadDir" \
  'D179 impl の本体の、外側の doc コメントか 2 つの属性が付いた pub でない static と、属性か外側の doc コメントが付いたバリアントとフィールド(impl CodebaseError {<改行>/// d<改行>static A: std::fs::File;<改行>#[cfg(test)] #[doc(hidden)] static B: std::fs::ReadDir;<改行>enum E {<改行>#[cfg(test)] A(std::fs::File),<改行>/// d<改行>B(std::fs::ReadDir),<改行>}<改行>struct S {<改行>#[cfg(test)] pub a: std::fs::File,<改行>/// d<改行>pub b: std::fs::ReadDir,<改行>}<改行>})は照らす項目と読み、static の型の std::fs::File と std::fs::ReadDir と、バリアントのフィールドの std::fs::File と std::fs::ReadDir と、pub なフィールドの std::fs::File と std::fs::ReadDir を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:9: *"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: *"$'\n'"$r1:11: *"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:15: 型引数 X"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:17: std::fs::Metadata" \
  'D180 impl の本体に置いた、use の 10 行(use std::io::Result;<改行>use std::io::{Result};<改行>use std::io::Error as Result;<改行>use ::std::io::Result;<改行>use std::{io::{Result}};<改行>use ::std::path::{Path, PathBuf};<改行>use std::{io::Read as _, path::Path};<改行>use std::{fs::*, io::Result};<改行>use std::fs::{*};<改行>use std::fs::*;)と、定義の 10 行(mod io {}<改行>struct Result;<改行>struct ConfigFileError(std::fs::Metadata, pub std::fs::File);<改行>struct ThreadError<X>(X);<改行>union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }<改行>enum ThreadError { A(std::fs::Metadata) }<改行>union Option { a: u8 }<改行>enum Vec {}<改行>type String = Path;<改行>trait Send {})(impl CodebaseError {<改行><use の 10 行><改行><定義の 10 行><改行>})は、Result を許可表と違うパスへ結んだ use の行に 許可表と違うパスへ結んだ名前 Result を、glob の use の行に * を出し、許可表の結ぶものへ結んだ use と as _ の use は出さず、定義の 10 行は 許可表の名前を定義した項目 を出さず、driver の名前を pub でないフィールドまで照らす項目と読み替えず、pub なフィールドの std::fs::File と、型引数 X と、enum のバリアントのフィールドの std::fs::Metadata だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl Send for CodebaseError {
#[cfg(test)] use std::io::Result;
use std::io::{Result};
/** d */ use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
/** d */ use std::fs::{*};
#[cfg(test)] use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:9: *"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: *"$'\n'"$r1:11: *"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:15: 型引数 X"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:17: std::fs::Metadata" \
  'D181 trait の impl の本体に置いた、D180 の use の 10 行の 1 行目と 10 行目に #[cfg(test)] を、3 行目と 9 行目に /** d */ を付けたものと、D180 の定義の 10 行(impl Send for CodebaseError {<改行><属性と doc コメントを付けた use の 10 行><改行><定義の 10 行><改行>})は、D180 と同じ違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Tp {
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:9: *"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: *"$'\n'"$r1:11: *"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:15: 型引数 X"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:17: std::fs::Metadata" \
  'D182 pub な trait の本体に置いた D180 の use の 10 行と定義の 10 行(pub trait Tp {<改行><use の 10 行><改行><定義の 10 行><改行>})は、D180 と同じ違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub(crate) trait Tq {
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:9: *"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: *"$'\n'"$r1:11: *"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:15: 型引数 X"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:17: std::fs::Metadata" \
  'D183 pub(crate) な trait の本体に置いた D180 の use の 10 行と定義の 10 行(pub(crate) trait Tq {<改行><use の 10 行><改行><定義の 10 行><改行>})は、D180 と同じ違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
trait Tr {
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
}
RS
run_case deny "$r1:12: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:13: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:14: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:15: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:16: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:17: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:20: *"$'\n'"$r1:20: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:21: *"$'\n'"$r1:22: *" \
  'D184 pub でない trait の本体に置いた、D180 の定義の 10 行と、D180 の use の 10 行の前に use std::option::Option::{self}; を足した use の 11 行(trait Tr {<改行><定義の 10 行><改行><use の 11 行><改行>})は照らす項目と読まず、use の行の 許可表と違うパスへ結んだ名前 Option と 許可表と違うパスへ結んだ名前 Result と * だけを出し、定義の 10 行はどれも出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
trait To {
trait Ti {
use std::fs::*;
use std::fs::{*};
use std::{fs::*, io::Result};
use std::{io::Read as _, path::Path};
use ::std::path::{Path, PathBuf};
use std::{io::{Result}};
use ::std::io::Result;
use std::io::Error as Result;
use std::io::{Result};
use std::io::Result;
use std::option::Option::{self};
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
RS
run_case deny "$r1:3: *"$'\n'"$r1:4: *"$'\n'"$r1:5: *"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:12: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:13: 許可表と違うパスへ結んだ名前 Option" \
  'D185 pub でない trait の中の pub でない trait の本体に置いた、D184 の use の 11 行を逆の順にしたもの(use std::fs::*; で始まり use std::option::Option::{self}; で終わる)と、D180 の定義の 10 行(trait To {<改行>trait Ti {<改行><逆の順の use の 11 行><改行><定義の 10 行><改行>}<改行>})は、D184 と同じく use の行の 許可表と違うパスへ結んだ名前 Option と 許可表と違うパスへ結んだ名前 Result と * だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
extern "C" {
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
RS
run_case deny "$r1:3: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: *"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:12: *"$'\n'"$r1:15: std::fs::File"$'\n'"$r1:16: 型引数 X"$'\n'"$r1:17: std::fs::File"$'\n'"$r1:18: std::fs::Metadata" \
  'D186 impl の本体の pub でない extern のブロックの本体に置いた D180 の use の 10 行と定義の 10 行(impl CodebaseError {<改行>extern "C" {<改行><use の 10 行><改行><定義の 10 行><改行>}<改行>})は、D180 と同じ形の違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
trait Tr {
extern "C" {
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
use std::fs::*;
use std::fs::{*};
use std::{fs::*, io::Result};
use std::{io::Read as _, path::Path};
use ::std::path::{Path, PathBuf};
use std::{io::{Result}};
use ::std::io::Result;
use std::io::Error as Result;
use std::io::{Result};
use std::io::Result;
use std::option::Option::{self};
}
}
RS
run_case deny "$r1:13: *"$'\n'"$r1:14: *"$'\n'"$r1:15: *"$'\n'"$r1:15: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:18: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:19: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:20: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:21: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:22: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:23: 許可表と違うパスへ結んだ名前 Option" \
  'D187 pub でない trait の本体の pub でない extern のブロックの本体に置いた、D180 の定義の 10 行と D185 の逆の順の use の 11 行(trait Tr {<改行>extern "C" {<改行><定義の 10 行><改行><逆の順の use の 11 行><改行>}<改行>})は、D184 と同じく use の行の 許可表と違うパスへ結んだ名前 Option と 許可表と違うパスへ結んだ名前 Result と * だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
mod m {
mod io {}
#[cfg(test)] struct Result;
#[cfg(test)] struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
/** d */ struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
/** d */ union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
}
}
RS
run_case deny "$r1:3: 許可表の名前を定義した項目 io"$'\n'"$r1:4: 許可表の名前を定義した項目 Result"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:5: std::fs::Metadata"$'\n'"$r1:6: 型引数 X"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:7: std::fs::Metadata"$'\n'"$r1:8: std::fs::Metadata"$'\n'"$r1:9: 許可表の名前を定義した項目 Option"$'\n'"$r1:10: 許可表の名前を定義した項目 Vec"$'\n'"$r1:11: 許可表の名前を定義した項目 String"$'\n'"$r1:12: 許可表の名前を定義した項目 Send"$'\n'"$r1:13: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:14: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:15: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:16: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:17: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:18: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:21: *"$'\n'"$r1:21: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:22: *"$'\n'"$r1:23: *" \
  'D188 impl の本体の inline の mod の本体に置いた、D180 の定義の 10 行の 2 行目と 3 行目に #[cfg(test)] を、4 行目と 7 行目に /** d */ を付けたものと、D184 の use の 11 行(impl CodebaseError {<改行>mod m {<改行><属性と doc コメントを付けた定義の 10 行><改行><use の 11 行><改行>}<改行>})は、driver の名前でない名前を定義した項目の行に 許可表の名前を定義した項目 を出し、driver の名前のタプル struct と union は pub でないフィールドも照らして std::fs::Metadata と std::fs::File を、driver の名前の enum はバリアントのフィールドの std::fs::Metadata を、driver の名前の型引数を宣言したタプル struct は 型引数 X を出し、use の行の 許可表と違うパスへ結んだ名前 Option と 許可表と違うパスへ結んだ名前 Result と * を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern "C" {
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: *"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:12: *"$'\n'"$r1:13: 許可表の名前を定義した項目 io"$'\n'"$r1:14: 許可表の名前を定義した項目 Result"$'\n'"$r1:15: std::fs::File"$'\n'"$r1:15: std::fs::Metadata"$'\n'"$r1:16: 型引数 X"$'\n'"$r1:17: std::fs::File"$'\n'"$r1:17: std::fs::Metadata"$'\n'"$r1:18: std::fs::Metadata"$'\n'"$r1:19: 許可表の名前を定義した項目 Option"$'\n'"$r1:20: 許可表の名前を定義した項目 Vec"$'\n'"$r1:21: 許可表の名前を定義した項目 String"$'\n'"$r1:22: 許可表の名前を定義した項目 Send" \
  'D189 ファイルの直下の pub でない extern のブロックの本体に置いた D184 の use の 11 行と D180 の定義の 10 行(extern "C" {<改行><use の 11 行><改行><定義の 10 行><改行>})は、D188 と同じく、driver の名前でない名前を定義した項目の行に 許可表の名前を定義した項目 を、driver の名前のタプル struct と union の pub でないフィールドを含む std::fs::Metadata と std::fs::File と、driver の名前の enum のバリアントのフィールドの std::fs::Metadata と、型引数 X と、use の行の 許可表と違うパスへ結んだ名前 Option と 許可表と違うパスへ結んだ名前 Result と * を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
mod m {
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: *"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:12: *"$'\n'"$r1:13: 許可表の名前を定義した項目 io"$'\n'"$r1:14: 許可表の名前を定義した項目 Result"$'\n'"$r1:15: std::fs::File"$'\n'"$r1:15: std::fs::Metadata"$'\n'"$r1:16: 型引数 X"$'\n'"$r1:17: std::fs::File"$'\n'"$r1:17: std::fs::Metadata"$'\n'"$r1:18: std::fs::Metadata"$'\n'"$r1:19: 許可表の名前を定義した項目 Option"$'\n'"$r1:20: 許可表の名前を定義した項目 Vec"$'\n'"$r1:21: 許可表の名前を定義した項目 String"$'\n'"$r1:22: 許可表の名前を定義した項目 Send" \
  'D190 ファイルの直下の pub でない inline の mod の本体に置いた D184 の use の 11 行と D180 の定義の 10 行(mod m {<改行><use の 11 行><改行><定義の 10 行><改行>})は、D189 と同じ行に同じ違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
#[cfg(test)]
mod m {
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
RS
run_case deny "$r1:3: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:12: *"$'\n'"$r1:13: *"$'\n'"$r1:14: 許可表の名前を定義した項目 io"$'\n'"$r1:15: 許可表の名前を定義した項目 Result"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:16: std::fs::Metadata"$'\n'"$r1:17: 型引数 X"$'\n'"$r1:18: std::fs::File"$'\n'"$r1:18: std::fs::Metadata"$'\n'"$r1:19: std::fs::Metadata"$'\n'"$r1:20: 許可表の名前を定義した項目 Option"$'\n'"$r1:21: 許可表の名前を定義した項目 Vec"$'\n'"$r1:22: 許可表の名前を定義した項目 String"$'\n'"$r1:23: 許可表の名前を定義した項目 Send" \
  'D191 #[cfg(test)] を付けた、ファイルの直下の pub でない inline の mod の本体に置いた D184 の use の 11 行と D180 の定義の 10 行(#[cfg(test)]<改行>mod m {<改行><use の 11 行><改行><定義の 10 行><改行>})は、D189 の違反の行を 1 行下げたものを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
trait Tr {
mod m {
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
RS
run_case deny "$r1:3: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:12: *"$'\n'"$r1:13: *"$'\n'"$r1:14: 許可表の名前を定義した項目 io"$'\n'"$r1:15: 許可表の名前を定義した項目 Result"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:16: std::fs::Metadata"$'\n'"$r1:17: 型引数 X"$'\n'"$r1:18: std::fs::File"$'\n'"$r1:18: std::fs::Metadata"$'\n'"$r1:19: std::fs::Metadata"$'\n'"$r1:20: 許可表の名前を定義した項目 Option"$'\n'"$r1:21: 許可表の名前を定義した項目 Vec"$'\n'"$r1:22: 許可表の名前を定義した項目 String"$'\n'"$r1:23: 許可表の名前を定義した項目 Send" \
  'D192 pub でない trait の本体の inline の mod の本体に置いた D184 の use の 11 行と D180 の定義の 10 行(trait Tr {<改行>mod m {<改行><use の 11 行><改行><定義の 10 行><改行>}<改行>})は、D189 と同じ形の違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
trait Ti {
mod m {
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
}
RS
run_case deny "$r1:4: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:12: *"$'\n'"$r1:12: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:13: *"$'\n'"$r1:14: *"$'\n'"$r1:15: 許可表の名前を定義した項目 io"$'\n'"$r1:16: 許可表の名前を定義した項目 Result"$'\n'"$r1:17: std::fs::File"$'\n'"$r1:17: std::fs::Metadata"$'\n'"$r1:18: 型引数 X"$'\n'"$r1:19: std::fs::File"$'\n'"$r1:19: std::fs::Metadata"$'\n'"$r1:20: std::fs::Metadata"$'\n'"$r1:21: 許可表の名前を定義した項目 Option"$'\n'"$r1:22: 許可表の名前を定義した項目 Vec"$'\n'"$r1:23: 許可表の名前を定義した項目 String"$'\n'"$r1:24: 許可表の名前を定義した項目 Send" \
  'D193 impl の本体の pub でない trait の本体の inline の mod の本体に置いた D184 の use の 11 行と D180 の定義の 10 行(impl CodebaseError {<改行>trait Ti {<改行>mod m {<改行><use の 11 行><改行><定義の 10 行><改行>}<改行>}<改行>})は、D189 と同じ形の違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
extern "C" {
mod m {
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
}
RS
run_case deny "$r1:4: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:12: *"$'\n'"$r1:12: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:13: *"$'\n'"$r1:14: *"$'\n'"$r1:15: 許可表の名前を定義した項目 io"$'\n'"$r1:16: 許可表の名前を定義した項目 Result"$'\n'"$r1:17: std::fs::File"$'\n'"$r1:17: std::fs::Metadata"$'\n'"$r1:18: 型引数 X"$'\n'"$r1:19: std::fs::File"$'\n'"$r1:19: std::fs::Metadata"$'\n'"$r1:20: std::fs::Metadata"$'\n'"$r1:21: 許可表の名前を定義した項目 Option"$'\n'"$r1:22: 許可表の名前を定義した項目 Vec"$'\n'"$r1:23: 許可表の名前を定義した項目 String"$'\n'"$r1:24: 許可表の名前を定義した項目 Send" \
  'D194 impl の本体の pub でない extern のブロックの本体の inline の mod の本体に置いた D184 の use の 11 行と D180 の定義の 10 行(impl CodebaseError {<改行>extern "C" {<改行>mod m {<改行><use の 11 行><改行><定義の 10 行><改行>}<改行>}<改行>})は、D189 と同じ形の違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
extern "C" {
extern "C" {
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
}
RS
run_case deny "$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:12: *"$'\n'"$r1:13: *"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:17: 型引数 X"$'\n'"$r1:18: std::fs::File"$'\n'"$r1:19: std::fs::Metadata" \
  'D195 impl の本体の pub でない extern のブロックの中の pub でない extern のブロックの本体に置いた D180 の use の 10 行と定義の 10 行(impl CodebaseError {<改行>extern "C" {<改行>extern "C" {<改行><use の 10 行><改行><定義の 10 行><改行>}<改行>}<改行>})は、D180 と同じ形の違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern "C" {
extern "C" {
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
RS
run_case deny "$r1:3: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:12: *"$'\n'"$r1:13: *"$'\n'"$r1:14: 許可表の名前を定義した項目 io"$'\n'"$r1:15: 許可表の名前を定義した項目 Result"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:16: std::fs::Metadata"$'\n'"$r1:17: 型引数 X"$'\n'"$r1:18: std::fs::File"$'\n'"$r1:18: std::fs::Metadata"$'\n'"$r1:19: std::fs::Metadata"$'\n'"$r1:20: 許可表の名前を定義した項目 Option"$'\n'"$r1:21: 許可表の名前を定義した項目 Vec"$'\n'"$r1:22: 許可表の名前を定義した項目 String"$'\n'"$r1:23: 許可表の名前を定義した項目 Send" \
  'D196 ファイルの直下の pub でない extern のブロックの中の pub でない extern のブロックの本体に置いた D184 の use の 11 行と D180 の定義の 10 行(extern "C" {<改行>extern "C" {<改行><use の 11 行><改行><定義の 10 行><改行>}<改行>})は、D189 と同じ形の違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
mod m {
extern "C" {
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
RS
run_case deny "$r1:3: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:12: *"$'\n'"$r1:13: *"$'\n'"$r1:14: 許可表の名前を定義した項目 io"$'\n'"$r1:15: 許可表の名前を定義した項目 Result"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:16: std::fs::Metadata"$'\n'"$r1:17: 型引数 X"$'\n'"$r1:18: std::fs::File"$'\n'"$r1:18: std::fs::Metadata"$'\n'"$r1:19: std::fs::Metadata"$'\n'"$r1:20: 許可表の名前を定義した項目 Option"$'\n'"$r1:21: 許可表の名前を定義した項目 Vec"$'\n'"$r1:22: 許可表の名前を定義した項目 String"$'\n'"$r1:23: 許可表の名前を定義した項目 Send" \
  'D197 ファイルの直下の pub でない inline の mod の本体の pub でない extern のブロックの本体に置いた D184 の use の 11 行と D180 の定義の 10 行(mod m {<改行>extern "C" {<改行><use の 11 行><改行><定義の 10 行><改行>}<改行>})は、D189 と同じ形の違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
mod m {
impl CodebaseError {
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
RS
run_case deny "$r1:3: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: *"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:12: *"$'\n'"$r1:15: std::fs::File"$'\n'"$r1:16: 型引数 X"$'\n'"$r1:17: std::fs::File"$'\n'"$r1:18: std::fs::Metadata" \
  'D198 ファイルの直下の pub でない inline の mod の本体の impl の本体に置いた D180 の use の 10 行と定義の 10 行(mod m {<改行>impl CodebaseError {<改行><use の 10 行><改行><定義の 10 行><改行>}<改行>})は、D180 と同じ形の違反の行を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
mod m {
trait Tr {
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
}
}
RS
run_case deny "$r1:3: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:11: *"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:12: *"$'\n'"$r1:13: *" \
  'D199 ファイルの直下の pub でない inline の mod の本体の pub でない trait の本体に置いた D184 の use の 11 行と D180 の定義の 10 行(mod m {<改行>trait Tr {<改行><use の 11 行><改行><定義の 10 行><改行>}<改行>})は、D184 と同じく use の行の 許可表と違うパスへ結んだ名前 Option と 許可表と違うパスへ結んだ名前 Result と * だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'use std::io::r#Result;' || exit 1
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 Result" \
  'D200 ファイルの直下の、葉を生の識別子で書いた use(use std::io::r#Result;)は、r# を外した名前 Result で照らし、許可表と違うパスへ結んだ名前 Result を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::option::Option::{self};
use std::io::Result;
use std::io::{Result};
use std::io::Error as Result;
use ::std::io::Result;
use std::{io::{Result}};
use ::std::path::{Path, PathBuf};
use std::{io::Read as _, path::Path};
use std::{fs::*, io::Result};
use std::fs::{*};
use std::fs::*;
mod io {}
struct Result;
struct ConfigFileError(std::fs::Metadata, pub std::fs::File);
struct ThreadError<X>(X);
union CodebaseError { a: std::fs::Metadata, pub b: std::fs::File }
enum ThreadError { A(std::fs::Metadata) }
union Option { a: u8 }
enum Vec {}
type String = Path;
trait Send {}
RS
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:2: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:9: *"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:10: *"$'\n'"$r1:11: *"$'\n'"$r1:12: 許可表の名前を定義した項目 io"$'\n'"$r1:13: 許可表の名前を定義した項目 Result"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:14: std::fs::Metadata"$'\n'"$r1:15: 型引数 X"$'\n'"$r1:16: std::fs::File"$'\n'"$r1:16: std::fs::Metadata"$'\n'"$r1:17: std::fs::Metadata"$'\n'"$r1:18: 許可表の名前を定義した項目 Option"$'\n'"$r1:19: 許可表の名前を定義した項目 Vec"$'\n'"$r1:20: 許可表の名前を定義した項目 String"$'\n'"$r1:21: 許可表の名前を定義した項目 Send" \
  'D201 ファイルの直下に置いた D184 の use の 11 行と D180 の定義の 10 行(<use の 11 行><改行><定義の 10 行>)は、D189 の違反の行を 1 行上げたものを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::io::{self as Result};
use std::fs::{File, *};
pub struct Result;
struct Option<T>(T);
RS
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:2: *"$'\n'"$r1:3: 許可表の名前を定義した項目 Result"$'\n'"$r1:4: 許可表の名前を定義した項目 Option" \
  'D202 ファイルの直下に置いた、self を as で結び直した use と、{} の中の , の後ろに glob を置いた use と、pub な struct と、型引数を宣言した pub でない struct(use std::io::{self as Result};<改行>use std::fs::{File, *};<改行>pub struct Result;<改行>struct Option<T>(T);)は、self の前の段 io でなく as の後ろの名前 Result で照らした 許可表と違うパスへ結んだ名前 Result と、* と、可視性と型引数によらず 許可表の名前を定義した項目 Result と 許可表の名前を定義した項目 Option を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
use std::io::Result as _;
use ::std::io::Result as _;
use std::io::{Result as _};
use std::io::{Result as _, ErrorKind};
use std::{path::Path, io::Result as _};
use std::{io::{Result as _}};
use std::option::Option::{self as _};
use std::io::{ErrorKind, Result as _};
use std::{io::Result as _, option::Option as _};
use std::{fs::*, io::Result as _};
use std::{io::Result as _, fs::*};
use std::io::{ErrorKind as _, Result};
use std::io::Result;
RS
run_case deny "$r1:10: *"$'\n'"$r1:11: *"$'\n'"$r1:12: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:13: 許可表と違うパスへ結んだ名前 Result" \
  'D203 ファイルの直下に置いた、葉を as _ で結んだ use の 12 行と、対照の use の 1 行(use std::io::Result as _;<改行>use ::std::io::Result as _;<改行>use std::io::{Result as _};<改行>use std::io::{Result as _, ErrorKind};<改行>use std::{path::Path, io::Result as _};<改行>use std::{io::{Result as _}};<改行>use std::option::Option::{self as _};<改行>use std::io::{ErrorKind, Result as _};<改行>use std::{io::Result as _, option::Option as _};<改行>use std::{fs::*, io::Result as _};<改行>use std::{io::Result as _, fs::*};<改行>use std::io::{ErrorKind as _, Result};<改行>use std::io::Result;)は、as _ で結んだ葉をどれも名前に結んだと読まず、as _ の後ろの葉も読み続けて、glob の 2 行の * と、as _ でない葉 Result を持つ行と対照の行の 許可表と違うパスへ結んだ名前 Result だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
trait Tr {
use std::io::Result as _;
use ::std::io::Result as _;
use std::io::{Result as _};
use std::io::{Result as _, ErrorKind};
use std::{path::Path, io::Result as _};
use std::{io::{Result as _}};
use std::option::Option::{self as _};
use std::io::{ErrorKind, Result as _};
use std::{io::Result as _, option::Option as _};
use std::{fs::*, io::Result as _};
use std::{io::Result as _, fs::*};
use std::io::{ErrorKind as _, Result};
use std::io::Result;
}
RS
run_case deny "$r1:11: *"$'\n'"$r1:12: *"$'\n'"$r1:13: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:14: 許可表と違うパスへ結んだ名前 Result" \
  'D204 pub でない trait の本体に置いた、D203 の use の 13 行(trait Tr {<改行><use の 13 行><改行>})は照らす項目と読まず、D203 の違反の行を 1 行下げたものだけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub use std::fmt as io;
pub use std::io as fmt;
pub use std::fmt as std;
pub use std::{fmt as io};
pub use std::fs::File as Result;
use std::thread as io;
RS
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:1: fmt"$'\n'"$r1:2: 許可表と違うパスへ結んだ名前 fmt"$'\n'"$r1:2: io"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 std"$'\n'"$r1:3: fmt"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:4: fmt"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 io" \
  'D205 ファイルの直下に置いた、許可表の綴りの名前を as で別のパスへ結び直した pub use の 5 行と、pub でない use の 1 行(pub use std::fmt as io;<改行>pub use std::io as fmt;<改行>pub use std::fmt as std;<改行>pub use std::{fmt as io};<改行>pub use std::fs::File as Result;<改行>use std::thread as io;)は、どの行も 許可表と違うパスへ結んだ名前 を出し、結んだ名前が出してよい型でない 1〜4 行目は葉の fmt・io・fmt・fmt も出し、出してよい型の名前 Result に結んだ 5 行目と照らさない位置の 6 行目は葉を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
use std::fmt as io;
use std::io as fmt;
use std::fmt as std;
use std::{fmt as io};
use std::fs::File as Result;
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:2: fmt"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 fmt"$'\n'"$r1:3: io"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 std"$'\n'"$r1:4: fmt"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:5: fmt"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result" \
  'D206 impl の本体に pub を付けずに置いた、D205 の 1〜5 行目の use(impl CodebaseError {<改行><use の 5 行><改行>})は、pub でなくても照らし、D205 の 1〜5 行目の違反の行を 1 行下げたもの(結び直しに加えて、1〜4 行目の葉 fmt・io・fmt・fmt)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Tr {
use std::fmt as io;
use std::io as fmt;
use std::fmt as std;
use std::{fmt as io};
use std::fs::File as Result;
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:2: fmt"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 fmt"$'\n'"$r1:3: io"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 std"$'\n'"$r1:4: fmt"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:5: fmt"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result" \
  'D207 pub な trait の本体に pub を付けずに置いた、D205 の 1〜5 行目の use(pub trait Tr {<改行><use の 5 行><改行>})は、pub でなくても照らし、D206 と同じ違反の行(結び直しに加えて、1〜4 行目の葉 fmt・io・fmt・fmt)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub use crate::fake::io;
pub use std::{fmt as io, io as fmt};
pub use std::fs::File as io;
pub use std::{fs::{File as fmt}};
RS
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:1: io"$'\n'"$r1:2: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:2: fmt"$'\n'"$r1:2: 許可表と違うパスへ結んだ名前 fmt"$'\n'"$r1:2: io"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 io"$'\n'"$r1:3: File"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 fmt"$'\n'"$r1:4: File" \
  'D208 ファイルの直下に置いた、許可表の綴りの名前を別のパスへ結び直した pub use の 4 行(pub use crate::fake::io;<改行>pub use std::{fmt as io, io as fmt};<改行>pub use std::fs::File as io;<改行>pub use std::{fs::{File as fmt}};)は、as の無い結び直しの 1 行目でも葉の io を、{} の中の 2 つ目の結び直し(io as fmt)でも 1 つ目の葉 fmt に続けて葉の io を、3 段以上のパスを結び直した 3・4 行目でも葉の File を、どれも 許可表と違うパスへ結んだ名前 に加えて出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub use driver as CodebaseError;
pub use driver as ConfigFileError;
pub use driver as ThreadError;
pub use prelude as Option;
pub use prelude as Result;
pub use prelude as String;
pub use prelude as Vec;
pub use prelude as Send;
pub use prelude as FnOnce;
pub use ::driver as ThreadError;
pub use {prelude as Vec};
pub use std::path::{Path, PathBuf};
use driver as ConfigFileError;
use driver::{self as CodebaseError};
use prelude::{self as Option};
use std::{fmt, io};
RS
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 CodebaseError"$'\n'"$r1:2: 許可表と違うパスへ結んだ名前 ConfigFileError"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 ThreadError"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 String"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Vec"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Send"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 FnOnce"$'\n'"$r1:9: prelude"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 ThreadError"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Vec"$'\n'"$r1:13: 許可表と違うパスへ結んだ名前 ConfigFileError"$'\n'"$r1:14: 許可表と違うパスへ結んだ名前 CodebaseError"$'\n'"$r1:15: 許可表と違うパスへ結んだ名前 Option" \
  'D209 ファイルの直下に置いた、許可表の綴りの名前を結ぶものが driver・prelude の許可表の行に当たるパス driver・prelude へ結んだ use の 14 行と、許可表どおりのパスへ結んだ use の 2 行(pub use driver as CodebaseError;<改行>pub use driver as ConfigFileError;<改行>pub use driver as ThreadError;<改行>pub use prelude as Option;<改行>pub use prelude as Result;<改行>pub use prelude as String;<改行>pub use prelude as Vec;<改行>pub use prelude as Send;<改行>pub use prelude as FnOnce;<改行>pub use ::driver as ThreadError;<改行>pub use {prelude as Vec};<改行>pub use std::path::{Path, PathBuf};<改行>use driver as ConfigFileError;<改行>use driver::{self as CodebaseError};<改行>use prelude::{self as Option};<改行>use std::{fmt, io};)は、as で結んだ 1〜9 行目も、先頭の :: の 10 行目も、{} の中の 11 行目も、照らさない位置の 13 行目と self を as で結び直した 14・15 行目も 許可表と違うパスへ結んだ名前 を出し、結んだ名前が出してよい型でない FnOnce の 9 行目は葉の prelude も出し、許可表どおりのパスへ結んだ 12・16 行目は何も出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
use driver as CodebaseError;
use driver as ConfigFileError;
use driver as ThreadError;
use prelude as Option;
use prelude as Result;
use prelude as String;
use prelude as Vec;
use prelude as Send;
use prelude as FnOnce;
use ::driver as ThreadError;
use {prelude as Vec};
use std::path::{Path, PathBuf};
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 CodebaseError"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 ConfigFileError"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 ThreadError"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 String"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Vec"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Send"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 FnOnce"$'\n'"$r1:10: prelude"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 ThreadError"$'\n'"$r1:12: 許可表と違うパスへ結んだ名前 Vec" \
  'D210 impl の本体に pub を付けずに置いた、D209 の 1〜12 行目の use(impl CodebaseError {<改行><use の 12 行><改行>})は、pub でなくても照らし、D209 の 1〜12 行目の違反の行を 1 行下げたもの(許可表と違うパスへ結んだ名前 に加えて、10 行目の葉 prelude)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
mod m {
use driver as CodebaseError;
use driver as ConfigFileError;
use driver as ThreadError;
use prelude as Option;
use prelude as Result;
use prelude as String;
use prelude as Vec;
use prelude as Send;
use prelude as FnOnce;
use ::driver as ThreadError;
use {prelude as Vec};
use std::path::{Path, PathBuf};
use driver::{self as CodebaseError};
use prelude::{self as Option};
}
RS
run_case deny "$r1:2: 許可表と違うパスへ結んだ名前 CodebaseError"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 ConfigFileError"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 ThreadError"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 String"$'\n'"$r1:8: 許可表と違うパスへ結んだ名前 Vec"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Send"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 FnOnce"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 ThreadError"$'\n'"$r1:12: 許可表と違うパスへ結んだ名前 Vec"$'\n'"$r1:14: 許可表と違うパスへ結んだ名前 CodebaseError"$'\n'"$r1:15: 許可表と違うパスへ結んだ名前 Option" \
  'D211 ファイルの直下の pub でない inline の mod の本体に置いた、D210 の use の 12 行と、self を as で結び直した use の 2 行(mod m {<改行><use の 12 行><改行>use driver::{self as CodebaseError};<改行>use prelude::{self as Option};<改行>})は照らす項目と読まず、2〜12 行目と 14・15 行目の 許可表と違うパスへ結んだ名前 だけを出し、葉は出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub use std::path::Path::{self};
pub use std::path::{PathBuf::{self as PathBuf}};
pub use std::option::Option::{self};
pub use std::io::{self as Result};
pub use crate::fake::Result::{self};
pub use std::path::{self as Path};
pub use std::io::{self};
pub use std::fs::{self};
pub use std::option::Option::{self, Some};
pub use std::path::{PathBuf, self as Path};
pub use std::fs::{self, File};
pub use std::fs::{File, self};
pub use std::io::ErrorKind::{self};
pub use std::fs::{self as _};
pub use std::fs::{self, *};
RS
run_case deny "$r1:3: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:4: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Path"$'\n'"$r1:7: self"$'\n'"$r1:8: self"$'\n'"$r1:9: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:9: Some"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 Path"$'\n'"$r1:11: self"$'\n'"$r1:11: File"$'\n'"$r1:12: File"$'\n'"$r1:12: self"$'\n'"$r1:13: self"$'\n'"$r1:15: self"$'\n'"$r1:15: *" \
  'D212 ファイルの直下に置いた、self を葉にした pub use の 15 行(pub use std::path::Path::{self};<改行>pub use std::path::{PathBuf::{self as PathBuf}};<改行>pub use std::option::Option::{self};<改行>pub use std::io::{self as Result};<改行>pub use crate::fake::Result::{self};<改行>pub use std::path::{self as Path};<改行>pub use std::io::{self};<改行>pub use std::fs::{self};<改行>pub use std::option::Option::{self, Some};<改行>pub use std::path::{PathBuf, self as Path};<改行>pub use std::fs::{self, File};<改行>pub use std::fs::{File, self};<改行>pub use std::io::ErrorKind::{self};<改行>pub use std::fs::{self as _};<改行>pub use std::fs::{self, *};)は、self を前の段の名前(as があれば as の後ろの名前)に結んだ名前で照らし、出してよい型の名前 Path・PathBuf・Option・Result に結んだ 1〜6 行目と 9・10 行目は葉の self を出さず(3〜6 行目と 9・10 行目は 許可表と違うパスへ結んだ名前 を出す)、出してよい型でない io・fs・ErrorKind に結んだ 7・8 行目と 11〜13 行目と 15 行目は葉の self を出し、9・11・12 行目は並びの中の葉 Some・File・File も、15 行目は * も出し、as _ で結んだ 14 行目は何も出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
use std::path::Path::{self};
use std::path::{PathBuf::{self as PathBuf}};
use std::option::Option::{self};
use std::io::{self as Result};
use crate::fake::Result::{self};
use std::path::{self as Path};
use std::io::{self};
use std::fs::{self};
use std::option::Option::{self, Some};
use std::path::{PathBuf, self as Path};
use std::fs::{self, File};
use std::fs::{File, self};
use std::io::ErrorKind::{self};
use std::fs::{self as _};
use std::fs::{self, *};
}
RS
run_case deny "$r1:4: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Path"$'\n'"$r1:8: self"$'\n'"$r1:9: self"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:10: Some"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Path"$'\n'"$r1:12: self"$'\n'"$r1:12: File"$'\n'"$r1:13: File"$'\n'"$r1:13: self"$'\n'"$r1:14: self"$'\n'"$r1:16: self"$'\n'"$r1:16: *" \
  'D213 impl の本体に pub を付けずに置いた、D212 の use の 15 行(impl CodebaseError {<改行><use の 15 行><改行>})は、pub でなくても照らし、D212 の違反の行を 1 行下げたもの(1〜6 行目と 9・10 行目の葉の self は出さない)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Tr {
use std::path::Path::{self};
use std::path::{PathBuf::{self as PathBuf}};
use std::option::Option::{self};
use std::io::{self as Result};
use crate::fake::Result::{self};
use std::path::{self as Path};
use std::io::{self};
use std::fs::{self};
use std::option::Option::{self, Some};
use std::path::{PathBuf, self as Path};
use std::fs::{self, File};
use std::fs::{File, self};
use std::io::ErrorKind::{self};
use std::fs::{self as _};
use std::fs::{self, *};
}
RS
run_case deny "$r1:4: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:5: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:6: 許可表と違うパスへ結んだ名前 Result"$'\n'"$r1:7: 許可表と違うパスへ結んだ名前 Path"$'\n'"$r1:8: self"$'\n'"$r1:9: self"$'\n'"$r1:10: 許可表と違うパスへ結んだ名前 Option"$'\n'"$r1:10: Some"$'\n'"$r1:11: 許可表と違うパスへ結んだ名前 Path"$'\n'"$r1:12: self"$'\n'"$r1:12: File"$'\n'"$r1:13: File"$'\n'"$r1:13: self"$'\n'"$r1:14: self"$'\n'"$r1:16: self"$'\n'"$r1:16: *" \
  'D214 pub な trait の本体に pub を付けずに置いた、D212 の use の 15 行(pub trait Tr {<改行><use の 15 行><改行>})は、pub でなくても照らし、D213 と同じ違反の行(1〜6 行目と 9・10 行目の葉の self は出さない)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub use std::{path::{Path::{self}}};
pub use std::{io::{ErrorKind::{self}}};
pub use ::std::path::Path::{self};
pub use ::std::fs::{self};
pub use std::{fs::{self}, path::Path::{self}};
pub use std::{path::Path::{self}, fs::{self}};
RS
run_case deny "$r1:2: self"$'\n'"$r1:4: self"$'\n'"$r1:5: self"$'\n'"$r1:6: self" \
  'D215 ファイルの直下に置いた、入れ子の中・先頭の :: の後ろ・1 つの use の 2 つ目の並びの self を葉にした pub use の 6 行(pub use std::{path::{Path::{self}}};<改行>pub use std::{io::{ErrorKind::{self}}};<改行>pub use ::std::path::Path::{self};<改行>pub use ::std::fs::{self};<改行>pub use std::{fs::{self}, path::Path::{self}};<改行>pub use std::{path::Path::{self}, fs::{self}};)は、どの self もその self の直前の段の名前に結んだ名前で照らし、出してよい型の名前 Path に結んだ 1・3 行目と 5・6 行目の Path::{self} は葉の self を出さず、出してよい型でない ErrorKind・fs に結んだ 2・4 行目と 5・6 行目の fs::{self} は葉の self を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub use std::path::Path::{self as' || exit 1
run_case deny "$r1:1: self"$'\n'"$r1:1: 読めない形(閉じない括弧)" \
  'D216 as の後ろで項目の並びが終わる self(pub use std::path::Path::{self as)で終わるファイルは、self を前の段の名前 Path に結んだ名前で照らさず、葉の self と 読めない形(閉じない括弧)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'use a } std::{ path::c } Path;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 Path"$'\n'"$r1:1: 読めない形(余分な閉じ括弧)"$'\n'"$r1:2: std::fs::File" \
  'D256 余分な閉じ括弧の後ろの use の木で、波括弧を閉じた後ろに続く名前(use a } std::{ path::c } Path;)は、接頭辞を波括弧の前の段(std)へ戻して std::Path と読み、1 行目に 許可表と違うパスへ結んだ名前 Path と 読めない形(余分な閉じ括弧)を、2 行目の pub な fn の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'use a } std::path::{ c, x::g } Path;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(余分な閉じ括弧)"$'\n'"$r1:2: std::fs::File" \
  'D257 余分な閉じ括弧の後ろの use の木で、, の後ろに段を足してから波括弧を閉じた後ろに続く名前(use a } std::path::{ c, x::g } Path;)は、接頭辞を , の後ろで足した段(x)ではなく波括弧の前の段(std::path)へ戻して std::path::Path と読み、許可表と違うパスへ結んだ名前 Path を出さず、1 行目の 読めない形(余分な閉じ括弧)と 2 行目の pub な fn の std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'use a } std::path::{ x::{ c }, Path };\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 許可表と違うパスへ結んだ名前 Path"$'\n'"$r1:1: 読めない形(余分な閉じ括弧)"$'\n'"$r1:2: std::fs::File" \
  'D258 余分な閉じ括弧で深さが 0 を下回った後ろの use の木で、波括弧を開いて閉じて深さ 0 へ戻った後ろの , に続く名前(use a } std::path::{ x::{ c }, Path };)は、, で接頭辞を退避の無い深さ 0 の空へ戻して Path と読み、1 行目に 許可表と違うパスへ結んだ名前 Path と 読めない形(余分な閉じ括弧)を、2 行目の pub な fn の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
copied_script="$(script_copy_with_row_of "$work/long-binder-script" 'hash_map::Entry std::collections::hash_map')" || exit 1
printf 'use std::collections::hash_map;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: std::fs::File" \
  'D259 exposable_spellings に、ほかのどの結ぶものより長い結ぶもの(std::collections::hash_map)の行(hash_map::Entry std::collections::hash_map)を足した写しでは、その結ぶものへ結ぶ use(use std::collections::hash_map;)を許可表どおりと読んで 許可表と違うパスへ結んだ名前 を出さず、2 行目の pub な fn の std::fs::File だけを出す' \
  bash "$copied_script" "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f() {
pub trait I { use super::*; }
pub struct P(pub std::fs::File);
pub union N { pub a: std::fs::File }
pub enum E { A(std::fs::File) }
type T = std::fs::File;
pub const C: std::fs::File = loop {};
pub static S: std::fs::File = loop {};
pub fn h() -> std::fs::File { loop {} }
unsafe extern "C" { pub fn x() -> std::fs::File; }
use super::*;
mod tests {}
}
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:14: std::fs::File" \
  'D217 pub な fn の本体の中の文の先頭に置いた、項目と同じ形の 11 行(pub fn f() {<改行>pub trait I { use super::*; }<改行>pub struct P(pub std::fs::File);<改行>pub union N { pub a: std::fs::File }<改行>pub enum E { A(std::fs::File) }<改行>type T = std::fs::File;<改行>pub const C: std::fs::File = loop {};<改行>pub static S: std::fs::File = loop {};<改行>pub fn h() -> std::fs::File { loop {} }<改行>unsafe extern "C" { pub fn x() -> std::fs::File; }<改行>use super::*;<改行>mod tests {}<改行>}<改行>pub fn g() -> std::fs::File { loop {} })は、項目の並びでないので項目として読まず、11 行のどれも出さず、最後の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn f() {
pub trait I { use super::*; }
pub struct P(pub std::fs::File);
pub union N { pub a: std::fs::File }
pub enum E { A(std::fs::File) }
type T = std::fs::File;
pub const C: std::fs::File = loop {};
pub static S: std::fs::File = loop {};
pub fn h() -> std::fs::File { loop {} }
unsafe extern "C" { pub fn x() -> std::fs::File; }
use super::*;
mod tests {}
}
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:14: std::fs::File" \
  'D218 pub でない fn の本体の中の文の先頭に置いた、D217 と同じ 11 行(fn f() {<改行><11 行><改行>}<改行>pub fn g() -> std::fs::File { loop {} })は、項目の並びでないので項目として読まず、11 行のどれも出さず、最後の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub const A: String = { use super::*; pub struct P(pub std::fs::File); 1 };
const B: String = { use super::*; pub struct P(pub std::fs::File); 1 };
pub static C: String = { use super::*; pub struct P(pub std::fs::File); 1 };
static D: String = { use super::*; pub struct P(pub std::fs::File); 1 };
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:5: std::fs::File" \
  'D219 型を String と書いた pub / pub でない const・static の初期化式のブロックの文の先頭に置いた、glob の use と pub なフィールドに std::fs::File を持つ pub な tuple struct(pub const A: String = { use super::*; pub struct P(pub std::fs::File); 1 };<改行>const B: String = { … };<改行>pub static C: String = { … };<改行>static D: String = { … };<改行>pub fn g() -> std::fs::File { loop {} })は、照らす範囲(型)の外なので項目として読まず、* も std::fs::File も出さず、最後の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub enum E { A = { use super::*; pub struct P(pub std::fs::File); 1 } }
enum F { A = { use super::*; pub struct P(pub std::fs::File); 1 } }
pub struct S { a: [u8; { use super::*; pub struct P(pub std::fs::File); 1 }] }
struct T { a: [u8; { use super::*; pub struct P(pub std::fs::File); 1 }] }
#[cfg_attr(any(), a { use super::*; pub struct P(pub std::fs::File); })] pub fn h() {}
struct U<T = [u8; { use super::*; pub struct P(pub std::fs::File); 1 }]>(T);
struct Q([u8; { use super::*; pub struct P(pub std::fs::File); 1 }]);
struct W where [u8; { use super::*; pub struct P(pub std::fs::File); 1 }]: Sized;
struct W2(u8) where [u8; { use super::*; pub struct P(pub std::fs::File); 1 }]: Sized;
fn f(_: [u8; { use super::*; pub struct P(pub std::fs::File); 1 }]) {}
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:11: std::fs::File" \
  'D220 照らす範囲の外の括弧の中のブロックの文の先頭に置いた、glob の use と pub なフィールドに std::fs::File を持つ pub な tuple struct(pub な enum と pub でない enum のバリアントの判別式、pub な struct の pub でないフィールドの型と pub でない struct のフィールドの型の配列の長さ、pub な fn の述語が偽の cfg_attr に入れた属性の波括弧、pub でない struct の型引数の既定値の配列の長さ、pub でない tuple struct のフィールドの型の配列の長さ、pub でない unit struct の where 節の配列の長さ、pub でない tuple struct のフィールドの閉じ括弧の後ろの where 節の配列の長さ、pub でない fn の引数の型の配列の長さ。pub enum E { A = { use super::*; pub struct P(pub std::fs::File); 1 } }<改行>enum F { A = { … } }<改行>pub struct S { a: [u8; { … }] }<改行>struct T { a: [u8; { … }] }<改行>#[cfg_attr(any(), a { use super::*; pub struct P(pub std::fs::File); })] pub fn h() {}<改行>struct U<T = [u8; { … }]>(T);<改行>struct Q([u8; { … }]);<改行>struct W where [u8; { … }]: Sized;<改行>struct W2(u8) where [u8; { … }]: Sized;<改行>fn f(_: [u8; { … }]) {}<改行>pub fn g() -> std::fs::File { loop {} })は、項目として読まず、* も std::fs::File も出さず、最後の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub struct S(pub [u8; { use super::*; 1 }]);
pub struct T(pub [u8; { struct Q(std::fs::File); 1 }]);
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:1: super"$'\n'"$r1:1: u8"$'\n'"$r1:2: Q"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: u8"$'\n'"$r1:3: std::fs::File" \
  'D221 照らす範囲(pub な tuple struct の pub なフィールドの型)の中の配列の長さのブロックの文の先頭に置いた、glob の use と pub でない tuple struct(pub struct S(pub [u8; { use super::*; 1 }]);<改行>pub struct T(pub [u8; { struct Q(std::fs::File); 1 }]);<改行>pub fn g() -> std::fs::File { loop {} })は、項目として読まず範囲の一部として読み、1 行目は u8 と super を、2 行目は u8 と Q と std::fs::File を出し(* は出さない)、最後の行の pub な fn の戻り値の std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
m! { use super::*; pub struct P(pub std::fs::File); }
m!( use super::*; pub struct P(pub std::fs::File); );
m![ use super::*; pub struct P(pub std::fs::File); ];
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: 読めない形(項目の位置のマクロ)"$'\n'"$r1:4: std::fs::File" \
  'D222 項目の位置のマクロの波括弧・丸括弧・角括弧の中の先頭に置いた、glob の use と pub なフィールドに std::fs::File を持つ pub な tuple struct(m! { use super::*; pub struct P(pub std::fs::File); }<改行>m!( use super::*; pub struct P(pub std::fs::File); );<改行>m![ use super::*; pub struct P(pub std::fs::File); ];<改行>pub fn g() -> std::fs::File { loop {} })は、項目として読まず、それぞれの行に 読めない形(項目の位置のマクロ)だけを出して * も std::fs::File も出さず、最後の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f() -> m!( use super::*; pub struct P(pub std::fs::File); ) { loop {} }
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'D223 pub な fn の戻り値の型の位置のマクロの丸括弧の中の先頭に置いた、glob の use と pub なフィールドに std::fs::File を持つ pub な tuple struct(pub fn f() -> m!( use super::*; pub struct P(pub std::fs::File); ) { loop {} }<改行>pub fn g() -> std::fs::File { loop {} })は、項目として読まず、読めない形(型の位置のマクロ)だけを出して * も std::fs::File も出さず、次の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

# 読めない形

place_tree || exit 1
place_case <<<'thread_local! { static X: u8 = 0; }' || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)" 'R1 項目の位置のマクロは 読めない形(項目の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub const S: String = "x;' || exit 1
run_case deny "$r1:1: 読めない形(閉じない文字列かコメント)" 'R2 閉じない文字列は 読めない形(閉じない文字列かコメント)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn a() {}\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(余分な閉じ括弧)" 'R3 余分な } は、その行に 読めない形(余分な閉じ括弧)だけを出し、読めない形(項目でない字句 })を重ねない' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn a(p: &Path -> PathBuf {}' || exit 1
run_case deny "$r1:1: 読めない形(閉じない括弧)" 'R4 閉じない括弧は 読めない形(閉じない括弧)を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
struct Holder([u8; { impl Iterator for CodebaseError { type Item = u8; fn next(&mut self) -> Option<u8> { None } } 1 }]);
RS
run_case deny "$r1:1: 読めない形(項目の並びの外の impl)" \
  'R5 private な struct の配列の長さの { impl … 1 } は 読めない形(項目の並びの外の impl)を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn a() {
    impl Iterator for CodebaseError { type Item = u8; fn next(&mut self) -> Option<u8> { None } }
}
RS
run_case deny "$r1:2: 読めない形(項目の並びの外の impl)" \
  'R6 fn の本体の中の impl は 読めない形(項目の並びの外の impl)を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
mod inner {
    const _: () = {
        mod m {
            impl Iterator for CodebaseError { type Item = u8; fn next(&mut self) -> Option<u8> { None } }
        }
    };
}
RS
run_case deny "$r1:4: 読めない形(項目の並びの外の impl)" \
  'R7 inline の mod の中の const _ の、さらに中の mod m { impl … } は 読めない形(項目の並びの外の impl)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn a() {
    fn b() -> impl Iterator<Item = u8> { std::iter::empty() }
}
RS
run_case deny "$r1:2: 読めない形(項目の並びの外の impl)" \
  'R8 fn の本体の中の入れ子の fn の -> impl Iterator は 読めない形(項目の並びの外の impl)を出す(落とす側へ倒した代償)' \
  run_with_root "$tree"

place_tree || exit 1
for whitespace in '\302\205' '\342\200\216' '\342\200\217' '\342\200\250' '\342\200\251'; do
  printf "const _: () = { impl${whitespace}Iterator for Entries { type Item = u8; fn next(&mut self) -> Option<u8> { None } } };\n"
done | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の並びの外の impl)"$'\n'"$r1:2: 読めない形(項目の並びの外の impl)"$'\n'"$r1:3: 読めない形(項目の並びの外の impl)"$'\n'"$r1:4: 読めない形(項目の並びの外の impl)"$'\n'"$r1:5: 読めない形(項目の並びの外の impl)" \
  'R9 impl の後ろの U+0085・U+200E・U+200F・U+2028・U+2029 を空白と読み、どの行の const _ の中の impl も 読めない形(項目の並びの外の impl)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub const S: String = r#"x;' || exit 1
run_case deny "$r1:1: 読めない形(閉じない文字列かコメント)" \
  'R10 閉じない raw 文字列は 読めない形(閉じない文字列かコメント)を出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub const S: String = /* x;' || exit 1
run_case deny "$r1:1: 読めない形(閉じない文字列かコメント)" \
  'R11 閉じないブロックコメントは 読めない形(閉じない文字列かコメント)を出す' run_with_root "$tree"

place_tree || exit 1
place_unclosed_pair '"x;' || exit 1
run_case deny "$r1:1: std::fs::ReadDir"$'\n'"$r1:2: 読めない形(閉じない文字列かコメント)"$'\n'"$r2:1: std::fs::ReadDir"$'\n'"$r2:2: 読めない形(閉じない文字列かコメント)" \
  'R12 閉じない文字列で終わるファイルの開いた状態を次のファイルへ持ち越さず、どちらのファイルにも std::fs::ReadDir と 読めない形(閉じない文字列かコメント)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_unclosed_pair 'r#"x;' || exit 1
run_case deny "$r1:1: std::fs::ReadDir"$'\n'"$r1:2: 読めない形(閉じない文字列かコメント)"$'\n'"$r2:1: std::fs::ReadDir"$'\n'"$r2:2: 読めない形(閉じない文字列かコメント)" \
  'R13 閉じない raw 文字列で終わるファイルの開いた状態を次のファイルへ持ち越さず、どちらのファイルにも std::fs::ReadDir と 読めない形(閉じない文字列かコメント)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_unclosed_pair '/* x;' || exit 1
run_case deny "$r1:1: std::fs::ReadDir"$'\n'"$r1:2: 読めない形(閉じない文字列かコメント)"$'\n'"$r2:1: std::fs::ReadDir"$'\n'"$r2:2: 読めない形(閉じない文字列かコメント)" \
  'R14 閉じないブロックコメントで終わるファイルの開いた状態を次のファイルへ持ち越さず、どちらのファイルにも std::fs::ReadDir と 読めない形(閉じない文字列かコメント)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn a() { impl X {} } mod m {}' || exit 1
place_file_under "$infrastructure/src/driver" r2.rs <<<'mod m {} mod n {} fn b() { impl X {} }' || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
run_case deny "$r1:1: 読めない形(項目の並びの外の impl)"$'\n'"$r2:1: 読めない形(項目の並びの外の impl)" \
  'R15 前のファイルの項目の並びの波括弧の位置を次のファイルへ持ち越さず、どちらのファイルの fn の本体の中の impl も 読めない形(項目の並びの外の impl)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn a() {}\npub fn b() { x\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub fn a() { x\npub fn b() {}\npub fn g() -> std::fs::File { loop {} }\n' |
  place_file_under "$infrastructure/src/driver" r2.rs || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
run_case deny "$r1:2: 読めない形(閉じない括弧)"$'\n'"$r2:1: 読めない形(閉じない括弧)" \
  'R414 前のファイルの波括弧の対を、どちらの順に読んでも次のファイルへ持ち越さず、r1 の 2 行目と r2 の 1 行目の閉じない fn の本体(pub fn b() { x と pub fn a() { x。相手のファイルの同じ字句の位置には対のある { が来る)にそれぞれ 読めない形(閉じない括弧)を出し、本体が閉じないまま続くどちらのファイルの最後の行の -> std::fs::File も出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct A(u8);\npub struct B(u8 x;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub struct A(u8 x;\npub struct B(u8);\npub fn g() -> std::fs::File { loop {} }\n' |
  place_file_under "$infrastructure/src/driver" r2.rs || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
run_case deny "$r1:2: 読めない形(閉じない括弧)"$'\n'"$r2:1: 読めない形(閉じない括弧)" \
  'R416 前のファイルの丸括弧の対を、どちらの順に読んでも次のファイルへ持ち越さず、r1 の 2 行目と r2 の 1 行目の閉じない tuple struct のフィールドの並び(pub struct B(u8 x; と pub struct A(u8 x;。相手のファイルの同じ字句の位置には対のある ( が来る)にそれぞれ 読めない形(閉じない括弧)を出し、並びが閉じないまま続くどちらのファイルの最後の行の -> std::fs::File も出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[x] pub fn a() {}\n#[x y pub fn b() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf '#[x y pub fn a() {}\n#[x] pub fn b() {}\npub fn g() -> std::fs::File { loop {} }\n' |
  place_file_under "$infrastructure/src/driver" r2.rs || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
run_case deny "$r1:2: 読めない形(閉じない括弧)"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r2:1: 読めない形(閉じない括弧)"$'\n'"$r2:3: 読めない形(項目でない字句 )" \
  'R417 前のファイルの角括弧の対を、どちらの順に読んでも次のファイルへ持ち越さず、r1 の 2 行目と r2 の 1 行目の閉じない外側の属性(#[x y pub fn b() {} と #[x y pub fn a() {}。相手のファイルの同じ字句の位置には対のある [ が来る)にそれぞれ 読めない形(閉じない括弧)を出し、属性が閉じないまま続くどちらのファイルも最後の行には 読めない形(項目でない字句 )だけを出して、その行の -> std::fs::File は出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> ret! {} { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R16 戻り値の型の位置のマクロ(-> ret! {})は {} を本体と読まず 読めない形(型の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> ret!() { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R17 戻り値の型の位置の丸括弧のマクロ(-> ret!())は ret を名前として照らさず 読めない形(型の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> ret![] { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R18 戻り値の型の位置の角括弧のマクロ(-> ret![])は ret を名前として照らさず 読めない形(型の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> m::ret! {} { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R19 戻り値の型の位置のパス付きのマクロ(-> m::ret! {})は m::ret を名前として照らさず 読めない形(型の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> m::let!(std::fs::File) { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R406 戻り値の型の位置の、最後の段がキーワードのマクロ(-> m::let!(std::fs::File))は m::let を名前として照らさず 読めない形(型の位置のマクロ)を 1 行だけ出して括弧の中を読まず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Self::m::let!() { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R407 戻り値の型の位置の、Self:: で始まり最後の段がキーワードのマクロ(-> Self::m::let!())は Self:: の次の名前として飛ばさず 読めない形(型の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> m::let! { std::fs::File } { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: std::fs::File" \
  'R408 戻り値の型の位置の、最後の段がキーワードの波括弧のマクロ(-> m::let! { std::fs::File } { loop {} })は 読めない形(型の位置のマクロ)を出して括弧の中を読まず、照らす範囲がマクロの { の前で終わるので後ろの { を 読めない形(項目でない字句 {)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> m::let![std::fs::File] { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R411 戻り値の型の位置の、最後の段がキーワードの角括弧のマクロ(-> m::let![std::fs::File])は m::let を名前として照らさず 読めない形(型の位置のマクロ)を 1 行だけ出して括弧の中を読まず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> m::crate!(std::fs::File) { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R409 戻り値の型の位置の、最後の段がパスの最初の段に書けるキーワードのマクロ(-> m::crate!(std::fs::File))は m::crate を名前として照らさず 読めない形(型の位置のマクロ)を 1 行だけ出して括弧の中を読まず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Self::m::crate!() { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R410 戻り値の型の位置の、Self:: で始まり最後の段がパスの最初の段に書けるキーワードのマクロ(-> Self::m::crate!())は Self:: の次の名前として飛ばさず 読めない形(型の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf 'pub fn f() -> &'"'"'static mut ! { loop {} }\nfn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$control_line" \
  'R412 参照の never 型の戻り値(pub fn f() -> &'"'"'static mut ! { loop {} })は、! の前の mut がキーワードなので { … } をマクロの括弧と読まず本体と読み、次の行の private な fn も照らさない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<T>() -> T!(std::fs::File) { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: 読めない形(型の位置のマクロ)" \
  'R413 型引数と同じ名前のマクロ(pub fn f<T>() -> T!(std::fs::File))は、型引数の名前として飛ばさず 読めない形(型の位置のマクロ)を出して括弧の中を読まない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> ret! { std::fs::File, inner! {} } { loop {} }' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)" \
  'R20 型の位置のマクロの括弧の中(ret! { std::fs::File, inner! {} })は読まず、読めない形(型の位置のマクロ)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f()
    -> ret! {} {
    loop {}
}
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:2: 読めない形(型の位置のマクロ)"$'\n'"$r1:5: std::fs::File" \
  'R21 複数行のシグネチャの型の位置のマクロは、fn の行ではなくマクロの行に 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() where ret! {}: Sized { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: Sized"$'\n'"$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R22 fn の where 句の型の位置のマクロ(where ret! {}: Sized)は {} を本体と読まず、Sized と 読めない形(型の位置のマクロ)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl ret! {} { pub fn h() -> std::fs::File { loop {} } }' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:1: std::fs::File" \
  'R23 impl の self の型の位置のマクロ(impl ret! {})は {} を impl の本体と読まず 読めない形(型の位置のマクロ)を出し、本体の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl Tr for ret! {} {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R24 trait の impl の self の型の位置のマクロ(impl Tr for ret! {})は {} を impl の本体と読まず 読めない形(型の位置のマクロ)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S where ret! {}: Sized { pub a: std::fs::File }' || exit 1
run_case deny "$r1:1: Sized"$'\n'"$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:1: std::fs::File" \
  'R25 struct の where 句の型の位置のマクロ(where ret! {}: Sized)は {} をフィールドの開きと読まず、Sized と 読めない形(型の位置のマクロ)を出し、フィールドの std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub enum E where ret! {}: Sized { A(std::fs::File) }' || exit 1
run_case deny "$r1:1: Sized"$'\n'"$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:1: std::fs::File" \
  'R26 enum の where 句の型の位置のマクロ(where ret! {}: Sized)は {} をバリアントの開きと読まず、Sized と 読めない形(型の位置のマクロ)を出し、バリアントの std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub trait Tr where ret! {}: Sized { fn h() -> std::fs::File; }' || exit 1
run_case deny "$r1:1: Sized"$'\n'"$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:1: std::fs::File" \
  'R27 trait の where 句の型の位置のマクロ(where ret! {}: Sized)は {} を trait の本体と読まず、Sized と 読めない形(型の位置のマクロ)を出し、本体の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: ret!()) {}' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)" \
  'R28 引数の型の位置のマクロ(x: ret!())は ret を名前として照らさず 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> Option<ret! {}> { loop {} }' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)" \
  'R29 型引数の位置のマクロ(Option<ret! {}>)は ret を名前として照らさず 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S { pub a: ret! {}, pub b: std::fs::File }' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:1: std::fs::File" \
  'R30 pub なフィールドの型の位置のマクロ(pub a: ret! {})は 読めない形(型の位置のマクロ)を出し、次のフィールドの std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub const C: ret!() = 0;' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)" \
  'R31 const の型の位置のマクロ(pub const C: ret!())は ret を名前として照らさず 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub type T = ret![];' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)" \
  'R32 type の右辺の型の位置のマクロ(pub type T = ret![])は ret を名前として照らさず 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> ret! { ;' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:1: 読めない形(閉じない括弧)" \
  'R33 閉じない型の位置のマクロ(-> ret! { ;)は 読めない形(型の位置のマクロ)と 読めない形(閉じない括弧)を 1 行ずつ出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'thread_local! { static X: u8 = 0; }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R34 項目の位置のマクロ(thread_local! { … })の後ろの項目も読み、次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Self::ret! {} { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R35 Self:: で始まる型の位置のマクロ(-> Self::ret! {})も ret を Self:: の次の名前として飛ばさず 読めない形(型の位置のマクロ)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> m::\nret! {} { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R36 パスの途中で改行した型の位置のマクロ(-> m::<改行>ret! {})は、パスの最初の段 m の行に 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> ret!\n{} { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R37 ! と括弧のあいだで改行した型の位置のマクロ(-> ret!<改行>{})は、括弧の行ではなくパスの行に 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f()\nwhere\n    ::m::ret! {}: Sized\n{ loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: Sized"$'\n'"$r1:3: 読めない形(型の位置のマクロ)"$'\n'"$r1:5: std::fs::File" \
  'R38 前の行のキーワード(where)の後ろの :: で始まる型の位置のマクロ(::m::ret! {})は、キーワードの行ではなくパスの行に 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> let::\nm!() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(型の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R377 キーワード(let)の後ろの :: で改行した型の位置のマクロ(-> let::<改行>m!() {})は、キーワードをパスの段に数えず、キーワードの行ではなくパスの最初の段 m の行に 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> fn::m!() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: fn"$'\n'"$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R378 fn の後ろの :: で始まる型の位置のマクロ(-> fn::m!() {})は、fn をパスの段に数えず fn ポインタの fn として出し、読めない形(型の位置のマクロ)も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Self::\nret!() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(型の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R379 Self:: で改行した型の位置のマクロ(-> Self::<改行>ret!() {})は、Self をパスの段に数えず、Self の行ではなくパスの最初の段 ret の行に 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> impl let::\nm!() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(型の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R380 impl の後ろの、キーワード(let)の後ろの :: で改行した型の位置のマクロ(-> impl let::<改行>m!() {})は、impl を照らさず、キーワードの行ではなくパスの最初の段 m の行に 読めない形(型の位置のマクロ)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> impl fn::m!() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: fn"$'\n'"$r1:1: 読めない形(型の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R381 impl の後ろの、fn の後ろの :: で始まる型の位置のマクロ(-> impl fn::m!() {})は、impl を照らさず、fn と 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> let::X {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::X"$'\n'"$r1:2: std::fs::File" \
  'R382 型の位置のキーワード(let)の後ろの :: で始まるパス(-> let::X)は、キーワードをパスの段に数えず、キーワードの後ろの :: を残した ::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(x: &mut ::\nm::ret!()) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(型の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R383 引数の型の &mut の後ろの :: で改行した型の位置のマクロ(x: &mut ::<改行>m::ret!())は、mut の行ではなくパスの最初の段 m の行に 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> impl Self::\nm!() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(型の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R384 impl の後ろの Self:: で改行した型の位置のマクロ(-> impl Self::<改行>m!() {})は、impl を照らさず、Self の行ではなくパスの最初の段 m の行に 読めない形(型の位置のマクロ)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> let::crate::X {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::crate::X"$'\n'"$r1:2: std::fs::File" \
  'R385 型の位置のキーワード(let)の後ろの crate:: から始まるパス(-> let::crate::X)は、キーワードをパスの段に数えず、キーワードの後ろの :: を残した ::crate::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(x: &mut ::\nm::T) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: ::m::T"$'\n'"$r1:3: std::fs::File" \
  'R386 引数の型の &mut の後ろの :: で改行したマクロでないパス(x: &mut ::<改行>m::T)は、mut の行ではなくパスの最初の段 m の行に、先頭の :: を残した ::m::T で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> let::\nX {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: ::X"$'\n'"$r1:3: std::fs::File" \
  'R387 型の位置のキーワード(let)の後ろの :: で改行したパス(-> let::<改行>X)は、キーワードをパスの段に数えず、キーワードの行ではなくパスの最初の段 X の行に、キーワードの後ろの :: を残した ::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> let::self::X {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::self::X"$'\n'"$r1:2: std::fs::File" \
  'R388 型の位置のキーワード(let)の後ろの self:: から始まるパス(-> let::self::X)は、キーワードをパスの段に数えず、キーワードの後ろの :: を残した ::self::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> let::super::X {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::super::X"$'\n'"$r1:2: std::fs::File" \
  'R389 型の位置のキーワード(let)の後ろの super:: から始まるパス(-> let::super::X)は、キーワードをパスの段に数えず、キーワードの後ろの :: を残した ::super::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() where ::X: Sized {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::X"$'\n'"$r1:1: Sized"$'\n'"$r1:2: std::fs::File" \
  'R390 where 句の :: で始まる 1 段の名前(where ::X: Sized)は、後ろに : が続いても引数・フィールドの名前と読まず、先頭の :: を残した ::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() where let::X: Sized {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::X"$'\n'"$r1:1: Sized"$'\n'"$r1:2: std::fs::File" \
  'R391 where 句のキーワード(let)の後ろの :: で始まる 1 段の名前(where let::X: Sized)は、キーワードをパスの段に数えず、後ろに : が続いても引数・フィールドの名前と読まず、キーワードの後ろの :: を残した ::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(x: u8) where <u8 as Tr>::X: Sized {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::X"$'\n'"$r1:1: Sized"$'\n'"$r1:1: Tr"$'\n'"$r1:1: u8"$'\n'"$r1:1: u8"$'\n'"$r1:2: std::fs::File" \
  'R392 where 句の <u8 as Tr>:: の後ろの 1 段の名前(where <u8 as Tr>::X: Sized)は、後ろに : が続いても引数・フィールドの名前と読まず、:: を残した ::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Foo<::X = u8> {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 Foo)"$'\n'"$r1:1: 読めない形(項目でない字句 X)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: std::fs::File" \
  'R393 <> の中の :: で始まる 1 段の名前(-> Foo<::X = u8>)は、rustc 1.97.0 は拒む。束縛の左辺が識別子 1 段(と <…>・::<…>・(…))でないので束縛とも型の引数とも読まず、fn の見出しの字句を項目でない字句として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Foo<let::X = u8> {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 Foo)"$'\n'"$r1:1: 読めない形(項目でない字句 X)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 let)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: std::fs::File" \
  'R394 <> の中のキーワード(let)の後ろの :: で始まる 1 段の名前(-> Foo<let::X = u8>)は、rustc 1.97.0 は拒む。束縛の左辺が識別子 1 段(と <…>・::<…>・(…))でないので束縛とも型の引数とも読まず、fn の見出しの字句を項目でない字句として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<T>() -> ::T {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::T"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: std::fs::File" \
  'R395 型引数 T を宣言した項目の :: で始まる 1 段の名前(pub fn f<T>() -> ::T)は、宣言した型引数と読まず、先頭の :: を残した ::T で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<T>() -> let::T {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::T"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: std::fs::File" \
  'R396 型引数 T を宣言した項目のキーワード(let)の後ろの :: で始まる 1 段の名前(pub fn f<T>() -> let::T)は、キーワードをパスの段に数えず、宣言した型引数と読まず、キーワードの後ろの :: を残した ::T で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<T>() -> <u8 as Tr>::T {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::T"$'\n'"$r1:1: Tr"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: std::fs::File" \
  'R397 型引数 T を宣言した項目の <u8 as Tr>:: の後ろの 1 段の名前(pub fn f<T>() -> <u8 as Tr>::T)は、宣言した型引数と読まず、:: を残した ::T で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Foo<<u8 as Tr>::X = u8> {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 Foo)"$'\n'"$r1:1: 読めない形(項目でない字句 Tr)"$'\n'"$r1:1: 読めない形(項目でない字句 X)"$'\n'"$r1:1: 読めない形(項目でない字句 as)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: std::fs::File" \
  'R398 <> の中の <u8 as Tr>:: の後ろの 1 段の名前(-> Foo<<u8 as Tr>::X = u8>)は、rustc 1.97.0 は拒む。束縛の左辺が識別子 1 段(と <…>・::<…>・(…))でないので束縛とも型の引数とも読まず、fn の見出しの字句を項目でない字句として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<A>() where A: Sized, ::X: Sized {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::X"$'\n'"$r1:1: Sized"$'\n'"$r1:1: Sized"$'\n'"$r1:1: 型引数 A"$'\n'"$r1:2: std::fs::File" \
  'R399 where 句の , の後ろの :: で始まる 1 段の名前(where A: Sized, ::X: Sized)は、後ろに : が続いても引数・フィールドの名前と読まず、先頭の :: を残した ::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<T>(x: ::T) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::T"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: std::fs::File" \
  'R402 型引数 T を宣言した項目の : の後ろの :: で始まる 1 段の名前(pub fn f<T>(x: ::T))は、宣言した型引数と読まず、先頭の :: を残した ::T で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<T>() -> Vec<::T> {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: ::T"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:2: std::fs::File" \
  'R403 型引数 T を宣言した項目の <> の中の :: で始まる 1 段の名前(pub fn f<T>() -> Vec<::T>)は、宣言した型引数と読まず、先頭の :: を残した ::T で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Foo<u8, ::X = u8> {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ,)"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 Foo)"$'\n'"$r1:1: 読めない形(項目でない字句 X)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: std::fs::File" \
  'R404 <> の中の , の後ろの :: で始まる 1 段の名前(-> Foo<u8, ::X = u8>)は、rustc 1.97.0 は拒む。束縛の左辺が識別子 1 段(と <…>・::<…>・(…))でないので束縛とも型の引数とも読まず、fn の見出しの字句を項目でない字句として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() where ::\nX: Sized {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: ::X"$'\n'"$r1:2: Sized"$'\n'"$r1:3: std::fs::File" \
  'R405 where 句の :: で改行した 1 段の名前(where ::<改行>X: Sized)は、後ろに : が続いても引数・フィールドの名前と読まず、:: の行ではなく名前 X の行に、先頭の :: を残した ::X で照らす' \
  run_with_root "$tree"

place_tree || exit 1
printf 'm::thread_local! { static X: u8 = 0; }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R39 パスの付いた項目の位置のマクロ(m::thread_local! { … })は m と :: を項目でない字句として出さず 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '::m::x!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R40 :: で始まる丸括弧の項目の位置のマクロ(::m::x!();)は 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'crate::x![];\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R41 crate:: で始まる角括弧の項目の位置のマクロ(crate::x![];)は 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'self::x! {}\nsuper::y! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R42 self:: と super:: で始まる項目の位置のマクロ(self::x! {}・super::y! {})は、それぞれ 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'm // c\n::\n/* c */ x! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:4: std::fs::File" \
  'R43 改行とコメントを挟んだパスの項目の位置のマクロ(m // c<改行>::<改行>/* c */ x! {})は、パスの最初の段 m の行に 読めない形(項目の位置のマクロ)を 1 行だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[cfg(unix)]\nm::x! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R44 属性の付いたパスの項目の位置のマクロ(#[cfg(unix)]<改行>m::x! {})は、属性の行ではなくパスの行に 読めない形(項目の位置のマクロ)を 1 行だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl CodebaseError { m::x! {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R45 impl の本体の中のパスの付いた項目の位置のマクロ(impl CodebaseError { m::x! {} })は 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'default\n::x! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R46 後ろに :: の続く default(default<改行>::x! {})は修飾子と読まずパスの最初の段とし、default の行に 読めない形(項目の位置のマクロ)を 1 行だけ出し、::x の行には出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'm::x {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 m)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: std::fs::File" \
  'R47 ! の続かないパス(m::x {})は項目の位置のマクロと読まず、m・::・x・{ を 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'macro_rules! m { () => {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R48 ! の後ろが括弧でない項目の位置のマクロ(macro_rules! m { … })も 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '::\nm::x! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R49 前の行の :: で始まるパスの項目の位置のマクロ(::<改行>m::x! {})は、:: の行ではなくパスの最初の段 m の行に 読めない形(項目の位置のマクロ)を 1 行だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn g() -> std::fs::File { loop {} }\nm::x!\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)" \
  'R50 パスの付いた項目の位置のマクロ(m::x!)の後ろに括弧の無いままファイルが終わると、読めない形(項目の位置のマクロ)を 1 行だけ出し、前の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'a::b::c! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R51 3 段のパスの項目の位置のマクロ(a::b::c! {})は a・::・b を項目でない字句として出さず 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'safe\n::x! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R52 後ろに :: の続く safe(safe<改行>::x! {})は修飾子と読まずパスの最初の段とし、safe の行に 読めない形(項目の位置のマクロ)を 1 行だけ出し、::x の行には出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '1 ! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 !)"$'\n'"$r1:1: 読めない形(項目でない字句 1)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: std::fs::File" \
  'R53 パスでない字句(1)の後ろの !(1 ! {})は項目の位置のマクロと読まず、1・!・{ を 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl CodebaseError { default fn h() -> std::fs::File { loop {} } }' || exit 1
run_case deny "$r1:1: std::fs::File" \
  'R54 後ろに :: の続かない default(impl CodebaseError { default fn h() -> std::fs::File { … } })は修飾子として飛ばし、default を 読めない形(項目でない字句 default)で出さず、-> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R55 可視性(pub)で終わるファイルは、最後の字句の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'm::x! {}\npub\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: 読めない形(項目でない字句 )" \
  'R56 項目の後ろの可視性(m::x! {}<改行>pub)で終わるファイルは、pub の行に 読めない形(項目でない字句 )を出し、前の行の 読めない形(項目の位置のマクロ)も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'#[a]' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R57 属性(#[a])で終わるファイルは、最後の字句の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub(crate)' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R58 範囲付きの可視性(pub(crate))で終わるファイルは、最後の字句の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub unsafe extern "C"' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R59 修飾子(pub unsafe extern "C")で終わるファイルは、最後の字句の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'#[a' || exit 1
run_case deny "$r1:1: 読めない形(閉じない括弧)"$'\n'"$r1:1: 読めない形(項目でない字句 )" \
  'R60 閉じない属性(#[a)で終わるファイルは、読めない形(閉じない括弧)と、最後の字句の行の 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub\nunsafe\n// c\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R61 行をまたぐ可視性と修飾子(pub<改行>unsafe<改行>// c)で終わるファイルは、最初の字句の行でもコメントの行でもなく、最後の字句(unsafe)の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl X { pub' || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(閉じない括弧)"$'\n'"$r1:1: 読めない形(項目でない字句 )" \
  'R62 閉じない impl の本体の中の可視性(impl X { pub)で終わるファイルは、X と 読めない形(閉じない括弧)と 読めない形(項目でない字句 )を出し、本体の外へ戻った後も重ねて報告しない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl X {\npub fn f() {\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(閉じない括弧)" \
  'R63 入れ子で 2 つ閉じない括弧(impl X {<改行>pub fn f() {)は、一番外側の開き括弧の行に 読めない形(閉じない括弧)を 1 回だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> u8) { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:1: 読めない形(余分な閉じ括弧)"$'\n'"$r1:2: std::fs::File" \
  'R64 項目の並びの外の余分な )(-> u8) {)は、その行に 読めない形(余分な閉じ括弧)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S { pub a: u8]\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:2: 読めない形(余分な閉じ括弧)"$'\n'"$r1:3: std::fs::File" \
  'R65 { を ] で閉じた struct(pub struct S { pub a: u8]<改行>})は、] を { の対と読み、次の行の } に 読めない形(余分な閉じ括弧)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub const A: Option<u8 = None;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: std::fs::File" \
  'R66 const の型の対の > が無い <(Option<u8 = None;)は、< の行に 読めない形(閉じない <)と、照らす範囲の終わりの = を関連型の束縛と読まずに u8 を出し、次の行の pub fn には -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn f() -> Foo<u8 { loop {} } pub fn g() -> std::fs::File { loop {} }' || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(閉じない <)" \
  'R67 照らさない fn の戻り値の対の > が無い <(-> Foo<u8 {)は、後ろの pub fn を読み飛ばさず -> std::fs::File と 読めない形(閉じない <)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl Foo<;> for E {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: E"$'\n'"$r1:1: Foo"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: std::fs::File" \
  'R68 対の > より先に ; が来る <(impl Foo<;> for E)は <…> と読まず、Foo と E と 読めない形(閉じない <)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> Option<u8;\npub fn g() -> Option<u8;\n' | place_case || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: u8" \
  'R69 対の > が無い < が 2 つの項目にあれば、見出しの走査で括弧の外に最初に出会った < の行に 読めない形(閉じない <)を 1 回だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl<T X for Y {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: T"$'\n'"$r1:1: X"$'\n'"$r1:1: Y"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: std::fs::File" \
  'R70 型引数の並びの対の > が無い <(impl<T X)は型引数を宣言せず、T を名前として照らし、読めない形(閉じない <)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '# x\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 #)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:2: std::fs::File" \
  'R71 後ろが [ でない #(# x)は属性と読まず、# と x を 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#![allow(x)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: std::fs::File" \
  'R72 内側の属性(#![allow(x)])は属性と読んで飛ばし、読めない形を出さずに、次の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub const A: Option<u8 = None;' || exit 1
place_file_under "$infrastructure/src/driver" r2.rs <<<'pub const A: Option<u8 = None;' || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r2:1: u8"$'\n'"$r2:1: 読めない形(閉じない <)" \
  'R73 前のファイルで 読めない形(閉じない <)を出したことを次のファイルへ持ち越さず、どちらのファイルの対の > が無い <(Option<u8 = None;)にも 読めない形(閉じない <)を出す(< の後ろの u8 もどちらのファイルでも出す)' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub const A: Option<u8> = None;\npub const B: Option<u8 = -1;\n' | place_case || exit 1
printf 'pub const A: Option<u8 = -1;\npub const B: Option<u8> = None;\n' |
  place_file_under "$infrastructure/src/driver" r2.rs || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:2: u8"$'\n'"$r1:2: 読めない形(閉じない <)"$'\n'"$r2:1: u8"$'\n'"$r2:1: 読めない形(閉じない <)"$'\n'"$r2:2: u8" \
  'R415 前のファイルの < の対を、どちらの順に読んでも次のファイルへ持ち越さず、r1 の 2 行目と r2 の 1 行目の対の > が無い <(Option<u8 = -1;。相手のファイルの同じ字句の位置には対のある < が来る)にそれぞれ 読めない形(閉じない <)を出し、対のある <(Option<u8> = None;)の u8 も、対の無い < の後ろの u8 も、どちらのファイルでも出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl Foo< for E {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: E"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: std::fs::File" \
  'R74 直後が for の対の > が無い <(impl Foo< for E)は trait の impl と読み、Foo を照らさず E と 読めない形(閉じない <)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '\n#!x\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 #)"$'\n'"$r1:2: 読めない形(項目でない字句 !)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:3: std::fs::File" \
  'R75 2 行目の #!x(! の後ろが [ でない #)は内側の属性と読まず、# と ! と x を 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(a: Vec<u8) {}\npub const A: Option<u8 = None;\n' | place_case || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:2: u8"$'\n'"$r1:2: 読めない形(閉じない <)" \
  'R76 括弧の中の対の無い <(f(a: Vec<u8))は数えず、見出しの走査で括弧の外に出会った <(Option<u8 = None;)の行に 読めない形(閉じない <)を出す(どちらの < の後ろの u8 も出す)' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn a() {}\n]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(余分な閉じ括弧)"$'\n'"$r1:3: std::fs::File" \
  'R77 余分な ] は、その行に 読めない形(余分な閉じ括弧)だけを出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<A: Into<u8>, B>(a: A, b: B) {}' || exit 1
run_case deny "$r1:1: Into"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 A"$'\n'"$r1:1: 型引数 B" \
  'R78 型引数の境界の <…> を閉じた後ろの , (A: Into<u8>, B)は型引数を区切り、Into と u8 と 型引数 A と 型引数 B を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<A: Tr<u8, B>>(a: A) {}' || exit 1
run_case deny "$r1:1: B"$'\n'"$r1:1: Tr"$'\n'"$r1:1: u8"$'\n'"$r1:1: 型引数 A" \
  'R79 型引数の境界の <…> の中の , (A: Tr<u8, B>)は型引数を区切らず、B を宣言した型引数と読まずに名前として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub type A = Vec<std::fs::File>' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R80 字句の列の最後の字句が対の > なら(改行も ; も無い pub type A = Vec<std::fs::File>)<…> と読み、読めない形(閉じない <)を出さずに、std::fs::File と、; の無いまま終わる type の 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S { pub a: Vec<u8 }\npub const B: bool = 1 > 2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: bool"$'\n'"$r1:3: std::fs::File" \
  'R81 フィールドの型の < の対の > を探す走査は < を囲む } で止まり、後ろの項目の > (1 > 2)を対と読まずに 読めない形(閉じない <)を出し、後ろの項目の bool と std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'x[0]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 [)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:2: std::fs::File" \
  'R82 # で始まらない [ (x[0])は属性と読まず、x と [ を 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#a[b]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 #)"$'\n'"$r1:1: 読めない形(項目でない字句 [)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:2: std::fs::File" \
  'R83 # の 2 つ後ろが [ でも、あいだが ! でない(#a[b])なら属性と読まず、# と a と [ を 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct Example { pub value: String }\nconst LESS: bool = 1 < 2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: std::fs::File" \
  'R84 後ろに , の無い最後のフィールド(pub struct Example { pub value: String })の走査は } で止まり、後ろの項目の < (1 < 2)に 読めない形(閉じない <)を出さずに、次の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct Example(pub String);\nconst LESS: bool = 1 < 2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: std::fs::File" \
  'R85 タプル struct の最後のフィールド(pub struct Example(pub String);)の走査は ) で止まり、後ろの項目の < (1 < 2)に 読めない形(閉じない <)を出さずに、次の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R86 本体も ; も無いまま字句の列が終わる struct(pub struct)は、struct の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub enum' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R87 本体の無いまま字句の列が終わる enum(pub enum)は、enum の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub trait' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R88 本体の無いまま字句の列が終わる trait(pub trait)は、trait の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub type' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R89 ; の無いまま字句の列が終わる type(pub type)は、type の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub mod' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R90 名前も本体も ; も無いまま字句の列が終わる mod(pub mod)は、mod の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub union U' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R91 本体も ; も無いまま字句の列が終わる union(pub union U)は、union の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'struct S' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R92 pub でない項目(struct S)も、本体も ; も無いまま字句の列が終われば 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R93 本体も ; も無いまま字句の列が終わる fn(pub fn)は、fn の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub unsafe fn' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R94 修飾子の後ろの fn で字句の列が終わる(pub unsafe fn)なら、fn の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub const' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R95 ; の無いまま字句の列が終わる const(pub const)は、const の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub static' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R96 ; の無いまま字句の列が終わる static(pub static)は、static の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub use' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R97 ; の無いまま字句の列が終わる use(pub use)は、use の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl X' || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R98 本体の無いまま字句の列が終わる impl(impl X)は、self の型の X と 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl<T> X for Y' || exit 1
run_case deny "$r1:1: Y"$'\n'"$r1:1: 型引数 T"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R99 本体の無いまま字句の列が終わる trait の impl(impl<T> X for Y)は、self の型の Y と 型引数 T と 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S<T>' || exit 1
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R100 型引数の並びの対の > の後ろで字句の列が終わる struct(pub struct S<T>)は、型引数 T と 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S where T: X' || exit 1
run_case deny "$r1:1: T"$'\n'"$r1:1: X"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R101 where の後ろで字句の列が終わる struct(pub struct S where T: X)は、境界の X と、宣言していない述語の左の型の T と 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub\nstruct\nS\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(終わらない項目)" \
  'R102 行をまたぐ可視性と項目(pub<改行>struct<改行>S)で終わるファイルは、可視性の行でも最後の字句の行でもなく、struct の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(\n) -> u8\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: u8" \
  'R103 本体の無い fn のシグネチャが行をまたいで終わる(pub fn f(<改行>) -> u8)なら、fn の行に 読めない形(終わらない項目)を出し、戻り値の u8 も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn g() -> std::fs::File { loop {} }\nmod\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:2: 読めない形(終わらない項目)" \
  'R104 完結した項目の後ろの mod で終わるファイル(pub fn g() -> std::fs::File { loop {} }<改行>mod)は、std::fs::File と、mod の行の 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<\nconst\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(閉じない <)" \
  'R105 対の > の無い < の後ろで字句の列が終わる fn(pub fn f<<改行>const)は、< の行の 読めない形(閉じない <)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl<const' || exit 1
run_case deny "$r1:1: 読めない形(閉じない <)" \
  'R106 対の > の無い < の後ろで字句の列が終わる impl(impl<const)は、読めない形(閉じない <)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub use a as' || exit 1
run_case deny "$r1:1: a"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R107 as の後ろで字句の列が終わる use(pub use a as)は、as の行に葉の a を出し、読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub use a\nas\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: a" \
  'R108 次の行の as で字句の列が終わる use(pub use a<改行>as)は、as の行に葉の a を、use の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'mod tests { impl X { mod' || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: cfg(test) の無い、テストのパスに当たる mod"$'\n'"$r1:1: 読めない形(閉じない括弧)" \
  'R109 閉じない impl の本体の中の mod で終わるファイル(mod tests { impl X { mod)は、cfg(test) の無い、テストのパスに当たる mod を外側の mod tests の 1 回だけ出し、読めない形(閉じない括弧)に 読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub use a as\nb;\n' | place_case || exit 1
run_case deny "$r1:2: a" \
  'R110 as の次の行の名前と ; で終わる use(pub use a as<改行>b;)は、; の行に葉の a だけを出し、読めない形(終わらない項目)を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub type A = Vec<' || exit 1
run_case deny "$r1:1: 読めない形(閉じない <)" \
  'R111 対の > の無い < で字句の列が終わる type(pub type A = Vec<)は、読めない形(閉じない <)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn a() {}\nconst C: char = \047\047;\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(文字)" \
  'R112 読めない形(文字)を出した行の残りを読まずに字句の列が終わるファイル(fn a() {}<改行>const C: char = '"''"';)は、読めない形(文字)だけを出し、; の読めなかった const に 読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S }' || exit 1
run_case deny "$r1:1: 読めない形(余分な閉じ括弧)" \
  'R113 見出しの後ろの余分な閉じ括弧で字句の列が終わる struct(pub struct S })は、読めない形(余分な閉じ括弧)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern crate x' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R114 ; の無いまま字句の列が終わる extern crate(extern crate x)は、extern の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub extern crate' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R115 可視性の後ろの extern crate で字句の列が終わる(pub extern crate)なら、extern の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'extern crate x #[a]\npub fn f() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:1: 読めない形(項目でない字句 )" \
  'R116 名前の後ろの外側の属性の後ろに ; の無い extern crate の次の行の項目(extern crate x #[a]<改行>pub fn f() -> std::fs::File { loop {} })は、; を探す extern crate の続きと読んで照らさず、extern の行に 読めない形(終わらない項目)と、名前の後ろの属性の 読めない形(項目でない字句 )だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct' || exit 1
place_file_under "$infrastructure/src/driver" r2.rs <<<'pub struct' || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r2:1: 読めない形(終わらない項目)" \
  'R117 前のファイルで読めない形(終わらない項目)を出したことを次のファイルへ持ち越さず、2 つのファイルの本体の無いまま終わる struct(どちらも pub struct)のどちらにも 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {}\nx\npub struct\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 x)" \
  'R118 項目でない字句の後ろの本体の無いまま終わる struct(pub struct S {}<改行>x<改行>pub struct)は、x の行の 読めない形(項目でない字句 x)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub type A = ret!()' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)" \
  'R119 型の位置のマクロで字句の列が終わる type(pub type A = ret!())は、読めない形(型の位置のマクロ)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub const C: char = \047\\x;\n' | place_case || exit 1
run_case deny "$r1:1: char"$'\n'"$r1:1: 読めない形(文字)" \
  'R120 閉じない \ の文字で行の残りを読まずに字句の列が終わる const(pub const C: char = '"'"'\x;)は、型の char と 読めない形(文字)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub use std::path::PathBuf as' || exit 1
run_case deny "$r1:1: PathBuf"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R121 許可表の綴りを葉にした as で字句の列が終わる use(pub use std::path::PathBuf as)は、as の行に葉の PathBuf と 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub static S: u8 = 0\n+ m! {\n    impl X {}\n}\n' | place_case || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:3: 読めない形(項目の並びの外の impl)" \
  'R122 ; の無いまま字句の列が終わる static(pub static S: u8 = 0<改行>+ m! {<改行>    impl X {}<改行>})は、型の u8 と static の行の 読めない形(終わらない項目)に、初期化式のマクロの呼び出しの波括弧の中の impl の行の 読めない形(項目の並びの外の impl)を重ねて出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub union' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R123 名前も本体も ; も無いまま字句の列が終わる union(pub union)は、union の行に 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> impl ::m::' || exit 1
run_case deny "$r1:1: impl ::m"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R124 impl の後ろの :: で始まるパスの途中の :: で字句の列が終わる(pub fn f() -> impl ::m::)と、impl ::m と 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> dyn ::' || exit 1
run_case deny "$r1:1: dyn ::"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R125 dyn の後ろの先頭の :: で字句の列が終わる(pub fn f() -> dyn ::)と、dyn :: と 読めない形(終わらない項目)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> impl\n::m::ret!(std::fs::File) { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(型の位置のマクロ)" \
  'R126 impl の後ろの :: で始まるパスの型の位置のマクロ(pub fn f() -> impl<改行>::m::ret!(std::fs::File))は、パスの最初の段の行に 読めない形(型の位置のマクロ)だけを出し、impl も括弧の中の std::fs::File も出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> impl ret!(std::fs::File) { loop {} }' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)" \
  'R127 impl の後ろの型の位置のマクロ(pub fn f() -> impl ret!(std::fs::File))は、読めない形(型の位置のマクロ)だけを出し、impl ret も括弧の中の std::fs::File も出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f(x: &dyn ret!(std::fs::File)) {}' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)" \
  'R128 dyn の後ろの型の位置のマクロ(pub fn f(x: &dyn ret!(std::fs::File)))は、読めない形(型の位置のマクロ)だけを出し、dyn ret も括弧の中の std::fs::File も出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f() -> impl crate::m::ret!(std::fs::File) { loop {} }' || exit 1
run_case deny "$r1:1: 読めない形(型の位置のマクロ)" \
  'R129 impl の後ろの crate:: で始まるパスの型の位置のマクロ(pub fn f() -> impl crate::m::ret!(std::fs::File))は、読めない形(型の位置のマクロ)だけを出し、impl crate::m::ret も括弧の中の std::fs::File も出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() -> impl\n::m::\nret!(std::fs::File) { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(型の位置のマクロ)" \
  'R130 impl の後ろの :: で始まるパスの型の位置のマクロが段の途中で改行する(pub fn f() -> impl<改行>::m::<改行>ret!(std::fs::File))ときは、最後の段の行ではなくパスの最初の段の行に 読めない形(型の位置のマクロ)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<const>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い const 引数)" \
  'R131 名前の無い const 引数(pub fn f<const>() {})は、読めない形(名前の無い const 引数)だけを出し、後ろの > を型引数として出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<const, T>() {}' || exit 1
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: 読めない形(名前の無い const 引数)" \
  'R132 名前の無い const 引数の後ろの型引数(pub fn f<const, T>() {})は、型引数 T と 読めない形(名前の無い const 引数)を出し、間の , を型引数として出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"pub fn f<const 'a>() {}" || exit 1
run_case deny "$r1:1: 読めない形(名前の無い const 引数)" \
  "R133 const の後ろがライフタイムの引数(pub fn f<const 'a>() {})は、読めない形(名前の無い const 引数)だけを出し、ライフタイムの名前 a を型引数として出さない" \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<\nconst\n>() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(名前の無い const 引数)" \
  'R134 名前の無い const 引数が行をまたぐ(pub fn f<<改行>const<改行>>() {})ときは、< の行でも > の行でもなく const の行に 読めない形(名前の無い const 引数)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl<const> X {}\npub fn g<const>() {}\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(名前の無い const 引数)"$'\n'"$r1:2: 読めない形(名前の無い const 引数)" \
  'R135 名前の無い const 引数を持つ項目が 2 つある(impl<const> X {}<改行>pub fn g<const>() {})と、self の型の X と、項目ごとに 読めない形(名前の無い const 引数)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S<const>' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い const 引数)" \
  'R136 名前の無い const 引数の後ろで字句の列が終わる struct(pub struct S<const>)は、読めない形(名前の無い const 引数)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<const 1>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い const 引数)" \
  'R137 const の後ろが数の引数(pub fn f<const 1>() {})は、読めない形(名前の無い const 引数)だけを出し、数の 1 を型引数として出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<const "x">() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い const 引数)" \
  'R138 const の後ろが文字列の引数(pub fn f<const "x">() {})は、読めない形(名前の無い const 引数)だけを出し、文字列を型引数として出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { pub struct }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: std::fs::File" \
  'R139 inline の mod の閉じ括弧で終わる struct(mod m { pub struct })は、読めない形(終わらない項目)を出し、mod の外の次の行の fn を struct の見出しとして読まずに、-> std::fs::File を 1 回だけ出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
printf 'impl X { fn f() }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: std::fs::File" \
  'R140 impl の閉じ括弧で終わる fn(impl X { fn f() })は、self の型の X と 読めない形(終わらない項目)を出し、impl の外の次の行の fn を fn の本体として読まずに、-> std::fs::File を 1 回だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait T { fn f() }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: std::fs::File" \
  'R141 pub でない trait の閉じ括弧で終わる fn(trait T { fn f() })は、読めない形(終わらない項目)を出し、trait の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { pub enum E }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: std::fs::File" \
  'R142 inline の mod の閉じ括弧で終わる enum(mod m { pub enum E })は、読めない形(終わらない項目)を出し、mod の外の次の行の fn を enum の本体として読まずに、-> std::fs::File を 1 回だけ出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
printf 'mod m { pub trait T }\nfn g() -> std::fs::File { impl X {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: 読めない形(項目の並びの外の impl)" \
  'R143 inline の mod の閉じ括弧で終わる trait(mod m { pub trait T })は、読めない形(終わらない項目)を出し、mod の外の次の行の fn の本体を trait の本体として読まずに、その中の impl に 読めない形(項目の並びの外の impl)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { impl X }\nfn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(終わらない項目)" \
  'R144 inline の mod の閉じ括弧で終わる impl(mod m { impl X })は、self の型の X と 読めない形(終わらない項目)だけを出し、mod の外の次の行の pub でない fn を impl の本体として読まない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { pub struct S where T: X }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: T"$'\n'"$r1:1: X"$'\n'"$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: std::fs::File" \
  'R145 inline の mod の閉じ括弧で終わる where の付いた struct(mod m { pub struct S where T: X })は、境界の X と、宣言していない述語の左の型の T と 読めない形(終わらない項目)を出し、mod の外の次の行の fn を struct の本体として読まずに、-> std::fs::File を 1 回だけ出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
printf 'mod m {\npub use a as\n}\n' | place_case || exit 1
run_case deny "$r1:2: a"$'\n'"$r1:2: 読めない形(終わらない項目)" \
  'R146 inline の mod の閉じ括弧の前で as の後ろが終わる pub use(mod m {<改行>pub use a as<改行>})は、use の行に葉の名前 a と 読めない形(終わらない項目)を出し、閉じ括弧の行に a を出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { pub union }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: std::fs::File" \
  'R147 inline の mod の閉じ括弧で終わる union(mod m { pub union })は、union を 読めない形(項目でない字句 union)で出さずに 読めない形(終わらない項目)を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
place_case <<<'mod m { mod }{ impl X {} }' || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:1: 読めない形(項目の並びの外の impl)" \
  'R149 inline の mod の閉じ括弧で終わる mod(mod m { mod }{ impl X {} })は、読めない形(終わらない項目)と、閉じ括弧の後ろの { に 読めない形(項目でない字句 {)を出し、その中の impl を項目と読まずに 読めない形(項目の並びの外の impl)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'impl X { fn }<T>' || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 T)" \
  'R150 impl の閉じ括弧で終わる fn の後ろの <T>(impl X { fn }<T>)は、self の型の X と 読めない形(終わらない項目)と、<・>・T を 読めない形(項目でない字句 …)で出し、T を fn の型引数として出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod a { pub struct }\nmod b { pub struct }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R151 終わらない項目を持つ inline の mod が 2 つ並ぶ(mod a { pub struct }<改行>mod b { pub struct })ファイルは、1 つ目の mod の行に 読めない形(終わらない項目)を 1 つだけ出し、2 つ目の mod の名前 b を出さない' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
printf 'mod a { mod b {} pub struct }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: std::fs::File" \
  'R152 中の inline の mod を読み終えた後ろで外の mod の閉じ括弧で終わる struct(mod a { mod b {} pub struct })は、読めない形(終わらない項目)を出し、外の mod の外の次の行の fn を struct の見出しとして読まずに、-> std::fs::File を 1 回だけ出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
printf 'mod m {\n    #![allow(dead_code)]\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: std::fs::File" \
  'R153 内側の属性だけを持つ inline の mod(mod m {<改行>    #![allow(dead_code)]<改行>})は、読めない形(終わらない項目)も 読めない形(項目でない字句 )も出さず、mod の外の次の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
const S: &str = "x;
fn f() {}
fn g() {}
RS
run_case deny "$r1:3: 読めない形(閉じない文字列かコメント)" \
  'R154 最後の行より前で開いた閉じない文字列は、開いた行ではなくファイルの最後の行に 読めない形(閉じない文字列かコメント)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<fn>() {}' || exit 1
run_case deny "$r1:1: fn"$'\n'"$r1:1: 読めない形(名前の無い型引数)" \
  'R155 キーワードの fn を名前の位置に置いた型引数(pub fn f<fn>() {})は、照らす範囲の fn と 読めない形(名前の無い型引数)を出し、型引数 fn を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<const const>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い const 引数)" \
  'R156 const の後ろがキーワードの const の引数(pub fn f<const const>() {})は、読めない形(名前の無い const 引数)だけを出し、型引数 const を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<Self>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R157 パスの最初の段に書けるキーワードの Self を名前の位置に置いた型引数(pub fn f<Self>() {})は、読めない形(名前の無い型引数)だけを出し、型引数 Self を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<const Self>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い const 引数)" \
  'R158 const の後ろがパスの最初の段に書けるキーワードの Self の引数(pub fn f<const Self>() {})は、読めない形(名前の無い const 引数)だけを出し、型引数 Self を出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<\nwhere\n>() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(名前の無い型引数)" \
  'R159 名前の位置がキーワードの型引数が行をまたぐ(pub fn f<<改行>where<改行>>() {})ときは、< の行でも > の行でもなく where の行に 読めない形(名前の無い型引数)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S<type>' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R160 名前の位置がキーワードの型引数の後ろで字句の列が終わる struct(pub struct S<type>)は、読めない形(名前の無い型引数)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl<where> X {}\npub fn g<where>() {}\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(名前の無い型引数)"$'\n'"$r1:2: 読めない形(名前の無い型引数)" \
  'R161 名前の位置がキーワードの型引数を持つ項目が 2 つある(impl<where> X {}<改行>pub fn g<where>() {})と、self の型の X と、項目ごとに 読めない形(名前の無い型引数)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<crate>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R162 後ろに :: の続かない crate を名前の位置に置いた型引数(pub fn f<crate>() {})は、読めない形(名前の無い型引数)だけを出し、型引数 crate を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<1>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R163 数を名前の位置に置いた型引数(pub fn f<1>() {})は、読めない形(名前の無い型引数)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<,>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R164 名前の位置が , の空の型引数(pub fn f<,>() {})は、読めない形(名前の無い型引数)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<"x">() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R165 文字列を名前の位置に置いた型引数(pub fn f<"x">() {})は、読めない形(名前の無い型引数)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"pub fn f<'a, 1>() {}" || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  "R166 ライフタイムの後ろの , の後ろの名前の位置に数を置いた型引数(pub fn f<'a, 1>() {})は、読めない形(名前の無い型引数)だけを出し、ライフタイムの名前 a を型引数として出さない" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<T, 1>() {}' || exit 1
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: 読めない形(名前の無い型引数)" \
  'R167 型引数の後ろの , の後ろの名前の位置に数を置いた型引数(pub fn f<T, 1>() {})は、型引数 T と 読めない形(名前の無い型引数)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"pub fn f<'a,,>() {}" || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  "R168 ライフタイムの後ろの空の型引数(pub fn f<'a,,>() {})は、2 つ目の , に 読めない形(名前の無い型引数)を 1 回だけ出し、並びを閉じる > の前の , を空の引数と読まない" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<()>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R169 括弧を名前の位置に置いた型引数(pub fn f<()>() {})は、読めない形(名前の無い型引数)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<\n1\n>() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(名前の無い型引数)" \
  'R170 名前の位置が数の型引数が行をまたぐ(pub fn f<<改行>1<改行>>() {})ときは、< の行でも > の行でもなく数の行に 読めない形(名前の無い型引数)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub struct S<1>' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R171 名前の位置が数の型引数の後ろで字句の列が終わる struct(pub struct S<1>)は、読めない形(名前の無い型引数)だけを出し、読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl<1> X {}\npub fn g<1>() {}\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(名前の無い型引数)"$'\n'"$r1:2: 読めない形(名前の無い型引数)" \
  'R172 名前の位置が数の型引数を持つ項目が 2 つある(impl<1> X {}<改行>pub fn g<1>() {})と、self の型の X と、項目ごとに 読めない形(名前の無い型引数)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<#>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R173 後ろが [ でない # を名前の位置に置いた型引数(pub fn f<#>() {})は、属性の始まりと読まずに 読めない形(名前の無い型引数)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<1, 2>() {}' || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)"$'\n'"$r1:1: 読めない形(名前の無い型引数)" \
  'R174 名前の位置が数の型引数が同じ行に 2 つある(pub fn f<1, 2>() {})と、字句ごとに 読めない形(名前の無い型引数)を 2 回出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f<(\n)>() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(名前の無い型引数)" \
  'R175 名前の位置の括弧が行をまたぐ(pub fn f<(<改行>)>() {})ときは、閉じ括弧の行でなく開き括弧の行に 読めない形(名前の無い型引数)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n    pub\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R176 可視性で終わる inline の mod の本体(mod m {<改行>    pub<改行>})は、閉じ括弧の行でなく pub の行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { #[allow(dead_code)] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R177 外側の属性で終わる inline の mod の本体(mod m { #[allow(dead_code)] })は、読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl X { #[a] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R178 外側の属性で終わる impl の本体(impl X { #[a] })は、X と 読めない形(項目でない字句 )を出し、impl の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait T { pub }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R179 可視性で終わる trait の本体(trait T { pub })は、読めない形(項目でない字句 )を出し、trait の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub mod m { pub(crate) }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R180 範囲付きの可視性で終わる pub な inline の mod の本体(pub mod m { pub(crate) })は、読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { unsafe }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R181 修飾子で終わる inline の mod の本体(mod m { unsafe })は、読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { fn f() {} pub }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R182 項目の後ろの可視性で終わる inline の mod の本体(mod m { fn f() {} pub })は、読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { #![allow(dead_code)] #[allow(dead_code)] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R183 内側の属性の後ろの外側の属性で終わる inline の mod の本体(mod m { #![allow(dead_code)] #[allow(dead_code)] })は、内側の属性だけとは読まずに 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { fn f() {} #![allow(dead_code)] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R184 項目の後ろの内側の属性で終わる inline の mod の本体(mod m { fn f() {} #![allow(dead_code)] })は、並びの先頭から並ぶ内側の属性とは読まずに 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { pub }\nmod n { pub struct }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R185 可視性で終わる inline の mod の次の行に、終わらない項目を持つ inline の mod が並ぶ(mod m { pub }<改行>mod n { pub struct })と、1 行目に 読めない形(項目でない字句 )を出し、2 行目の 読めない形(終わらない項目)を重ねず、次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n#![allow(dead_code)]\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R186 項目の後ろの内側の属性(fn f() {}<改行>#![allow(dead_code)])で終わるファイルは、並びの先頭から並ぶ内側の属性とは読まずに、最後の字句の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'#![a' || exit 1
run_case deny "$r1:1: 読めない形(閉じない括弧)"$'\n'"$r1:1: 読めない形(項目でない字句 )" \
  'R187 閉じない内側の属性(#![a)で終わるファイルは、内側の属性だけとは読まずに、読めない形(閉じない括弧)と、最後の字句の行の 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { #[(x)] pub(crate) }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R188 ( で始まる外側の属性の後ろの範囲付きの可視性で終わる inline の mod の本体(mod m { #[(x)] pub(crate) })は、内側の属性の並びとは読まずに 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'mod m { #![allow(dead_code)]' || exit 1
run_case deny "$r1:1: 読めない形(閉じない括弧)" \
  'R189 閉じない inline の mod の本体が内側の属性だけ(mod m { #![allow(dead_code)])なら、読めない形(閉じない括弧)だけを出し、読めない形(項目でない字句 )を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern "C" {' || exit 1
run_case deny "$r1:1: 読めない形(閉じない括弧)" \
  'R190 閉じない extern のブロック(unsafe extern "C" {)は、読めない形(閉じない括弧)だけを出し、読めない形(項目でない字句 {)を出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern "C" { pub fn f() }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: std::fs::File" \
  'R191 extern のブロックの閉じ括弧で終わる fn(unsafe extern "C" { pub fn f() })は、閉じ括弧より後ろで ; を探さずに 読めない形(終わらない項目)を出し、ブロックの外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern "C" { impl X {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:2: std::fs::File" \
  'R192 extern のブロックの中の impl(unsafe extern "C" { impl X {} })は項目の並びの中の impl と読み、読めない形(項目の並びの外の impl)を出さずに self の型 X を出し、ブロックの外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub extern "C" fn a() {}\n{ pub fn f() -> std::fs::File; }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 {)" \
  'R193 extern "C" の fn の項目(pub extern "C" fn a() {})の後ろの行の { pub fn f() -> std::fs::File; } は extern のブロックと読まず、読めない形(項目でない字句 {)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'/// d' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R194 doc コメントだけ(/// d)のファイルは、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n/// d\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R195 項目の後ろの doc コメント(fn f() {}<改行>/// d)で終わるファイルは、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'/** d */' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R196 ブロックの doc コメントだけ(/** d */)のファイルは、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '/// d\n#![allow(dead_code)]\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R197 doc コメントの後ろの内側の属性(/// d<改行>#![allow(dead_code)])で終わるファイルは、並びの先頭から並ぶ内側の属性とは読まずに、最後の字句の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#![allow(dead_code)]\n/// d\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R198 内側の属性の後ろの doc コメント(#![allow(dead_code)]<改行>/// d)で終わるファイルは、内側の属性だけとは読まずに、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#![allow(dead_code)]\n/// d\n#![allow(unused)]\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R199 内側の属性の間の doc コメント(#![allow(dead_code)]<改行>/// d<改行>#![allow(unused)])を持つファイルは、内側の属性だけとは読まずに、最後の字句の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n/// d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R200 doc コメントで終わる inline の mod の本体(mod m {<改行>/// d<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\n/// d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R201 項目の後ろの doc コメントで終わる inline の mod の本体(mod m {<改行>fn f() {}<改行>/// d<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { #[a]\n/// d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R202 外側の属性の後ろの doc コメントで終わる inline の mod の本体(mod m { #[a]<改行>/// d<改行>})は、属性の行ではなく doc コメントの行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { /// d\n#![allow(dead_code)] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R203 doc コメントの後ろの内側の属性で終わる inline の mod の本体(mod m { /// d<改行>#![allow(dead_code)] })は、内側の属性の並びとは読まずに、最後の字句の行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl X {\n/// d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R204 doc コメントで終わる impl の本体(impl X {<改行>/// d<改行>})は、self の型 X と、doc コメントの行の 読めない形(項目でない字句 )を出し、impl の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait T {\n/// d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R205 doc コメントで終わる trait の本体(trait T {<改行>/// d<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出し、trait の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern "C" { /// d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R206 doc コメントで終わる extern のブロック(unsafe extern "C" { /// d<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出し、ブロックの外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern "C" { /// d\n#![allow(dead_code)] }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R207 doc コメントの後ろの内側の属性で終わる extern のブロック(unsafe extern "C" { /// d<改行>#![allow(dead_code)] })は、内側の属性の並びとは読まずに、最後の字句の行に 読めない形(項目でない字句 )を出し、ブロックの外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { /**x*/ }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R208 空白を挟まないブロックの doc コメント(/**x*/)で終わる inline の mod の本体(mod m { /**x*/ })は、doc コメントの行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { /**\nd */ }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R209 行末の /** から行をまたぐブロックの doc コメントで終わる inline の mod の本体(mod m { /**<改行>d */ })は、doc コメントの始まりの行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n///\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R210 行末の /// だけの doc コメントで終わる inline の mod の本体(mod m {<改行>///<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n    /// d\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(閉じない括弧)"$'\n'"$r1:2: 読めない形(項目でない字句 )" \
  'R211 doc コメントで終わる閉じない inline の mod(mod m {<改行>    /// d)は、読めない形(閉じない括弧)と、doc コメントの行の 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { pub struct\n/// d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:4: std::fs::File" \
  'R212 本体の無い struct の後ろの doc コメントで終わる inline の mod の本体(mod m { pub struct<改行>/// d<改行>})は、読めない形(終わらない項目)だけを出して 読めない形(項目でない字句 )を重ねず、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() {}\n/** d\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(閉じない文字列かコメント)"$'\n'"$r1:2: 読めない形(項目でない字句 )" \
  'R213 項目の後ろの閉じないブロックの doc コメント(pub fn f() {}<改行>/** d)で終わるファイルは、読めない形(閉じない文字列かコメント)と、doc コメントの行の 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { pub struct\n}\n/// e\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:4: std::fs::File" \
  'R214 本体の無い struct で終わる inline の mod の本体(mod m { pub struct<改行>})の後ろの項目の前の doc コメント(/// e)は、mod の並びの終わりと読まず、読めない形(終わらない項目)だけを出し、doc コメントの後ろの項目の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n/// d\n}\npub fn g()\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R215 doc コメントで終わる inline の mod の本体(mod m {<改行>/// d<改行>})の次の行に終わらない fn(pub fn g())が続くと、doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の 読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n/// a\n/// b\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R216 doc コメントが 2 行続いて終わる inline の mod の本体(mod m {<改行>/// a<改行>/// b<改行>})は、最初の doc コメントの行ではなく最後の doc コメントの行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"unsafe extern 'C' { fn f(); }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  "R217 ABI の位置が文字の extern(unsafe extern 'C' { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)・(項目でない字句 {)を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"unsafe extern b'C' { fn f(); }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  "R218 ABI の位置がバイト文字の extern(unsafe extern b'C' { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)・(項目でない字句 {)を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern C { fn f(); }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 C)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  'R219 ABI の位置が識別子の extern(unsafe extern C { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 C)・(項目でない字句 extern)・(項目でない字句 {)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern STR { fn f(); }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 STR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  'R220 ABI の位置が文字列の綴りと同じ識別子の extern(unsafe extern STR { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 STR)・(項目でない字句 extern)・(項目でない字句 {)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"unsafe extern 'STR { fn f(); }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 STR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  "R221 ABI の位置が文字列の綴りと同じライフタイムの extern(unsafe extern 'STR { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 STR)・(項目でない字句 extern)・(項目でない字句 {)を出す" \
  run_with_root "$tree"

place_tree || exit 1
printf '#[allow(unused)]\n#![allow(dead_code)]\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R222 外側の属性の後ろの、後ろに項目が続く内側の属性(#[allow(unused)]<改行>#![allow(dead_code)]<改行>fn f() {})は、並びの先頭から並ぶ内側の属性とは読まずに、内側の属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '/// d\n#![allow(dead_code)]\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R223 doc コメントの後ろの、後ろに項目が続く内側の属性(/// d<改行>#![allow(dead_code)]<改行>fn f() {})は、並びの先頭から並ぶ内側の属性とは読まずに、内側の属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n#![allow(dead_code)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R224 項目の後ろの、後ろに項目が続く内側の属性(fn f() {}<改行>#![allow(dead_code)])は、内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//! d\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R225 項目の後ろの、後ろに項目が続く内側の doc コメント(fn f() {}<改行>//! d)は、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//! d\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R226 項目の後ろの内側の doc コメント(fn f() {}<改行>//! d)で終わるファイルは、内側の doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\n#![allow(dead_code)]\nfn h() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R227 inline の mod の本体の項目の後ろの、後ろに項目が続く内側の属性(mod m {<改行>fn f() {}<改行>#![allow(dead_code)]<改行>fn h() {}<改行>})は、内側の属性の行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl X {\n#[allow(unused)]\n#![allow(dead_code)]\nfn f() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R228 impl の本体の外側の属性の後ろの、後ろに項目が続く内側の属性(impl X {<改行>#[allow(unused)]<改行>#![allow(dead_code)]<改行>fn f() {}<改行>})は、self の型 X と、内側の属性の行の 読めない形(項目でない字句 )を出し、impl の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait T {\n/// d\n#![allow(dead_code)]\nfn f();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R229 trait の本体の doc コメントの後ろの、後ろに項目が続く内側の属性(trait T {<改行>/// d<改行>#![allow(dead_code)]<改行>fn f();<改行>})は、内側の属性の行に 読めない形(項目でない字句 )を出し、trait の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern "C" {\nfn f();\n//! d\nfn h();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R230 extern のブロックの項目の後ろの、後ろに項目が続く内側の doc コメント(unsafe extern "C" {<改行>fn f();<改行>//! d<改行>fn h();<改行>})は、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、ブロックの外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\n//! d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R231 項目の後ろの内側の doc コメントで終わる inline の mod の本体(mod m {<改行>fn f() {}<改行>//! d<改行>})は、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '/// a\n//! d\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R232 doc コメントの後ろの、後ろに項目が続く内側の doc コメント(/// a<改行>//! d)は、並びの先頭から並ぶ内側の doc コメントとは読まずに、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '/** a */ /*! b */ pub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 )" \
  'R233 同じ行のブロックの doc コメントの後ろの、後ろに項目が続く内側のブロックの doc コメント(/** a */ /*! b */)は、並びの先頭から並ぶ内側の doc コメントとは読まずに 読めない形(項目でない字句 )を出し、同じ行の後ろの -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[allow(unused)]\n//! d\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R234 外側の属性の後ろの、後ろに項目が続く内側の doc コメント(#[allow(unused)]<改行>//! d)は、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n/*! d */\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R235 項目の後ろの、後ろに項目が続く内側のブロックの doc コメント(fn f() {}<改行>/*! d */)は、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n/*!*/\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R236 項目の後ろの、後ろに項目が続く中身の無い内側のブロックの doc コメント(fn f() {}<改行>/*!*/)は、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//!! d\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R237 項目の後ろの、後ろに項目が続く ! を 2 つ並べた内側の doc コメント(fn f() {}<改行>//!! d)は、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '/// a\n//! b\n#[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R238 doc コメントの後ろの、後ろに外側の属性と項目が続く内側の doc コメント(/// a<改行>//! b<改行>#[allow(unused)])は、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、項目の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n#![allow(\ndead_code)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R239 項目の後ろの、行をまたぐ、後ろに項目が続く内側の属性(fn f() {}<改行>#![allow(<改行>dead_code)])は、属性の終わりの行ではなく # の行に 読めない形(項目でない字句 )を出し、項目の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n#![allow(dead_code)]\npub struct S\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R240 項目の後ろの内側の属性(fn f() {}<改行>#![allow(dead_code)])の次の行に本体の無い struct(pub struct S)が続くと、内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の 読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\n//! d\n}\npub fn g()\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R241 項目の後ろの内側の doc コメントで終わる inline の mod の本体(mod m {<改行>fn f() {}<改行>//! d<改行>})の次の行に終わらない fn(pub fn g())が続くと、内側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の 読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n#![allow(dead_code)]\n#![allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R242 項目の後ろに 2 つ続く、後ろに項目が続く内側の属性(fn f() {}<改行>#![allow(dead_code)]<改行>#![allow(unused)])は、最初の内側の属性の行にだけ 読めない形(項目でない字句 )を出し、項目の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//! d\n#![allow(dead_code)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R243 項目の後ろの内側の doc コメントと内側の属性の後ろに項目が続く形(fn f() {}<改行>//! d<改行>#![allow(dead_code)])は、内側の属性の行ではなく、先に来た内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出し、項目の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//! a\n//! b\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R244 項目の後ろに 2 行続く、後ろに項目が続く内側の doc コメント(fn f() {}<改行>//! a<改行>//! b)は、最初の内側の doc コメントの行ではなく最後の内側の doc コメントの行に 読めない形(項目でない字句 )を出し、項目の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '/// a\n//! b\nmod m { fn f() {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'use a;\n/// x\n//! y\nfn h() {}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r2:3: 読めない形(項目でない字句 )" \
  'R245 2 つのファイルの doc コメントの後ろの、後ろに項目が続く内側の doc コメント(r1 の /// a<改行>//! b<改行>mod m { fn f() {} } と r2 の use a;<改行>/// x<改行>//! y<改行>fn h() {})は、どちらのファイルでも内側の doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n/// a\n//! d\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R246 項目の後ろの doc コメントと内側の doc コメント(fn f() {}<改行>/// a<改行>//! d)で終わるファイルは、後ろに項目が続くときと同じく、doc コメントには出さず、場違いな内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//! d\n/// a\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R247 項目の後ろの内側の doc コメントと doc コメント(fn f() {}<改行>//! d<改行>/// a)で終わるファイルは、場違いな内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\n/// a\n//! d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R248 項目の後ろの doc コメントと内側の doc コメントで終わる inline の mod の本体(mod m {<改行>fn f() {}<改行>/// a<改行>//! d<改行>})は、場違いな内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '/// a\n//! b\nfn f() {}\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf '//! c\nfn g() {}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R249 前のファイルの doc コメントの後ろの内側の doc コメントの印を次のファイルへ持ち越さず、r1 の /// a<改行>//! b<改行>fn f() {} の内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出し、r2 の並びの先頭の内側の doc コメント(//! c<改行>fn g() {})には出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf '//! a\n/// b\n//! c\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R250 並びの先頭の内側の doc コメントの後ろに doc コメントと内側の doc コメントが続く形(//! a<改行>/// b<改行>//! c)は、後ろの内側の doc コメントの行に 読めない形(項目でない字句 )を出し、項目の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n/*! d\n e */\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R251 項目の後ろの、行をまたぐ内側のブロックの doc コメント(fn f() {}<改行>/*! d<改行> e */)は、閉じた行ではなく /*! の行に 読めない形(項目でない字句 )を出し、項目の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R252 可視性の後ろの doc コメント(pub /// d<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub //! d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R253 可視性の後ろの内側の doc コメント(pub //! d<改行>fn f() {})は、内側の doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /** d */ fn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R254 可視性の後ろのブロックの doc コメント(pub /** d */ fn f() {})は、読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /*! d */ fn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R255 可視性の後ろの内側のブロックの doc コメント(pub /*! d */ fn f() {})は、読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub\n/// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R256 可視性の次の行の doc コメント(pub<改行>/// d<改行>fn f() {})は、可視性の行ではなく doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(crate) /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R257 括弧の付いた可視性の後ろの doc コメント(pub(crate) /// d<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(in crate) /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R258 パスを持つ可視性の後ろの doc コメント(pub(in crate) /// d<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// d\n(crate) fn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R259 pub と可視性の括弧のあいだの doc コメント(pub /// d<改行>(crate) fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(in /// d\ncrate) fn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R260 可視性の括弧の中の doc コメント(pub(in /// d<改行>crate) fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R261 修飾子 unsafe の後ろの doc コメント(unsafe /// d<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'async /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R262 修飾子 async の後ろの doc コメント(async /// d<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R263 修飾子 const の後ろの doc コメント(const /// d<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'extern "C" /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R264 ABI の付いた extern の後ろの doc コメント(extern "C" /// d<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'extern /// d\n"C" fn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R265 extern と ABI のあいだの doc コメント(extern /// d<改行>"C" fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const unsafe /// d\nextern "C" fn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R266 修飾子の並びの途中の doc コメント(const unsafe /// d<改行>extern "C" fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern "C" {\nsafe /// d\nfn f();\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R267 extern のブロックの項目の修飾子 safe の後ろの doc コメント(unsafe extern "C" {<改行>safe /// d<改行>fn f();<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl X {\ndefault /// d\nfn f() {}\n}\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:2: 読めない形(項目でない字句 )" \
  'R268 impl の本体の項目の修飾子 default の後ろの doc コメント(impl X {<改行>default /// d<改行>fn f() {}<改行>})は、self の型 X と、doc コメントの行の 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S;\nunsafe /// d\nimpl Send for S {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: S" \
  'R269 unsafe と impl のあいだの doc コメント(pub struct S;<改行>unsafe /// d<改行>impl Send for S {})は、doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の self の型 S も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe /// d\nextern "C" {\nfn f();\n}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R270 unsafe と extern のブロックのあいだの doc コメント(unsafe /// d<改行>extern "C" {<改行>fn f();<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// a\nunsafe /// b\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R271 可視性の後ろと修飾子の後ろの 2 つの doc コメント(pub /// a<改行>unsafe /// b<改行>fn f() {})は、先に来た可視性の後ろの doc コメントの行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub //! a\n/// b\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R272 可視性の後ろの内側の doc コメントと doc コメント(pub //! a<改行>/// b<改行>fn f() {})は、最初の場違いなまとまり(内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// a\n//! b\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R273 可視性の後ろの doc コメントと内側の doc コメント(pub /// a<改行>//! b<改行>fn f() {})は、最初の場違いなまとまり(doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// d\nfn f() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R274 可視性の後ろの doc コメント(pub /// d<改行>fn f() -> std::fs::File { loop {} })は、doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[allow(unused)]\npub /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R275 外側の属性の後ろの、可視性の後ろの doc コメント(#[allow(unused)]<改行>pub /// d<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// d\nstruct S\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R276 可視性の後ろの doc コメントの次の行の本体の無い struct で終わるファイル(pub /// d<改行>struct S)は、doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の 読めない形(終わらない項目)を重ねない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// d\n#[allow(unused)]\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: 読めない形(項目でない字句 #)"$'\n'"$r1:2: 読めない形(項目でない字句 [)" \
  'R277 可視性の後ろの doc コメントの後ろに外側の属性が続く形(pub /// d<改行>#[allow(unused)]<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の # と [ も 読めない形(項目でない字句 …)で出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\npub /// d\nfn f() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R278 inline の mod の本体の項目の可視性の後ろの doc コメント(mod m {<改行>pub /// d<改行>fn f() {}<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl X {\npub /// d\nfn f() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: X"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R279 impl の本体の項目の可視性の後ろの doc コメント(impl X {<改行>pub /// d<改行>fn f() {}<改行>})は、self の型 X と、doc コメントの行の 読めない形(項目でない字句 )を出し、impl の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait T {\npub /// d\nfn f() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R280 trait の本体の項目の可視性の後ろの doc コメント(trait T {<改行>pub /// d<改行>fn f() {}<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出し、trait の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern "C" {\npub /// d\nfn f();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R281 extern のブロックの項目の可視性の後ろの doc コメント(unsafe extern "C" {<改行>pub /// d<改行>fn f();<改行>})は、doc コメントの行に 読めない形(項目でない字句 )を出し、ブロックの外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '//! a\npub //! d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R282 並びの先頭の内側の doc コメントの後ろの、可視性の後ろの内側の doc コメント(//! a<改行>pub //! d<改行>fn f() {})は、並びの先頭の内側の doc コメントには出さず、可視性の後ろの内側の doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn a() {}\n//! x\npub //! d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R283 項目の後ろの内側の doc コメントの後ろの、可視性の後ろの内側の doc コメント(fn a() {}<改行>//! x<改行>pub //! d<改行>fn f() {})は、先に来た項目の後ろの内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn g() {}\npub\n/// d\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R284 項目の後ろの可視性の次の行の doc コメントで終わるファイル(fn g() {}<改行>pub<改行>/// d)は、doc コメントの行に 読めない形(項目でない字句 )を 1 回だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '/// a\npub /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R285 項目の doc コメントの後ろの、可視性の後ろの doc コメント(/// a<改行>pub /// d<改行>fn f() {})は、項目の doc コメントには出さず、可視性の後ろの doc コメントの行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// a\nfn f() {}\npub /// b\nfn g() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:3: 読めない形(項目でない字句 )" \
  'R286 同じファイルの 2 つの項目それぞれの可視性の後ろの doc コメント(pub /// a<改行>fn f() {}<改行>pub /// b<改行>fn g() {})は、1 つ目の項目の doc コメントの行と 2 つ目の項目の doc コメントの行のそれぞれに 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(/// d\ncrate) fn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R287 可視性の括弧の開きの直後の doc コメント(pub(/// d<改行>crate) fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(crate /// d\n) fn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R288 可視性の括弧の閉じの直前の doc コメント(pub(crate /// d<改行>) fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe //! d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R289 修飾子の後ろの内側の doc コメント(unsafe //! d<改行>fn f() {})は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn a() {}\n#![allow(unused)]\npub /// d\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R290 項目の後ろの内側の属性の後ろの、可視性の後ろの doc コメント(fn a() {}<改行>#![allow(unused)]<改行>pub /// d<改行>fn f() {})は、先に来た内側の属性の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '//! b\n/// a\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R291 内側の doc コメントの次の行の外側の doc コメントだけのファイル(//! b<改行>/// a)は、内側の doc コメントには出さず、外側の doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern b"C" { fn f(); }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  'R292 ABI の位置がバイト文字列の extern(unsafe extern b"C" { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 BSTR)・(項目でない字句 extern)・(項目でない字句 {)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern c"C" { fn f(); }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  'R293 ABI の位置が C 文字列の extern(unsafe extern c"C" { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 CSTR)・(項目でない字句 extern)・(項目でない字句 {)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern br"C" { fn f(); }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  'R294 ABI の位置が raw のバイト文字列の extern(unsafe extern br"C" { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 BSTR)・(項目でない字句 extern)・(項目でない字句 {)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern cr"C" { fn f(); }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  'R295 ABI の位置が raw の C 文字列の extern(unsafe extern cr"C" { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 CSTR)・(項目でない字句 extern)・(項目でない字句 {)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern br#"C"# { fn f(); }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  'R296 ABI の位置が # を挟む raw のバイト文字列の extern(unsafe extern br#"C"# { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 BSTR)・(項目でない字句 extern)・(項目でない字句 {)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern cr#"C"# { fn f(); }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  'R297 ABI の位置が # を挟む raw の C 文字列の extern(unsafe extern cr#"C"# { fn f(); })は extern のブロックとも extern の修飾子とも読まず、読めない形(項目でない字句 CSTR)・(項目でない字句 extern)・(項目でない字句 {)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'b"x";\nc"x";\nbr"x";\ncr#"x"#;\nbr##"x"#"##;\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)" \
  'R298 項目の位置のバイト文字列・C 文字列(b"x";<改行>c"x";<改行>br"x";<改行>cr#"x"#;<改行>br##"x"#"##;)は、バイト文字列の行に 読めない形(項目でない字句 BSTR)を、C 文字列の行に 読めない形(項目でない字句 CSTR)を出し、それぞれの行の後ろの ; にも 読めない形(項目でない字句 ;)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"extern 'C' fn f() {}" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  "R300 ABI の位置が文字の extern の fn(extern 'C' fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"extern b'C' fn f() {}" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  "R301 ABI の位置がバイト文字の extern の fn(extern b'C' fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern b"C" fn f() {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  'R302 ABI の位置がバイト文字列の extern の fn(extern b"C" fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 BSTR)・(項目でない字句 extern)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern c"C" fn f() {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  'R303 ABI の位置が C 文字列の extern の fn(extern c"C" fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 CSTR)・(項目でない字句 extern)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern br"C" fn f() {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  'R304 ABI の位置が raw のバイト文字列の extern の fn(extern br"C" fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 BSTR)・(項目でない字句 extern)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern cr"C" fn f() {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  'R305 ABI の位置が raw の C 文字列の extern の fn(extern cr"C" fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 CSTR)・(項目でない字句 extern)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern br#"C"# fn f() {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  'R306 ABI の位置が # を挟む raw のバイト文字列の extern の fn(extern br#"C"# fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 BSTR)・(項目でない字句 extern)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern cr#"C"# fn f() {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  'R307 ABI の位置が # を挟む raw の C 文字列の extern の fn(extern cr#"C"# fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 CSTR)・(項目でない字句 extern)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"pub extern 'C' fn f() -> std::fs::File { loop {} }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  "R308 可視性の付いた、ABI の位置が文字の extern の fn(pub extern 'C' fn f() -> std::fs::File { loop {} })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)の 2 行だけを出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'unsafe extern STR fn f() {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 STR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  'R309 ABI の位置が文字列の綴りと同じ識別子の extern の fn(unsafe extern STR fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 STR)・(項目でない字句 extern)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"unsafe extern 'STR fn f() {}" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 STR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  "R310 ABI の位置が文字列の綴りと同じライフタイムの extern の fn(unsafe extern 'STR fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 STR)・(項目でない字句 extern)を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub extern C fn f() -> std::fs::File { loop {} }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 C)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  'R311 可視性の付いた、ABI の位置が識別子の extern の fn(pub extern C fn f() -> std::fs::File { loop {} })は extern の修飾子と読まず、読めない形(項目でない字句 C)・(項目でない字句 extern)の 2 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"const extern 'C' fn f() {}" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  "R312 const の付いた、ABI の位置が文字の extern の fn(const extern 'C' fn f() {})は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"pub mod m { pub(crate) extern 'C' fn f() -> std::fs::File { loop {} } }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)" \
  "R313 inline の mod の本体の、範囲を限った可視性の付いた、ABI の位置が文字の extern の fn(pub mod m { pub(crate) extern 'C' fn f() -> std::fs::File { loop {} } })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)の 2 行だけを出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub extern unsafe fn f() -> std::fs::File {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 extern)" \
  'R314 可視性の付いた、後ろが unsafe の extern(pub extern unsafe fn f() -> std::fs::File {})は extern の修飾子と読まず、unsafe を次の項目の修飾子として飛ばし、extern の前の可視性を次の項目に付けないので、読めない形(項目でない字句 extern)の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern pub fn f() -> std::fs::File {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File" \
  'R315 後ろに可視性の続く extern(extern pub fn f() -> std::fs::File {})は、読めない形(項目でない字句 extern)を出し、次の項目を pub な fn と読んで戻り値の std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'extern pub async fn f() {}\nasync extern pub fn g() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: impl Future"$'\n'"$r1:2: 読めない形(項目でない字句 extern)" \
  'R316 extern の後ろの async は次の項目に付け、前の async は付けない(extern pub async fn f() {}<改行>async extern pub fn g() {})ので、どちらの行にも 読めない形(項目でない字句 extern)を出し、impl Future は 1 行目にだけ出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'#[cfg(test)] extern unsafe mod tests {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: cfg(test) の無い、テストのパスに当たる mod" \
  'R317 extern の前の属性(#[cfg(test)] extern unsafe mod tests {})は次の項目に付けず、読めない形(項目でない字句 extern)と cfg(test) の無い、テストのパスに当たる mod を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern!();' || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)" \
  'R318 直後に ! の続く extern(extern!();)は項目の位置のマクロと読み、読めない形(項目の位置のマクロ)の 1 行だけを出し、読めない形(項目でない字句 extern)を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern::m!();' || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)" \
  'R319 extern を最初の段にしたパスの直後に ! の続く形(extern::m!();)は項目の位置のマクロと読み、読めない形(項目の位置のマクロ)の 1 行だけを出し、読めない形(項目でない字句 extern)を出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'extern' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 extern)" \
  'R320 extern で終わるファイル(extern だけ)は、読めない形(項目でない字句 extern)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'mod m { extern }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 extern)" \
  'R321 extern で終わる inline の mod の本体(mod m { extern })は、読めない形(項目でない字句 extern)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub extern async fn a() -> std::fs::File {}
pub extern safe fn b() -> std::fs::File {}
pub extern const fn c() -> std::fs::File {}
pub extern default fn d() -> std::fs::File {}
RS
run_case deny "$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)" \
  'R322 可視性の付いた、後ろが async・safe・const・default の extern(pub extern async fn a() -> std::fs::File {}<改行>pub extern safe fn b() -> std::fs::File {}<改行>pub extern const fn c() -> std::fs::File {}<改行>pub extern default fn d() -> std::fs::File {})は extern の修飾子と読まず、extern の前の可視性を次の項目に付けないので、それぞれの行の 読めない形(項目でない字句 extern)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub extern struct S(pub std::fs::File);
pub extern static X: std::fs::File;
pub extern mod m { }
pub extern extern fn f() -> std::fs::File {}
pub extern impl S {}
pub extern enum E { A(std::fs::File) }
pub extern type T = std::fs::File;
pub extern use std::fs::File;
pub extern trait Tr { fn f() -> std::fs::File; }
RS
run_case deny "$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: S"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:8: 読めない形(項目でない字句 extern)"$'\n'"$r1:9: 読めない形(項目でない字句 extern)" \
  'R323 可視性の付いた、後ろが項目のキーワード(struct・static・mod・extern・impl・enum・type・use・trait)の extern(pub extern struct S(pub std::fs::File);<改行>pub extern static X: std::fs::File;<改行>pub extern mod m { }<改行>pub extern extern fn f() -> std::fs::File {}<改行>pub extern impl S {}<改行>pub extern enum E { A(std::fs::File) }<改行>pub extern type T = std::fs::File;<改行>pub extern use std::fs::File;<改行>pub extern trait Tr { fn f() -> std::fs::File; })は extern の修飾子と読まず、extern の前の可視性を次の項目に付けないので、それぞれの行の 読めない形(項目でない字句 extern)と、impl の self の型の S と、type の右辺の std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"impl CodebaseError { extern 'C' fn f() -> std::fs::File { loop {} } }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File" \
  "R324 impl の本体の、ABI の位置が文字の extern の fn(impl CodebaseError { extern 'C' fn f() -> std::fs::File { loop {} } })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、次の項目の fn を impl の本体の項目として照らして戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"pub trait Tr { extern 'C' fn f() -> std::fs::File; }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File" \
  "R325 pub な trait の中の、ABI の位置が文字の extern の fn(pub trait Tr { extern 'C' fn f() -> std::fs::File; })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、次の項目の fn を pub な trait の中の項目として照らして戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"pub unsafe extern \"C\" { extern 'C' fn f() -> std::fs::File; }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File" \
  "R326 pub な extern のブロックの中の、ABI の位置が文字の extern の fn(pub unsafe extern \"C\" { extern 'C' fn f() -> std::fs::File; })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、次の項目の fn を pub な extern のブロックの中の項目として照らして戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"unsafe extern \"C\" { extern 'C' fn f() -> std::fs::File; type T = std::fs::ReadDir; }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::ReadDir" \
  "R327 pub でない extern のブロックの中の、ABI の位置が文字の extern の fn(unsafe extern \"C\" { extern 'C' fn f() -> std::fs::File; type T = std::fs::ReadDir; })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、次の項目の fn は照らさず、同じ並びの fn の後ろの type の右辺の std::fs::ReadDir は出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"impl CodebaseError { mod m { extern 'C' fn f() -> std::fs::File { loop {} } type T = std::fs::ReadDir; } }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::ReadDir" \
  "R328 impl の中に置いた inline の mod の本体の、ABI の位置が文字の extern の fn(impl CodebaseError { mod m { extern 'C' fn f() -> std::fs::File { loop {} } type T = std::fs::ReadDir; } })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、次の項目の fn は照らさず、同じ並びの fn の後ろの type の右辺の std::fs::ReadDir は出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"trait Tr { extern 'C' fn f() -> std::fs::File; type T = std::fs::ReadDir; }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::ReadDir" \
  "R329 pub でない trait の中の、ABI の位置が文字の extern の fn(trait Tr { extern 'C' fn f() -> std::fs::File; type T = std::fs::ReadDir; })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、次の項目の fn は照らさず、同じ並びの fn の後ろの type の右辺の std::fs::ReadDir は出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"extern 'C' pub fn f() -> std::fs::File { loop {} }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File" \
  "R330 ファイルの直下の、ABI の位置が文字で後ろに可視性の続く extern(extern 'C' pub fn f() -> std::fs::File { loop {} })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、extern の後ろの可視性を次の項目に付けて、次の項目を pub な fn と読んで戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"mod m { trait Tr { extern 'C' fn f() -> std::fs::File; type T = std::fs::ReadDir; } }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::ReadDir" \
  "R331 inline の mod の本体の pub でない trait の中の、ABI の位置が文字の extern の fn(mod m { trait Tr { extern 'C' fn f() -> std::fs::File; type T = std::fs::ReadDir; } })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、次の項目の fn は照らさず、同じ並びの fn の後ろの type の右辺の std::fs::ReadDir は出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"mod m { unsafe extern \"C\" { extern 'C' fn f() -> std::fs::File; type T = std::fs::ReadDir; } }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::ReadDir" \
  "R332 inline の mod の本体の pub でない extern のブロックの中の、ABI の位置が文字の extern の fn(mod m { unsafe extern \"C\" { extern 'C' fn f() -> std::fs::File; type T = std::fs::ReadDir; } })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、次の項目の fn は照らさず、同じ並びの fn の後ろの type の右辺の std::fs::ReadDir は出す" \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe\n::x! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R333 後ろに :: の続く unsafe(unsafe<改行>::x! {})は修飾子と読まずパスの最初の段とし、unsafe の行に 読めない形(項目の位置のマクロ)を 1 行だけ出し、::x の行には出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'async\n::m!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R334 後ろに :: の続く async(async<改行>::m!();)は修飾子として飛ばして ::m をパスと読み、async の行には出さず ::m の行に 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'm::fn!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R335 最後の段がキーワードのパスの直後に ! の続く形(m::fn!();)は項目の位置のマクロと読み、読めない形(項目の位置のマクロ)の 1 行だけを出し、m を 読めない形(項目でない字句 m)で出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'union!();\nunion::m!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R336 後ろが ! か :: の union(union!();<改行>union::m!();)は union の項目と読まず項目の位置のマクロと読み、それぞれの行に 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'crate!();\nself!();\nsuper!();\nSelf!();\nlet!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: 読めない形(項目の位置のマクロ)"$'\n'"$r1:4: 読めない形(項目の位置のマクロ)"$'\n'"$r1:5: 読めない形(項目の位置のマクロ)"$'\n'"$r1:6: std::fs::File" \
  'R337 1 段のキーワードのパスの直後に ! の続く形(crate!();<改行>self!();<改行>super!();<改行>Self!();<改行>let!();)も項目の位置のマクロと読み、それぞれの行に 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '(\npub fn x() -> std::fs::File {}\n)\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:4: std::fs::File" \
  'R338 項目でない字句の ((<改行>pub fn x() -> std::fs::File {}<改行>))は対の ) までの中を項目として読まず、読めない形(項目でない字句 ()の 1 行と、) の次の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '::fn!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File" \
  'R339 最初の字句が :: で次が項目のキーワードの形(::fn!();)は、その項目と読まず項目の位置のマクロと読み、読めない形(項目の位置のマクロ)の 1 行だけを出し、読めない形(項目でない字句 ::)を出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'extern\n::m!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R340 後ろに :: の続く extern(extern<改行>::m!();)は修飾子と読まず extern を最初の段にしたパスとし、extern の行に 読めない形(項目の位置のマクロ)を 1 行だけ出し、::m の行には出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub\n::m!();\npub(crate)\n::m!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:4: 読めない形(項目の位置のマクロ)"$'\n'"$r1:5: std::fs::File" \
  'R341 後ろに :: の続く pub・pub(crate)(pub<改行>::m!();<改行>pub(crate)<改行>::m!();)は可視性として飛ばして ::m をパスと読み、pub・pub(crate) の行には出さず、それぞれの ::m の行に 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe!();\nsafe!();\ndefault!();\nasync!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 !)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: 読めない形(項目の位置のマクロ)"$'\n'"$r1:4: 読めない形(項目でない字句 !)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: std::fs::File" \
  'R342 後ろに ! の続く unsafe・safe・default・async(unsafe!();<改行>safe!();<改行>default!();<改行>async!();)のうち、unsafe・async は修飾子として飛ばし、項目の位置のマクロと読まず、その行に 読めない形(項目でない字句 !)・(項目でない字句 ()・(項目でない字句 ;)を出し、safe・default はマクロの名前と読み、その行に 読めない形(項目の位置のマクロ)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'async pub fn f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 pub)"$'\n'"$r1:2: std::fs::File" \
  'R343 修飾子の後ろの可視性(async pub fn f() {})は、属性・可視性・修飾子をこの順にだけ飛ばすので飛ばさず、読めない形(項目でない字句 pub)を出し、次の行の -> std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn a() -> std::fs::File {}\n(\npub fn x() -> std::fs::File {}\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:2: 読めない形(閉じない括弧)"$'\n'"$r1:2: 読めない形(項目でない字句 ()" \
  'R344 閉じない項目でない字句の ((pub fn a() -> std::fs::File {}<改行>(<改行>pub fn x() -> std::fs::File {})は字句の列の終わりまでの中を項目として読まず、( の前の行の -> std::fs::File と、( の行の 読めない形(閉じない括弧)・(項目でない字句 ()を出し、( の後ろの行の -> std::fs::File は出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn a() -> std::fs::File {}\n{\npub fn x() -> std::fs::File {}\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:2: 読めない形(閉じない括弧)"$'\n'"$r1:2: 読めない形(項目でない字句 {)" \
  'R345 閉じない項目でない字句の {(pub fn a() -> std::fs::File {}<改行>{<改行>pub fn x() -> std::fs::File {})は字句の列の終わりまでの中を項目として読まず、{ の前の行の -> std::fs::File と、{ の行の 読めない形(閉じない括弧)・(項目でない字句 {)を出し、{ の後ろの行の -> std::fs::File は出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf '[ impl X {} ]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 [)"$'\n'"$r1:2: std::fs::File" \
  'R346 項目でない字句の [ の中の impl([ impl X {} ])は、波括弧に囲まれていないので 読めない形(項目の並びの外の impl)を出さず、読めない形(項目でない字句 [)の 1 行と、次の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn a() -> std::fs::File {}\n[\npub fn x() -> std::fs::File {}\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:2: 読めない形(閉じない括弧)"$'\n'"$r1:2: 読めない形(項目でない字句 [)" \
  'R347 閉じない項目でない字句の [(pub fn a() -> std::fs::File {}<改行>[<改行>pub fn x() -> std::fs::File {})は字句の列の終わりまでの中を項目として読まず、[ の前の行の -> std::fs::File と、[ の行の 読めない形(閉じない括弧)・(項目でない字句 [)を出し、[ の後ろの行の -> std::fs::File は出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'a::b::c\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'x!();\npub fn g() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 b)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 c)"$'\n'"$r2:1: 読めない形(項目の位置のマクロ)"$'\n'"$r2:2: std::fs::File" \
  'R348 前のファイルで読んだ、直後に ! の続かないパスの位置を次のファイルへ持ち越さず、r1 のパス(a::b::c)は字句ごとに 読めない形(項目でない字句 a)・(項目でない字句 ::)・(項目でない字句 b)・(項目でない字句 c)を出し、r2 の同じ位置から始まる、パスの直後に ! の続く形(x!();<改行>pub fn g() -> std::fs::File { loop {} })は項目の位置のマクロと読んで 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nunsafe\n::x! {}\nasync\n::m!();\nfn!();\nm::fn!();\nunion!();\ncrate!();\n(\npub fn x() -> std::fs::File {}\n)\n::fn!();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:5: 読めない形(項目の位置のマクロ)"$'\n'"$r1:6: 読めない形(項目でない字句 fn)"$'\n'"$r1:6: 読めない形(項目でない字句 !)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目の位置のマクロ)"$'\n'"$r1:8: 読めない形(項目の位置のマクロ)"$'\n'"$r1:9: 読めない形(項目の位置のマクロ)"$'\n'"$r1:10: 読めない形(項目でない字句 ()"$'\n'"$r1:13: 読めない形(項目の位置のマクロ)"$'\n'"$r1:15: std::fs::File" \
  'R349 inline の mod の本体の項目の並びでも、ファイルの項目の並びと同じに修飾子・パス・項目のキーワード・項目でない字句を読み(mod m {<改行>unsafe<改行>::x! {}<改行>async<改行>::m!();<改行>fn!();<改行>m::fn!();<改行>union!();<改行>crate!();<改行>(<改行>pub fn x() -> std::fs::File {}<改行>)<改行>::fn!();<改行>})、unsafe の行・::m の行・m::fn の行・union の行・crate の行・::fn の行に 読めない形(項目の位置のマクロ)を、( の行に 読めない形(項目でない字句 ()を 1 行ずつ出し、fn!(); の行に 読めない形(項目でない字句 fn)・(項目でない字句 !)・(項目でない字句 ()・(項目でない字句 ;)を出し、( の中の -> std::fs::File には出さず、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'async unsafe\n::x! {}\nunsafe async\n::m!();\nunsafe extern\n::m!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:4: 読めない形(項目の位置のマクロ)"$'\n'"$r1:5: 読めない形(項目の位置のマクロ)"$'\n'"$r1:7: std::fs::File" \
  'R350 2 つ並んだ修飾子の 2 つ目の、後ろに :: の続く unsafe・async・extern(async unsafe<改行>::x! {}<改行>unsafe async<改行>::m!();<改行>unsafe extern<改行>::m!();)は、1 つ目のときと同じに unsafe・extern を修飾子と読まずパスの最初の段とし、async を修飾子として飛ばして ::m をパスと読み、unsafe の行・async の後ろの ::m の行・extern の行に 読めない形(項目の位置のマクロ)を 1 行ずつ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'x!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'a::b::c\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File"$'\n'"$r2:1: 読めない形(項目でない字句 a)"$'\n'"$r2:1: 読めない形(項目でない字句 ::)"$'\n'"$r2:1: 読めない形(項目でない字句 b)"$'\n'"$r2:1: 読めない形(項目でない字句 ::)"$'\n'"$r2:1: 読めない形(項目でない字句 c)" \
  'R351 r2 を r1 より先に読んだときも(r1 を先に読んだときは、中身を入れ替えた R348 と、r1 を先に読ませる R376 が受け持つ)、前のファイルで読んだ、直後に ! の続かないパスの位置を次のファイルへ持ち越さず、r2 のパス(a::b::c)は字句ごとに 読めない形(項目でない字句 a)・(項目でない字句 ::)・(項目でない字句 b)・(項目でない字句 c)を出し、r1 の同じ位置から始まる、パスの直後に ! の続く形(x!();<改行>pub fn g() -> std::fs::File { loop {} })は項目の位置のマクロと読んで 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'a::b::c\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'x!();\npub fn g() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 b)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 c)"$'\n'"$r2:1: 読めない形(項目の位置のマクロ)"$'\n'"$r2:2: std::fs::File" \
  'R376 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、前のファイルで読んだ、直後に ! の続かないパスの位置を次のファイルへ持ち越さず、r1 のパス(a::b::c)は字句ごとに 読めない形(項目でない字句 a)・(項目でない字句 ::)・(項目でない字句 b)・(項目でない字句 c)を出し、r2 の同じ位置から始まる、パスの直後に ! の続く形(x!();<改行>pub fn g() -> std::fs::File { loop {} })は項目の位置のマクロと読んで 読めない形(項目の位置のマクロ)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'pub type A = std::fs::File;\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'pub type A = std::\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r2:1: std"$'\n'"$r2:1: 読めない形(終わらない項目)" \
  'R418 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、前のファイルの字句の種類のうち、次のファイルの字句の数より後ろのものを次のファイルへ持ち越さず、r1 の pub な type(pub type A = std::fs::File;)は std::fs::File を出し、それより字句の少ない、:: で終わる r2 の pub な type(pub type A = std::)は std と 読めない形(終わらない項目)を 1 行ずつ出して、std:: も std::fs::File も出さない' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'x!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'a\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: std::fs::File"$'\n'"$r2:1: 読めない形(項目でない字句 a)" \
  'R419 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、前のファイルの字句のうち、次のファイルの字句の数より後ろのものを次のファイルへ持ち越さず、r1 の項目の位置のマクロ(x!();<改行>pub fn g() -> std::fs::File { loop {} })は 読めない形(項目の位置のマクロ)と次の行の -> std::fs::File を出し、それより字句の少ない、識別子 1 つだけの r2(a)は項目の位置のマクロと読まず、読めない形(項目でない字句 a)だけを出して 読めない形(項目の位置のマクロ)を出さない' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'pub mod m { pub fn a() {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'pub mod m {\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:2: std::fs::File"$'\n'"$r2:1: 読めない形(閉じない括弧)" \
  'R420 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、前のファイルの波括弧の対のうち、閉じが次のファイルの字句の数より後ろにあるものを次のファイルへ持ち越さず、r1 の閉じた inline の pub mod(pub mod m { pub fn a() {} }<改行>pub fn g() -> std::fs::File { loop {} })は次の行の -> std::fs::File だけを出し、それより字句の少ない、閉じない inline の pub mod の r2(pub mod m {)は 読めない形(閉じない括弧)を 1 行だけ出して、字句の列の外を項目として読まず 読めない形(項目でない字句 )を出さない' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'pub struct S(pub u8, pub u16, pub u32, pub i8);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'pub struct S(\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
PATH="$sorted_find_prefix$PATH" run_case deny "$r1:1: i8"$'\n'"$r1:1: u16"$'\n'"$r1:1: u32"$'\n'"$r1:1: u8"$'\n'"$r1:2: std::fs::File"$'\n'"$r2:1: 読めない形(閉じない括弧)" \
  'R421 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、前のファイルの丸括弧の対のうち、閉じが次のファイルの字句の数より後ろにあるものを次のファイルへ持ち越さず、r1 の閉じた pub な tuple struct(pub struct S(pub u8, pub u16, pub u32, pub i8);<改行>pub fn g() -> std::fs::File { loop {} })は pub なフィールドの u8・u16・u32・i8 と次の行の -> std::fs::File を出し、それより字句の少ない r2 の、開き括弧で終わる閉じない pub な tuple struct の 1 行(pub struct S( だけ)も、プロセスごとの CPU 時間 5 秒のうちに読み終えて、r2 の字句の列の外を項目として読まず、読めない形(閉じない括弧)を 1 行だけ出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
fn f() { impl X { async fn g() {} } }
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:1: 読めない形(項目の並びの外の impl)"$'\n'"$r1:2: std::fs::File" \
  'R422 fn の本体の中の impl の本体に置いた async fn(fn f() { impl X { async fn g() {} } }<改行>pub fn g() -> std::fs::File { loop {} })は、読めない形(項目の並びの外の impl)だけを出して impl Future も X も出さず、次の行の pub な fn の戻り値の std::fs::File は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub unsafe extern "C" {
extern 'C' const A: std::fs::File = loop {};
extern 'C' static B: std::fs::File;
extern 'C' struct S(pub std::fs::File);
extern 'C' union U { pub f: std::fs::File }
extern 'C' enum E { V(std::fs::File) }
extern 'C' trait Tr { fn f() -> std::fs::File; }
extern 'C' use std::fs::File;
}
RS
run_case deny "$r1:2: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:7: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:8: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:8: 読めない形(項目でない字句 extern)"$'\n'"$r1:8: File" \
  "R352 pub な extern のブロックの中の、ABI の位置が文字で後ろが fn でない項目のキーワード(const・static・struct・union・enum・trait・use)の extern(pub unsafe extern \"C\" {<改行>extern 'C' const A: std::fs::File = loop {};<改行>extern 'C' static B: std::fs::File;<改行>extern 'C' struct S(pub std::fs::File);<改行>extern 'C' union U { pub f: std::fs::File }<改行>extern 'C' enum E { V(std::fs::File) }<改行>extern 'C' trait Tr { fn f() -> std::fs::File; }<改行>extern 'C' use std::fs::File;<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、その次の字句から次の項目として読んで pub な extern のブロックの中の項目として照らし、const・static の型と、struct・union・enum のフィールドの型と、trait の中の fn の戻り値の std::fs::File と、use の葉の File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern 'C' pub const A: std::fs::File = loop {};
extern 'C' pub static B: std::fs::File = loop {};
extern 'C' pub struct S(pub std::fs::File);
extern 'C' pub union U { pub f: std::fs::File }
extern 'C' pub enum E { V(std::fs::File) }
extern 'C' pub trait Tr { fn f() -> std::fs::File; }
extern 'C' pub use std::fs::File;
RS
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:7: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: File" \
  "R353 ファイルの直下の、ABI の位置が文字で後ろに可視性と fn でない項目のキーワード(const・static・struct・union・enum・trait・use)の続く extern(extern 'C' pub const A: std::fs::File = loop {};<改行>extern 'C' pub static B: std::fs::File = loop {};<改行>extern 'C' pub struct S(pub std::fs::File);<改行>extern 'C' pub union U { pub f: std::fs::File }<改行>extern 'C' pub enum E { V(std::fs::File) }<改行>extern 'C' pub trait Tr { fn f() -> std::fs::File; }<改行>extern 'C' pub use std::fs::File;)は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、extern の後ろの可視性を次の項目に付けて pub な項目と読み、const・static の型と、struct・union・enum のフィールドの型と、trait の中の fn の戻り値の std::fs::File と、pub use の葉の File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern 'C' type T = std::fs::File;
extern 'C' impl std::fs::File {}
extern 'C' mod m { pub fn f() -> std::fs::File { loop {} } }
RS
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File" \
  "R354 ファイルの直下の、ABI の位置が文字で後ろが type・impl・mod の extern(extern 'C' type T = std::fs::File;<改行>extern 'C' impl std::fs::File {}<改行>extern 'C' mod m { pub fn f() -> std::fs::File { loop {} } })は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、その次の字句から次の項目として読んで、type の右辺と、impl の self の型と、inline の mod の中の pub な fn の戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern 'C' mod tests {}
extern 'C' struct Result;
extern 'C' use std::io::Result;
RS
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: cfg(test) の無い、テストのパスに当たる mod"$'\n'"$r1:2: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 許可表の名前を定義した項目 Result"$'\n'"$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 許可表と違うパスへ結んだ名前 Result" \
  "R355 ファイルの直下の、ABI の位置が文字で後ろが mod・struct・use の extern(extern 'C' mod tests {}<改行>extern 'C' struct Result;<改行>extern 'C' use std::io::Result;)は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、その次の字句から次の項目として読んで、cfg(test) の無い、テストのパスに当たる mod と、許可表の名前を定義した項目 Result と、許可表と違うパスへ結んだ名前 Result も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern 'C' const A: std::fs::File = loop {};
extern 'C' static B: std::fs::File;
extern 'C' struct S(pub std::fs::File);
extern 'C' union U { pub f: std::fs::File }
extern 'C' enum E { V(std::fs::File) }
extern 'C' trait Tr { fn f() -> std::fs::File; }
extern 'C' use std::fs::File;
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:7: 読めない形(項目でない字句 extern)"$'\n'"$r1:8: std::fs::File" \
  "R356 ファイルの直下の、ABI の位置が文字で後ろが fn でない項目のキーワード(const・static・struct・union・enum・trait・use)の extern(extern 'C' const A: std::fs::File = loop {};<改行>extern 'C' static B: std::fs::File;<改行>extern 'C' struct S(pub std::fs::File);<改行>extern 'C' union U { pub f: std::fs::File }<改行>extern 'C' enum E { V(std::fs::File) }<改行>extern 'C' trait Tr { fn f() -> std::fs::File; }<改行>extern 'C' use std::fs::File;)は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 extern)だけを出し、その次の字句から読んだ次の項目を pub でない項目と読んで照らさず、最後の行の pub な fn の戻り値の std::fs::File は出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
extern b"C" fn f() -> std::fs::File { loop {} }
extern c"C" fn g() -> std::fs::File { loop {} }
extern C fn h() -> std::fs::File { loop {} }
}
RS
run_case deny "$r1:2: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 C)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File" \
  'R357 impl の本体の、ABI の位置がバイト文字列・C 文字列・識別子の extern の fn(impl CodebaseError {<改行>extern b"C" fn f() -> std::fs::File { loop {} }<改行>extern c"C" fn g() -> std::fs::File { loop {} }<改行>extern C fn h() -> std::fs::File { loop {} }<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)を出し、次の項目の fn を impl の本体の項目として照らして戻り値の std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub trait Tr {
extern b"C" fn f() -> std::fs::File;
extern c"C" fn g() -> std::fs::File;
extern C fn h() -> std::fs::File;
}
RS
run_case deny "$r1:2: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 C)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File" \
  'R358 pub な trait の中の、ABI の位置がバイト文字列・C 文字列・識別子の extern の fn(pub trait Tr {<改行>extern b"C" fn f() -> std::fs::File;<改行>extern c"C" fn g() -> std::fs::File;<改行>extern C fn h() -> std::fs::File;<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)を出し、次の項目の fn を pub な trait の中の項目として照らして戻り値の std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub unsafe extern "C" {
extern b"C" fn f() -> std::fs::File;
extern c"C" fn g() -> std::fs::File;
extern C fn h() -> std::fs::File;
}
RS
run_case deny "$r1:2: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 C)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File" \
  'R359 pub な extern のブロックの中の、ABI の位置がバイト文字列・C 文字列・識別子の extern の fn(pub unsafe extern "C" {<改行>extern b"C" fn f() -> std::fs::File;<改行>extern c"C" fn g() -> std::fs::File;<改行>extern C fn h() -> std::fs::File;<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)を出し、次の項目の fn を pub な extern のブロックの中の項目として照らして戻り値の std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
unsafe extern "C" {
extern b"C" fn f() -> std::fs::File;
extern c"C" fn g() -> std::fs::File;
extern C fn h() -> std::fs::File;
type T = std::fs::ReadDir;
}
RS
run_case deny "$r1:2: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: 読めない形(項目でない字句 C)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::ReadDir" \
  'R360 pub でない extern のブロックの中の、ABI の位置がバイト文字列・C 文字列・識別子の extern の fn(unsafe extern "C" {<改行>extern b"C" fn f() -> std::fs::File;<改行>extern c"C" fn g() -> std::fs::File;<改行>extern C fn h() -> std::fs::File;<改行>type T = std::fs::ReadDir;<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)を出し、次の項目の fn は照らさず、同じ並びの fn の後ろの type の右辺の std::fs::ReadDir は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
trait Tr {
extern b"C" fn f() -> std::fs::File;
extern c"C" fn g() -> std::fs::File;
extern C fn h() -> std::fs::File;
type T = std::fs::ReadDir;
}
RS
run_case deny "$r1:2: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: 読めない形(項目でない字句 C)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::ReadDir" \
  'R361 pub でない trait の中の、ABI の位置がバイト文字列・C 文字列・識別子の extern の fn(trait Tr {<改行>extern b"C" fn f() -> std::fs::File;<改行>extern c"C" fn g() -> std::fs::File;<改行>extern C fn h() -> std::fs::File;<改行>type T = std::fs::ReadDir;<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)を出し、次の項目の fn は照らさず、同じ並びの fn の後ろの type の右辺の std::fs::ReadDir は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError { mod m {
extern b"C" fn f() -> std::fs::File { loop {} }
extern c"C" fn g() -> std::fs::File { loop {} }
extern C fn h() -> std::fs::File { loop {} }
type T = std::fs::ReadDir;
} }
RS
run_case deny "$r1:2: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: 読めない形(項目でない字句 C)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::ReadDir" \
  'R362 impl の中に置いた inline の mod の本体の、ABI の位置がバイト文字列・C 文字列・識別子の extern の fn(impl CodebaseError { mod m {<改行>extern b"C" fn f() -> std::fs::File { loop {} }<改行>extern c"C" fn g() -> std::fs::File { loop {} }<改行>extern C fn h() -> std::fs::File { loop {} }<改行>type T = std::fs::ReadDir;<改行>} })は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)を出し、次の項目の fn は照らさず、同じ並びの fn の後ろの type の右辺の std::fs::ReadDir は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern b"C" pub fn f() -> std::fs::File { loop {} }
extern c"C" pub fn g() -> std::fs::File { loop {} }
extern C pub fn h() -> std::fs::File { loop {} }
extern b"C" pub(crate) fn i() -> std::fs::File { loop {} }
extern c"C" pub(crate) fn j() -> std::fs::File { loop {} }
extern C pub(crate) fn k() -> std::fs::File { loop {} }
extern 'C' pub(crate) fn l() -> std::fs::File { loop {} }
RS
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 C)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:7: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: std::fs::File" \
  "R363 ファイルの直下の、ABI の位置がバイト文字列・C 文字列・識別子で後ろに pub か pub(crate) の続く extern と、ABI の位置が文字で後ろに pub(crate) の続く extern(extern b\"C\" pub fn f() -> std::fs::File { loop {} }<改行>extern c\"C\" pub fn g() -> std::fs::File { loop {} }<改行>extern C pub fn h() -> std::fs::File { loop {} }<改行>extern b\"C\" pub(crate) fn i() -> std::fs::File { loop {} }<改行>extern c\"C\" pub(crate) fn j() -> std::fs::File { loop {} }<改行>extern C pub(crate) fn k() -> std::fs::File { loop {} }<改行>extern 'C' pub(crate) fn l() -> std::fs::File { loop {} })は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)・(項目でない字句 CHAR)の 1 つと (項目でない字句 extern)を出し、extern の後ろの可視性を次の項目に付けて、次の項目を pub な fn と読んで戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
extern b"C" async fn f<T>(x: std::fs::File) {}
extern c"C" async fn g<T>(x: std::fs::File) {}
extern C async fn h<T>(x: std::fs::File) {}
extern 'C' async fn i<T>(x: std::fs::File) {}
extern b"C" fn j<T>(x: std::fs::File) {}
extern b"C" unsafe fn k() -> std::fs::File { loop {} }
}
RS
run_case deny "$r1:2: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: impl Future"$'\n'"$r1:2: 型引数 T"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: impl Future"$'\n'"$r1:3: 型引数 T"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 C)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: impl Future"$'\n'"$r1:4: 型引数 T"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: impl Future"$'\n'"$r1:5: 型引数 T"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: 型引数 T"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:7: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: std::fs::File" \
  "R364 impl の本体の、ABI の位置がバイト文字列・C 文字列・識別子・文字で後ろに async の続く extern と、ABI の位置がバイト文字列で後ろに fn か unsafe の続く extern(impl CodebaseError {<改行>extern b\"C\" async fn f<T>(x: std::fs::File) {}<改行>extern c\"C\" async fn g<T>(x: std::fs::File) {}<改行>extern C async fn h<T>(x: std::fs::File) {}<改行>extern 'C' async fn i<T>(x: std::fs::File) {}<改行>extern b\"C\" fn j<T>(x: std::fs::File) {}<改行>extern b\"C\" unsafe fn k() -> std::fs::File { loop {} }<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)・(項目でない字句 CHAR)の 1 つと (項目でない字句 extern)を出し、extern の後ろの async・unsafe を次の項目の修飾子として飛ばして、次の項目の fn を impl の本体の項目として照らし、async の行の impl Future と、型引数を宣言した行の 型引数 T と、それぞれの行の引数・戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub extern b"C" fn f() -> std::fs::File { loop {} }
pub extern c"C" fn g() -> std::fs::File { loop {} }
pub extern 'C' const A: std::fs::File = loop {};
pub fn h() -> std::fs::File { loop {} }
RS
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File" \
  "R365 可視性の付いた、ABI の位置がバイト文字列・C 文字列の extern の fn と、ABI の位置が文字の extern の const(pub extern b\"C\" fn f() -> std::fs::File { loop {} }<改行>pub extern c\"C\" fn g() -> std::fs::File { loop {} }<改行>pub extern 'C' const A: std::fs::File = loop {};)は extern の修飾子と読まず、extern の前の可視性を次の項目に付けないので、それぞれの行の 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 CHAR)の 1 つと (項目でない字句 extern)だけを出し、最後の行の pub な fn の戻り値の std::fs::File は出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
trait Tr {
extern 'C' fn a() -> std::fs::File;
extern b"C" fn b() -> std::fs::File;
extern c"C" fn c() -> std::fs::File;
extern C fn d() -> std::fs::File;
}
unsafe extern "C" {
extern 'C' fn e() -> std::fs::File;
extern b"C" fn f() -> std::fs::File;
extern c"C" fn g() -> std::fs::File;
extern C fn h() -> std::fs::File;
}
}
RS
run_case deny "$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 C)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:9: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:9: 読めない形(項目でない字句 extern)"$'\n'"$r1:9: std::fs::File"$'\n'"$r1:10: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:10: 読めない形(項目でない字句 extern)"$'\n'"$r1:10: std::fs::File"$'\n'"$r1:11: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:11: 読めない形(項目でない字句 extern)"$'\n'"$r1:11: std::fs::File"$'\n'"$r1:12: 読めない形(項目でない字句 C)"$'\n'"$r1:12: 読めない形(項目でない字句 extern)"$'\n'"$r1:12: std::fs::File" \
  "R366 impl の本体の pub でない trait と pub でない extern のブロックの中の、ABI の位置が文字・バイト文字列・C 文字列・識別子の extern の fn(impl CodebaseError {<改行>trait Tr {<改行>extern 'C' fn a() -> std::fs::File;<改行>extern b\"C\" fn b() -> std::fs::File;<改行>extern c\"C\" fn c() -> std::fs::File;<改行>extern C fn d() -> std::fs::File;<改行>}<改行>unsafe extern \"C\" {<改行>extern 'C' fn e() -> std::fs::File;<改行>extern b\"C\" fn f() -> std::fs::File;<改行>extern c\"C\" fn g() -> std::fs::File;<改行>extern C fn h() -> std::fs::File;<改行>}<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)を出し、次の項目の fn を照らす項目の中にある trait・extern のブロックの中の項目として照らして戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
#[cfg(test)] extern 'C' mod tests {}
impl CodebaseError {
async extern b"C" fn f() {}
async extern 'C' fn g() {}
async extern c"C" fn h() {}
async extern C fn i() {}
async fn j() {}
}
RS
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: cfg(test) の無い、テストのパスに当たる mod"$'\n'"$r1:3: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: 読めない形(項目でない字句 C)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: impl Future" \
  "R367 ABI の位置が文字の extern の前の属性(#[cfg(test)] extern 'C' mod tests {})と、impl の本体の、ABI の位置がバイト文字列・文字・C 文字列・識別子の extern の前の async(impl CodebaseError {<改行>async extern b\"C\" fn f() {}<改行>async extern 'C' fn g() {}<改行>async extern c\"C\" fn h() {}<改行>async extern C fn i() {}<改行>async fn j() {}<改行>})は次の項目に付けず、1 行目に 読めない形(項目でない字句 CHAR)・(項目でない字句 extern)と cfg(test) の無い、テストのパスに当たる mod を出し、async extern の行には 読めない形(項目でない字句 BSTR)・(項目でない字句 CHAR)・(項目でない字句 CSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)だけを出して impl Future を出さず、同じ impl の本体の async の fn の行の impl Future は出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<"impl CodebaseError { extern 'C' const A: std::fs::File = loop {}; }" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File" \
  "R368 impl の本体の、ABI の位置が文字で後ろが const の extern(impl CodebaseError { extern 'C' const A: std::fs::File = loop {}; })は extern の修飾子と読まず、読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、その次の字句から読んだ次の項目の const を impl の本体の項目として照らして型の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern 'C' pub(crate) const A: std::fs::File = loop {};
pub unsafe extern "C" {
extern b"C" const B: std::fs::File = loop {};
}
RS
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File" \
  "R369 ファイルの直下の、ABI の位置が文字で後ろに pub(crate) と const の続く extern と、pub な extern のブロックの中の、ABI の位置がバイト文字列で後ろが const の extern(extern 'C' pub(crate) const A: std::fs::File = loop {};<改行>pub unsafe extern \"C\" {<改行>extern b\"C\" const B: std::fs::File = loop {};<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 BSTR)の 1 つと (項目でない字句 extern)を出し、1 行目は extern の後ろの可視性を次の項目に付けて pub な const と読み、3 行目は pub な extern のブロックの中の項目として照らして、どちらも const の型の std::fs::File を出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
trait Tr {
extern 'C' const A: std::fs::File;
extern 'C' static B: std::fs::File;
extern 'C' struct S(pub std::fs::File);
}
unsafe extern "C" {
extern 'C' const C: std::fs::File;
extern 'C' static D: std::fs::File;
extern 'C' struct T(pub std::fs::File);
}
}
RS
run_case deny "$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:8: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:8: 読めない形(項目でない字句 extern)"$'\n'"$r1:8: std::fs::File"$'\n'"$r1:9: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:9: 読めない形(項目でない字句 extern)"$'\n'"$r1:9: std::fs::File"$'\n'"$r1:10: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:10: 読めない形(項目でない字句 extern)"$'\n'"$r1:10: std::fs::File" \
  "R370 impl の本体の pub でない trait と pub でない extern のブロックの中の、ABI の位置が文字で後ろが const・static・struct の extern(impl CodebaseError {<改行>trait Tr {<改行>extern 'C' const A: std::fs::File;<改行>extern 'C' static B: std::fs::File;<改行>extern 'C' struct S(pub std::fs::File);<改行>}<改行>unsafe extern \"C\" {<改行>extern 'C' const C: std::fs::File;<改行>extern 'C' static D: std::fs::File;<改行>extern 'C' struct T(pub std::fs::File);<改行>}<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、その次の字句から読んだ次の項目を照らす項目の中にある trait・extern のブロックの中の項目として照らして、const・static の型と、struct のフィールドの型の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern b"C" pub(self) fn f() -> std::fs::File { loop {} }
extern c"C" pub(super) fn g() -> std::fs::File { loop {} }
extern C pub(in crate) fn h() -> std::fs::File { loop {} }
extern 'C' pub(in crate::x) fn i() -> std::fs::File { loop {} }
extern 'C' pub(self) const A: std::fs::File = loop {};
RS
run_case deny "$r1:1: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::File" \
  "R371 ファイルの直下の、ABI の位置がバイト文字列・C 文字列・識別子・文字で後ろに pub(self)・pub(super)・pub(in crate)・pub(in crate::x) の続く extern(extern b\"C\" pub(self) fn f() -> std::fs::File { loop {} }<改行>extern c\"C\" pub(super) fn g() -> std::fs::File { loop {} }<改行>extern C pub(in crate) fn h() -> std::fs::File { loop {} }<改行>extern 'C' pub(in crate::x) fn i() -> std::fs::File { loop {} }<改行>extern 'C' pub(self) const A: std::fs::File = loop {};)は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 BSTR)・(項目でない字句 CSTR)・(項目でない字句 C)・(項目でない字句 CHAR)の 1 つと (項目でない字句 extern)を出し、extern の後ろの可視性を次の項目に付けて、次の項目を pub な fn・const と読み、fn の戻り値と const の型の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern 'C' #[cfg(test)] mod tests {}
extern 'C' mod tests {}
extern b"C" #[a] pub fn f() -> std::fs::File { loop {} }
impl CodebaseError {
extern C #[a] fn g() -> std::fs::File { loop {} }
}
RS
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: cfg(test) の無い、テストのパスに当たる mod"$'\n'"$r1:3: 読めない形(項目でない字句 BSTR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 C)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::File" \
  "R372 ABI の位置が文字・バイト文字列・識別子の extern の後ろの属性(extern 'C' #[cfg(test)] mod tests {}<改行>extern 'C' mod tests {}<改行>extern b\"C\" #[a] pub fn f() -> std::fs::File { loop {} }<改行>impl CodebaseError {<改行>extern C #[a] fn g() -> std::fs::File { loop {} }<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 BSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)を出し、属性をその次の字句から読んだ次の項目に付けるので、1 行目の cfg(test) の付いた mod には cfg(test) の無い、テストのパスに当たる mod を出さず、属性の無い 2 行目の mod には出し、3 行目の pub な fn と impl の本体の fn の戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
extern 'C' pub unsafe extern "C" { fn f() -> std::fs::File; }
impl CodebaseError {
extern 'C' unsafe extern "C" { fn g() -> std::fs::File; }
}
RS
run_case deny "$r1:1: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File" \
  "R373 ファイルの直下と impl の本体の、ABI の位置が文字で後ろに extern のブロックの続く extern(extern 'C' pub unsafe extern \"C\" { fn f() -> std::fs::File; }<改行>impl CodebaseError {<改行>extern 'C' unsafe extern \"C\" { fn g() -> std::fs::File; }<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 extern)を出し、その次の字句から読んだ extern のブロックを、1 行目は pub な extern のブロック、3 行目は照らす項目の中にある extern のブロックと読んで、中の pub でない fn の戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
impl CodebaseError {
extern 'C' unsafe fn a() -> std::fs::File { loop {} }
extern 'C' safe fn b() -> std::fs::File { loop {} }
extern 'C' const fn c() -> std::fs::File { loop {} }
extern c"C" unsafe fn d() -> std::fs::File { loop {} }
extern c"C" safe fn e() -> std::fs::File { loop {} }
extern c"C" const fn f() -> std::fs::File { loop {} }
extern C unsafe fn g() -> std::fs::File { loop {} }
extern C safe fn h() -> std::fs::File { loop {} }
extern C const fn i() -> std::fs::File { loop {} }
}
RS
run_case deny "$r1:2: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: 読めない形(項目でない字句 CSTR)"$'\n'"$r1:7: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:8: 読めない形(項目でない字句 C)"$'\n'"$r1:8: 読めない形(項目でない字句 extern)"$'\n'"$r1:8: std::fs::File"$'\n'"$r1:9: 読めない形(項目でない字句 C)"$'\n'"$r1:9: 読めない形(項目でない字句 extern)"$'\n'"$r1:9: std::fs::File"$'\n'"$r1:10: 読めない形(項目でない字句 C)"$'\n'"$r1:10: 読めない形(項目でない字句 extern)"$'\n'"$r1:10: std::fs::File" \
  "R374 impl の本体の、ABI の位置が文字・C 文字列・識別子で後ろに unsafe・safe・const の続く extern(impl CodebaseError {<改行>extern 'C' unsafe fn a() -> std::fs::File { loop {} }<改行>extern 'C' safe fn b() -> std::fs::File { loop {} }<改行>extern 'C' const fn c() -> std::fs::File { loop {} }<改行>extern c\"C\" unsafe fn d() -> std::fs::File { loop {} }<改行>extern c\"C\" safe fn e() -> std::fs::File { loop {} }<改行>extern c\"C\" const fn f() -> std::fs::File { loop {} }<改行>extern C unsafe fn g() -> std::fs::File { loop {} }<改行>extern C safe fn h() -> std::fs::File { loop {} }<改行>extern C const fn i() -> std::fs::File { loop {} }<改行>})は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 CSTR)・(項目でない字句 C)の 1 つと (項目でない字句 extern)を出し、extern の後ろの unsafe・safe・const を次の項目の修飾子として飛ばして、次の項目の fn を impl の本体の項目として照らし、戻り値の std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
mod m {
extern 'C' const A: std::fs::File = loop {};
extern 'C' static B: std::fs::File = loop {};
}
trait Tr {
extern 'C' const C: std::fs::File;
extern 'C' static D: std::fs::File;
}
unsafe extern "C" {
extern 'C' const E: std::fs::File;
extern 'C' static F: std::fs::File;
}
pub fn g() -> std::fs::File { loop {} }
RS
run_case deny "$r1:2: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:7: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:7: 読めない形(項目でない字句 extern)"$'\n'"$r1:10: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:10: 読めない形(項目でない字句 extern)"$'\n'"$r1:11: 読めない形(項目でない字句 CHAR)"$'\n'"$r1:11: 読めない形(項目でない字句 extern)"$'\n'"$r1:13: std::fs::File" \
  "R375 inline の mod の本体と、pub でない trait・pub でない extern のブロックの中の、ABI の位置が文字で後ろが const・static の extern(mod m {<改行>extern 'C' const A: std::fs::File = loop {};<改行>extern 'C' static B: std::fs::File = loop {};<改行>}<改行>trait Tr {<改行>extern 'C' const C: std::fs::File;<改行>extern 'C' static D: std::fs::File;<改行>}<改行>unsafe extern \"C\" {<改行>extern 'C' const E: std::fs::File;<改行>extern 'C' static F: std::fs::File;<改行>}<改行>pub fn g() -> std::fs::File { loop {} })は extern の修飾子と読まず、それぞれの行に 読めない形(項目でない字句 CHAR)・(項目でない字句 extern)だけを出し、その次の字句から読んだ次の項目を pub でない項目と読んで照らさず、最後の行の pub な fn の戻り値の std::fs::File は出す" \
  run_with_root "$tree"

place_tree || exit 1
printf '#!/x "\npub fn g() -> std::fs::File { loop {} }\n// "\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)"$'\n'"$r1:2: std::fs::File" \
  'R400 1 行目の shebang は 読めない形(shebang)だけを出し、その中の " を文字列の開きと読まずに次の行の -> std::fs::File も出す' run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub extern "C"1 fn g() {}' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 1)" \
  'R401 文字列の直後の数字で始まる語(extern "C"1 fn)を接尾辞と読まず、1 を 読めない形(項目でない字句 1)で出す' run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\n//! d\na: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R423 pub な struct のフィールドの並びの先頭の内側の doc コメント(pub struct S {<改行>//! d<改行>a: u8,<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\n#![allow(dead_code)]\na: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R424 pub な struct のフィールドの並びの先頭の内側の属性(pub struct S {<改行>#![allow(dead_code)]<改行>a: u8,<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\na: u8,\n//! d\nb: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R425 フィールドのあいだの内側の doc コメント(pub struct S {<改行>a: u8,<改行>//! d<改行>b: u8,<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\n//! d\na: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R426 pub でない struct のフィールドの並びの先頭の内側の doc コメント(struct S {<改行>//! d<改行>a: u8,<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S(\n//! d\nu8);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R427 タプル struct のフィールドの並びの ( の直後の内側の doc コメント(pub struct S(<改行>//! d<改行>u8);)は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub enum E {\n#![allow(dead_code)]\nV,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R428 pub な enum のバリアントの並びの先頭の内側の属性(pub enum E {<改行>#![allow(dead_code)]<改行>V,<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub enum E {\nV {\n//! d\na: String,\n},\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R429 pub な enum のバリアントのフィールドの並びの { の直後の内側の doc コメント(pub enum E {<改行>V {<改行>//! d<改行>a: String,<改行>},<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'enum E {\n#![allow(dead_code)]\nV,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R430 pub でない enum のバリアントの並びの先頭の内側の属性(enum E {<改行>#![allow(dead_code)]<改行>V,<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'enum E {\nV {\n//! d\na: u8,\n},\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R431 pub でない enum のバリアントのフィールドの並びの { の直後の内側の doc コメント(enum E {<改行>V {<改行>//! d<改行>a: u8,<改行>},<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\na: u8,\n//! d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R432 フィールドの並びの閉じ括弧の直前の内側の doc コメント(pub struct S {<改行>a: u8,<改行>//! d<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n//! d\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R433 fn の本体の文と文のあいだの内側の doc コメント(fn f() {<改行>let _x = 1;<改行>//! d<改行>let _y = 2;<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R434 fn の本体の文と文のあいだの内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n//! d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R435 fn の本体の文の後ろで、閉じ括弧の直前の内側の doc コメント(fn f() {<改行>let _x = 1;<改行>//! d<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n#[allow(unused)]\n#![allow(unused)]\nlet _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R436 fn の本体の先頭の外側の属性の後ろの内側の属性(fn f() {<改行>#[allow(unused)]<改行>#![allow(unused)]<改行>let _x = 1;<改行>})は先頭の区間より後ろなので 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n/// a\n//! b\nlet _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R437 fn の本体の先頭の外側の doc コメントの後ろの内側の doc コメント(fn f() {<改行>/// a<改行>//! b<改行>let _x = 1;<改行>})は先頭の区間より後ろなので 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmod m {\nfn a() {}\n//! d\nfn b() {}\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R438 fn の本体の中の inline の mod の項目の後ろの内側の doc コメント(fn f() {<改行>mod m {<改行>fn a() {}<改行>//! d<改行>fn b() {}<改行>}<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() //! d\n{}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R439 fn の見出しの中の、本体の { の直前の内側の doc コメント(fn f() //! d<改行>{})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() #![allow(unused)] {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R440 fn の見出しの中の、本体の { の直前の内側の属性(fn f() #![allow(unused)] {})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn //! d\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R441 項目のキーワードの直後の内側の doc コメント(fn //! d<改行>f() {})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(x: String,\n//! d\ny: String) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R442 照らす範囲の中の、pub な fn の引数の ( の中の内側の doc コメント(pub fn f(x: String,<改行>//! d<改行>y: String) {})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = [1,\n//! d\n2];\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R443 fn の本体の中の角括弧の中の内側の doc コメント(fn f() {<改行>let _x = [1,<改行>//! d<改行>2];<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl CodebaseError {\nfn f() {\nlet _x = 1;\n//! d\nlet _y = 2;\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R444 impl の本体の fn の本体の文と文のあいだの内側の doc コメント(impl CodebaseError {<改行>fn f() {<改行>let _x = 1;<改行>//! d<改行>let _y = 2;<改行>}<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n#![allow(dead_code)]\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R445 fn の本体の文の後ろに続けて並べた 2 つの内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>#![allow(dead_code)]<改行>})は、最初のものの行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\nlet _y = 2;\n#![allow(dead_code)]\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R446 fn の本体の、文を挟んで置いた 2 つの内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>let _y = 2;<改行>#![allow(dead_code)]<改行>})は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n#[allow(unused)]\n#![allow(dead_code)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R447 fn の本体の、外側の属性を挟んで置いた 2 つの内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>#[allow(unused)]<改行>#![allow(dead_code)]<改行>let _y = 2;<改行>})は、外側の属性で並びが切れるので、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n/// a\n#![allow(dead_code)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R448 fn の本体の、外側の doc コメントを挟んで置いた 2 つの内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>/// a<改行>#![allow(dead_code)]<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n/*! d */\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R449 fn の本体の文と文のあいだの内側のブロックの doc コメント(fn f() {<改行>let _x = 1;<改行>/*! d */<改行>let _y = 2;<改行>})は読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct A;\npub(crate) fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'fn f(x: u8,\n//! d\ny: u8) {}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:2: std::fs::File"$'\n'"$r2:2: 読めない形(項目でない字句 )" \
  'R450 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、前のファイルの項目の、属性・可視性・修飾子を飛ばす前からキーワードまでの範囲を次のファイルへ持ち越さず、r1 の pub(crate) な fn(struct A;<改行>pub(crate) fn g() -> std::fs::File { loop {} })は次の行の -> std::fs::File を出し、r1 のその範囲と同じ位置にある r2 の fn の引数の ( の中の内側の doc コメント(fn f(x: u8,<改行>//! d<改行>y: u8) {})も 読めない形(項目でない字句 )を出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n//! d\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R451 fn の本体の文の後ろに続けて置いた内側の doc コメントと内側の属性(fn f() {<改行>let _x = 1;<改行>//! d<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n/// a\n#![allow(unused)]\nlet _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R452 fn の本体の先頭の外側の doc コメントの後ろの内側の属性(fn f() {<改行>/// a<改行>#![allow(unused)]<改行>let _x = 1;<改行>})は先頭の区間より後ろなので 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(in //! d\ncrate) fn f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R453 項目の可視性の pub(…) の括弧の中の内側の doc コメント(pub(in //! d<改行>crate) fn f() {})は、キーワードより前の内側の doc コメントとして 読めない形(項目でない字句 )を 1 行だけ出し、項目の並びの外の内側の doc コメントとして重ねて出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(crate) enum E {\nV,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'fn f() -> u8 {\n#![allow(unused)]\nloop {\n#![allow(unused)]\n}\n//! d\n}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:4: std::fs::File"$'\n'"$r2:6: 読めない形(項目でない字句 )" \
  'R454 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、前のファイルの enum のバリアントの並びの { の位置を次のファイルへ持ち越さず、r1 の enum(pub(crate) enum E {<改行>V,<改行>}<改行>pub fn g() -> std::fs::File { loop {} })は次の行の -> std::fs::File だけを出し、r1 の { と同じ位置にある r2 の fn の本体の { と、その直下の loop の { の先頭の内側の属性(fn f() -> u8 {<改行>#![allow(unused)]<改行>loop {<改行>#![allow(unused)]<改行>}<改行>//! d<改行>})をフィールドの並びの先頭と読まずに出さず、r2 の fn の本体の閉じ括弧の直前の内側の doc コメントは 読めない形(項目でない字句 )を出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'fn f() {\n#![allow(unused)]\nlet _x = 1;\n//! d\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R455 fn の本体の先頭の区間の内側の属性を出さずに読み進め、後ろの文の後ろの内側の doc コメント(fn f() {<改行>#![allow(unused)]<改行>let _x = 1;<改行>//! d<改行>})は 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\nm!(a,\n//! d\nb);\n//! e\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R456 マクロの呼び出しの括弧の中の内側の doc コメントを出さずに読み進め、その括弧の後ろの文の後ろの内側の doc コメント(fn f() {<改行>let _x = 1;<改行>m!(a,<改行>//! d<改行>b);<改行>//! e<改行>})は //! e の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub mod m {\nfn //! d\nf() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R457 inline の mod の項目の並びの中の項目のキーワードの直後の内側の doc コメント(pub mod m {<改行>fn //! d<改行>f() {}<改行>})は 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl CodebaseError {\npub fn f() //! d\n{}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R458 impl の本体の fn の見出しの中の、本体の { の直前の内側の doc コメント(impl CodebaseError {<改行>pub fn f() //! d<改行>{}<改行>})は 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: bool) {\nif !x {\nlet _y = 2;\n//! d\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R459 ! と識別子の後ろの { を macro_rules の本体と読まず、if の本体の文の後ろの内側の doc コメント(fn f(x: bool) {<改行>if !x {<改行>let _y = 2;<改行>//! d<改行>}<改行>})は 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn g() -> std::fs::File { loop {} }\nfn f() {\nlet _x = 1;\n//! d\n}\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 )" \
  'R460 ファイルの最後の字句(fn の本体の閉じ括弧)の直前の内側の doc コメント(pub fn g() -> std::fs::File { loop {} }<改行>fn f() {<改行>let _x = 1;<改行>//! d<改行>})は 読めない形(項目でない字句 )を出し、前の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n//! i\n/// o\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R461 fn の本体の文の後ろの内側の属性に続く内側の doc コメントが、同じ位置の外側の doc コメントより前にあるもの(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>//! i<改行>/// o<改行>let _y = 2;<改行>})は、内側の doc コメントを内側の属性と同じ並びと読み、内側の属性の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n//! i\n/// o\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R462 fn の本体の文の後ろの、外側の doc コメントを挟んだ内側の doc コメントと内側の属性(fn f() {<改行>let _x = 1;<改行>//! i<改行>/// o<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n//! i\n//! j\n/// o\n#![allow(dead_code)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:10: std::fs::File" \
  'R463 fn の本体の文の後ろの内側の属性に続く 2 つの内側の doc コメントの後ろの、外側の doc コメントを挟んだ内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>//! i<改行>//! j<改行>/// o<改行>#![allow(dead_code)]<改行>let _y = 2;<改行>})は、2 つの内側の doc コメントを前の並びと読み、2 つの内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n//! i\n//! j\n/// o\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: std::fs::File" \
  'R464 fn の本体の文の後ろの 2 つの内側の doc コメントと、外側の doc コメントを挟んだ内側の属性(fn f() {<改行>let _x = 1;<改行>//! i<改行>//! j<改行>/// o<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、最後の内側の doc コメントの行と内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n/*!\ni\n*/\n/// o\n#![allow(dead_code)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:11: std::fs::File" \
  'R465 fn の本体の文の後ろの内側の属性に続く複数行の内側のブロックの doc コメントの後ろの、外側の doc コメントを挟んだ内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>/*!<改行>i<改行>*/<改行>/// o<改行>#![allow(dead_code)]<改行>let _y = 2;<改行>})は、内側のブロックの doc コメントを前の並びと読み、2 つの内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n/*! i */ /** o */\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R466 fn の本体の文の後ろの内側の属性に続く、1 行に内側と外側の順に並べたブロックの doc コメント(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>/*! i */ /** o */<改行>let _y = 2;<改行>})は、内側のブロックの doc コメントを内側の属性と同じ並びと読み、内側の属性の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n//! i\n/// o\n/// p\n#![allow(dead_code)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:10: std::fs::File" \
  'R467 fn の本体の文の後ろの内側の属性に続く内側の doc コメントの後ろの、2 つの外側の doc コメントを挟んだ内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>//! i<改行>/// o<改行>/// p<改行>#![allow(dead_code)]<改行>let _y = 2;<改行>})は、内側の doc コメントを前の並びと読み、2 つの内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n/// o\n//! i\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R468 fn の本体の文の後ろの外側の doc コメントの後ろに続けて置いた内側の doc コメントと内側の属性(fn f() {<改行>let _x = 1;<改行>/// o<改行>//! i<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n/// o\n//! i\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R469 fn の本体の文の後ろの、外側の doc コメントを挟んだ内側の属性と内側の doc コメント(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>/// o<改行>//! i<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n//! i\n/// o\n//! j\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: std::fs::File" \
  'R470 fn の本体の文の後ろの内側の属性と内側の doc コメントの後ろの、外側の doc コメントを挟んだ内側の doc コメント(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>//! i<改行>/// o<改行>//! j<改行>let _y = 2;<改行>})は、内側の属性の行と外側の doc コメントの後ろの内側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n/** o */ /*! i */\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R471 fn の本体の文の後ろの内側の属性に続く、1 行に外側と内側の順に並べたブロックの doc コメント(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>/** o */ /*! i */<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、内側の属性の行とブロックの doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n//! i\n/// o\n#![allow(unused)]\nlet _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R472 fn の本体の先頭の内側の doc コメントの後ろの、外側の doc コメントを挟んだ内側の属性(fn f() {<改行>//! i<改行>/// o<改行>#![allow(unused)]<改行>let _x = 1;<改行>})は、内側の doc コメントを先頭の区間と読んで出さず、内側の属性の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n#![allow(unused)]\n//! i\n/// o\n#![allow(dead_code)]\nlet _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R473 fn の本体の先頭の内側の属性と内側の doc コメントの後ろの、外側の doc コメントを挟んだ内側の属性(fn f() {<改行>#![allow(unused)]<改行>//! i<改行>/// o<改行>#![allow(dead_code)]<改行>let _x = 1;<改行>})は、内側の属性と内側の doc コメントを先頭の区間と読んで出さず、後ろの内側の属性の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n/*! i */ /** o */ #![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R474 fn の本体の文の後ろの 1 行に、内側と外側の順に並べたブロックの doc コメントと内側の属性を置いたもの(fn f() {<改行>let _x = 1;<改行>/*! i */ /** o */ #![allow(unused)]<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、内側のブロックの doc コメントと内側の属性のそれぞれに 読めない形(項目でない字句 )を出し、同じ行が 2 件並ぶ。次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n//! i\n/// o\n//! j\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:9: std::fs::File" \
  'R475 fn の本体の文の後ろの、外側の doc コメントを挟んだ 2 つの内側の doc コメントと内側の属性(fn f() {<改行>let _x = 1;<改行>//! i<改行>/// o<改行>//! j<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、前の内側の doc コメントの行と、後ろの内側の doc コメントの行(内側の属性は同じ並び)に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n/// o\n//! i\n/// p\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: std::fs::File" \
  'R476 fn の本体の文の後ろの、2 つの外側の doc コメントに挟まれた内側の doc コメントと、その後ろの内側の属性(fn f() {<改行>let _x = 1;<改行>/// o<改行>//! i<改行>/// p<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、後ろの外側の doc コメントで並びが切れるので、内側の doc コメントの行と内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n/// o\n//! i\n/// p\n#![allow(unused)]\nlet _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R477 fn の本体の先頭の、2 つの外側の doc コメントに挟まれた内側の doc コメントと、その後ろの内側の属性(fn f() {<改行>/// o<改行>//! i<改行>/// p<改行>#![allow(unused)]<改行>let _x = 1;<改行>})は、前の外側の doc コメントで先頭の区間が終わり、後ろの外側の doc コメントで並びが切れるので、内側の doc コメントの行と内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n//! i\n/// o\n//! j\n/// p\n#![allow(dead_code)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:11: std::fs::File" \
  'R478 fn の本体の文の後ろの内側の属性に続く、内側と外側の順に 2 回並べた doc コメントの後ろの内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>//! i<改行>/// o<改行>//! j<改行>/// p<改行>#![allow(dead_code)]<改行>let _y = 2;<改行>})は、2 つの外側の doc コメントで並びが 3 つに切れるので、前の内側の属性の行と 2 つ目の内側の doc コメントの行と後ろの内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n/** o */ /*! i */ /** p */\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R479 fn の本体の文の後ろの 1 行に外側・内側・外側の順に並べたブロックの doc コメントと、次の行の内側の属性(fn f() {<改行>let _x = 1;<改行>/** o */ /*! i */ /** p */<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、後ろの外側の doc コメントで並びが切れるので、ブロックの doc コメントの行と内側の属性の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n/*! i */ /** o */ /*! j */\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R480 fn の本体の文の後ろの 1 行に内側・外側・内側の順に並べたブロックの doc コメントと、次の行の内側の属性(fn f() {<改行>let _x = 1;<改行>/*! i */ /** o */ /*! j */<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、2 つの内側のブロックの doc コメントのそれぞれに 読めない形(項目でない字句 )を出し、同じ行が 2 件並ぶ。内側の属性は後ろの内側のブロックの doc コメントと同じ並びと読んで出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n//! i\n//! j\n/// o\n//! k\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:10: std::fs::File" \
  'R481 fn の本体の文の後ろの 2 つ続く内側の doc コメントの後ろの、外側の doc コメントを挟んだ内側の doc コメントと内側の属性(fn f() {<改行>let _x = 1;<改行>//! i<改行>//! j<改行>/// o<改行>//! k<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、前の 2 つの内側の doc コメントの最後のものの行と、後ろの内側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n//! i\n/// o\n//! j\n#![allow(unused)]\nlet _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R482 fn の本体の先頭の内側の doc コメントの後ろの、外側の doc コメントを挟んだ内側の doc コメントと内側の属性(fn f() {<改行>//! i<改行>/// o<改行>//! j<改行>#![allow(unused)]<改行>let _x = 1;<改行>})は、前の内側の doc コメントを先頭の区間と読んで出さず、後ろの内側の doc コメントの行にだけ 読めない形(項目でない字句 )を出し(内側の属性は同じ並び)、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n/// a\n#![allow(dead_code)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'fn f() {\nlet _x = 1;\n#![allow(unused)]\n#![allow(dead_code)]\n}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File"$'\n'"$r2:3: 読めない形(項目でない字句 )" \
  'R483 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、前のファイルの位置ごとの doc コメントの並びを次のファイルへ持ち越さず、r1 の外側の doc コメントを挟んだ 2 つの内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>/// a<改行>#![allow(dead_code)]<改行>let _y = 2;<改行>}<改行>pub fn g() -> std::fs::File { loop {} })はそれぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出し、r1 の外側の doc コメントと同じ位置にある r2 の 2 つ目の内側の属性(fn f() {<改行>let _x = 1;<改行>#![allow(unused)]<改行>#![allow(dead_code)]<改行>})は前の内側の属性と同じ並びと読み、最初の内側の属性の行にだけ 読めない形(項目でない字句 )を出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'fn f()\n//! i\n/// o\n//! j\n{}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R484 fn の見出しの中の、本体の { の直前に内側・外側・内側の順に並べた doc コメント(fn f()<改行>//! i<改行>/// o<改行>//! j<改行>{})は、外側の doc コメントで並びを切って新しい並びを始めるので、最初の内側の doc コメントの行と外側の doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n//! i\n/// o\n//! j\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R485 fn の本体の文と文のあいだに内側・外側・内側の順に並べた doc コメント(fn f() {<改行>let _x = 1;<改行>//! i<改行>/// o<改行>//! j<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、2 つの内側の doc コメントのそれぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\n/*! i\n*/ /** o */ /*! j\nk */\n#![allow(unused)]\nlet _y = 2;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:9: std::fs::File" \
  'R486 fn の本体の文の後ろの、次の行まで続く内側のブロックの doc コメントと、その閉じの後ろに外側・内側の順に並べた、次の行まで続くブロックの doc コメントと内側の属性(fn f() {<改行>let _x = 1;<改行>/*! i<改行>*/ /** o */ /*! j<改行>k */<改行>#![allow(unused)]<改行>let _y = 2;<改行>})は、外側の doc コメントで並びが切れるので、2 つの内側のブロックの doc コメントのそれぞれの閉じの行でなく始まりの行に 読めない形(項目でない字句 )を出し(内側の属性は後ろの内側のブロックの doc コメントと同じ並び)、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '\357\273\277pub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File" \
  'R487 ファイルの先頭の BOM(\357\273\277)は外して読み、BOM を語にくっつけた 読めない形(項目でない字句 \357\273\277pub)を出さずに、その後ろの pub fn g() -> std::fs::File { loop {} } の std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!\n[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: std::fs::File" \
  'R488 1 行目の #! の後ろに改行を挟んで [ が続くもの(#!<改行>[allow(unused)])は rustc と同じく内側の属性と読み、読めない形(shebang)も 読めない形(項目でない字句 [)も出さずに、次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!\r\n[allow(unused)]\r\npub fn g() -> std::fs::File { loop {} }\r\n' | place_case || exit 1
run_case deny "$r1:3: std::fs::File" \
  'R489 改行が CRLF でも、1 行目の #! の後ろに改行を挟んで [ が続くもの(#!<CRLF>[allow(unused)])は内側の属性と読み、読めない形(shebang)も 読めない形(項目でない字句 [)も出さずに、次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!/* c */[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: std::fs::File" \
  'R490 1 行目の #! と [ の間に通常のブロックコメントを挟んだもの(#!/* c */[allow(unused)])は rustc と同じく内側の属性と読み、読めない形(shebang)を出さずに次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!/**/[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: std::fs::File" \
  'R491 1 行目の #! と [ の間に中身の無いブロックコメント(#!/**/[allow(unused)]。doc コメントでない)を挟んだものは内側の属性と読み、読めない形(shebang)を出さずに次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!// c\n[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: std::fs::File" \
  'R492 1 行目の #! の後ろの通常の行コメントと改行を挟んで [ が続くもの(#!// c<改行>[allow(unused)])は内側の属性と読み、読めない形(shebang)も 読めない形(項目でない字句 [)も出さずに、次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!//// c\n[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: std::fs::File" \
  'R493 1 行目の #! の後ろの 4 本の / の行コメント(doc コメントでない)と改行を挟んで [ が続くもの(#!//// c<改行>[allow(unused)])は内側の属性と読み、読めない形(shebang)も 読めない形(項目でない字句 [)も出さずに、次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!/*\n*/[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: std::fs::File" \
  'R494 1 行目の #! の後ろで開いて次の行で閉じる通常のブロックコメントを挟んで [ が続くもの(#!/*<改行>*/[allow(unused)])は内側の属性と読み、コメントの閉じの * と / を字句と読まず、読めない形(shebang)も 読めない形(項目でない字句 *)なども出さずに、次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!/***/[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: std::fs::File" \
  'R495 1 行目の #! と [ の間に * が 3 つのブロックコメント(#!/***/[allow(unused)]。doc コメントでない)を挟んだものは内側の属性と読み、読めない形(shebang)を出さずに次の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '\357\273\277\357\273\277pub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 $(printf '\357\273\277')pub)" \
  'R496 ファイルの先頭に BOM が 2 つ並ぶもの(rustc は受け付けない)は先頭の 1 つだけを外し、残る BOM をくっつけた語を 読めない形(項目でない字句 \357\273\277pub)で出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '\357\273\277#!/x "\npub fn g() -> std::fs::File { loop {} }\n// "\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)"$'\n'"$r1:2: std::fs::File" \
  'R497 ファイルの先頭の BOM を外した後ろの 1 行目の shebang(\357\273\277#!/x ")は 読めない形(shebang)だけを出し、その中の " を文字列の開きと読まずに次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!/usr/bin/env x\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)" \
  'R498 shebang の行(#!/usr/bin/env x)だけのファイルは、1 行目に 読めない形(shebang)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)" \
  'R499 #! だけで改行も無いファイルは、後ろに字句が無いまま終わっても 1 行目に 読めない形(shebang)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)"$'\n'"$r1:2: std::fs::File" \
  'R500 1 行目の #! の後ろに改行を挟んで [ でない字句が続くもの(#!<改行>pub fn g() -> std::fs::File { loop {} })は 1 行目を shebang と読み、1 行目に 読めない形(shebang)を出して、2 行目を捨てずに -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!/// d\n[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)"$'\n'"$r1:2: 読めない形(項目でない字句 [)"$'\n'"$r1:3: std::fs::File" \
  'R501 1 行目の #! の直後の外側の行の doc コメント(#!/// d<改行>[allow(unused)])は rustc と同じく 1 行目を shebang と読ませ、1 行目に 読めない形(shebang)を、次の行の [ に 読めない形(項目でない字句 [)を出し、その次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!//! d\n[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)"$'\n'"$r1:2: 読めない形(項目でない字句 [)"$'\n'"$r1:3: std::fs::File" \
  'R502 1 行目の #! の直後の内側の行の doc コメント(#!//! d<改行>[allow(unused)])は rustc と同じく 1 行目を shebang と読ませ、1 行目に 読めない形(shebang)を、次の行の [ に 読めない形(項目でない字句 [)を出し、その次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!/** d */[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)"$'\n'"$r1:2: std::fs::File" \
  'R503 1 行目の #! と [ の間の外側のブロックの doc コメント(#!/** d */[allow(unused)])は rustc と同じく 1 行目を shebang と読ませ、1 行目に 読めない形(shebang)だけを出して行の残りを読まず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!/*! d */[allow(unused)]\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)"$'\n'"$r1:2: std::fs::File" \
  'R504 1 行目の #! と [ の間の内側のブロックの doc コメント(#!/*! d */[allow(unused)])は rustc と同じく 1 行目を shebang と読ませ、1 行目に 読めない形(shebang)だけを出して行の残りを読まず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() {}\n\357\273\277pub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 $(printf '\357\273\277')pub)" \
  'R505 2 行目の先頭の BOM(rustc は受け付けない)は外さず、BOM をくっつけた語を 読めない形(項目でない字句 \357\273\277pub)で出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'pub fn g() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
run_case deny "$r1:1: 読めない形(shebang)"$'\n'"$r2:1: std::fs::File" \
  'R506 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、#! だけの r1 で shebang かを決めずに終わった状態を r2 へ持ち越さず、r1 の 1 行目に 読めない形(shebang)を出し、r2 の 1 行目の -> std::fs::File を出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf '#!\n// c\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)" \
  'R507 1 行目の #! の後ろに改行と通常の行コメントだけが続いて終わるファイル(#!<改行>// c)は、ファイルの終わりで 1 行目を shebang と決め、読めない形(shebang)を最後の行でなく 1 行目に出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#!\n\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(shebang)"$'\n'"$r1:3: std::fs::File" \
  'R508 1 行目の #! の後ろに空の行を挟んで 3 行目で [ でない字句が続くもの(#!<改行><改行>pub fn g() -> std::fs::File { loop {} })は 3 行目で 1 行目を shebang と決め、1 行目に 読めない形(shebang)を出して、3 行目を捨てずに -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub \357\273\277fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 File)"$'\n'\
"$r1:1: 読めない形(項目でない字句 fs)"$'\n'"$r1:1: 読めない形(項目でない字句 g)"$'\n'"$r1:1: 読めない形(項目でない字句 std)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:1: 読めない形(項目でない字句 $(printf '\357\273\277')fn)" \
  'R509 1 行目の途中の BOM(pub \357\273\277fn g() -> std::fs::File { loop {} })は外さず、BOM をくっつけた語(\357\273\277fn)と、その後ろの字句(対の取れた括弧は開きだけで、中は読まない)を 読めない形(項目でない字句 )で出し、-> std::fs::File を出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//! d\n#[a]\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R510 項目の後ろの内側の doc コメントと属性で終わるファイル(fn f() {}<改行>//! d<改行>#[a])は、最後の属性の行ではなく、最初の場違いなまとまり(内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//! d\n#[a]\nfn g() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R525 項目の後ろの内側の doc コメントと属性の後ろに項目が続く形(fn f() {}<改行>//! d<改行>#[a]<改行>fn g() {})は、属性で並びが終わるときと同じく、最初の場違いなまとまり(内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n#![a]\n#[b]\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R511 項目の後ろの内側の属性と属性で終わるファイル(fn f() {}<改行>#![a]<改行>#[b])は、最後の属性の行ではなく、最初の場違いなもの(内側の属性)の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn g() {}\npub\n//! d\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R512 項目の後ろの可視性の次の行の内側の doc コメントで終わるファイル(fn g() {}<改行>pub<改行>//! d)は、doc コメントのときと同じく、可視性の行ではなく、最初の場違いなまとまり(内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn g() {}\npub /// a\nunsafe /// b\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R513 項目の後ろの可視性の後ろと修飾子の後ろの 2 つの doc コメントで終わるファイル(fn g() {}<改行>pub /// a<改行>unsafe /// b)は、後ろに項目が続くときと同じく、最後の doc コメントの行ではなく、最初の場違いなまとまり(可視性の後ろの doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\n//! d\n#[a]\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R514 項目の後ろの内側の doc コメントと属性で終わる inline の mod の本体(mod m {<改行>fn f() {}<改行>//! d<改行>#[a]<改行>})は、最後の属性の行ではなく、最初の場違いなまとまり(内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\npub\n}\n/// x\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R515 項目の後ろの可視性で終わる inline の mod の本体(mod m {<改行>fn f() {}<改行>pub<改行>})は、本体の閉じ括弧より後ろの doc コメント(}<改行>/// x<改行>pub fn g() -> std::fs::File { loop {} })を見ずに可視性の行に 読めない形(項目でない字句 )を出し、その doc コメントの後ろの -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n#[a]\n/// b\n//! c\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )" \
  'R516 項目の後ろの属性と doc コメントと内側の doc コメントで終わるファイル(fn f() {}<改行>#[a]<改行>/// b<改行>//! c)は、属性と doc コメントの行ではなく、最初の場違いなまとまり(内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//! a\n/// b\n//! c\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R517 項目の後ろの、doc コメントを挟んだ 2 つの内側の doc コメントで終わるファイル(fn f() {}<改行>//! a<改行>/// b<改行>//! c)は、doc コメントの行ではなく、最初の場違いなまとまり(前の内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n//! a\n/// b\n//! c\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R518 本体の先頭の内側の doc コメントの後ろに doc コメントと内側の doc コメントが続いて終わる inline の mod の本体(mod m {<改行>//! a<改行>/// b<改行>//! c<改行>})は、doc コメントの行ではなく、最初の場違いなまとまり(後ろの内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// a\n//! b\n/// c\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R519 可視性の後ろの doc コメントと内側の doc コメントと doc コメント(pub /// a<改行>//! b<改行>/// c<改行>fn f() {})は、最後の doc コメントの行ではなく、最初の場違いなまとまり(前の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub //! a\n/// b\n//! c\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )" \
  'R520 可視性の後ろの内側の doc コメントと doc コメントと内側の doc コメント(pub //! a<改行>/// b<改行>//! c<改行>fn f() {})は、doc コメントの行ではなく、最初の場違いなまとまり(前の内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n//! a\n//! b\n/// c\n//! d\nfn g() {}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R521 項目の後ろの 2 行続く内側の doc コメントと doc コメントと内側の doc コメントの後ろに項目が続く形(fn f() {}<改行>//! a<改行>//! b<改行>/// c<改行>//! d<改行>fn g() {})は、最後の内側の doc コメントの行ではなく、最初の場違いなまとまり(前の 2 行続く内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '//! a\n/// b\n//! c\n/// d\n//! e\nfn g() {}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R522 並びの先頭の内側の doc コメントの後ろに doc コメントと内側の doc コメントが 2 回ずつ交互に続く形(//! a<改行>/// b<改行>//! c<改行>/// d<改行>//! e<改行>fn g() {})は、最後の内側の doc コメントの行ではなく、最初の場違いなまとまり(2 つ目の内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub /// a\n/// b\n//! c\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R523 可視性の後ろの 2 行続く doc コメントと内側の doc コメント(pub /// a<改行>/// b<改行>//! c<改行>fn f() {})は、最初の場違いなまとまり(2 行続く doc コメント)の、最初の行ではなく最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub //! a\n//! b\n/// c\nfn f() {}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R524 可視性の後ろの 2 行続く内側の doc コメントと doc コメント(pub //! a<改行>//! b<改行>/// c<改行>fn f() {})は、最初の場違いなまとまり(2 行続く内側の doc コメント)の、最初の行ではなく最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[a]\n//! b\n#[c]\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R526 並びの先頭の属性と内側の doc コメントと属性で終わるファイル(#[a]<改行>//! b<改行>#[c])は、最後の属性の行ではなく、最初の場違いなまとまり(属性の後ろの内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n#[a]\n//! b\n#[c]\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R527 本体の先頭の属性と内側の doc コメントと属性で終わる inline の mod の本体(mod m {<改行>#[a]<改行>//! b<改行>#[c]<改行>})は、最後の属性の行ではなく、最初の場違いなまとまり(属性の後ろの内側の doc コメント)の最後の行にだけ 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn /// d\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R528 項目の見出しの中のキーワードの直後の外側の doc コメント(fn /// d<改行>f() {})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\npub /// d\na: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R529 構造体のフィールドの可視性の直後の外側の doc コメント(pub struct S {<改行>pub /// d<改行>a: String,<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\nconst\n/// d\nX: u8 = 0;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R530 ファイルの先頭でない項目の見出しの中のキーワードの直後の外側の doc コメント(fn f() {}<改行>const<改行>/// d<改行>X: u8 = 0;)は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn\n/// d\nf() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R531 inline の mod の本体の先頭の項目の見出しの中のキーワードの直後の外側の doc コメント(mod m {<改行>fn<改行>/// d<改行>f() {}<改行>})は、その行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\nstatic\n/// d\nX: u8 = 0;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R532 inline の mod の本体の先頭でない項目の見出しの中のキーワードの直後の外側の doc コメント(mod m {<改行>fn f() {}<改行>static<改行>/// d<改行>X: u8 = 0;<改行>})は、その行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f()\n/// d\n{}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R533 fn の見出しの中の、本体の { の直前の外側の doc コメント(fn f()<改行>/// d<改行>{})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const X: u8 = 0\n/// d\n;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R534 const の見出しの中の、終わりの ; の直前の外側の doc コメント(const X: u8 = 0<改行>/// d<改行>;)は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern "C"\n/// d\n{\nfn f();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R535 extern のブロックの、本体の { の直前の外側の doc コメント(unsafe extern "C"<改行>/// d<改行>{<改行>fn f();<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern\n/// d\n"C" {\nfn f();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R536 extern のブロックの、extern と ABI の文字列のあいだの外側の doc コメント(unsafe extern<改行>/// d<改行>"C" {<改行>fn f();<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'm\n/// d\n! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R537 項目の位置のマクロのパスと ! のあいだの外側の doc コメント(m<改行>/// d<改行>! {})は、パスの行の 読めない形(項目の位置のマクロ)に加えて、doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'default\n/// d\n::x! {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R538 項目の位置のマクロのパスの段のあいだの外側の doc コメント(default<改行>/// d<改行>::x! {})は、パスの最初の段の行の 読めない形(項目の位置のマクロ)に加えて、doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n/// a\n/// b\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R539 項目の見出しの中の 2 行続く外側の doc コメント(fn<改行>/// a<改行>/// b<改行>f() {})は、最初の場違いなまとまり(2 行続く外側の doc コメント)の、最初の行ではなく最後の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n/// a\n//! b\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R540 項目の見出しの中の外側の doc コメントの後ろの内側の doc コメント(fn<改行>/// a<改行>//! b<改行>f() {})は、外側の doc コメントから始まる 1 つの並びと読み、外側の doc コメントの行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n//! a\n/// b\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R541 項目の見出しの中の内側の doc コメントの後ろの外側の doc コメント(fn<改行>//! a<改行>/// b<改行>f() {})は、外側の doc コメントで並びを切って新しい並びを始めるので、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T>() where\n/// d\nT: Copy {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R542 fn の where 句の中の外側の doc コメント(fn f<T>() where<改行>/// d<改行>T: Copy {}。rustc 1.97.0 は feature gate(E0658)で拒む)は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\npub(crate)\n/// d\na: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R543 構造体のフィールドの pub(crate) の直後の外側の doc コメント(pub struct S {<改行>pub(crate)<改行>/// d<改行>a: String,<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\npub(in\n/// d\ncrate) a: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R544 構造体のフィールドの可視性の括弧の中の外側の doc コメント(pub struct S {<改行>pub(in<改行>/// d<改行>crate) a: String,<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S(pub\n/// d\nString);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R545 タプル struct のフィールドの可視性の直後の外側の doc コメント(pub struct S(pub<改行>/// d<改行>String);)は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub enum E {\nV {\npub\n/// d\na: String,\n},\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R546 enum のバリアントのフィールドの可視性の直後の外側の doc コメント(pub enum E {<改行>V {<改行>pub<改行>/// d<改行>a: String,<改行>},<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\npub struct S {\npub a: String,\npub\n/// d\nb: String,\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:10: std::fs::File" \
  'R547 inline の mod の本体の構造体の 2 つ目のフィールドの可視性の直後の外側の doc コメント(mod m {<改行>fn f() {}<改行>pub struct S {<改行>pub a: String,<改行>pub<改行>/// d<改行>b: String,<改行>}<改行>})は、その行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nstruct S {\npub\n/// d\na: String,\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R548 fn の本体の中の構造体のフィールドの可視性の直後の外側の doc コメント(fn f() {<改行>struct S {<改行>pub<改行>/// d<改行>a: String,<改行>}<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\npub\n/// d\nfn h() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R549 fn の本体の中の項目の可視性の直後の外側の doc コメント(fn f() {<改行>pub<改行>/// d<改行>fn h() {}<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\npub\n/// d\n(crate) a: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R550 構造体のフィールドの pub と可視性の括弧のあいだの外側の doc コメント(pub struct S {<改行>pub<改行>/// d<改行>(crate) a: String,<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(in\n#[a]\ncrate) fn f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R551 項目の可視性の括弧の中の外側の属性(pub(in<改行>#[a]<改行>crate) fn f() {})は、# の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(in\n#![a]\ncrate) fn f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R552 項目の可視性の括弧の中の内側の属性(pub(in<改行>#![a]<改行>crate) fn f() {})は、# の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\npub(in\n#[a]\ncrate) fn h() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R553 inline の mod の本体の先頭でない項目の可視性の括弧の中の外側の属性(mod m {<改行>fn f() {}<改行>pub(in<改行>#[a]<改行>crate) fn h() {}<改行>})は、# の行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\npub(in\n#[a]\ncrate)\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R554 括弧の中に外側の属性を置いた可視性で終わるファイル(fn f() {}<改行>pub(in<改行>#[a]<改行>crate))は、並びの最後の字句の行ではなく、最初の場違いなもの(可視性の括弧の中の外側の属性)の行にだけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\npub(in\n#[a]\ncrate)\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R555 括弧の中に外側の属性を置いた可視性で終わる inline の mod の本体(mod m {<改行>pub(in<改行>#[a]<改行>crate)<改行>})は、並びの最後の字句の行ではなく、最初の場違いなもの(可視性の括弧の中の外側の属性)の行にだけ 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(in\n/// d\n#[a] crate) fn f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R556 項目の可視性の括弧の中の外側の doc コメントの後ろの外側の属性(pub(in<改行>/// d<改行>#[a] crate) fn f() {})は、doc コメントの行ではなく、最初の場違いなまとまり(続く外側の doc コメントと外側の属性)の最後のもの(属性)の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub\n#[a]\nfn f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 #)"$'\n'"$r1:2: 読めない形(項目でない字句 [)"$'\n'"$r1:4: std::fs::File" \
  'R557 可視性の直後の外側の属性(pub<改行>#[a]<改行>fn f() {})は、# を項目のキーワードの位置の字句と読んで # と [ を項目でない字句として出し、可視性の括弧の中の属性としては重ねて出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S #[a]\n/// d\npub fn g() {}\n' | place_case || exit 1
run_case deny "$r1:1: a"$'\n'"$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: fn"$'\n'"$r1:3: g" \
  'R558 本体を持たない項目の見出しの終わりを探すあいだの、後ろの項目の可視性の前の外側の doc コメント(pub struct S #[a]<改行>/// d<改行>pub fn g() {})は、終わらない項目と、名前の後ろの属性の中の a と、見出しとして照らした fn と g に加えて、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const X: bool = 1 < 2;\nfn\n/// d\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R559 対の > が無い < を置いた項目の後ろの項目の見出しの中の外側の doc コメント(const X: bool = 1 < 2;<改行>fn<改行>/// d<改行>f() {})は、< より後ろを <…> の中と読まず、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T\n/// d\n>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R560 型引数の並びを閉じる > の直前の外側の doc コメント(fn f<T<改行>/// d<改行>>() {})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f\n/// d\n<T>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R561 型引数の並びを開く < の直前の外側の doc コメント(fn f<改行>/// d<改行><T>() {})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\npub a: String,\npub(in\n/// d\ncrate) b: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R562 構造体の 2 つ目のフィールドの可視性の括弧の中の外側の doc コメント(pub struct S {<改行>pub a: String,<改行>pub(in<改行>/// d<改行>crate) b: String,<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\npub struct S {\npub(in\n/// d\ncrate) a: String,\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R563 inline の mod の本体の構造体のフィールドの可視性の括弧の中の外側の doc コメント(mod m {<改行>pub struct S {<改行>pub(in<改行>/// d<改行>crate) a: String,<改行>}<改行>})は、その行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl CodebaseError {\nfn\n/// d\nf() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R564 impl の本体の項目の見出しの中のキーワードの直後の外側の doc コメント(impl CodebaseError {<改行>fn<改行>/// d<改行>f() {}<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait T {\nfn\n/// d\nf();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R565 trait の本体の項目の見出しの中のキーワードの直後の外側の doc コメント(trait T {<改行>fn<改行>/// d<改行>f();<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'unsafe extern "C" {\nfn\n/// d\nf();\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R566 extern のブロックの本体の項目の見出しの中のキーワードの直後の外側の doc コメント(unsafe extern "C" {<改行>fn<改行>/// d<改行>f();<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n#[a]\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R567 項目の見出しの中のキーワードの直後の外側の属性(fn<改行>#[a]<改行>f() {})は、# の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\nconst\n#[a]\nX: u8 = 0;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R568 ファイルの先頭でない項目の見出しの中のキーワードの直後の外側の属性(fn f() {}<改行>const<改行>#[a]<改行>X: u8 = 0;)は、# の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn\n#[a]\nf() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R569 inline の mod の本体の先頭の項目の見出しの中のキーワードの直後の外側の属性(mod m {<改行>fn<改行>#[a]<改行>f() {}<改行>})は、# の行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f() {}\nstatic\n#[a]\nX: u8 = 0;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R570 inline の mod の本体の先頭でない項目の見出しの中のキーワードの直後の外側の属性(mod m {<改行>fn f() {}<改行>static<改行>#[a]<改行>X: u8 = 0;<改行>})は、# の行に 読めない形(項目でない字句 )を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S {\npub\n#[a]\na: std::fs::File,\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:3: a"$'\n'"$r1:4: std::fs::File" \
  'R571 照らす構造体のフィールドの可視性の直後の外側の属性(pub struct S {<改行>pub<改行>#[a]<改行>a: std::fs::File,<改行>})は、# の行に 読めない形(項目でない字句 )を出し、フィールドとして照らす属性の中の名前 a とフィールドの型の std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\npub(in\n#[a]\ncrate) a: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R572 照らさない構造体のフィールドの可視性の括弧の中の外側の属性(struct S {<改行>pub(in<改行>#[a]<改行>crate) a: u8,<改行>})は、# の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\npub\n#[a]\nfn h() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R573 fn の本体の中の項目の可視性の直後の外側の属性(fn f() {<改行>pub<改行>#[a]<改行>fn h() {}<改行>})は、# の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n#[a]\n//! b\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R574 項目の見出しの中の外側の属性の後ろの内側の doc コメント(fn<改行>#[a]<改行>//! b<改行>f() {})は、外側の属性から始まる 1 つの並びと読み、# の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n//! a\n#[b]\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R575 項目の見出しの中の内側の doc コメントの後ろの外側の属性(fn<改行>//! a<改行>#[b]<改行>f() {})は、外側の属性で並びを切って新しい並びを始めるので、内側の doc コメントの行と # の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n/// a\n#[b]\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R576 項目の見出しの中の外側の doc コメントの後ろの外側の属性(fn<改行>/// a<改行>#[b]<改行>f() {})は、続く外側の doc コメントと外側の属性を 1 つのまとまりと読み、doc コメントの行ではなく、最初の場違いなまとまりの最後のもの(属性)の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n#[a]\n#![b]\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R577 項目の見出しの中の外側の属性の後ろの内側の属性(fn<改行>#[a]<改行>#![b]<改行>f() {})は、外側の属性から始まる 1 つの並びと読み、外側の属性の # の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const X: u8 =\n/// d\n2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R578 const の = より後ろの式の位置の外側の doc コメント(const X: u8 =<改行>/// d<改行>2;。rustc 1.97.0 は feature gate(E0658)で拒む)は、= より後ろでも出し、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn #[a] #[b] f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R579 項目の見出しの中の 1 行に続く 2 つの外側の属性(fn #[a] #[b] f() {})は、1 つのまとまりと読み、同じ行に重ねず、最初の場違いなまとまりの最後のものの行に 1 件だけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn /** a */ #[b] f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R580 項目の見出しの中の 1 行に続く外側の doc コメントと外側の属性(fn /** a */ #[b] f() {})は、1 つのまとまりと読み、同じ行に重ねず、最初の場違いなまとまりの最後のものの行に 1 件だけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n#[a]\n/// b\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R581 項目の見出しの中の外側の属性の後ろの外側の doc コメント(fn<改行>#[a]<改行>/// b<改行>f() {})は、1 つのまとまりと読み、# の行ではなく、最初の場違いなまとまりの最後のもの(doc コメント)の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\npub /** a */ #[b] a: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R582 構造体のフィールドの可視性の直後の 1 行に続く外側の doc コメントと外側の属性(struct S {<改行>pub /** a */ #[b] a: String,<改行>})は、1 つのまとまりと読み、同じ行に重ねず、最初の場違いなまとまりの最後のものの行に 1 件だけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\npub\n#[a]\n/// b\na: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R583 構造体のフィールドの可視性の直後の外側の属性の後ろの外側の doc コメント(struct S {<改行>pub<改行>#[a]<改行>/// b<改行>a: String,<改行>})は、1 つのまとまりと読み、# の行ではなく、最初の場違いなまとまりの最後のもの(doc コメント)の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\npub(in #[a] #[b] crate) a: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R584 構造体のフィールドの可視性の括弧の中の 1 行に続く 2 つの外側の属性(struct S {<改行>pub(in #[a] #[b] crate) a: String,<改行>})は、1 つのまとまりと読み、同じ行に重ねず、最初の場違いなまとまりの最後のものの行に 1 件だけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\npub(in\n/// a\n#[b]\ncrate) a: String,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R585 構造体のフィールドの可視性の括弧の中の外側の doc コメントの後ろの外側の属性(struct S {<改行>pub(in<改行>/// a<改行>#[b]<改行>crate) a: String,<改行>})は、1 つのまとまりと読み、doc コメントの行ではなく、最初の場違いなまとまりの最後のもの(属性)の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(in /** a */ #[b] crate) fn f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R586 項目の可視性の括弧の中の 1 行に続く外側の doc コメントと外側の属性(pub(in /** a */ #[b] crate) fn f() {})は、1 つのまとまりと読み、同じ行に重ねず、最初の場違いなまとまりの最後のものの行に 1 件だけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(in\n#[a]\n/// b\ncrate) fn f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R587 項目の可視性の括弧の中の外側の属性の後ろの外側の doc コメント(pub(in<改行>#[a]<改行>/// b<改行>crate) fn f() {})は、1 つのまとまりと読み、# の行ではなく、最初の場違いなまとまりの最後のもの(doc コメント)の行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\nfn h()\n#[allow(unused)]\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(終わらない項目)"$'\n'"$r1:3: 読めない形(項目でない字句 )" \
  'R588 本体を持たない項目の見出しの中の外側の属性で終わるファイル(fn f() {}<改行>fn h()<改行>#[allow(unused)])は、終わらない項目に加えて、字句の列の終わりで閉じた外側の属性のまとまりの # の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\nfn h()\n#[allow(unused)]\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'fn a() {}\nfn b() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r1:2: 読めない形(終わらない項目)"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r2:3: std::fs::File" \
  'R589 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の見出しの中の外側の属性で終わるまとまり(fn f() {}<改行>fn h()<改行>#[allow(unused)])を r2 へ持ち越さず、r1 の終わらない項目と # の行の 読めない形(項目でない字句 )に加えて、r2(fn a() {}<改行>fn b() {}<改行>pub fn g() -> std::fs::File { loop {} })には -> std::fs::File だけを出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'const F: fn(u8) = |x| { let _ = x; };\nfn\n#[allow(unused)]\nf() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R590 const の = より後ろを読んだ後ろの項目の見出しの中の外側の属性(const F: fn(u8) = |x| { let _ = x; };<改行>fn<改行>#[allow(unused)]<改行>f() {})は、= より後ろを次の項目へ持ち越さず、# の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T: Iterator<Item = u8>>()\n#[allow(unused)]\n{}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R591 <…> の中に = を置いた fn の、本体の { の直前の外側の属性(fn f<T: Iterator<Item = u8>>()<改行>#[allow(unused)]<改行>{})は、<…> の中の = を見出しの = と読まず、# の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(_: Q<{ let x = 1; x }>)\n#[allow(unused)]\n{}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R592 引数の括弧の中に = を置いた fn の、本体の { の直前の外側の属性(fn f(_: Q<{ let x = 1; x }>)<改行>#[allow(unused)]<改行>{})は、括弧の中の = を見出しの = と読まず、# の行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(in\n/// a\n#![allow(unused)]\ncrate) fn f() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R593 項目の可視性の括弧の中の外側の doc コメントの後ろの内側の属性(pub(in<改行>/// a<改行>#![allow(unused)]<改行>crate) fn f() {})は、外側の doc コメントから始まる場違いなまとまりの、# の行ではなく doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const F: fn(u8) = |/// d\n#[allow(unused)] x| { let _ = x; };\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:3: std::fs::File" \
  'R594 const の = より後ろのクロージャの引数の、外側の doc コメントの後ろの外側の属性(const F: fn(u8) = |/// d<改行>#[allow(unused)] x| { let _ = x; };)は、= より後ろの外側の属性でまとまりを延ばさず、# の行ではなく doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const X: u8 =\n/// d\n#[allow(unused)]\n0;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R595 const の = より後ろの式の位置の、外側の doc コメントの後ろの外側の属性(const X: u8 =<改行>/// d<改行>#[allow(unused)]<改行>0;。rustc 1.97.0 は feature gate(E0658)で拒む)は、= より後ろの外側の属性でまとまりを延ばさず、# の行ではなく doc コメントの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf ';\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: std::fs::File" \
  'R596 ファイルの項目の並びの先頭の、項目の位置の ;(;)は項目と読まず、その行に 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: std::fs::File" \
  'R597 項目の後ろの、並びの先頭でない項目の位置の ;(fn f() {}<改行>;)も、; の行に 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {};\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: std::fs::File" \
  'R598 fn の本体の閉じの後ろの ;(fn f() {};)は fn の終わりと読まず、その行に 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub ;\npub\n;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: std::fs::File" \
  'R599 可視性の後ろの ;(pub ;<改行>pub<改行>;)は、pub の行ではなく ; の行に 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\n;\nfn f() {}\n;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: std::fs::File" \
  'R600 inline の mod の本体の項目の並びの、先頭と先頭でない位置の ;(mod m {<改行>;<改行>fn f() {}<改行>;<改行>})も、それぞれの ; の行に 読めない形(項目でない字句 ;)を出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {};;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: std::fs::File" \
  'R601 1 行に続く 2 つの ;(fn f() {};;)は 1 件にまとめず、その行に 読めない形(項目でない字句 ;)を 2 回出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'extern "C";\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: std::fs::File" \
  'R602 ABI の文字列の後ろの ;(extern "C";)は、extern を ABI の文字列ごと修飾子として飛ばした後ろの ; と読み、その行に 読めない形(項目でない字句 ;)を 1 行だけ出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl String {\n;\n;\nfn f() {}\n}\ntrait T {\n;\nfn g();\n}\nunsafe extern "C" { ;\nfn h();\n;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:10: 読めない形(項目でない字句 ;)"$'\n'"$r1:12: 読めない形(項目でない字句 ;)"$'\n'"$r1:14: std::fs::File" \
  'R603 impl・trait・extern のブロックの本体の項目の並びの ;(impl String {<改行>;<改行>;<改行>fn f() {}<改行>}<改行>trait T {<改行>;<改行>fn g();<改行>}<改行>unsafe extern "C" { ;<改行>fn h();<改行>;<改行>})も、並びの最初の 1 つだけでなく、それぞれの ; の行に 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[allow(unused)]\n;\n/// d\n;\nunsafe ;\nasync ;\ndefault ;\nsafe ;\nconst unsafe ;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:10: std::fs::File" \
  'R604 外側の属性・外側の doc コメント・修飾子の後ろの ;(#[allow(unused)]<改行>;<改行>/// d<改行>;<改行>unsafe ;<改行>async ;<改行>default ;<改行>safe ;<改行>const unsafe ;)は、属性・doc コメントの行ではなく ; の行に 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S;;\nstruct T(u8);;\nconst X: u8 = 0;;\nstatic Y: u8 = 0;;\ntype A = String;;\nuse std::fs;;\nextern crate core;;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: std::fs::File" \
  'R605 ; で終わる項目の後ろの 2 つ目の ;(struct S;;<改行>struct T(u8);;<改行>const X: u8 = 0;;<改行>static Y: u8 = 0;;<改行>type A = String;;<改行>use std::fs;;<改行>extern crate core;;)は、1 つ目だけを項目の終わりと読み、それぞれの行に 読めない形(項目でない字句 ;)を 1 行出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {};\nunion U { a: u8 };\nenum E {};\ntrait T {};\nmod m {};\nimpl String {};\nunsafe extern "C" {};\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: std::fs::File" \
  'R606 本体の閉じの後ろの ;(struct S {};<改行>union U { a: u8 };<改行>enum E {};<改行>trait T {};<改行>mod m {};<改行>impl String {};<改行>unsafe extern "C" {};)は項目の終わりと読まず、それぞれの行に 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'm! {};\nm!();;\nmacro_rules! n { () => {} };\nm!();\nm![];\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目の位置のマクロ)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目の位置のマクロ)"$'\n'"$r1:5: 読めない形(項目の位置のマクロ)"$'\n'"$r1:6: std::fs::File" \
  'R607 項目の位置のマクロの後ろの、マクロの終わりと読まない ;(m! {};<改行>m!();;<改行>macro_rules! n { () => {} };)は、それぞれの行に 読めない形(項目の位置のマクロ)と 読めない形(項目でない字句 ;)を出し、マクロの終わりと読む ;(m!();<改行>m![];)の行には 読めない形(項目の位置のマクロ)だけを出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn ;\nenum ;\nstruct ;\ntype ;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 enum)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 type)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: std::fs::File" \
  'R608 名前の位置に識別子の無い fn・enum・struct・type(fn ;<改行>enum ;<改行>struct ;<改行>type ;)は、キーワードを項目と読まずに次の字句から読み直し、それぞれの行に、キーワードの 読めない形(項目でない字句 fn など)と 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait ;\nimpl ;\nunsafe impl ;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 trait)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 impl)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 impl)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: std::fs::File" \
  'R609 名前の位置に識別子の無い trait と、型の無い impl(trait ;<改行>impl ;<改行>unsafe impl ;)は、; を名前・型と読まずに次の字句から読み直し、それぞれの行に 読めない形(項目でない字句 trait)か (項目でない字句 impl)と、(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const ;\nstatic ;\nstatic mut ;\nuse ;\nmod ;\nextern crate ;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 static)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 static)"$'\n'"$r1:3: 読めない形(項目でない字句 mut)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 use)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 mod)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: 読めない形(項目でない字句 crate)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: std::fs::File" \
  'R610 名前の位置に識別子の無い const・static・static mut・use・mod・extern crate(const ;<改行>static ;<改行>static mut ;<改行>use ;<改行>mod ;<改行>extern crate ;)は、キーワードを項目と読まずに次の字句から読み直し、それぞれの行に、キーワードの 読めない形(項目でない字句 const など。static mut は static と mut、extern crate は extern と crate)と 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn () {}\nstruct {}\nenum <T> {}\nimpl {}\nuse ,;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 enum)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 T)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 impl)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 use)"$'\n'"$r1:5: 読めない形(項目でない字句 ,)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: std::fs::File" \
  'R611 名前の位置に識別子でない字句が続く項目(fn () {}<改行>struct {}<改行>enum <T> {}<改行>impl {}<改行>use ,;)は、キーワードを項目と読まずに次の字句から読み直し、キーワードと、その後ろの字句(開き括弧は対の閉じまでの中を読まずに 1 つ)をそれぞれ 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn #[a] ;\nstatic mut #[a] ;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 static)"$'\n'"$r1:2: 読めない形(項目でない字句 mut)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: std::fs::File" \
  'R612 名前の位置の属性の後ろに識別子の無い fn・static mut(fn #[a] ;<改行>static mut #[a] ;)は、属性を飛ばした後ろの ; を名前と読まず、属性の行の 読めない形(項目でない字句 )ではなく、キーワードの 読めない形(項目でない字句 fn)・(項目でない字句 static)・(項目でない字句 mut)と 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub(crate) unsafe fn ;\nconst fn ;\nextern "C" fn ;\nasync fn ;\n#[a] pub extern crate ;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: 読めない形(項目でない字句 crate)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: std::fs::File" \
  'R613 可視性・修飾子・属性の後ろの名前の無い fn・extern crate(pub(crate) unsafe fn ;<改行>const fn ;<改行>extern "C" fn ;<改行>async fn ;<改行>#[a] pub extern crate ;)も、それぞれの行に 読めない形(項目でない字句 fn)か (項目でない字句 extern)・(項目でない字句 crate)と、(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub trait T {\nfn ;\ntype ;\n}\nimpl String {\nconst ;\n}\nunsafe extern "C" {\nstatic ;\n}\nmod m {\nstruct ;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 type)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 static)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:12: 読めない形(項目でない字句 struct)"$'\n'"$r1:12: 読めない形(項目でない字句 ;)"$'\n'"$r1:14: std::fs::File" \
  'R614 trait・impl・extern のブロック・inline の mod の本体の、名前の位置に識別子の無い項目(pub trait T {<改行>fn ;<改行>type ;<改行>}<改行>impl String {<改行>const ;<改行>}<改行>unsafe extern "C" {<改行>static ;<改行>}<改行>mod m {<改行>struct ;<改行>})も、それぞれの行に、キーワードの 読めない形(項目でない字句 fn など)と 読めない形(項目でない字句 ;)を出し、読めない形(終わらない項目)は出さず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { ; }\npub struct S\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)" \
  'R615 inline の mod の本体の ; に 読めない形(項目でない字句 ;)を出したファイル(mod m { ; }<改行>pub struct S)は、その後ろの、本体も ; も無いまま字句の列が終わる struct に 読めない形(終わらない項目)を出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub\n/// d\n;\npub(in #[a] crate) ;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: std::fs::File" \
  'R616 可視性の後ろの外側の doc コメントの後ろの ;(pub<改行>/// d<改行>;)と、可視性の括弧の中の属性の後ろの ;(pub(in #[a] crate) ;)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を、それぞれの ; の行に 読めない形(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn!();\nmod::m!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 !)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 mod)"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R617 項目のキーワードの後ろに名前の無いまま ! か :: の続く形(fn!();<改行>mod::m!();)は、キーワードを項目と読まずに次の字句から読み直し、1 行目に 読めない形(項目でない字句 fn)・(項目でない字句 !)・(項目でない字句 ()・(項目でない字句 ;)を、2 行目に 読めない形(項目でない字句 mod)・(項目の位置のマクロ)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const!();\nconst::m!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 !)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R618 後ろに名前の無いまま ! か :: の続く const(const!();<改行>const::m!();)は、const の項目と読まずに次の字句から読み直し、1 行目に 読めない形(項目でない字句 const)・(項目でない字句 !)・(項目でない字句 ()・(項目でない字句 ;)を、2 行目に 読めない形(項目でない字句 const)・(項目の位置のマクロ)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait!();\npub fn x() -> std::fs::File {}\nenum::m!();\npub fn y() -> std::fs::File {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 trait)"$'\n'"$r1:1: 読めない形(項目でない字句 !)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 enum)"$'\n'"$r1:3: 読めない形(項目の位置のマクロ)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: std::fs::File" \
  'R619 trait・enum の後ろに名前の無いまま ! か :: の続く形(trait!();<改行>pub fn x() -> std::fs::File {}<改行>enum::m!();<改行>pub fn y() -> std::fs::File {})は、その項目と読まずに見出しを次の行まで読まず、1 行目に 読めない形(項目でない字句 trait)・(項目でない字句 !)・(項目でない字句 ()・(項目でない字句 ;)を、3 行目に 読めない形(項目でない字句 enum)・(項目の位置のマクロ)を出し、次の行の pub fn を項目として読んで 2 行目・4 行目の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct!();\ntype!();\nstatic!();\nuse!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 !)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 type)"$'\n'"$r1:2: 読めない形(項目でない字句 !)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 static)"$'\n'"$r1:3: 読めない形(項目でない字句 !)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 use)"$'\n'"$r1:4: 読めない形(項目でない字句 !)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: std::fs::File" \
  'R620 struct・type・static・use の後ろに名前の無いまま ! の続く形(struct!();<改行>type!();<改行>static!();<改行>use!();)は、その項目と読まずに次の字句から読み直し、それぞれの行に、キーワードの 読めない形(項目でない字句 struct など)と 読めない形(項目でない字句 !)・(項目でない字句 ()・(項目でない字句 ;)を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf "fn 1() {}\nstruct \"s\";\nconst 'a: u8 = 0;\nuse \"x\";\nuse 1;\nimpl 1 {}\nimpl \"x\" {}\nimpl 'a {}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 1)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:2: 読めない形(項目でない字句 STR)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 0)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 use)"$'\n'"$r1:4: 読めない形(項目でない字句 STR)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 use)"$'\n'"$r1:5: 読めない形(項目でない字句 1)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 impl)"$'\n'"$r1:6: 読めない形(項目でない字句 1)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 impl)"$'\n'"$r1:7: 読めない形(項目でない字句 STR)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 impl)"$'\n'"$r1:8: 読めない形(項目でない字句 a)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: std::fs::File" \
  "R621 名前の位置に識別子でも記号でもない字句(数・文字列・ライフタイム)が続く項目(fn 1() {}<改行>struct \"s\";<改行>const 'a: u8 = 0;<改行>use \"x\";<改行>use 1;<改行>impl 1 {}<改行>impl \"x\" {}<改行>impl 'a {})は、その字句を名前・use の木の始まり・impl の型の始まりと読まず、キーワードを項目と読まずに次の字句から読み直し、キーワードと、その後ろの字句(文字列は STR、ライフタイムは ' を除いた名前、開き括弧は対の閉じまでの中を読まずに 1 つ)をそれぞれ 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf 'static mut #[a] X: u8 = 0;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: std::fs::File" \
  'R622 mut の後ろの属性の後ろに名前のある static(static mut #[a] X: u8 = 0;)は、mut の後ろの属性を飛ばした X を名前と読んで名前の無い項目と読まず、キーワード・mut・後ろの字句を項目でない字句として出さずに、見出しの中の外側の属性の 読めない形(項目でない字句 )の 1 行だけを出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn\n;\nextern crate\n;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 crate)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: std::fs::File" \
  'R623 キーワードと名前の位置が別の行にある名前の無い fn・extern crate(fn<改行>;<改行>extern crate<改行>;)は、読めない形(項目でない字句 fn)・(項目でない字句 extern)・(項目でない字句 crate)を名前の位置の行ではなくキーワードの行に、読めない形(項目でない字句 ;)を ; の行に出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn pub fn x() -> std::fs::File { loop {} }\nstruct pub fn y() -> std::fs::File { loop {} }\nmod pub fn z() -> std::fs::File { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 mod)"$'\n'"$r1:4: std::fs::File" \
  'R624 名前の位置のキーワード(pub)の後ろに項目の続く fn・struct・mod(fn pub fn x() -> std::fs::File { loop {} }<改行>struct pub fn y() -> std::fs::File { loop {} }<改行>mod pub fn z() -> std::fs::File { loop {} })は、pub を名前と読んで後ろの項目を見出しとして読まず、名前の後ろの fn が一覧に無いので項目と読まずに次の字句から読み直し、それぞれの行に 読めない形(項目でない字句 fn)・(項目でない字句 struct)・(項目でない字句 mod)を出し、次の pub fn を項目として読んで同じ行の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn x pub fn h1() -> std::fs::File { loop {} }\nstruct S pub fn h2() -> std::fs::File { loop {} }\nunion U pub fn h3() -> std::fs::File { loop {} }\nenum E pub fn h4() -> std::fs::File { loop {} }\ntrait T pub fn h5() -> std::fs::File { loop {} }\ntype A pub fn h6() -> std::fs::File { loop {} }\nmod m pub fn h7() -> std::fs::File { loop {} }\nconst X pub fn h8() -> std::fs::File { loop {} }\nstatic Y pub fn h9() -> std::fs::File { loop {} }\nextern crate k pub fn h10() -> std::fs::File { loop {} }\nuse n pub fn h11() -> std::fs::File { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 S)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 U)"$'\n'"$r1:3: 読めない形(項目でない字句 union)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 E)"$'\n'"$r1:4: 読めない形(項目でない字句 enum)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 T)"$'\n'"$r1:5: 読めない形(項目でない字句 trait)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 A)"$'\n'"$r1:6: 読めない形(項目でない字句 type)"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:7: 読めない形(項目でない字句 m)"$'\n'"$r1:7: 読めない形(項目でない字句 mod)"$'\n'"$r1:8: std::fs::File"$'\n'"$r1:8: 読めない形(項目でない字句 X)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:9: std::fs::File"$'\n'"$r1:9: 読めない形(項目でない字句 Y)"$'\n'"$r1:9: 読めない形(項目でない字句 static)"$'\n'"$r1:10: std::fs::File"$'\n'"$r1:10: 読めない形(項目でない字句 crate)"$'\n'"$r1:10: 読めない形(項目でない字句 extern)"$'\n'"$r1:10: 読めない形(項目でない字句 k)"$'\n'"$r1:11: std::fs::File"$'\n'"$r1:11: 読めない形(項目でない字句 n)"$'\n'"$r1:11: 読めない形(項目でない字句 use)"$'\n'"$r1:12: std::fs::File" \
  'R625 名前の後ろに一覧に無い字句(pub)の続く fn・struct・union・enum・trait・type・mod・const・static・extern crate・use(fn x pub fn h1() -> std::fs::File { loop {} }<改行>struct S pub fn h2() -> std::fs::File { loop {} }<改行>union U pub fn h3() -> std::fs::File { loop {} }<改行>enum E pub fn h4() -> std::fs::File { loop {} }<改行>trait T pub fn h5() -> std::fs::File { loop {} }<改行>type A pub fn h6() -> std::fs::File { loop {} }<改行>mod m pub fn h7() -> std::fs::File { loop {} }<改行>const X pub fn h8() -> std::fs::File { loop {} }<改行>static Y pub fn h9() -> std::fs::File { loop {} }<改行>extern crate k pub fn h10() -> std::fs::File { loop {} }<改行>use n pub fn h11() -> std::fs::File { loop {} })は、項目と読まずに次の字句から読み直し、それぞれの行に、キーワード(extern crate は extern と crate)と名前の 読めない形(項目でない字句 …)を出し、次の pub fn を項目として読んで同じ行の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f\npub fn a() -> std::fs::File { loop {} }\nstatic mut Y\npub fn b() -> std::fs::File { loop {} }\nextern crate k\npub fn c() -> std::fs::File { loop {} }\nuse ::n\npub fn d() -> std::fs::File { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 Y)"$'\n'"$r1:3: 読めない形(項目でない字句 mut)"$'\n'"$r1:3: 読めない形(項目でない字句 static)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 crate)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: 読めない形(項目でない字句 k)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:7: 読めない形(項目でない字句 ::)"$'\n'"$r1:7: 読めない形(項目でない字句 n)"$'\n'"$r1:7: 読めない形(項目でない字句 use)"$'\n'"$r1:8: std::fs::File"$'\n'"$r1:9: std::fs::File" \
  'R626 名前の次の行に項目の続く fn・static mut・extern crate・名前の位置が :: の use(fn f<改行>pub fn a() -> std::fs::File { loop {} }<改行>static mut Y<改行>pub fn b() -> std::fs::File { loop {} }<改行>extern crate k<改行>pub fn c() -> std::fs::File { loop {} }<改行>use ::n<改行>pub fn d() -> std::fs::File { loop {} })は、次の行の pub を名前の後ろの余分な字句と読んで項目と読まず、キーワードの行に、キーワードと mut・crate・::・名前の 読めない形(項目でない字句 …)を出し、次の行の pub fn を項目として読んでその行の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'static _: u8 = 0;\nstatic mut _: u8 = 0;\nstruct _;\nfn _() {}\nmod _ {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 _)"$'\n'"$r1:1: 読めない形(項目でない字句 static)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 0)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 _)"$'\n'"$r1:2: 読めない形(項目でない字句 mut)"$'\n'"$r1:2: 読めない形(項目でない字句 static)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 _)"$'\n'"$r1:3: 読めない形(項目でない字句 struct)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 _)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 _)"$'\n'"$r1:5: 読めない形(項目でない字句 mod)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: std::fs::File" \
  'R627 名前の位置が _ の static・static mut・struct・fn・mod(static _: u8 = 0;<改行>static mut _: u8 = 0;<改行>struct _;<改行>fn _() {}<改行>mod _ {})は、_ を名前と読まず、キーワードを項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'enum _ {}\ntrait _ {}\ntype _ = u8;\nextern crate _;\nunion _ { a: u8 }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 _)"$'\n'"$r1:1: 読めない形(項目でない字句 enum)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 _)"$'\n'"$r1:2: 読めない形(項目でない字句 trait)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 _)"$'\n'"$r1:3: 読めない形(項目でない字句 type)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 _)"$'\n'"$r1:4: 読めない形(項目でない字句 crate)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: 読めない形(項目でない字句 _)"$'\n'"$r1:5: 読めない形(項目でない字句 union)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: std::fs::File" \
  'R628 名前の位置が _ の enum・trait・type・extern crate・union(enum _ {}<改行>trait _ {}<改行>type _ = u8;<改行>extern crate _;<改行>union _ { a: u8 })は、_ を名前と読まず(union は union の項目と読まず)、キーワードを項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、type の = の後ろの u8 を照らさず、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'use ::;\nuse::m!();\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 use)"$'\n'"$r1:2: 読めない形(項目でない字句 use)"$'\n'"$r1:2: 読めない形(項目の位置のマクロ)"$'\n'"$r1:3: std::fs::File" \
  'R629 名前の位置の :: の後ろが識別子・{・* でない use と、名前の位置の :: の後ろの名前の後ろに一覧に無い字句の続く use(use ::;<改行>use::m!();)は、どちらも use を項目と読まずに次の字句から読み直す。1 行目は :: を use の木の始まりと読まずに 読めない形(項目でない字句 use)・(項目でない字句 ::)・(項目でない字句 ;)を出し、2 行目は名前 m の後ろの ! を一覧に無い字句と読んで 読めない形(項目でない字句 use)を出し、:: から読み直した ::m!() に 読めない形(項目の位置のマクロ)を出す。次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf "impl && {}\nimpl & {}\nimpl * {}\nimpl &mut {}\nimpl &'a {}\nimpl *const {}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 &&)"$'\n'"$r1:1: 読めない形(項目でない字句 impl)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 &)"$'\n'"$r1:2: 読めない形(項目でない字句 impl)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 *)"$'\n'"$r1:3: 読めない形(項目でない字句 impl)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 &)"$'\n'"$r1:4: 読めない形(項目でない字句 impl)"$'\n'"$r1:4: 読めない形(項目でない字句 mut)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 &)"$'\n'"$r1:5: 読めない形(項目でない字句 a)"$'\n'"$r1:5: 読めない形(項目でない字句 impl)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 *)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 impl)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: std::fs::File" \
  "R630 ポインタの前置き(&・&&・& の後ろの mut とライフタイム・*const)の後ろに型の無い impl と、* の後ろが const でも mut でもない impl(impl && {}<改行>impl & {}<改行>impl * {}<改行>impl &mut {}<改行>impl &'a {}<改行>impl *const {})は、前置きを impl の型の始まりと読まず、impl を項目と読まずに次の字句から読み直し、それぞれの行に 読めない形(項目でない字句 impl)と前置きの字句(ライフタイムは ' を除いた名前)と { を出し、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub trait T {\nfn f\npub fn h() -> std::fs::File { loop {} }\n}\nimpl String {\nconst X pub fn b() -> std::fs::File { loop {} }\n}\nunsafe extern "C" {\nstatic Y pub fn c() -> std::fs::File;\n}\nmod m {\nstruct S pub fn d() -> std::fs::File { loop {} }\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 X)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:9: std::fs::File"$'\n'"$r1:9: 読めない形(項目でない字句 Y)"$'\n'"$r1:9: 読めない形(項目でない字句 static)"$'\n'"$r1:12: std::fs::File"$'\n'"$r1:12: 読めない形(項目でない字句 S)"$'\n'"$r1:12: 読めない形(項目でない字句 struct)"$'\n'"$r1:14: std::fs::File" \
  'R631 trait・impl・unsafe extern のブロック・inline の mod の本体の中の、名前の後ろに一覧に無い字句の続く項目(pub trait T {<改行>fn f<改行>pub fn h() -> std::fs::File { loop {} }<改行>}<改行>impl String {<改行>const X pub fn b() -> std::fs::File { loop {} }<改行>}<改行>unsafe extern "C" {<改行>static Y pub fn c() -> std::fs::File;<改行>}<改行>mod m {<改行>struct S pub fn d() -> std::fs::File { loop {} }<改行>})は、本体の中でも項目と読まずに次の字句から読み直し、キーワードと名前の 読めない形(項目でない字句 …)を出し、終わらない項目を出さず、次の pub fn を項目として読んで、その行の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait A = Send;\nconst B<T>: u8 = 0;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 Send)"$'\n'"$r1:1: 読めない形(項目でない字句 trait)"$'\n'"$r1:2: 読めない形(項目でない字句 0)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 T)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: std::fs::File" \
  'R632 rustc 1.97.0 が feature gate(E0658)で拒む、名前の後ろの trait の = と const の <(trait A = Send;<改行>const B<T>: u8 = 0;)は、名前の後ろの一覧に無い字句と読み、キーワードを項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nfn f\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(終わらない項目)" \
  'R633 inline の mod の本体の閉じ括弧が名前の後ろに来る fn(mod m {<改行>fn f<改行>})は、閉じ括弧を名前の後ろの余分な字句と読まず、fn の行に 読めない形(終わらない項目)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'use ::\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R634 名前の位置の :: の後ろで字句の列が終わる use(use ::)は、:: を use の木の始まりと読んで名前の無い項目と読まず、読めない形(終わらない項目)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl &\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(終わらない項目)" \
  'R635 ポインタの前置きの後ろで字句の列が終わる impl(impl &)は、名前の無い項目と読まず、読めない形(終わらない項目)だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'use ::*;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: *"$'\n'"$r1:2: std::fs::File" \
  'R636 名前の位置の :: の後ろが * の use(use ::*;)は、:: を use の木の始まりと読んで名前の無い項目と読まず、glob の use の * を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf "fn f<'a> pub fn h1() -> std::fs::File { loop {} }\nstruct S<'a> pub fn h2() -> std::fs::File { loop {} }\nunion U<'a> pub fn h3() -> std::fs::File { loop {} }\nenum E<'a> pub fn h4() -> std::fs::File { loop {} }\ntrait T<'a> pub fn h5() -> std::fs::File { loop {} }\ntype A<'a> pub fn h6() -> std::fs::File { loop {} }\nenum E2<'a><'b> {}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 S)"$'\n'"$r1:2: 読めない形(項目でない字句 a)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 U)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 union)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 <)"$'\n'"$r1:4: 読めない形(項目でない字句 >)"$'\n'"$r1:4: 読めない形(項目でない字句 E)"$'\n'"$r1:4: 読めない形(項目でない字句 a)"$'\n'"$r1:4: 読めない形(項目でない字句 enum)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 <)"$'\n'"$r1:5: 読めない形(項目でない字句 >)"$'\n'"$r1:5: 読めない形(項目でない字句 T)"$'\n'"$r1:5: 読めない形(項目でない字句 a)"$'\n'"$r1:5: 読めない形(項目でない字句 trait)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 <)"$'\n'"$r1:6: 読めない形(項目でない字句 >)"$'\n'"$r1:6: 読めない形(項目でない字句 A)"$'\n'"$r1:6: 読めない形(項目でない字句 a)"$'\n'"$r1:6: 読めない形(項目でない字句 type)"$'\n'"$r1:7: 読めない形(項目でない字句 <)"$'\n'"$r1:7: 読めない形(項目でない字句 <)"$'\n'"$r1:7: 読めない形(項目でない字句 >)"$'\n'"$r1:7: 読めない形(項目でない字句 >)"$'\n'"$r1:7: 読めない形(項目でない字句 E2)"$'\n'"$r1:7: 読めない形(項目でない字句 a)"$'\n'"$r1:7: 読めない形(項目でない字句 b)"$'\n'"$r1:7: 読めない形(項目でない字句 enum)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: std::fs::File" \
  "R637 名前の後ろの <…> の後ろに一覧に無い字句の続く fn・struct・union・enum・trait・type と、<…> の後ろに < の続く enum(fn f<'a> pub fn h1() -> std::fs::File { loop {} }<改行>struct S<'a> pub fn h2() -> std::fs::File { loop {} }<改行>union U<'a> pub fn h3() -> std::fs::File { loop {} }<改行>enum E<'a> pub fn h4() -> std::fs::File { loop {} }<改行>trait T<'a> pub fn h5() -> std::fs::File { loop {} }<改行>type A<'a> pub fn h6() -> std::fs::File { loop {} }<改行>enum E2<'a><'b> {})は、項目と読まずに次の字句から読み直し、キーワード・名前・<・>・ライフタイムの名前を 読めない形(項目でない字句 …)で出し(7 行目は { も)、次の pub fn を項目として読んで同じ行の -> std::fs::File も、最後の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf "fn a() pub fn h1() -> std::fs::File { loop {} }\nfn b<'a>() pub fn h2() -> std::fs::File { loop {} }\nfn pub(crate) fn h3() -> std::fs::File { loop {} }\nfn c(crate) fn h4() -> std::fs::File { loop {} }\nstruct S(u8) pub fn h5() -> std::fs::File { loop {} }\nstruct T<'a>(u8) pub fn h6() -> std::fs::File { loop {} }\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 a)"$'\n'"$r1:2: 読めない形(項目でない字句 b)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 c)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 S)"$'\n'"$r1:5: 読めない形(項目でない字句 struct)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 <)"$'\n'"$r1:6: 読めない形(項目でない字句 >)"$'\n'"$r1:6: 読めない形(項目でない字句 T)"$'\n'"$r1:6: 読めない形(項目でない字句 a)"$'\n'"$r1:6: 読めない形(項目でない字句 struct)"$'\n'"$r1:7: std::fs::File" \
  "R638 名前の後ろか <…> の後ろの (…) の後ろに一覧に無い字句の続く fn・タプルの struct と、名前の位置のキーワードの後ろの (…) の後ろに項目の続く fn(fn a() pub fn h1() -> std::fs::File { loop {} }<改行>fn b<'a>() pub fn h2() -> std::fs::File { loop {} }<改行>fn pub(crate) fn h3() -> std::fs::File { loop {} }<改行>fn c(crate) fn h4() -> std::fs::File { loop {} }<改行>struct S(u8) pub fn h5() -> std::fs::File { loop {} }<改行>struct T<'a>(u8) pub fn h6() -> std::fs::File { loop {} })は、項目と読まずに次の字句から読み直し、キーワード・名前・(・<・>・ライフタイムの名前を 読めない形(項目でない字句 …)で出し(3 行目は fn だけ)、次の pub fn を項目として読んで同じ行の -> std::fs::File も、最後の行の -> std::fs::File も出す(4 行目の (crate) の後ろの fn は pub でない fn と読み、-> std::fs::File を出さない)" \
  run_with_root "$tree"

place_tree || exit 1
printf "impl<'a> && {}\nimpl<T> *const {}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 &&)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 impl)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 *)"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 T)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 impl)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: std::fs::File" \
  "R639 <…> の後ろにポインタの前置きだけが続く impl(impl<'a> && {}<改行>impl<T> *const {})は、<…> の後ろを impl の型の始まりと照らして名前の無い項目と読み、それぞれの行に 読めない形(項目でない字句 impl)と、<・>・<…> の中の名前・前置きの字句・{ を出し、型引数 T を出さず、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf 'extern crate x as y pub fn h1() -> std::fs::File { loop {} }\nextern crate x as _ pub fn h2() -> std::fs::File { loop {} }\nextern crate x as ;\nextern crate x as y\npub fn h3() -> std::fs::File { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 as)"$'\n'"$r1:1: 読めない形(項目でない字句 crate)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:1: 読めない形(項目でない字句 y)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 _)"$'\n'"$r1:2: 読めない形(項目でない字句 as)"$'\n'"$r1:2: 読めない形(項目でない字句 crate)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 as)"$'\n'"$r1:3: 読めない形(項目でない字句 crate)"$'\n'"$r1:3: 読めない形(項目でない字句 extern)"$'\n'"$r1:3: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 as)"$'\n'"$r1:4: 読めない形(項目でない字句 crate)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 y)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:6: std::fs::File" \
  'R640 as の後ろの名前の後ろに一覧に無い字句の続く extern crate と、as の後ろが識別子でない extern crate と、as の後ろの名前の次の行に項目の続く extern crate(extern crate x as y pub fn h1() -> std::fs::File { loop {} }<改行>extern crate x as _ pub fn h2() -> std::fs::File { loop {} }<改行>extern crate x as ;<改行>extern crate x as y<改行>pub fn h3() -> std::fs::File { loop {} })は、項目と読まずに次の字句から読み直し、extern・crate・名前・as・as の後ろの字句を 読めない形(項目でない字句 …)で出し、次の pub fn を項目として読んで 1・2・5 行目の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'static X = 0;\nstatic Y;\nstatic mut Z = 0;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 X)"$'\n'"$r1:1: 読めない形(項目でない字句 static)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 Y)"$'\n'"$r1:2: 読めない形(項目でない字句 static)"$'\n'"$r1:3: 読めない形(項目でない字句 0)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 Z)"$'\n'"$r1:3: 読めない形(項目でない字句 mut)"$'\n'"$r1:3: 読めない形(項目でない字句 static)"$'\n'"$r1:4: std::fs::File" \
  'R641 型の無い static と static mut(static X = 0;<改行>static Y;<改行>static mut Z = 0;)は、名前の後ろの = と ; を一覧に無い字句と読み、キーワードを項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf "pub struct S #[allow(unused)] {}\npub struct T<'a> #[allow(unused)] {}\npub const X #[allow(unused)]: u8 = 0;\npub fn f #[allow(unused)] () {}\npub fn h() #[allow(unused)] {}\nextern crate x as y #[allow(unused)];\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: allow"$'\n'"$r1:1: unused"$'\n'"$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: allow"$'\n'"$r1:2: unused"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: u8"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: allow"$'\n'"$r1:4: unused"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:5: allow"$'\n'"$r1:5: unused"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  "R642 名前の後ろ・<…> の後ろ・(…) の後ろ・extern crate の as の後ろの名前の後ろの外側の属性(pub struct S #[allow(unused)] {}<改行>pub struct T<'a> #[allow(unused)] {}<改行>pub const X #[allow(unused)]: u8 = 0;<改行>pub fn f #[allow(unused)] () {}<改行>pub fn h() #[allow(unused)] {}<改行>extern crate x as y #[allow(unused)];)は、名前の後ろの余分な字句と読まず、見出しの中の外側の属性の 読めない形(項目でない字句 )を出し(1・2・4・5 行目は属性の中の allow・unused も、3 行目は u8 も出す)、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f # pub fn h1() -> std::fs::File { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 #)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: std::fs::File" \
  'R643 名前の後ろの、後ろが [ でない #(fn f # pub fn h1() -> std::fs::File { loop {} })は、属性の始まりと読まずに一覧に無い字句と読み、fn を項目と読まずに次の字句から読み直し、読めない形(項目でない字句 fn)・(項目でない字句 f)・(項目でない字句 #)を出し、次の pub fn を項目として読んで同じ行の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m {\nextern crate x as\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(終わらない項目)"$'\n'"$r1:4: std::fs::File" \
  'R644 inline の mod の本体の中で as の後ろに閉じ括弧が来る extern crate(mod m {<改行>extern crate x as<改行>})は、閉じ括弧を as の後ろの名前でない字句と読まず、extern の行に 読めない形(終わらない項目)だけを出し、mod の外の次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn a {}\nfn b;\nfn c -> u8 { 0 }\nfn d where u8: Copy {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 b)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 ->)"$'\n'"$r1:3: 読めない形(項目でない字句 c)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 Copy)"$'\n'"$r1:4: 読めない形(項目でない字句 d)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 where)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: std::fs::File" \
  'R645 名前の後ろに、名前の後ろの一覧に無い字句({・;・->・where)の続く fn(fn a {}<改行>fn b;<改行>fn c -> u8 { 0 }<改行>fn d where u8: Copy {})は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S1: Copy {}\nstruct S2 = u8;\nunion U1(u8);\nunion U2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 Copy)"$'\n'"$r1:1: 読めない形(項目でない字句 S1)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 S2)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 U1)"$'\n'"$r1:3: 読めない形(項目でない字句 union)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 U2)"$'\n'"$r1:4: 読めない形(項目でない字句 union)"$'\n'"$r1:5: std::fs::File" \
  'R646 名前の後ろに一覧に無い字句の続く struct(:・=)と、struct の一覧にはあって union の一覧に無い字句((・;)の続く union(struct S1: Copy {}<改行>struct S2 = u8;<改行>union U1(u8);<改行>union U2;)は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'enum E1(u8);\nenum E2;\nenum E3: u8 {}\ntrait T1() {}\ntrait T2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 E1)"$'\n'"$r1:1: 読めない形(項目でない字句 enum)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 E2)"$'\n'"$r1:2: 読めない形(項目でない字句 enum)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 E3)"$'\n'"$r1:3: 読めない形(項目でない字句 enum)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 T1)"$'\n'"$r1:4: 読めない形(項目でない字句 trait)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 T2)"$'\n'"$r1:5: 読めない形(項目でない字句 trait)"$'\n'"$r1:6: std::fs::File" \
  'R647 名前の後ろに一覧に無い字句の続く enum((・;・:)と trait((・;)(enum E1(u8);<改行>enum E2;<改行>enum E3: u8 {}<改行>trait T1() {}<改行>trait T2;)は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf "type A1 {}\ntype A2(u8);\nmod m1<'a> {}\nmod m2 where u8: Copy {}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 A1)"$'\n'"$r1:1: 読めない形(項目でない字句 type)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 A2)"$'\n'"$r1:2: 読めない形(項目でない字句 type)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 m1)"$'\n'"$r1:3: 読めない形(項目でない字句 mod)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 Copy)"$'\n'"$r1:4: 読めない形(項目でない字句 m2)"$'\n'"$r1:4: 読めない形(項目でない字句 mod)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 where)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: std::fs::File" \
  "R648 名前の後ろに一覧に無い字句の続く type({・()と mod(<・where)(type A1 {}<改行>type A2(u8);<改行>mod m1<'a> {}<改行>mod m2 where u8: Copy {})は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf "const X1 where u8: Copy = 0;\nconst X2(u8): u8 = 0;\nstatic Y1<'a>: u8 = 0;\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 Copy)"$'\n'"$r1:1: 読めない形(項目でない字句 X1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 where)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 0)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 X2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 0)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 Y1)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 static)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: std::fs::File" \
  "R649 名前の後ろに一覧に無い字句の続く const(where・()と static(<)(const X1 where u8: Copy = 0;<改行>const X2(u8): u8 = 0;<改行>static Y1<'a>: u8 = 0;)は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf "extern crate k1::m;\nextern crate k2<'a>;\nuse n1{x};\nuse n2, n3;\nuse n4<'a>;\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 crate)"$'\n'"$r1:1: 読めない形(項目でない字句 extern)"$'\n'"$r1:1: 読めない形(項目でない字句 k1)"$'\n'"$r1:1: 読めない形(項目でない字句 m)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 a)"$'\n'"$r1:2: 読めない形(項目でない字句 crate)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 読めない形(項目でない字句 k2)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 n1)"$'\n'"$r1:3: 読めない形(項目でない字句 use)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ,)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 n2)"$'\n'"$r1:4: 読めない形(項目でない字句 n3)"$'\n'"$r1:4: 読めない形(項目でない字句 use)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 <)"$'\n'"$r1:5: 読めない形(項目でない字句 >)"$'\n'"$r1:5: 読めない形(項目でない字句 a)"$'\n'"$r1:5: 読めない形(項目でない字句 n4)"$'\n'"$r1:5: 読めない形(項目でない字句 use)"$'\n'"$r1:6: std::fs::File" \
  "R650 名前の後ろに一覧に無い字句の続く extern crate(::・<)と use({・,・<)(extern crate k1::m;<改行>extern crate k2<'a>;<改行>use n1{x};<改行>use n2, n3;<改行>use n4<'a>;)は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f1(): u8 {}\nfn f2() = 0;\nstruct S3(u8) {}\nstruct S4(u8): Copy;\nextern crate k3 as y as z;\nextern crate k4 as y::m;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 f1)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 0)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 f2)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 S3)"$'\n'"$r1:3: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 Copy)"$'\n'"$r1:4: 読めない形(項目でない字句 S4)"$'\n'"$r1:4: 読めない形(項目でない字句 struct)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 as)"$'\n'"$r1:5: 読めない形(項目でない字句 as)"$'\n'"$r1:5: 読めない形(項目でない字句 crate)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: 読めない形(項目でない字句 k3)"$'\n'"$r1:5: 読めない形(項目でない字句 y)"$'\n'"$r1:5: 読めない形(項目でない字句 z)"$'\n'"$r1:6: 読めない形(項目でない字句 ::)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 as)"$'\n'"$r1:6: 読めない形(項目でない字句 crate)"$'\n'"$r1:6: 読めない形(項目でない字句 extern)"$'\n'"$r1:6: 読めない形(項目でない字句 k4)"$'\n'"$r1:6: 読めない形(項目でない字句 m)"$'\n'"$r1:6: 読めない形(項目でない字句 y)"$'\n'"$r1:7: std::fs::File" \
  'R651 (…) の後ろに一覧に無い字句の続く fn(:・=)とタプルの struct({・:)と、as の後ろの名前の後ろに一覧に無い字句(as・::)の続く extern crate(fn f1(): u8 {}<改行>fn f2() = 0;<改行>struct S3(u8) {}<改行>struct S4(u8): Copy;<改行>extern crate k3 as y as z;<改行>extern crate k4 as y::m;)は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf "mod m {\nfn f<'a> pub fn h1() -> std::fs::File { loop {} }\nfn b() pub fn h2() -> std::fs::File { loop {} }\nextern crate x as y pub fn h3() -> std::fs::File { loop {} }\n}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 a)"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 b)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 as)"$'\n'"$r1:4: 読めない形(項目でない字句 crate)"$'\n'"$r1:4: 読めない形(項目でない字句 extern)"$'\n'"$r1:4: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 y)"$'\n'"$r1:6: std::fs::File" \
  "R652 inline の mod の本体の中の、<…> の後ろ・(…) の後ろ・extern crate の as の後ろの名前の後ろに一覧に無い字句(pub)の続く fn・extern crate(mod m {<改行>fn f<'a> pub fn h1() -> std::fs::File { loop {} }<改行>fn b() pub fn h2() -> std::fs::File { loop {} }<改行>extern crate x as y pub fn h3() -> std::fs::File { loop {} }<改行>})は、本体の中でも項目と読まずに次の字句から読み直し、キーワード(extern crate は extern と crate)・名前・<・>・(・as・as の後ろの名前と、ライフタイムの名前を 読めない形(項目でない字句 …)で出し、次の pub fn を項目として読んで同じ行の -> std::fs::File も、最後の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf "impl &'a mut {}\nimpl &&'a mut {}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 &)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 impl)"$'\n'"$r1:1: 読めない形(項目でない字句 mut)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 &&)"$'\n'"$r1:2: 読めない形(項目でない字句 a)"$'\n'"$r1:2: 読めない形(項目でない字句 impl)"$'\n'"$r1:2: 読めない形(項目でない字句 mut)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: std::fs::File" \
  "R653 & と && の後ろのライフタイムと mut の後ろに型の無い impl(impl &'a mut {}<改行>impl &&'a mut {})は、mut を飛ばした後ろを impl の型の始まりと読まず、impl を項目と読まずに次の字句から読み直し、それぞれの行に 読めない形(項目でない字句 impl)と、前置きの & か &&・ライフタイムの ' を除いた名前・mut・{ を出し、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf "fn a() 'where pub fn g() -> std::fs::File { loop {} }\nuse n 'as pub fn g() -> std::fs::File { loop {} };\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 where)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 as)"$'\n'"$r1:2: 読めない形(項目でない字句 n)"$'\n'"$r1:2: 読めない形(項目でない字句 use)"$'\n'"$r1:3: std::fs::File" \
  "R654 名前の後ろか (…) の後ろに、一覧の語(where・as)と同じ綴りのライフタイムの続く fn と use(fn a() 'where pub fn g() -> std::fs::File { loop {} }<改行>use n 'as pub fn g() -> std::fs::File { loop {} };)は、ライフタイムを一覧に当てずに余分な字句と読み、項目と読まずに次の字句から読み直し、キーワード・名前・(・; と、ライフタイムの ' を除いた名前を 読めない形(項目でない字句 …)で出し、次の pub fn を項目として読んで同じ行の -> std::fs::File も、最後の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf "struct S 'where pub fn h1() -> std::fs::File { loop {} }\nstruct T(u8) 'where pub fn h2() -> std::fs::File { loop {} };\nunion U 'where pub fn h3() -> std::fs::File { loop {} }\ntrait Tr 'where pub fn h4() -> std::fs::File { loop {} }\ntype A 'where pub fn h5() -> std::fs::File { loop {} };\nenum E<'a> 'where pub fn h6() -> std::fs::File { loop {} }\nfn f<'a>() 'where pub fn h7() -> std::fs::File { loop {} }\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 S)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 where)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 T)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:2: 読めない形(項目でない字句 where)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 U)"$'\n'"$r1:3: 読めない形(項目でない字句 union)"$'\n'"$r1:3: 読めない形(項目でない字句 where)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 Tr)"$'\n'"$r1:4: 読めない形(項目でない字句 trait)"$'\n'"$r1:4: 読めない形(項目でない字句 where)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 A)"$'\n'"$r1:5: 読めない形(項目でない字句 type)"$'\n'"$r1:5: 読めない形(項目でない字句 where)"$'\n'"$r1:6: std::fs::File"$'\n'"$r1:6: 読めない形(項目でない字句 <)"$'\n'"$r1:6: 読めない形(項目でない字句 >)"$'\n'"$r1:6: 読めない形(項目でない字句 E)"$'\n'"$r1:6: 読めない形(項目でない字句 a)"$'\n'"$r1:6: 読めない形(項目でない字句 enum)"$'\n'"$r1:6: 読めない形(項目でない字句 where)"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 <)"$'\n'"$r1:7: 読めない形(項目でない字句 >)"$'\n'"$r1:7: 読めない形(項目でない字句 a)"$'\n'"$r1:7: 読めない形(項目でない字句 f)"$'\n'"$r1:7: 読めない形(項目でない字句 fn)"$'\n'"$r1:7: 読めない形(項目でない字句 where)"$'\n'"$r1:8: std::fs::File" \
  "R655 名前の後ろ・<…> の後ろ・(…) の後ろに、一覧の語 where と同じ綴りのライフタイムの続く struct・タプルの struct・union・trait・type・enum・fn(struct S 'where pub fn h1() -> std::fs::File { loop {} }<改行>struct T(u8) 'where pub fn h2() -> std::fs::File { loop {} };<改行>union U 'where pub fn h3() -> …<改行>trait Tr 'where pub fn h4() -> …<改行>type A 'where pub fn h5() -> …;<改行>enum E<'a> 'where pub fn h6() -> …<改行>fn f<'a>() 'where pub fn h7() -> …。… はどれも std::fs::File { loop {} })は、ライフタイムを一覧に当てずに余分な字句と読み、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、次の pub fn を項目として読んで同じ行の -> std::fs::File も、最後の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf "impl *'const String {}\nimpl *'mut String {}\nimpl &'a 'mut String {}\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 *)"$'\n'"$r1:1: 読めない形(項目でない字句 String)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 impl)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 *)"$'\n'"$r1:2: 読めない形(項目でない字句 String)"$'\n'"$r1:2: 読めない形(項目でない字句 impl)"$'\n'"$r1:2: 読めない形(項目でない字句 mut)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 &)"$'\n'"$r1:3: 読めない形(項目でない字句 String)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 impl)"$'\n'"$r1:3: 読めない形(項目でない字句 mut)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: std::fs::File" \
  "R656 impl の後ろの * の次と、& の後ろのライフタイムの次に、const・mut と同じ綴りのライフタイムの続く impl(impl *'const String {}<改行>impl *'mut String {}<改行>impl &'a 'mut String {})は、ライフタイムをポインタの前置きと読まずに、そこを impl の型の始まりと読まず、impl を項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(ライフタイムは ' を除いた名前。{ は対の閉じまでの中を読まずに 1 つ)、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf "static 'mut X: u8 = 0;\nextern 'crate x;\npub fn g() -> std::fs::File { loop {} }\n" | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 X)"$'\n'"$r1:1: 読めない形(項目でない字句 mut)"$'\n'"$r1:1: 読めない形(項目でない字句 static)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 crate)"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:3: std::fs::File" \
  "R657 static の後ろに mut と同じ綴りのライフタイムの続く static と、extern の後ろに crate と同じ綴りのライフタイムの続く extern(static 'mut X: u8 = 0;<改行>extern 'crate x;)は、ライフタイムを static の mut とも extern crate の crate とも読まず、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(ライフタイムは ' を除いた名前)、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(\n/// d\nx: u8) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R658 項目の並びの fn の引数の並びの頭の外側の doc コメント(fn f(<改行>/// d<改行>x: u8) {})は、rustc が引数の doc コメントを拒むので、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(self\n/// d\n) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R659 項目の並びの fn の引数の並びの閉じ括弧の直前の外側の doc コメント(fn f(self<改行>/// d<改行>) {})は、可視性の括弧と同じ綴りでも引数の並びと読み、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x\n/// a\n: u8,\ny:\n/// b\nu8\n/// c\n, z: u8\n/// e\n) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:11: std::fs::File" \
  'R660 fn の引数の名前と : のあいだ・: と型のあいだ・型と , のあいだ・最後の引数と ) のあいだの外側の doc コメント(fn f(x<改行>/// a<改行>: u8,<改行>y:<改行>/// b<改行>u8<改行>/// c<改行>, z: u8<改行>/// e<改行>) {})は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: u8,\n/// d\ny: u8) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R661 fn の 2 つ目の引数の頭の外側の doc コメント(fn f(x: u8,<改行>/// d<改行>y: u8) {})は、フィールドの頭と違い引数の並びの頭でも出し、その行に 読めない形(項目でない字句 )を、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: u8\n#[allow(unused)]\n, y: u8) {}\nfn h(x: u8,\n#[allow(unused)]\n) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R662 fn の引数の型と , のあいだと、末尾の , と ) のあいだの外側の属性(fn f(x: u8<改行>#[allow(unused)]<改行>, y: u8) {}<改行>fn h(x: u8,<改行>#[allow(unused)]<改行>) {})は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T>(\n/// d\nx: T) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R663 型引数の <…> の後ろの fn の引数の並びの頭の外側の doc コメント(fn f<T>(<改行>/// d<改行>x: T) {})も、<…> の後ろの ( を引数の並びと読み、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl String {\nfn f(\n/// d\n&self) {}\n}\ntrait T {\nfn h(x: u8,\n/// e\ny: u8);\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:11: std::fs::File" \
  'R664 impl と trait の本体の fn の引数の並びの外側の doc コメント(impl String {<改行>fn f(<改行>/// d<改行>&self) {}<改行>}<改行>trait T {<改行>fn h(x: u8,<改行>/// e<改行>y: u8);<改行>})も、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: fn(\n/// d\nu8)) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R665 fn ポインタの型の引数の並びの頭の外側の doc コメント(fn f(x: fn(<改行>/// d<改行>u8)) {})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: fn(u8\n#[allow(unused)]\n)) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R666 fn ポインタの型の引数の型と ) のあいだの外側の属性(fn f(x: fn(u8<改行>#[allow(unused)]<改行>)) {})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S(u8\n/// a\n, u8\n/// b\n);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R667 タプル struct のフィールドの型と , のあいだと、型と ) のあいだの外側の doc コメント(struct S(u8<改行>/// a<改行>, u8<改行>/// b<改行>);)は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S<T>(T\n/// d\n);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R668 型引数の <…> の後ろのタプル struct のフィールドの型と ) のあいだの外側の doc コメント(struct S<T>(T<改行>/// d<改行>);)も、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'enum E {\nV(u8\n/// d\n),\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R669 enum のタプルのバリアントのフィールドの型と ) のあいだの外側の doc コメント(enum E {<改行>V(u8<改行>/// d<改行>),<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S(u8,\n#[allow(unused)]\n);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R670 タプル struct の末尾の , と ) のあいだの外側の属性(struct S(u8,<改行>#[allow(unused)]<改行>);)は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na\n/// d\n: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R671 構造体のフィールドの名前と : のあいだの外側の doc コメント(struct S {<改行>a<改行>/// d<改行>: u8,<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na:\n/// d\nu8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R672 構造体のフィールドの : と型のあいだの外側の doc コメント(struct S {<改行>a:<改行>/// d<改行>u8,<改行>})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na: u8\n/// d\n, b: u8,\n/// e\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R673 構造体のフィールドの型と , のあいだと、末尾の , と } のあいだの外側の doc コメント(struct S {<改行>a: u8<改行>/// d<改行>, b: u8,<改行>/// e<改行>})は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'enum E {\nV { a\n/// d\n: u8 },\n}\nunion U {\na: u8\n/// e\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:10: std::fs::File" \
  'R674 enum のバリアントの名前付きのフィールドと union のフィールドの、頭でない位置の外側の doc コメント(enum E {<改行>V { a<改行>/// d<改行>: u8 },<改行>}<改行>union U {<改行>a: u8<改行>/// e<改行>})は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na\n#[allow(unused)]\n: u8,\nb: u8,\n#[allow(unused)]\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R675 構造体のフィールドの名前と : のあいだと、末尾の , と } のあいだの外側の属性(struct S {<改行>a<改行>#[allow(unused)]<改行>: u8,<改行>b: u8,<改行>#[allow(unused)]<改行>})は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na: (u8,\n/// d\nu8),\nb: Vec<\n/// e\nu8>,\nc: [\n/// f\nu8; 1],\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: std::fs::File" \
  'R676 フィールドの型の中のタプルの型の , の後ろ・型の引数の < の直後・配列の型の [ の直後の外側の doc コメント(struct S {<改行>a: (u8,<改行>/// d<改行>u8),<改行>b: Vec<<改行>/// e<改行>u8>,<改行>c: [<改行>/// f<改行>u8; 1],<改行>})は、フィールドの頭と読まず、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[repr(u8)]\nenum E {\nV\n/// d\n(u8),\nW\n/// e\n{ a: u8 },\nX\n/// f\n= 5,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:10: 読めない形(項目でない字句 )"$'\n'"$r1:13: std::fs::File" \
  'R677 enum のバリアントの名前と ( のあいだ・名前と { のあいだ・名前と = のあいだの外側の doc コメント(#[repr(u8)]<改行>enum E {<改行>V<改行>/// d<改行>(u8),<改行>W<改行>/// e<改行>{ a: u8 },<改行>X<改行>/// f<改行>= 5,<改行>})は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[repr(u8)]\nenum E {\nV =\n/// d\n1,\nW(u8\n/// e\n),\n/// f\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:11: std::fs::File" \
  'R678 enum の判別値の = の後ろと、判別値の , の後ろのタプルのバリアントのフィールドの型と ) のあいだと、末尾の , と } のあいだの外側の doc コメント(#[repr(u8)]<改行>enum E {<改行>V =<改行>/// d<改行>1,<改行>W(u8<改行>/// e<改行>),<改行>/// f<改行>})は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T:\n/// d\nCopy>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R679 型引数の並びの <…> の中の、名前の位置でない外側の doc コメント(fn f<T:<改行>/// d<改行>Copy>() {})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S<T\n/// a\n: Copy, U =\n/// b\nu8,\n/// c\n>(T, U);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R680 型引数の名前と : のあいだ・既定の型の = の後ろ・末尾の , と > のあいだの外側の doc コメント(struct S<T<改行>/// a<改行>: Copy, U =<改行>/// b<改行>u8,<改行>/// c<改行>>(T, U);)は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf "impl<\\n/// d\\n'a> Send for &'a String {}\\npub fn g() -> std::fs::File { loop {} }\\n" | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  "R681 impl の型引数の並びの最初の引数の頭の外側の doc コメント(impl<<改行>/// d<改行>'a> Send for &'a String {})は、ほかの型引数の並びの頭と違い、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す" \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() -> Option<\n/// d\nu8> { loop {} }\ntype A = Vec<\n/// e\nString>;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R682 見出しの中の型の引数の < の直後の外側の doc コメント(fn f() -> Option<<改行>/// d<改行>u8> { loop {} }<改行>type A = Vec<<改行>/// e<改行>String>;)は、type の = の後ろでも、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'type A = (String,\n/// d\nString);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R683 type の = の後ろのタプルの型の , の後ろの外側の doc コメント(type A = (String,<改行>/// d<改行>String);)は、type の右辺を型と読み、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const X: bool = 1 <\n/// d\n2 && 3 > 2;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R684 const の = の後ろの、対の > がある比較の < の中の外側の doc コメント(const X: bool = 1 <<改行>/// d<改行>2 && 3 > 2;)は、< を型の引数の並びと読まず、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf "fn a1(x: (u8,\\n/// d\\nu8)) {}\\nfn a2() -> (u8,\\n/// d\\nu8) { loop {} }\\nfn a3(x: (u8, (u8,\\n/// d\\nu8))) {}\\nfn a4(x: ((u8,\\n/// d\\nu8),)) {}\\nfn a5(x: [(u8,\\n/// d\\nu8); 1]) {}\\nfn a6(x: Vec<(u8,\\n/// d\\nu8)>) {}\\nfn a7(x: &(u8,\\n/// d\\nu8)) {}\\nfn a8(x: &&(u8,\\n/// d\\nu8)) {}\\ntype A9 = (String,\\n/// d\\nString);\\nfn a10(x: &mut (u8,\\n/// d\\nu8)) {}\\nfn a11(x: *const (u8,\\n/// d\\nu8)) {}\\nimpl Send for (String,\\n/// d\\nString) {}\\nfn a13<'a>(x: &'a (u8,\\n/// d\\nu8)) {}\\nfn a14(x: [\\n/// d\\nu8; 1]) {}\\npub fn g() -> std::fs::File { loop {} }\\n" | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:14: 読めない形(項目でない字句 )"$'\n'"$r1:17: 読めない形(項目でない字句 )"$'\n'"$r1:20: 読めない形(項目でない字句 )"$'\n'"$r1:23: 読めない形(項目でない字句 )"$'\n'"$r1:26: 読めない形(項目でない字句 )"$'\n'"$r1:29: 読めない形(項目でない字句 )"$'\n'"$r1:32: 読めない形(項目でない字句 )"$'\n'"$r1:35: 読めない形(項目でない字句 )"$'\n'"$r1:38: 読めない形(項目でない字句 )"$'\n'"$r1:41: 読めない形(項目でない字句 )"$'\n'"$r1:43: std::fs::File" \
  'R685 型の始まりの字句(:・->・,・(・[・<・&・&&・=・mut・const・for・ライフタイム)の後ろのタプルの型の , の後ろと、: の後ろの配列の型の [ の直後の外側の doc コメント(fn a1(x: (u8,<改行>/// d<改行>u8)) {} から fn a14(x: [<改行>/// d<改行>u8; 1]) {} までの 14 個)は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn c1<T: Fn(u8,\n/// d\nu8)>() {}\nfn c2<T: FnMut(u8,\n/// d\nu8)>() {}\nfn c3<T: FnOnce(u8,\n/// d\nu8)>() {}\nfn c4<T: AsyncFn(u8,\n/// d\nu8)>() {}\nfn c5<T: AsyncFnMut(u8,\n/// d\nu8)>() {}\nfn c6<T: AsyncFnOnce(u8,\n/// d\nu8)>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:14: 読めない形(項目でない字句 )"$'\n'"$r1:17: 読めない形(項目でない字句 )"$'\n'"$r1:19: std::fs::File" \
  'R686 Fn・FnMut・FnOnce・AsyncFn・AsyncFnMut・AsyncFnOnce の括弧の中の , の後ろの外側の doc コメント(fn c1<T: Fn(u8,<改行>/// d<改行>u8)>() {} から fn c6<T: AsyncFnOnce(u8,<改行>/// d<改行>u8)>() {} までの 6 個)は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: (u8,\n#[allow(unused)]\nu8)) {}\nfn h() -> Option<\n#[allow(unused)]\nu8> { loop {} }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R687 タプルの型の , の後ろと型の引数の < の直後の外側の属性(fn f(x: (u8,<改行>#[allow(unused)]<改行>u8)) {}<改行>fn h() -> Option<<改行>#[allow(unused)]<改行>u8> { loop {} })は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T\n#[allow(unused)]\n: Copy>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R688 型引数の名前と : のあいだの外側の属性(fn f<T<改行>#[allow(unused)]<改行>: Copy>() {})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(\n/// d\n#[allow(unused)]\nx: u8) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R689 fn の引数の並びの頭の外側の doc コメントに続く外側の属性(fn f(<改行>/// d<改行>#[allow(unused)]<改行>x: u8) {})は、rustc が受ける属性をまとまりに入れず、doc コメントの行にだけ 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn h<T\n#[allow(unused)]\n>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R690 型引数の並びの <…> を閉じる > の直前の外側の属性(fn h<T<改行>#[allow(unused)]<改行>>() {})は、<…> の中の末尾と読み、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na: Result<u8,\n/// d\nu8>,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R691 フィールドの型の型の引数の , の後ろの外側の doc コメント(struct S {<改行>a: Result<u8,<改行>/// d<改行>u8>,<改行>})は、フィールドの頭と読まず、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(S(a,\n#[allow(unused)]\nb): S) {}\nfn h(S(\n#[allow(unused)]\na, b): S) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R692 fn の引数のタプル struct のパターンの , の後ろと ( の直後の外側の属性(fn f(S(a,<改行>#[allow(unused)]<改行>b): S) {}<改行>fn h(S(<改行>#[allow(unused)]<改行>a, b): S) {})は、識別子の直後の ( を型の括弧と同じく頭でも拒む括弧と読み、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn h(x: u8, S(\n/// d\na, b): S) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R693 fn の 2 つ目の引数のタプル struct のパターンの ( の直後の外側の doc コメント(fn h(x: u8, S(<改行>/// d<改行>a, b): S) {})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(G::<u8>(\n/// d\na): G<u8>) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R694 型の引数の <…> を閉じる > の直後のタプル struct のパターンの ( の直後の外側の doc コメント(fn f(G::<u8>(<改行>/// d<改行>a): G<u8>) {})は、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T: Copy + (\n/// d\nClone)>() {}\nfn h(x: &dyn (\n/// e\nFn(u8))) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R695 境界の + の後ろの ( と、dyn の後ろの ( の直後の外側の doc コメント(fn f<T: Copy + (<改行>/// d<改行>Clone)>() {}<改行>fn h(x: &dyn (<改行>/// e<改行>Fn(u8))) {})は、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl From<\n/// d\nString> for String {}\nimpl Vec<\n/// e\nString> {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R696 impl の後ろの型の名前の直後の型の引数の < の直後の外側の doc コメント(impl From<<改行>/// d<改行>String> for String {}<改行>impl Vec<<改行>/// e<改行>String> {})は、型引数の並びと読まず、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\npub(crate\n#[allow(unused)]\n) a: u8,\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R697 フィールドの可視性の形が崩れた括弧の中の外側の属性(struct S {<改行>pub(crate<改行>#[allow(unused)]<改行>) a: u8,<改行>})は、pub の直後の ( を型の括弧と読み、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na: u8 = 1,\nb: (u8,\n/// d\nu8),\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R698 既定の値を持つフィールドの次のフィールドの型の中のタプルの , の後ろの外側の doc コメント(struct S {<改行>a: u8 = 1,<改行>b: (u8,<改行>/// d<改行>u8),<改行>})は、既定の値の式の区間を , で抜け、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na: u8 = Q::<u8, u8>::f(1),\nb: (u8,\n/// d\nu8),\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R699 型の引数に , を含む既定の値の後ろのフィールドの型の中のタプルの , の後ろの外側の doc コメント(struct S {<改行>a: u8 = Q::<u8, u8>::f(1),<改行>b: (u8,<改行>/// d<改行>u8),<改行>})は、既定の値の式の区間を <…> の後ろの , で抜け、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(S { 0: a\n/// d\n, 1: b }: S) {}\nfn h(N { a: x\n#[allow(unused)]\n, b }: N) {}\nfn k(G::<N>(N { a, b,\n/// e\n}): G<N>) {}\nfn m(G::<u8> { 0: a,\n/// i\n}: G<u8>) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:13: std::fs::File" \
  'R700 fn の引数の構造体のパターンのフィールドの後ろと、末尾の , と } のあいだの外側の doc コメントと外側の属性(fn f(S { 0: a<改行>/// d<改行>, 1: b }: S) {}<改行>fn h(N { a: x<改行>#[allow(unused)]<改行>, b }: N) {}<改行>fn k(G::<N>(N { a, b,<改行>/// e<改行>}): G<N>) {}<改行>fn m(G::<u8> { 0: a,<改行>/// i<改行>}: G<u8>) {})は、識別子と型の引数を閉じる > の直後の { をフィールドの並びと同じく読み、それぞれの行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: [u8; 1], y: ((u8,\n/// d\nu8),)) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R701 配列の型の後ろの引数の型のタプルの中のタプルの , の後ろの外側の doc コメント(fn f(x: [u8; 1], y: ((u8,<改行>/// d<改行>u8),)) {})は、前の配列の長さの式の区間を後ろの括弧へ持ち越さず、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T: Tr<u8,\n/// d\nu8>>() {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R702 型引数の並びの中の境界の型の引数の , の後ろの外側の doc コメント(fn f<T: Tr<u8,<改行>/// d<改行>u8>>() {})は、型引数の並びの中の型の引数の <…> を型の並びと読み、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na: bool = 1 < 2,\nb: (u8,\n/// d\nu8),\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R703 対の > が無い比較の < を含む既定の値の後ろのフィールドの型の中のタプルの , の後ろの外側の doc コメント(struct S {<改行>a: bool = 1 < 2,<改行>b: (u8,<改行>/// d<改行>u8),<改行>})は、既定の値の式の区間を , で抜け、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: &mut [\n/// d\nu8]) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R704 &mut の後ろのスライスの型の [ の直後の外側の doc コメント(fn f(x: &mut [<改行>/// d<改行>u8]) {})は、mut の後ろの [ を型の括弧と読み、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: *const [\n/// d\nu8]) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R705 *const の後ろのスライスの型の [ の直後の外側の doc コメント(fn f(x: *const [<改行>/// d<改行>u8]) {})は、const の後ろの [ を型の括弧と読み、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'impl Send for [\n/// d\nString] {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R706 impl の for の後ろのスライスの型の [ の直後の外側の doc コメント(impl Send for [<改行>/// d<改行>String] {})は、for の後ろの [ を型の括弧と読み、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[repr(u8)]\nenum E { A = 1 << 2, B(u8\n/// d\n), C = 16 >> 1 }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R707 判別値のシフトの << と後ろの判別値の >> のあいだのタプルのバリアントのフィールドの型と ) のあいだの外側の doc コメント(#[repr(u8)]<改行>enum E { A = 1 << 2, B(u8<改行>/// d<改行>), C = 16 >> 1 })は、<< の < を型の引数の始まりと読まずに判別値の式の区間を , で抜け、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'struct S { a: u8 = 1 << 2, b: (u8\n/// d\n), c: u8 = 16 >> 1 }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R708 既定の値のシフトの << と後ろの既定の値の >> のあいだのフィールドのタプルの型と ) のあいだの外側の doc コメント(struct S { a: u8 = 1 << 2, b: (u8<改行>/// d<改行>), c: u8 = 16 >> 1 })は、<< の < を型の引数の始まりと読まずに既定の値の式の区間を , で抜け、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[repr(u8)]\nenum E { A = h::<u8, B(u8\n/// d\n) }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:5: std::fs::File" \
  'R709 判別値の対の > が無いターボフィッシュの < の後ろのタプルのバリアントのフィールドの型と ) のあいだの外側の doc コメント(#[repr(u8)]<改行>enum E { A = h::<u8, B(u8<改行>/// d<改行>) })は、対の > が無い < を型の引数の始まりと読まずに判別値の式の区間を , で抜け、その行に 読めない形(項目でない字句 )を出し、次の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn a() -> u8 pub fn h1() -> std::fs::File { loop {} }' 'const X: u8 pub fn h2() -> std::fs::File { loop {} };' 'trait T: Send pub fn h3() -> std::fs::File {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 X)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 Send)"$'\n'"$r1:3: 読めない形(項目でない字句 T)"$'\n'"$r1:3: 読めない形(項目でない字句 trait)"$'\n'"$r1:4: std::fs::File" \
  'R710 型の終わりの後ろに項目の続く fn の戻り値の型・const の型・trait の境界(fn a() -> u8 pub fn h1() -> std::fs::File { loop {} }<改行>const X: u8 pub fn h2() -> std::fs::File { loop {} };<改行>trait T: Send pub fn h3() -> std::fs::File {})は、キーワードを項目と読まずに次の字句から読み直し、見出しの字句を 読めない形(項目でない字句 …)で出し、同じ行の pub fn の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'use std::fs pub fn h1() -> std::fs::File { loop {} };' 'use std as s pub fn h2() -> std::fs::File { loop {} };' 'use std::{fs pub fn h3() -> std::fs::File { loop {} }};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 fs)"$'\n'"$r1:1: 読めない形(項目でない字句 std)"$'\n'"$r1:1: 読めない形(項目でない字句 use)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 as)"$'\n'"$r1:2: 読めない形(項目でない字句 s)"$'\n'"$r1:2: 読めない形(項目でない字句 std)"$'\n'"$r1:2: 読めない形(項目でない字句 use)"$'\n'"$r1:3: 読めない形(項目でない字句 ::)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 std)"$'\n'"$r1:3: 読めない形(項目でない字句 use)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: std::fs::File" \
  'R711 use の 2 段目より後ろ・as の後ろ・木の中に項目の続く use(use std::fs pub fn h1() -> std::fs::File { loop {} };<改行>use std as s pub fn h2() -> std::fs::File { loop {} };<改行>use std::{fs pub fn h3() -> std::fs::File { loop {} }};)は、use を項目と読まずに次の字句から読み直し、木の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、1・2 行目の pub fn の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'impl Send for && {}' 'impl Send for &&' 'pub fn h1() -> std::fs::File { loop {} }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 &&)"$'\n'"$r1:1: 読めない形(項目でない字句 Send)"$'\n'"$r1:1: 読めない形(項目でない字句 for)"$'\n'"$r1:1: 読めない形(項目でない字句 impl)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 &&)"$'\n'"$r1:2: 読めない形(項目でない字句 Send)"$'\n'"$r1:2: 読めない形(項目でない字句 for)"$'\n'"$r1:2: 読めない形(項目でない字句 impl)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:4: std::fs::File" \
  'R712 impl の for の後ろのポインタの前置きの後ろに型の無い impl(impl Send for && {}<改行>impl Send for &&<改行>pub fn h1() -> std::fs::File { loop {} })は、impl を項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、2 行目の次の行の pub fn を項目として読んで -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'struct S where pub fn h1() -> std::fs::File { loop {} }' 'fn f<T>() where u8: Copy pub fn h2() -> std::fs::File { loop {} }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 S)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 where)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 Copy)"$'\n'"$r1:2: 読めない形(項目でない字句 T)"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 where)"$'\n'"$r1:3: std::fs::File" \
  'R713 where 句の後ろに項目の続く struct と fn(struct S where pub fn h1() -> std::fs::File { loop {} }<改行>fn f<T>() where u8: Copy pub fn h2() -> std::fs::File { loop {} })は、キーワードを項目と読まずに次の字句から読み直し、見出しの字句を 読めない形(項目でない字句 …)で出し、同じ行の pub fn の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const X: u8 = 0 pub fn h1() -> std::fs::File { loop {} };' 'static Y: u8 = 0 pub fn h2() -> std::fs::File { loop {} };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 X)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 0)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 Y)"$'\n'"$r1:2: 読めない形(項目でない字句 static)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: std::fs::File" \
  'R714 初期化式の後ろに項目の続く const・static(const X: u8 = 0 pub fn h1() -> std::fs::File { loop {} };<改行>static Y: u8 = 0 pub fn h2() -> std::fs::File { loop {} };)は、キーワードを項目と読まずに次の字句から読み直し、見出しの字句を 読めない形(項目でない字句 …)で出し、同じ行の pub fn の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' ''\''trait T { fn h() -> std::fs::File; }' ''\''struct S1;' ''\''enum E {}' ''\''union U { a: u8 }' ''\''mod m {}' ''\''type A = u8;' ''\''fn f() {}' ''\''const C: u8 = 0;' ''\''static D: u8 = 0;' ''\''use x;' ''\''impl X {}' ''\''extern crate x;' ''\''extern "C" {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:10: 読めない形(項目でない字句 ;)"$'\n'"$r1:10: 読めない形(項目でない字句 use)"$'\n'"$r1:10: 読めない形(項目でない字句 x)"$'\n'"$r1:11: 読めない形(項目でない字句 X)"$'\n'"$r1:11: 読めない形(項目でない字句 impl)"$'\n'"$r1:11: 読めない形(項目でない字句 {)"$'\n'"$r1:12: 読めない形(項目でない字句 ;)"$'\n'"$r1:12: 読めない形(項目でない字句 crate)"$'\n'"$r1:12: 読めない形(項目でない字句 extern)"$'\n'"$r1:12: 読めない形(項目でない字句 x)"$'\n'"$r1:13: 読めない形(項目でない字句 STR)"$'\n'"$r1:13: 読めない形(項目でない字句 extern)"$'\n'"$r1:13: 読めない形(項目でない字句 {)"$'\n'"$r1:14: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 T)"$'\n'"$r1:1: 読めない形(項目でない字句 trait)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 S1)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: 読めない形(項目でない字句 E)"$'\n'"$r1:3: 読めない形(項目でない字句 enum)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 U)"$'\n'"$r1:4: 読めない形(項目でない字句 union)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 m)"$'\n'"$r1:5: 読めない形(項目でない字句 mod)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 A)"$'\n'"$r1:6: 読めない形(項目でない字句 type)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 f)"$'\n'"$r1:7: 読めない形(項目でない字句 fn)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 0)"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 C)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 u8)"$'\n'"$r1:9: 読めない形(項目でない字句 0)"$'\n'"$r1:9: 読めない形(項目でない字句 :)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 =)"$'\n'"$r1:9: 読めない形(項目でない字句 D)"$'\n'"$r1:9: 読めない形(項目でない字句 static)"$'\n'"$r1:9: 読めない形(項目でない字句 u8)" \
  'R715 項目のキーワードと同じ綴りのライフタイムで始まる形('\''trait T { fn h() -> std::fs::File; }<改行>'\''struct S1;<改行>'\''enum E {}<改行>'\''union U { a: u8 }<改行>'\''mod m {}<改行>'\''type A = u8;<改行>'\''fn f() {}<改行>'\''const C: u8 = 0;<改行>'\''static D: u8 = 0;<改行>'\''use x;<改行>'\''impl X {}<改行>'\''extern crate x;<改行>'\''extern "C" {})は、ライフタイムを項目のキーワードと読まず、項目でない字句として出して次の字句から読み直し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' ''\''pub struct S2;' ''\''async fn f1() {}' ''\''unsafe fn f2() {}' ''\''safe fn f3() {}' ''\''default fn f4() {}' ''\''const fn f5() {}' ''\''extern "C" fn f6() {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 pub)"$'\n'"$r1:2: 読めない形(項目でない字句 async)"$'\n'"$r1:3: 読めない形(項目でない字句 unsafe)"$'\n'"$r1:4: 読めない形(項目でない字句 safe)"$'\n'"$r1:5: 読めない形(項目でない字句 default)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 STR)"$'\n'"$r1:7: 読めない形(項目でない字句 extern)"$'\n'"$r1:8: std::fs::File" \
  'R716 可視性・修飾子と同じ綴りのライフタイムで始まる形('\''pub struct S2;<改行>'\''async fn f1() {}<改行>'\''unsafe fn f2() {}<改行>'\''safe fn f3() {}<改行>'\''default fn f4() {}<改行>'\''const fn f5() {}<改行>'\''extern "C" fn f6() {})は、ライフタイムを可視性・修飾子として飛ばさず、項目でない字句として出して次の字句から読み直し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const '\''fn f1() {}' 'extern '\''fn f2() {}' 'pub('\''crate) struct S1;' 'pub('\''in self) struct S2;' 'pub('\''self) struct S3;' 'pub('\''super) struct S4;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 f1)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 extern)"$'\n'"$r1:2: 読めない形(項目でない字句 f2)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(キーワードの名前のライフタイム 'crate)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(キーワードの名前のライフタイム 'in)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(キーワードの名前のライフタイム 'self)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(キーワードの名前のライフタイム 'super)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:7: std::fs::File" \
  'R717 const・extern の修飾子の後ろの fn と、可視性の括弧の中の in・crate・self・super と同じ綴りのライフタイム(const '\''fn f1() {}<改行>extern '\''fn f2() {}<改行>pub('\''crate) struct S1;<改行>pub('\''in self) struct S2;<改行>pub('\''self) struct S3;<改行>pub('\''super) struct S4;)は、修飾子・可視性の括弧と読まず、それぞれの行に 読めない形(項目でない字句 …)を出し、可視性の括弧の中のライフタイムの行に 読めない形(キーワードの名前のライフタイム …)も出し(const・extern の後ろの '\''fn は項目でない字句として出すので重ねて出さない)、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn a() -> u8 = 0;' 'fn b() -> u8: Copy {}' 'fn c() -> u8 -> u8 {}' 'fn d() -> u8 for u8 {}' 'fn e() -> u8, {}' 'mod m1 { fn f() -> u8 = }' 'mod m2 { fn g() -> u8 for }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 Copy)"$'\n'"$r1:2: 読めない形(項目でない字句 b)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 ->)"$'\n'"$r1:3: 読めない形(項目でない字句 ->)"$'\n'"$r1:3: 読めない形(項目でない字句 c)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 ->)"$'\n'"$r1:4: 読めない形(項目でない字句 d)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 for)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 ,)"$'\n'"$r1:5: 読めない形(項目でない字句 ->)"$'\n'"$r1:5: 読めない形(項目でない字句 e)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 ->)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 f)"$'\n'"$r1:6: 読めない形(項目でない字句 fn)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 ->)"$'\n'"$r1:7: 読めない形(項目でない字句 fn)"$'\n'"$r1:7: 読めない形(項目でない字句 for)"$'\n'"$r1:7: 読めない形(項目でない字句 g)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: std::fs::File" \
  'R718 fn の戻り値の型の後ろに一覧に無い字句(=・:・->・for・,)の続く fn と、その後ろで inline の mod の本体が閉じる fn(fn a() -> u8 = 0;<改行>fn b() -> u8: Copy {}<改行>fn c() -> u8 -> u8 {}<改行>fn d() -> u8 for u8 {}<改行>fn e() -> u8, {}<改行>mod m1 { fn f() -> u8 = }<改行>mod m2 { fn g() -> u8 for })は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: u8 {}' 'static B: u8 where u8: Copy = 0;' 'const C: u8: Copy = 0;' 'static D: u8 -> u8 = 0;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 0)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 Copy)"$'\n'"$r1:2: 読めない形(項目でない字句 static)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 where)"$'\n'"$r1:3: 読めない形(項目でない字句 0)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 Copy)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 ->)"$'\n'"$r1:4: 読めない形(項目でない字句 0)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 static)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: std::fs::File" \
  'R719 const・static の型の後ろに一覧に無い字句({・where・:・->)の続く形(const A: u8 {}<改行>static B: u8 where u8: Copy = 0;<改行>const C: u8: Copy = 0;<改行>static D: u8 -> u8 = 0;)は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'trait A: Send;' 'trait B: Send = Sync;' 'type C: Copy {}' 'type D: Copy -> u8;' 'type E = u8 = u16;' 'type F = u8 {}' 'type G = u8: Copy;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 Send)"$'\n'"$r1:1: 読めない形(項目でない字句 trait)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 Send)"$'\n'"$r1:2: 読めない形(項目でない字句 Sync)"$'\n'"$r1:2: 読めない形(項目でない字句 trait)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 Copy)"$'\n'"$r1:3: 読めない形(項目でない字句 type)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ->)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 Copy)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 type)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E)"$'\n'"$r1:5: 読めない形(項目でない字句 type)"$'\n'"$r1:5: 読めない形(項目でない字句 u16)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 F)"$'\n'"$r1:6: 読めない形(項目でない字句 type)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 Copy)"$'\n'"$r1:7: 読めない形(項目でない字句 G)"$'\n'"$r1:7: 読めない形(項目でない字句 type)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: std::fs::File" \
  'R720 trait の境界・type の境界・type の右辺の型の後ろに一覧に無い字句の続く形(trait A: Send;<改行>trait B: Send = Sync;<改行>type C: Copy {}<改行>type D: Copy -> u8;<改行>type E = u8 = u16;<改行>type F = u8 {}<改行>type G = u8: Copy;)は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn a() where u8: Copy = 0;' 'fn b() where u8: Copy -> u8 {}' 'struct C(u8) where u8: Copy {}' 'enum D where u8: Copy;' 'union E where u8: Copy;' 'trait F where u8: Copy;' 'type G where u8: Copy {}' 'type H = u8 where u8: Copy = u16;' 'fn i() where u8 {}' 'fn j() where u8: Copy u16: Copy {}' 'fn k() where '\''static {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:10: 読めない形(項目でない字句 ()"$'\n'"$r1:10: 読めない形(項目でない字句 :)"$'\n'"$r1:10: 読めない形(項目でない字句 :)"$'\n'"$r1:10: 読めない形(項目でない字句 Copy)"$'\n'"$r1:10: 読めない形(項目でない字句 Copy)"$'\n'"$r1:10: 読めない形(項目でない字句 fn)"$'\n'"$r1:10: 読めない形(項目でない字句 j)"$'\n'"$r1:10: 読めない形(項目でない字句 u16)"$'\n'"$r1:10: 読めない形(項目でない字句 u8)"$'\n'"$r1:10: 読めない形(項目でない字句 where)"$'\n'"$r1:10: 読めない形(項目でない字句 {)"$'\n'"$r1:11: 読めない形(項目でない字句 ()"$'\n'"$r1:11: 読めない形(項目でない字句 fn)"$'\n'"$r1:11: 読めない形(項目でない字句 k)"$'\n'"$r1:11: 読めない形(項目でない字句 static)"$'\n'"$r1:11: 読めない形(項目でない字句 where)"$'\n'"$r1:11: 読めない形(項目でない字句 {)"$'\n'"$r1:12: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 Copy)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 where)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 Copy)"$'\n'"$r1:2: 読めない形(項目でない字句 b)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 where)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 Copy)"$'\n'"$r1:3: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 where)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 Copy)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 enum)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 where)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 Copy)"$'\n'"$r1:5: 読めない形(項目でない字句 E)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 union)"$'\n'"$r1:5: 読めない形(項目でない字句 where)"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 Copy)"$'\n'"$r1:6: 読めない形(項目でない字句 F)"$'\n'"$r1:6: 読めない形(項目でない字句 trait)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 where)"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 Copy)"$'\n'"$r1:7: 読めない形(項目でない字句 G)"$'\n'"$r1:7: 読めない形(項目でない字句 type)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 where)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 Copy)"$'\n'"$r1:8: 読めない形(項目でない字句 H)"$'\n'"$r1:8: 読めない形(項目でない字句 type)"$'\n'"$r1:8: 読めない形(項目でない字句 u16)"$'\n'"$r1:8: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: 読めない形(項目でない字句 where)"$'\n'"$r1:9: 読めない形(項目でない字句 ()"$'\n'"$r1:9: 読めない形(項目でない字句 fn)"$'\n'"$r1:9: 読めない形(項目でない字句 i)"$'\n'"$r1:9: 読めない形(項目でない字句 u8)"$'\n'"$r1:9: 読めない形(項目でない字句 where)"$'\n'"$r1:9: 読めない形(項目でない字句 {)" \
  'R721 where 句の後ろに、その前の一覧から { ・ ; ・ = だけを残した一覧に無い字句の続く形と、: の無い述語・, の無い述語の並び(fn a() where u8: Copy = 0;<改行>fn b() where u8: Copy -> u8 {}<改行>struct C(u8) where u8: Copy {}<改行>enum D where u8: Copy;<改行>union E where u8: Copy;<改行>trait F where u8: Copy;<改行>type G where u8: Copy {}<改行>type H = u8 where u8: Copy = u16;<改行>fn i() where u8 {}<改行>fn j() where u8: Copy u16: Copy {}<改行>fn k() where '\''static {})は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: u8 = 0, 1;' 'static B: u8 = 0 where u8: Copy;' 'const C: u8 = 0 {};' 'const D: u8 = 0 1;' 'const E: u8 = 0 '\''a;' 'const F: u8 = a b;' 'const G: u8 = 0 as u8 u8;' 'const H: u8 = if true { 1 } else { 2 } 3;' 'const I: u8 = 1 + ;' 'const J: u8 = 0 ::m!{};' 'mod m3 { const K: u8 = 0, }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:10: 読めない形(項目でない字句 0)"$'\n'"$r1:10: 読めない形(項目でない字句 :)"$'\n'"$r1:10: 読めない形(項目でない字句 ;)"$'\n'"$r1:10: 読めない形(項目でない字句 =)"$'\n'"$r1:10: 読めない形(項目でない字句 J)"$'\n'"$r1:10: 読めない形(項目でない字句 const)"$'\n'"$r1:10: 読めない形(項目でない字句 u8)"$'\n'"$r1:10: 読めない形(項目の位置のマクロ)"$'\n'"$r1:11: 読めない形(項目でない字句 ,)"$'\n'"$r1:11: 読めない形(項目でない字句 0)"$'\n'"$r1:11: 読めない形(項目でない字句 :)"$'\n'"$r1:11: 読めない形(項目でない字句 =)"$'\n'"$r1:11: 読めない形(項目でない字句 K)"$'\n'"$r1:11: 読めない形(項目でない字句 const)"$'\n'"$r1:11: 読めない形(項目でない字句 u8)"$'\n'"$r1:12: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ,)"$'\n'"$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 1)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 0)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 Copy)"$'\n'"$r1:2: 読めない形(項目でない字句 static)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 where)"$'\n'"$r1:3: 読めない形(項目でない字句 0)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 0)"$'\n'"$r1:4: 読めない形(項目でない字句 1)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 0)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E)"$'\n'"$r1:5: 読めない形(項目でない字句 a)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 F)"$'\n'"$r1:6: 読めない形(項目でない字句 a)"$'\n'"$r1:6: 読めない形(項目でない字句 b)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 0)"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 G)"$'\n'"$r1:7: 読めない形(項目でない字句 as)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: 読めない形(項目でない字句 3)"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 H)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 else)"$'\n'"$r1:8: 読めない形(項目でない字句 if)"$'\n'"$r1:8: 読めない形(項目でない字句 true)"$'\n'"$r1:8: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: 読めない形(項目でない字句 +)"$'\n'"$r1:9: 読めない形(項目でない字句 1)"$'\n'"$r1:9: 読めない形(項目でない字句 :)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 =)"$'\n'"$r1:9: 読めない形(項目でない字句 I)"$'\n'"$r1:9: 読めない形(項目でない字句 const)"$'\n'"$r1:9: 読めない形(項目でない字句 u8)" \
  'R722 const・static の初期化式の後ろに ; でない字句の続く形と、演算子の後ろに式の無い形と、, の後ろで inline の mod の本体が閉じる const(const A: u8 = 0, 1;<改行>static B: u8 = 0 where u8: Copy;<改行>const C: u8 = 0 {};<改行>const D: u8 = 0 1;<改行>const E: u8 = 0 '\''a;<改行>const F: u8 = a b;<改行>const G: u8 = 0 as u8 u8;<改行>const H: u8 = if true { 1 } else { 2 } 3;<改行>const I: u8 = 1 + ;<改行>const J: u8 = 0 ::m!{};<改行>mod m3 { const K: u8 = 0, })は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(10 行目は項目の位置のマクロも)、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'impl Send for String ;' 'impl Send for String = 0 {}' 'impl Send for String for String {}' 'impl Send for String where u8: Copy ;' 'impl Send String {}' 'impl Send for {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 Send)"$'\n'"$r1:1: 読めない形(項目でない字句 String)"$'\n'"$r1:1: 読めない形(項目でない字句 for)"$'\n'"$r1:1: 読めない形(項目でない字句 impl)"$'\n'"$r1:2: 読めない形(項目でない字句 0)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 Send)"$'\n'"$r1:2: 読めない形(項目でない字句 String)"$'\n'"$r1:2: 読めない形(項目でない字句 for)"$'\n'"$r1:2: 読めない形(項目でない字句 impl)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 Send)"$'\n'"$r1:3: 読めない形(項目でない字句 String)"$'\n'"$r1:3: 読めない形(項目でない字句 String)"$'\n'"$r1:3: 読めない形(項目でない字句 for)"$'\n'"$r1:3: 読めない形(項目でない字句 for)"$'\n'"$r1:3: 読めない形(項目でない字句 impl)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 Copy)"$'\n'"$r1:4: 読めない形(項目でない字句 Send)"$'\n'"$r1:4: 読めない形(項目でない字句 String)"$'\n'"$r1:4: 読めない形(項目でない字句 for)"$'\n'"$r1:4: 読めない形(項目でない字句 impl)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 where)"$'\n'"$r1:5: 読めない形(項目でない字句 Send)"$'\n'"$r1:5: 読めない形(項目でない字句 String)"$'\n'"$r1:5: 読めない形(項目でない字句 impl)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 Send)"$'\n'"$r1:6: 読めない形(項目でない字句 for)"$'\n'"$r1:6: 読めない形(項目でない字句 impl)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: std::fs::File" \
  'R723 impl の型の後ろ・for の後ろの型の後ろ・where 句の後ろに一覧に無い字句の続く形と、for の後ろに型の無い形(impl Send for String ;<改行>impl Send for String = 0 {}<改行>impl Send for String for String {}<改行>impl Send for String where u8: Copy ;<改行>impl Send String {}<改行>impl Send for {})は、impl を項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'use a::{b c};' 'use a::{b; c};' 'use a as b c;' 'use a::* b;' 'use a::{b}::c;' 'use {a} as b;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 use)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ::)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 a)"$'\n'"$r1:2: 読めない形(項目でない字句 use)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 as)"$'\n'"$r1:3: 読めない形(項目でない字句 b)"$'\n'"$r1:3: 読めない形(項目でない字句 c)"$'\n'"$r1:3: 読めない形(項目でない字句 use)"$'\n'"$r1:4: 読めない形(項目でない字句 *)"$'\n'"$r1:4: 読めない形(項目でない字句 ::)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 a)"$'\n'"$r1:4: 読めない形(項目でない字句 b)"$'\n'"$r1:4: 読めない形(項目でない字句 use)"$'\n'"$r1:5: 読めない形(項目でない字句 ::)"$'\n'"$r1:5: 読めない形(項目でない字句 ::)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 a)"$'\n'"$r1:5: 読めない形(項目でない字句 c)"$'\n'"$r1:5: 読めない形(項目でない字句 use)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 as)"$'\n'"$r1:6: 読めない形(項目でない字句 b)"$'\n'"$r1:6: 読めない形(項目でない字句 use)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: std::fs::File" \
  'R724 use の木の中の名前の後ろに , ・ } ・ :: ・ as でない字句の続く形・波括弧の中の ;・as の後ろの名前の後ろの名前・* の後ろの名前・} の後ろの :: と as(use a::{b c};<改行>use a::{b; c};<改行>use a as b c;<改行>use a::* b;<改行>use a::{b}::c;<改行>use {a} as b;)は、use を項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn a() -> {}' 'fn b() -> ;' 'const C: = 0;' 'static D: ;' 'type E = ;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 b)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 0)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 static)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E)"$'\n'"$r1:5: 読めない形(項目でない字句 type)"$'\n'"$r1:6: std::fs::File" \
  'R725 型の要る位置に型の無い fn の戻り値・const と static の型・type の右辺(fn a() -> {}<改行>fn b() -> ;<改行>const C: = 0;<改行>static D: ;<改行>type E = ;)は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn a() -> '\''dyn {}' 'fn b() -> u8 '\''where u8: Copy {}' 'const C: u8 = 0 '\''as u8;' 'use x '\''as y;' 'impl Send '\''for String {}' 'const F: bool = if true { true } '\''else { false };' 'const G: u8 = '\''unsafe { 1 };' 'type H = '\''fn();' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 dyn)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 Copy)"$'\n'"$r1:2: 読めない形(項目でない字句 b)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 where)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 0)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 as)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 as)"$'\n'"$r1:4: 読めない形(項目でない字句 use)"$'\n'"$r1:4: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 y)"$'\n'"$r1:5: 読めない形(項目でない字句 Send)"$'\n'"$r1:5: 読めない形(項目でない字句 String)"$'\n'"$r1:5: 読めない形(項目でない字句 for)"$'\n'"$r1:5: 読めない形(項目でない字句 impl)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 F)"$'\n'"$r1:6: 読めない形(項目でない字句 bool)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 else)"$'\n'"$r1:6: 読めない形(項目でない字句 if)"$'\n'"$r1:6: 読めない形(項目でない字句 true)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 G)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 unsafe)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 H)"$'\n'"$r1:8: 読めない形(項目でない字句 fn)"$'\n'"$r1:8: 読めない形(項目でない字句 type)"$'\n'"$r1:9: std::fs::File" \
  'R726 型・where 句・初期化式・use の木・impl の中の、dyn・where・as・for・else・unsafe・fn と同じ綴りのライフタイム(fn a() -> '\''dyn {}<改行>fn b() -> u8 '\''where u8: Copy {}<改行>const C: u8 = 0 '\''as u8;<改行>use x '\''as y;<改行>impl Send '\''for String {}<改行>const F: bool = if true { true } '\''else { false };<改行>const G: u8 = '\''unsafe { 1 };<改行>type H = '\''fn();)は、その語と読まず、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: u8 = 0 else { 1 };' 'const B: u8 = match 1 { _ => 2 } else { 3 };' 'const C: u8 = loop 1;' 'const D: u8 = unsafe 1;' 'const E: u8 = 1 as;' 'const G: u8 = 0 !;' 'const I: u8 = x . ;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 else)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 1)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 else)"$'\n'"$r1:2: 読めない形(項目でない字句 match)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 1)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 loop)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 1)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 1)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E)"$'\n'"$r1:5: 読めない形(項目でない字句 as)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 !)"$'\n'"$r1:6: 読めない形(項目でない字句 0)"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 G)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 .)"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 I)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 x)"$'\n'"$r1:8: std::fs::File" \
  'R727 初期化式の if の後ろでない else・match の後ろの else・{ の続かない loop と unsafe・型の無い as・後ろが = でも括弧でもない !・名前の後ろの . の後ろの ;(const A: u8 = 0 else { 1 };<改行>const B: u8 = match 1 { _ => 2 } else { 3 };<改行>const C: u8 = loop 1;<改行>const D: u8 = unsafe 1;<改行>const E: u8 = 1 as;<改行>const G: u8 = 0 !;<改行>const I: u8 = x . ;)は、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'impl!();' 'fn x() {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 !)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 impl)"$'\n'"$r1:3: std::fs::File" \
  'R728 impl の後ろに ! の続く形(impl!();<改行>fn x() {})は、! を never 型と読んで型の後ろの ( を一覧に無い字句と読み、impl を項目と読まずに次の字句から読み直して、読めない形(項目でない字句 impl)・(項目でない字句 !)・(項目でない字句 ()・(項目でない字句 ;)を出し、項目の位置のマクロを出さず、次の行の fn を impl の見出しとして読まず、最後の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: u8 = 0 #[cfg(test)] mod tests { pub fn h() -> std::fs::File { loop {} } };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: std::fs::File" \
  'R729 初期化式の後ろの外側の属性に項目の続く const(const A: u8 = 0 #[cfg(test)] mod tests { pub fn h() -> std::fs::File { loop {} } };)は、属性を見出しの中の属性として残さず余分な字句と読み、const を項目と読まずに次の字句から読み直し、見出しの字句を 読めない形(項目でない字句 …)で出し、属性の付いた mod の中の pub fn の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'mod m {' 'fn a() -> u8 pub fn h1() -> std::fs::File { loop {} }' '}' 'impl String {' 'const K: u8 = 0 pub fn h2() -> std::fs::File { loop {} };' '}' 'trait T {' 'type A: Copy pub fn h3() -> std::fs::File;' '}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:10: std::fs::File"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 a)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 0)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 K)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: std::fs::File"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 A)"$'\n'"$r1:8: 読めない形(項目でない字句 Copy)"$'\n'"$r1:8: 読めない形(項目でない字句 type)" \
  'R730 inline の mod・impl・trait の本体の中の、戻り値の型・初期化式・関連型の境界の後ろに項目の続く形(mod m {<改行>fn a() -> u8 pub fn h1() -> std::fs::File { loop {} }<改行>}<改行>impl String {<改行>const K: u8 = 0 pub fn h2() -> std::fs::File { loop {} };<改行>}<改行>trait T {<改行>type A: Copy pub fn h3() -> std::fs::File;<改行>})も、それぞれの行の見出しの字句を 読めない形(項目でない字句 …)で出し、同じ行の pub fn の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: fn() = || {} pub fn h1() -> std::fs::File { loop {} };' 'const B: u8 = if true { 1 } else { 2 } pub fn h2() -> std::fs::File { loop {} };' 'static C: u8 = S { a: 1 }.a pub fn h3() -> std::fs::File { loop {} };' 'const D: u8 = { 1 } pub fn h4() -> std::fs::File { loop {} };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:1: 読めない形(項目でない字句 ||)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 else)"$'\n'"$r1:2: 読めない形(項目でない字句 if)"$'\n'"$r1:2: 読めない形(項目でない字句 true)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 .)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 S)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 static)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: std::fs::File" \
  'R731 closure の本体のブロック・if と else のブロック・struct の式の後ろのフィールド・ブロックの式で終わる初期化式の後ろに項目の続く const・static(const A: fn() = || {} pub fn h1() -> std::fs::File { loop {} };<改行>const B: u8 = if true { 1 } else { 2 } pub fn h2() -> std::fs::File { loop {} };<改行>static C: u8 = S { a: 1 }.a pub fn h3() -> std::fs::File { loop {} };<改行>const D: u8 = { 1 } pub fn h4() -> std::fs::File { loop {} };)は、項目と読まずに次の字句から読み直し、見出しの字句を 読めない形(項目でない字句 …)で出し、同じ行の pub fn の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn a() -> u8::'\''x { 0 }' 'use std::'\''x;' 'use std::{fs, '\''x};' 'use std as '\''x;' 'use std::{fs as '\''x};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ::)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 std)"$'\n'"$r1:2: 読めない形(項目でない字句 use)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:3: 読めない形(項目でない字句 ::)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 std)"$'\n'"$r1:3: 読めない形(項目でない字句 use)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 as)"$'\n'"$r1:4: 読めない形(項目でない字句 std)"$'\n'"$r1:4: 読めない形(項目でない字句 use)"$'\n'"$r1:4: 読めない形(項目でない字句 x)"$'\n'"$r1:5: 読めない形(項目でない字句 ::)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 std)"$'\n'"$r1:5: 読めない形(項目でない字句 use)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: std::fs::File" \
  'R732 型のパスの段・use の木の段・use の as の後ろの名前の位置のライフタイム(fn a() -> u8::'\''x { 0 }<改行>use std::'\''x;<改行>use std::{fs, '\''x};<改行>use std as '\''x;<改行>use std::{fs as '\''x};)は、識別子と読まず、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: u8 = if let '\''x = 1 { 1 } else { 0 };' 'const B: () = for <'\''x>::y in [1u8] {};' 'const C: () = for <>::y in [1u8] {};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 1)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 else)"$'\n'"$r1:1: 読めない形(項目でない字句 if)"$'\n'"$r1:1: 読めない形(項目でない字句 let)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ::)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 [)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 for)"$'\n'"$r1:2: 読めない形(項目でない字句 in)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:2: 読めない形(項目でない字句 y)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ::)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 [)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 for)"$'\n'"$r1:3: 読めない形(項目でない字句 in)"$'\n'"$r1:3: 読めない形(項目でない字句 y)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: std::fs::File" \
  'R733 if let のパターンの位置のライフタイムと、for の後ろの <…> にライフタイムか > の続く形(const A: u8 = if let '\''x = 1 { 1 } else { 0 };<改行>const B: () = for <'\''x>::y in [1u8] {};<改行>const C: () = for <>::y in [1u8] {};)は、パターンと読まず(for の後ろはクロージャの束縛子と読み)、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: u8 = '\''x;' 'const B: u8 = K3.'\''x;' 'const C: u8 = K3::'\''x;' 'const D: u8 = ::'\''x;' 'const E: u8 = continue '\''x::y;' 'const F: u8 = continue '\''x { a: 1 };' 'const G: u8 = continue '\''x!();' 'const H: u8 = continue '\''x.;' 'const I: u8 = continue x;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:10: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:2: 読めない形(項目でない字句 .)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 K3)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ::)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 K3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ::)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 x)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ::)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 continue)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 x)"$'\n'"$r1:5: 読めない形(項目でない字句 y)"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 F)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 continue)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 x)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 !)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 G)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 continue)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 x)"$'\n'"$r1:8: 読めない形(項目でない字句 .)"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 H)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 continue)"$'\n'"$r1:8: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: 読めない形(項目でない字句 x)"$'\n'"$r1:9: 読めない形(項目でない字句 :)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 =)"$'\n'"$r1:9: 読めない形(項目でない字句 I)"$'\n'"$r1:9: 読めない形(項目でない字句 const)"$'\n'"$r1:9: 読めない形(項目でない字句 continue)"$'\n'"$r1:9: 読めない形(項目でない字句 u8)"$'\n'"$r1:9: 読めない形(項目でない字句 x)" \
  'R734 初期化式の被演算子の位置・. と :: の後ろのライフタイムと、continue のラベルの後ろの ::・{・!・. と、continue の後ろの識別子(const A: u8 = '\''x;<改行>const B: u8 = K3.'\''x;<改行>const C: u8 = K3::'\''x;<改行>const D: u8 = ::'\''x;<改行>const E: u8 = continue '\''x::y;<改行>const F: u8 = continue '\''x { a: 1 };<改行>const G: u8 = continue '\''x!();<改行>const H: u8 = continue '\''x.;<改行>const I: u8 = continue x;)は、被演算子とも名前の段とも読まず、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: () = yield;' 'const B: () = become f();' 'const C: u8 = try { 1 };' 'const D: u8 = box 1;' 'const E: u8 = gen { 1 };' 'const F: u8 = do 1;' 'const G: u8 = 1 + await;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 yield)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 become)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 try)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 1)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 box)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 gen)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 1)"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 F)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 do)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 +)"$'\n'"$r1:7: 読めない形(項目でない字句 1)"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 G)"$'\n'"$r1:7: 読めない形(項目でない字句 await)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: std::fs::File" \
  'R735 初期化式の被演算子の位置の、式を始めないキーワード(yield・become・try・box・gen・do・await)(const A: () = yield;<改行>const B: () = become f();<改行>const C: u8 = try { 1 };<改行>const D: u8 = box 1;<改行>const E: u8 = gen { 1 };<改行>const F: u8 = do 1;<改行>const G: u8 = 1 + await;)は、被演算子と読まず、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'use a::{b as};' 'use c::{d, e as};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 use)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ::)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 c)"$'\n'"$r1:2: 読めない形(項目でない字句 use)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: std::fs::File" \
  'R736 use の木の as の後ろの閉じ括弧(use a::{b as};<改行>use c::{d, e as};)は、名前の無いまま閉じる木を余分な字句と読み、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: u8 = if let box x = 1 { 1 } else { 0 };' 'const B: u8 = if let const { 1 } = 1 { 1 } else { 0 };' 'const C: () = for <u8>::MAX in [1u8] {};' 'const D: fn(&u8) -> u8 = for<'\''a> |x: &'\''a u8| 0;' 'const E: u8 = while let static x = 1 {};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 1)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 box)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 else)"$'\n'"$r1:1: 読めない形(項目でない字句 if)"$'\n'"$r1:1: 読めない形(項目でない字句 let)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 1)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 else)"$'\n'"$r1:2: 読めない形(項目でない字句 if)"$'\n'"$r1:2: 読めない形(項目でない字句 let)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ::)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 MAX)"$'\n'"$r1:3: 読めない形(項目でない字句 [)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 for)"$'\n'"$r1:3: 読めない形(項目でない字句 in)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 &)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 ->)"$'\n'"$r1:4: 読めない形(項目でない字句 0)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 <)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 >)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 a)"$'\n'"$r1:4: 読めない形(項目でない字句 a)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 for)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 |)"$'\n'"$r1:4: 読めない形(項目でない字句 |)"$'\n'"$r1:5: 読めない形(項目でない字句 1)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 let)"$'\n'"$r1:5: 読めない形(項目でない字句 static)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 while)"$'\n'"$r1:5: 読めない形(項目でない字句 x)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: std::fs::File" \
  'R737 if let・while let のパターンの位置の box・const・static と、for の後ろの <識別子> と for<…> のクロージャ(const A: u8 = if let box x = 1 { 1 } else { 0 };<改行>const B: u8 = if let const { 1 } = 1 { 1 } else { 0 };<改行>const C: () = for <u8>::MAX in [1u8] {};<改行>const D: fn(&u8) -> u8 = for<'\''a> |x: &'\''a u8| 0;<改行>const E: u8 = while let static x = 1 {};)は、パターンの語とも for の繰り返しとも読まず、項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'use std::{fs::} pub fn h1() -> std::fs::File { loop {} }' 'use std::{fs::};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 std)"$'\n'"$r1:1: 読めない形(項目でない字句 use)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ::)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 std)"$'\n'"$r1:2: 読めない形(項目でない字句 use)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: std::fs::File" \
  'R738 use の木の :: の直後に閉じ括弧の続く形(use std::{fs::} pub fn h1() -> std::fs::File { loop {} }<改行>use std::{fs::};)は、閉じ括弧を余分な字句と読み、項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、1 行目の後ろの項目の -> std::fs::File と最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: u8 = 1 + ;' 'impl Send for String {}' 'const B: u8 = 1 + ;' 'use std::fs;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 +)"$'\n'"$r1:1: 読めない形(項目でない字句 1)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 +)"$'\n'"$r1:3: 読めない形(項目でない字句 1)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 B)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: std::fs::File" \
  'R739 初期化式の演算子の後ろに式の無い const のすぐ後ろの、正しい impl と use(const A: u8 = 1 + ;<改行>impl Send for String {}<改行>const B: u8 = 1 + ;<改行>use std::fs;)は、前の const で読んだ余分な字句を持ち越さず、const の行の字句だけを 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A: () = do;' 'const B: () = box;' 'const C: u8 = if let box = y { 1 } else { 0 };' 'const D: () = while let static = y {};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 do)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 B)"$'\n'"$r1:2: 読めない形(項目でない字句 box)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C)"$'\n'"$r1:3: 読めない形(項目でない字句 box)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 else)"$'\n'"$r1:3: 読めない形(項目でない字句 if)"$'\n'"$r1:3: 読めない形(項目でない字句 let)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 y)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 D)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 let)"$'\n'"$r1:4: 読めない形(項目でない字句 static)"$'\n'"$r1:4: 読めない形(項目でない字句 while)"$'\n'"$r1:4: 読めない形(項目でない字句 y)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: std::fs::File" \
  'R740 初期化式の被演算子の位置とパターンの位置の、後ろに何も続かないキーワード(do・box・box・static)(const A: () = do;<改行>const B: () = box;<改行>const C: u8 = if let box = y { 1 } else { 0 };<改行>const D: () = while let static = y {};)は、キーワードを余分な字句と読み、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'mod m1 { fn a() -> u8 pub }' 'mod m2 { trait T: Send pub }' 'mod m3 { type A = u8 pub }' 'mod m4 { const C: u8 pub }' 'mod m5 { const D: u8 = 1 pub }' 'mod m6 { impl Send for String pub }' 'mod m7 { fn b<T>() where T: Copy pub }' 'mod m8 { use std::fs pub }' 'mod m9 { impl Send for String where String: Send pub }' 'impl Send for String pub fn h2() -> std::fs::File { loop {} }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:10: std::fs::File"$'\n'"$r1:10: 読めない形(項目でない字句 Send)"$'\n'"$r1:10: 読めない形(項目でない字句 String)"$'\n'"$r1:10: 読めない形(項目でない字句 for)"$'\n'"$r1:10: 読めない形(項目でない字句 impl)"$'\n'"$r1:11: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 Send)"$'\n'"$r1:2: 読めない形(項目でない字句 T)"$'\n'"$r1:2: 読めない形(項目でない字句 trait)"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 A)"$'\n'"$r1:3: 読めない形(項目でない字句 type)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 C)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 1)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 D)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 Send)"$'\n'"$r1:6: 読めない形(項目でない字句 String)"$'\n'"$r1:6: 読めない形(項目でない字句 for)"$'\n'"$r1:6: 読めない形(項目でない字句 impl)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 <)"$'\n'"$r1:7: 読めない形(項目でない字句 >)"$'\n'"$r1:7: 読めない形(項目でない字句 Copy)"$'\n'"$r1:7: 読めない形(項目でない字句 T)"$'\n'"$r1:7: 読めない形(項目でない字句 T)"$'\n'"$r1:7: 読めない形(項目でない字句 b)"$'\n'"$r1:7: 読めない形(項目でない字句 fn)"$'\n'"$r1:7: 読めない形(項目でない字句 where)"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 ::)"$'\n'"$r1:8: 読めない形(項目でない字句 fs)"$'\n'"$r1:8: 読めない形(項目でない字句 std)"$'\n'"$r1:8: 読めない形(項目でない字句 use)"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 :)"$'\n'"$r1:9: 読めない形(項目でない字句 Send)"$'\n'"$r1:9: 読めない形(項目でない字句 Send)"$'\n'"$r1:9: 読めない形(項目でない字句 String)"$'\n'"$r1:9: 読めない形(項目でない字句 String)"$'\n'"$r1:9: 読めない形(項目でない字句 for)"$'\n'"$r1:9: 読めない形(項目でない字句 impl)"$'\n'"$r1:9: 読めない形(項目でない字句 where)" \
  'R741 戻り値の型・境界・type の右辺・const の型・初期化式・impl の型・where 句・use の木の後ろに pub の続く形と、その後ろで inline の mod の本体が閉じる形(mod m1 { fn a() -> u8 pub }<改行>mod m2 { trait T: Send pub }<改行>mod m3 { type A = u8 pub }<改行>mod m4 { const C: u8 pub }<改行>mod m5 { const D: u8 = 1 pub }<改行>mod m6 { impl Send for String pub }<改行>mod m7 { fn b<T>() where T: Copy pub }<改行>mod m8 { use std::fs pub }<改行>mod m9 { impl Send for String where String: Send pub }<改行>impl Send for String pub fn h2() -> std::fs::File { loop {} })は、pub を構成の後ろの一覧に無い字句と読み、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の 2 行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'use a::{} as b;' 'use a::{b,} c;' 'use a::::b;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 as)"$'\n'"$r1:1: 読めない形(項目でない字句 b)"$'\n'"$r1:1: 読めない形(項目でない字句 use)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ::)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 a)"$'\n'"$r1:2: 読めない形(項目でない字句 c)"$'\n'"$r1:2: 読めない形(項目でない字句 use)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ::)"$'\n'"$r1:3: 読めない形(項目でない字句 ::)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 b)"$'\n'"$r1:3: 読めない形(項目でない字句 use)"$'\n'"$r1:4: std::fs::File" \
  'R742 use の木の波括弧の後ろの as・波括弧の後ろの名前・続けた ::(use a::{} as b;<改行>use a::{b,} c;<改行>use a::::b;)は、use の木の後ろの一覧に無い字句か :: の後ろに段の無い字句と読み、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const I1: () = for x;' 'const I2: u8 = if let x;' 'const I3: u8 = if let x y = z { 1 } else { 0 };' 'const I4: fn() -> u8 = || -> u8 0;' 'const I5: () = for x y {};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 I1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 for)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 I2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 if)"$'\n'"$r1:2: 読めない形(項目でない字句 let)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 I3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 else)"$'\n'"$r1:3: 読めない形(項目でない字句 if)"$'\n'"$r1:3: 読めない形(項目でない字句 let)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 x)"$'\n'"$r1:3: 読めない形(項目でない字句 y)"$'\n'"$r1:3: 読めない形(項目でない字句 z)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 ->)"$'\n'"$r1:4: 読めない形(項目でない字句 ->)"$'\n'"$r1:4: 読めない形(項目でない字句 0)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 I4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 ||)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 I5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 for)"$'\n'"$r1:5: 読めない形(項目でない字句 x)"$'\n'"$r1:5: 読めない形(項目でない字句 y)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: std::fs::File" \
  'R743 for の後ろに in の無いパターン(パターンの後ろにブロックの続く形を含む)・if let の後ろに = の無いパターン・語の並んだパターン・-> の型の後ろにブロックの無いクロージャ(const I1: () = for x;<改行>const I2: u8 = if let x;<改行>const I3: u8 = if let x y = z { 1 } else { 0 };<改行>const I4: fn() -> u8 = || -> u8 0;<改行>const I5: () = for x y {};)は、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn fp1() -> fn u8 { loop {} }' 'fn fp2() -> unsafe fn;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 fp1)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 fp2)"$'\n'"$r1:3: std::fs::File" \
  'R744 fn ポインタの型の fn の後ろに ( の無い形(fn fp1() -> fn u8 { loop {} }<改行>fn fp2() -> unsafe fn;)は、( の無いことを余分な字句と読み、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'use a as;' 'use b::c as;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 as)"$'\n'"$r1:1: 読めない形(項目でない字句 use)"$'\n'"$r1:2: 読めない形(項目でない字句 ::)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 as)"$'\n'"$r1:2: 読めない形(項目でない字句 b)"$'\n'"$r1:2: 読めない形(項目でない字句 c)"$'\n'"$r1:2: 読めない形(項目でない字句 use)"$'\n'"$r1:3: std::fs::File" \
  'R745 use の as の後ろに名前の無いまま ; の続く形(use a as;<改行>use b::c as;)は、; を余分な字句と読み、項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const C1: u8 = if true;' 'const C2: () = while x;' 'const C3: u8 = match x;' 'const C4: () = for x in y;' 'const C5: u8 = if x { 1 } else if y;' 'const C6: u8 = if true { 1 } else { 2 };' 'const C7: () = while x {};' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 C1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 if)"$'\n'"$r1:1: 読めない形(項目でない字句 true)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 C2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 while)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 match)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 C4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 for)"$'\n'"$r1:4: 読めない形(項目でない字句 in)"$'\n'"$r1:4: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 y)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 C5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 else)"$'\n'"$r1:5: 読めない形(項目でない字句 if)"$'\n'"$r1:5: 読めない形(項目でない字句 if)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 x)"$'\n'"$r1:5: 読めない形(項目でない字句 y)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:8: std::fs::File" \
  'R746 初期化式の if・while・match・for・else if の条件の後ろにブロックの無いまま ; の続く形と、ブロックの続く正しい形(const C1: u8 = if true;<改行>const C2: () = while x;<改行>const C3: u8 = match x;<改行>const C4: () = for x in y;<改行>const C5: u8 = if x { 1 } else if y;<改行>const C6: u8 = if true { 1 } else { 2 };<改行>const C7: () = while x {};)は、ブロックの無い行の ; を余分な字句と読み、その行の字句だけを 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const G1: core::ops::RangeInclusive<u8> = 1..=;' 'const G2: core::ops::RangeToInclusive<u8> = ..=;' 'const G3: core::ops::RangeFrom<u8> = 1..;' 'const G4: core::ops::RangeInclusive<u8> = 1..=3;' 'const G5: core::ops::RangeFull = ..;' 'const G6: core::ops::RangeTo<u8> = ..3;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 .)"$'\n'"$r1:1: 読めない形(項目でない字句 .)"$'\n'"$r1:1: 読めない形(項目でない字句 1)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 ::)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 G1)"$'\n'"$r1:1: 読めない形(項目でない字句 RangeInclusive)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 core)"$'\n'"$r1:1: 読めない形(項目でない字句 ops)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 .)"$'\n'"$r1:2: 読めない形(項目でない字句 .)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ::)"$'\n'"$r1:2: 読めない形(項目でない字句 ::)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 G2)"$'\n'"$r1:2: 読めない形(項目でない字句 RangeToInclusive)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 core)"$'\n'"$r1:2: 読めない形(項目でない字句 ops)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: std::fs::File" \
  'R747 初期化式の ..= の後ろに右辺の無い形(左辺のあるものと無いもの)と、右辺の無い .. と右辺のある ..= の正しい形(const G1: core::ops::RangeInclusive<u8> = 1..=;<改行>const G2: core::ops::RangeToInclusive<u8> = ..=;<改行>const G3: core::ops::RangeFrom<u8> = 1..;<改行>const G4: core::ops::RangeInclusive<u8> = 1..=3;<改行>const G5: core::ops::RangeFull = ..;<改行>const G6: core::ops::RangeTo<u8> = ..3;)は、..= の後ろの ; を余分な字句と読み、右辺の無い ..= の行の字句だけを 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nfn\n/// d\nh() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R748 fn の本体の中の fn の見出しのキーワードと名前のあいだの外側の doc コメント(fn f() {<改行>fn<改行>/// d<改行>h() {}<改行>})は、その行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nstruct S {\na\n/// d\n: u8,\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R749 fn の本体の中の struct のフィールドの名前と : のあいだの外側の doc コメント(fn f() {<改行>struct S {<改行>a<改行>/// d<改行>: u8,<改行>}<改行>})は、フィールドの並びと読み、その行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nstruct S {\n//! d\na: u8,\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R750 fn の本体の中の struct のフィールドの並びの先頭の内側の doc コメント(fn f() {<改行>struct S {<改行>//! d<改行>a: u8,<改行>}<改行>})は、フィールドの並びと読んで { の先頭の区間を置かず、その行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn w() {\ntrait Z: Sized {\nfn f(self)\n/// d\n{}\n}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R751 fn の本体の中の trait の本体の fn の、引数の並びの後ろと本体の { のあいだの外側の doc コメント(fn w() {<改行>trait Z: Sized {<改行>fn f(self)<改行>/// d<改行>{}<改行>}<改行>})は、trait の本体もブロックとして中の fn を読み、その行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nfn g(\n/// d\nx: u8) {}\nfn h<T\n/// e\n>() {}\nfn k() ->\n/// i\nu8 { 0 }\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: std::fs::File" \
  'R752 fn の本体の中の fn の引数の並びの頭・型引数の並びの頭でない位置・戻り値の -> の後ろの外側の doc コメント(fn f() {<改行>fn g(<改行>/// d<改行>x: u8) {}<改行>fn h<T<改行>/// e<改行>>() {}<改行>fn k() -><改行>/// i<改行>u8 { 0 }<改行>})は、params・generics の入れ物と見出しの中と読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nfn\n#[allow(unused)]\nh() {}\nfn g(x\n#[allow(unused)]\n: u8) {}\nstruct S<T\n#[allow(unused)]\n>(T);\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: std::fs::File" \
  'R753 fn の本体の中の fn の見出しのキーワードの後ろ・引数の名前と : のあいだ・struct の型引数の並びの頭でない位置の外側の属性(fn f() {<改行>fn<改行>#[allow(unused)]<改行>h() {}<改行>fn g(x<改行>#[allow(unused)]<改行>: u8) {}<改行>struct S<T<改行>#[allow(unused)]<改行>>(T);<改行>})は、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nstruct S(u8\n/// d\n);\nenum E { C { c\n/// e\n: u8 }, B(u8\n/// i\n) }\nunion U { a\n/// j\n: u8 }\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:14: std::fs::File" \
  'R754 fn の本体の中のタプルの struct のフィールドの後ろ・enum の構造体のバリアントのフィールドの名前と : のあいだ・タプルのバリアントのフィールドの後ろ・union のフィールドの名前と : のあいだの外側の doc コメント(fn f() {<改行>struct S(u8<改行>/// d<改行>);<改行>enum E { C { c<改行>/// e<改行>: u8 }, B(u8<改行>/// i<改行>) }<改行>union U { a<改行>/// j<改行>: u8 }<改行>})は、fields の入れ物と読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmod m {\nfn g(\n/// d\nx: u8) {}\n}\ntrait Z {\ntype A:\n/// e\nCopy;\n}\nunsafe extern "C" {\nfn h(\n/// i\nx: u8);\n}\nimpl<\n/// j\n'\''a> Tr for &'\''a u8 {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:14: 読めない形(項目でない字句 )"$'\n'"$r1:17: 読めない形(項目の並びの外の impl)"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: std::fs::File" \
  'R755 fn の本体の中の inline の mod の本体の fn の引数・trait の本体の関連型の境界・extern のブロックの本体の fn の引数・impl の直後の < のすぐ後ろの外側の doc コメント(fn f() {<改行>mod m {<改行>fn g(<改行>/// d<改行>x: u8) {}<改行>}<改行>trait Z {<改行>type A:<改行>/// e<改行>Copy;<改行>}<改行>unsafe extern "C" {<改行>fn h(<改行>/// i<改行>x: u8);<改行>}<改行>impl<<改行>/// j<改行>'\''a> Tr for &'\''a u8 {}<改行>})は、本体をブロックとして中の項目を読み、それぞれの行に 読めない形(項目でない字句 )を出し、impl の行の 読めない形(項目の並びの外の impl)と最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\ntype A = (u8,\n/// d\nu8);\nconst K\n/// e\n: u8 = 0;\nstatic V:\n/// i\nu8 = 0;\nuse\n/// j\nstd::fs;\nconst L: u8 = { 1 }\n/// k\n;\nuse std::{fs as f2}\n/// m\n;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: std::fs::File" \
  'R756 fn の本体の中の type の右辺のタプルの , の後ろ・const の名前と : のあいだ・static の : の後ろ・use の後ろ・ブロックの初期化式と ; のあいだ・use の木の { } と ; のあいだの外側の doc コメント(fn f() {<改行>type A = (u8,<改行>/// d<改行>u8);<改行>const K<改行>/// e<改行>: u8 = 0;<改行>static V:<改行>/// i<改行>u8 = 0;<改行>use<改行>/// j<改行>std::fs;<改行>const L: u8 = { 1 }<改行>/// k<改行>;<改行>use std::{fs as f2}<改行>/// m<改行>;<改行>})は、見出しを ; まで読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = 1;\nfn g1(\n/// d\nx: u8) {}\nif true {}\nfn g2(\n/// e\nx: u8) {}\nlet _c = || {\nfn g3(\n/// i\nx: u8) {}\n};\nmatch 1u8 {\n_ => {\nfn g4(\n/// j\nx: u8) {}\n}\n}\nlet _k = || {\nmod m {\nfn g5() {\nfn g6(\n/// k\nx: u8) {}\n}\n}\n};\n}\nconst C: () = {\nfn g7(\n/// m\nx: u8) {}\n};\nstruct T([u8; {\nfn g8(\n/// n\nx: u8) {}\n1\n}]);\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:26: 読めない形(項目でない字句 )"$'\n'"$r1:34: 読めない形(項目でない字句 )"$'\n'"$r1:39: 読めない形(項目でない字句 )"$'\n'"$r1:43: std::fs::File" \
  'R757 let の ; の後ろ・if のブロックの } の後ろ・クロージャの本体・match の腕のブロック・クロージャの本体の inline の mod の本体の fn の本体・const の初期化式のブロック・配列の長さのブロックに置いた fn の引数の並びの頭の外側の doc コメント(fn f() {<改行>let _x = 1;<改行>fn g1(<改行>/// d<改行>x: u8) {}<改行>if true {}<改行>fn g2(<改行>/// e<改行>x: u8) {}<改行>let _c = || {<改行>fn g3(<改行>/// i<改行>x: u8) {}<改行>};<改行>match 1u8 {<改行>_ => {<改行>fn g4(<改行>/// j<改行>x: u8) {}<改行>}<改行>}<改行>let _k = || {<改行>mod m {<改行>fn g5() {<改行>fn g6(<改行>/// k<改行>x: u8) {}<改行>}<改行>}<改行>};<改行>}<改行>const C: () = {<改行>fn g7(<改行>/// m<改行>x: u8) {}<改行>};<改行>struct T([u8; {<改行>fn g8(<改行>/// n<改行>x: u8) {}<改行>1<改行>}]);)は、それぞれのブロックの中の項目と読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nasync\n/// d\nfn g() {}\nunsafe\n/// e\nfn h() {}\nextern "C"\n/// i\nfn k() {}\nconst\n/// j\nfn m() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: std::fs::File" \
  'R758 fn の本体の中の fn の修飾子(async・unsafe・extern "C"・const)とキーワードのあいだの外側の doc コメント(fn f() {<改行>async<改行>/// d<改行>fn g() {}<改行>unsafe<改行>/// e<改行>fn h() {}<改行>extern "C"<改行>/// i<改行>fn k() {}<改行>const<改行>/// j<改行>fn m() {}<改行>})は、可視性・修飾子とキーワードのあいだを見出しの中と読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nconst A: u8 = 0;\nfn\n#[allow(unused)]\nh() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R759 fn の本体の中で、初期化式の = を読んだ const の次の fn の見出しのキーワードの後ろの外側の属性(fn f() {<改行>const A: u8 = 0;<改行>fn<改行>#[allow(unused)]<改行>h() {}<改行>})は、前の項目の = を持ち越さず、その行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmacro_rules! ty { () => { u8 } }\nfn g() -> ty! {}\n/// d\n{ 0 }\nfn h() -> S3<{ 1 }>\n/// e\n{ loop {} }\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:10: std::fs::File" \
  'R760 fn の本体の中の、戻り値の型の位置のマクロの { } と本体の { のあいだ・戻り値の型の引数の <{ 1 }> と本体の { のあいだの外側の doc コメント(fn f() {<改行>macro_rules! ty { () => { u8 } }<改行>fn g() -> ty! {}<改行>/// d<改行>{ 0 }<改行>fn h() -> S3<{ 1 }><改行>/// e<改行>{ loop {} }<改行>})は、マクロの括弧と <…> の中の { を見出しの終わりと読まず、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nunsafe\n/// d\nextern "C" {}\nunsafe extern "C"\n/// e\n{}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: std::fs::File" \
  'R761 fn の本体の中の extern のブロックの、修飾子の unsafe と extern のあいだ・ABI の文字列と本体の { のあいだの外側の doc コメント(fn f() {<改行>unsafe<改行>/// d<改行>extern "C" {}<改行>unsafe extern "C"<改行>/// e<改行>{}<改行>})は、extern のブロックを項目と読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nasync\n#[allow(unused)]\nfn g() {}\nunion\n#[allow(unused)]\nU { a: u8 }\nunsafe\n#[allow(unused)]\nextern "C"\n#[allow(unused)]\nfn k() {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:14: std::fs::File" \
  'R762 fn の本体の中の、修飾子とキーワードのあいだ・union と名前のあいだ・修飾子と修飾子のあいだの外側の属性(fn f() {<改行>async<改行>#[allow(unused)]<改行>fn g() {}<改行>union<改行>#[allow(unused)]<改行>U { a: u8 }<改行>unsafe<改行>#[allow(unused)]<改行>extern "C"<改行>#[allow(unused)]<改行>fn k() {}<改行>})は、修飾子と属性を交互に飛ばしてブロックの中の項目と読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\npub fn g(\n/// d\nx: u8) {}\npub(crate) struct S {\na\n/// e\n: u8 }\n#[allow(unused)]\npub fn h(\n/// i\nx: u8) {}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:14: std::fs::File" \
  'R763 fn の本体の中の、可視性の付いた fn の引数の並びの頭・pub(crate) の付いた struct のフィールドの名前と : のあいだ・外側の属性と可視性の付いた fn の引数の並びの頭の外側の doc コメント(fn f() {<改行>pub fn g(<改行>/// d<改行>x: u8) {}<改行>pub(crate) struct S {<改行>a<改行>/// e<改行>: u8 }<改行>#[allow(unused)]<改行>pub fn h(<改行>/// i<改行>x: u8) {}<改行>})は、属性・可視性を飛ばしてブロックの中の項目と読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\ntrait Z\n/// d\n{}\nmod\n/// e\nm {}\nextern crate\n/// i\nalloc;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: std::fs::File" \
  'R764 fn の本体の中の、trait の名前と本体の { のあいだ・mod のキーワードと名前のあいだ・extern crate と名前のあいだの外側の doc コメント(fn f() {<改行>trait Z<改行>/// d<改行>{}<改行>mod<改行>/// e<改行>m {}<改行>extern crate<改行>/// i<改行>alloc;<改行>})は、trait・mod・extern crate をブロックの中の項目と読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nconst L: u8 = { fn g() {} 1 }\n/// k\n;\nfn h(x: [u8; { const A: usize = 1; A }])\n#[allow(unused)]\n{}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: std::fs::File" \
  'R765 fn の本体の中の、初期化式のブロックの中に fn を置いた const のブロックと ; のあいだの外側の doc コメントと、引数の型の配列の長さのブロックの中に初期化式のある const を置いた fn の引数の並びと本体の { のあいだの外側の属性(fn f() {<改行>const L: u8 = { fn g() {} 1 }<改行>/// k<改行>;<改行>fn h(x: [u8; { const A: usize = 1; A }])<改行>#[allow(unused)]<改行>{}<改行>})は、内側のブロックの中の項目の見出しの終わりと = を読んだかを外側の項目へ持ち越さず、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn g2(x: [u8; { const A: usize = 1; A }])\n#[allow(unused)]\n{}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:4: std::fs::File" \
  'R766 項目の並びの段の、引数の型の配列の長さのブロックの中に初期化式のある const を置いた fn の引数の並びと本体の { のあいだの外側の属性(fn g2(x: [u8; { const A: usize = 1; A }])<改行>#[allow(unused)]<改行>{})は、ブロックの中の const の = を項目の並びの段の項目へ持ち越さず、その行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nstatic V: u8 = { 1 }\n/// d\n;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: std::fs::File" \
  'R767 fn の本体の中の、ブロックの初期化式の static のブロックと ; のあいだの外側の doc コメント(fn f() {<改行>static V: u8 = { 1 }<改行>/// d<改行>;<改行>})は、static の見出しを ; まで読み、その行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nunsafe\n#[allow(unused)]\nextern "C" {}\nunsafe extern "C"\n#[allow(unused)]\n{}\nunsafe extern\n#[allow(unused)]\n{}\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: std::fs::File" \
  'R768 fn の本体の中の extern のブロックの、修飾子の unsafe と extern のあいだ・ABI の文字列と本体の { のあいだ・ABI の文字列の無い extern と本体の { のあいだの外側の属性(fn f() {<改行>unsafe<改行>#[allow(unused)]<改行>extern "C" {}<改行>unsafe extern "C"<改行>#[allow(unused)]<改行>{}<改行>unsafe extern<改行>#[allow(unused)]<改行>{}<改行>})は、ABI の文字列の後ろの属性を飛ばして extern のブロックを項目と読み、それぞれの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nconst\n#[allow(unused)]\nfn g() {}\n/// d\nlet x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:8: std::fs::File" \
  'R769 fn の本体の中の fn の修飾子の const とキーワードのあいだの外側の属性と、その fn の後ろの文の前の外側の doc コメント(fn f() {<改行>const<改行>#[allow(unused)]<改行>fn g() {}<改行>/// d<改行>let x = 1;<改行>})は、属性を飛ばした後ろの fn を見て const を修飾子と読み、属性の行にだけ 読めない形(項目でない字句 )を出して、const の見出しを後ろの文の ; まで延ばさずに doc コメントの行には出さず、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn a() -> Option<u8 pub fn h1() -> std::fs::File { loop {} }> { loop {} }' 'fn b() -> (u8 pub fn h2() -> std::fs::File { loop {} }) { loop {} }' 'fn c(x: u8 pub fn h3() -> std::fs::File { loop {} }) {}' 'struct S { a: u8 pub fn h4() -> std::fs::File { loop {} } }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 Option)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 b)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 c)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 S)"$'\n'"$r1:4: 読めない形(項目でない字句 struct)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: std::fs::File" \
  'R770 括弧・<…> の中の、型の終わりの後ろに項目の続く戻り値の型の引数・タプルの型・引数・フィールド(fn a() -> Option<u8 pub fn h1() -> std::fs::File { loop {} }> { loop {} }<改行>fn b() -> (u8 pub fn h2() -> std::fs::File { loop {} }) { loop {} }<改行>fn c(x: u8 pub fn h3() -> std::fs::File { loop {} }) {}<改行>struct S { a: u8 pub fn h4() -> std::fs::File { loop {} } })は、括弧と <…> の中の並びを読み、キーワードを項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し(開き括弧は対の閉じまでの中を読まずに 1 つ)、1 行目の <…> の中の pub fn の -> std::fs::File も、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'pub fn f<'\''a '\''b>() {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 b)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: std::fs::File" \
  'R771 型引数の並びの、ライフタイムの名前の後ろの、名前でない字句(pub fn f<'\''a '\''b>() {})は、型引数の並びを読み、fn を項目と読まずに次の字句から読み直して、字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'pub fn f() -> (impl b"x") { loop {} }' 'pub fn g() -> (dyn c"x") { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 g)"$'\n'"$r1:2: 読めない形(項目でない字句 {)" \
  'R772 括弧の中の impl・dyn の後ろのバイト文字列・C 文字列(pub fn f() -> (impl b"x") { loop {} }<改行>pub fn g() -> (dyn c"x") { loop {} })は、括弧の中の型の終わりを読み、fn を項目と読まずに次の字句から読み直して、字句を 読めない形(項目でない字句 …)で出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn a1() -> [u8 pub fn h1() -> std::fs::File {}; 2] { loop {} }' 'fn a2() -> [u8; 2 pub fn h2() -> std::fs::File {}] { loop {} }' 'fn a3() -> Box<dyn Fn(u8 pub fn h3() -> std::fs::File {})> { loop {} }' 'type A4 = fn(u8 pub fn h4() -> std::fs::File {});' 'type A5 = <u8 pub fn h5() -> std::fs::File {} as Tr>::X;' 'type A6 = dyn (Tr pub fn h6() -> std::fs::File {}) + Send;' 'type A7 = dyn Iterator<Item = u8 pub fn h7() -> std::fs::File {}>;' 'type A8 = (u8,, u8);' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 [)"$'\n'"$r1:1: 読めない形(項目でない字句 a1)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 [)"$'\n'"$r1:2: 読めない形(項目でない字句 a2)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 ->)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 Box)"$'\n'"$r1:3: 読めない形(項目でない字句 Fn)"$'\n'"$r1:3: 読めない形(項目でない字句 a3)"$'\n'"$r1:3: 読めない形(項目でない字句 dyn)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 A4)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 type)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 ::)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 <)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 >)"$'\n'"$r1:5: 読めない形(項目でない字句 A5)"$'\n'"$r1:5: 読めない形(項目でない字句 Tr)"$'\n'"$r1:5: 読めない形(項目でない字句 X)"$'\n'"$r1:5: 読めない形(項目でない字句 as)"$'\n'"$r1:5: 読めない形(項目でない字句 type)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 +)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 A6)"$'\n'"$r1:6: 読めない形(項目でない字句 Send)"$'\n'"$r1:6: 読めない形(項目でない字句 dyn)"$'\n'"$r1:6: 読めない形(項目でない字句 type)"$'\n'"$r1:7: std::fs::File"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 <)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 >)"$'\n'"$r1:7: 読めない形(項目でない字句 A7)"$'\n'"$r1:7: 読めない形(項目でない字句 Item)"$'\n'"$r1:7: 読めない形(項目でない字句 Iterator)"$'\n'"$r1:7: 読めない形(項目でない字句 dyn)"$'\n'"$r1:7: 読めない形(項目でない字句 type)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 A8)"$'\n'"$r1:8: 読めない形(項目でない字句 type)"$'\n'"$r1:9: std::fs::File" \
  'R773 配列の型・配列の型の長さ・Fn の引数・fn ポインタの引数・限定パスの型・境界の括弧・関連型の束縛の型の後ろに項目の続く形と、タプルの型の空の要素(fn a1() -> [u8 pub fn h1() -> std::fs::File {}; 2] { loop {} }<改行>fn a2() -> [u8; 2 pub fn h2() -> std::fs::File {}] { loop {} }<改行>fn a3() -> Box<dyn Fn(u8 pub fn h3() -> std::fs::File {})> { loop {} }<改行>type A4 = fn(u8 pub fn h4() -> std::fs::File {});<改行>type A5 = <u8 pub fn h5() -> std::fs::File {} as Tr>::X;<改行>type A6 = dyn (Tr pub fn h6() -> std::fs::File {}) + Send;<改行>type A7 = dyn Iterator<Item = u8 pub fn h7() -> std::fs::File {}>;<改行>type A8 = (u8,, u8);)は、キーワードを項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn b1<T pub fn h1() -> std::fs::File {}>() {}' 'impl<T pub fn h2() -> std::fs::File {}> Tr for X {}' 'fn b3() where for<'\''a pub fn h3() -> std::fs::File {}> &'\''a u8: Send {}' 'fn b4<const N: usize = 3 pub fn h4() -> std::fs::File {}>() {}' 'fn b5<1 pub fn h5() -> std::fs::File {}>() {}' 'struct B6<T = Vec<u8> u8>(T);' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 T)"$'\n'"$r1:1: 読めない形(項目でない字句 b1)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: std::fs::File"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 T)"$'\n'"$r1:2: 読めない形(項目でない字句 Tr)"$'\n'"$r1:2: 読めない形(項目でない字句 X)"$'\n'"$r1:2: 読めない形(項目でない字句 for)"$'\n'"$r1:2: 読めない形(項目でない字句 impl)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 &)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 Send)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 b3)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 for)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 where)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: std::fs::File"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 3)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 <)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 >)"$'\n'"$r1:4: 読めない形(項目でない字句 N)"$'\n'"$r1:4: 読めない形(項目でない字句 b4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 usize)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: std::fs::File"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 1)"$'\n'"$r1:5: 読めない形(項目でない字句 <)"$'\n'"$r1:5: 読めない形(項目でない字句 >)"$'\n'"$r1:5: 読めない形(項目でない字句 b5)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 <)"$'\n'"$r1:6: 読めない形(項目でない字句 <)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 >)"$'\n'"$r1:6: 読めない形(項目でない字句 >)"$'\n'"$r1:6: 読めない形(項目でない字句 B6)"$'\n'"$r1:6: 読めない形(項目でない字句 T)"$'\n'"$r1:6: 読めない形(項目でない字句 Vec)"$'\n'"$r1:6: 読めない形(項目でない字句 struct)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: std::fs::File" \
  'R774 型引数の並び(項目の見出し・impl の直後・for<…>)の、境界・既定の型・const 引数の既定の値と名前の無い引数の後ろに字句の続く形(fn b1<T pub fn h1() -> std::fs::File {}>() {}<改行>impl<T pub fn h2() -> std::fs::File {}> Tr for X {}<改行>fn b3() where for<'\''a pub fn h3() -> std::fs::File {}> &'\''a u8: Send {}<改行>fn b4<const N: usize = 3 pub fn h4() -> std::fs::File {}>() {}<改行>fn b5<1 pub fn h5() -> std::fs::File {}>() {}<改行>struct B6<T = Vec<u8> u8>(T);)は、キーワードを項目と読まずに次の字句から読み直し、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'struct C1(u8 pub fn h1() -> std::fs::File {});' 'enum C2 { A pub fn h2() -> std::fs::File {} }' 'enum C3 { A(u8 pub fn h3() -> std::fs::File {}) }' 'enum C4 { A { a: u8 pub fn h4() -> std::fs::File {} } }' 'union C5 { a: u8 pub fn h5() -> std::fs::File {} }' 'struct C6<T> where T: Copy { a: T b: T }' 'struct C7 { pub (u8 pub fn h7() -> std::fs::File {}) a: u8 }' 'enum C8 { A = 1 pub fn h8() -> std::fs::File {} }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 C1)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:2: 読めない形(項目でない字句 C2)"$'\n'"$r1:2: 読めない形(項目でない字句 enum)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 C3)"$'\n'"$r1:3: 読めない形(項目でない字句 enum)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 C4)"$'\n'"$r1:4: 読めない形(項目でない字句 enum)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 C5)"$'\n'"$r1:5: 読めない形(項目でない字句 union)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 <)"$'\n'"$r1:6: 読めない形(項目でない字句 >)"$'\n'"$r1:6: 読めない形(項目でない字句 C6)"$'\n'"$r1:6: 読めない形(項目でない字句 Copy)"$'\n'"$r1:6: 読めない形(項目でない字句 T)"$'\n'"$r1:6: 読めない形(項目でない字句 T)"$'\n'"$r1:6: 読めない形(項目でない字句 struct)"$'\n'"$r1:6: 読めない形(項目でない字句 where)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 C7)"$'\n'"$r1:7: 読めない形(項目でない字句 struct)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 C8)"$'\n'"$r1:8: 読めない形(項目でない字句 enum)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: std::fs::File" \
  'R775 タプルの struct のフィールド・enum のバリアントとそのフィールドと判別値・union のフィールド・where 句の後ろのフィールドの並び・可視性の形の崩れた括弧の中に字句の続く形(struct C1(u8 pub fn h1() -> std::fs::File {});<改行>enum C2 { A pub fn h2() -> std::fs::File {} }<改行>enum C3 { A(u8 pub fn h3() -> std::fs::File {}) }<改行>enum C4 { A { a: u8 pub fn h4() -> std::fs::File {} } }<改行>union C5 { a: u8 pub fn h5() -> std::fs::File {} }<改行>struct C6<T> where T: Copy { a: T b: T }<改行>struct C7 { pub (u8 pub fn h7() -> std::fs::File {}) a: u8 }<改行>enum C8 { A = 1 pub fn h8() -> std::fs::File {} })は、フィールドとバリアントの並びを読み、キーワードを項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn d1(x) {}' 'fn d2(x: u8 y: u8) {}' 'fn d3(&'\''a x) {}' 'fn d4(x: u8, , y: u8) {}' 'trait D5 { fn f(u8); }' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 d1)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 d2)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 d3)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 d4)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 f)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:6: std::fs::File" \
  'R776 型の無い引数・, の無い引数・ライフタイムで終わるパターンの引数・空の引数・名前の無い trait の fn の引数(fn d1(x) {}<改行>fn d2(x: u8 y: u8) {}<改行>fn d3(&'\''a x) {}<改行>fn d4(x: u8, , y: u8) {}<改行>trait D5 { fn f(u8); })は、引数の並びを読み、fn を項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const E1: u8 = f(1 pub fn h1() -> std::fs::File {});' 'const E2: (u8, u8) = (1 pub fn h2() -> std::fs::File {}, 2);' 'const E3: [u8; 1] = [1 pub fn h3() -> std::fs::File {}];' 'const E4: u8 = A[1 pub fn h4() -> std::fs::File {}];' 'const E5: S = S { a: 1 pub fn h5() -> std::fs::File {} };' 'const E6: S = S { ..D, };' 'const E7: [u8; 2] = [0; 2; 3];' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 E1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 E2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 E3)"$'\n'"$r1:3: 読めない形(項目でない字句 [)"$'\n'"$r1:3: 読めない形(項目でない字句 [)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 A)"$'\n'"$r1:4: 読めない形(項目でない字句 E4)"$'\n'"$r1:4: 読めない形(項目でない字句 [)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E5)"$'\n'"$r1:5: 読めない形(項目でない字句 S)"$'\n'"$r1:5: 読めない形(項目でない字句 S)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 E6)"$'\n'"$r1:6: 読めない形(項目でない字句 S)"$'\n'"$r1:6: 読めない形(項目でない字句 S)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 E7)"$'\n'"$r1:7: 読めない形(項目でない字句 [)"$'\n'"$r1:7: 読めない形(項目でない字句 [)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:8: std::fs::File" \
  'R777 初期化式の呼び出しの引数・タプル・配列・添字・struct の式のフィールドの後ろに項目の続く形と、struct の式の .. の後ろの , と、配列の式の 2 つ目の ;(const E1: u8 = f(1 pub fn h1() -> std::fs::File {});<改行>const E2: (u8, u8) = (1 pub fn h2() -> std::fs::File {}, 2);<改行>const E3: [u8; 1] = [1 pub fn h3() -> std::fs::File {}];<改行>const E4: u8 = A[1 pub fn h4() -> std::fs::File {}];<改行>const E5: S = S { a: 1 pub fn h5() -> std::fs::File {} };<改行>const E6: S = S { ..D, };<改行>const E7: [u8; 2] = [0; 2; 3];)は、括弧の中の式の並びを読み、const を項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const F1: u8 = { 1 pub fn h1() -> std::fs::File {} };' 'const F2: u8 = { let x = 1 x };' 'const F3: u8 = { let = 1; 1 };' 'const F4: u8 = { x y };' 'const F5: u8 = if a { 1 } else { 1 2 };' 'const F6: u8 = { let x: u8 u8 = 1; x };' 'const F7: u8 = { let Some(x) = y else 2; x };' 'const F8: fn() = || { loop {} 1 2 };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 F1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 F2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 F3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 F4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 F5)"$'\n'"$r1:5: 読めない形(項目でない字句 a)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 else)"$'\n'"$r1:5: 読めない形(項目でない字句 if)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 F6)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 F7)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 u8)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 F8)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 fn)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ||)"$'\n'"$r1:9: std::fs::File" \
  'R778 初期化式のブロックの中の、; の無い式の文の後ろの項目と式・パターンの無い let・型の後ろの字句・else の後ろのブロックの無い let・ブロックで終わる文の後ろの ; の無い式の文(const F1: u8 = { 1 pub fn h1() -> std::fs::File {} };<改行>const F2: u8 = { let x = 1 x };<改行>const F3: u8 = { let = 1; 1 };<改行>const F4: u8 = { x y };<改行>const F5: u8 = if a { 1 } else { 1 2 };<改行>const F6: u8 = { let x: u8 u8 = 1; x };<改行>const F7: u8 = { let Some(x) = y else 2; x };<改行>const F8: fn() = || { loop {} 1 2 };)は、ブロックの中の文を読み、const を項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const G1: u8 = match x { _ => 1 _ => 2 };' 'const G2: u8 = match x { _ 1 };' 'const G3: u8 = match x { => 1 };' 'const G4: u8 = match x { _ if a b => 1 };' 'const G5: u8 = match x { _ => 1 pub fn h5() -> std::fs::File {} };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 G1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 match)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 G2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 match)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 G3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 match)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 x)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 G4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 match)"$'\n'"$r1:4: 読めない形(項目でない字句 u8)"$'\n'"$r1:4: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 G5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 match)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 x)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: std::fs::File" \
  'R779 match の本体の、ブロックで終わらない腕の後ろの , の無い腕・=> の無い腕・パターンの無い腕・ガードの式の後ろの字句・腕の式の後ろの項目(const G1: u8 = match x { _ => 1 _ => 2 };<改行>const G2: u8 = match x { _ 1 };<改行>const G3: u8 = match x { => 1 };<改行>const G4: u8 = match x { _ if a b => 1 };<改行>const G5: u8 = match x { _ => 1 pub fn h5() -> std::fs::File {} };)は、match の腕の並びを読み、const を項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const H1: () = { let (a b) = v; };' 'const H2: () = match v { S { a b } => {} };' 'const H3: () = match v { Some(x y) => {} };' 'const H4: () = { let [a b] = v; };' 'const H5: () = { let S { .., a } = v; };' 'fn h6((a pub fn h() -> std::fs::File {}): u8) {}' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 H1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 H2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 match)"$'\n'"$r1:2: 読めない形(項目でない字句 v)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 H3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 match)"$'\n'"$r1:3: 読めない形(項目でない字句 v)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 H4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 H5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 fn)"$'\n'"$r1:6: 読めない形(項目でない字句 h6)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: std::fs::File" \
  'R780 let・match の腕・引数のパターンの、タプル・構造体・タプルの struct・スライスのパターンの中の余分な字句と、構造体のパターンの .. の後ろのフィールド(const H1: () = { let (a b) = v; };<改行>const H2: () = match v { S { a b } => {} };<改行>const H3: () = match v { Some(x y) => {} };<改行>const H4: () = { let [a b] = v; };<改行>const H5: () = { let S { .., a } = v; };<改行>fn h6((a pub fn h() -> std::fs::File {}): u8) {})は、括弧の中のパターンの並びを読み、キーワードを項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const K1: fn(u8) -> u8 = |x y| 0;' 'const K2: fn(u8) -> u8 = |x: u8 u8| 0;' 'const K3: fn(u8) -> u8 = |x pub fn h3() -> std::fs::File {}| 0;' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ->)"$'\n'"$r1:1: 読めない形(項目でない字句 0)"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 K1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 x)"$'\n'"$r1:1: 読めない形(項目でない字句 y)"$'\n'"$r1:1: 読めない形(項目でない字句 |)"$'\n'"$r1:1: 読めない形(項目でない字句 |)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 0)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 K2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:2: 読めない形(項目でない字句 |)"$'\n'"$r1:2: 読めない形(項目でない字句 |)"$'\n'"$r1:3: std::fs::File"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 ->)"$'\n'"$r1:3: 読めない形(項目でない字句 0)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 K3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 x)"$'\n'"$r1:3: 読めない形(項目でない字句 |)"$'\n'"$r1:3: 読めない形(項目でない字句 |)"$'\n'"$r1:4: std::fs::File" \
  'R781 クロージャの引数の、パターンの後ろの字句・型の後ろの字句・パターンの後ろの項目(const K1: fn(u8) -> u8 = |x y| 0;<改行>const K2: fn(u8) -> u8 = |x: u8 u8| 0;<改行>const K3: fn(u8) -> u8 = |x pub fn h3() -> std::fs::File {}| 0;)は、クロージャの引数の並びを読み、const を項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const L1: () = match v { const { 1 } => {} };' 'const L2: () = match v { box x => {} };' 'const L3: () = { let const { 1 } = v; };' 'const L4: () = { let box x = v; };' 'const L5: () = { let | x = v; };' 'const L6: () = { let const { 1 } = v else { loop {} }; };' 'const L7: () = { let box x = v else { loop {} }; };' 'const L8: () = { let | x = v else { loop {} }; };' 'const L9: fn(u8) -> u8 = |const { 1 }| 0;' 'const L10: fn(u8) -> u8 = |box x| 0;' 'const L11: () = { let x | y = v; };' 'pub fn g() -> std::fs::File { loop {} }' | place_case || exit 1
run_case deny "$r1:10: 読めない形(項目でない字句 ()"$'\n'"$r1:10: 読めない形(項目でない字句 ->)"$'\n'"$r1:10: 読めない形(項目でない字句 0)"$'\n'"$r1:10: 読めない形(項目でない字句 :)"$'\n'"$r1:10: 読めない形(項目でない字句 ;)"$'\n'"$r1:10: 読めない形(項目でない字句 =)"$'\n'"$r1:10: 読めない形(項目でない字句 L10)"$'\n'"$r1:10: 読めない形(項目でない字句 box)"$'\n'"$r1:10: 読めない形(項目でない字句 const)"$'\n'"$r1:10: 読めない形(項目でない字句 fn)"$'\n'"$r1:10: 読めない形(項目でない字句 u8)"$'\n'"$r1:10: 読めない形(項目でない字句 x)"$'\n'"$r1:10: 読めない形(項目でない字句 |)"$'\n'"$r1:10: 読めない形(項目でない字句 |)"$'\n'"$r1:11: 読めない形(項目でない字句 ()"$'\n'"$r1:11: 読めない形(項目でない字句 :)"$'\n'"$r1:11: 読めない形(項目でない字句 ;)"$'\n'"$r1:11: 読めない形(項目でない字句 =)"$'\n'"$r1:11: 読めない形(項目でない字句 L11)"$'\n'"$r1:11: 読めない形(項目でない字句 const)"$'\n'"$r1:11: 読めない形(項目でない字句 {)"$'\n'"$r1:12: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 L1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 match)"$'\n'"$r1:1: 読めない形(項目でない字句 v)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 L2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 match)"$'\n'"$r1:2: 読めない形(項目でない字句 v)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 L3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 L4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 L5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 L6)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 L7)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 L8)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: 読めない形(項目でない字句 ()"$'\n'"$r1:9: 読めない形(項目でない字句 ->)"$'\n'"$r1:9: 読めない形(項目でない字句 0)"$'\n'"$r1:9: 読めない形(項目でない字句 :)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 =)"$'\n'"$r1:9: 読めない形(項目でない字句 L9)"$'\n'"$r1:9: 読めない形(項目でない字句 const)"$'\n'"$r1:9: 読めない形(項目でない字句 const)"$'\n'"$r1:9: 読めない形(項目でない字句 fn)"$'\n'"$r1:9: 読めない形(項目でない字句 u8)"$'\n'"$r1:9: 読めない形(項目でない字句 {)"$'\n'"$r1:9: 読めない形(項目でない字句 |)"$'\n'"$r1:9: 読めない形(項目でない字句 |)" \
  'R782 match の腕・ブロックの中の let と let else・クロージャの引数の、const のブロックと box のパターンと、ブロックの中の let と let else の | で始まるパターンと | でつないだパターン(rustc 1.97.0 は拒む)(const L1: () = match v { const { 1 } => {} };<改行>const L2: () = match v { box x => {} };<改行>const L3: () = { let const { 1 } = v; };<改行>const L4: () = { let box x = v; };<改行>const L5: () = { let | x = v; };<改行>const L6: () = { let const { 1 } = v else { loop {} }; };<改行>const L7: () = { let box x = v else { loop {} }; };<改行>const L8: () = { let | x = v else { loop {} }; };<改行>const L9: fn(u8) -> u8 = |const { 1 }| 0;<改行>const L10: fn(u8) -> u8 = |box x| 0;<改行>const L11: () = { let x | y = v; };)は、括弧・パイプの中のパターンを読み、const を項目と読まずに次の字句から読み直して、それぞれの行の字句を 読めない形(項目でない字句 …)で出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
{ printf 'struct S {\n' && repeated_lines_of 8000 'a: Vec<Option<(u8, [u8; 2], fn(u8) -> u8)>>, b: <u8 as Tr>::X,' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8003: std::fs::File" \
  'D250 フィールドの並びに型の引数・タプル・配列・fn ポインタ・限定パスの型のフィールド(a: Vec<Option<(u8, [u8; 2], fn(u8) -> u8)>>, b: <u8 as Tr>::X,)を 8000 行並べた struct も、プロセスごとの CPU 時間 10 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 10 "$tree"

place_tree || exit 1
{ printf 'const C: () = {\n' && repeated_lines_of 2500 'let (a, [b, ..]) = (1, [2, 3]); match a { 1 | 2 if b > 0 => {} _ => {} } let _f = |x: u8| x;' && printf '};\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:2503: std::fs::File" \
  'D251 初期化式のブロックの中にパターンのある let・match・クロージャの文(let (a, [b, ..]) = (1, [2, 3]); match a { 1 | 2 if b > 0 => {} _ => {} } let _f = |x: u8| x;)を 2500 行並べた const も、プロセスごとの CPU 時間 5 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
{ printf 'enum E {\n' && repeated_lines_of 8000 'A(u8, Vec<u8>), B { a: u8, b: (u8, u8) }, C = 1,' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8003: std::fs::File" \
  'D252 タプルと構造体のフィールドと判別値を持つバリアント(A(u8, Vec<u8>), B { a: u8, b: (u8, u8) }, C = 1,)を 8000 行並べた enum も、プロセスごとの CPU 時間 5 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

place_tree || exit 1
{ printf 'fn f(\n' && repeated_lines_of 8000 'x: (u8, Vec<u8>), S { a, .. }: S, &(ref y, mut z): &(u8, u8),' && printf ') {}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
run_case deny "$r1:8003: std::fs::File" \
  'D253 タプルの型・構造体のパターン・参照のタプルのパターンの引数(x: (u8, Vec<u8>), S { a, .. }: S, &(ref y, mut z): &(u8, u8),)を 8000 行並べた fn も、プロセスごとの CPU 時間 10 秒のうちに読み終えて、最後の行の -> std::fs::File を出す' \
  run_with_root_within_cpu_seconds 10 "$tree"

d260_label='D260 fn の本体の中でブロック・クロージャの本体・inline の mod・fn の本体({<改行>let _c = || {<改行>mod m {<改行>fn h() {)を順に 1 万 1250 回(4 万 5000 段)入れ子にした最も内側の fn の本体の pub ; と、その中の inline の mod の本体の ;・名前の無い fn・閉じ括弧の直前の外側の doc コメント(pub ;<改行>mod q {<改行>;<改行>fn ;<改行>fn k() {}<改行>/// d<改行>})も、mawk で走らせて、プロセスごとの CPU 時間 10 秒のうちに読み終え、; の行・fn の行(fn と後ろの ;)・doc コメントの行に 読めない形 を出し、閉じた後ろに置いた pub な fn の戻り値の std::fs::File も出す'
if [ -z "$mawk_path" ]; then
  report_skipped_cases 'PATH に mawk が無い' "$d260_label"
else
  place_tree || exit 1
  { printf 'fn f() {\n' && nested_blocks_of 11250 $'{\nlet _c = || {\nmod m {\nfn h() {' $'pub ;\nmod q {\n;\nfn ;\nfn k() {}\n/// d\n}' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:45002: 読めない形(項目でない字句 ;)"$'\n'"$r1:45004: 読めない形(項目でない字句 ;)"$'\n'"$r1:45005: 読めない形(項目でない字句 fn)"$'\n'"$r1:45005: 読めない形(項目でない字句 ;)"$'\n'"$r1:45007: 読めない形(項目でない字句 )"$'\n'"$r1:90010: std::fs::File" \
    "$d260_label" run_with_mawk_within_cpu_seconds 10 "$tree"
fi

d261_lines=20000
place_tree || exit 1
{ printf 'fn f() {\nmod m {\n' && repeated_lines_of "$d261_lines" 'x::' && printf 'y\n}\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
d261_expected="$(for ((d261_line = 3; d261_line < d261_lines + 3; d261_line++)); do printf '%s\n' "$r1:$d261_line: 読めない形(項目でない字句 ::)" "$r1:$d261_line: 読めない形(項目でない字句 x)"; done)"
run_case deny "$d261_expected"$'\n'"$r1:$((d261_lines + 3)): 読めない形(項目でない字句 y)"$'\n'"$r1:$((d261_lines + 6)): std::fs::File" \
  'D261 fn の本体の中の inline の mod の本体に、! の続かないパスの段(x::)を 2 万個続けた形(fn f() {<改行>mod m {<改行>x::<改行>…<改行>y<改行>}<改行>})(rustc 1.97.0 は拒む)も、プロセスごとの CPU 時間 5 秒のうちに読み終え、段ごとに x と :: の行に 読めない形(項目でない字句 …)を出し、y の行と、閉じた後ろに置いた pub な fn の戻り値の std::fs::File も出す' \
  run_with_root_within_cpu_seconds 5 "$tree"

d262_label='D262 fn の本体の中で属性(#[a)を 10 万段に入れ子にし、最も内側の閉じ括弧の直前に外側の doc コメントを置いた形(fn f() {<改行>#[a<改行>…<改行>/// d<改行>]<改行>…<改行>let _x = 1;<改行>})(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え、いちばん外の属性の中の属性の行に 読めない形(項目でない字句 )を 1 行だけ出し、最後の行の -> std::fs::File を出す'
d263_label='D263 属性の = の後ろに + 1 を 10 万個続け、閉じ括弧の直前に外側の doc コメントを置いた形(#[doc = 1<改行>+ 1<改行>…<改行>/// d<改行>])(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え、doc コメントの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File を出す'
d264_label='D264 fn の本体の中で、ラベルの綴りが fn の loop('\''fn: loop {)を 2 万段に入れ子にした形(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え、ラベルの行ごとに 読めない形(キーワードの名前のライフタイム '\''fn)を出し、最後の行の -> std::fs::File を出す'
d265_label='D265 属性の unsafe( を 10 万段に入れ子にした形(#[<改行>unsafe(<改行>…<改行>x<改行>)<改行>…<改行>])(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え(unsafe(…) の中は 1 段だけ読む)、最後の行の -> std::fs::File だけを出す'
d266_label='D266 fn の本体の中で、被演算子(x)の後ろに外側の属性(#[a])を 10 万個並べた形(fn f() {<改行>let _x = x<改行>#[a]<改行>…<改行>.y;<改行>})(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 10 秒のうちに検査できなくならずに読み終え、並びの最後の属性の行に 読めない形(項目でない字句 )を 1 行だけ出し、最後の行の -> std::fs::File を出す'
d267_label='D267 fn の本体の中の match に、ガードの if を持つ腕(_ if c => 1,)を 2 万個並べた形(rustc 1.97.0 は受ける)も、mawk で走らせて、プロセスごとの CPU 時間 10 秒のうちに検査できなくならずに読み終え(ガードの if から if の本体を探すのを、=> か次の腕のガードの if でやめる)、最後の行の -> std::fs::File だけを出す'
d268_label='D268 fn の本体の中で if を 10 万個続けた条件(fn f() {<改行>if<改行>…<改行>true {}<改行>})(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え(if の本体を探すのを次の if でやめる)、最後の行の -> std::fs::File だけを出す'
d269_label='D269 fn の本体の中の let のパターンでタプル構造体のパターン(Some(…))を 5 万段に入れ子にし、最も内側の要素の前に外側の属性を置いた形(fn f() {<改行>let<改行>Some(<改行>…<改行>#[allow(unused)]<改行>_x<改行>)<改行>…<改行>= y;<改行>})(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え、属性の行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File を出す'
d270_label='D270 fn の本体の中の let の型で型の引数(Vec<…>)を 5 万段に入れ子にし、最も内側の型の前に外側の doc コメントを置いた形(fn f() {<改行>let _x:<改行>Vec<<改行>…<改行>/// d<改行>u8<改行>><改行>…<改行>= y;<改行>})(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え、doc コメントの行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File を出す'
d271_label='D271 fn の本体の中の let の型の頭に外側の属性(#[a])を 10 万個並べた形(fn f() {<改行>let _x:<改行>#[a]<改行>…<改行>u8 = 1;<改行>})(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え、並びの最後の属性の行に 読めない形(項目でない字句 )を 1 行だけ出し、最後の行の -> std::fs::File を出す'
d272_label='D272 fn の本体の中に、構造体のパターンと構造体の式と型の付いた閉包を持つ let の文(let S { a, .. } = S { a: |x: u8| -> u8 { x }, ..s };)を 1 万個並べた形(rustc 1.97.0 は受ける)も、mawk で走らせて、プロセスごとの CPU 時間 10 秒のうちに検査できなくならずに読み終え、最後の行の -> std::fs::File だけを出す'
d273_label='D273 fn の本体の中で、型の付いた引数の閉包(|_x: u8|)を 5 万段に入れ子にし、最も内側の閉包の引数の型の前に外側の属性を置いた形(fn f() {<改行>let _c =<改行>|_x: u8|<改行>…<改行>|_y:<改行>#[allow(unused)]<改行>u8| 1;<改行>})(rustc 1.97.0 は拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え、属性の行に 読めない形(項目でない字句 )を出し、最後の行の -> std::fs::File を出す'
d274_label='D274 型の配列の長さの式で、被演算子の位置に外側の属性(#[a])を 2 万 5 千個並べ、後ろに式が続く形(fn f(a: [u8;<改行>#[a]<改行>…<改行>1]) {})と、括弧の閉じまで属性が続く形(fn h(a: [u8;<改行>#[a]<改行>…<改行>]) {})(rustc 1.97.0 は前を受け、後ろを拒む)も、mawk で走らせて、プロセスごとの CPU 時間 5 秒のうちに検査できなくならずに読み終え、それぞれの並びの最後の属性の行に 読めない形(項目でない字句 )を 1 行ずつ出し、最後の行の -> std::fs::File を出す'
d278_label='D278 pub な fn の型引数の並びの名前の位置と引数の頭に外側の属性(#[a])を 2 万 5 千個ずつ並べた形(pub fn f<<改行>#[a]<改行>…<改行>T>(<改行>#[a]<改行>…<改行>_x: T) {}。rustc 1.97.0 は #[cfg(any())] で外した中で受ける)も、mawk で走らせて、プロセスごとの CPU 時間 10 秒のうちに検査できなくならずに属性を飛ばして T を宣言し、型引数 T と最後の行の -> std::fs::File だけを出し、属性の中の a を出さない'
if [ -z "$mawk_path" ]; then
  report_skipped_cases 'PATH に mawk が無い' "$d262_label" "$d263_label" "$d264_label" "$d265_label" "$d266_label" "$d267_label" "$d268_label" \
    "$d269_label" "$d270_label" "$d271_label" "$d272_label" "$d273_label" "$d274_label" "$d278_label"
else
  place_tree || exit 1
  { printf 'fn f() {\n' && repeated_lines_of 100000 '#[a' && printf '/// d\n' && repeated_lines_of 100000 ']' && printf 'let _x = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:200005: std::fs::File" \
    "$d262_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf '#[doc = 1\n' && repeated_lines_of 100000 '+ 1' && printf '/// d\n]\nfn f() {}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:100002: 読めない形(項目でない字句 )"$'\n'"$r1:100005: std::fs::File" \
    "$d263_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  d264_depth=20000
  place_tree || exit 1
  { printf 'fn f() {\n' && repeated_lines_of "$d264_depth" "'fn: loop {" && repeated_lines_of "$d264_depth" '}' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  d264_expected="$(for ((d264_line = 2; d264_line < d264_depth + 2; d264_line++)); do printf '%s\n' "$r1:$d264_line: 読めない形(キーワードの名前のライフタイム 'fn)"; done)"
  run_case deny "$d264_expected"$'\n'"$r1:$((d264_depth * 2 + 3)): std::fs::File" \
    "$d264_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf '#[\n' && repeated_lines_of 100000 'unsafe(' && printf 'x\n' && repeated_lines_of 100000 ')' && printf ']\nfn f() {}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:200005: std::fs::File" \
    "$d265_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf 'fn f() {\nlet _x = x\n' && repeated_lines_of 100000 '#[a]' && printf '.y;\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:100002: 読めない形(項目でない字句 )"$'\n'"$r1:100005: std::fs::File" \
    "$d266_label" run_with_mawk_within_cpu_seconds 10 "$tree"

  place_tree || exit 1
  { printf 'fn f() {\nmatch 1 {\n' && repeated_lines_of 20000 '_ if c => 1,' && printf '_ => {\n#![allow(unused)]\n}\n}\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:20008: std::fs::File" \
    "$d267_label" run_with_mawk_within_cpu_seconds 10 "$tree"

  place_tree || exit 1
  { printf 'fn f() {\n' && repeated_lines_of 100000 'if' && printf 'true {}\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:100004: std::fs::File" \
    "$d268_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf 'fn f() {\nlet\n' && repeated_lines_of 50000 'Some(' && printf '#[allow(unused)]\n_x\n' && repeated_lines_of 50000 ')' && printf '= y;\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:50003: 読めない形(項目でない字句 )"$'\n'"$r1:100007: std::fs::File" \
    "$d269_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf 'fn f() {\nlet _x:\n' && repeated_lines_of 50000 'Vec<' && printf '/// d\nu8\n' && repeated_lines_of 50000 '>' && printf '= y;\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:50003: 読めない形(項目でない字句 )"$'\n'"$r1:100007: std::fs::File" \
    "$d270_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf 'fn f() {\nlet _x:\n' && repeated_lines_of 100000 '#[a]' && printf 'u8 = 1;\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:100002: 読めない形(項目でない字句 )"$'\n'"$r1:100005: std::fs::File" \
    "$d271_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf 'fn f() {\n' && repeated_lines_of 10000 'let S { a, .. } = S { a: |x: u8| -> u8 { x }, ..s };' && printf '}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:10003: std::fs::File" \
    "$d272_label" run_with_mawk_within_cpu_seconds 10 "$tree"

  place_tree || exit 1
  { printf 'fn f() {\nlet _c =\n' && repeated_lines_of 50000 '|_x: u8|' && printf '|_y:\n#[allow(unused)]\nu8| 1;\n}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:50004: 読めない形(項目でない字句 )"$'\n'"$r1:50007: std::fs::File" \
    "$d273_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf 'fn f(a: [u8;\n' && repeated_lines_of 25000 '#[a]' && printf '1]) {}\nfn h(a: [u8;\n' && repeated_lines_of 25000 '#[a]' && printf ']) {}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:25001: 読めない形(項目でない字句 )"$'\n'"$r1:50003: 読めない形(項目でない字句 )"$'\n'"$r1:50005: std::fs::File" \
    "$d274_label" run_with_mawk_within_cpu_seconds 5 "$tree"

  place_tree || exit 1
  { printf 'pub fn f<\n' && repeated_lines_of 25000 '#[a]' && printf 'T>(\n' && repeated_lines_of 25000 '#[a]' && printf '_x: T) {}\npub fn g() -> std::fs::File { loop {} }\n'; } | place_case || exit 1
  run_case deny "$r1:25002: 型引数 T"$'\n'"$r1:50004: std::fs::File" \
    "$d278_label" run_with_mawk_within_cpu_seconds 10 "$tree"

fi

place_tree || exit 1
printf '%s\n' 'const M1: u8 = { S {} x };' 'const M2: () = { || {} f };' 'const M3: () = { a = async {} b };' 'const M4: () = { x = if c {} else {} y };' 'const M5: () = match x { 0 => S {} 1 => {} };' 'const M6: () = match x { 0 => async {} 1 => {} };' 'const M7: () = match x { 0 => m! {} 1 => {} };' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 M1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 M2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 M3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 M4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 M5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 match)"$'\n'"$r1:5: 読めない形(項目でない字句 x)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 M6)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 match)"$'\n'"$r1:6: 読めない形(項目でない字句 x)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 M7)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 match)"$'\n'"$r1:7: 読めない形(項目でない字句 x)"$'\n'"$r1:7: 読めない形(項目でない字句 {)" \
  'R787 初期化式のブロックの中と match の腕の、ブロックの形で始まらない式(struct の式・クロージャ・代入・{ で囲むマクロの腕)が } で終わった後ろの ; / , の無い文・腕(rustc 1.97.0 は拒む)(const M1: u8 = { S {} x };<改行>const M2: () = { || {} f };<改行>const M3: () = { a = async {} b };<改行>const M4: () = { x = if c {} else {} y };<改行>const M5: () = match x { 0 => S {} 1 => {} };<改行>const M6: () = match x { 0 => async {} 1 => {} };<改行>const M7: () = match x { 0 => m! {} 1 => {} };)は、ブロックの形で始まった文・腕だけを ; / , を省いてよいものと読み、後ろの字句を項目でない字句として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn b8<(u8 pub fn h() -> std::fs::File { loop {} })>() {}' 'fn b9<[u8 pub fn h() -> std::fs::File { loop {} }]>() {}' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 b8)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 [)"$'\n'"$r1:2: 読めない形(項目でない字句 b9)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)" \
  'R788 pub でない fn の型引数の並びの、名前の無い括弧の中の余分な字句(rustc 1.97.0 は拒む)(fn b8<(u8 pub fn h() -> std::fs::File { loop {} })>() {}<改行>fn b9<[u8 pub fn h() -> std::fs::File { loop {} }]>() {})は、名前の無い括弧の中も型の並びとして読み、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn b2(x: impl Tr<(u8) = u8>) {}' 'fn b3(x: impl Tr<&u8: Copy>) {}' 'fn b4(x: impl Tr<a::B = u8>) {}' 'fn b5(x: impl Tr<'\''a = u8>) {}' 'fn b6(x: impl Tr<A =>) {}' 'fn b7(x: impl Tr<A:: = u8>) {}' 'fn f22(x: impl Tr<A as u8>) {}' 'fn f23(x: impl Tr<! = u8>) {}' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 b2)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 b3)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 b4)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 b5)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 b6)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 b7)"$'\n'"$r1:6: 読めない形(項目でない字句 fn)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 f22)"$'\n'"$r1:7: 読めない形(項目でない字句 fn)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 f23)"$'\n'"$r1:8: 読めない形(項目でない字句 fn)"$'\n'"$r1:8: 読めない形(項目でない字句 {)" \
  'R789 型の引数の束縛の左辺が識別子 1 段(と <…>・::<…>・(…))でない形と、右辺の無い束縛(rustc 1.97.0 は拒む)(fn b2(x: impl Tr<(u8) = u8>) {}<改行>fn b3(x: impl Tr<&u8: Copy>) {}<改行>fn b4(x: impl Tr<a::B = u8>) {}<改行>fn b5(x: impl Tr<'\''a = u8>) {}<改行>fn b6(x: impl Tr<A =>) {}<改行>fn b7(x: impl Tr<A:: = u8>) {}<改行>fn f22(x: impl Tr<A as u8>) {}<改行>fn f23(x: impl Tr<! = u8>) {})は、束縛と読まずに型として読み、= / : / as を項目でない字句として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const F1: () = { S { '\''a: 1 }; };' 'const F2: () = { S { "a": 1 }; };' 'const F3: () = { let S { '\''a: x } = y; };' 'const F4: () = match x { fn => {} };' 'const F5: () = { let (a, fn) = b; };' 'const F12: u8 = (1, struct);' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 F1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 F2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 F3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 F4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 match)"$'\n'"$r1:4: 読めない形(項目でない字句 x)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 F5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 F12)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 u8)" \
  'R790 struct の式・struct のパターンのフィールドの名前の位置のライフタイムと文字列と、パターン・式の位置の、パターン・式を始めないキーワード(rustc 1.97.0 は拒む)(const F1: () = { S { '\''a: 1 }; };<改行>const F2: () = { S { "a": 1 }; };<改行>const F3: () = { let S { '\''a: x } = y; };<改行>const F4: () = match x { fn => {} };<改行>const F5: () = { let (a, fn) = b; };<改行>const F12: u8 = (1, struct);)は、フィールドの名前・パターン・式として読まず、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'struct F6 { '\''a: u8 }' 'struct F7 { 1: u8 }' 'enum F8 { '\''a }' 'enum F9 { 1 }' 'fn f10('\''a: u8) {}' 'const F13: () = { macro_rules! 1 {} };' 'struct F14(S<1.x>);' 'struct F15(S<"a".0>);' 'fn f17(&x self) {}' 'type F19 = fn('\''a: u8);' 'const F18: () = { return {} x };' 'const F20: () = match x { 0 => return {} 1 => {} };' | place_case || exit 1
run_case deny "$r1:10: 読めない形(項目でない字句 ()"$'\n'"$r1:10: 読めない形(項目でない字句 ;)"$'\n'"$r1:10: 読めない形(項目でない字句 =)"$'\n'"$r1:10: 読めない形(項目でない字句 F19)"$'\n'"$r1:10: 読めない形(項目でない字句 fn)"$'\n'"$r1:10: 読めない形(項目でない字句 type)"$'\n'"$r1:11: 読めない形(項目でない字句 ()"$'\n'"$r1:11: 読めない形(項目でない字句 :)"$'\n'"$r1:11: 読めない形(項目でない字句 ;)"$'\n'"$r1:11: 読めない形(項目でない字句 =)"$'\n'"$r1:11: 読めない形(項目でない字句 F18)"$'\n'"$r1:11: 読めない形(項目でない字句 const)"$'\n'"$r1:11: 読めない形(項目でない字句 {)"$'\n'"$r1:12: 読めない形(項目でない字句 ()"$'\n'"$r1:12: 読めない形(項目でない字句 :)"$'\n'"$r1:12: 読めない形(項目でない字句 ;)"$'\n'"$r1:12: 読めない形(項目でない字句 =)"$'\n'"$r1:12: 読めない形(項目でない字句 F20)"$'\n'"$r1:12: 読めない形(項目でない字句 const)"$'\n'"$r1:12: 読めない形(項目でない字句 match)"$'\n'"$r1:12: 読めない形(項目でない字句 x)"$'\n'"$r1:12: 読めない形(項目でない字句 {)"$'\n'"$r1:1: 読めない形(項目でない字句 F6)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 F7)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 F8)"$'\n'"$r1:3: 読めない形(項目でない字句 enum)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 F9)"$'\n'"$r1:4: 読めない形(項目でない字句 enum)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 f10)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 F13)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 F14)"$'\n'"$r1:7: 読めない形(項目でない字句 struct)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 F15)"$'\n'"$r1:8: 読めない形(項目でない字句 struct)"$'\n'"$r1:9: 読めない形(項目でない字句 ()"$'\n'"$r1:9: 読めない形(項目でない字句 f17)"$'\n'"$r1:9: 読めない形(項目でない字句 fn)"$'\n'"$r1:9: 読めない形(項目でない字句 {)" \
  'R791 フィールド・バリアント・引数・fn ポインタの引数・macro_rules の名前の位置の識別子でない字句と、const 引数の数の後ろの . の後ろの識別子・文字列の後ろの .・& の後ろのライフタイムでない字句と self・ブロックの形で始まらない return の文と腕(rustc 1.97.0 は拒む)(struct F6 { '\''a: u8 }<改行>struct F7 { 1: u8 }<改行>enum F8 { '\''a }<改行>enum F9 { 1 }<改行>fn f10('\''a: u8) {}<改行>const F13: () = { macro_rules! 1 {} };<改行>struct F14(S<1.x>);<改行>struct F15(S<"a".0>);<改行>fn f17(&x self) {}<改行>type F19 = fn('\''a: u8);<改行>const F18: () = { return {} x };<改行>const F20: () = match x { 0 => return {} 1 => {} };)は、名前・数・self の引数・ブロックで終わる文として読まず、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'impl<T: Tr<u8 pub fn h() -> std::fs::File { loop {} }>>' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 T)"$'\n'"$r1:1: 読めない形(項目でない字句 Tr)"$'\n'"$r1:1: 読めない形(項目でない字句 impl)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)" \
  'R792 型の前で字句の列が終わる impl の型引数の並びの中の余分な字句(rustc 1.97.0 は拒む)(impl<T: Tr<u8 pub fn h() -> std::fs::File { loop {} }>>)は、型が無くても型引数の並びの中を読み、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const A1: () = (async { 1 2 });' 'const A2: fn(u8) -> u8 = |x| -> u8 { 1 2 };' 'const A3: () = (unsafe { 1 2 });' 'const A4: () = (loop { 1 2 });' 'const A5: () = (const { 1 2 });' 'const A6: () = (<u8 u8 as Tr>::f());' 'const A7: () = { let Some(x) = y else { 1 2 }; };' 'const A8: () = match v { None::<u8 u8> => {} };' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 ->)"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 A2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 x)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 |)"$'\n'"$r1:2: 読めない形(項目でない字句 |)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 A3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 A4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 A5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 A6)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 A7)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 A8)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 match)"$'\n'"$r1:8: 読めない形(項目でない字句 v)"$'\n'"$r1:8: 読めない形(項目でない字句 {)" \
  'R793 式の位置の async・unsafe・loop・const のブロックと、クロージャの -> の型の後ろのブロックと、限定パスの <…> と、let else のブロックと、パターンのターボフィッシュの <…> の中の余分な字句(rustc 1.97.0 は拒む)(const A1: () = (async { 1 2 });<改行>const A2: fn(u8) -> u8 = |x| -> u8 { 1 2 };<改行>const A3: () = (unsafe { 1 2 });<改行>const A4: () = (loop { 1 2 });<改行>const A5: () = (const { 1 2 });<改行>const A6: () = (<u8 u8 as Tr>::f());<改行>const A7: () = { let Some(x) = y else { 1 2 }; };<改行>const A8: () = match v { None::<u8 u8> => {} };)は、積んだ括弧の中を種類ごとに読み、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn b2(x: impl for<'\''a '\''b> Fn()) {}' 'struct B3(S<{ 1 2 }>);' 'fn b4(x: impl Tr<A<u8 u8> = u8>) {}' 'fn b5<[u8, u8]>() {}' 'fn b6<{u8, u8}>() {}' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 b2)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 B3)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 b4)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 <)"$'\n'"$r1:4: 読めない形(項目でない字句 >)"$'\n'"$r1:4: 読めない形(項目でない字句 [)"$'\n'"$r1:4: 読めない形(項目でない字句 b5)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 <)"$'\n'"$r1:5: 読めない形(項目でない字句 >)"$'\n'"$r1:5: 読めない形(項目でない字句 b6)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 {)" \
  'R794 境界の for<…> と、const 引数のブロックと、束縛の左辺の <…> と、名前の無い型引数の [ ] と { } の中の余分な字句(rustc 1.97.0 は拒む)(fn b2(x: impl for<'\''a '\''b> Fn()) {}<改行>struct B3(S<{ 1 2 }>);<改行>fn b4(x: impl Tr<A<u8 u8> = u8>) {}<改行>fn b5<[u8, u8]>() {}<改行>fn b6<{u8, u8}>() {})は、積んだ括弧の中を種類ごとに読み、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn c1(x: (u8; u8)) {}' 'const C2: () = (1; 2);' 'fn c3(x: [u8, 3]) {}' 'fn c4(x: []) {}' 'fn c5(x: <u8 as &Tr>::X) {}' 'fn c6(x: Box<dyn (Tr, U)>) {}' 'fn c7(x: S<'\''a: '\''b>) {}' 'fn c8<'\''a = '\''static>() {}' 'fn c9<const N>() {}' 'fn c10(x: impl Tr<A<u8><u8> = u8>) {}' | place_case || exit 1
run_case deny "$r1:10: 読めない形(項目でない字句 ()"$'\n'"$r1:10: 読めない形(項目でない字句 c10)"$'\n'"$r1:10: 読めない形(項目でない字句 fn)"$'\n'"$r1:10: 読めない形(項目でない字句 {)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 c1)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 C2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 c3)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 c4)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 c5)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 c6)"$'\n'"$r1:6: 読めない形(項目でない字句 fn)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 c7)"$'\n'"$r1:7: 読めない形(項目でない字句 fn)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 <)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 >)"$'\n'"$r1:8: 読めない形(項目でない字句 a)"$'\n'"$r1:8: 読めない形(項目でない字句 c8)"$'\n'"$r1:8: 読めない形(項目でない字句 fn)"$'\n'"$r1:8: 読めない形(項目でない字句 static)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: 読めない形(項目でない字句 ()"$'\n'"$r1:9: 読めない形(項目でない字句 <)"$'\n'"$r1:9: 読めない形(項目でない字句 >)"$'\n'"$r1:9: 読めない形(項目でない字句 N)"$'\n'"$r1:9: 読めない形(項目でない字句 c9)"$'\n'"$r1:9: 読めない形(項目でない字句 const)"$'\n'"$r1:9: 読めない形(項目でない字句 fn)"$'\n'"$r1:9: 読めない形(項目でない字句 {)" \
  'R795 型と括弧の中の、その位置に待たない字句(タプルの型と括弧の式の ;・配列の型の ,・空の配列の型・限定パスの as の後ろの &・dyn の後ろの括弧の中の ,・型の引数のライフタイムの後ろの :・型引数のライフタイムの後ろの =・型の無い const 引数・束縛の左辺の 2 つ目の <…>)(rustc 1.97.0 は拒む)(fn c1(x: (u8; u8)) {}<改行>const C2: () = (1; 2);<改行>fn c3(x: [u8, 3]) {}<改行>fn c4(x: []) {}<改行>fn c5(x: <u8 as &Tr>::X) {}<改行>fn c6(x: Box<dyn (Tr, U)>) {}<改行>fn c7(x: S<'\''a: '\''b>) {}<改行>fn c8<'\''a = '\''static>() {}<改行>fn c9<const N>() {}<改行>fn c10(x: impl Tr<A<u8><u8> = u8>) {})は、括弧の中の並びを許可リストで読み、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'struct C11 { a }' 'enum C12 { A(u8) { a: u8 } }' 'const C13: [u8; 2] = [1; 2, 3];' 'const C14: () = { let (a + b) = v; };' 'const C15: () = { fn g() 1 };' 'const C16: () = match x { 0 => 1; _ => 2 };' 'const C17: () = { 1, 2 };' 'const C18: () = { let ({a}) = v; };' 'const C19: () = match x { 0 = > 1 };' 'struct C20(S<1 .0>);' | place_case || exit 1
run_case deny "$r1:10: 読めない形(項目でない字句 ()"$'\n'"$r1:10: 読めない形(項目でない字句 ;)"$'\n'"$r1:10: 読めない形(項目でない字句 C20)"$'\n'"$r1:10: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 C11)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 C12)"$'\n'"$r1:2: 読めない形(項目でない字句 enum)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 C13)"$'\n'"$r1:3: 読めない形(項目でない字句 [)"$'\n'"$r1:3: 読めない形(項目でない字句 [)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 C14)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 C15)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 C16)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 match)"$'\n'"$r1:6: 読めない形(項目でない字句 x)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 C17)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 C18)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: 読めない形(項目でない字句 ()"$'\n'"$r1:9: 読めない形(項目でない字句 :)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 =)"$'\n'"$r1:9: 読めない形(項目でない字句 C19)"$'\n'"$r1:9: 読めない形(項目でない字句 const)"$'\n'"$r1:9: 読めない形(項目でない字句 match)"$'\n'"$r1:9: 読めない形(項目でない字句 x)"$'\n'"$r1:9: 読めない形(項目でない字句 {)" \
  'R796 フィールド・バリアント・式・パターン・腕の、その位置に待たない字句(型の無いフィールド・( ) と { } を両方持つバリアント・配列の式の長さの後ろの ,・パターンの +・ブロックの中の項目の見出しの後ろの式・腕の後ろの ;・文の後ろの ,・括弧の中の { で始まるパターン・離れた = と >・const 引数の数と離れた .)(rustc 1.97.0 は拒む)(struct C11 { a }<改行>enum C12 { A(u8) { a: u8 } }<改行>const C13: [u8; 2] = [1; 2, 3];<改行>const C14: () = { let (a + b) = v; };<改行>const C15: () = { fn g() 1 };<改行>const C16: () = match x { 0 => 1; _ => 2 };<改行>const C17: () = { 1, 2 };<改行>const C18: () = { let ({a}) = v; };<改行>const C19: () = match x { 0 = > 1 };<改行>struct C20(S<1 .0>);)は、並びを許可リストで読み、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const C21: () = { if match v { _ => true } x };' 'const C22: () = { match x { _ => 1 }.y + S {} z };' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 C21)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 C22)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 {)" \
  'R797 ブロックの中の、条件の中で閉じたブロックの形の後ろと、. で続けた後ろの、; の無い文(rustc 1.97.0 は拒む)(const C21: () = { if match v { _ => true } x };<改行>const C22: () = { match x { _ => 1 }.y + S {} z };)は、条件の後ろのブロックを待つあいだと、続けた後ろでは文を終えず、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const E1: u8 = (a[1, 2]);' 'const E2: u8 = (a[1; 2]);' 'const E3: () = { let x else { loop {} }; };' 'const E4: () = { let x: u8 else { loop {} }; };' 'const E5: () = { let x = S {} else { loop {} }; };' 'const E6: () = { let S { ref a: b } = v; };' 'const E7: () = { let S { mut 0: x } = v; };' 'const E8: () = { S { 0 }; };' 'const E9: () = { let S { 0 } = v; };' 'const E10: () = match x { a | => {} };' 'const E11: () = { '\''a: 1 };' 'const E12: () = { macro_rules! m () 1 };' 'fn e13(x: u8, self) {}' 'fn e14<'\''a: '\''b + Copy>() {}' 'const E15: () = { let {a} = v; };' 'fn e16(x: impl Tr<N = 3>) {}' | place_case || exit 1
run_case deny "$r1:10: 読めない形(項目でない字句 ()"$'\n'"$r1:10: 読めない形(項目でない字句 :)"$'\n'"$r1:10: 読めない形(項目でない字句 ;)"$'\n'"$r1:10: 読めない形(項目でない字句 =)"$'\n'"$r1:10: 読めない形(項目でない字句 E10)"$'\n'"$r1:10: 読めない形(項目でない字句 const)"$'\n'"$r1:10: 読めない形(項目でない字句 match)"$'\n'"$r1:10: 読めない形(項目でない字句 x)"$'\n'"$r1:10: 読めない形(項目でない字句 {)"$'\n'"$r1:11: 読めない形(項目でない字句 ()"$'\n'"$r1:11: 読めない形(項目でない字句 :)"$'\n'"$r1:11: 読めない形(項目でない字句 ;)"$'\n'"$r1:11: 読めない形(項目でない字句 =)"$'\n'"$r1:11: 読めない形(項目でない字句 E11)"$'\n'"$r1:11: 読めない形(項目でない字句 const)"$'\n'"$r1:11: 読めない形(項目でない字句 {)"$'\n'"$r1:12: 読めない形(項目でない字句 ()"$'\n'"$r1:12: 読めない形(項目でない字句 :)"$'\n'"$r1:12: 読めない形(項目でない字句 ;)"$'\n'"$r1:12: 読めない形(項目でない字句 =)"$'\n'"$r1:12: 読めない形(項目でない字句 E12)"$'\n'"$r1:12: 読めない形(項目でない字句 const)"$'\n'"$r1:12: 読めない形(項目でない字句 {)"$'\n'"$r1:13: 読めない形(項目でない字句 ()"$'\n'"$r1:13: 読めない形(項目でない字句 e13)"$'\n'"$r1:13: 読めない形(項目でない字句 fn)"$'\n'"$r1:13: 読めない形(項目でない字句 {)"$'\n'"$r1:14: 読めない形(項目でない字句 ()"$'\n'"$r1:14: 読めない形(項目でない字句 +)"$'\n'"$r1:14: 読めない形(項目でない字句 :)"$'\n'"$r1:14: 読めない形(項目でない字句 <)"$'\n'"$r1:14: 読めない形(項目でない字句 >)"$'\n'"$r1:14: 読めない形(項目でない字句 Copy)"$'\n'"$r1:14: 読めない形(項目でない字句 a)"$'\n'"$r1:14: 読めない形(項目でない字句 b)"$'\n'"$r1:14: 読めない形(項目でない字句 e14)"$'\n'"$r1:14: 読めない形(項目でない字句 fn)"$'\n'"$r1:14: 読めない形(項目でない字句 {)"$'\n'"$r1:15: 読めない形(項目でない字句 ()"$'\n'"$r1:15: 読めない形(項目でない字句 :)"$'\n'"$r1:15: 読めない形(項目でない字句 ;)"$'\n'"$r1:15: 読めない形(項目でない字句 =)"$'\n'"$r1:15: 読めない形(項目でない字句 E15)"$'\n'"$r1:15: 読めない形(項目でない字句 const)"$'\n'"$r1:15: 読めない形(項目でない字句 {)"$'\n'"$r1:16: 読めない形(項目でない字句 ()"$'\n'"$r1:16: 読めない形(項目でない字句 e16)"$'\n'"$r1:16: 読めない形(項目でない字句 fn)"$'\n'"$r1:16: 読めない形(項目でない字句 {)"$'\n'"$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 E1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 E2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 E3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 E4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 E6)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 E7)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 E8)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: 読めない形(項目でない字句 ()"$'\n'"$r1:9: 読めない形(項目でない字句 :)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 =)"$'\n'"$r1:9: 読めない形(項目でない字句 E9)"$'\n'"$r1:9: 読めない形(項目でない字句 const)"$'\n'"$r1:9: 読めない形(項目でない字句 {)" \
  'R798 添字の , と ;・= の無い let else と } で終わる初期化式の let else・ref / mut の付いたフィールドのパターンの :・数の名前の省略・腕のパターンの末尾の |・ブロックの形でない式の前のラベル・( ) の macro_rules の後ろの ; の欠け・最初でない self・ライフタイムの型引数の型の境界・let の直後の { で始まるパターン・関連 const の束縛(rustc 1.97.0 は拒む。関連 const の束縛は feature gate(E0658)で拒む)(const E1: u8 = (a[1, 2]);<改行>const E2: u8 = (a[1; 2]);<改行>const E3: () = { let x else { loop {} }; };<改行>const E4: () = { let x: u8 else { loop {} }; };<改行>const E5: () = { let x = S {} else { loop {} }; };<改行>const E6: () = { let S { ref a: b } = v; };<改行>const E7: () = { let S { mut 0: x } = v; };<改行>const E8: () = { S { 0 }; };<改行>const E9: () = { let S { 0 } = v; };<改行>const E10: () = match x { a | => {} };<改行>const E11: () = { '\''a: 1 };<改行>const E12: () = { macro_rules! m () 1 };<改行>fn e13(x: u8, self) {}<改行>fn e14<'\''a: '\''b + Copy>() {}<改行>const E15: () = { let {a} = v; };<改行>fn e16(x: impl Tr<N = 3>) {})は、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const E1: () = { let _ = |x|| 1; };' 'const E2: () = { let _ = |x|| move |y| y; };' 'const E3: () = { let _ = |x||-> u8 { 1 }; };' 'const E4: () = { let _ = |x, #[a]||y| y; };' 'const E5: () = { let _ = |x,,||y| y; };' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 E1)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 E2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 E3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 E4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 {)" \
  'R799 クロージャの引数を閉じる || の後ろの、内側のクロージャの引数を閉じる | の欠け・move・戻り値の型と、属性だけの引数と , の並びの後ろの ||(rustc 1.97.0 は拒む)(const E1: () = { let _ = |x|| 1; };<改行>const E2: () = { let _ = |x|| move |y| y; };<改行>const E3: () = { let _ = |x||-> u8 { 1 }; };<改行>const E4: () = { let _ = |x, #[a]||y| y; };<改行>const E5: () = { let _ = |x,,||y| y; };)は、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn e1(x 123: u8) {}' 'const E2: () = { let x 123 = 1; };' 'const E3: () = match v { (1) 2 => {} _ => {} };' 'const E4: () = match v { 1 2 => {} _ => {} };' 'const E5: () = match v { "a" "b" => {} _ => {} };' 'const E6: () = { let ref 1 = x; };' 'const E7: () = match v { m!() 1 => {} _ => {} };' 'const E8: () = match v { None::<u8> 1 => {} _ => {} };' 'const E9: () = { let _ = |x 1| x; };' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 e1)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 E2)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 E3)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 match)"$'\n'"$r1:3: 読めない形(項目でない字句 v)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 E4)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 match)"$'\n'"$r1:4: 読めない形(項目でない字句 v)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 E5)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 match)"$'\n'"$r1:5: 読めない形(項目でない字句 v)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 :)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 =)"$'\n'"$r1:6: 読めない形(項目でない字句 E6)"$'\n'"$r1:6: 読めない形(項目でない字句 const)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 :)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 =)"$'\n'"$r1:7: 読めない形(項目でない字句 E7)"$'\n'"$r1:7: 読めない形(項目でない字句 const)"$'\n'"$r1:7: 読めない形(項目でない字句 match)"$'\n'"$r1:7: 読めない形(項目でない字句 v)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 ;)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 E8)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 match)"$'\n'"$r1:8: 読めない形(項目でない字句 v)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: 読めない形(項目でない字句 ()"$'\n'"$r1:9: 読めない形(項目でない字句 :)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 =)"$'\n'"$r1:9: 読めない形(項目でない字句 E9)"$'\n'"$r1:9: 読めない形(項目でない字句 const)"$'\n'"$r1:9: 読めない形(項目でない字句 {)" \
  'R800 語・括弧・ref・マクロの呼び出し・パスの <…>・リテラルで閉じたパターンの後ろに、つなぐ字句を挟まずに続くリテラル(fn とクロージャの引数・let・腕)(rustc 1.97.0 は拒む)(fn e1(x 123: u8) {}<改行>const E2: () = { let x 123 = 1; };<改行>const E3: () = match v { (1) 2 => {} _ => {} };<改行>const E4: () = match v { 1 2 => {} _ => {} };<改行>const E5: () = match v { "a" "b" => {} _ => {} };<改行>const E6: () = { let ref 1 = x; };<改行>const E7: () = match v { m!() 1 => {} _ => {} };<改行>const E8: () = match v { None::<u8> 1 => {} _ => {} };<改行>const E9: () = { let _ = |x 1| x; };)は、項目でない字句を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nfn g() {}\n/// d\n}\nfn h() {\nmod m {\nfn k() {}\n/// e\n}\n}\nfn k() {\nlet _s = S1 { a: 1,\n/// i\n};\nlet _t = (1,\n/// j\n);\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:13: 読めない形(項目でない字句 )"$'\n'"$r1:16: 読めない形(項目でない字句 )" \
  'R801 fn の本体の終わりの直前と、fn の本体の中の inline の mod の本体の終わりの直前と、fn の本体の中の struct の式とタプルの式の閉じ括弧の直前の外側の doc コメント(fn f() {<改行>fn g() {}<改行>/// d<改行>}<改行>fn h() {<改行>mod m {<改行>fn k() {}<改行>/// e<改行>}<改行>}<改行>fn k() {<改行>let _s = S1 { a: 1,<改行>/// i<改行>};<改行>let _t = (1,<改行>/// j<改行>);<改行>}<改行>)(rustc 1.97.0 は拒む)は、それぞれの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmod m {\n;\n}\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 ;)" \
  'R802 fn の本体の中の inline の mod の本体の ;(fn f() {<改行>mod m {<改行>;<改行>}<改行>}<改行>)(rustc 1.97.0 は拒む)は、その行に 読めない形(項目でない字句 ;)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() {\nfn ;\nstruct ;\nconst ;\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 struct)"$'\n'"$r1:4: 読めない形(項目でない字句 const)" \
  'R803 fn の本体の中の、名前の位置に識別子の無い項目(pub fn f() {<改行>fn ;<改行>struct ;<改行>const ;<改行>}<改行>)(rustc 1.97.0 は拒む)は、キーワードの行に 読めない形(項目でない字句 fn)・(項目でない字句 struct)・(項目でない字句 const)を出し、後ろの ; は fn の本体の空の文と読んで出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn h() {\nstruct S\n/// d\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R804 fn の本体の中の、見出しの終わりの字句が無いままブロックが閉じる struct の名前とブロックの閉じ括弧のあいだの外側の doc コメント(fn h() {<改行>struct S<改行>/// d<改行>}<改行>)(rustc 1.97.0 は拒む)は、ブロックの閉じ括弧の直前のものとして、その行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\ntrait T {\n;\n}\nimpl S {\n;\n}\nextern "C" {\n;\n}\nmod m {\npub ;\nstruct U;;\nfn g() {};\n}\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目の並びの外の impl)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:12: 読めない形(項目でない字句 ;)"$'\n'"$r1:13: 読めない形(項目でない字句 ;)"$'\n'"$r1:14: 読めない形(項目でない字句 ;)" \
  'R805 fn の本体の中の trait・impl・extern のブロック・inline の mod の本体の、項目の位置の ;(;・pub ;・struct U;;・fn g() {};)(fn f() {<改行>trait T {<改行>;<改行>}<改行>impl S {<改行>;<改行>}<改行>extern "C" {<改行>;<改行>}<改行>mod m {<改行>pub ;<改行>struct U;;<改行>fn g() {};<改行>}<改行>}<改行>)(rustc 1.97.0 は拒む)は、; ごとに 読めない形(項目でない字句 ;)を出す(impl の行には 項目の並びの外の impl も出す)' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = 1;\n#[allow(unused)]\n}\nconst X: (u8,) = (1,\n#[allow(unused)]\n);\nfn g() {\nconst K: u8 = 0\n#[allow(unused)]\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:10: 読めない形(項目でない字句 )" \
  'R806 ブロックの終わりの直前・式の括弧の閉じ括弧の直前・ブロックの中の const の = の後ろでブロックが閉じる位置の外側の属性(fn f() {<改行>let _a = 1;<改行>#[allow(unused)]<改行>}<改行>const X: (u8,) = (1,<改行>#[allow(unused)]<改行>);<改行>fn g() {<改行>const K: u8 = 0<改行>#[allow(unused)]<改行>}<改行>)(rustc 1.97.0 は拒む)は、属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = 1;\n/// d\n#[allow(unused)]\n/// e\n}\n' | place_case || exit 1
run_case deny "$r1:5: 読めない形(項目でない字句 )" \
  'R807 ブロックの終わりの直前に外側の doc コメントと外側の属性を続けた並び(fn f() {<改行>let _a = 1;<改行>/// d<改行>#[allow(unused)]<改行>/// e<改行>}<改行>)(rustc 1.97.0 は拒む)は、並びの最後のものの行に 1 件だけ 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmod m {\nfn ;\nstruct _;\nextern crate ;\n}\nfn ;\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 struct)"$'\n'"$r1:4: 読めない形(項目でない字句 _)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 extern)"$'\n'"$r1:5: 読めない形(項目でない字句 crate)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 fn)" \
  'R808 fn の本体の中の inline の mod の本体の、名前の位置に名前の無い fn・struct・extern crate と、fn の本体の名前の無い fn(fn f() {<改行>mod m {<改行>fn ;<改行>struct _;<改行>extern crate ;<改行>}<改行>fn ;<改行>}<改行>)(rustc 1.97.0 は拒む)は、キーワード(extern crate は extern)の行に 読めない形(項目でない字句 …)を出し、キーワードの次の字句から文として読み直す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(x: u8) {\nmatch x {\n_ => {}\n/// a\n}\ng(1,\n/// b\n);\nlet _v = [1,\n#[allow(unused)]\n];\nlet S1 { a,\n/// c\n} = s;\nif true {\nlet _z = 1;\n/// e\n}\nlet _c = || {\n1;\n/// f\n};\n}\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:10: 読めない形(項目でない字句 )"$'\n'"$r1:13: 読めない形(項目でない字句 )"$'\n'"$r1:17: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )" \
  'R809 match の本体・呼び出しの引数・配列の式・struct のパターン・if のブロック・クロージャの本体の閉じ括弧の直前の外側の doc コメントと外側の属性(fn f(x: u8) {<改行>match x {<改行>_ => {}<改行>/// a<改行>}<改行>g(1,<改行>/// b<改行>);<改行>let _v = [1,<改行>#[allow(unused)]<改行>];<改行>let S1 { a,<改行>/// c<改行>} = s;<改行>if true {<改行>let _z = 1;<改行>/// e<改行>}<改行>let _c = || {<改行>1;<改行>/// f<改行>};<改行>}<改行>)(rustc 1.97.0 は拒む)は、それぞれの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n#[allow(unused)] ;\npub ;\npub let x = 1;\nextern "C";\nunsafe ;\npub(crate) ;\n{\nunsafe\n}\npub\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 let)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)"$'\n'"$r1:7: 読めない形(項目でない字句 ;)"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )" \
  'R810 fn の本体とその中のブロックの、属性・可視性・修飾子・ABI の後ろに項目が続かない文(fn f() {<改行>#[allow(unused)] ;<改行>pub ;<改行>pub let x = 1;<改行>extern "C";<改行>unsafe ;<改行>pub(crate) ;<改行>{<改行>unsafe<改行>}<改行>pub<改行>}<改行>)(rustc 1.97.0 は拒む)は、後ろの字句(; と let)の行に 読めない形(項目でない字句 …)を、閉じ括弧が続く修飾子と可視性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmod m {\nmacro_rules! n { () => {} }\nn! {}\nlet x = 1;\n{ 1 }\nunsafe\n}\n}\n' | place_case || exit 1
run_case deny "$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 1)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 let)"$'\n'"$r1:5: 読めない形(項目でない字句 x)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 )" \
  'R811 fn の本体の中の inline の mod の本体の、項目でない文(let)・ブロック・閉じ括弧が続く修飾子(fn f() {<改行>mod m {<改行>macro_rules! n { () => {} }<改行>n! {}<改行>let x = 1;<改行>{ 1 }<改行>unsafe<改行>}<改行>}<改行>)(rustc 1.97.0 は拒む)は、項目の並びと同じに字句ごとに 読めない形(項目でない字句 …)を出し(ブロックは { の 1 件、修飾子は 項目でない字句 の <字句> を空にして)、項目の位置のマクロ(macro_rules! と n! {})は出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\npub(crate)\n#[allow(unused)]\n}\nfn g() {\npub\n/// d\n}\nfn h() {\nunsafe\n#[allow(unused,\n)]\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )" \
  'R812 fn の本体の、可視性・修飾子の後ろに外側の属性・外側の doc コメントを置いて閉じ括弧が続く文(fn f() {<改行>pub(crate)<改行>#[allow(unused)]<改行>}<改行>fn g() {<改行>pub<改行>/// d<改行>}<改行>fn h() {<改行>unsafe<改行>#[allow(unused,<改行>)]<改行>})(rustc 1.97.0 は拒む)は、閉じ括弧の直前の属性・doc コメントの行に 1 件だけ 読めない形(項目でない字句 )を出し、可視性・修飾子の行と属性の終わりの行には出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nunsafe default;\nasync safe;\nextern "C" default;\n{\npub default\n}\n{\nunsafe safe\n}\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )" \
  'R813 fn の本体の、ほかの修飾子・可視性・ABI の後ろの default・safe に ; か閉じ括弧が続く文(fn f() {<改行>unsafe default;<改行>async safe;<改行>extern "C" default;<改行>{<改行>pub default<改行>}<改行>{<改行>unsafe safe<改行>}<改行>})(rustc 1.97.0 は拒む)は、default・safe を束縛の名前と読まず、; の行と、閉じ括弧の直前の字句の行に 読めない形(項目でない字句 …)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nenum ;\ntrait ;\nimpl ;\nmod ;\nstatic ;\ntype ;\nuse ;\nextern crate ;\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 enum)"$'\n'"$r1:3: 読めない形(項目でない字句 trait)"$'\n'"$r1:4: 読めない形(項目でない字句 impl)"$'\n'"$r1:4: 読めない形(項目の並びの外の impl)"$'\n'"$r1:5: 読めない形(項目でない字句 mod)"$'\n'"$r1:6: 読めない形(項目でない字句 static)"$'\n'"$r1:7: 読めない形(項目でない字句 type)"$'\n'"$r1:8: 読めない形(項目でない字句 use)"$'\n'"$r1:9: 読めない形(項目でない字句 extern)" \
  'R814 fn の本体の中の、名前の位置に名前の無い enum・trait・impl・mod・static・type・use・extern crate(fn f() {<改行>enum ;<改行>trait ;<改行>impl ;<改行>mod ;<改行>static ;<改行>type ;<改行>use ;<改行>extern crate ;<改行>})(rustc 1.97.0 は拒む)は、キーワード(extern crate は extern)の行に 読めない形(項目でない字句 …)を出す(impl の行には 項目の並びの外の impl も出す)' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _v = [1,\n/// d\n];\nlet [_a,\n/// e\n] = [1];\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )" \
  'R815 fn の本体の中の、配列の式と配列のパターンの ] の直前の外側の doc コメント(fn f() {<改行>let _v = [1,<改行>/// d<改行>];<改行>let [_a,<改行>/// e<改行>] = [1];<改行>})(rustc 1.97.0 は拒む)は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nunsafe #[allow(unused)] ;\nconst #[allow(unused)] unsafe ;\nasync ;\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)" \
  'R816 fn の本体の、修飾子と属性を交互に置いた後ろと async の後ろに ; が続く文(fn f() {<改行>unsafe #[allow(unused)] ;<改行>const #[allow(unused)] unsafe ;<改行>async ;<改行>})(rustc 1.97.0 は拒む)は、; の行に 読めない形(項目でない字句 ;)を出し、unsafe の直後の属性の行にも 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'struct S2 { fn ; }' || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 S2)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 {)" \
  'R817 struct の本体の中の、名前の位置に名前の無い fn(struct S2 { fn ; }。rustc 1.97.0 は拒む)は、struct の見出しの字句に加えて fn にも 読めない形(項目でない字句 fn)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmod m {\n"s"! {}\n1::n! {}\nunsafe n! {}\n}\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 !)"$'\n'"$r1:3: 読めない形(項目でない字句 STR)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 1)"$'\n'"$r1:5: 読めない形(項目でない字句 !)"$'\n'"$r1:5: 読めない形(項目でない字句 n)"$'\n'"$r1:5: 読めない形(項目でない字句 {)" \
  'R818 fn の本体の中の inline の mod の本体の、識別子でない字句と修飾子で始まる ! の呼び出し(fn f() {<改行>mod m {<改行>"s"! {}<改行>1::n! {}<改行>unsafe n! {}<改行>}<改行>})(rustc 1.97.0 は拒む)は、項目の位置のマクロと読まず、字句ごとに 読めない形(項目でない字句 …)を出す(1::n! は 1 だけ)' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmod m {\nsafe\n}\ntrait T {\n#[allow(unused)] default\n}\nextern "C" {\nsafe\n}\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )" \
  'R819 fn の本体の中の inline の mod・trait・extern のブロックの本体の、閉じ括弧の直前に safe・default を 1 語だけ置いた形(fn f() {<改行>mod m {<改行>safe<改行>}<改行>trait T {<改行>#[allow(unused)] default<改行>}<改行>extern "C" {<改行>safe<改行>}<改行>})(rustc 1.97.0 は拒む)は、項目の本体では束縛の名前と読まず、safe・default の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\ndefault unsafe ;\n{\nsafe unsafe\n}\n#[allow(unused)] default extern "C" ;\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 ;)" \
  'R820 fn の本体の、default・safe の後ろにほかの修飾子・ABI を続けて ; か閉じ括弧が続く文(fn f() {<改行>default unsafe ;<改行>{<改行>safe unsafe<改行>}<改行>#[allow(unused)] default extern "C" ;<改行>})(rustc 1.97.0 は拒む)は、default・safe を束縛の名前と読まず、; の行と閉じ括弧の直前の字句の行に 読めない形(項目でない字句 …)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmod m {\npub(crate) m!{}\npub n!{}\n#[allow(unused)] pub a::n!{}\n}\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 !)"$'\n'"$r1:3: 読めない形(項目でない字句 m)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 !)"$'\n'"$r1:4: 読めない形(項目でない字句 n)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 a)" \
  'R821 fn の本体の中の inline の mod の本体の、可視性の後ろのマクロの呼び出し(fn f() {<改行>mod m {<改行>pub(crate) m!{}<改行>pub n!{}<改行>#[allow(unused)] pub a::n!{}<改行>}<改行>})(rustc 1.97.0 は拒む)は、項目の位置のマクロと読まず、可視性の後ろから字句ごとに 読めない形(項目でない字句 …)を出す(a::n! は a だけ)' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn a() {}\nfn b() {}\nimpl Send for &&\npub fn h1() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 &&)"$'\n'"$r1:3: 読めない形(項目でない字句 Send)"$'\n'"$r1:3: 読めない形(項目でない字句 for)"$'\n'"$r1:3: 読めない形(項目でない字句 impl)"$'\n'"$r1:4: std::fs::File" \
  'R822 項目の並びの、型の無い impl の後ろに fn が続く形(fn a() {}<改行>fn b() {}<改行>impl Send for &&<改行>pub fn h1() -> std::fs::File { loop {} })(rustc 1.97.0 は拒む)は、impl の行に項目でない字句を出し、項目の並びの impl の見出しの終わりを後ろの fn の本体と取り違えず、fn の本体の loop・{ を項目でない字句として出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n#![cfg(all())]\n#[cfg(all())] ;\n}\nfn g() {\n#[cfg(all())] ;\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:6: 読めない形(項目でない字句 ;)" \
  'R823 fn の本体の、外側の属性の後ろの ;(先頭の内側の属性の後ろに置いたものも)(fn f() {<改行>#![cfg(all())]<改行>#[cfg(all())] ;<改行>}<改行>fn g() {<改行>#[cfg(all())] ;<改行>})(rustc 1.97.0 は拒む)は、; の行に 読めない形(項目でない字句 ;)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n'\''struct: loop {}\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(キーワードの名前のライフタイム 'struct)" \
  'R824 fn の本体の中の、綴りが項目のキーワードと同じラベル(fn f() {<改行>'\''struct: loop {}<改行>})(rustc 1.97.0 は labels cannot use keyword names で拒む)は、ラベルの行に 読めない形(キーワードの名前のライフタイム '\''struct)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<'\''fn>(_x: &'\''fn u8) where '\''if: '\''fn {\nlet _y = '\''gen: { break '\''gen 1 };\n'\''self: loop { continue '\''self; }\n}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(キーワードの名前のライフタイム 'fn)"$'\n'"$r1:1: 読めない形(キーワードの名前のライフタイム 'fn)"$'\n'"$r1:1: 読めない形(キーワードの名前のライフタイム 'fn)"$'\n'"$r1:1: 読めない形(キーワードの名前のライフタイム 'if)"$'\n'"$r1:2: 読めない形(キーワードの名前のライフタイム 'gen)"$'\n'"$r1:2: 読めない形(キーワードの名前のライフタイム 'gen)"$'\n'"$r1:3: 読めない形(キーワードの名前のライフタイム 'self)"$'\n'"$r1:3: 読めない形(キーワードの名前のライフタイム 'self)" \
  'R825 型引数・参照の型・where 句のライフタイムと、式の中のラベル・break と continue のラベルの、綴りがキーワード(パスの最初の段に書ける self を含む)と同じもの(fn f<'\''fn>(_x: &'\''fn u8) where '\''if: '\''fn {<改行>let _y = '\''gen: { break '\''gen 1 };<改行>'\''self: loop { continue '\''self; }<改行>})(rustc 1.97.0 は lifetimes / labels cannot use keyword names で拒む)は、字句ごとに 読めない形(キーワードの名前のライフタイム …)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\npub '\''fn: loop {}\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 fn)" \
  'R826 fn の本体の中の、可視性の後ろの綴りがキーワードのラベル(fn f() {<改行>pub '\''fn: loop {}<改行>})(rustc 1.97.0 は拒む)は、ブロックの中の文の始まりの決まりで 読めない形(項目でない字句 fn)を出し、同じ字句に 読めない形(キーワードの名前のライフタイム '\''fn)を重ねて出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn a() {} '\''fn\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'fn b(_x: &'\''fn u8) {}\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r2:1: 読めない形(キーワードの名前のライフタイム 'fn)" \
  'R827 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 で項目でない字句として出した字句の位置(項目の並びの '\''fn。fn a() {} '\''fn)を次のファイルへ持ち越さず、r2 の同じ位置の引数の型のライフタイム(fn b(_x: &'\''fn u8) {})に 読めない形(キーワードの名前のライフタイム '\''fn)を出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'fn f() {\n#[allow(unused)\n/// d\n]\nlet _x = 1;\n#[allow(unused) #[allow(unused)] ]\nlet _y = 2;\n#[allow(unused)\n/// d\n#[allow(unused)] ]\nlet _z = 3;\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:10: 読めない形(項目でない字句 )" \
  'R828 fn の本体の中の、属性の閉じ括弧の直前の外側の doc コメントと外側の属性と、doc コメントの後ろに属性が続く並び(fn f() {<改行>#[allow(unused)<改行>/// d<改行>]<改行>let _x = 1;<改行>#[allow(unused) #[allow(unused)] ]<改行>let _y = 2;<改行>#[allow(unused)<改行>/// d<改行>#[allow(unused)] ]<改行>let _z = 3;<改行>})(rustc 1.97.0 は expected `]` で拒む)は、doc コメントの行と、中の属性の行と、並びの最後の中の属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[allow(unused)\n/// a\n/// b\n]\nfn g() {}\n#[allow(unused) //! c\n]\nfn h() {}\nfn i() {\n#![allow(unused)\n#![allow(unused)]\n]\n}\n#[doc = "x"\n#[allow(unused)] ]\nfn j() {}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )" \
  'R829 項目の並びと fn の本体の先頭の内側の属性の、属性の閉じ括弧の直前に並べた外側の doc コメント・内側の doc コメント・内側の属性と、= の後ろの値の後ろの外側の属性(#[allow(unused)<改行>/// a<改行>/// b<改行>]<改行>fn g() {}<改行>#[allow(unused) //! c<改行>]<改行>fn h() {}<改行>fn i() {<改行>#![allow(unused)<改行>#![allow(unused)]<改行>]<改行>}<改行>#[doc = "x"<改行>#[allow(unused)] ]<改行>fn j() {})(rustc 1.97.0 は拒む)は、並びの最後のもの(/// b)の行と、//! c・中の内側の属性・中の外側の属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[/// a\nallow(unused)]\nfn g() {}\n#[allow /// b\n(unused)]\nfn h() {}\n# /// c\n[allow(unused)]\nfn i() {}\nfn j() {\n# /// e\n![allow(unused)]\n}\n#[doc /// f\n= "x"]\nfn k() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:7: 読めない形(項目でない字句 )"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:14: 読めない形(項目でない字句 )" \
  'R830 属性の、= より前の括弧の外の位置(開き括弧の直後・パスと引数の括弧のあいだ・# と [ のあいだ・内側の属性の # と ! のあいだ・= の直前)の外側の doc コメント(#[/// a<改行>allow(unused)]・#[allow /// b<改行>(unused)]・# /// c<改行>[allow(unused)]・fn の本体の先頭の # /// e<改行>![allow(unused)]・#[doc /// f<改行>= "x"])(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[unsafe(/// a\nno_mangle)]\nextern "C" fn g() {}\n#[unsafe(no_mangle\n/// b\n)]\nextern "C" fn h() {}\n#[unsafe(no_mangle)\n/// c\n]\nextern "C" fn i() {}\n#[unsafe /// e\n(no_mangle)]\nextern "C" fn j() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )" \
  'R831 属性の unsafe(…) の括弧の中の頭と閉じ括弧の直前と、その後ろの属性の閉じ括弧の直前と、unsafe と ( のあいだの外側の doc コメント(#[unsafe(/// a<改行>no_mangle)]・#[unsafe(no_mangle<改行>/// b<改行>)]・#[unsafe(no_mangle)<改行>/// c<改行>]・#[unsafe /// e<改行>(no_mangle)])(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[cfg(any())]\nmod m {\n#[allow(unused)\n/// d\n]\nfn f() {}\n}\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )" \
  'R832 #[cfg(any())] で外した mod の中の、属性の閉じ括弧の直前の外側の doc コメント(#[cfg(any())]<改行>mod m {<改行>#[allow(unused)<改行>/// d<改行>]<改行>fn f() {}<改行>})(rustc 1.97.0 は外した中でも拒む)は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {}\n#[allow(unused)\n/// d\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(閉じない括弧)"$'\n'"$r1:3: 読めない形(項目でない字句 )" \
  'R833 閉じない属性の後ろの外側の doc コメントで終わるファイル(fn f() {}<改行>#[allow(unused)<改行>/// d)は、閉じない括弧の行と、項目の並びの終わりの決まりで doc コメントの行に 1 行だけ 読めない形(項目でない字句 )を出し、属性の中の決まりで重ねて出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[doc = //! d\n"x"]\nfn f() {}\n#[doc = #![allow(unused)] "y"]\nfn g() {}\n#[unsafe(export_name = //! e\n"z")]\nextern "C" fn h() {}\n#[doc = //! a\n/// b\n"x"]\nfn k() {}\n#[doc = /// a\n//! b\n"y"]\nfn l() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:10: 読めない形(項目でない字句 )"$'\n'"$r1:14: 読めない形(項目でない字句 )" \
  'R834 属性の = の後ろの、値の前の内側の doc コメント・内側の属性と、内側と外側の doc コメントを混ぜた並び(#[doc = //! d<改行>"x"]・#[doc = #![allow(unused)] "y"]・#[unsafe(export_name = //! e<改行>"z")]・#[doc = //! a<改行>/// b<改行>"x"]・#[doc = /// a<改行>//! b<改行>"y"])(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、内側のものを含む並びとして、並びの最後のものの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n'\''static: loop {}\n'\''a: loop { break '\''static; }\n'\''_: while false { continue '\''_; }\n'\''static: for _i in 0..1 {}\n}\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(キーワードの名前のライフタイム 'static)"$'\n'"$r1:3: 読めない形(キーワードの名前のライフタイム 'static)"$'\n'"$r1:4: 読めない形(キーワードの名前のライフタイム '_)"$'\n'"$r1:4: 読めない形(キーワードの名前のライフタイム '_)"$'\n'"$r1:5: 読めない形(キーワードの名前のライフタイム 'static)" \
  'R835 綴りが static と _ の、loop・while・for の前のラベルと break・continue の後ろのラベル(fn f() {<改行>'\''static: loop {}<改行>'\''a: loop { break '\''static; }<改行>'\''_: while false { continue '\''_; }<改行>'\''static: for _i in 0..1 {}<改行>})(rustc 1.97.0 は外した中でも labels cannot use keyword names で拒む)は、字句ごとに 読めない形(キーワードの名前のライフタイム …)を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n# #[allow(unused)] [1];\nlet _x = 1 # 2;\n#!x;\n}\n# x\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 #)"$'\n'"$r1:3: 読めない形(項目でない字句 #)"$'\n'"$r1:4: 読めない形(項目でない字句 #)"$'\n'"$r1:6: 読めない形(項目でない字句 #)"$'\n'"$r1:6: 読めない形(項目でない字句 x)" \
  'R836 属性を始めない #(後ろが [ でも ! [ でもないもの)の、fn の本体の文の始まり・式の中のもの(fn f() {<改行># #[allow(unused)] [1];<改行>let _x = 1 # 2;<改行>#!x;<改行>})(rustc 1.97.0 は外した中でも拒む)は、その行に 読めない形(項目でない字句 #)を出し、項目の並びの # x(項目でない字句の決まりで # と x の 2 行)には重ねて出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\npub #\n}\nfn g() { mod m { # x } }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 #)"$'\n'"$r1:4: 読めない形(項目でない字句 #)"$'\n'"$r1:4: 読めない形(項目でない字句 x)" \
  'R837 ブロックの中の文の始まりの決まりと、ブロックの中の inline の mod の項目の並びの決まりで 読めない形(項目でない字句 #)を出した #(fn f() {<改行>pub #<改行>}<改行>fn g() { mod m { # x } }。rustc 1.97.0 は拒む)には、属性を始めない # の決まりで重ねて出さず、# ごとに 1 行だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn j<'\''fn>() {}\npub fn k(_x: &'\''fn String) {}\npub fn l(_x: &'\''dyn String) {}\npub fn m(_x: &'\''impl String) {}\npub fn n<'\''const>() {}\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(キーワードの名前のライフタイム 'fn)"$'\n'"$r1:2: 読めない形(キーワードの名前のライフタイム 'fn)"$'\n'"$r1:3: 読めない形(キーワードの名前のライフタイム 'dyn)"$'\n'"$r1:4: 読めない形(キーワードの名前のライフタイム 'impl)"$'\n'"$r1:5: 読めない形(キーワードの名前のライフタイム 'const)" \
  'R838 照らす項目の型引数と引数の型の、綴りが fn・dyn・impl のライフタイム(pub fn j<'\''fn>() {}・pub fn k(_x: &'\''fn String) {}・pub fn l(_x: &'\''dyn String) {}・pub fn m(_x: &'\''impl String) {}・pub fn n<'\''const>() {}。rustc 1.97.0 は拒む)は、読めない形(キーワードの名前のライフタイム …)だけを出し、fn ポインタの fn・dyn の型・impl の型・名前の無い const 引数と読んで重ねて出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = 1\n/// d\n- 2;\nlet _b = x\n#[allow(unused)]\n* 2;\nlet _c = g(1)\n/// d\n(2);\nlet _d = v[0]\n#[cfg(all())]\n- 1;\nlet _e = h()?\n/// d\n- 1;\nlet _f = "a"\n/// d\n* 2;\nlet _g = self\n#[allow(unused)]\n- 1;\nconst K: u8 = 1\n#[allow(unused)]\n- 2;\nlet _i = true\n/// d\n- 1;\nlet _j = false\n#[allow(unused)]\n- 1;\nlet _k = x.await\n/// d\n- 1;\nlet _l = Self\n#[allow(unused)]\n- 1;\nlet _m = super\n/// d\n- 1;\nlet _n = crate\n#[allow(unused)]\n- 1;\nlet _o = '\''a'\''\n/// d\n- 1;\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:27: 読めない形(項目でない字句 )"$'\n'"$r1:30: 読めない形(項目でない字句 )"$'\n'"$r1:33: 読めない形(項目でない字句 )"$'\n'"$r1:36: 読めない形(項目でない字句 )"$'\n'"$r1:39: 読めない形(項目でない字句 )"$'\n'"$r1:42: 読めない形(項目でない字句 )"$'\n'"$r1:45: 読めない形(項目でない字句 )" \
  'R839 fn の本体の中の、被演算子の終わり(数・識別子・呼び出しの )・添字の ]・?・文字列・文字・self・Self・super・crate・true・false・await)の直後の外側の doc コメント・外側の属性(let _a = 1<改行>/// d<改行>- 2;・let _b = x<改行>#[allow(unused)]<改行>* 2;・let _c = g(1)<改行>/// d<改行>(2);・let _d = v[0]<改行>#[cfg(all())]<改行>- 1;・let _e = h()?<改行>/// d<改行>- 1;・let _f = "a"<改行>/// d<改行>* 2;・let _g = self<改行>#[allow(unused)]<改行>- 1;・const K: u8 = 1<改行>#[allow(unused)]<改行>- 2;・let _i = true<改行>/// d<改行>- 1;・false・x.await・Self・super・crate・'\''a'\'' の後ろの同じ形)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = x.\n/// d\nmax(1);\nlet _b = u8::\n#[allow(unused)]\nMAX;\nlet _c = || ->\n/// d\nu8 { 1 };\nlet _d = 1 as\n#[allow(unused)]\nu8;\nlet _e = m!\n/// d\n(1);\nlet mut\n#[allow(unused)]\n_f = 1;\nlet _g = x.\n#[allow(unused)]\nmax(1);\nlet _h: *mut\n#[allow(unused)]\nu8 = std::ptr::null_mut();\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )" \
  'R840 fn の本体の中の、メンバーの .・パスの ::・->・as・マクロの呼び出しの !・束縛の mut・型の *mut の mut の直後の外側の doc コメント・外側の属性(let _a = x.<改行>/// d<改行>max(1);・let _b = u8::<改行>#[allow(unused)]<改行>MAX;・let _c = || -><改行>/// d<改行>u8 { 1 };・let _d = 1 as<改行>#[allow(unused)]<改行>u8;・let _e = m!<改行>/// d<改行>(1);・let mut<改行>#[allow(unused)]<改行>_f = 1;・let _g = x.<改行>#[allow(unused)]<改行>max(1);・let _h: *mut<改行>#[allow(unused)]<改行>u8 = std::ptr::null_mut();)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet\n/// d\n_a = 1;\nlet Some(_b) = h() else\n#[allow(unused)]\n{ return };\nloop\n/// d\n{ break; }\nlet _c = unsafe\n#[allow(unused)]\n{ 1 };\nlet _d = async\n/// d\n{};\nlet _e = move\n#[allow(unused)]\n|| 1;\nfor\n/// d\n_g in 0..1 {}\nlet ref\n#[allow(unused)]\n_h = 1;\n'\''l: loop { continue\n/// d\n'\''l; }\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:27: 読めない形(項目でない字句 )" \
  'R841 fn の本体の中の、式を始めないキーワード(let・else・loop・unsafe・async・move・for・ref・continue)の直後の外側の doc コメント・外側の属性(let<改行>/// d<改行>_a = 1;・let Some(_b) = h() else<改行>#[allow(unused)]<改行>{ return };・loop<改行>/// d<改行>{ break; }・let _c = unsafe<改行>#[allow(unused)]<改行>{ 1 };・let _d = async<改行>/// d<改行>{};・let _e = move<改行>#[allow(unused)]<改行>|| 1;・for<改行>/// d<改行>_g in 0..1 {}・let ref<改行>#[allow(unused)]<改行>_h = 1;・'\''l: loop { continue<改行>/// d<改行>'\''l; })(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = loop { break\n/// d\n1; };\nlet _b = '\''l: loop { break '\''l\n/// d\n2; };\nlet _c = 0..\n/// d\n3;\nlet _d = 0..=\n/// d\n4;\nlet _e = &v[..\n/// d\n2];\nreturn\n/// d\n5;\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )" \
  'R842 fn の本体の中の、値を省ける位置(break・ラベルの後ろ・直前が , { でない ..・..=・return の直後)の外側の doc コメント(let _a = loop { break<改行>/// d<改行>1; };・let _b = '\''l: loop { break '\''l<改行>/// d<改行>2; };・let _c = 0..<改行>/// d<改行>3;・let _d = 0..=<改行>/// d<改行>4;・let _e = &v[..<改行>/// d<改行>2];・return<改行>/// d<改行>5;)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む。同じ位置の外側の属性は受ける)は、doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = { 1 }\n/// d\n.max(2);\nlet _b = { 1 }\n#[allow(unused)]\n+ 2;\nif true {}\n/// d\nelse {}\nlet _c = { 1 }\n#[allow(unused)]\nas u8;\nlet _d = { 1 }\n/// d\n;\nx +\n/// d\n= 2;\nlet _e = ||\n#[allow(unused)]\n-> u8 { 1 };\nlet _f = [{ 1 }\n/// d\n, 2];\nlet _h = { 1 }\n/// d\n#[allow(unused)]\n;\nlet _g = { 1 }\n#[allow(unused)]\n;\nlet _i = { h() }\n/// d\n?;\nlet _j = { 1 }\n#[allow(unused)]\n: u8;\nlet _k = { 1 }\n#[allow(unused)]\n/ 2;\nlet _l = { 1 }\n/// d\n%% 2;\nlet _m = { 1 }\n#[allow(unused)]\n^ 2;\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:28: 読めない形(項目でない字句 )"$'\n'"$r1:29: 読めない形(項目でない字句 ;)"$'\n'"$r1:32: 読めない形(項目でない字句 ;)"$'\n'"$r1:34: 読めない形(項目でない字句 )"$'\n'"$r1:37: 読めない形(項目でない字句 )"$'\n'"$r1:40: 読めない形(項目でない字句 )"$'\n'"$r1:43: 読めない形(項目でない字句 )"$'\n'"$r1:46: 読めない形(項目でない字句 )" \
  'R843 fn の本体の中の、式を始めない字句(.・+・else・as・;・=・->・,・?・:・/・%・^)の直前の外側の doc コメント・外側の属性(let _a = { 1 }<改行>/// d<改行>.max(2);・let _b = { 1 }<改行>#[allow(unused)]<改行>+ 2;・if true {}<改行>/// d<改行>else {}・let _c = { 1 }<改行>#[allow(unused)]<改行>as u8;・let _d = { 1 }<改行>/// d<改行>;・x +<改行>/// d<改行>= 2;・let _e = ||<改行>#[allow(unused)]<改行>-> u8 { 1 };・let _f = [{ 1 }<改行>/// d<改行>, 2];・let _i = { h() }<改行>/// d<改行>?;・let _j = { 1 }<改行>#[allow(unused)]<改行>: u8;・{ 1 } の後ろの / 2・% 2・^ 2 の前の同じ形)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出し、文の始まりの外側の属性の後ろの ;(let _g = { 1 }<改行>#[allow(unused)]<改行>;)には、文の始まりの決まりの ; の 1 行だけを出し、doc コメントと属性を並べた後ろの ;(let _h = { 1 }<改行>/// d<改行>#[allow(unused)]<改行>;)には、並びの最後の属性の行と ; の行の 2 行を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nif true {\n#![allow(unused)]\n}\nif x > 1 {\n//! d\n}\nif a {} else if y {\n#![allow(unused)]\n}\nif a {} else {\n//! e\n}\nlet Some(_a) = h() else {\n#![allow(unused)]\nreturn };\nif g(1) {\n//! f\n}\nif let Some(_b) = o {\n#![allow(unused)]\n}\nif x == 1 {\n//! g\n}\nif v[0] {\n#![allow(unused)]\n}\n}\nconst X: u8 = if true {\n#![allow(unused)]\n1 } else { 2 };\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:27: 読めない形(項目でない字句 )"$'\n'"$r1:31: 読めない形(項目でない字句 )" \
  'R844 fn の本体の中の、if・else if・else・let の else のブロックと、const の見出しの値の if の本体の先頭の内側の属性・内側の doc コメント(if true {<改行>#![allow(unused)]<改行>}・if x > 1 {<改行>//! d<改行>}・if a {} else if y {<改行>#![allow(unused)]<改行>}・if a {} else {<改行>//! e<改行>}・let Some(_a) = h() else {<改行>#![allow(unused)]<改行>return };・if let Some(_b) = o {<改行>#![allow(unused)]<改行>}・if x == 1 {<改行>//! g<改行>}・if v[0] {<改行>#![allow(unused)]<改行>}・const X: u8 = if true {<改行>#![allow(unused)]<改行>1 } else { 2 };)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、その行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _w: Vec<u8,\n/// g\n> = Vec::new();\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R845 fn の本体の中の、let の型の <…> の閉じの直前の外側の doc コメント(fn f() {<改行>let _w: Vec<u8,<改行>/// g<改行>> = Vec::new();<改行>})(rustc 1.97.0 は拒む)は、> の直前の決まりで doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'type T = std::fs::File\n#[allow(unused)]\n;\n' | place_case || exit 1
run_case deny "$r1:1: std::fs::File"$'\n'"$r1:2: allow"$'\n'"$r1:2: unused"$'\n'"$r1:2: 読めない形(項目でない字句 )" \
  'R846 項目の並びの段の、型の別名の見出しの値の後ろで ; の直前の外側の属性(type T = std::fs::File<改行>#[allow(unused)]<改行>;)(rustc 1.97.0 は拒む)は、見出しの中の綴りとして読む std::fs::File・allow・unused の行に加えて、前後の字句の決まりで属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nif [true][0] {\n#![allow(unused)]\n}\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )" \
  'R847 fn の本体の中の、添字を閉じる ] の後ろの if の本体の先頭の内側の属性(if [true][0] {<改行>#![allow(unused)]<改行>})(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、条件の中の [ を属性と読まず、その行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nreturn\n/** d */\n#[allow(unused)]\n1;\nloop { break\n/** d */\n#[allow(unused)]\n1; }\nlet _ = 0..\n/** d */\n#[allow(unused)]\n2;\n}\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )" \
  'R848 fn の本体の中の、値を省ける位置(return・break・..)の直後の外側の doc コメントに属性が続く並び(return<改行>/** d */<改行>#[allow(unused)]<改行>1;・loop { break<改行>/** d */<改行>#[allow(unused)]<改行>1; }・let _ = 0..<改行>/** d */<改行>#[allow(unused)]<改行>2;)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、並びの先頭の doc コメントに doc コメントだけの前の字句の一覧を当て、並びの最後の属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a:\n/// d\nu8 = 1;\n'\''l:\n#[allow(unused)]\nloop { break '\''l; }\nlet _b = Vec::<\n/// d\nu8>::new();\nlet (\n#[allow(unused)]\n_c, _d) = (1, 2);\nlet (_f,\n#[allow(unused)]\n_g) = (1, 2);\nlet _e = &\n/// d\nmut 1;\nmod m { fn g() { let _h:\n/// d\nu8 = 1; } }\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )" \
  'R849 fn の本体の中(fn の本体の中の inline の mod の中の fn の本体を含む)の、型・パターン・ラベルの位置の外側の doc コメント・外側の属性(let _a:<改行>/// d<改行>u8 = 1;・'\''l:<改行>#[allow(unused)]<改行>loop {…}・Vec::<<改行>/// d<改行>u8>::new()・let (<改行>#[allow(unused)]<改行>_c, _d) = (1, 2);・let (_f,<改行>#[allow(unused)]<改行>_g) = (1, 2);・&<改行>/// d<改行>mut 1・mod m { fn g() { let _h:<改行>/// d<改行>u8 = 1; } })(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、fn の本体を読む関数がその位置を拒む位置と読み、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a =\n#[allow(unused)]\n..1;\nloop { break\n#[allow(unused)]\n; }\nlet _b = const\n/// d\n{ 1 };\nlet _c: *const\n#[allow(unused)]\nu8 = std::ptr::null();\nmatch 1 { 0..=\n#[allow(unused)]\n5 => {} _ => {} }\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )" \
  'R850 fn の本体の中の、.. で始まる範囲の式の前・break の後ろの ; の前・const のブロックの const の後ろ・型の *const の const の後ろ・パターンの範囲の ..= の後ろの外側の doc コメント・外側の属性(let _a =<改行>#[allow(unused)]<改行>..1;・loop { break<改行>#[allow(unused)]<改行>; }・let _b = const<改行>/// d<改行>{ 1 };・let _c: *const<改行>#[allow(unused)]<改行>u8 = …;・match 1 { 0..=<改行>#[allow(unused)]<改行>5 => {} _ => {} })(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、fn の本体を読む関数がその位置を拒む位置と読み、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = S {\n#![allow(unused)]\na: 1 };\nif match 1 { _ => true } {\n//! d\n}\nif let S { a } = s {\n//! d\n}\nlet _s = match v { _ if c => s, _ => S {\n#![allow(unused)]\na: 1 } };\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )" \
  'R851 fn の本体の中の、構造体の式の波括弧と、条件に match を含む if・条件に構造体のパターンを含む if let の本体と、ガードの if の後ろの腕の構造体の式の波括弧の先頭の内側の属性・内側の doc コメント(let _a = S {<改行>#![allow(unused)]<改行>a: 1 };・if match 1 { _ => true } {<改行>//! d<改行>}・if let S { a } = s {<改行>//! d<改行>}・match v { _ if c => s, _ => S {<改行>#![allow(unused)]<改行>a: 1 } })(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、fn の本体を読む関数が構造体の式の波括弧と if の本体を見分け、その行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmatch e { E::A(\n#[allow(unused)]\nn) => n, _ => 0 };\nmatch t { (1, _) |\n/// d\n(_, 1) => 0, _ => 1 };\nlet [_a,\n#[allow(unused)]\n..] = v;\nlet S { a:\n/// d\n_b } = s;\nlet S { a,\n#[allow(unused)]\n.. } = s;\nmatch e { E::B { c }\n#[allow(unused)]\nif c > 1 => c, _ => 0 };\nlet &\n/// d\n_x = &1;\nmatch 1 { x @\n#[allow(unused)]\n1..=5 => x, _ => 0 };\nlet _c = |_y\n/// d\n: u8| 1;\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:27: 読めない形(項目でない字句 )" \
  'R852 fn の本体の中の、パターンの中(タプル・タプル構造体・スライスのパターンの要素の前、| の後ろ、構造体のパターンのフィールドの : の後ろと .. の前、& と @ の後ろ)とパターンの後ろ(ガードの if・閉包の引数の : の前)の外側の doc コメント・外側の属性(match e { E::A(<改行>#[allow(unused)]<改行>n) => n, _ => 0 };・match t { (1, _) |<改行>/// d<改行>(_, 1) => 0, _ => 1 };・let [_a,<改行>#[allow(unused)]<改行>..] = v;・let S { a:<改行>/// d<改行>_b } = s;・let S { a,<改行>#[allow(unused)]<改行>.. } = s;・match e { E::B { c }<改行>#[allow(unused)]<改行>if c > 1 => c, _ => 0 };・let &<改行>/// d<改行>_x = &1;・match 1 { x @<改行>#[allow(unused)]<改行>1..=5 => x, _ => 0 };・let _c = |_y<改行>/// d<改行>: u8| 1;)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _c = |a:\n#[allow(unused)]\nu8| a;\nlet _g: fn\n/// d\n() -> u8 = h;\nlet _v: Vec<\n#[allow(unused)]\nu8> = Vec::new();\nlet _w = Vec::<u8>\n/// d\n::new();\nlet _s = v.iter().sum::<u8>\n#[allow(unused)]\n();\nlet _p: *\n/// d\nconst u8 = q;\nlet _r: &'\''static\n#[allow(unused)]\nstr = "x";\nlet _b: Box<dyn\n/// d\nFn()> = f;\nlet _t: (u8,\n#[allow(unused)]\nu16) = t;\nlet _a: [\n/// d\nu8; 3] = a;\nlet _m = <\n#[allow(unused)]\nu8>::max(1, 2);\nlet _n = <u8 as Into<u16>>\n/// d\n::into(1);\nlet _q: <u8 as Tr>\n#[allow(unused)]\n::X = y;\nlet _x = Vec::\n/// d\n<u8>::new();\nlet _f: unsafe\n#[allow(unused)]\nfn() = g;\nlet _j: extern\n#[allow(unused)]\n"C" fn() = g;\nlet _k: extern "C"\n/// d\nfn() = g;\nlet _l: Box<dyn Tr<A:\n#[allow(unused)]\nCopy>> = b;\nlet _m: Box<dyn Iterator<Item =\n/// d\nu8>> = b;\nlet _n: fn(x:\n#[allow(unused)]\nu8) = h;\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:27: 読めない形(項目でない字句 )"$'\n'"$r1:30: 読めない形(項目でない字句 )"$'\n'"$r1:33: 読めない形(項目でない字句 )"$'\n'"$r1:36: 読めない形(項目でない字句 )"$'\n'"$r1:39: 読めない形(項目でない字句 )"$'\n'"$r1:42: 読めない形(項目でない字句 )"$'\n'"$r1:45: 読めない形(項目でない字句 )"$'\n'"$r1:48: 読めない形(項目でない字句 )"$'\n'"$r1:51: 読めない形(項目でない字句 )"$'\n'"$r1:54: 読めない形(項目でない字句 )"$'\n'"$r1:57: 読めない形(項目でない字句 )"$'\n'"$r1:60: 読めない形(項目でない字句 )" \
  'R853 fn の本体の中の、型の中(閉包の引数の型・fn の型の fn の後ろと unsafe・extern・ABI の後ろ・fn の型の引数の名前の : の後ろ・型の引数の : と = の後ろ・型の引数の <・*const の * の後ろ・&'\''static の後ろ・dyn の後ろ・タプルの型の要素・配列の型の [ の後ろ・限定パスの < の後ろと > の後ろ)と、式のパスの :: の後ろと型の引数の > の後ろの外側の doc コメント・外側の属性(let _c = |a:<改行>#[allow(unused)]<改行>u8| a;・let _g: fn<改行>/// d<改行>() -> u8 = h;・let _v: Vec<<改行>#[allow(unused)]<改行>u8> = Vec::new();・let _w = Vec::<u8><改行>/// d<改行>::new();・let _s = v.iter().sum::<u8><改行>#[allow(unused)]<改行>();・let _p: *<改行>/// d<改行>const u8 = q;・let _r: &'\''static<改行>#[allow(unused)]<改行>str = "x";・let _b: Box<dyn<改行>/// d<改行>Fn()> = f;・let _t: (u8,<改行>#[allow(unused)]<改行>u16) = t;・let _a: [<改行>/// d<改行>u8; 3] = a;・let _m = <<改行>#[allow(unused)]<改行>u8>::max(1, 2);・let _n = <u8 as Into<u16>><改行>/// d<改行>::into(1);・let _q: <u8 as Tr><改行>#[allow(unused)]<改行>::X = y;・let _x = Vec::<改行>/// d<改行><u8>::new();・let _f: unsafe<改行>#[allow(unused)]<改行>fn() = g;・let _j: extern<改行>#[allow(unused)]<改行>"C" fn() = g;・let _k: extern "C"<改行>/// d<改行>fn() = g;・let _l: Box<dyn Tr<A:<改行>#[allow(unused)]<改行>Copy>> = b;・let _m: Box<dyn Iterator<Item =<改行>/// d<改行>u8>> = b;・let _n: fn(x:<改行>#[allow(unused)]<改行>u8) = h;)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'type A =\n#[allow(unused)]\nu8;\nfn f() {\ntype B =\n#[allow(unused)]\nu8;\n}\nimpl Tr for S {\ntype X =\n#[allow(unused)]\nu8;\n}\n' | place_case || exit 1
run_case deny "$r1:2: allow"$'\n'"$r1:2: unused"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: u8"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: S"$'\n'"$r1:11: allow"$'\n'"$r1:11: unused"$'\n'"$r1:11: 読めない形(項目でない字句 )"$'\n'"$r1:12: u8" \
  'R854 型の別名の = の後ろの値の頭の外側の属性(項目の並びの段の type A =<改行>#[allow(unused)]<改行>u8;・fn の本体の中の type B =<改行>#[allow(unused)]<改行>u8;・trait の impl の type X =<改行>#[allow(unused)]<改行>u8;)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、見出しの = の後ろでも型の別名なら属性を受けずに、属性の行に 読めない形(項目でない字句 )を出す(見出しの中の綴りとして読む allow・unused・u8・S の行は今までどおり出す)' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = &&\n#[allow(unused)]\nmut 1;\nlet _b = &\n/// d\nraw const x;\nlet _c = &\n#[allow(unused)]\nraw mut x;\nlet _d: &\n/// d\nmut u8 = y;\nlet _e: &'\''a\n#[allow(unused)]\nmut u8 = y;\nlet &\n#[allow(unused)]\nmut _f = y;\nlet _g: &&\n/// d\nu8 = y;\nlet _h: &mut\n#[allow(unused)]\nu8 = y;\nlet _i: *\n#[allow(unused)]\nmut u8 = p;\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:27: 読めない形(項目でない字句 )" \
  'R855 fn の本体の中の、参照の & / && と mut・raw const・raw mut のあいだ(式・型・パターン)と、型の &'\''a と mut のあいだと、型の && の後ろと、型の &mut の mut の後ろと、型の * と mut のあいだの外側の doc コメント・外側の属性(let _a = &&<改行>#[allow(unused)]<改行>mut 1;・let _b = &<改行>/// d<改行>raw const x;・let _c = &<改行>#[allow(unused)]<改行>raw mut x;・let _d: &<改行>/// d<改行>mut u8 = y;・let _e: &'\''a<改行>#[allow(unused)]<改行>mut u8 = y;・let &<改行>#[allow(unused)]<改行>mut _f = y;・let _g: &&<改行>/// d<改行>u8 = y;・let _h: &mut<改行>#[allow(unused)]<改行>u8 = y;・let _i: *<改行>#[allow(unused)]<改行>mut u8 = p;)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n'\''a: loop { break\n#[allow(unused)]\n'\''a; }\n'\''b: loop { break '\''b\n#[allow(unused)]\n; }\nlet _c = '\''c:\n/// d\n{ 1 };\n'\''d: for _x in y { continue '\''d\n#[allow(unused)]\n; }\nif c { return\n#[allow(unused)]\n; }\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )" \
  'R856 fn の本体の中の、break とラベルのあいだ・break と continue のラベルの後ろの ; の前・ブロックのラベルの : の後ろ・return の後ろの ; の前の外側の doc コメント・外側の属性('\''a: loop { break<改行>#[allow(unused)]<改行>'\''a; }・'\''b: loop { break '\''b<改行>#[allow(unused)]<改行>; }・let _c = '\''c:<改行>/// d<改行>{ 1 };・'\''d: for _x in y { continue '\''d<改行>#[allow(unused)]<改行>; }・if c { return<改行>#[allow(unused)]<改行>; })(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nif let _g = || -> u8 { 1 }\n#[allow(unused)]\n{}\nif let _h = |x: u8| -> u8 { x }\n/// d\n{}\nif let _i = || -> u8 { 1 } {\n#![allow(unused)]\n}\nif let S { a, .. } = s {\n//! d\n}\nlet S {\n#![allow(unused)]\na } = s;\nmatch e { E::B {\n//! d\nc } => c, _ => 0 };\nwhile let Some(S {\n#![allow(unused)]\na }) = o {}\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )" \
  'R857 fn の本体の中の、if let の値の閉包の本体と if の本体のあいだの外側の doc コメント・外側の属性と、if let の値の閉包の後ろの if の本体・条件に構造体のパターンを含む if let の本体・let・match の腕・while let の構造体のパターンの波括弧の先頭の内側の属性・内側の doc コメント(if let _g = || -> u8 { 1 }<改行>#[allow(unused)]<改行>{}・if let _h = |x: u8| -> u8 { x }<改行>/// d<改行>{}・if let _i = || -> u8 { 1 } {<改行>#![allow(unused)]<改行>}・if let S { a, .. } = s {<改行>//! d<改行>}・let S {<改行>#![allow(unused)]<改行>a } = s;・match e { E::B {<改行>//! d<改行>c } => c, _ => 0 };・while let Some(S {<改行>#![allow(unused)]<改行>a }) = o {})(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、その行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = const\n#[allow(unused)]\n{ 4 };\nlet _b = &v[\n#[allow(unused)]\n..=1];\nlet _c = S { a: 1,\n/// d\n..s };\nlet _d = S { a: 1,\n#[allow(unused)]\n..s };\nlet _f = || -> u8 { 1 }\n#[allow(unused)]\n();\nlet _g = { 1 }\n#[allow(unused)]\n- 2;\nconst\n/// d\n{}\nunsafe\n#[allow(unused)]\n{}\nlet _z:\n/// d\nu8 = 1;\nlet _e = { 1 } { 2 };\n}\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:27: 読めない形(項目でない字句 )" \
  'R858 fn の本体の中の、const のブロックの const の後ろ(文の頭の const・unsafe のブロックの const・unsafe の後ろを含む。その後ろの文も読み続ける)・.. で始まる範囲の式の前・構造体の式の .. の前と、ブロックと閉包の本体の後ろ(被演算子の終わり)の外側の doc コメント・外側の属性(let _a = const<改行>#[allow(unused)]<改行>{ 4 };・let _b = &v[<改行>#[allow(unused)]<改行>..=1];・let _c = S { a: 1,<改行>/// d<改行>..s };・let _d = S { a: 1,<改行>#[allow(unused)]<改行>..s };・let _f = || -> u8 { 1 }<改行>#[allow(unused)]<改行>();・let _g = { 1 }<改行>#[allow(unused)]<改行>- 2;・文の頭の const<改行>/// d<改行>{}・unsafe<改行>#[allow(unused)]<改行>{}・その後ろの let _z:<改行>/// d<改行>u8 = 1;)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す。最後に置いた let _e = { 1 } { 2 };(属性は無く、rustc 1.97.0 が拒む形)で読む関数は止まるが、止まる前に積んだ括弧(const のブロック・添字・構造体の式)の中は読む' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait T { fn t(&\n#[allow(unused)]\nself) -> u8; }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )" \
  'R859 項目の見出しの中の、引数の & の後ろの外側の属性(trait T { fn t(&<改行>#[allow(unused)]<改行>self) -> u8; }。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、見出しを読む関数が fn の本体を読むときのように属性を飛ばさずに属性の始まりで止まるので、属性の行に 読めない形(項目でない字句 )を出すだけで、後ろの ( ・fn・t・->・;・u8 を項目でない字句として出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const X: () = { let _a:\n/// d\nu8 = 1; };\nstatic Y: u8 = { let _b = Vec::<\n#[allow(unused)]\nu8>::new(); 1 };\nfn f() {\nconst Z: u8 = {\nlet (\n#[allow(unused)]\n_c, _d) = (1, 2);\n_c };\n}\nmod m {\nconst C: u8 = {\nlet _e: [\n/// d\nu8; 1] = [1];\n_e[0] }; }\nconst T: Option<&dyn Iterator<Item = &'\''static str>> = { let _t:\n/// d\nu8 = 1; None };\nconst A: [u8; { let _x = 1; 1 }] = { let _a:\n/// d\nu8 = 1; [0] };\nfn f2() { mod n { static S: u8 = { let _s:\n/// d\nu8 = 1; 1 }; } }\n' | place_case || exit 1
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:10: 読めない形(項目でない字句 )"$'\n'"$r1:17: 読めない形(項目でない字句 )"$'\n'"$r1:21: 読めない形(項目でない字句 )"$'\n'"$r1:24: 読めない形(項目でない字句 )"$'\n'"$r1:27: 読めない形(項目でない字句 )" \
  'R860 const・static の = の後ろの値(初期化式)のブロックの中の、型・パターンの位置の外側の doc コメント・外側の属性(項目の並びの段の const X: () = { let _a:<改行>/// d<改行>u8 = 1; };・static Y: u8 = { let _b = Vec::<<改行>#[allow(unused)]<改行>u8>::new(); 1 };・fn の本体の中の const Z の let (<改行>#[allow(unused)]<改行>_c, _d)・inline の mod の中の const C の let _e: [<改行>/// d<改行>u8; 1]・型の <…> の中に = を持つ const T: Option<&dyn Iterator<Item = &'\''static str>> = { let _t:<改行>/// d<改行>u8 = 1; None };・型の配列の長さのブロックの中に = を持つ const A: [u8; { let _x = 1; 1 }] = { let _a:<改行>/// d<改行>u8 = 1; [0] };・fn の本体の中の inline の mod の中の static S: u8 = { let _s:<改行>/// d<改行>u8 = 1; 1 };)(rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、初期化式(型の <…> と括弧の中の = より後ろの、項目の = の次から)を fn の本体と同じに読む関数が拒む位置と読み、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'trait T { fn t(x: [u8; 1\n#[a]\n+ 1]); }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 t)"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: 読めない形(項目でない字句 ;)" \
  'R861 項目の見出しの中の、配列の型の長さの式の被演算子の後ろの外側の属性(trait T { fn t(x: [u8; 1<改行>#[a]<改行>+ 1]); }。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、見出しを読む関数が fn の本体を読むときのように属性を飛ばさずに余分な字句と読むので、属性の行に 読めない形(項目でない字句 )を出し、見出しの答えも変えずに ( ・fn・t・; を項目でない字句として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'const X: u8 = 1;\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'trait T { fn t(&\n#[allow(unused)]\nself) -> u8; }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r2:2: 読めない形(項目でない字句 )" \
  'R862 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の const の初期化式(const X: u8 = 1;)を読み終えたら拒む位置に印を立てるのをやめ、r2 の項目の見出しの中の引数の & の後ろの外側の属性(trait T { fn t(&<改行>#[allow(unused)]<改行>self) -> u8; }。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、見出しを読む関数が属性を飛ばさずに止まるので、属性の行に 読めない形(項目でない字句 )を出すだけで、後ろの ( ・fn・t・->・;・u8 を項目でない字句として出さない' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'fn a() {}\n' | place_case || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
printf 'trait T { fn t(&\n#[allow(unused)]\nself) -> u8; }\n' | place_file_under "$infrastructure/src/driver" r2.rs || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r2:2: 読めない形(項目でない字句 )" \
  'R863 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の fn の本体(fn a() {})を読み終えたら拒む位置に印を立てるのをやめ、r2 の項目の見出しの中の引数の & の後ろの外側の属性(trait T { fn t(&<改行>#[allow(unused)]<改行>self) -> u8; }。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、見出しを読む関数が属性を飛ばさずに止まるので、属性の行に 読めない形(項目でない字句 )を出すだけで、後ろの ( ・fn・t・->・;・u8 を項目でない字句として出さない' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _a = match x { A => #[allow(unused)] {}\nB => { let _y:\n/// d\nu8 = 1; } };\nlet _b = match x { A => #[allow(unused)] '\''l: loop {}\nB => { Vec::<\n#[allow(unused)]\nu8>::new() } };\nlet _c = match x { A => #[allow(unused)] if c {} else {}\nB => { let (\n#[allow(unused)]\n_d, _e) = (1, 2); } };\n}\nconst X: () = match 1 { _ => #[allow(unused)] {}\n_ => { let _w:\n/// d\nu8 = 1; } };\n' | place_case || exit 1
run_case deny "$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:17: 読めない形(項目でない字句 )" \
  'R864 fn の本体と const の初期化式の中で、頭に外側の属性を付けたブロックの形の腕の体(ブロック・ラベル付きの loop・if else)の後ろで , を省いた次の腕の体の中の、型・パターンの位置の外側の doc コメント・外側の属性(let _a = match x { A => #[allow(unused)] {}<改行>B => { let _y:<改行>/// d<改行>u8 = 1; } };・let _b = match x { A => #[allow(unused)] '\''l: loop {}<改行>B => { Vec::<<改行>#[allow(unused)]<改行>u8>::new() } };・let _c = match x { A => #[allow(unused)] if c {} else {}<改行>B => { let (<改行>#[allow(unused)]<改行>_d, _e) = (1, 2); } };・項目の並びの const X: () = match 1 { _ => #[allow(unused)] {}<改行>_ => { let _w:<改行>/// d<改行>u8 = 1; } };。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、次の腕を余分な字句と読まずに読み続け、doc コメントの行と属性の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nreturn\n#[allow(unused)]\n..1;\nloop { break\n#[allow(unused)]\n..1; }\n'\''a: loop { break '\''a\n#[allow(unused)]\n..=1; }\nreturn\n#[allow(unused)]\n..;\nlet _a = 1..\n#[allow(unused)]\n..2;\nlet _b = ..\n#[allow(unused)]\n..2;\nreturn\n#[allow(unused)]\n/** d */\n..1;\nreturn\n#[allow(unused)]\n1;\nloop { break\n#[allow(unused)]\n1; }\n'\''b: loop { break '\''b\n#[allow(unused)]\n1; }\nlet _c = 1..\n#[allow(unused)]\n2;\nlet _d = [1, ..\n/// d\n..2];\ng(1, ..\n/// d\n..2);\nlet _e = { ..\n/// d\n..2 };\nlet _f = S { a: 1, ..\n/// d\ns };\n}\nconst X: () = { return\n#[allow(unused)]\n..1; };\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:9: 読めない形(項目でない字句 )"$'\n'"$r1:12: 読めない形(項目でない字句 )"$'\n'"$r1:15: 読めない形(項目でない字句 )"$'\n'"$r1:18: 読めない形(項目でない字句 )"$'\n'"$r1:22: 読めない形(項目でない字句 )"$'\n'"$r1:37: 読めない形(項目でない字句 )"$'\n'"$r1:40: 読めない形(項目でない字句 )"$'\n'"$r1:43: 読めない形(項目でない字句 )"$'\n'"$r1:50: 読めない形(項目でない字句 )" \
  'R865 fn の本体と初期化式の中の、値を省ける位置(return・break とその後ろのラベル・.. の後ろ)の外側の属性・外側の doc コメントの後ろの .. で始まる範囲の式(return<改行>#[allow(unused)]<改行>..1;・loop { break<改行>#[allow(unused)]<改行>..1; }・'\''a: loop { break '\''a<改行>#[allow(unused)]<改行>..=1; }・return<改行>#[allow(unused)]<改行>..;・let _a = 1..<改行>#[allow(unused)]<改行>..2;・let _b = ..<改行>#[allow(unused)]<改行>..2;・return<改行>#[allow(unused)]<改行>/** d */<改行>..1;・let _d = [1, ..<改行>/// d<改行>..2];・g(1, ..<改行>/// d<改行>..2);・let _e = { ..<改行>/// d<改行>..2 };・項目の並びの const X: () = { return<改行>#[allow(unused)]<改行>..1; };。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、属性の行(属性に doc コメントが続くものは doc コメントの行)と doc コメントの行に 読めない形(項目でない字句 )を出し、同じ位置の範囲でない値(return<改行>#[allow(unused)]<改行>1;・loop { break<改行>#[allow(unused)]<改行>1; }・'\''b: loop { break '\''b<改行>#[allow(unused)]<改行>1; }・let _c = 1..<改行>#[allow(unused)]<改行>2;)と構造体の式の .. の後ろ(let _f = S { a: 1, ..<改行>/// d<改行>s };。どちらも rustc 1.97.0 は外した中で受ける)は出さない' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[cfg(any())]\nmod m {\nconst X: () = match x { A => #[allow(unused)] {} - 1, B => {} };\nstruct S([u8; match x { A => #[allow(unused)] {} - 1, B => 1 }]);\nconst Y: u8 = match x { A => #[allow(unused)] {} as u8, B => 1 };\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 X)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 match)"$'\n'"$r1:3: 読めない形(項目でない字句 x)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 S)"$'\n'"$r1:4: 読めない形(項目でない字句 struct)"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 Y)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 match)"$'\n'"$r1:5: 読めない形(項目でない字句 u8)"$'\n'"$r1:5: 読めない形(項目でない字句 x)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:7: std::fs::File" \
  'R866 #[cfg(any())] で外した mod の中の、項目の見出しの中の式(const の初期化式・タプルの struct のフィールドの型の配列の長さ)の match の、頭に外側の属性を付けたブロックの腕の体の後ろに続く - と as(const X: () = match x { A => #[allow(unused)] {} - 1, B => {} };・struct S([u8; match x { A => #[allow(unused)] {} - 1, B => 1 }]);・const Y: u8 = match x { A => #[allow(unused)] {} as u8, B => 1 };。rustc 1.97.0 は拒む)は、属性の無い A => {} - 1, B と同じく、腕の体をブロックで終えて後ろを余分な字句と読み、見出しの字句を項目でない字句として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[cfg(any())]\nmod m {\nfn f() {\nlet _a = match x { A => #[allow(unused)] S {}\n#[allow(unused)]\nB => {} };\n}\nconst X: () = match x { A => #[allow(unused)] S {}\nB => {} };\n}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 :)"$'\n'"$r1:8: 読めない形(項目でない字句 =)"$'\n'"$r1:8: 読めない形(項目でない字句 X)"$'\n'"$r1:8: 読めない形(項目でない字句 const)"$'\n'"$r1:8: 読めない形(項目でない字句 match)"$'\n'"$r1:8: 読めない形(項目でない字句 x)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: 読めない形(項目でない字句 ;)"$'\n'"$r1:11: std::fs::File" \
  'R867 #[cfg(any())] で外した mod の中の fn の本体と const の初期化式の match の、頭に外側の属性を付けた腕の体がブロックの形で始まらない(構造体の式の)ときの、, を省いた次の腕(let _a = match x { A => #[allow(unused)] S {}<改行>#[allow(unused)]<改行>B => {} };・const X: () = match x { A => #[allow(unused)] S {}<改行>B => {} };。rustc 1.97.0 は外した中でも拒み、腕の後ろに , を足すと受ける)は、属性を飛ばした後ろでブロックの形かを決めるので , を省けない腕と読み、次の腕の頭の属性の行に 読めない形(項目でない字句 )を出し、const の見出しの字句と ; を項目でない字句として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S<T: X::where T: Y {}\npub struct S #[a] X::where T: Y {}\npub struct S<T: self::where T: Y {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: T"$'\n'"$r1:1: X"$'\n'"$r1:1: Y"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: T"$'\n'"$r1:2: X"$'\n'"$r1:2: Y"$'\n'"$r1:2: a"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: T"$'\n'"$r1:3: Y"$'\n'"$r1:3: self"$'\n'"$r1:4: std::fs::File" \
  'R868 名前の後ろの字句の一覧で照らさずに見出しを照らす struct(名前の後ろの対の > が無い < と、名前の後ろの属性)の、見出しの終わりの where の直前の :: で終わるパス(pub struct S<T: X::where T: Y {}・pub struct S #[a] X::where T: Y {}・pub struct S<T: self::where T: Y {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、照らす範囲の終わりの where をパスの段に数えず、X と self と、where の後ろの Y と、宣言していない述語の左の型の T と、1 行目の 読めない形(閉じない <) と、2 行目の属性の 読めない形(項目でない字句 ) と属性の中の a と、最後の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S<T: dyn X::where T: Y {}\npub struct S<T: dyn::where T: Y {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: T"$'\n'"$r1:1: Y"$'\n'"$r1:1: dyn X"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: T"$'\n'"$r1:2: Y"$'\n'"$r1:2: dyn ::"$'\n'"$r1:3: std::fs::File" \
  'R869 名前の後ろの対の > が無い < の後ろの dyn の後ろが、見出しの終わりの where の直前の :: で終わるパスか、where の直前の :: だけ(pub struct S<T: dyn X::where T: Y {}・pub struct S<T: dyn::where T: Y {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、照らす範囲の終わりの where を dyn の後ろのパスの段に数えず、dyn X と dyn :: と、where の後ろの Y と、宣言していない述語の左の型の T と、1 行目の 読めない形(閉じない <) と、最後の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub const C: Foo<File = 1;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: File"$'\n'"$r1:1: Foo"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: std::fs::File" \
  'R870 const の型の対の > が無い < の後ろの、照らす範囲の終わりの = の直前の名前(pub const C: Foo<File = 1;。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、範囲の外の = を関連型の束縛と読まずに File を出し、Foo と 読めない形(閉じない <) と、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct S<T: X::Y where T: Z {}\npub struct S<T: dyn ::X where T: Z {}\npub type A = Foo<File =;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: T"$'\n'"$r1:1: X::Y"$'\n'"$r1:1: Z"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: T"$'\n'"$r1:2: Z"$'\n'"$r1:2: dyn ::X"$'\n'"$r1:3: Foo"$'\n'"$r1:4: std::fs::File" \
  'R871 照らす範囲の終わりの直前の字句で終わるパスと、範囲の終わりの直前の = が続く関連型の束縛(pub struct S<T: X::Y where T: Z {}・pub struct S<T: dyn ::X where T: Z {}・pub type A = Foo<File =;。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、範囲の終わりの直前の段までをパスに数えて X::Y と dyn ::X を出し、範囲の中の = を関連型の束縛と読んで File を出さずに Foo を出し、where の後ろの Z と、宣言していない述語の左の型の T と、1 行目の 読めない形(閉じない <) と、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub const C: Foo<A<u8> = 1;\npub type B = Foo<A<u8> =;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: A"$'\n'"$r1:1: Foo"$'\n'"$r1:1: u8"$'\n'"$r1:1: 読めない形(閉じない <)"$'\n'"$r1:2: Foo"$'\n'"$r1:2: u8"$'\n'"$r1:3: std::fs::File" \
  'R902 対の > が無い < の後ろの、<…> の付いた名前の対の > の後ろが照らす範囲の終わりの = か、範囲の中の = の形(pub const C: Foo<A<u8> = 1;・pub type B = Foo<A<u8> =;。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、範囲の外の = の前の A を関連型の束縛の左辺と読まずに出し、範囲の中の = の前の A は束縛の左辺と読んで出さず、どちらも Foo・u8 と、1 行目の 読めない形(閉じない <) と、最後の行の -> std::fs::File を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f() { a::b! {} #[allow(unused)] let x = 1; }\npub fn h() { ::a::b! {} #[allow(unused)] let x = 1; }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:3: std::fs::File" \
  'R872 fn の本体の文の始まりの、2 段のパスと ! と { が続くマクロの呼び出し(pub fn f() { a::b! {} #[allow(unused)] let x = 1; }・pub fn h() { ::a::b! {} #[allow(unused)] let x = 1; }。rustc 1.97.0 は #[cfg(any())] で外した中で受ける)は、パスの最後の段までを読んでブロックの形で始まる文と読み、続く文の頭の外側の属性を出さずに、最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct T { pub a: }\npub struct T(pub);\npub fn f(a:) {}\npub enum E { A { a: } }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 T)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 T)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 E)"$'\n'"$r1:4: 読めない形(項目でない字句 enum)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: std::fs::File" \
  'R873 フィールド・バリアントのフィールドと引数の : の後ろと、タプルのフィールドの可視性の後ろで、型が欠けたまま括弧の閉じに着く形(pub struct T { pub a: }・pub struct T(pub);・pub fn f(a:) {}・pub enum E { A { a: } }。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、型の欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct T { pub a: & }\npub struct T(pub *const);\npub fn f(a: &'\''static mut) {}\nfn f(a: fn() ->) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 T)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 T)"$'\n'"$r1:2: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 f)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: std::fs::File" \
  'R874 参照・生ポインタの前置き(&・&'\''static mut・*const)の後ろと、fn ポインタの型の -> の後ろで、型が欠けたまま括弧の閉じに着く形(pub struct T { pub a: & }・pub struct T(pub *const);・pub fn f(a: &'\''static mut) {}・fn f(a: fn() ->) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、型の欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(a: Vec<&>) {}\npub fn f(a: Vec<T = &>) {}\npub fn f(a: (String, &)) {}\npub fn f(a: [&]) {}\nfn f(a: <>::X) {}\nfn f(a: impl Fn(&)) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 f)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 f)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 f)"$'\n'"$r1:6: 読めない形(項目でない字句 fn)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: std::fs::File" \
  'R875 型の引数・束縛の = の後ろ・タプルの要素・スライスの要素・限定パスの <…>・Fn の引数の括弧の中で、型が欠けたまま(& の後ろを含む)括弧の閉じに着く形(pub fn f(a: Vec<&>) {}・pub fn f(a: Vec<T = &>) {}・pub fn f(a: (String, &)) {}・pub fn f(a: [&]) {}・fn f(a: <>::X) {}・fn f(a: impl Fn(&)) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、型の欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T = >() {}\nfn f<const N: >() {}\nfn f<const N: u8 = >() {}\nstruct S<T = >;\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 T)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 N)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 N)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 <)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 >)"$'\n'"$r1:4: 読めない形(項目でない字句 S)"$'\n'"$r1:4: 読めない形(項目でない字句 T)"$'\n'"$r1:4: 読めない形(項目でない字句 struct)"$'\n'"$r1:5: std::fs::File" \
  'R876 型引数の既定の型・const 引数の型・const 引数の既定の値が欠けたまま、型引数の並びを閉じる > に着く形(fn f<T = >() {}・fn f<const N: >() {}・fn f<const N: u8 = >() {}・struct S<T = >;。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub struct T { pub a: String:: }\npub fn f(a: ::) {}\nfn f<T: Send::>() {}\nfn f(a: <String as >::X) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 T)"$'\n'"$r1:1: 読めない形(項目でない字句 a)"$'\n'"$r1:1: 読めない形(項目でない字句 struct)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ::)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 Send)"$'\n'"$r1:3: 読めない形(項目でない字句 T)"$'\n'"$r1:3: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 f)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: std::fs::File" \
  'R877 型のパスの :: の後ろの段と、限定パスの as の後ろのパスが欠けたまま括弧の閉じに着く形(pub struct T { pub a: String:: }・pub fn f(a: ::) {}・fn f<T: Send::>() {}・fn f(a: <String as >::X) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、段の欠けを余分な字句と読み、許可表の綴りの String を出さずに、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f(S { a: }: S) {}\nfn f(S { a: b | }: S) {}\nfn f((a, b @): S) {}\nfn f([a, -]: S) {}\nfn f(S { a: X:: }: S) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 f)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 f)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: std::fs::File" \
  'R878 引数のパターンの、構造体のパターンのフィールドの : の後ろと、つなぐ字句(|・@・-・::)の後ろで、パターンが欠けたまま括弧の閉じに着く形(fn f(S { a: }: S) {}・fn f(S { a: b | }: S) {}・fn f((a, b @): S) {}・fn f([a, -]: S) {}・fn f(S { a: X:: }: S) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、パターンの欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(a: [String; ]) {}\npub fn f(a: [String; 1 +]) {}\npub enum E { A = }\npub fn f(a: [String; { if true }]) {}\npub fn f(a: [String; { match 1 { 0 => } }]) {}\npub fn f(a: [String; || ]) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 E)"$'\n'"$r1:3: 読めない形(項目でない字句 enum)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 f)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 f)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 f)"$'\n'"$r1:6: 読めない形(項目でない字句 fn)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: std::fs::File" \
  'R879 型の配列の長さと判別値の式で、被演算子・条件の後ろのブロック・腕の体・クロージャの本体が欠けたまま括弧の閉じに着く形(pub fn f(a: [String; ]) {}・pub fn f(a: [String; 1 +]) {}・pub enum E { A = }・pub fn f(a: [String; { if true }]) {}・pub fn f(a: [String; { match 1 { 0 => } }]) {}・pub fn f(a: [String; || ]) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、式の欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(a: [u8; { for x }]) {}\npub fn f(a: [u8; { while let x }]) {}\npub fn f(a: [u8; { if let x }]) {}\npub fn f(a: [u8; { || -> u8 }]) {}\npub enum E { A = for x }\npub enum E { A = if let x }\npub fn f(a: [u8; { |a, }]) {}\npub fn f(a: [u8; |]) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 f)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 E)"$'\n'"$r1:5: 読めない形(項目でない字句 enum)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 E)"$'\n'"$r1:6: 読めない形(項目でない字句 enum)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 f)"$'\n'"$r1:7: 読めない形(項目でない字句 fn)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 f)"$'\n'"$r1:8: 読めない形(項目でない字句 fn)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: std::fs::File" \
  'R880 型の配列の長さと判別値の式で、let・while let・if let のパターンの後ろの =・for のパターンの後ろの in・クロージャの戻り値の型の後ろの本体・クロージャの引数の並びを閉じる | が欠けたまま括弧の閉じに着く形(pub fn f(a: [u8; { for x }]) {}・pub fn f(a: [u8; { while let x }]) {}・pub fn f(a: [u8; { if let x }]) {}・pub fn f(a: [u8; { || -> u8 }]) {}・pub enum E { A = for x }・pub enum E { A = if let x }・pub fn f(a: [u8; { |a, }]) {}・pub fn f(a: [u8; |]) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、式の欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(a: &dyn for<'\''a>) {}\npub fn f(a: Box<dyn for<'\''a>>) {}\nfn f<T: for<'\''a>>() {}\nfn f<T: ?>() {}\npub fn f(a: Box<dyn ?>) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 T)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 for)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 <)"$'\n'"$r1:4: 読めない形(項目でない字句 >)"$'\n'"$r1:4: 読めない形(項目でない字句 ?)"$'\n'"$r1:4: 読めない形(項目でない字句 T)"$'\n'"$r1:4: 読めない形(項目でない字句 f)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 f)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: std::fs::File" \
  'R881 型の境界の for<…> と ? の後ろで、トレイトのパスが欠けたまま括弧の閉じに着く形(pub fn f(a: &dyn for<'\''a>) {}・pub fn f(a: Box<dyn for<'\''a>>) {}・fn f<T: for<'\''a>>() {}・fn f<T: ?>() {}・pub fn f(a: Box<dyn ?>) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、境界の欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub const A: u8 = (1 +);\npub const A: () = g(&);\npub static A: () = g(S { a: });\npub const A: () = { g(1 +); #[a] h(); };\npub const A: () = { for x };\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 ;)"$'\n'"$r1:1: 読めない形(項目でない字句 =)"$'\n'"$r1:1: 読めない形(項目でない字句 A)"$'\n'"$r1:1: 読めない形(項目でない字句 const)"$'\n'"$r1:1: 読めない形(項目でない字句 u8)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 ;)"$'\n'"$r1:2: 読めない形(項目でない字句 =)"$'\n'"$r1:2: 読めない形(項目でない字句 A)"$'\n'"$r1:2: 読めない形(項目でない字句 const)"$'\n'"$r1:2: 読めない形(項目でない字句 g)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 ;)"$'\n'"$r1:3: 読めない形(項目でない字句 =)"$'\n'"$r1:3: 読めない形(項目でない字句 A)"$'\n'"$r1:3: 読めない形(項目でない字句 g)"$'\n'"$r1:3: 読めない形(項目でない字句 static)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 :)"$'\n'"$r1:4: 読めない形(項目でない字句 ;)"$'\n'"$r1:4: 読めない形(項目でない字句 =)"$'\n'"$r1:4: 読めない形(項目でない字句 A)"$'\n'"$r1:4: 読めない形(項目でない字句 const)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 :)"$'\n'"$r1:5: 読めない形(項目でない字句 ;)"$'\n'"$r1:5: 読めない形(項目でない字句 =)"$'\n'"$r1:5: 読めない形(項目でない字句 A)"$'\n'"$r1:5: 読めない形(項目でない字句 const)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: std::fs::File" \
  'R882 const・static の初期化式の括弧の中で、被演算子・& の後ろ・構造体の式のフィールドの値・for のパターンの後ろの in が欠けたまま括弧の閉じに着く形(pub const A: u8 = (1 +);・pub const A: () = g(&);・pub static A: () = g(S { a: });・pub const A: () = { g(1 +); #[a] h(); };・pub const A: () = { for x };。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、式の欠けを余分な字句と読み、項目のキーワードと初期化式までの見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(a: [u8; #[a]]) {}\npub fn f(a: [u8; 1 + #[a]]) {}\npub fn f(a: [u8; { || #[a] }]) {}\npub enum E { A = #[a] }\npub fn f(a: [u8; { match 1 { 0 => #[a] } }]) {}\npub fn f(a: [u8; |#[a]]) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: a"$'\n'"$r1:1: u8"$'\n'"$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: a"$'\n'"$r1:2: u8"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: a"$'\n'"$r1:3: u8"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:5: a"$'\n'"$r1:5: u8"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:6: u8"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R883 型の配列の長さと判別値の式で、被演算子・腕の体・クロージャの本体・クロージャの引数を待つ位置から括弧の閉じまで属性が続く形(pub fn f(a: [u8; #[a]]) {}・pub fn f(a: [u8; 1 + #[a]]) {}・pub fn f(a: [u8; { || #[a] }]) {}・pub enum E { A = #[a] }・pub fn f(a: [u8; { match 1 { 0 => #[a] } }]) {}・pub fn f(a: [u8; |#[a]]) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、式の欠けとしては出さず、閉じ括弧の直前の属性として 読めない形(項目でない字句 ) を 1 行に 1 つだけ出し、fn の行は括弧の中の u8 と、クロージャの引数の頭(|#[a]])でない属性の中の a も出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(a: [u8; (1 + }]) {}\npub fn f(S { a: ]: S) {}\npub struct T { pub a: ) }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(余分な閉じ括弧)"$'\n'"$r1:3: 読めない形(項目でない字句 T)"$'\n'"$r1:3: 読めない形(項目でない字句 a)"$'\n'"$r1:3: 読めない形(項目でない字句 struct)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: std::fs::File" \
  'R884 種類の違う閉じ括弧と対になった括弧(rust-tokens.sh の pair_brackets は種類の食い違いを見ない)と、対の無い閉じ括弧の手前の括弧の中で、被演算子・パターン・型が欠けたまま閉じに着く形(pub fn f(a: [u8; (1 + }]) {}・pub fn f(S { a: ]: S) {}・pub struct T { pub a: ) }。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し(対の無い閉じ括弧の行は 読めない形(余分な閉じ括弧) も出す)、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'fn f<T: ? #[a]>() {}\npub fn f(a: Box<dyn for<'\''a> #[a]>) {}\npub fn f(a: [u8; { if let x #[a] }]) {}\npub fn f(a: [u8; { for x #[a] }]) {}\npub fn f(a: [u8; { || -> u8 #[a] }]) {}\npub fn f(a: String:: #[a]) {}\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: Box"$'\n'"$r1:2: a"$'\n'"$r1:2: dyn for"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: a"$'\n'"$r1:3: u8"$'\n'"$r1:3: x"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: a"$'\n'"$r1:4: u8"$'\n'"$r1:4: x"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:5: a"$'\n'"$r1:5: u8"$'\n'"$r1:5: u8"$'\n'"$r1:5: 読めない形(項目でない字句 )"$'\n'"$r1:6: a"$'\n'"$r1:6: 読めない形(項目でない字句 )"$'\n'"$r1:7: std::fs::File" \
  'R885 型の境界の ? と for<…> の後ろ・型のパスの :: の後ろ・型の配列の長さの式の let と for のパターンの後ろ・クロージャの戻り値の型の後ろから、括弧の閉じまで属性が続く形(fn f<T: ? #[a]>() {}・pub fn f(a: Box<dyn for<'\''a> #[a]>) {}・pub fn f(a: [u8; { if let x #[a] }]) {}・pub fn f(a: [u8; { for x #[a] }]) {}・pub fn f(a: [u8; { || -> u8 #[a] }]) {}・pub fn f(a: String:: #[a]) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、欠けとしては出さず、閉じ括弧の直前の属性として 読めない形(項目でない字句 ) を 1 行に 1 つだけ出し、pub な fn の行は許可表に無い名前(a・u8・x・Box・dyn for)も出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'mod m { pub const A: u8 = if let x }\nmod m { pub const A: u8 = for x }\nmod m { pub const A: u8 = || -> u8 }\nmod m { fn f() where T: ? }\nmod m { fn f() where T: for<'\''a> }\nmod m { pub const A: u8 = if let x | }\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: u8"$'\n'"$r1:1: 読めない形(終わらない項目)"$'\n'"$r1:2: u8"$'\n'"$r1:3: u8"$'\n'"$r1:6: u8"$'\n'"$r1:7: std::fs::File" \
  'R886 inline の mod の中の項目の見出し(待ち行列の括弧の外)で、初期化式の let のパターンの後ろの =・for のパターンの後ろの in・クロージャの戻り値の型の後ろの本体・パターンのつなぐ字句 | の後ろ、where 句の境界の ? と for<…> の後ろのパスが欠けたまま mod の閉じ括弧に着く形(mod m { pub const A: u8 = if let x }・mod m { pub const A: u8 = for x }・mod m { pub const A: u8 = || -> u8 }・mod m { fn f() where T: ? }・mod m { fn f() where T: for<'\''a> }・mod m { pub const A: u8 = if let x | }。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、欠けを余分な字句と読まず、1 行目に 読めない形(終わらない項目) を出し、pub な const の型の u8 と最後の行の -> std::fs::File だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf 'pub fn f(S { a: 1..= }: S) {}\npub fn f(S { a: ..= }: S) {}\npub fn f(S { a: ref }: S) {}\npub fn f(S { a: mut }: S) {}\npub fn f(S { a: ref mut }: S) {}\npub fn f(S { a: &mut }: S) {}\npub fn f((a, ref mut): S) {}\npub fn f([1..=]: S) {}\npub fn f(S(mut): S) {}\npub fn f(S { a: x @ 1..= }: S) {}\npub fn f(a: [u8; { let (ref) = 1; 1 }]) {}\npub const A: u8 = { let (mut) = s; 1 };\npub fn g() -> std::fs::File { loop {} }\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 f)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 f)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 {)"$'\n'"$r1:4: 読めない形(項目でない字句 ()"$'\n'"$r1:4: 読めない形(項目でない字句 f)"$'\n'"$r1:4: 読めない形(項目でない字句 fn)"$'\n'"$r1:4: 読めない形(項目でない字句 {)"$'\n'"$r1:5: 読めない形(項目でない字句 ()"$'\n'"$r1:5: 読めない形(項目でない字句 f)"$'\n'"$r1:5: 読めない形(項目でない字句 fn)"$'\n'"$r1:5: 読めない形(項目でない字句 {)"$'\n'"$r1:6: 読めない形(項目でない字句 ()"$'\n'"$r1:6: 読めない形(項目でない字句 f)"$'\n'"$r1:6: 読めない形(項目でない字句 fn)"$'\n'"$r1:6: 読めない形(項目でない字句 {)"$'\n'"$r1:7: 読めない形(項目でない字句 ()"$'\n'"$r1:7: 読めない形(項目でない字句 f)"$'\n'"$r1:7: 読めない形(項目でない字句 fn)"$'\n'"$r1:7: 読めない形(項目でない字句 {)"$'\n'"$r1:8: 読めない形(項目でない字句 ()"$'\n'"$r1:8: 読めない形(項目でない字句 f)"$'\n'"$r1:8: 読めない形(項目でない字句 fn)"$'\n'"$r1:8: 読めない形(項目でない字句 {)"$'\n'"$r1:9: 読めない形(項目でない字句 ()"$'\n'"$r1:9: 読めない形(項目でない字句 f)"$'\n'"$r1:9: 読めない形(項目でない字句 fn)"$'\n'"$r1:9: 読めない形(項目でない字句 {)"$'\n'"$r1:10: 読めない形(項目でない字句 ()"$'\n'"$r1:10: 読めない形(項目でない字句 f)"$'\n'"$r1:10: 読めない形(項目でない字句 fn)"$'\n'"$r1:10: 読めない形(項目でない字句 {)"$'\n'"$r1:11: 読めない形(項目でない字句 ()"$'\n'"$r1:11: 読めない形(項目でない字句 f)"$'\n'"$r1:11: 読めない形(項目でない字句 fn)"$'\n'"$r1:11: 読めない形(項目でない字句 {)"$'\n'"$r1:12: 読めない形(項目でない字句 :)"$'\n'"$r1:12: 読めない形(項目でない字句 ;)"$'\n'"$r1:12: 読めない形(項目でない字句 =)"$'\n'"$r1:12: 読めない形(項目でない字句 A)"$'\n'"$r1:12: 読めない形(項目でない字句 const)"$'\n'"$r1:12: 読めない形(項目でない字句 u8)"$'\n'"$r1:12: 読めない形(項目でない字句 {)"$'\n'"$r1:13: std::fs::File" \
  'R887 パターンの ..= の後ろと、ref・mut・ref mut・&mut の後ろで、続くパターンが欠けたまま括弧の閉じに着く形(pub fn f(S { a: 1..= }: S) {}・pub fn f(S { a: ..= }: S) {}・pub fn f(S { a: ref }: S) {}・pub fn f(S { a: mut }: S) {}・pub fn f(S { a: ref mut }: S) {}・pub fn f(S { a: &mut }: S) {}・pub fn f((a, ref mut): S) {}・pub fn f([1..=]: S) {}・pub fn f(S(mut): S) {}・pub fn f(S { a: x @ 1..= }: S) {}・pub fn f(a: [u8; { let (ref) = 1; 1 }]) {}・pub const A: u8 = { let (mut) = s; 1 };。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、パターンの欠けを余分な字句と読み、項目のキーワードと見出しの字句を 読めない形(項目でない字句 …) として出し、最後の行の -> std::fs::File も出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<_>() {}
pub fn g<'myself, MySelf, _T>(_x: &'myself u8) {}
RS
run_case deny "$r1:1: _"$'\n'"$r1:1: 読めない形(名前の無い型引数)"$'\n'"$r1:2: u8"$'\n'"$r1:2: 型引数 MySelf"$'\n'"$r1:2: 型引数 _T" \
  'R888 _ を名前の位置に置いた型引数(pub fn f<_>() {}。rustc 1.97.0 は #[cfg(any())] で外した中でも expected identifier, found reserved identifier で拒む)は、型引数 _ を出さず、照らす範囲の _ と 読めない形(名前の無い型引数)を出し、綴りの途中に self・Self を含むライフタイムと型引数・_ で始まる型引数の対照(pub fn g<'\''myself, MySelf, _T>(_x: &'\''myself u8) {}。rustc 1.97.0 は受ける)は、型引数 MySelf・_T を宣言して出し、'\''myself を読めない形として出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<r#Self>() {}
pub fn g<r#crate>() {}
pub fn h<r#self>() {}
pub fn i<r#super>() {}
pub fn j<r#_>() {}
RS
run_case deny "$r1:1: r#Self"$'\n'"$r1:1: 読めない形(名前の無い型引数)"$'\n'"$r1:2: r#crate"$'\n'"$r1:2: 読めない形(名前の無い型引数)"$'\n'"$r1:3: r#self"$'\n'"$r1:3: 読めない形(名前の無い型引数)"$'\n'"$r1:4: r#super"$'\n'"$r1:4: 読めない形(名前の無い型引数)"$'\n'"$r1:5: _"$'\n'"$r1:5: 読めない形(名前の無い型引数)" \
  'R889 生の識別子にできない綴りの生の識別子を名前の位置に置いた型引数(pub fn f<r#Self>() {}<改行>pub fn g<r#crate>() {}<改行>pub fn h<r#self>() {}<改行>pub fn i<r#super>() {}<改行>pub fn j<r#_>() {}。rustc 1.97.0 は #[cfg(any())] で外した中でも cannot be a raw identifier で拒む)は、型引数を宣言せず、行ごとに照らす範囲の綴り(r#_ は字句の綴りの _)と 読めない形(名前の無い型引数)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<const _>() {}
pub fn g<const r#Self>() {}
RS
run_case deny "$r1:1: _"$'\n'"$r1:1: 読めない形(名前の無い const 引数)"$'\n'"$r1:2: r#Self"$'\n'"$r1:2: 読めない形(名前の無い const 引数)" \
  'R890 const の後ろが _ と r#Self の引数(pub fn f<const _>() {}<改行>pub fn g<const r#Self>() {}。rustc 1.97.0 は拒む)は、const 引数を宣言せず、行ごとに照らす範囲の _・r#Self と 読めない形(名前の無い const 引数)を出し、後ろに : の無い名前の後ろの > を余分な字句と読まない' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<_: Copy>() {}
fn g<_: Copy>() {}
pub fn h<const _: u8>() {}
RS
run_case deny "$r1:1: 読めない形(項目でない字句 ()"$'\n'"$r1:1: 読めない形(項目でない字句 :)"$'\n'"$r1:1: 読めない形(項目でない字句 <)"$'\n'"$r1:1: 読めない形(項目でない字句 >)"$'\n'"$r1:1: 読めない形(項目でない字句 Copy)"$'\n'"$r1:1: 読めない形(項目でない字句 _)"$'\n'"$r1:1: 読めない形(項目でない字句 f)"$'\n'"$r1:1: 読めない形(項目でない字句 fn)"$'\n'"$r1:1: 読めない形(項目でない字句 {)"$'\n'"$r1:2: 読めない形(項目でない字句 ()"$'\n'"$r1:2: 読めない形(項目でない字句 :)"$'\n'"$r1:2: 読めない形(項目でない字句 <)"$'\n'"$r1:2: 読めない形(項目でない字句 >)"$'\n'"$r1:2: 読めない形(項目でない字句 Copy)"$'\n'"$r1:2: 読めない形(項目でない字句 _)"$'\n'"$r1:2: 読めない形(項目でない字句 fn)"$'\n'"$r1:2: 読めない形(項目でない字句 g)"$'\n'"$r1:2: 読めない形(項目でない字句 {)"$'\n'"$r1:3: 読めない形(項目でない字句 ()"$'\n'"$r1:3: 読めない形(項目でない字句 :)"$'\n'"$r1:3: 読めない形(項目でない字句 <)"$'\n'"$r1:3: 読めない形(項目でない字句 >)"$'\n'"$r1:3: 読めない形(項目でない字句 _)"$'\n'"$r1:3: 読めない形(項目でない字句 const)"$'\n'"$r1:3: 読めない形(項目でない字句 fn)"$'\n'"$r1:3: 読めない形(項目でない字句 h)"$'\n'"$r1:3: 読めない形(項目でない字句 u8)"$'\n'"$r1:3: 読めない形(項目でない字句 {)" \
  'R891 境界の付いた、_ を名前の位置に置いた型引数と、型の付いた _ の const 引数(pub fn f<_: Copy>() {}<改行>fn g<_: Copy>() {}<改行>pub fn h<const _: u8>() {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、名前の位置がキーワードの引数(pub fn f<Self: Copy>() {}・pub fn h<const Self: u8>() {})と同じに、名前の無い要素の後ろの : を余分な字句と読み、照らさない fn も含めて行ごとに見出しの字句を 読めない形(項目でない字句 …)で出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub struct S<_>(u8);
pub enum E<r#Self> { A }
pub union U<_> { a: u8 }
pub trait T<r#crate> {}
pub type A<_> = u8;
impl<r#super> X {}
pub mod m { pub trait T { fn f<_>(); } }
impl Y { fn f<r#self>() {} }
unsafe extern "C" { pub fn f<_>(); }
RS
run_case deny "$r1:1: _"$'\n'"$r1:1: 読めない形(名前の無い型引数)"$'\n'"$r1:2: r#Self"$'\n'"$r1:2: 読めない形(名前の無い型引数)"$'\n'"$r1:3: _"$'\n'"$r1:3: 読めない形(名前の無い型引数)"$'\n'"$r1:4: r#crate"$'\n'"$r1:4: 読めない形(名前の無い型引数)"$'\n'"$r1:5: _"$'\n'"$r1:5: u8"$'\n'"$r1:5: 読めない形(名前の無い型引数)"$'\n'"$r1:6: X"$'\n'"$r1:6: r#super"$'\n'"$r1:6: 読めない形(名前の無い型引数)"$'\n'"$r1:7: _"$'\n'"$r1:7: 読めない形(名前の無い型引数)"$'\n'"$r1:8: Y"$'\n'"$r1:8: r#self"$'\n'"$r1:8: 読めない形(名前の無い型引数)"$'\n'"$r1:9: _"$'\n'"$r1:9: 読めない形(名前の無い型引数)" \
  'R892 struct・enum・union・trait・type・impl・trait の中の fn・impl の中の fn・extern のブロックの中の fn の型引数の並びの、名前に取れない識別子を名前の位置に置いた型引数(pub struct S<_>(u8);<改行>pub enum E<r#Self> { A }<改行>…<改行>unsafe extern "C" { pub fn f<_>(); }。rustc 1.97.0 は拒む)は、型引数を宣言せず、行ごとに照らす範囲の綴りと 読めない形(名前の無い型引数)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<_>() -> _ {}
pub fn g<r#Self>(_x: r#Self) {}
RS
run_case deny "$r1:1: _"$'\n'"$r1:1: _"$'\n'"$r1:1: 読めない形(名前の無い型引数)"$'\n'"$r1:2: r#Self"$'\n'"$r1:2: r#Self"$'\n'"$r1:2: 読めない形(名前の無い型引数)" \
  'R893 名前に取れない識別子を名前の位置に置いた型引数の後ろで、同じ綴りを型に使う fn(pub fn f<_>() -> _ {}<改行>pub fn g<r#Self>(_x: r#Self) {}。rustc 1.97.0 は拒む)は、宣言した型引数と読まずに、戻り値と引数の型の _・r#Self も名前として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<'r#Self>() {}
pub fn g(_x: &'r#crate u8) {}
fn h() { 'r#self: loop {} }
pub fn i<'a: 'r#super>() {}
pub fn k<'r#fn>(_x: &'r#static u8) {}
RS
run_case deny "$r1:1: 読めない形(キーワードの名前のライフタイム 'r#Self)"$'\n'"$r1:2: u8"$'\n'"$r1:2: 読めない形(キーワードの名前のライフタイム 'r#crate)"$'\n'"$r1:3: 読めない形(キーワードの名前のライフタイム 'r#self)"$'\n'"$r1:4: 読めない形(キーワードの名前のライフタイム 'r#super)"$'\n'"$r1:5: u8" \
  "R894 生のライフタイムにできない綴りの生のライフタイム(型引数の 'r#Self・参照の 'r#crate・照らさない fn の本体のラベルの 'r#self・境界の 'r#super。rustc 1.97.0 は #[cfg(any())] で外した中でも cannot be a raw lifetime で拒む)は、字句ごとに 読めない形(キーワードの名前のライフタイム 'r#…)を出し、対照の 'r#fn・'r#static(pub fn k<'r#fn>(_x: &'r#static u8) {}。rustc 1.97.0 は受ける)には出さない" \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<#![a] T>() {}
pub fn g<#[a]>() {}
pub fn h<T, #[a]>() {}
pub fn i<#[a], T>() {}
pub fn j<T: #[a] Copy>() {}
RS
run_case deny "$r1:1: 型引数 T"$'\n'"$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: 型引数 T"$'\n'"$r1:3: 読めない形(項目でない字句 )"$'\n'"$r1:4: 型引数 T"$'\n'"$r1:4: 読めない形(名前の無い型引数)"$'\n'"$r1:4: 読めない形(項目でない字句 )"$'\n'"$r1:5: Copy"$'\n'"$r1:5: a"$'\n'"$r1:5: 型引数 T"$'\n'"$r1:5: 読めない形(項目でない字句 )" \
  'R895 型引数の並びの、rustc 1.97.0 が #[cfg(any())] で外した中でも拒む位置の属性(名前の位置の内側の属性 <#![a] T>・名前の無い並びの属性 <#[a]>・並びの終わりの属性 <T, #[a]>・, の前の属性 <#[a], T>・境界の中の属性 <T: #[a] Copy>)は、外側の属性の決まりで 読めない形(項目でない字句 )を出し、名前の位置の属性は飛ばして中の a を出さずに後ろの T を宣言し(, の前の属性の後ろの , には 読めない形(名前の無い型引数)を出す)、名前の位置でない境界の中の属性の a は出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<#[a] _>() {}
pub fn g<#[a] Self>() {}
pub fn h<#[a] const>() {}
pub fn i<#[a] 1>() {}
pub fn j<#[a] r#Self>() {}
RS
run_case deny "$r1:1: _"$'\n'"$r1:1: 読めない形(名前の無い型引数)"$'\n'"$r1:2: 読めない形(名前の無い型引数)"$'\n'"$r1:3: 読めない形(名前の無い const 引数)"$'\n'"$r1:4: 読めない形(名前の無い型引数)"$'\n'"$r1:5: r#Self"$'\n'"$r1:5: 読めない形(名前の無い型引数)" \
  'R896 名前の位置の属性の後ろの、名前の無い型引数・名前の無い const 引数(pub fn f<#[a] _>() {}<改行>pub fn g<#[a] Self>() {}<改行>pub fn h<#[a] const>() {}<改行>pub fn i<#[a] 1>() {}<改行>pub fn j<#[a] r#Self>() {}。rustc 1.97.0 は拒む)は、属性を飛ばした後ろの字句を名前の位置の字句と読み、属性の中の a を出さずに、読めない形(名前の無い型引数)・読めない形(名前の無い const 引数)と、照らす範囲の _・r#Self を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<#[a(x)
/// d
] T>() {}
RS
run_case deny "$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: 型引数 T" \
  'R897 名前の位置の属性の閉じ括弧の直前の外側の doc コメント(pub fn f<#[a(x)<改行>/// d<改行>] T>() {}。rustc 1.97.0 は拒む)は、属性の中の決まりで doc コメントの行に 読めない形(項目でない字句 )を出し、属性の中の a・x を名前として出さずに 型引数 T を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<<'pub fn f<#[a] T>() {}' || exit 1
printf 'pub mod r2;\n' >>"$infrastructure/src/driver.rs" || exit 1
place_file_under "$infrastructure/src/driver" r2.rs <<<'pub fn g() -> File {}' || exit 1
sorted_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-bin" -z)" || exit 1
run_case deny "$r1:1: 型引数 T"$'\n'"$r2:1: File" \
  'R898 走査する順を r1 が r2 より先に決めても(find の一覧を sort -z で並べ替えて渡す)、r1 の型引数の並びの名前の位置で飛ばした属性(pub fn f<#[a] T>() {})の位置を r2 へ持ち越さず、r2 の同じ位置から始まる戻り値の型(pub fn g() -> File {})の File を出す' \
  env PATH="$sorted_find_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f(_x: #[a] u8) {}
pub fn g() -> Vec<#[a] u8> {}
pub fn h(_x: impl Fn(#[a] u8)) {}
RS
run_case deny "$r1:1: a"$'\n'"$r1:1: u8"$'\n'"$r1:1: 読めない形(項目でない字句 )"$'\n'"$r1:2: a"$'\n'"$r1:2: u8"$'\n'"$r1:2: 読めない形(項目でない字句 )"$'\n'"$r1:3: a"$'\n'"$r1:3: impl Fn"$'\n'"$r1:3: u8"$'\n'"$r1:3: 読めない形(項目でない字句 )" \
  'R899 引数の型・型の引数・Fn の括弧の引数の頭の外側の属性(pub fn f(_x: #[a] u8) {}<改行>pub fn g() -> Vec<#[a] u8> {}<改行>pub fn h(_x: impl Fn(#[a] u8)) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、頭の属性と読まずに、外側の属性の決まりで 読めない形(項目でない字句 )を出し、属性の中の a も名前として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f1(_x: [(); { |#[a]| 1; 1 }]) {}
pub fn f2(_x: [(); { |#[a] | 1; 1 }]) {}
pub fn f3(_x: [(); { |#[a] #[b]| 1; 1 }]) {}
pub fn f4(_x: [(); { |_y, #[a]| 1; 1 }]) {}
RS
run_case deny "$r1:1: a"$'\n'"$r1:2: a"$'\n'"$r1:3: a"$'\n'"$r1:3: b"$'\n'"$r1:4: _y"$'\n'"$r1:4: a" \
  'R900 型の配列の長さの式の中の、クロージャの引数を閉じる | の直前の外側の属性(pub fn f1(_x: [(); { |#[a]| 1; 1 }]) {}<改行>pub fn f2(_x: [(); { |#[a] | 1; 1 }]) {}<改行>pub fn f3(_x: [(); { |#[a] #[b]| 1; 1 }]) {}<改行>pub fn f4(_x: [(); { |_y, #[a]| 1; 1 }]) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも expected parameter name, found `|` で拒む)は、照らさない頭の属性と読まずに、属性の中の a・b を名前として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f1(_x: [u8; { String { #[a] .. } ; 1 }]) {}
pub fn f2(_x: [u8; { String { #[a] ..String {} }; 1 }]) {}
pub fn f3(_x: [u8; { let String { #[a] .. } = String {}; 1 }]) {}
pub fn f4(_x: [u8; { String { #![a] x: 1 }; 1 }]) {}
pub fn f5(_x: [u8; { let String { #![a] .. } = String {}; 1 }]) {}
RS
run_case deny "$r1:1: a"$'\n'"$r1:1: u8"$'\n'"$r1:2: a"$'\n'"$r1:2: u8"$'\n'"$r1:3: a"$'\n'"$r1:3: u8"$'\n'"$r1:4: a"$'\n'"$r1:4: u8"$'\n'"$r1:5: a"$'\n'"$r1:5: u8" \
  'R901 型の配列の長さの式の中の、構造体の式・構造体のパターンのフィールドの頭の、後ろが .. の外側の属性と内側の属性(pub fn f1(_x: [u8; { String { #[a] .. } ; 1 }]) {}<改行>pub fn f2(_x: [u8; { String { #[a] ..String {} }; 1 }]) {}<改行>pub fn f3(_x: [u8; { let String { #[a] .. } = String {}; 1 }]) {}<改行>pub fn f4(_x: [u8; { String { #![a] x: 1 }; 1 }]) {}<改行>pub fn f5(_x: [u8; { let String { #![a] .. } = String {}; 1 }]) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも expected identifier, found `..`・an inner attribute is not permitted in this context で拒む)は、照らさない頭の属性と読まずに、属性の中の a を名前として出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[a(\n/// y\n//! z\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(閉じない括弧)"$'\n'"$r1:2: 読めない形(項目でない字句 )" \
  'R903 閉じない属性の後ろの外側の doc コメントと内側の doc コメントで終わるファイル(#[a(<改行>/// y<改行>//! z)は、閉じない括弧の行と、項目の並びの終わりの決まりで、後ろの内側の doc コメントでなく外側の doc コメントの行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '#[a(\n//! a\n' | place_case || exit 1
run_case deny "$r1:1: 読めない形(閉じない括弧)"$'\n'"$r1:1: 読めない形(項目でない字句 )" \
  'R904 閉じない属性の後ろの内側の doc コメントだけで終わるファイル(#[a(<改行>//! a)は、閉じない括弧の行と、項目の並びの終わりの決まりで、内側の doc コメントでなく最後の字句(属性の引数を開く括弧)の行に 読めない形(項目でない字句 )を出す' \
  run_with_root "$tree"

# 検査できない

place_tree || exit 1
run_unavailable_case '^driver-public-api: 根は 1 つだけ渡してください\(受け取った数: 2\)$' \
  'U1 根を 2 つ渡すと検査できない' bash "$script" "$tree" "$tree"

place_tree || exit 1
run_unavailable_case '^driver-public-api: 根が空です$' \
  'U2 空の根を渡すと検査できない' bash -c 'cd "$1" && bash "$2" ""' _ "$tree" "$script"

place_tree || exit 1
run_unavailable_case '^driver-public-api: 根 .*/missing に移れません$' \
  'U3 存在しない根を渡すと検査できない' bash "$script" "$work/missing"
report "driver-public-api: 根 $work/missing に移れません" "$(bash "$script" "$work/missing" 2>&1 >/dev/null)" \
  'U3b 存在しない根を渡すと、標準エラーには根に移れないことの 1 行だけを出す'

place_tree || exit 1
run_without_neighbor_case test-file-path.sh \
  'U4 隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

place_tree || exit 1
run_without_neighbor_case io-places.sh \
  'U5 隣の io-places.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

place_tree || exit 1
run_without_neighbor_case rust-lexical.sh \
  'U6 隣の rust-lexical.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

place_tree || exit 1
rm -rf "$infrastructure/tests" || exit 1
run_unavailable_case '^driver-public-api: io_places の行\(crates/infrastructure/tests/\)が根の下にありません$' \
  'U7 crates/infrastructure/tests/ の無い根では、io_places の行が根の下に無いことを出して検査できない' run_with_root "$tree"

place_tree || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^driver-public-api: .*走査に失敗' \
  'U8 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
copied_script="$(script_copy_with_row_of "$work/row-without-binder" Path)" || exit 1
run_unavailable_case '^driver-public-api: exposable_spellings の行\(Path\)が <綴り> <結ぶもの> の形ではありません$' \
  'U9 exposable_spellings に結ぶものの無い行(Path)があれば、その行を出して検査できない' bash "$copied_script" "$tree"

place_tree || exit 1
copied_script="$(script_copy_of "$work/two-binders" exposable_spellings \
  "$(printf '%s\n' "$exposable_rows" | sed 's/^fmt::Result std::fmt$/fmt::Result prelude/')")" || exit 1
run_unavailable_case '^driver-public-api: exposable_spellings の最初の段\(fmt\)に結ぶものが 2 つあります$' \
  'U10 exposable_spellings の fmt::Result の結ぶものを prelude にすると、最初の段 fmt に結ぶものが 2 つあるので検査できない' \
  bash "$copied_script" "$tree"

place_tree || exit 1
rm -f "$infrastructure/src/driver.rs" || exit 1
run_unavailable_case '^driver-public-api: io_places の行\(crates/infrastructure/src/driver\.rs\)が根の下にありません$' \
  'U11 crates/infrastructure/src/driver.rs の無い根では、io_places のファイルの行が根の下に無いことを出して検査できない' \
  run_with_root "$tree"

place_tree || exit 1
copied_script="$(script_copy_with_row_of "$work/row-with-unknown-binder" 'Foo bar')" || exit 1
run_unavailable_case '^driver-public-api: exposable_spellings の行\(Foo bar\)が <綴り> <結ぶもの> の形ではありません$' \
  'U12 exposable_spellings に結ぶもの(bar)が prelude・driver・:: を含むパスのどれでもない行(Foo bar)があれば、その行を出して検査できない' \
  bash "$copied_script" "$tree"

place_tree || exit 1
run_without_neighbor_case rust-tokens.sh \
  'U13 隣の rust-tokens.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

place_tree || exit 1
run_without_neighbor_case root-directory.sh \
  'U14 隣の root-directory.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

place_tree && place_control || exit 1
failing_sort_prefix="$(failing_program_path_prefix "$work" sort)" || exit 1
run_unavailable_case '^driver-public-api: 違反の行を並べ替えられませんでした$' \
  'U15 違反の行を並べ替える sort が落ちれば、違反の行があっても並べ替えられなかったことを出して検査できない' \
  env PATH="$failing_sort_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
copied_script="$(script_copy_of "$work/empty-io-places")" || exit 1
place_script_with_heredoc_body "$here/io-places.sh" io_places '' "$work/empty-io-places/io-places.sh" || exit 1
run_unavailable_case '^driver-public-api: io_places から照らす場所を 1 つも読めません$' \
  'U16 隣の io-places.sh の io_places が空なら、対照の違反を通さず、照らす場所を 1 つも読めないことを出して検査できない' \
  bash "$copied_script" "$tree"

place_tree || exit 1
copied_script="$(script_copy_of "$work/empty-exposable" exposable_spellings '')" || exit 1
run_unavailable_case '^driver-public-api: exposable_spellings から出してよい型を 1 つも読めません$' \
  'U17 exposable_spellings が空なら、driver の型を違反として出さず、出してよい型を 1 つも読めないことを出して検査できない' \
  bash "$copied_script" "$tree"

past_capacity_places_label='U18 P37 の写しを一時ファイルを書けなくして走らせると、対照の違反を通さず、隣の io-places.sh を読み込めないことを出して検査できない'
if here_string_readable_without_temp_files "$past_capacity_places"; then
  report_skipped_cases '一時ファイルを書けない bash で、繰り返した後の io_places の here-string が落ちる、が成り立たない' \
    "$past_capacity_places_label"
else
  place_tree && place_control || exit 1
  run_unavailable_case "^$(literal_ere_of "driver-public-api: $work/past-capacity-places/io-places.sh を読み込めません")\$" \
    "$past_capacity_places_label" run_with_unwritable_temp_files bash "$past_capacity_places_script" "$tree"
fi

long_name="$(printf '%19999s' '')"
long_name="${long_name// /a}"
past_capacity_rows="$exposable_rows"$'\n'"${long_name}x driver"$'\n'"${long_name}y driver"$'\n''fmt::Result prelude'
past_capacity_script="$(script_copy_of "$work/past-capacity" exposable_spellings "$past_capacity_rows")" || exit 1

place_tree || exit 1
run_unavailable_case '^driver-public-api: exposable_spellings の最初の段\(fmt\)に結ぶものが 2 つあります$' \
  'U19 exposable_spellings に 20000 字の名前の行 2 つと fmt::Result prelude を足し、読み終えた行がパイプの容量を超えても、最初の段 fmt に結ぶものが 2 つあるので検査できない' \
  bash "$past_capacity_script" "$tree"

past_capacity_label='U20 U19 の写しを一時ファイルを書けなくして走らせると、重複を見逃して通さず、最初の段 fmt に結ぶものが 2 つあるかを確かめられないことを出して検査できない'
past_capacity_premise=no
here_string_readable_without_temp_files "$past_capacity_rows" &&
  ! here_string_readable_without_temp_files "$past_capacity_rows$past_capacity_rows" && past_capacity_premise=yes
if [ "$past_capacity_premise" = no ]; then
  report_skipped_cases '一時ファイルを書けない bash で、足した後の exposable_spellings の here-string が通り、それを 2 つ並べた here-string が落ちる、が成り立たない' \
    "$past_capacity_label"
else
  place_tree || exit 1
  run_unavailable_case '^driver-public-api: exposable_spellings の最初の段\(fmt\)に結ぶものが 2 つあるかを確かめられません$' \
    "$past_capacity_label" run_with_unwritable_temp_files bash "$past_capacity_script" "$tree"
fi

place_tree || exit 1
run_without_neighbor_case listed-place.sh \
  'U21 隣の listed-place.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

# 走らせ方

place_tree && place_control || exit 1
run_case deny "$control_line" 'E1 根をカレントにして引数なしで呼ぶ(pre-push の呼び方)と、対照の 1 行を出す' run_in_root "$tree"

place_tree && place_control || exit 1
newline_tree="$tree"$'\n'
mv -- "$tree" "$newline_tree" || exit 1
place_tree || exit 1
run_case deny "$control_line" \
  'E2 名前が改行で終わる根(tree<改行>)を渡すと、改行の無い同じ名前の隣の根(tree)を読まずに、渡した根の対照の 1 行を出す' \
  run_with_root "$newline_tree"

# 見ない形

place_tree || exit 1
place_case <<<'pub extern crate std as stdlib;' || exit 1
run_case miss '' 'M3 pub extern crate std as stdlib; は見ない(folder-deps.sh が落とす)' run_with_root "$tree"

place_tree || exit 1
printf 'use std::{\n//! d\nfs};\n' | place_case || exit 1
run_case miss '' 'M13 use の { の先頭の内側の doc コメント(use std::{<改行>//! d<改行>fs};)は見ない' run_with_root "$tree"

place_tree || exit 1
printf 'enum E {\nV = {\n//! d\n1\n},\n}\n' | place_case || exit 1
run_case miss '' 'M14 enum のバリアントの判別値の = の後ろの { の先頭の内側の doc コメント(enum E {<改行>V = {<改行>//! d<改行>1<改行>},<改行>})は見ない' run_with_root "$tree"


place_tree || exit 1
place_case <<<'pub(in crate x) fn f() {}' || exit 1
run_case miss '' 'M23 可視性の括弧の中の、doc コメントでも属性でもない字句(pub(in crate x) fn f() {})は見ない' run_with_root "$tree"

place_tree || exit 1
place_case <<<'fn match() {}' || exit 1
run_case miss '' 'M28 名前の位置のキーワードの後ろの字句が名前の後ろの一覧に当たる形(fn match() {})は、キーワードを名前と読むので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'const X = 0;\nconst Y;\n' | place_case || exit 1
run_case miss '' 'M29 型の無い const(const X = 0;<改行>const Y;)は、名前の後ろの = と ; を一覧に当たる字句と読むので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'const X: u8 = (\n/// d\n1);\nstruct S([u8; (\n/// e\n1)]);\n' | place_case || exit 1
run_case miss '' 'M35 式の位置の括弧の中の外側の doc コメント(const X: u8 = (<改行>/// d<改行>1);<改行>struct S([u8; (<改行>/// e<改行>1)]);。rustc 1.97.0 は E0658 で拒む)は、式の括弧の種類を読まないので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'const X: bool = 1 < #[allow(unused)] 2 && 3 > 2;\n' | place_case || exit 1
run_case miss '' 'M37 const の = の後ろの比較の < の中の外側の属性(const X: bool = 1 < #[allow(unused)] 2 && 3 > 2;。rustc 1.97.0 は E0658 で拒む)は、= の後ろの外側の属性を出さないので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na: (u8, u8) = (1,\n/// d\n2),\nb: [u8; 2] = [1,\n/// e\n2],\n}\n' | place_case || exit 1
run_case miss '' 'M38 フィールドの既定の値の式の中の括弧の外側の doc コメント(struct S {<改行>a: (u8, u8) = (1,<改行>/// d<改行>2),<改行>b: [u8; 2] = [1,<改行>/// e<改行>2],<改行>}。rustc 1.97.0 は既定の値を E0658 で拒む)は、式の括弧の種類を読まないので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'struct S {\na: u8 = h::<Option<u8>, u8>(0) + [\n/// d\n1][0],\n}\n' | place_case || exit 1
run_case miss '' 'M39 型の引数の <…> の中に <…> を入れたフィールドの既定の値の式の後ろの配列の式の頭の外側の doc コメント(struct S {<改行>a: u8 = h::<Option<u8>, u8>(0) + [<改行>/// d<改行>1][0],<改行>}。rustc 1.97.0 は既定の値を E0658 で拒む)は、外の <…> の中の , で既定の値の式の区間を抜けずに、式の括弧の種類を読まないので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nconst K: u8 = #[allow(unused)] 0;\n}\n' | place_case || exit 1
run_case miss '' 'M42 fn の本体の中の const の = の後ろの外側の属性(fn f() {<改行>const K: u8 = #[allow(unused)] 0;<改行>})(rustc 1.97.0 は E0658 で拒む)は、見出しの = より後ろの外側の属性を出さないので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nextern\n#[allow(unused)]\n"C" fn k() {}\nunsafe extern\n#[allow(unused)]\n"C" {}\n}\n' | place_case || exit 1
run_case miss '' 'M44 fn の本体の中の、extern と ABI の文字列のあいだの外側の属性(fn f() {<改行>extern<改行>#[allow(unused)]<改行>"C" fn k() {}<改行>unsafe extern<改行>#[allow(unused)]<改行>"C" {}<改行>})(rustc 1.97.0 は拒む)は、ABI の文字列の前の属性を飛ばさず、ブロックの中の項目と読まないので見ない' run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const M2: u8 = (x as dyn A + Send);' | place_case || exit 1
run_case miss '' 'M47 as の後ろの + の境界を持つ型(const M2: u8 = (x as dyn A + Send);。rustc 1.97.0 は ambiguous + で拒む)は、as の後ろの型を + の前で終え、+ を二項の演算子と読むので見ない' run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'const M3: () = { fn g(x: u8 pub fn h() -> std::fs::File {}) {} };' | place_case || exit 1
run_case miss '' 'M48 ブロックの中の項目の見出しの中の、括弧の中の余分な字句(const M3: () = { fn g(x: u8 pub fn h() -> std::fs::File {}) {} };)は、ブロックの中の項目を見出しの終わりまで飛ばして見出しを読まないので見ない' run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'fn m4(y: (!, u8)) {}' | place_case || exit 1
run_case miss '' 'M49 rustc 1.97.0 が feature gate(E0658)で拒む、括弧の中の never 型(fn m4(y: (!, u8)) {})は、型の ! を戻り値の位置(-> !)と分けずに読むので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nmod m {\nconst n! {}\n}\n}\n' | place_case || exit 1
run_case miss '' 'M52 fn の本体の中の inline の mod の本体の、const の後ろのマクロの呼び出し(fn f() {<改行>mod m {<改行>const n! {}<改行>}<改行>})(rustc 1.97.0 は拒む)は、名前の付いた const の項目と読み、ブロックの中の項目の見出しを照らさないので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n#[derive(Debug,\n/// d\n)]\nstruct S;\n}\n' | place_case || exit 1
run_case miss '' 'M53 fn の本体の中の、属性の引数の括弧の中の閉じ括弧の直前の外側の doc コメント(fn f() {<改行>#[derive(Debug,<改行>/// d<改行>)]<改行>struct S;<改行>})(rustc 1.97.0 は外さずにコンパイルすると拒み、#[cfg(any())] で外した中と、引数を字句の木のまま受ける手続きマクロの属性では受ける)は、属性の引数の括弧の中を読まないので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\nlet _x = '\''static: { 1 };\nlet _y = '\''_: { 2 };\n}\n' | place_case || exit 1
run_case miss '' 'M55 fn の本体の中の、ブロックに付けた綴りが static と _ のラベル(fn f() {<改行>let _x = '\''static: { 1 };<改行>let _y = '\''_: { 2 };<改行>})(rustc 1.97.0 は拒む)は、where '\''static: {} の左辺と見分けないので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'fn f() {\n#[doc = concat #[a] !("a")]\nlet _x = 1;\n}\n' | place_case || exit 1
run_case miss '' 'M57 fn の本体の中の、属性の = の後ろの値の途中の外側の属性(fn f() {<改行>#[doc = concat #[a] !("a")]<改行>let _x = 1;<改行>})(rustc 1.97.0 は拒む)は、= の後ろの外側のものを閉じ括弧の直前だけで見るので見ない' run_with_root "$tree"

place_tree || exit 1
printf '#[a # b]\nfn g() {}\n#[a #]\nfn h() {}\n#[a = 1 # 2]\nfn i() {}\n' | place_case || exit 1
run_case miss '' 'M58 属性の中の、属性を始めない #(#[a # b]・#[a #]・#[a = 1 # 2]。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は、属性の中を字句ごとの決まりで読まないので見ない' run_with_root "$tree"

place_tree || exit 1
printf 'fn g() -> [u8; { S {\n#![allow(unused)]\na: 1 }.a }] { loop {} }\nfn h() -> [u8; { if match 1 { _ => true } {\n//! d\n} 1 }] { loop {} }\n' | place_case || exit 1
run_case miss '' 'M65 fn の本体と初期化式の読みの外(fn の戻り値の型の配列の長さのブロック)の、構造体の式の波括弧の先頭の内側の属性と、条件に match を含む if の本体の先頭の内側の doc コメント(fn g() -> [u8; { S {<改行>#![allow(unused)]<改行>a: 1 }.a }] { loop {} }・fn h() -> [u8; { if match 1 { _ => true } {<改行>//! d<改行>} 1 }] { loop {} }。rustc 1.97.0 は #[cfg(any())] で外した中でも拒む)は見ない。見出しを読む関数はその波括弧を構造体の式・if の本体と読むが、印を立てるのは fn の本体と初期化式を読むときだけ' run_with_root "$tree"

place_tree || exit 1
printf 'const E17: u8 = match x { 0 => #[allow(unused)] {} 1 => 2 };\n' | place_case || exit 1
run_case miss '' 'M66 #[cfg(any())] の外の、初期化式の match の腕の体の頭の外側の属性(const E17: u8 = match x { 0 => #[allow(unused)] {} 1 => 2 };。rustc 1.97.0 は feature gate(E0658)で拒み、#[cfg(any())] で外した mod の中では受ける)は、外した中の同じ形と見分けないので見ない' run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<'r#_>() {}
fn g(_x: &'r#_ ()) {}
RS
run_case miss '' "M67 生のライフタイムの 'r#_(pub fn f<'r#_>() {}<改行>fn g(_x: &'r#_ ()) {}。rustc 1.97.0 は #[cfg(any())] で外した中でも cannot be a raw lifetime で拒む)は、字句の綴りが _ で '_ と見分けないので見ない" run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<'_>() {}
pub fn g<'static>() {}
pub fn h<'r#static>() {}
RS
run_case miss '' "M68 型引数の並びの、ライフタイムの名前にできない '_・'static・'r#static(pub fn f<'_>() {}<改行>pub fn g<'static>() {}<改行>pub fn h<'r#static>() {}。rustc 1.97.0 は E0637・E0262 で拒み、#[cfg(any())] で外した中では受ける)は、ライフタイムは型引数を宣言せず、外した中の同じ形と見分けないので見ない" run_with_root "$tree"

place_tree || exit 1
place_case <<'RS' || exit 1
pub fn f<#[a # b] 'a>() {}
pub fn g<#[a(r#Self)] 'a>() {}
pub fn h(#[a('r#self, x"y", 1.0e)] _x: ()) {}
RS
run_case miss '' "M69 頭の外側の属性の中の、rustc 1.97.0 が #[cfg(any())] で外した中でも拒む字句(属性を始めない #・生の識別子にできない r#Self・生のライフタイムにできない 'r#self・知らない接頭辞の x\"y\"・指数の欠けた 1.0e。pub fn f<#[a # b] 'a>() {}<改行>pub fn g<#[a(r#Self)] 'a>() {}<改行>pub fn h(#[a('r#self, x\"y\", 1.0e)] _x: ()) {})は、項目の前の外側の属性の中(#[a(r#Self)] pub fn k() {})と同じに、属性の中の決まりだけが読むので見ない" run_with_root "$tree"

# 許可表の照合

report なし "$(unused_exposable_spellings_of)" \
  'C1 exposable_spellings のどの行も、外すとこのリポジトリの driver で、その綴りで終わる行が 1 行以上報告される'

exit "$cases_failed"
