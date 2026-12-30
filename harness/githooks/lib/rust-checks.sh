#!/usr/bin/env bash
#
# cargo の検査を 1 つ、Cargo.lock の外から依存を解決しない引数で走らせる。commit 前の検査
# (`harness/githooks/pre-commit`)・push 前の検査(`harness/githooks/pre-push`)・CI の check ジョブ
# (`.github/workflows/rust.yml`)・編集後のフック(`.claude/hooks/post-edit-rust.sh`)が同じ引数で走るよう、
# 検査ごとの cargo の引数はここ(下の `case`)にだけ置く。`cargo-clippy` の起動と、検査の clippy で共通に切り離す
# 環境変数は `isolated-clippy.sh` が持つ。clippy の出力を場所でふるい分ける検査(`disallowed-clippy.sh` を使う検査。使う側は
# その冒頭)は、cargo の終了コードと出力をそのまま返すこのファイルを通せないので、cargo の引数を `disallowed-clippy.sh` に持つ。
#
# 使い方: bash harness/githooks/lib/rust-checks.sh <fmt|clippy|doc|test>
# カレントディレクトリのクレートで走る。終了コードは cargo のもの。次のどれかのときは、理由を `rust-checks: <理由>` で標準エラーへ
# 出して exit 2。
# - 既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)
# - 検査の名前が無い・知らない名前
# - cargo の標準エラーを受ける一時ファイルを作れない
#
# clippy / doc / test は `--locked` で走る(理由と落ちたときの直し方は harness/deps/README.md「lock の外で解決しない」)。
# cargo の標準エラーに `--locked was passed to prevent this` があれば、`harness/deps/resolve.sh` で lock に
# 足りない依存を入れるよう案内する 1 行を標準エラーに足す。検査したクレートの Cargo.toml は `cargo locate-project` で決め
# (ワークスペースの中なら、その根のもの)、案内は次のどれかの形になる。
# - リポジトリの根の Cargo.toml なら、`--manifest-path` を付けない。`cargo locate-project` が落ちても、カレントがリポジトリの
#   根なら同じ
# - リポジトリの根のものでなければ、パスをシェルの 1 語に直して `--manifest-path` で名指しする
# - リポジトリの根でないディレクトリで決められなければ、決められないことを言い、`--manifest-path` で名指しする形を
#   `<クレート>` の置き換え付きで出す
#
# clippy は `isolated-clippy.sh` で走らせ(塞ぐ入口・塞がなくてよい入口・見ない形は `isolated-clippy.sh` が持つ)、外から渡された
# `CLIPPY_CONF_DIR` を外す(crate ごとに、その crate のディレクトリから上へ探した clippy の設定ファイルで照らす)。
# doc / test は `CARGO_ENCODED_RUSTDOCFLAGS` を置いて走らせる(doc は `-Drustdoc::private_intra_doc_links`、test は空)。
# cargo はこの変数があると(空でも)ほかの rustdocflags の入口(`RUSTDOCFLAGS`・`CARGO_BUILD_RUSTDOCFLAGS`・
# `CARGO_TARGET_<triple>_RUSTDOCFLAGS`・設定ファイルの `build.rustdocflags` / `target.<triple>.rustdocflags`)を読まないので、
# test の doctest に `--test-args` で `--skip`・`--list`・名前の絞り込みを渡して走らせない形が外れる。手元の rustdocflags
# (doctest のリンカの指定など)も、検査の test の中では効かない。rustdocflags を通らずに doctest へ届く入口(リンカの
# 差し替え・runner)は下の見ない形。doc / test は rustflags を空にしない(rustflags は rustdoc に渡らないので、doctest を
# 外す入口にならない。リポジトリの中の設定ファイルの rustflags は pre-push で `cargo-config-keys.sh` が落とす)。
#
# doc / test は `RUSTDOC=rustdoc` で走らせる。cargo は `RUSTDOC` を、`CARGO_BUILD_RUSTDOC` と設定ファイルの `build.rustdoc` より
# 先に読む。fmt は `RUSTFMT` と `CARGO_ALIAS_FMT` を外して走らせる(cargo-fmt は `RUSTFMT` が無ければ PATH の先頭に置いた
# rustfmt を起動しない。`RUSTFMT=rustfmt` にすると起動する)。doc / test の別名(設定ファイルの `[alias] doc` / `[alias] test`・
# `CARGO_ALIAS_DOC` / `CARGO_ALIAS_TEST`)は塞がない(理由は `isolated-clippy.sh` の check の別名と同じ)。
#
# 見ない形
# - fmt: 設定ファイルの `[alias] fmt`・PATH と `$CARGO_HOME/bin` の cargo-fmt の差し替え・rustfmt の設定ファイル(fmt は
#   リポジトリより上の階層のものも、上へ探して無ければホームディレクトリ・利用者の設定ディレクトリのものも読む)。リポジトリの
#   中の rustfmt の設定ファイルによるものは `rustfmt-config-files.sh` の冒頭
# - doc / test: PATH の rustdoc の差し替え(`RUSTDOC=rustdoc` でも、何も渡さないときと同じく PATH の先頭の rustdoc を起動する)
# - doc: 同じ target に残った、差し替えた rustdoc で作った doc(test の doctest は、cargo が同じ target でも走らせ直す)
# - fmt / doc / test: rustup が選ぶ toolchain(`RUSTUP_TOOLCHAIN`・`rustup override`)による道具の差し替え。toolchain ファイルに
#   よるものは `toolchain-files.sh` の冒頭
# - test: rustc のラッパと rustc の差し替え(どちらも入口の形は `isolated-clippy.sh`)・リンカの差し替え(設定ファイルの
#   `target.<triple>.linker` / `target.<cfg>.linker`・`CARGO_TARGET_<triple>_LINKER`・rustflags の `-Clinker`)・テストを
#   走らせる runner(設定ファイルの `target.<triple>.runner` / `target.<cfg>.runner`・`CARGO_TARGET_<triple>_RUNNER`)を
#   外さずに走る。runner と rustflags の外のリンカの指定は、単体テストに効き、cargo 1.89 以降は手元の triple の doctest にも
#   効く。doctest へは rustdocflags を通らずに届く(cargo が rustdoc の `--test-runtool` と `-C linker=` に渡す)。rustflags の
#   `-Clinker` は doctest には効かない(理由は上の `CARGO_ENCODED_RUSTDOCFLAGS` の段落の rustflags)
# - このうち設定ファイルの `[alias] fmt`・`build.rustc-wrapper`・`build.rustc`・`target.<triple>.linker` /
#   `target.<cfg>.linker`・`target.<triple>.runner` / `target.<cfg>.runner` は、リポジトリの中の設定ファイル(根の
#   `target/` と `.git/` の下を除く)なら pre-push で `cargo-config-keys.sh` が落とす

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "rust-checks: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { echo "rust-checks: $here/inherited-shell-state.sh を読み込めません" >&2; exit 2; }
reset_inherited_shell_state rust-checks || exit 2
set -uo pipefail
check="${1:-}"
case "$check" in
  fmt) command=(env -u RUSTFMT -u CARGO_ALIAS_FMT cargo fmt --check) ;;
  clippy) command=(env -u CLIPPY_CONF_DIR bash "$here/isolated-clippy.sh" --locked --all-targets -- -D warnings) ;;
  # 公開項目の doc から非公開項目へ intra-doc link を張ると、リンクが解決しない。
  doc) command=(env RUSTDOC=rustdoc CARGO_ENCODED_RUSTDOCFLAGS=-Drustdoc::private_intra_doc_links cargo doc --locked --no-deps) ;;
  test) command=(env RUSTDOC=rustdoc CARGO_ENCODED_RUSTDOCFLAGS= cargo test --locked) ;;
  *)
    printf 'rust-checks: 検査の名前は fmt / clippy / doc / test のどれかです（受け取った名前: %s）\n' "${check:-無し}" >&2
    exit 2
    ;;
esac

stderr_log="$(mktemp)" || { echo "rust-checks: cargo の標準エラーを受ける一時ファイルを作れません" >&2; exit 2; }
trap 'trap "" INT; rm -f "$stderr_log"' EXIT

# 標準出力はそのまま流し、標準エラーは流しながら写しを取る(案内を足すかを、写しから決める)。
# pipefail なので、cargo が落ちればその終了コードが残る。
status=0
{ "${command[@]}" 2>&1 1>&3 3>&- | tee "$stderr_log" >&2; } 3>&1 || status=$?

# cargo 1.85〜1.92 は `the lock file ... needs to be updated but --locked was passed to prevent this`、
# 1.93 以降は `cannot update the lock file ... because --locked was passed to prevent this` と出す。両方に含まれる部分で見る。
if ! grep -qF -e '--locked was passed to prevent this' "$stderr_log"; then
  exit "$status"
fi

# 検査したクレートの Cargo.toml(ワークスペースの中なら、その根のもの)を置いたディレクトリを、シンボリックリンクを解いた
# パスで、後ろに改行と `x` を足して出す(受ける側が `%?x` で外す)。決められなければ何も出さずに 0 以外を返す。
checked_manifest_dir() {
  local manifest manifest_dir_then_marker
  manifest="$(cargo locate-project --workspace --message-format plain 2>/dev/null)" || return 1
  manifest_dir_then_marker="$(dirname -- "$manifest" && printf x)" || return 1
  (CDPATH= cd -- "${manifest_dir_then_marker%?x}" 2>/dev/null && pwd -P && printf x)
}

# resolve.sh はリポジトリの根へ移ってから cargo を走らせるので、根でないクレートは manifest を名指しする。決められない
# ときに名指しを省くと、根でないクレートでも根の lock を直しに行かせるので、省くのは、カレントが根で、resolve.sh の cargo も
# 同じディレクトリから探すときだけにする。
repository_root="$(CDPATH= cd -- "$here/../../.." && pwd -P && printf x)" || { echo "rust-checks: リポジトリの根を解決できない" >&2; exit "$status"; }
repository_root="${repository_root%?x}"
manifest_naming=needed
if manifest_dir="$(checked_manifest_dir)"; then
  manifest_dir="${manifest_dir%?x}"
  [ "$manifest_dir" != "$repository_root" ] || manifest_naming=unneeded
else
  manifest_naming=undetermined
  physical_cwd_then_marker="$(pwd -P && printf x)"
  [ "${physical_cwd_then_marker%?x}" != "$repository_root" ] || manifest_naming=unneeded
fi

resolve_command='bash harness/deps/resolve.sh update --workspace'
case "$manifest_naming" in
  unneeded) hint="lock に足りない依存は $resolve_command で入れてください" ;;
  needed) hint="lock に足りない依存は $resolve_command --manifest-path $(printf '%q' "$manifest_dir/Cargo.toml") で入れてください" ;;
  undetermined) hint="検査したクレートの Cargo.toml を cargo locate-project で決められませんでした。lock に足りない依存は $resolve_command --manifest-path <クレート>/Cargo.toml の <クレート> を、検査したクレートのディレクトリの絶対パス(空白や \$ などの特別な字があれば、シェルの引用符で囲む)に置き換えて入れてください" ;;
esac
echo "rust-checks: Cargo.lock が Cargo.toml の依存と合わない(または無い)ので止めました。$hint" >&2

exit "$status"
