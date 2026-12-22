# shellcheck shell=bash
#
# 単体テストのファイルか(`rules/testing.md`「段をまたぐテストと単体のテストを分ける」)を <根> からの相対パスで
# 決める awk の関数 `is_test_file_path(path)` と、<根> の下の `*.rs` を awk へ渡す走査 `awk_rs_files_under`。
# テストのファイルは、名前がちょうど `tests.rs` のファイルと、`tests/` の下。
# crate の結合テストの置き場 `tests/fixtures/` の下かは、根からのパス(`crates/…`)に当てる拡張正規表現
# `crate_fixtures_pattern` と、それで照らす awk の関数 `is_crate_fixtures_path(path)` で決める。
#
# `awk_rs_files_under` で走らせる使う側は `awk_rs_files_under <根> <-v の引数> "$test_file_path_awk"'<プログラム>'` の形で、
# ファイルごとに何を見るかだけを書く(`listed-place.sh`・`rust-lexical.sh` の awk を使う側は、それを <プログラム> の前に連結する。
# `rust-tokens.sh` の awk の連結の順は `rust-tokens.sh` の冒頭の約束)。`relative_path_of` は `rust-tokens.sh` の
# `rust_token_check_awk` も呼ぶ(それを連結する使う側は `rust-tokens.sh` の冒頭)。
#
# 使う側(どれも source し、`test_file_path_awk` を丸ごと連結して渡す)
# - test-placement.sh: `awk_rs_files_under` で走らせ、`relative_path_of` と `is_test_file_path` でテストを置いてよい場所を
#   決める。`is_test_file_path` の一覧から漏れたテストのファイルの `#[test]` を落とす(落とす側へ倒れる)。一覧を広げると
#   置いてよい場所が広がって緩むので、広げるかはこの検査の側で決める
# - test-file-length.sh: `awk_rs_files_under` で走らせ、`relative_path_of` と `is_test_file_path` で行数を測るファイルを
#   決める。`is_test_file_path` の一覧から漏れたテストのファイルは測らず見逃しへ倒れるが、その `#[test]` を
#   test-placement.sh が落とすので止まる。一覧を広げると測るファイルが増える
# - driver-public-api.sh: `awk_rs_files_under` で走らせ、`is_test_file_path` で、公開 API を照らさないファイルと、
#   `#[cfg(test)]` を求める mod を決める。`is_test_file_path` の一覧から漏れたファイルを照らし、誤検知へ倒れる。一覧を
#   広げると照らすファイルが減るが、テストのパスに当たる mod(外側の inline の mod の段を含めて決める)に `#[cfg(test)]` を
#   求めるので、照らさないファイルは test のビルドにしか入らない
# - lint-level-attributes.sh: `awk_rs_files_under` で走らせ、呼ぶのは `relative_path_of` だけ
# - comment-style.sh: `awk_rs_files_under` で走らせ、呼ぶのは `relative_path_of` だけ。根は `crates` と限らないので、`fixtures/` の
#   下かは自分の式で決める
# - macro-rules.sh: `awk_rs_files_under` で走らせ、呼ぶのは `relative_path_of` だけ
# - cargo-config-keys.sh: 呼ぶのは `relative_path_of` だけ。`*.rs` ではなく `.cargo/config*` を読むので、
#   `awk_rs_files_under` を使わずに find を自前で持つ
# - folder-deps.sh: `awk_rs_files_under` で走らせ、呼ぶのは `relative_path_of` と `is_crate_fixtures_path`。
#   `crate_fixtures_pattern` から、シンボリックリンクのパスを照らす式と、置き場の直下の `main.rs`・`mod.rs` の式も組む
# - pair-brackets-check.sh: `awk_rs_files_under` で走らせ、呼ぶのは `is_crate_fixtures_path`(照らすファイルを決める
#   `is_checked_file` の中)
# - test-file-path-cases.sh: `awk_rs_files_under` の判定表。直に呼んで走らせ、連結した awk の関数はどれも呼ばない
#
# 読み込むと、`awk_rs_files_under` が使う隣の `root-directory.sh` も読み込む。この lib の置き場への `cd` に失敗したら、
# 読み込まずに 1 を返す。読み込めなければ、そのパスを `<パス> を読み込めません` で標準エラーへ出して 1 を返す。この行は
# `<検査の名前>: ` の頭を持たない(頭の付いた理由の行は、1 を受けた読み込む側が続けて出す)。
#
# Why(`is_test_file_path` の 1 つの一覧を、一覧から漏れたときと広げたときの倒れ方が違う使う側で使い回す。`rules/coding.md`
# 「同じ一覧を、安全な倒れ方が違う 2 箇所で使い回さない」から外れる): 倒れ方は使う側ごとに違う(上の一覧の項)が、漏れて
# 見逃す向きは別の使う側が止め、広げて照らさなくなるファイルは test のビルドにしか入らない。広げるかは、広げると緩む使う側で
# 決める(上の一覧の項)。
# Why(`crate_fixtures_pattern` を使い回す): `is_crate_fixtures_path` を呼ぶ使う側(上の一覧の項)はどれも、当たるファイルを
# 照らさないのに使い、式を広げると見逃しへ倒れ、狭めると照らすファイルが増える。式を直す先は「crate の結合テストが入力に
# 使うファイルの置き場はどこか」の 1 つしかない。

test_file_path_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || return 1
. "$test_file_path_dir/root-directory.sh" ||
  { printf '%s を読み込めません\n' "$test_file_path_dir/root-directory.sh" >&2; return 1; }

crate_fixtures_pattern='^crates/[^/]+/tests/fixtures/'

test_file_path_awk='
function relative_path_of(filename) {
  sub(/^\.\//, "", filename)
  return filename
}
function is_test_file_path(path) {
  return path ~ /(^|\/)tests\.rs$/ || path ~ /(^|\/)tests\//
}
function is_crate_fixtures_path(path) {
  return path ~ "'"$crate_fixtures_pattern"'"
}
'

# <根> の下の `*.rs` をすべて awk へ渡す。awk の FILENAME は `./` 始まりで、`relative_path_of(FILENAME)` が
# <根> からの相対パスにする。<根> へは `root-directory.sh` の `with_root_as_cwd` で移る。awk へ渡す引数(`-v` の値と
# プログラム)は `{}` を含んでよい。`*.rs` が 1 つも無ければ awk を走らせない(BEGIN・END も走らず、標準入力も読まない)。
# 終了コードは、<根> へ移れなければ cd のもの、移れたら走査(find・xargs・awk)のもの(`awk_rs_files_in_cwd`)。
#
# Why(<根> へ移ってから相対パスで探す): 絶対パスで見ると、<根> の上に `tests/` があるだけで根の中の全部が
# テストのファイルになる。
#
# $1 <根>
# $2 以降 awk へ渡す引数(`-v` とプログラム)
awk_rs_files_under() {
  local root="$1"
  shift
  with_root_as_cwd "$root" awk_rs_files_in_cwd "$@"
}

# カレントディレクトリの下の `*.rs` を、`./` 始まりのパスで find から xargs へ NUL 区切りで渡し、xargs が走らせる sh で
# awk を exec して読む。sh は、xargs が足したファイルの引数が 1 つも無ければ awk を走らせずに 0 で終わる(空の入力でも
# 1 回走らせる xargs で、`*.rs` が 1 つも無いとき)。終了コードは、find が 0 以外で終わればその値(呼ぶ側が pipefail を
# 立てていなくても)、それ以外は xargs のもの(awk が 0 以外で終われば 0 以外)。
#
# $@ awk へ渡す引数(`-v` とプログラム)
awk_rs_files_in_cwd() {
  find . -type f -name '*.rs' -print0 |
    xargs -0 sh -c 'awk_argument_count=$1; shift; [ "$#" -gt "$awk_argument_count" ] || exit 0; exec awk "$@"' \
      awk_rs_files_in_cwd "$#" "$@"
  local find_status="${PIPESTATUS[0]}" xargs_status="${PIPESTATUS[1]}"
  if [ "$find_status" -ne 0 ]; then
    return "$find_status"
  fi
  return "$xargs_status"
}
