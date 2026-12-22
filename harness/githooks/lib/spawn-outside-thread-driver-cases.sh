#!/usr/bin/env bash
#
# driver のスレッドのラッパーの外のスレッドの起動の検査(`spawn-outside-thread-driver.sh`)の判定表。
#
# ケースごとに使い捨ての workspace を `$work/<ケース名>` に組み、根を引数に渡して、本物の cargo で検査を走らせる
# (`run_with_case_root`)。target もケースごとに `$work/<ケース名>/target` に分ける(`with_case_target`)。基準の
# workspace(`place_case_tree`)は根に実物の `clippy.toml` を写し、`place_member` で置いた domain・infrastructure・
# tightrope の 3 つの crate を持つ。domain には実物の `crates/domain/clippy.toml` を写す。infrastructure はラッパーの
# driver/thread.rs の 2 行目で素の `Builder::spawn` を呼び、driver/other.rs はスレッドを起こさない。tightrope は
# infrastructure に path で依存する bin の crate で、lib.rs からラッパーを呼ぶ。Cargo.lock は `place_lockfile` で置き、
# Cargo.toml を書き換えた・crate を足したケースは置き直す。多くのケースは driver/other.rs の 3 行目に `std::thread::spawn` の
# 呼び出しを 1 つ足し(`place_control`)、その 1 行だけ(`control_line`)か、それに足した行を加えたものが報告されるかで照らす。
# 1 ケースの判定の綴りと照らし方は `cases-allowlist.sh` の `decision_of`。U1〜U11 は、検査できなかった理由が標準エラーに
# 出るかまで照らす(`cases-allowlist.sh` の `run_unavailable_case`)。U12・U13 は、標準出力が空のファイルで、標準エラーがちょうど
# 理由の 1 行だけかまで照らす(`run_sole_reason_case`)。M1・M2 は見ない形で、何も報告されない(`miss`)ことを照らす。
# 走らせ方の例外は次のとおり。E6 は別のディレクトリから相対の根を渡し、E10 は `./` を付けずに根の親を `CDPATH` に入れて
# 渡す。E21 は根に `harness/githooks/lib/` を組んで検査の写しを、隣の、実体が通常のファイルの `*.sh` ごと置き、pre-push と
# 同じく根をカレントにして根を渡さず、検査を `./` の無い相対パスで、`CDPATH=.` を付けて呼ぶ。C1・C2 は検査の写しの
# `spawn_places`・`non_spawning_thread_items` を空にして呼ぶ(`script_copy_of`)。U3 は根を 2 つ、U4 は空の根、U5 は無い根を渡す。
# U5b は U5 と同じ根を渡し、標準エラーが根に移れないことの 1 行だけかを照らす。
# U6・U7・U9 は `run_without_neighbor_case` で呼ぶ(除くのはそれぞれ `listed-place.sh`・`disallowed-clippy.sh`・`root-directory.sh`)。
# U8 は `run_with_case_root` に渡す PATH で、検査を走らせるコマンドにだけ失敗する awk(`failing_program_path_prefix`)を先に置く。
# U10・U11 は、検査の写しの `spawn_places`・`non_spawning_thread_items` の中身をパイプの容量を超えるまで繰り返し(`cases-fixtures.sh` の
# `rows_repeated_past_pipe_capacity_of`)、その写しを一時ファイルを書けなくして(`cases-fixtures.sh` の `run_with_unwritable_temp_files`)
# 呼ぶ(`cases-allowlist.sh` の `run_past_capacity_table_case`。走らせる前に確かめる前提と `skip` の行は、それが呼ぶ
# `run_past_capacity_rows_case` の doc に書く)。
# U12・U13 は domain の `clippy.toml` を消した根で、検査の写しを一時ファイルを書けなくして(`cases-fixtures.sh` の
# `run_with_unwritable_temp_files`)呼ぶ。U12 の写しは、隣の `io-places.sh` の `io_places` の中身をパイプの容量を超えるまで繰り返した
# もの(`cases-allowlist.sh` の `script_copy_with_neighbor_table_past_capacity_of`)、U13 の写しは、隣の、実体が通常のファイルの
# `*.sh` を元のまま写したもの(`script_copy_of`)。U12 は、一時ファイルを書けない bash で、検査の
# `spawn_places`・`non_spawning_thread_items` の中身の here-string が通り、繰り返した後の `io_places` の中身の here-string が
# 落ちることを先に確かめ、U13 は、同じ bash で `spawn_places`・`non_spawning_thread_items` の中身の here-string が通ることを
# 先に確かめ(どの表もヒアドキュメントだが、一時ファイルを書けない bash でヒアドキュメントと here-string が落ちる大きさの
# 境目は同じ)、成り立たなければ飛ばしたことを `skip` の行で出す。
# U14 は、隣の、実体が通常のファイルの `*.sh` ごと置いた検査の写し(`script_copy_of`)から `io-places.sh` だけを消し、
# D1 と同じ木(違反を 1 つ持つ)の根を渡して呼ぶ。
#
# 使い方: bash harness/githooks/lib/spawn-outside-thread-driver-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$here/../../.." && pwd)"
script="$here/spawn-outside-thread-driver.sh"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 検査が違反を報告するときの見出し。
heading='^driver のスレッドのラッパーの外で std のスレッドを起こしています'

# `place_control` が足す `std::thread::spawn` の呼び出しを報告する行。
control_line='crates/infrastructure/src/driver/other.rs:3: use of a disallowed method `std::thread::spawn`'

# ケースの workspace の infrastructure の crate のディレクトリを出す。
#
# $1 ケース名
infrastructure_dir_of() {
  printf '%s/%s/crates/infrastructure' "$work" "$1"
}

# ケースの workspace の bin の crate(tightrope)のディレクトリを出す。
#
# $1 ケース名
bin_dir_of() {
  printf '%s/%s/crates/tightrope' "$work" "$1"
}

# ファイルの末尾に行を足す(ファイルが無ければ作る)。
#
# $1 ファイルのパス
# $2 足す行
append_lines() {
  printf '%s\n' "$2" >>"$1"
}

# ケースの workspace に基準の木を置く。根は `members = ["crates/*"]` と実物の `clippy.toml`、domain は `place_member` の
# crate に実物の `crates/domain/clippy.toml` を足したもの、infrastructure は `place_member` の crate の src を、
# `pub mod driver;` だけの lib.rs、`pub mod other;` / `pub mod thread;` だけの driver.rs、2 行目で素の `Builder::spawn` を
# 呼ぶラッパー `run_detached` の driver/thread.rs、1 行の driver/other.rs で上書きしたもの。tightrope は infrastructure に
# path で依存し、3 行の lib.rs で `run_detached` を呼び、main.rs でその関数を呼ぶ。最後に Cargo.lock を置く。
#
# $1 ケース名
place_case_tree() {
  local tree="$work/$1" infrastructure bin
  infrastructure="$(infrastructure_dir_of "$1")"
  bin="$(bin_dir_of "$1")"
  place_member "$tree/crates/domain" domain && place_member "$infrastructure" infrastructure &&
    place_member "$bin" tightrope 'infrastructure = { path = "../infrastructure" }' || return 1
  printf '[workspace]\nmembers = ["crates/*"]\nresolver = "3"\n' >"$tree/Cargo.toml"
  cp "$repo_root/clippy.toml" "$tree/clippy.toml" || return 1
  cp "$repo_root/crates/domain/clippy.toml" "$tree/crates/domain/clippy.toml" || return 1
  mkdir -p "$infrastructure/src/driver" || return 1
  printf 'pub mod driver;\n' >"$infrastructure/src/lib.rs"
  printf 'pub mod other;\npub mod thread;\n' >"$infrastructure/src/driver.rs"
  printf "pub fn run_detached(task: impl FnOnce() + Send + 'static) -> std::io::Result<()> {\n    std::thread::Builder::new().spawn(task).map(|_detached| ())\n}\n" \
    >"$infrastructure/src/driver/thread.rs"
  printf 'pub fn other() {}\n' >"$infrastructure/src/driver/other.rs"
  printf 'pub fn run() -> bool {\n    infrastructure::driver::thread::run_detached(|| ()).is_ok()\n}\n' >"$bin/src/lib.rs"
  printf 'fn main() {\n    tightrope::run();\n}\n' >"$bin/src/main.rs"
  place_lockfile "$tree"
}

# 基準の driver/other.rs の末尾に、3 行目で `std::thread::spawn` を呼ぶ関数を足す(報告は `control_line`)。
#
# $1 ケース名
place_control() {
  append_lines "$(infrastructure_dir_of "$1")/src/driver/other.rs" $'pub fn control() {\n    std::thread::spawn(|| ());\n}'
}

# target をケースの workspace の下に置いて、コマンドを走らせる。
#
# $1 ケース名
# $2 以降 走らせるコマンド
with_case_target() {
  local case_name="$1"
  shift
  CARGO_TARGET_DIR="$work/$case_name/target" "$@"
}

# ケースの workspace の根を引数に渡して、検査を走らせる。
#
# $1 ケース名
# $2 以降 検査に渡す環境変数(`<名前>=<値>`。省くと何も足さない)
run_with_case_root() {
  local case_name="$1"
  shift
  with_case_target "$case_name" env "$@" bash "$script" "$work/$case_name"
}

# 検査を走らせて、検査できなかったこと(判定 unavailable)と、標準出力が空のファイルで、標準エラーがちょうど渡した 1 行
# (改行で終わる)だけのファイルであることを照らす。標準出力が空でなければ判定の後ろに `(標準出力が空でない)` を、標準エラーが
# 違えば `(標準エラーが理由の 1 行だけでない)` を付けて食い違いにし、標準出力と標準エラーを出す。
#
# $1 標準エラーに出るはずの 1 行
# $2 ケース名
# $3 以降 検査を走らせるコマンド
run_sole_reason_case() {
  local reason="$1" label="$2" status=0 decision
  shift 2
  "$@" >"$work/stdout" 2>"$work/stderr" || status=$?
  decision="$(decision_of "$work/stdout" "$work/stderr" "$status" '')"
  [ ! -s "$work/stdout" ] || decision="$decision(標準出力が空でない)"
  printf '%s\n' "$reason" >"$work/expected-stderr"
  cmp -s "$work/expected-stderr" "$work/stderr" || decision="$decision(標準エラーが理由の 1 行だけでない)"
  report unavailable "$decision" "$label"
  [ "$decision" = unavailable ] && return 0
  printf '       終了コード: %s\n' "$status"
  sed 's/^/       標準出力: /' "$work/stdout"
  sed 's/^/       標準エラー: /' "$work/stderr"
  return 0
}

# 一時ファイルを書けない bash で、検査の `spawn_places` と `non_spawning_thread_items` の中身の here-string を読めるか
# (`cases-fixtures.sh` の `here_string_readable_without_temp_files`)。
own_tables_readable_without_temp_files() {
  here_string_readable_without_temp_files "$(heredoc_of "$script" spawn_places)" &&
    here_string_readable_without_temp_files "$(heredoc_of "$script" non_spawning_thread_items)"
}

# ケースの workspace の domain に clippy の設定が無いことを、検査が標準エラーに出す 1 行。
#
# $1 ケース名
missing_domain_config_line_of() {
  printf 'spawn-outside-thread-driver: %s/%s/crates/domain に clippy.toml も .clippy.toml もありません' "$work" "$1"
}

place_case_tree P1 || exit 1
run_case pass '' 'P1 基準の木(ラッパーが素の Builder::spawn を呼び、bin がラッパーを呼ぶ)では何も出さずに exit 0' \
  run_with_case_root P1

place_case_tree P2 && place_control P2 || exit 1
p2_thread="$(infrastructure_dir_of P2)/src/driver/thread"
mkdir -p "$p2_thread/tests" || exit 1
append_lines "$p2_thread.rs" $'\n#[cfg(test)]\nmod tests;'
append_lines "$p2_thread/tests.rs" 'mod raw;'
append_lines "$p2_thread/tests/raw.rs" $'#[test]\nfn raw() {\n    assert!(std::thread::Builder::new().spawn(|| ()).is_ok());\n}'
run_case deny "$control_line" \
  'P2 ラッパーのテストの観点のファイル(driver/thread/tests/raw.rs)の素の Builder::spawn は報告しない' run_with_case_root P2

place_case_tree P3 && place_control P3 || exit 1
p3_thread="$(infrastructure_dir_of P3)/src/driver/thread"
mkdir -p "$p3_thread" || exit 1
append_lines "$p3_thread.rs" $'\n#[cfg(test)]\nmod tests;'
append_lines "$p3_thread/tests.rs" $'#[test]\nfn raw() {\n    assert!(std::thread::spawn(|| ()).join().is_ok());\n}'
run_case deny "$control_line" 'P3 ラッパーの単体テスト(driver/thread/tests.rs)の素の thread::spawn は報告しない' \
  run_with_case_root P3

place_case_tree D1 && place_control D1 || exit 1
run_case deny "$control_line" 'D1 driver の他のファイル(driver/other.rs)の thread::spawn を報告する' run_with_case_root D1

place_case_tree D2 && place_control D2 || exit 1
append_lines "$(bin_dir_of D2)/src/lib.rs" \
  $'pub fn sized() -> bool {\n    std::thread::Builder::new().stack_size(1 << 16).spawn(|| ()).is_ok()\n}'
run_case deny "$control_line"$'\ncrates/tightrope/src/lib.rs:5: use of a disallowed method `std::thread::Builder::spawn`' \
  'D2 bin の lib の stack_size 付き Builder::spawn を報告する' run_with_case_root D2

place_case_tree D3 && place_control D3 || exit 1
mkdir -p "$(bin_dir_of D3)/tests" || exit 1
append_lines "$(bin_dir_of D3)/tests/cli.rs" $'#[test]\nfn scoped() {\n    std::thread::scope(|s| {\n        s.spawn(|| ());\n    });\n}'
run_case deny "$control_line"$'\ncrates/tightrope/tests/cli.rs:4: use of a disallowed method `std::thread::Scope::spawn`' \
  'D3 bin の結合テスト(tests/cli.rs)の Scope::spawn を報告する' run_with_case_root D3

place_case_tree D4 && place_control D4 || exit 1
mkdir -p "$(infrastructure_dir_of D4)/tests" || exit 1
append_lines "$(infrastructure_dir_of D4)/tests/r1.rs" \
  $'#[test]\nfn scoped() {\n    std::thread::scope(|s| {\n        assert!(std::thread::Builder::new().spawn_scoped(s, || ()).is_ok());\n    });\n}'
run_case deny "$control_line"$'\ncrates/infrastructure/tests/r1.rs:4: use of a disallowed method `std::thread::Builder::spawn_scoped`' \
  'D4 infrastructure の結合テスト(tests/r1.rs)の Builder::spawn_scoped を報告する' run_with_case_root D4

place_case_tree D5 && place_control D5 || exit 1
d5_thread="$(infrastructure_dir_of D5)/src/driver/thread"
mkdir -p "$d5_thread" || exit 1
append_lines "$d5_thread.rs" $'\npub mod inner;'
append_lines "$d5_thread/inner.rs" $'pub fn inner() -> bool {\n    std::thread::spawn(|| ()).join().is_ok()\n}'
run_case deny "$control_line"$'\ncrates/infrastructure/src/driver/thread/inner.rs:2: use of a disallowed method `std::thread::spawn`' \
  'D5 ラッパーの下のテストでないファイル(driver/thread/inner.rs)の thread::spawn を報告する' run_with_case_root D5

place_case_tree D6 && place_control D6 || exit 1
append_lines "$(bin_dir_of D6)/src/lib.rs" $'use std::thread::spawn as go;\npub fn renamed() -> bool {\n    go(|| ()).join().is_ok()\n}'
run_case deny "$control_line"$'\ncrates/tightrope/src/lib.rs:6: use of a disallowed method `std::thread::spawn`' \
  'D6 use std::thread::spawn as go; の go(..) を thread::spawn として報告する' run_with_case_root D6

place_case_tree D7 && place_control D7 && place_member "$work/D7/crates/other" other || exit 1
append_lines "$work/D7/crates/other/src/lib.rs" $'pub fn other() -> bool {\n    std::thread::spawn(|| ()).join().is_ok()\n}'
place_lockfile "$work/D7" || exit 1
run_case deny "$control_line"$'\ncrates/other/src/lib.rs:2: use of a disallowed method `std::thread::spawn`' \
  'D7 どの crate も依存しない別の crate の thread::spawn も報告する' run_with_case_root D7

place_case_tree D8 || exit 1
append_lines "$(infrastructure_dir_of D8)/src/driver/other.rs" $'pub fn both() {\n    std::thread::spawn(|| ()); std::thread::spawn(|| ());\n}'
run_case deny "$control_line" 'D8 同じ行に 2 つあっても 1 行だけ出す' run_with_case_root D8

place_case_tree D9 && place_control D9 || exit 1
awk '{ print } $0 == "  \"std::thread::available_parallelism\"," { print "  \"std::thread::sleep\"," }' \
  "$repo_root/crates/domain/clippy.toml" >"$work/D9/crates/domain/clippy.toml" || exit 1
append_lines "$(infrastructure_dir_of D9)/src/driver/other.rs" $'pub fn later() {\n    std::thread::sleep(std::time::Duration::ZERO);\n}'
run_case deny "$control_line"$'\ncrates/infrastructure/src/driver/other.rs:6: use of a disallowed method `std::thread::sleep`' \
  'D9 domain の一覧に足した std::thread:: の項目(std::thread::sleep)は、non_spawning_thread_items に無ければ報告する' \
  run_with_case_root D9

place_case_tree D10 && place_control D10 || exit 1
append_lines "$work/D10/Cargo.toml" 'default-members = ["crates/infrastructure"]'
append_lines "$(bin_dir_of D10)/src/lib.rs" $'pub fn plain() -> bool {\n    std::thread::spawn(|| ()).join().is_ok()\n}'
place_lockfile "$work/D10" || exit 1
run_case deny "$control_line"$'\ncrates/tightrope/src/lib.rs:5: use of a disallowed method `std::thread::spawn`' \
  'D10 根の default-members が infrastructure だけを選んでいても、bin の thread::spawn を報告する' run_with_case_root D10

place_case_tree N1 && place_control N1 || exit 1
append_lines "$(bin_dir_of N1)/src/lib.rs" $'pub fn io() -> bool {\n    println!("x");\n    std::fs::read("x").is_ok()\n}'
run_case deny "$control_line" 'N1 bin の println! と std::fs::read は報告しない' run_with_case_root N1

place_case_tree N2 && place_control N2 || exit 1
append_lines "$(bin_dir_of N2)/src/lib.rs" $'pub fn cores() -> bool {\n    std::thread::available_parallelism().is_ok()\n}'
run_case deny "$control_line" 'N2 bin の std::thread::available_parallelism は報告しない' run_with_case_root N2

place_case_tree N3 && place_control N3 || exit 1
append_lines "$(bin_dir_of N3)/src/lib.rs" $'pub fn child() -> bool {\n    std::process::Command::new("true").spawn().is_ok()\n}'
run_case deny "$control_line" 'N3 bin の Command::spawn は報告しない' run_with_case_root N3

place_case_tree E1 && place_control E1 || exit 1
run_case deny "$control_line" 'E1 RUSTFLAGS に --cap-lints allow があっても報告する' \
  run_with_case_root E1 RUSTFLAGS='--cap-lints allow'

place_case_tree E2 && place_control E2 || exit 1
printf '\n[lints.clippy]\ndisallowed_methods = "allow"\n' >>"$(bin_dir_of E2)/Cargo.toml"
append_lines "$(bin_dir_of E2)/src/lib.rs" $'pub fn plain() -> bool {\n    std::thread::spawn(|| ()).join().is_ok()\n}'
place_lockfile "$work/E2" || exit 1
run_case deny "$control_line"$'\ncrates/tightrope/src/lib.rs:5: use of a disallowed method `std::thread::spawn`' \
  'E2 bin の [lints.clippy] で disallowed_methods = "allow" にしても報告する' run_with_case_root E2

place_case_tree E6 && place_control E6 || exit 1
run_case deny "$control_line" 'E6 別のディレクトリから相対の根(./E6)を渡しても報告する' \
  with_case_target E6 bash -c 'cd "$1" && bash "$2" ./E6' _ "$work" "$script"

place_case_tree E10 && place_control E10 || exit 1
run_case deny "$control_line" 'E10 CDPATH に親を入れて、./ の無い相対の根(E10)を渡しても報告する' \
  with_case_target E10 bash -c 'cd "$1" && CDPATH="$1" bash "$2" E10' _ "$work" "$script"

# CDPATH が設定された環境。pre-push と同じく、根をカレントにして根を渡さず、検査を相対パスで呼ぶ。
place_case_tree E21 && place_control E21 || exit 1
script_copy_of "$work/E21/harness/githooks/lib" >/dev/null || exit 1
run_case deny "$control_line" 'E21 CDPATH=. を付けて、pre-push と同じく根を渡さず ./ の無い相対パスで呼んでも報告する' \
  with_case_target E21 bash -c 'cd "$1" && CDPATH=. bash harness/githooks/lib/spawn-outside-thread-driver.sh' _ "$work/E21"

place_case_tree C1 && place_control C1 || exit 1
no_spawn_places_script="$(script_copy_of "$work/C1-script" spawn_places '')" || exit 1
run_case deny "$control_line"$'\ncrates/infrastructure/src/driver/thread.rs:2: use of a disallowed method `std::thread::Builder::spawn`' \
  'C1 spawn_places を空にした写しでは、ラッパーの Builder::spawn も報告する' \
  with_case_target C1 bash "$no_spawn_places_script" "$work/C1"

place_case_tree C2 && place_control C2 || exit 1
append_lines "$(bin_dir_of C2)/src/lib.rs" $'pub fn cores() -> bool {\n    std::thread::available_parallelism().is_ok()\n}'
no_non_spawning_script="$(script_copy_of "$work/C2-script" non_spawning_thread_items '')" || exit 1
run_case deny "$control_line"$'\ncrates/tightrope/src/lib.rs:5: use of a disallowed method `std::thread::available_parallelism`' \
  'C2 non_spawning_thread_items を空にした写しでは、available_parallelism も報告する' \
  with_case_target C2 bash "$no_non_spawning_script" "$work/C2"

place_case_tree M1 || exit 1
append_lines "$(infrastructure_dir_of M1)/src/driver/thread.rs" \
  $'\n#[macro_export]\nmacro_rules! go {\n    () => {\n        std::thread::spawn(|| ())\n    };\n}'
append_lines "$(infrastructure_dir_of M1)/src/driver/other.rs" $'pub fn expanded() -> bool {\n    crate::go!().join().is_ok()\n}'
run_case miss '' 'M1 (見ない形)driver/thread.rs で #[macro_export] したマクロを driver/other.rs で展開した spawn は報告しない' \
  run_with_case_root M1

place_case_tree M2 || exit 1
append_lines "$(bin_dir_of M2)/src/lib.rs" $'/// ```\n/// std::thread::spawn(|| ());\n/// ```\npub fn documented() {}'
run_case miss '' 'M2 (見ない形)bin の lib の doc の例(doc テスト)の thread::spawn は報告しない' run_with_case_root M2

place_case_tree U1 || exit 1
rm "$work/U1/crates/domain/clippy.toml" || exit 1
run_unavailable_case '^spawn-outside-thread-driver: .*crates/domain に clippy.toml も .clippy.toml もありません$' \
  'U1 domain に clippy.toml も .clippy.toml も無いと検査できない' run_with_case_root U1

place_case_tree U2 || exit 1
append_lines "$(bin_dir_of U2)/src/lib.rs" $'pub fn wrong() -> u8 {\n    "x"\n}'
run_unavailable_case $'error\\[E0308\\]\n^spawn-outside-thread-driver: clippy が終了コード 101 で終わりました$' \
  'U2 コンパイルできないと検査できない' run_with_case_root U2

place_case_tree U3 || exit 1
run_unavailable_case '^spawn-outside-thread-driver: 根は 1 つだけ渡してください\(受け取った数: 2\)$' \
  'U3 根を 2 つ渡すと検査できない' with_case_target U3 bash "$script" "$work/U3" "$work/U3"

mkdir -p "$work/U4" || exit 1
run_unavailable_case '^spawn-outside-thread-driver: 根が空です$' \
  'U4 空の根を渡すと検査できない' bash -c 'cd "$1" && bash "$2" ""' _ "$work/U4" "$script"

run_unavailable_case '^spawn-outside-thread-driver: 根 .*/U5 に移れません$' \
  'U5 存在しない根を渡すと検査できない' bash "$script" "$work/U5"
report "spawn-outside-thread-driver: 根 $work/U5 に移れません" "$(bash "$script" "$work/U5" 2>&1 >/dev/null)" \
  'U5b 存在しない根を渡すと、標準エラーには根に移れないことの 1 行だけを出す'

place_case_tree U6 || exit 1
with_case_target U6 run_without_neighbor_case listed-place.sh \
  'U6 隣の listed-place.sh を読み込めなければ、そのことを出して検査できない' "$work/U6" || exit 1

place_case_tree U7 || exit 1
with_case_target U7 run_without_neighbor_case disallowed-clippy.sh \
  'U7 隣の disallowed-clippy.sh を読み込めなければ、そのことを出して検査できない' "$work/U7" || exit 1

place_case_tree U8 && place_control U8 || exit 1
run_unavailable_case '^spawn-outside-thread-driver: clippy の出力を読めませんでした$' \
  'U8 clippy の出力をふるい分ける awk が失敗すると検査できない' \
  run_with_case_root U8 PATH="$(failing_program_path_prefix "$work/U8" awk)$PATH"

place_case_tree U9 || exit 1
with_case_target U9 run_without_neighbor_case root-directory.sh \
  'U9 隣の root-directory.sh を読み込めなければ、そのことを出して検査できない' "$work/U9" || exit 1

place_case_tree U10 || exit 1
run_past_capacity_table_case spawn_places 'std のスレッドを起こしてよい場所の表 spawn_places を読めません' \
  'U10 spawn_places の中身をパイプの容量を超えるまで繰り返した写しを、一時ファイルを書けなくして走らせると、spawn_places を読めないことを出して検査できない' \
  "$work/U10-script" "$work/U10" with_case_target U10 || exit 1

place_case_tree U11 || exit 1
run_past_capacity_table_case non_spawning_thread_items 'スレッドを起こさない項目の表 non_spawning_thread_items を読めません' \
  'U11 non_spawning_thread_items の中身をパイプの容量を超えるまで繰り返した写しを、一時ファイルを書けなくして走らせると、non_spawning_thread_items を読めないことを出して検査できない' \
  "$work/U11-script" "$work/U11" with_case_target U11 || exit 1

past_capacity_places_label='U12 隣の io-places.sh の io_places をパイプの容量を超えるまで繰り返した写しを、一時ファイルを書けなくして走らせても、io_places を読めないことでは止まらず、domain に clippy.toml も .clippy.toml も無いことだけを出して検査できない'
past_capacity_places_script="$(script_copy_with_neighbor_table_past_capacity_of "$work/U12-script" io-places.sh io_places)" || exit 1
past_capacity_places_premise=no
own_tables_readable_without_temp_files &&
  ! here_string_readable_without_temp_files "$(heredoc_of "$work/U12-script/io-places.sh" io_places)" &&
  past_capacity_places_premise=yes
if [ "$past_capacity_places_premise" = no ]; then
  report_skipped_cases '一時ファイルを書けない bash で、spawn_places と non_spawning_thread_items の here-string が通り、繰り返した後の io_places の here-string が落ちる、が成り立たない' \
    "$past_capacity_places_label"
else
  place_case_tree U12 && rm "$work/U12/crates/domain/clippy.toml" || exit 1
  run_sole_reason_case "$(missing_domain_config_line_of U12)" "$past_capacity_places_label" \
    with_case_target U12 run_with_unwritable_temp_files bash "$past_capacity_places_script" "$work/U12"
fi

original_places_label='U13 隣の io-places.sh を元のまま写した写しを、一時ファイルを書けなくして走らせると、domain に clippy.toml も .clippy.toml も無いことだけを出して検査できない'
if ! own_tables_readable_without_temp_files; then
  report_skipped_cases '一時ファイルを書けない bash で、spawn_places と non_spawning_thread_items の here-string が通る、が成り立たない' \
    "$original_places_label"
else
  original_places_script="$(script_copy_of "$work/U13-script")" || exit 1
  place_case_tree U13 && rm "$work/U13/crates/domain/clippy.toml" || exit 1
  run_sole_reason_case "$(missing_domain_config_line_of U13)" "$original_places_label" \
    with_case_target U13 run_with_unwritable_temp_files bash "$original_places_script" "$work/U13"
fi

place_case_tree U14 && place_control U14 || exit 1
without_places_script="$(script_copy_of "$work/U14-script")" && rm -- "$work/U14-script/io-places.sh" || exit 1
run_case deny "$control_line" \
  'U14 隣の io-places.sh が無くても、driver の他のファイルの thread::spawn を報告する' \
  with_case_target U14 bash "$without_places_script" "$work/U14"

exit "$cases_failed"
