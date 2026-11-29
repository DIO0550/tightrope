#!/usr/bin/env bash
#
# clippy を、外から渡された rustc のラッパ・cargo の別名・rustflags・`CARGO` からだけ切り離して走らせる(`[env]`・PATH は切り離さない)。
# 検査の clippy(`rust-checks.sh` と `io-outside-driver.sh`)が同じ切り離し方で走るよう、ここにだけ置く。
#
# 使い方: bash harness/githooks/lib/isolated-clippy.sh <cargo clippy に渡す引数…>
# カレントディレクトリで `cargo-clippy clippy <引数…>` を走らせる。終了コードは cargo-clippy のもの(PATH に無ければ 127)。
# `CLIPPY_CONF_DIR` は触らない。どの clippy.toml で照らすかは呼ぶ側が決める。
#
# 塞ぐ入口と、塞ぎ方
# - rustflags: `CARGO_ENCODED_RUSTFLAGS` を空にする。stable の cargo はこの変数があると(空でも)ほかの rustflags の入口
#   (`RUSTFLAGS`・`CARGO_BUILD_RUSTFLAGS`・`CARGO_TARGET_<triple>_RUSTFLAGS`・設定ファイルの `build.rustflags` /
#   `target.*.rustflags`・`--config`)を読まないので、`-A` / `--cap-lints` で workspace の lints の deny が外れない。
#   手元の rustflags(リンカの指定など)も、検査の clippy の中では効かない
# - rustc のラッパ(`RUSTC_WRAPPER`・`CARGO_BUILD_RUSTC_WRAPPER`・設定ファイルの `build.rustc-wrapper`): `RUSTC_WRAPPER` を
#   空にする。cargo は `RUSTC_WRAPPER` をほかの 2 つより先に読み、空ならラッパを挟まない。sccache などの出力を変えない
#   ラッパも外れる
# - clippy の別名(設定ファイルの `[alias] clippy`・`CARGO_ALIAS_CLIPPY`): `cargo clippy` を通さず、`cargo-clippy` を直に呼ぶ
# - `CARGO`: 外す。`cargo-clippy` は `CARGO` があればそれを cargo として起動し、無ければ PATH の `cargo` を起動する
#
# 塞がなくてよい入口
# - rustc の workspace のラッパ(`RUSTC_WORKSPACE_WRAPPER`・`CARGO_BUILD_RUSTC_WORKSPACE_WRAPPER`・設定ファイルの
#   `build.rustc-workspace-wrapper`): `cargo-clippy` が `RUSTC_WORKSPACE_WRAPPER` を clippy-driver で上書きする
# - 環境変数の `CLIPPY_ARGS`: `cargo-clippy` が上書きする
# - check の別名(設定ファイルの `[alias] check`・`CARGO_ALIAS_CHECK`): cargo は組み込みのコマンドと同じ名前の別名を無視する
# - rustc の差し替え(`RUSTC`・`CARGO_BUILD_RUSTC`・設定ファイルの `build.rustc`): clippy-driver は、名前が `rustc` なら
#   起動せずに捨て、別の名前なら入力のファイルと読んで落ちる
#
# 見ない形
# - 設定ファイルの `[env]` で force した `CLIPPY_ARGS` / `CLIPPY_CONF_DIR`(呼ぶ側と `cargo-clippy` が渡した値を上書きする)と、
#   force していない `CLIPPY_CONF_DIR`(呼ぶ側が `CLIPPY_CONF_DIR` を渡さないときに効く)
# - 同じ target に残った、ラッパを挟んで同じ引数で走らせた clippy の結果(cargo はラッパが変わっても照らし直さない)
# - PATH の差し替え(`cargo`・`cargo-clippy`・clippy-driver・rustc そのもの)
# - toolchain ファイル(`rust-toolchain.toml` の `[toolchain]` の `path` / `channel`)による道具の差し替え(rustup の
#   `cargo-clippy` は、指された toolchain の `cargo-clippy` を起動する)

exec env -u CARGO CARGO_ENCODED_RUSTFLAGS= RUSTC_WRAPPER= cargo-clippy clippy "$@"
