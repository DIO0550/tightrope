# shellcheck shell=bash
#
# 単体テストのファイルか(`rules/testing.md`「段をまたぐテストと単体のテストを分ける」)を <根> からの相対パスで
# 決める awk の関数 `is_test_file_path(path)` と、<根> の下の `*.rs` を awk へ渡す走査 `awk_rs_files_under`。
# テストのファイルは、名前がちょうど `tests.rs` のファイルと、`tests/` の下。
# crate の結合テストの置き場 `tests/fixtures/` の下かは、根からのパス(`crates/…`)に当てる拡張正規表現
# `crate_fixtures_pattern` と、それで照らす awk の関数 `is_crate_fixtures_path(path)` で決める。
#
# 使う側: test-placement.sh(テストを置いてよい場所)/ test-file-length.sh(行数を測る場所)/ driver-public-api.sh(公開 API を
# 照らさないファイルと、`#[cfg(test)]` を求める mod。呼ぶのは `is_test_file_path`)/ lint-level-attributes.sh と macro-rules.sh と
# cargo-config-keys.sh(`test_file_path_awk` を丸ごと連結して渡し、呼ぶのは `relative_path_of` だけ)/ folder-deps.sh
# (`test_file_path_awk` を丸ごと連結して渡し、呼ぶのは `relative_path_of` と `is_crate_fixtures_path`。`crate_fixtures_pattern`
# から、シンボリックリンクのパスを照らす式と、置き場の直下の `main.rs`・`mod.rs` の式も組む)/ chained-conditions.sh と
# nested-value-if.sh(`test_file_path_awk` を丸ごと連結して渡し、呼ぶのは `is_crate_fixtures_path`)。driver-public-api.sh・
# chained-conditions.sh・nested-value-if.sh の `relative_path_of` は、3 つが連結する `rust-tokens.sh` の `rust_token_check_awk` が
# 呼ぶ。どれも source する。
# cargo-config-keys.sh 以外は `awk_rs_files_under <根> <-v の引数> "$test_file_path_awk"'<プログラム>'` で走らせ、ファイル
# ごとに何を見るかだけを書く(`io-places.sh`・`rust-lexical.sh` の awk を使う側は、それを <プログラム> の前に連結する。`rust-tokens.sh` の awk の連結の順は `rust-tokens.sh` の冒頭の約束)。cargo-config-keys.sh は `*.rs` ではなく `.cargo/config*` を読むので、find を自前で持つ。
#
# Why(`is_test_file_path` の 1 つの一覧を test-placement.sh・test-file-length.sh・driver-public-api.sh の 3 つの検査で
# 使い回す。`rules/coding.md`「同じ一覧を、安全な倒れ方が違う 2 箇所で使い回さない」から外れる):
# - 一覧から漏れる向き(テストのファイルをテストと読まない)は、行数を測らない漏れでも置き場所の検査がその `#[test]` を
#   落とすので止まる。driver-public-api.sh は漏れたファイルを照らす側(誤検知)に倒れる
# - 一覧を広げる向きは、置き場所の検査を緩め、driver-public-api.sh が照らすファイルを減らす。それでも driver-public-api.sh
#   は、テストのパスに当たる mod(外側の inline の mod の段を含めて決める)に `#[cfg(test)]` を求めるので、照らさない
#   ファイルは test のビルドにしか入らない
# - 広げるときは置き場所の側で決める
# Why(`crate_fixtures_pattern` を folder-deps.sh と chained-conditions.sh と nested-value-if.sh で使い回す): どれもその下を
# 照らさないのに使い、式を広げても狭めても 3 つの検査は同じ向き(広げると見逃し、狭めると照らすファイルが増える)に倒れる。式を直す先は
# 「crate の結合テストが入力に使うファイルの置き場はどこか」の 1 つしかない。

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
# <根> からの相対パスにする。終了コードは走査(find と awk)のもの。
#
# Why(<根> へ移ってから相対パスで探す): 絶対パスで見ると、<根> の上に `tests/` があるだけで根の中の全部が
# テストのファイルになる。
# Why(`CDPATH=` で cd する): CDPATH が設定されていると、相対パスの cd が移動先を標準出力へ書き、走査の結果に混ざる。
#
# $1 <根>
# $2 以降 awk へ渡す引数(`-v` とプログラム)
awk_rs_files_under() {
  local root="$1"
  shift
  (CDPATH= cd -- "$root" && find . -type f -name '*.rs' -exec awk "$@" {} +)
}
