#!/usr/bin/env bash
#
# infrastructure crate の中で、I/O を持ってよい場所(隣の `io-places.sh` の `io_places`)の外が I/O を使っていないかの検査。
# I/O の項目は `crates/domain` の clippy の設定(`clippy.toml` か `.clippy.toml`。両方あれば clippy は `.clippy.toml` を
# 読む)の disallowed-macros / disallowed-methods / disallowed-types の一覧で、infrastructure に clippy を 1 回走らせ、
# その一覧で報告された禁止のうち場所の外を指すものを違反とする。借りた一覧の中身(I/O の項目の欠けと、一覧を持たない
# `.clippy.toml` による隠れ)は `clippy-config-cases.sh` の T10 が守る。
#
# 使い方: bash harness/githooks/lib/io-outside-driver.sh [<workspace の根>]   (<workspace の根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に違反の行を並べ替えて出し、exit 1。同じ行に同じ文の報告が 2 つあれば 1 行にまとめる。
# 違反の行は次の形。
#   <ファイル>:<行>: use of a disallowed <method|macro|type> `<項目>`
# 検査できないときは、理由を `io-outside-driver: <理由>` で標準エラーへ出して exit 2。理由は次のとおり。
#   隣の `io-places.sh` を読み込めない / 根を 2 つ以上受け取った / 根が空 / 根に移れない /
#   `<根>/crates/infrastructure/Cargo.toml` が無い /
#   `<根>/crates/domain` に clippy.toml も .clippy.toml も無い / 一時ファイルを作れない /
#   clippy が 0 以外で終わった(cargo の出力も標準エラーへ出す。Cargo.lock が無い・合わない、コンパイルエラーを含む) /
#   clippy の出力をふるい分ける awk か sort が 0 以外で終わった
#
# 根をカレントディレクトリにして、次の形で clippy を走らせる。それぞれが、外から何を渡されても報告が変わらないようにするもの。
# - `isolated-clippy.sh`: 外から渡された rustflags・rustc のラッパ・clippy の別名などがあっても報告する(塞ぐ入口・
#   塞がなくてよい入口・見ない形は `isolated-clippy.sh` が持つ)
# - `CLIPPY_CONF_DIR=<根>/crates/domain`: 外から渡された `CLIPPY_CONF_DIR` を上書きし、domain の一覧で照らす
# - `--locked`: Cargo.lock が無い・合わないときに、lock を作らず書き換えずに落ちる
# - `-p infrastructure` と `--no-deps`: infrastructure 以外の crate と、infrastructure が path で依存する crate を照らさない
# - `--all-targets`: 単体テストと結合テスト(`crates/infrastructure/tests/`)も照らす
# - `--message-format=short` と `--color never`: `CARGO_TERM_COLOR=always` でも報告の行を同じ綴りで読む
# - `--cap-lints warn`: Cargo.toml の `[lints]` で deny / forbid にした lint に当たっても、検査できないにならない
# - `-W warnings`: `[workspace.lints.rust]` の `warnings = "allow"` を継承しても報告する
# - `-W clippy::disallowed_macros` / `-W clippy::disallowed_methods` / `-W clippy::disallowed_types`: `[lints.clippy]` で
#   これらを allow にしても報告する
#
# 見ない形
# - 一覧に無い std の項目。driver から受け取った I/O の値(driver の公開 API から受け取れる形は、`driver-public-api.sh` の
#   「見ない形」)に型名を書かずに呼ぶものでは、次が残る
#   - `Iterator::next`(`ReadDir`・`std::net::Incoming`・`std::os::unix::net::Incoming`・`Read::bytes` / `BufRead::lines` / `BufRead::split` / `Stdin::lines` が
#     返すイテレータ)。一覧は trait のメソッドを trait のパスでしか並べられず、impl のパス(`<ReadDir as Iterator>::next`)は
#     効かない。trait のパスで並べると I/O を伴わない `.next()` まで落ち、`for` の行はそれでも報告されない
#   - `Drop` で走る I/O(`File` を閉じる・書き込み済みの `BufWriter` / `LineWriter` を書き出すなど)
#   - `std::net` / `std::os::unix::net` の型の inherent なメソッド
#   - stable でないメソッドと、std に後から足される(安定化される)メソッド
# - マクロを通した I/O(報告は I/O のトークンを書いた行に付き、driver で書いて外で展開すると外れる。crate の src の `macro_rules` は `macro-rules.sh` が落とす)
# - driver で付けた型の別名(`pub type`)を通した I/O(`pub type Handle = std::fs::File;` の `Handle::open` など)。
#   別名の右辺の I/O の型は `driver-public-api.sh` が落とす
# - `#[path]` で driver の下を経由したパス(`driver/../translation/x.rs` など)で読み込んだファイルの I/O(`folder-deps.sh` が
#   `#[path]` を落とす)
# - `#[cfg]` で外れたコード
# - ソースの lint の水準の属性(`lint-level-attributes.sh` が落とす)
# - `isolated-clippy.sh` の見ない形。ただし設定ファイルの `[env]` で force していない `CLIPPY_CONF_DIR` は、
#   `CLIPPY_CONF_DIR` を渡すので効かない
# - infrastructure 以外の crate と、infrastructure の依存先の crate
# - 外部 crate の関数を通した I/O
#
# 連想配列など bash 4 以降の機能は使わない。

set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'io-outside-driver: %s\n' "$1" >&2
  exit 2
}

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
. "$here/io-places.sh" || exit_unavailable "$here/io-places.sh を読み込めません"

[ "$#" -le 1 ] || exit_unavailable "根は 1 つだけ渡してください(受け取った数: $#)"
root_argument="${1-.}"
[ -n "$root_argument" ] || exit_unavailable "根が空です"
root="$(CDPATH= cd -- "$root_argument" 2>/dev/null && pwd -P)" || exit_unavailable "根 $root_argument に移れません"

heading='infrastructure の driver の外で I/O を使っています(I/O の項目の一覧は crates/domain の clippy.toml(か .clippy.toml)、I/O を持ってよい場所は harness/githooks/lib/io-places.sh の io_places)'

[ -f "$root/crates/infrastructure/Cargo.toml" ] || exit_unavailable "$root/crates/infrastructure/Cargo.toml がありません"
config_dir="$root/crates/domain"
has_config=no
[ -f "$config_dir/clippy.toml" ] && has_config=yes
[ -f "$config_dir/.clippy.toml" ] && has_config=yes
[ "$has_config" = yes ] || exit_unavailable "$config_dir に clippy.toml も .clippy.toml もありません"

clippy_log="$(mktemp)" || exit_unavailable "一時ファイルを作れません"
trap 'rm -f "$clippy_log"' EXIT

status=0
(CDPATH= cd -- "$root" && env CLIPPY_CONF_DIR="$config_dir" \
  bash "$here/isolated-clippy.sh" --locked -p infrastructure --no-deps --all-targets --message-format=short --color never -- \
  --cap-lints warn -W warnings -W clippy::disallowed_macros -W clippy::disallowed_methods -W clippy::disallowed_types) \
  >"$clippy_log" 2>&1 || status=$?
if [ "$status" -ne 0 ]; then
  cat "$clippy_log" >&2
  exit_unavailable "clippy が終了コード $status で終わりました"
fi

# clippy の出力から、一覧で禁止した項目の報告のうち場所の外を指すものを `<ファイル>:<行>: <文>` で 1 件 1 行に出す awk。
# 場所は環境変数 `IO_PLACES` で受け取り、`io-places.sh` の `io_place_awk` で照らす。同じ行は bash が `sort -u` でまとめる。
violations_awk='
BEGIN {
  report_prefix = "^[^:]+:[0-9]+:[0-9]+: warning: "
  disallowed_report = report_prefix "use of a disallowed "
}
$0 ~ disallowed_report {
  split($0, fields, ":")
  path = fields[1]
  if (is_io_place(path)) next
  text = $0
  sub(report_prefix, "", text)
  print path ":" fields[2] ": " text
}
'

violations="$(IO_PLACES="$io_places" awk "$io_place_awk$violations_awk" "$clippy_log" | LC_ALL=C sort -u)" ||
  exit_unavailable "clippy の出力を読めませんでした"

[ -z "$violations" ] && exit 0
printf '%s\n' "$heading" "$violations"
exit 1
