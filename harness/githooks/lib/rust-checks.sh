#!/usr/bin/env bash
#
# cargo の検査を 1 つ、Cargo.lock の外から依存を解決しない引数で走らせる。commit 前の検査
# (`harness/githooks/pre-commit`)・push 前の検査(`harness/githooks/pre-push`)・CI の check ジョブ
# (`.github/workflows/rust.yml`)・編集後のフック(`.claude/hooks/post-edit-rust.sh`)が同じ引数で走るよう、
# 検査ごとの cargo の引数はここ(下の `case`)にだけ置く。`cargo-clippy` の起動と、検査の clippy で共通に切り離す
# 環境変数は `isolated-clippy.sh` が持つ。clippy の出力を場所でふるい分ける `io-outside-driver.sh` は、cargo の終了コードと
# 出力をそのまま返すこのファイルを通せないので、cargo の引数を自分で持つ。
#
# 使い方: bash harness/githooks/lib/rust-checks.sh <fmt|clippy|doc|test>
# カレントディレクトリのクレートで走る。終了コードは cargo のもの。検査の名前が無い・知らない名前なら exit 2。
#
# clippy / doc / test は `--locked` で走る(理由と落ちたときの直し方は harness/deps/README.md「lock の外で解決しない」)。
# cargo の標準エラーに `--locked was passed to prevent this` があれば、`harness/deps/resolve.sh` で lock に
# 足りない依存を入れるよう案内する 1 行を標準エラーに足す。
#
# clippy は `isolated-clippy.sh` で走らせ(塞ぐ入口・塞がなくてよい入口・見ない形は `isolated-clippy.sh` が持つ)、外から渡された
# `CLIPPY_CONF_DIR` を外す(crate ごとに、その crate のディレクトリから上へ探した clippy の設定ファイルで照らす)。
# doc は `CARGO_ENCODED_RUSTDOCFLAGS` を `-Drustdoc::private_intra_doc_links` にして走らせる。cargo はこの変数があると
# ほかの rustdocflags の入口(`RUSTDOCFLAGS`・`CARGO_BUILD_RUSTDOCFLAGS`・`CARGO_TARGET_<triple>_RUSTDOCFLAGS`・設定ファイルの
# `build.rustdocflags` / `target.<triple>.rustdocflags`)を読まない。doc / test は rustflags を空にしない(リポジトリの中の
# 設定ファイルの rustflags は `cargo-config-keys.sh` が落とす)。
#
# 見ない形
# - doc: rustdoc そのものの差し替え(`RUSTDOC`・`CARGO_BUILD_RUSTDOC`・設定ファイルの `build.rustdoc`)
# - test: rustc のラッパと rustc の差し替え(どちらも入口の形は `isolated-clippy.sh`)・テストを走らせる runner(設定ファイルの
#   `target.<triple>.runner`・`CARGO_TARGET_<triple>_RUNNER`)を外さずに走る
# - このうち設定ファイルの `build.rustdoc`・`build.rustc-wrapper`・`build.rustc`・`target.<triple>.runner` は、リポジトリの中の
#   設定ファイル(根の `target/` と `.git/` の下を除く)なら `cargo-config-keys.sh` が落とす

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
check="${1:-}"
case "$check" in
  fmt) command=(cargo fmt --check) ;;
  clippy) command=(env -u CLIPPY_CONF_DIR bash "$here/isolated-clippy.sh" --locked --all-targets -- -D warnings) ;;
  # 公開項目の doc から非公開項目へ intra-doc link を張ると、リンクが解決しない。
  doc) command=(env CARGO_ENCODED_RUSTDOCFLAGS=-Drustdoc::private_intra_doc_links cargo doc --locked --no-deps) ;;
  test) command=(cargo test --locked) ;;
  *)
    printf 'rust-checks: 検査の名前は fmt / clippy / doc / test のどれかです（受け取った名前: %s）\n' "${check:-無し}" >&2
    exit 2
    ;;
esac

stderr_log="$(mktemp)" || exit 2
trap 'rm -f "$stderr_log"' EXIT

# 標準出力はそのまま流し、標準エラーは流しながら写しを取る(案内を足すかを、写しから決める)。
# pipefail なので、cargo が落ちればその終了コードが残る。
status=0
{ "${command[@]}" 2>&1 1>&3 3>&- | tee "$stderr_log" >&2; } 3>&1 || status=$?

# cargo 1.85〜1.92 は `the lock file ... needs to be updated but --locked was passed to prevent this`、
# 1.93 以降は `cannot update the lock file ... because --locked was passed to prevent this` と出す。両方に含まれる部分で見る。
if ! grep -qF -e '--locked was passed to prevent this' "$stderr_log"; then
  exit "$status"
fi

# resolve.sh はリポジトリの根へ移ってから cargo を走らせるので、根でないクレートは manifest を名指しする。
repository_root="$(CDPATH= cd -- "$here/../../.." && pwd -P)"
manifest="$(cargo locate-project --workspace --message-format plain 2>/dev/null)"
manifest_dir="$(cd "$(dirname "$manifest")" 2>/dev/null && pwd -P)"
outside_repository_root=no
[ -n "$manifest" ] && [ "$manifest_dir" != "$repository_root" ] && outside_repository_root=yes
manifest_option=""
if [ "$outside_repository_root" = yes ]; then
  manifest_option=" --manifest-path ${manifest_dir}/Cargo.toml"
fi
echo "rust-checks: Cargo.lock が Cargo.toml の依存と合わない(または無い)ので止めました。lock に足りない依存は bash harness/deps/resolve.sh update --workspace${manifest_option} で入れてください" >&2

exit "$status"
