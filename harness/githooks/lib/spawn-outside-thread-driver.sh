#!/usr/bin/env bash
#
# std のスレッドを起こす入口を driver のスレッドのラッパー(`crates/infrastructure/src/driver/thread.rs`)1 つにするため、
# workspace の crate がラッパーとそのテスト(下の `spawn_places`)の外で std のスレッドを起こしていないかの検査。
# I/O を持ってよい場所(driver の他のファイル・I/O を持ってよい crate・`crates/infrastructure/tests/`)でも落とす。
# std のスレッドを起こす項目は、`crates/domain` の clippy の設定(`clippy.toml` か `.clippy.toml`)の一覧の項目のうち
# `std::thread::` で始まり、下の `non_spawning_thread_items` に無いもの。workspace のすべての crate に clippy を 1 回
# 走らせ、その一覧で報告された禁止のうち、std のスレッドを起こす項目で場所の外を指すものを違反とする。
#
# 使い方: bash harness/githooks/lib/spawn-outside-thread-driver.sh [<workspace の根>]   (<workspace の根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に違反の行を並べ替えて出し、exit 1。同じ行に同じ文の報告が 2 つあれば 1 行にまとめる。
# 違反の行は次の形。
#   <ファイル>:<行>: use of a disallowed method `<項目>`
# 検査できないときは、理由を `spawn-outside-thread-driver: <理由>` で標準エラーへ出して exit 2。理由は次のとおり。
#   隣の `io-places.sh` か `disallowed-clippy.sh` を読み込めない / 根を 2 つ以上受け取った / 根が空 / 根に移れない /
#   `<根>/crates/domain` に clippy.toml も .clippy.toml も無い / 一時ファイルを作れない /
#   clippy が 0 以外で終わった(cargo の出力も標準エラーへ出す。Cargo.lock が無い・合わない、コンパイルエラーを含む) /
#   clippy の出力をふるい分ける awk か sort が 0 以外で終わった
#
# clippy は隣の `disallowed-clippy.sh` の `run_disallowed_clippy` で走らせる(外から何を渡されても報告が変わらないようにする
# 走らせ方は、その冒頭)。照らす crate は `--workspace` で選び、workspace のすべての crate(後から足す crate も)を照らす。
# `--no-deps` は、すべての crate を選ぶここでは照らす範囲を変えない。単体テストと結合テスト(crate の `tests/`)も照らす。
# 場所は `io-places.sh` の `listed_place_awk` で照らす(`io_places` は読まない)。
#
# 見ない形
# - `crates/domain` の一覧に無い std のスレッドを起こす項目(stable でないものと、std に後から足される(安定化される)もの)
# - マクロを通した起動(報告は起こす項目のトークンを書いた行に付き、`spawn_places` で書いて外で展開すると外れる。crate の
#   src の `macro_rules` は `macro-rules.sh` が落とす)
# - doc の例(doc テスト)の中の起動(clippy は doc テストを照らさない)
# - `#[path]` で `spawn_places` の下を経由したパスで読み込んだファイルの起動(`folder-deps.sh` が `#[path]` を落とす)
# - `#[cfg]` で外れたコード
# - ソースの lint の水準の属性(`lint-level-attributes.sh` が落とす)
# - `spawn_places` に古い行が新しい行と並んで残ったときの、古いパスに置いたファイルの起動(行を直し忘れて古い行だけが
#   残ったときは、ラッパーが報告されて落ちる)
# - `disallowed-clippy.sh` の見ない形
# - 外部 crate の関数を通した起動
# - workspace の外の crate
#
# 連想配列など bash 4 以降の機能は使わない。

set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'spawn-outside-thread-driver: %s\n' "$1" >&2
  exit 2
}

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
. "$here/io-places.sh" || exit_unavailable "$here/io-places.sh を読み込めません"
. "$here/disallowed-clippy.sh" || exit_unavailable "$here/disallowed-clippy.sh を読み込めません"

[ "$#" -le 1 ] || exit_unavailable "根は 1 つだけ渡してください(受け取った数: $#)"
root_argument="${1-.}"
[ -n "$root_argument" ] || exit_unavailable "根が空です"
root="$(CDPATH= cd -- "$root_argument" 2>/dev/null && pwd -P)" || exit_unavailable "根 $root_argument に移れません"

# std のスレッドを起こしてよい場所。1 行 1 つで、根からのパス。`/` で終わる行はその下すべて(前方一致)、それ以外はそのファイル
# だけ(完全一致)。行を足すと、その場所での起動を許す(緩む)。ラッパーが移って行を直し忘れたら、ラッパーの起動が報告されて落ちる。
spawn_places="$(cat <<'spawn_places'
crates/infrastructure/src/driver/thread.rs
crates/infrastructure/src/driver/thread/tests.rs
crates/infrastructure/src/driver/thread/tests/
spawn_places
)"

# `crates/domain` の一覧の `std::thread::` で始まる項目のうち、スレッドを起こさないもの。1 行 1 つで、一覧と同じ綴り。
# 行を足すと、その項目をどこで使っても通す(緩む)。一覧に足された `std::thread::` の項目は、ここに無ければ起こす項目として落とす。
non_spawning_thread_items="$(cat <<'non_spawning_thread_items'
std::thread::available_parallelism
non_spawning_thread_items
)"

heading='driver のスレッドのラッパーの外で std のスレッドを起こしています(起こす項目は crates/domain の clippy.toml(か .clippy.toml)の std::thread:: の項目から harness/githooks/lib/spawn-outside-thread-driver.sh の non_spawning_thread_items を除いたもの、起こしてよい場所は同じファイルの spawn_places)'

config_dir="$(disallowed_config_dir_of spawn-outside-thread-driver "$root")" || exit 2

clippy_log="$(mktemp)" || exit_unavailable "一時ファイルを作れません"
trap 'rm -f "$clippy_log"' EXIT

run_disallowed_clippy spawn-outside-thread-driver "$root" "$config_dir" "$clippy_log" --workspace --no-deps || exit 2

# 一覧で禁止した項目の報告のうち、std のスレッドを起こす項目で場所の外を指すものを違反とする(`disallowed-clippy.sh` の
# `disallowed_violations_awk` が呼ぶ)。場所は環境変数 `LISTED_PLACES`、起こさない項目は `NON_SPAWNING_THREAD_ITEMS` で受け取る。
violation_awk='
BEGIN {
  non_spawning_count = split(ENVIRON["NON_SPAWNING_THREAD_ITEMS"], non_spawning_items, "\n")
  for (i = 1; i <= non_spawning_count; i++) non_spawning[non_spawning_items[i]] = 1
}
function is_thread_spawn(item) { return index(item, "std::thread::") == 1 && !(item in non_spawning) }
function is_violation(path, item) { return is_thread_spawn(item) && !is_listed_place(path) }
'

violations="$(LISTED_PLACES="$spawn_places" NON_SPAWNING_THREAD_ITEMS="$non_spawning_thread_items" \
  awk "$listed_place_awk$violation_awk$disallowed_violations_awk" "$clippy_log" | LC_ALL=C sort -u)" ||
  exit_unavailable "clippy の出力を読めませんでした"

[ -z "$violations" ] && exit 0
printf '%s\n' "$heading" "$violations"
exit 1
