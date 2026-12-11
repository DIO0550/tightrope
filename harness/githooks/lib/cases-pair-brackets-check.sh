#!/usr/bin/env bash
#
# ケースの木の置き方と、どの検査でも同じ入力・同じ期待になるケース(見出し「照らすファイル」の F1〜F9 と、見出し「読めない形」の
# U1〜U4 と、見出し「検査できない」の E1〜E7)を共有する。
# 共有するのは、`pair-brackets-check.sh` の `show_pair_brackets_check_violations` で照らす検査の判定表。
# `driver-public-api.sh` は `rust-tokens.sh` の `pair_brackets` で括弧を読むが、`show_pair_brackets_check_violations` を通さず、
# 隣の `io-places.sh` も読み込み、照らす場所を `io_places` で絞るので、その判定表は共有しない。
#
# 使い方: 判定表がこのファイルを source し、このファイルの関数の呼び出しに `|| exit 1` を付ける(このファイルを読み込めずに
# 関数が無いときも、判定表を 1 で終える)。大域変数 `tree`(ケースの木の根。`place_tree` が消して置き直す)は、source する前に
# 決め、source の後に変えない。それ以外は、呼び出す時点で、`cases-fixtures.sh`・`cases-allowlist.sh` の関数と、次の大域変数・
# 関数が揃っていればよい。
#   script          検査のスクリプトのパス
#   work            標準出力・標準エラーと、失敗するプログラムと、検査の写し(`run_without_neighbor_case` が置く)を置くディレクトリ
#   control_line    `place_control` が置く対照を報告する行(F3〜F8 の期待の違反の行に使う)
#   place_control   判定表が定義する、対照の 1 行を `$infrastructure/src/control.rs` に置く関数(F3〜F8・E2〜E7 が呼ぶ)
# このファイルは、読み込まれた時点で次の大域変数を決める。
#   infrastructure  木の infrastructure の crate のディレクトリ(`$tree/crates/infrastructure`)
#   r1              `place_case` が置く `$infrastructure/src/r1.rs` の、根からのパス(判定表と U1〜U4 の期待の違反の行に使う)
# 判定表は `place_tree`・`place_case`・`infrastructure`・`r1` を定義し直さない。
# 使う他の lib の関数は、`cases-fixtures.sh` の `place_file_under`・`failing_program_path_prefix` と、`cases-allowlist.sh` の
# `run_case`・`run_unavailable_case`・`run_with_root`・`run_in_root`・`run_without_neighbor_case` と、`pair-brackets-check.sh` の
# `show_pair_brackets_check_violations`(F9 が読み込んで呼ぶ)。
#
# F3 は根をカレントにして引数なしで呼ぶ(`run_in_root`)。F9 は検査のスクリプトを通さず、`pair-brackets-check.sh` を相対パスで
# 読み込んでから根へ移り、根を省いて `show_pair_brackets_check_violations` を呼ぶ(`run_lib_sourced_relatively_in_root`)。ほかの
# F は根を引数に渡す(`run_with_root`)。
# E1〜E7 の理由の照らし方は `cases-allowlist.sh` の `run_unavailable_case`。E4〜E7 は `run_without_neighbor_case` で呼ぶ
# (除くのは `test-file-path.sh`・`rust-lexical.sh`・`rust-tokens.sh`・`pair-brackets-check.sh`)。
#
# 使う側は、このファイルを source する判定表(このファイルの名前で grep して引く)。

infrastructure="$tree/crates/infrastructure"
r1='crates/infrastructure/src/r1.rs'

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

# 見出し「照らすファイル」の F1〜F9 を走らせる。違反の 1 行は、ファイルの 1 行目に置くと、その行に報告の文を 1 件だけ出すもの
# にする(F9 は使わない)。
#
# 戻り値: ケースが食い違っても 0。ケースの木・対照・ファイル・シンボリックリンクを置けなければ、残りのケースを走らせずに
# 判定表ごと 1 で終える
#
# $1 違反の 1 行
# $2 その行を報告する文(`<ファイル>:<行>: ` の後ろ)
run_pair_brackets_checked_files_cases() {
  local violation="$1" message="$2"

  place_tree || exit 1
  mkdir -p "$infrastructure/src/r1" || exit 1
  printf '%s\n' "$violation" >"$infrastructure/src/r1/tests.rs" || exit 1
  printf '%s\n' "$violation" >"$infrastructure/tests/r1.rs" || exit 1
  run_case deny "crates/infrastructure/src/r1/tests.rs:1: $message"$'\n'"crates/infrastructure/tests/r1.rs:1: $message" \
    'F1 単体テスト(src/r1/tests.rs)と結合テスト(tests/r1.rs)の違反も出す' run_with_root "$tree"

  place_tree || exit 1
  mkdir -p "$tree/crates/added/src" || exit 1
  printf '%s\n' "$violation" >"$tree/crates/added/src/lib.rs" || exit 1
  run_case deny "crates/added/src/lib.rs:1: $message" \
    'F2 実物の workspace に無い名前の crate(crates/added/src)の違反も出す' run_with_root "$tree"

  place_tree && place_control || exit 1
  run_case deny "$control_line" 'F3 引数なしで呼ぶと、カレントディレクトリを根として検査する' run_in_root "$tree"

  place_tree && place_control || exit 1
  mkdir -p "$infrastructure/tests/fixtures/project/src" || exit 1
  printf '%s\n' "$violation" >"$infrastructure/tests/fixtures/sample.rs" || exit 1
  printf '%s\n' "$violation" >"$infrastructure/tests/fixtures/project/src/lib.rs" || exit 1
  run_case deny "$control_line" \
    'F4 crate の tests/fixtures の下(fixtures/sample.rs・fixtures/project/src/lib.rs)は照らさず、対照の 1 行だけを出す' \
    run_with_root "$tree"

  place_tree && place_control || exit 1
  mkdir -p "$tree/src" || exit 1
  printf '%s\n' "$violation" >"$tree/outside.rs" || exit 1
  printf '%s\n' "$violation" >"$tree/src/lib.rs" || exit 1
  printf '%s\n' "$violation" >"$infrastructure/src/sample.rs.txt" || exit 1
  printf '%s\n' "$violation" >"$infrastructure/README.md" || exit 1
  run_case deny "$control_line" \
    'F5 <根>/crates の外の .rs(outside.rs・src/lib.rs)と .rs 以外のファイル(.rs.txt・.md)は照らさず、対照の 1 行だけを出す' \
    run_with_root "$tree"

  place_tree && place_control || exit 1
  printf '%s\n' "$violation" >"$tree/linked.rs" || exit 1
  ln -s "$tree/linked.rs" "$infrastructure/src/linked.rs" || exit 1
  run_case deny "$control_line" \
    'F6 crates の下のシンボリックリンク(src/linked.rs)の先は照らさず、対照の 1 行だけを出す' run_with_root "$tree"

  place_tree && place_control || exit 1
  printf '%s\n' "$violation" >"$infrastructure/tests/fixtures/main.rs" || exit 1
  printf '%s\n' "$violation" >"$infrastructure/tests/fixtures/mod.rs" || exit 1
  run_case deny "$control_line" \
    'F7 tests/fixtures の直下の main.rs と mod.rs も tests/fixtures の下として照らさず(この 2 つは folder-deps.sh が別に落とす)、対照の 1 行だけを出す' \
    run_with_root "$tree"

  place_tree && place_control || exit 1
  printf "const C: char = '';\n" >"$infrastructure/tests/fixtures/sample.rs" || exit 1
  run_case deny "$control_line" \
    "F8 crate の tests/fixtures の下(fixtures/sample.rs)は字句に分けず、読めない ' も出さずに対照の 1 行だけを出す" run_with_root "$tree"

  run_pair_brackets_relative_sourcing_case
}

# 検査のスクリプト(`script`)と同じディレクトリの `pair-brackets-check.sh` を、そのディレクトリをカレントにして相対パスで
# 読み込み、根へ移って、根を省いて `show_pair_brackets_check_violations` を呼ぶ。見出しは `照らしたファイル`、使う側の awk は
# 照らしたファイルごとに 1 行目へ `照らした` を報告するもの。読み込めない・根へ移れないときは 1 を返す。
#
# $1 workspace の根
run_lib_sourced_relatively_in_root() {
  (
    CDPATH= cd -- "$(dirname -- "$script")" || exit 1
    . ./pair-brackets-check.sh || exit 1
    CDPATH= cd -- "$1" || exit 1
    show_pair_brackets_check_violations relatively-sourced '照らしたファイル' 'function check_tokens() { report(1, "照らした") }'
  )
}

# 見出し「照らすファイル」の F9 を走らせる。判定の見出しは、判定表の `heading` に代えて `run_lib_sourced_relatively_in_root` の
# 見出しで照らす。
#
# 戻り値: ケースが食い違っても 0。ケースの木を置けなければ、判定表ごと 1 で終える
run_pair_brackets_relative_sourcing_case() {
  local heading='^照らしたファイル$'

  place_tree || exit 1
  run_case deny 'crates/infrastructure/src/lib.rs:1: 照らした' \
    'F9 pair-brackets-check.sh を相対パスで読み込んでから根へ移り、根を省いて呼ぶと、移った先を根として照らす' \
    run_lib_sourced_relatively_in_root "$tree"
}

# 見出し「読めない形」の U1〜U4 を走らせる。
#
# 戻り値: ケースが食い違っても 0。ケースの木か形を置けなければ、残りのケースを走らせずに判定表ごと 1 で終える
run_pair_brackets_unreadable_cases() {
  place_tree || exit 1
  place_case <<'RS' || exit 1
const S: &str = "x;
fn f() {}
RS
  run_case deny "$r1:2: 読めない形(閉じない文字列かコメント)" \
    'U1 閉じない文字列は、ファイルの最後の行に 読めない形(閉じない文字列かコメント)を出す' run_with_root "$tree"

  place_tree || exit 1
  printf 'fn a() {}\n}\n' | place_case || exit 1
  run_case deny "$r1:2: 読めない形(余分な閉じ括弧)" \
    'U2 余分な } は、その行に 読めない形(余分な閉じ括弧)を出す' run_with_root "$tree"

  place_tree || exit 1
  place_case <<'RS' || exit 1
fn a() {
    if b {
        c();
RS
  run_case deny "$r1:1: 読めない形(閉じない括弧)" \
    'U3 閉じない { は、閉じていない開き括弧のうち一番外側のものの行に 読めない形(閉じない括弧)を出す' run_with_root "$tree"

  place_tree || exit 1
  printf "fn a() {}\nconst C: char = '';\n" | place_case || exit 1
  run_case deny "$r1:2: 読めない形(文字)" \
    "U4 文字にもライフタイムにも読めない ' は、その行に 読めない形(文字)を出す" run_with_root "$tree"
}

# 見出し「検査できない」の E1〜E7 を走らせる。
#
# 戻り値: ケースが食い違っても 0。ケースの木・対照・失敗するプログラム・検査の写しを置けない・除くファイルを消せなければ、
# 残りのケースを走らせずに判定表ごと 1 で終える
run_pair_brackets_unavailable_cases() {
  local check_name failing_awk_prefix failing_sort_prefix
  check_name="$(basename -- "$script" .sh)"

  place_tree || exit 1
  rm -rf "$tree/crates" || exit 1
  run_unavailable_case "^$check_name: .*crates はディレクトリではありません" 'E1 <根>/crates が無ければ検査できない' \
    run_with_root "$tree"

  place_tree && place_control || exit 1
  failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
  run_unavailable_case "^$check_name: .*走査に失敗" \
    'E2 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

  place_tree && place_control || exit 1
  failing_sort_prefix="$(failing_program_path_prefix "$work" sort)" || exit 1
  run_unavailable_case "^$check_name: .*走査に失敗" \
    'E3 sort が落ちれば、違反の行があっても走査に失敗したことを出して検査できない' \
    env PATH="$failing_sort_prefix$PATH" bash "$script" "$tree"

  place_tree && place_control || exit 1
  run_without_neighbor_case test-file-path.sh \
    'E4 隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

  place_tree && place_control || exit 1
  run_without_neighbor_case rust-lexical.sh \
    'E5 隣の rust-lexical.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

  place_tree && place_control || exit 1
  run_without_neighbor_case rust-tokens.sh \
    'E6 隣の rust-tokens.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

  place_tree && place_control || exit 1
  run_without_neighbor_case pair-brackets-check.sh \
    'E7 隣の pair-brackets-check.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1
}
