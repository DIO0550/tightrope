#!/usr/bin/env bash
#
# infrastructure crate の中で、I/O を持ってよい場所(隣の `io-places.sh` の `io_places`)の外が I/O を使っていないかの検査。
# I/O の項目は `crates/domain` の clippy の設定(`clippy.toml` か `.clippy.toml`)の disallowed-macros / disallowed-methods /
# disallowed-types の一覧で、infrastructure に clippy を 1 回走らせ、その一覧で報告された禁止のうち場所の外を指すものを
# 違反とする。借りた一覧の中身(I/O の項目の欠けと、一覧を持たない
# `.clippy.toml` による隠れ)は `clippy-config-cases.sh` の T10 が守る。
#
# 使い方: bash harness/githooks/lib/io-outside-driver.sh [<workspace の根>]   (<workspace の根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に違反の行を並べ替えて出し、exit 1。同じ行に同じ文の報告が 2 つあれば 1 行にまとめる。
# 違反の行は次の形。
#   <ファイル>:<行>: use of a disallowed <method|macro|type> `<項目>`
# 検査できないときは、理由を `io-outside-driver: <理由>` で標準エラーへ出して exit 2。理由は次のものと、
# `disallowed-clippy.sh` の冒頭の理由。
#   隣の `root-directory.sh`・`io-places.sh`・`listed-place.sh`・`disallowed-clippy.sh` のどれかを読み込めない / 根を 2 つ以上受け取った / 根が空 /
#   根に移れない / `<根>/crates/infrastructure/Cargo.toml` が無い /
#   既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)
#
# clippy は隣の `disallowed-clippy.sh` の `disallowed_violations_of` で走らせる(外から何を渡されても報告が変わらないようにする
# 走らせ方は、その冒頭)。照らす crate は `-p infrastructure` と `--no-deps` で選び、infrastructure 以外の crate と、
# infrastructure が path で依存する crate を照らさない。単体テストと結合テスト(`crates/infrastructure/tests/`)も照らす。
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
# - driver で付けた型の別名(`pub type`)を通した I/O(`pub type Handle = std::fs::File;` の `Handle::open` など)。
#   別名の右辺の I/O の型は `driver-public-api.sh` が落とす
# - `disallowed-clippy.sh` の見ない形
# - infrastructure 以外の crate と、infrastructure の依存先の crate
#
# 連想配列など bash 4 以降の機能は使わない。

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "io-outside-driver: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'io-outside-driver: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state io-outside-driver || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'io-outside-driver: %s\n' "$1" >&2
  exit 2
}

. "$here/root-directory.sh" || exit_unavailable "$here/root-directory.sh を読み込めません"
. "$here/io-places.sh" || exit_unavailable "$here/io-places.sh を読み込めません"
. "$here/listed-place.sh" || exit_unavailable "$here/listed-place.sh を読み込めません"
. "$here/disallowed-clippy.sh" || exit_unavailable "$here/disallowed-clippy.sh を読み込めません"

[ "$#" -le 1 ] || exit_unavailable "根は 1 つだけ渡してください(受け取った数: $#)"
root_argument="${1-.}"
[ -n "$root_argument" ] || exit_unavailable "根が空です"
root="$(with_root_as_cwd "$root_argument" pwd -P 2>/dev/null)" || exit_unavailable "根 $root_argument に移れません"

heading='infrastructure の driver の外で I/O を使っています(I/O の項目の一覧は crates/domain の clippy.toml(か .clippy.toml)、I/O を持ってよい場所は harness/githooks/lib/io-places.sh の io_places)'

[ -f "$root/crates/infrastructure/Cargo.toml" ] || exit_unavailable "$root/crates/infrastructure/Cargo.toml がありません"
config_dir="$(disallowed_config_dir_of io-outside-driver "$root")" || exit 2

# 一覧で禁止した項目の報告のうち、場所の外を指すものを違反とする(`disallowed-clippy.sh` の `disallowed_violations_awk` が呼ぶ)。
# 場所は環境変数 `LISTED_PLACES` で受け取り、`listed-place.sh` の `listed_place_awk` で照らす。
is_violation_awk='
function is_violation(path, item) { return !is_listed_place(path) }
'

violations="$(LISTED_PLACES="$io_places" disallowed_violations_of io-outside-driver "$root" "$config_dir" \
  "$listed_place_awk$is_violation_awk" -p infrastructure --no-deps)" || exit 2

[ -z "$violations" ] && exit 0
printf '%s\n' "$heading" "$violations"
exit 1
