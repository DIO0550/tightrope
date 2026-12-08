#!/usr/bin/env bash
#
# `rust-tokens.sh` の `pair_brackets` で括弧を読み、隣の lib として `test-file-path.sh`・`rust-lexical.sh`・`rust-tokens.sh` を
# 読み込む検査の判定表が共有する、ケースの木の置き方と、どの検査でも同じ入力・同じ期待になるケース(見出し「読めない形」の
# U1〜U4 と、見出し「検査できない」の E1〜E6)。
#
# 使い方: 判定表が `cases-report.sh`・`cases-fixtures.sh`・`cases-allowlist.sh` を source した後に source し、このファイルの
# 関数の呼び出しに `|| exit 1` を付ける(判定表は `set -e` を持たないので、このファイルを読み込めずに関数が無くても、
# 呼び出しが落ちた後の行へ進む)。次の大域変数と関数を前提にする。
#   script          検査のスクリプトのパス
#   work            標準出力・標準エラーと、失敗するプログラム・検査の写しを置くディレクトリ
#   tree            ケースの木の根(`place_tree` が消して置き直す)
#   infrastructure  木の infrastructure の crate のディレクトリ(`$tree/crates/infrastructure`)
#   r1              `place_case` が置く `$infrastructure/src/r1.rs` の、根からのパス(U1〜U4 の期待の違反の行に使う)
#   place_control   判定表が定義する、対照の 1 行を `$infrastructure/src/control.rs` に置く関数(E2〜E6 が呼ぶ)
# 使う他の lib の関数は、`cases-fixtures.sh` の `place_file_under`・`failing_program_path_prefix` と、`cases-allowlist.sh` の
# `run_case`・`run_unavailable_case`・`run_with_root`・`script_copy_of`。
#
# U1〜U4 と E1 は根を引数に渡す `run_with_root` で検査を走らせる。E2 は失敗する awk を、E3 は失敗する sort を PATH の先頭に
# 置いて検査を走らせ、E4〜E6 は隣の lib を 1 つ消した検査の写し(`script_copy_of`)を走らせる。
# E1〜E6 は、検査できなかったこと(判定 unavailable)に加えて、検査できなかった理由が標準エラーに出るかまで照らす
# (`cases-allowlist.sh` の `run_unavailable_case`)。理由の行の接頭辞は、`script` の名前から `.sh` を除いたものに `: ` を
# 続けたもの。
#
# 使う側は、このファイルを source する判定表(このファイルの名前で grep して引く)。どの判定表が使うかは持たない。

# 前のケースの木を消し、`control` と `r1` のモジュールを宣言するだけの `lib.rs` と、空の `tests/fixtures` を持つ
# infrastructure を置く。
place_tree() {
  rm -rf "$tree" || return 1
  mkdir -p "$infrastructure/src" "$infrastructure/tests/fixtures" || return 1
  printf 'pub mod control;\npub mod r1;\n' >"$infrastructure/src/lib.rs"
}

# `r1.rs` を置く。中身は標準入力から読んだもの。
place_case() {
  place_file_under "$infrastructure/src" r1.rs
}

# 見出し「読めない形」の U1〜U4 を走らせる。
#
# 戻り値: ケースの木か形を置けなければ、残りのケースを走らせずに 1。置けたら、ケースが食い違っても 0
run_pair_brackets_unreadable_cases() {
  place_tree || return 1
  place_case <<'RS' || return 1
const S: &str = "x;
fn f() {}
RS
  run_case deny "$r1:2: 読めない形(閉じない文字列かコメント)" \
    'U1 閉じない文字列は、ファイルの最後の行に 読めない形(閉じない文字列かコメント)を出す' run_with_root "$tree"

  place_tree || return 1
  printf 'fn a() {}\n}\n' | place_case || return 1
  run_case deny "$r1:2: 読めない形(余分な閉じ括弧)" \
    'U2 余分な } は、その行に 読めない形(余分な閉じ括弧)を出す' run_with_root "$tree"

  place_tree || return 1
  place_case <<'RS' || return 1
fn a() {
    if b {
        c();
RS
  run_case deny "$r1:1: 読めない形(閉じない括弧)" \
    'U3 閉じない { は、閉じていない開き括弧のうち一番外側のものの行に 読めない形(閉じない括弧)を出す' run_with_root "$tree"

  place_tree || return 1
  printf "fn a() {}\nconst C: char = '';\n" | place_case || return 1
  run_case deny "$r1:2: 読めない形(文字)" \
    "U4 文字にもライフタイムにも読めない ' は、その行に 読めない形(文字)を出す" run_with_root "$tree"
}

# 見出し「検査できない」の E1〜E6 を走らせる。
#
# 戻り値: ケースの木・対照・失敗するプログラム・検査の写しを置けなければ、残りのケースを走らせずに 1。置けたら、ケースが食い違っても 0
run_pair_brackets_unavailable_cases() {
  local check_name failing_awk_prefix failing_sort_prefix copied_script
  check_name="$(basename -- "$script" .sh)"

  place_tree || return 1
  rm -rf "$tree/crates" || return 1
  run_unavailable_case "^$check_name: .*crates はディレクトリではありません" 'E1 <根>/crates が無ければ検査できない' \
    run_with_root "$tree"

  place_tree && place_control || return 1
  failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || return 1
  run_unavailable_case "^$check_name: .*走査に失敗" \
    'E2 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

  place_tree && place_control || return 1
  failing_sort_prefix="$(failing_program_path_prefix "$work" sort)" || return 1
  run_unavailable_case "^$check_name: .*走査に失敗" \
    'E3 sort が落ちれば、違反の行があっても走査に失敗したことを出して検査できない' \
    env PATH="$failing_sort_prefix$PATH" bash "$script" "$tree"

  place_tree && place_control || return 1
  copied_script="$(script_copy_of "$work/no-test-file-path")" || return 1
  rm -f "$work/no-test-file-path/test-file-path.sh" || return 1
  run_unavailable_case "^$check_name: .*test-file-path\\.sh を読み込めません" \
    'E4 隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない' bash "$copied_script" "$tree"

  place_tree && place_control || return 1
  copied_script="$(script_copy_of "$work/no-rust-lexical")" || return 1
  rm -f "$work/no-rust-lexical/rust-lexical.sh" || return 1
  run_unavailable_case "^$check_name: .*rust-lexical\\.sh を読み込めません" \
    'E5 隣の rust-lexical.sh を読み込めなければ、そのことを出して検査できない' bash "$copied_script" "$tree"

  place_tree && place_control || return 1
  copied_script="$(script_copy_of "$work/no-rust-tokens")" || return 1
  rm -f "$work/no-rust-tokens/rust-tokens.sh" || return 1
  run_unavailable_case "^$check_name: .*rust-tokens\\.sh を読み込めません" \
    'E6 隣の rust-tokens.sh を読み込めなければ、そのことを出して検査できない' bash "$copied_script" "$tree"
}
