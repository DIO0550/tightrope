#!/usr/bin/env bash
#
# infrastructure の driver の外の I/O の検査(`io-outside-driver.sh`)の判定表。
#
# ケースごとに使い捨ての workspace を `$work/<ケース名>` に組み、根を引数に渡して、本物の cargo で検査を走らせる
# (`run_with_case_root`)。target もケースごとに `$work/<ケース名>/target` に分ける(`with_case_target`)。基準の
# workspace(`place_case_tree`)は `place_member` で置いた domain と infrastructure の 2 つの crate を持ち、domain には
# 実物の `crates/domain/clippy.toml` を写す。infrastructure は driver.rs に I/O の呼び出しを 1 つ、translation.rs に
# I/O でないメソッドの呼び出しを 1 つ持つ。Cargo.lock は `place_lockfile` で置き、Cargo.toml を書き換えたケースは
# 置き直す。多くのケースは translation.rs の 5 行目に I/O の呼び出しを 1 つ足し(`place_control`)、その 1 行だけが
# 報告される(`control_line`)かで照らす。I/O を呼ぶ関数とテストは `append_io_function` / `append_io_test` で足す。
# 1 ケースの判定の綴りと照らし方は `cases-allowlist.sh` の `decision_of`。U1〜U13 は、検査できなかった理由が
# 標準エラーに出るかまで照らす(`cases-allowlist.sh` の `run_unavailable_case`)。M1〜M4 は見ない形で、M1〜M3 は
# 何も報告されない(`miss`)こと、M4 は対照の 1 行だけが報告されることを照らす。E11〜E20 は rustc のラッパ・cargo の別名・
# `CARGO` を渡しても対照の 1 行が報告されるかを照らし、別名は何も出さずに exit 0 で終わる bin のクレート(`noop_crate`)を
# `cargo run` で起動する。名前に「(塞がなくてよい)」と付けた E17〜E20 は、検査を走らせる側で塞がなくても検査が外れない経路。
# 走らせ方の例外は 4 つ。E6 は別のディレクトリから相対の根を渡し、U4 は根を 2 つ、U5 は空の根、U7 は無い根を渡す。
# U7b は U7 と同じ根を渡し、標準エラーが根に移れないことの 1 行だけかを照らす。
# 上の 4 つのほかに、E10 も別のディレクトリから相対の根を渡すが、`./` を付けず、根の親を `CDPATH` に入れて渡す。
# E21 は根に `harness/githooks/lib/` を組んで検査の写しを、隣の、実体が通常のファイルの `*.sh` ごと置き、pre-push と同じく
# 根をカレントにして根を渡さず、検査を `./` の無い相対パスで、`CDPATH=.` を付けて呼ぶ。
# U8 は `run_with_case_root` に渡す PATH で、検査を走らせるコマンドにだけ失敗する awk(`failing_program_path_prefix`)を先に置く。
# U9〜U11・U13 は `run_without_neighbor_case` で呼ぶ(除くのはそれぞれ `io-places.sh`・`disallowed-clippy.sh`・`root-directory.sh`・
# `listed-place.sh`)。
# U12 は一時ファイルを書けなくして `BASH_COMPAT=50` を付けた bash(`cases-fixtures.sh` の `run_compat50_bash_with_unwritable_temp_files`)で
# 呼ぶ。U12 は、同じ bash で 1 行のヒアドキュメントが落ちることを先に確かめ(`heredoc_readable_in_compat50_without_temp_files`)、
# 成り立たなければ飛ばしたことを `skip` の行で出す。
# C で始まるケースは検査を走らせず、`io-places.sh` と `folder-deps.sh`(または `folder-deps.sh` の写し)の本文の
# ヒアドキュメントと、`clippy-config-cases.sh`(またはその写し)の `io_crates=(…)` の行を読んで照らす。
#
# 使い方: bash harness/githooks/lib/io-outside-driver-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$here/../../.." && pwd)"
script="$here/io-outside-driver.sh"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 検査が違反を報告するときの見出し。
heading='^infrastructure の driver の外で I/O を使っています'

# `place_control` が足す I/O の呼び出しを報告する行。
control_line='crates/infrastructure/src/translation.rs:5: use of a disallowed method `std::path::Path::is_dir`'

# ケースの workspace の infrastructure の crate のディレクトリを出す。
#
# $1 ケース名
infrastructure_dir_of() {
  printf '%s/%s/crates/infrastructure' "$work" "$1"
}

# ファイルの末尾に、`&Path` にメソッドを呼ぶ関数 `here` を足す(ファイルが無ければ作る)。呼び出しは足した 2 行目。
#
# $1 ファイルのパス
# $2 呼ぶメソッド
append_io_function() {
  printf 'pub fn here(p: &std::path::Path) -> bool {\n    p.%s()\n}\n' "$2" >>"$1"
}

# ファイルの末尾に、`Path` にメソッドを呼ぶテスト `here` を足す(ファイルが無ければ作る)。呼び出しは足した 3 行目。
#
# $1 ファイルのパス
# $2 呼ぶメソッド
append_io_test() {
  printf '#[test]\nfn here() {\n    assert!(!std::path::Path::new("x").%s());\n}\n' "$2" >>"$1"
}

# ケースの workspace に基準の木を置く。根は `members = ["crates/*"]`、domain は `place_member` の crate に実物の
# `crates/domain/clippy.toml` を足したもの、infrastructure は `place_member` の crate の src を、`pub mod driver;` /
# `pub mod translation;` だけの lib.rs、`Path::exists` を呼ぶ driver.rs、`Path::extension` を呼ぶ 3 行の translation.rs
# で上書きしたもの。最後に Cargo.lock を置く。
#
# $1 ケース名
place_case_tree() {
  local tree="$work/$1" infrastructure
  infrastructure="$(infrastructure_dir_of "$1")"
  place_member "$tree/crates/domain" domain && place_member "$infrastructure" infrastructure || return 1
  printf '[workspace]\nmembers = ["crates/*"]\nresolver = "3"\n' >"$tree/Cargo.toml"
  cp "$repo_root/crates/domain/clippy.toml" "$tree/crates/domain/clippy.toml" || return 1
  printf 'pub mod driver;\npub mod translation;\n' >"$infrastructure/src/lib.rs"
  : >"$infrastructure/src/driver.rs"
  append_io_function "$infrastructure/src/driver.rs" exists
  printf 'pub fn extension(p: &std::path::Path) -> Option<&std::ffi::OsStr> {\n    p.extension()\n}\n' \
    >"$infrastructure/src/translation.rs"
  place_lockfile "$tree"
}

# ケースの workspace の translation.rs の末尾に行を足す。
#
# $1 ケース名
# $2 足す行
append_translation() {
  printf '%s\n' "$2" >>"$(infrastructure_dir_of "$1")/src/translation.rs"
}

# 基準の translation.rs の末尾に、5 行目で `Path::is_dir` を呼ぶ関数を足す(報告は `control_line`)。
#
# $1 ケース名
place_control() {
  append_translation "$1" $'pub fn control(p: &std::path::Path) -> bool {\n    p.is_dir()\n}'
}

# 基準の木に対照(`place_control`)と、`Path::exists` を呼ぶ別の crate `other`(crates/other)を置く。Cargo.lock は
# 置き直さないので、呼び出し側が依存を足してから `place_lockfile` で置き直す。
#
# $1 ケース名
place_case_tree_with_other() {
  place_case_tree "$1" && place_control "$1" && place_member "$work/$1/crates/other" other || return 1
  append_io_function "$work/$1/crates/other/src/lib.rs" exists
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

place_case_tree P1 || exit 1
run_case pass '' 'P1 基準の木では何も出さずに exit 0' run_with_case_root P1

place_case_tree P2 && place_control P2 || exit 1
mkdir -p "$(infrastructure_dir_of P2)/src/driver/a" || exit 1
printf '\npub mod a;\n' >>"$(infrastructure_dir_of P2)/src/driver.rs"
printf 'pub mod b;\n' >"$(infrastructure_dir_of P2)/src/driver/a.rs"
append_io_function "$(infrastructure_dir_of P2)/src/driver/a/b.rs" is_file
run_case deny "$control_line" 'P2 driver の下の深いファイル(src/driver/a/b.rs)の I/O は報告しない' run_with_case_root P2

place_case_tree P3 && place_control P3 || exit 1
mkdir -p "$(infrastructure_dir_of P3)/src/driver" || exit 1
printf '\n#[cfg(test)]\nmod tests;\n' >>"$(infrastructure_dir_of P3)/src/driver.rs"
append_io_test "$(infrastructure_dir_of P3)/src/driver/tests.rs" is_file
run_case deny "$control_line" 'P3 driver の単体テスト(src/driver/tests.rs)の I/O は報告しない' run_with_case_root P3

place_case_tree P4 && place_control P4 || exit 1
mkdir -p "$(infrastructure_dir_of P4)/tests" || exit 1
append_io_test "$(infrastructure_dir_of P4)/tests/r1.rs" is_file
run_case deny "$control_line" 'P4 結合テスト(crates/infrastructure/tests/r1.rs)の I/O は報告しない' run_with_case_root P4

place_case_tree P5 && place_control P5 || exit 1
mv "$work/P5/crates/domain/clippy.toml" "$work/P5/crates/domain/.clippy.toml" || exit 1
run_case deny "$control_line" 'P5 domain が .clippy.toml だけを持つときも、その一覧で照らす' run_with_case_root P5

place_case_tree P6 || exit 1
append_translation P6 $'pub fn unused() {\n    let x = 1;\n}'
run_case pass '' 'P6 禁止の項目でない warning(未使用の変数)だけなら何も出さない' run_with_case_root P6

place_case_tree_with_other P7 && place_lockfile "$work/P7" || exit 1
run_case deny "$control_line" 'P7 infrastructure が依存しない、I/O を持つ別の crate は報告しない' run_with_case_root P7

place_case_tree_with_other P8 || exit 1
printf 'other = { path = "../other" }\n' >>"$(infrastructure_dir_of P8)/Cargo.toml"
place_lockfile "$work/P8" || exit 1
run_case deny "$control_line" 'P8 infrastructure が path で依存する、I/O を持つ crate は報告しない' run_with_case_root P8

place_case_tree D1 || exit 1
append_io_function "$(infrastructure_dir_of D1)/src/translation.rs" exists
run_case deny 'crates/infrastructure/src/translation.rs:5: use of a disallowed method `std::path::Path::exists`' \
  'D1 translation で &Path に exists を呼ぶとその行を報告し、driver.rs の I/O は報告しない' run_with_case_root D1

place_case_tree D2 || exit 1
append_translation D2 $'pub fn listed(p: &std::path::PathBuf) -> bool {\n    p.read_dir().is_ok()\n}'
run_case deny 'crates/infrastructure/src/translation.rs:5: use of a disallowed method `std::path::Path::read_dir`' \
  'D2 &PathBuf に read_dir を呼ぶと Path::read_dir として報告する' run_with_case_root D2

place_case_tree D3 || exit 1
append_translation D3 $'pub fn input() -> bool {\n    std::io::stdin().lines().next().is_some()\n}'
run_case deny $'crates/infrastructure/src/translation.rs:5: use of a disallowed method `std::io::Stdin::lines`\ncrates/infrastructure/src/translation.rs:5: use of a disallowed method `std::io::stdin`' \
  'D3 std::io::stdin を呼ぶと報告し、戻り値に型名を書かずに呼んだ lines も Stdin::lines として報告する' run_with_case_root D3

place_case_tree D4 || exit 1
append_translation D4 $'pub fn shown() {\n    println!("x");\n}'
run_case deny 'crates/infrastructure/src/translation.rs:5: use of a disallowed macro `std::println`' \
  'D4 println! を呼ぶと報告する' run_with_case_root D4

place_case_tree D5 || exit 1
append_translation D5 $'pub fn home() -> bool {\n    std::env::var("HOME").is_ok()\n}'
run_case deny 'crates/infrastructure/src/translation.rs:5: use of a disallowed method `std::env::var`' \
  'D5 std::env::var を呼ぶと報告する' run_with_case_root D5

place_case_tree D6 || exit 1
append_translation D6 $'pub fn connected() -> bool {\n    std::net::TcpStream::connect("127.0.0.1:9").is_ok()\n}'
run_case deny 'crates/infrastructure/src/translation.rs:5: use of a disallowed type `std::net::TcpStream`' \
  'D6 std::net::TcpStream を使うと報告する' run_with_case_root D6

place_case_tree D7 || exit 1
printf 'pub mod adapter;\n' >>"$(infrastructure_dir_of D7)/src/lib.rs"
printf 'use std::io::*;\n\npub fn flushed() -> Result<()> {\n    stdout().flush()\n}\n' >"$(infrastructure_dir_of D7)/src/adapter.rs"
run_case deny $'crates/infrastructure/src/adapter.rs:4: use of a disallowed method `std::io::Write::flush`\ncrates/infrastructure/src/adapter.rs:4: use of a disallowed method `std::io::stdout`' \
  'D7 adapter で use std::io::*; の後に stdout() を呼ぶと報告し、glob で取り込んだ Write の flush も報告する' run_with_case_root D7

place_case_tree D8 || exit 1
append_io_function "$(infrastructure_dir_of D8)/src/lib.rs" is_file
run_case deny 'crates/infrastructure/src/lib.rs:4: use of a disallowed method `std::path::Path::is_file`' \
  'D8 crate の根(lib.rs)の I/O を報告する' run_with_case_root D8

place_case_tree D9 || exit 1
append_translation D9 $'#[cfg(test)]\nmod tests;'
mkdir -p "$(infrastructure_dir_of D9)/src/translation" || exit 1
append_io_test "$(infrastructure_dir_of D9)/src/translation/tests.rs" exists
run_case deny 'crates/infrastructure/src/translation/tests.rs:3: use of a disallowed method `std::path::Path::exists`' \
  'D9 translation の単体テスト(src/translation/tests.rs)の I/O を報告する' run_with_case_root D9

place_case_tree D10 || exit 1
printf 'pub mod drivers;\n' >>"$(infrastructure_dir_of D10)/src/lib.rs"
mkdir -p "$(infrastructure_dir_of D10)/src/drivers" || exit 1
printf 'pub mod r1;\n' >"$(infrastructure_dir_of D10)/src/drivers.rs"
append_io_function "$(infrastructure_dir_of D10)/src/drivers/r1.rs" exists
run_case deny 'crates/infrastructure/src/drivers/r1.rs:2: use of a disallowed method `std::path::Path::exists`' \
  'D10 driver で始まる別のフォルダ(src/drivers/r1.rs)の I/O を報告する' run_with_case_root D10

place_case_tree D11 || exit 1
append_translation D11 $'pub fn both(p: &std::path::Path, q: &std::path::Path) -> bool {\n    p.exists() && q.exists()\n}'
run_case deny 'crates/infrastructure/src/translation.rs:5: use of a disallowed method `std::path::Path::exists`' \
  'D11 同じ行に同じ項目の呼び出しが 2 つあっても 1 行だけ出す' run_with_case_root D11

place_case_tree D12 || exit 1
printf '\npub fn entries_of(p: &std::path::Path) -> std::io::Result<std::fs::ReadDir> {\n    std::fs::read_dir(p)\n}\n' \
  >>"$(infrastructure_dir_of D12)/src/driver.rs"
append_translation D12 $'pub fn total(p: &std::path::Path) -> std::io::Result<u64> {\n    let mut total = 0;\n    for entry in crate::driver::entries_of(p)? {\n        total += entry?.metadata()?.len();\n    }\n    Ok(total)\n}'
run_case deny 'crates/infrastructure/src/translation.rs:7: use of a disallowed method `std::fs::DirEntry::metadata`' \
  'D12 driver から受け取った ReadDir の要素に、型名を書かずに metadata を呼ぶと DirEntry::metadata として報告し、for の行(ReadDir の Iterator::next)は報告しない' \
  run_with_case_root D12

place_case_tree D13 || exit 1
printf '\npub fn reader_of() -> Box<dyn std::io::Read> {\n    Box::new(std::io::empty())\n}\n' >>"$(infrastructure_dir_of D13)/src/driver.rs"
append_translation D13 $'pub fn text() -> std::io::Result<String> {\n    use std::io::Read as _;\n    let mut text = String::new();\n    crate::driver::reader_of().read_to_string(&mut text)?;\n    Ok(text)\n}'
run_case deny 'crates/infrastructure/src/translation.rs:7: use of a disallowed method `std::io::Read::read_to_string`' \
  'D13 driver から受け取った dyn Read に、型名を書かずに read_to_string を呼ぶと Read::read_to_string として報告する' \
  run_with_case_root D13

place_case_tree D14 && place_control D14 || exit 1
append_translation D14 $'pub fn written() -> std::io::Result<Vec<u8>> {\n    use std::io::Write as _;\n    let mut out = Vec::new();\n    writeln!(out, "x")?;\n    Ok(out)\n}\npub fn text() -> Result<String, std::fmt::Error> {\n    use std::fmt::Write as _;\n    let mut text = String::new();\n    writeln!(text, "x")?;\n    Ok(text)\n}'
run_case deny "$control_line"$'\ncrates/infrastructure/src/translation.rs:10: use of a disallowed method `std::io::Write::write_fmt`' \
  'D14 Vec<u8> への writeln! は展開した Write::write_fmt として報告し、String への writeln!(std::fmt::Write)は報告しない' \
  run_with_case_root D14

place_case_tree D15 || exit 1
append_translation D15 $'pub fn spawned() -> bool {\n    let plain = std::thread::spawn(|| ()).join().is_ok();\n    let built = std::thread::Builder::new().stack_size(1 << 16).spawn(|| ()).is_ok();\n    std::thread::scope(|s| {\n        s.spawn(|| ());\n        plain && built && std::thread::Builder::new().stack_size(1 << 16).spawn_scoped(s, || ()).is_ok()\n    })\n}'
run_case deny $'crates/infrastructure/src/translation.rs:5: use of a disallowed method `std::thread::spawn`\ncrates/infrastructure/src/translation.rs:6: use of a disallowed method `std::thread::Builder::spawn`\ncrates/infrastructure/src/translation.rs:8: use of a disallowed method `std::thread::Scope::spawn`\ncrates/infrastructure/src/translation.rs:9: use of a disallowed method `std::thread::Builder::spawn_scoped`' \
  'D15 スレッドを起こす std::thread::spawn・Scope::spawn・Builder::spawn・Builder::spawn_scoped を報告し、stack_size を指定した Builder の spawn / spawn_scoped も報告する' \
  run_with_case_root D15

place_case_tree E1 && place_control E1 || exit 1
run_case deny "$control_line" 'E1 RUSTFLAGS に --cap-lints allow があっても報告する' \
  run_with_case_root E1 RUSTFLAGS='--cap-lints allow'

place_case_tree E2 && place_control E2 || exit 1
printf '\n[lints.clippy]\nunwrap_used = "deny"\n' >>"$(infrastructure_dir_of E2)/Cargo.toml"
append_translation E2 $'pub fn first(v: &[u8]) -> u8 {\n    *v.first().unwrap()\n}'
place_lockfile "$work/E2" || exit 1
run_case deny "$control_line" \
  'E2 infrastructure の [lints.clippy] で unwrap_used = "deny" にして translation に unwrap があっても、検査できないにならずに I/O だけを報告する' \
  run_with_case_root E2

place_case_tree E3 || exit 1
printf '\n[lints.clippy]\ndisallowed_methods = "allow"\ndisallowed_macros = "allow"\ndisallowed_types = "allow"\n' \
  >>"$(infrastructure_dir_of E3)/Cargo.toml"
place_lockfile "$work/E3" && place_control E3 || exit 1
append_translation E3 $'pub fn shown() {\n    println!("x");\n}\npub fn connected() -> bool {\n    std::net::TcpStream::connect("127.0.0.1:9").is_ok()\n}'
run_case deny "$control_line"$'\ncrates/infrastructure/src/translation.rs:8: use of a disallowed macro `std::println`\ncrates/infrastructure/src/translation.rs:11: use of a disallowed type `std::net::TcpStream`' \
  'E3 [lints.clippy] で disallowed_methods / disallowed_macros / disallowed_types を allow にしても、method・macro・type を 1 件ずつ報告する' \
  run_with_case_root E3

place_case_tree E4 && place_control E4 || exit 1
mkdir -p "$work/E4/empty" || exit 1
run_case deny "$control_line" 'E4 一覧の無いディレクトリを外から CLIPPY_CONF_DIR に渡しても報告する' \
  run_with_case_root E4 CLIPPY_CONF_DIR="$work/E4/empty"

place_case_tree E5 && place_control E5 || exit 1
run_case deny "$control_line" 'E5 CARGO_TERM_COLOR=always でも報告の行が同じ' run_with_case_root E5 CARGO_TERM_COLOR=always

place_case_tree E6 && place_control E6 || exit 1
run_case deny "$control_line" 'E6 別のディレクトリから相対の根(./E6)を渡しても報告する' \
  with_case_target E6 bash -c 'cd "$1" && bash "$2" ./E6' _ "$work" "$script"

place_case_tree E10 && place_control E10 || exit 1
run_case deny "$control_line" 'E10 CDPATH に親を入れて、./ の無い相対の根(E10)を渡しても報告する' \
  with_case_target E10 bash -c 'cd "$1" && CDPATH="$1" bash "$2" E10' _ "$work" "$script"

place_case_tree E7 && place_control E7 || exit 1
run_case deny "$control_line" 'E7 CARGO_ENCODED_RUSTFLAGS に --cap-lints allow があっても報告する' \
  run_with_case_root E7 CARGO_ENCODED_RUSTFLAGS=$'--cap-lints\x1fallow'

place_case_tree E8 && place_control E8 || exit 1
mkdir -p "$work/E8/.cargo" || exit 1
printf '[build]\nrustflags = ["--cap-lints", "allow"]\n' >"$work/E8/.cargo/config.toml"
run_case deny "$control_line" 'E8 根の .cargo/config.toml の [build] rustflags に --cap-lints allow があっても報告する' \
  run_with_case_root E8

place_case_tree E9 && place_control E9 || exit 1
printf '\n[workspace.lints.rust]\nwarnings = "allow"\n' >>"$work/E9/Cargo.toml"
printf '\n[lints]\nworkspace = true\n' >>"$(infrastructure_dir_of E9)/Cargo.toml"
place_lockfile "$work/E9" || exit 1
run_case deny "$control_line" 'E9 [workspace.lints.rust] の warnings = "allow" を継承しても報告する' run_with_case_root E9

# clippy の設定ファイルを持たないディレクトリと、`CLIPPY_CONF_DIR` をそこへ差し替える rustc のラッパ(`place_empty_config_wrapper`)。
empty_config_dir="$work/empty-config"
empty_config_wrapper="$work/wrappers/empty-config"
place_empty_config_wrapper "$empty_config_wrapper" "$empty_config_dir" || exit 1

# 何も出さずに exit 0 で終わる bin のクレート。`cargo run` で起動させる。
noop_crate="$work/noop"
place_locked_crate "$noop_crate" noop && printf 'fn main() {}\n' >"$noop_crate/src/main.rs" || exit 1
# clippy / check の別名に渡す値。`noop_crate` を `cargo run` で起動する。設定ファイルには TOML の配列(`noop_run_alias_toml`)で、
# 環境変数には空白で区切った 1 つの文字列で渡す。
noop_run_alias=(run --quiet --manifest-path "$noop_crate/Cargo.toml" --)
noop_run_alias_toml="$(printf '"%s", ' "${noop_run_alias[@]}")"
noop_run_alias_toml="[${noop_run_alias_toml%, }]"

place_case_tree E11 && place_control E11 || exit 1
run_case deny "$control_line" 'E11 RUSTC_WRAPPER に CLIPPY_CONF_DIR を差し替えるラッパを渡しても報告する' \
  run_with_case_root E11 RUSTC_WRAPPER="$empty_config_wrapper"

place_case_tree E12 && place_control E12 || exit 1
place_cargo_config "$work/E12" <<<"$(printf '[build]\nrustc-wrapper = "%s"' "$empty_config_wrapper")" || exit 1
run_case deny "$control_line" 'E12 根の .cargo/config.toml の [build] rustc-wrapper に同じラッパを書いても報告する' run_with_case_root E12

place_case_tree E13 && place_control E13 || exit 1
run_case deny "$control_line" 'E13 CARGO_BUILD_RUSTC_WRAPPER に同じラッパを渡しても報告する' \
  run_with_case_root E13 CARGO_BUILD_RUSTC_WRAPPER="$empty_config_wrapper"

place_case_tree E14 && place_control E14 || exit 1
place_cargo_config "$work/E14" <<<"$(printf '[alias]\nclippy = %s' "$noop_run_alias_toml")" || exit 1
run_case deny "$control_line" 'E14 根の .cargo/config.toml の [alias] で clippy を何もしない bin の cargo run にしても報告する' \
  run_with_case_root E14

place_case_tree E15 && place_control E15 || exit 1
run_case deny "$control_line" 'E15 CARGO_ALIAS_CLIPPY で clippy を同じ cargo run にしても報告する' \
  run_with_case_root E15 CARGO_ALIAS_CLIPPY="${noop_run_alias[*]}"

place_case_tree E16 && place_control E16 || exit 1
run_case deny "$control_line" 'E16 CARGO=/bin/true でも報告する' run_with_case_root E16 CARGO=/bin/true

place_case_tree E17 && place_control E17 || exit 1
run_case deny "$control_line" 'E17 (塞がなくてよい)RUSTC_WORKSPACE_WRAPPER に同じラッパを渡しても報告する' \
  run_with_case_root E17 RUSTC_WORKSPACE_WRAPPER="$empty_config_wrapper"

place_case_tree E18 && place_control E18 || exit 1
place_cargo_config "$work/E18" <<<"$(printf '[build]\nrustc-workspace-wrapper = "%s"' "$empty_config_wrapper")" || exit 1
run_case deny "$control_line" 'E18 (塞がなくてよい)根の .cargo/config.toml の [build] rustc-workspace-wrapper に同じラッパを書いても報告する' \
  run_with_case_root E18

place_case_tree E19 && place_control E19 || exit 1
place_cargo_config "$work/E19" <<<"$(printf '[alias]\ncheck = %s' "$noop_run_alias_toml")" || exit 1
run_case deny "$control_line" 'E19 (塞がなくてよい)根の .cargo/config.toml の [alias] で check を同じ cargo run にしても報告する' \
  run_with_case_root E19

place_case_tree E20 && place_control E20 || exit 1
run_case deny "$control_line" 'E20 (塞がなくてよい)CARGO_ALIAS_CHECK で check を同じ cargo run にしても報告する' \
  run_with_case_root E20 CARGO_ALIAS_CHECK="${noop_run_alias[*]}"

# CDPATH が設定された環境。pre-push と同じく、根をカレントにして根を渡さず、検査を相対パスで呼ぶ。
place_case_tree E21 && place_control E21 || exit 1
script_copy_of "$work/E21/harness/githooks/lib" >/dev/null || exit 1
run_case deny "$control_line" 'E21 CDPATH=. を付けて、pre-push と同じく根を渡さず ./ の無い相対パスで呼んでも報告する' \
  with_case_target E21 bash -c 'cd "$1" && CDPATH=. bash harness/githooks/lib/io-outside-driver.sh' _ "$work/E21"

place_case_tree U1 || exit 1
rm "$(infrastructure_dir_of U1)/Cargo.toml" || exit 1
run_unavailable_case '^io-outside-driver: .*crates/infrastructure/Cargo.toml がありません$' \
  'U1 crates/infrastructure/Cargo.toml が無いと検査できない' run_with_case_root U1

place_case_tree U2 || exit 1
rm "$work/U2/crates/domain/clippy.toml" || exit 1
run_unavailable_case '^io-outside-driver: .*crates/domain に clippy.toml も .clippy.toml もありません$' \
  'U2 domain に clippy.toml も .clippy.toml も無いと検査できない' run_with_case_root U2

place_case_tree U3 || exit 1
append_translation U3 $'pub fn wrong() -> u8 {\n    "x"\n}'
run_unavailable_case $'error\\[E0308\\]\n^io-outside-driver: clippy が終了コード 101 で終わりました$' \
  'U3 コンパイルできないと検査できない' run_with_case_root U3

place_case_tree U4 || exit 1
run_unavailable_case '^io-outside-driver: 根は 1 つだけ渡してください\(受け取った数: 2\)$' \
  'U4 根を 2 つ渡すと検査できない' with_case_target U4 bash "$script" "$work/U4" "$work/U4"

mkdir -p "$work/U5" || exit 1
run_unavailable_case '^io-outside-driver: 根が空です$' \
  'U5 空の根を渡すと検査できない' bash -c 'cd "$1" && bash "$2" ""' _ "$work/U5" "$script"

place_case_tree U6 && place_control U6 || exit 1
rm "$work/U6/Cargo.lock" || exit 1
run_unavailable_case $'--locked was passed to prevent this\n^io-outside-driver: clippy が終了コード 101 で終わりました$' \
  'U6 Cargo.lock が無いと検査できない' run_with_case_root U6

# ケースの workspace に Cargo.lock があるかを出す。あれば `present`、無ければ `absent`。
#
# $1 ケース名
lock_state_of() {
  if [ -e "$work/$1/Cargo.lock" ]; then
    echo present
    return 0
  fi
  echo absent
}

report absent "$(lock_state_of U6)" 'U6b U6 の後も Cargo.lock を作っていない'

run_unavailable_case '^io-outside-driver: 根 .*/U7 に移れません$' \
  'U7 存在しない根を渡すと検査できない' bash "$script" "$work/U7"
report "io-outside-driver: 根 $work/U7 に移れません" "$(bash "$script" "$work/U7" 2>&1 >/dev/null)" \
  'U7b 存在しない根を渡すと、標準エラーには根に移れないことの 1 行だけを出す'

place_case_tree U8 && place_control U8 || exit 1
run_unavailable_case '^io-outside-driver: clippy の出力を読めませんでした$' \
  'U8 clippy の出力をふるい分ける awk が失敗すると検査できない' \
  run_with_case_root U8 PATH="$(failing_program_path_prefix "$work/U8" awk)$PATH"

place_case_tree U9 || exit 1
with_case_target U9 run_without_neighbor_case io-places.sh \
  'U9 隣の io-places.sh を読み込めなければ、そのことを出して検査できない' "$work/U9" || exit 1

place_case_tree U10 || exit 1
with_case_target U10 run_without_neighbor_case disallowed-clippy.sh \
  'U10 隣の disallowed-clippy.sh を読み込めなければ、そのことを出して検査できない' "$work/U10" || exit 1

place_case_tree U11 || exit 1
with_case_target U11 run_without_neighbor_case root-directory.sh \
  'U11 隣の root-directory.sh を読み込めなければ、そのことを出して検査できない' "$work/U11" || exit 1

compat_label='U12 一時ファイルを書けなくして BASH_COMPAT=50 で走らせると、隣の io-places.sh の io_places を読めないので、io-places.sh を読み込めないことを出して検査できない'
if heredoc_readable_in_compat50_without_temp_files; then
  report_skipped_cases '一時ファイルを書けなくして BASH_COMPAT=50 を付けた bash で、1 行のヒアドキュメントが落ちる、が成り立たない' \
    "$compat_label"
else
  place_case_tree U12 || exit 1
  run_unavailable_case "^$(literal_ere_of "io-outside-driver: $here/io-places.sh を読み込めません")\$" \
    "$compat_label" with_case_target U12 run_compat50_bash_with_unwritable_temp_files "$script" "$work/U12"
fi

place_case_tree U13 || exit 1
with_case_target U13 run_without_neighbor_case listed-place.sh \
  'U13 隣の listed-place.sh を読み込めなければ、そのことを出して検査できない' "$work/U13" || exit 1

place_case_tree M1 || exit 1
printf '\n#[macro_export]\nmacro_rules! read_env {\n    ($name:expr) => {\n        std::env::var($name).is_ok()\n    };\n}\n' \
  >>"$(infrastructure_dir_of M1)/src/driver.rs"
append_translation M1 $'pub fn home() -> bool {\n    crate::read_env!("HOME")\n}'
run_case miss '' 'M1 (見ない形)driver で #[macro_export] したマクロを translation から呼ぶ std::env::var は報告しない' \
  run_with_case_root M1

place_case_tree M2 && place_control M2 || exit 1
mkdir -p "$work/M2/.cargo" "$work/M2/empty" || exit 1
printf '[env]\nCLIPPY_CONF_DIR = { value = "empty", force = true, relative = true }\n' >"$work/M2/.cargo/config.toml"
run_case miss '' 'M2 (見ない形)根の .cargo/config.toml の [env] で CLIPPY_CONF_DIR を force すると報告しない' \
  run_with_case_root M2

place_case_tree M3 && place_control M3 || exit 1
mkdir -p "$work/M3/.cargo" || exit 1
printf '[env]\nCLIPPY_ARGS = { value = "--cap-lints__CLIPPY_HACKERY__allow__CLIPPY_HACKERY__", force = true }\n' \
  >"$work/M3/.cargo/config.toml"
run_case miss '' 'M3 (見ない形)根の .cargo/config.toml の [env] で CLIPPY_ARGS を force すると報告しない' \
  run_with_case_root M3

place_case_tree M4 && place_control M4 || exit 1
printf '\npub type Handle = std::fs::File;\n' >>"$(infrastructure_dir_of M4)/src/driver.rs"
append_translation M4 $'pub fn opened() -> bool {\n    crate::driver::Handle::open("x").is_ok()\n}'
run_case deny "$control_line" \
  'M4 (見ない形)driver で付けた型の別名(pub type Handle = std::fs::File;)を通して translation で Handle::open("x") を呼ぶ I/O は報告しない' \
  run_with_case_root M4

# `io-places.sh` の `io_places` を、並べ替えて出す。
#
# $1 `io-places.sh` のパス
io_places_of() {
  heredoc_of "$1" io_places | LC_ALL=C sort
}

# clippy-config-cases.sh の `io_crates`(I/O を持ってよい crate)の名前を、1 行 1 つで出す。1 行に書いた
# `io_crates=(…)` が無ければ何も出さない。
#
# $1 `clippy-config-cases.sh` のパス
io_crates_of() {
  awk '/^io_crates=\(.*\)$/ { sub(/^io_crates=\(/, ""); sub(/\)$/, ""); n = split($0, names, " "); for (i = 1; i <= n; i++) print names[i] }' "$1"
}

# folder-deps.sh の許可表で I/O を許しうる相手を持つ行のうち、`io_crates` のうち infrastructure 以外の crate の行を除いた
# 場所を、`io_places` の綴り(ファイルはそのまま、フォルダは `<フォルダ>.rs` と `<フォルダ>/`)にして並べ替えて出す。
# 許可表を読めなければ何も出さない。I/O を許しうる相手とそれを書いてよい行は folder-deps.sh の `allowed_dependencies` の doc が持つ。
# 照らし方は、`std::` で始まる相手をどれも I/O を許しうるものとして数え(数え過ぎは食い違う側に倒れる)、相手を空白とタブで分ける。
#
# $1 `folder-deps.sh` のパス
# $2 `io_crates` の名前(1 行 1 つ)
folder_io_places_of() {
  heredoc_of "$1" allowed_dependencies | IO_CRATES="$2" awk -F '|' '
    function is_whole_io_crate_name(name) { return name != "" && name != "infrastructure" }
    function is_io_allowing_partner(word) { return word ~ /^std::/ || word == "*" }
    function names_io_partner(partners,   count, words, i) {
      count = split(partners, words, " ")
      for (i = 1; i <= count; i++) if (is_io_allowing_partner(words[i])) return 1
      return 0
    }
    function crate_of(place) { return substr(place, 1, index(place, "/") - 1) }
    function is_io_places_row(place, partners) { return names_io_partner(partners) && !(crate_of(place) in whole_io_crate) }
    BEGIN {
      count = split(ENVIRON["IO_CRATES"], names, "\n")
      for (i = 1; i <= count; i++) if (is_whole_io_crate_name(names[i])) whole_io_crate[names[i]]
    }
    is_io_places_row($1, $2) {
      place = "crates/" $1
      if (place ~ /\.rs$/) { print place; next }
      print place ".rs"
      print place "/"
    }
  ' | LC_ALL=C sort
}

# `io-places.sh` の `io_places` と、folder-deps.sh の許可表から出した場所に `crates/infrastructure/tests/` を足したものが一致するかを出す。
# どれかを読めなければ `読めない`、一致すれば `一致`、違えば `食い違う`。
#
# $1 `io-places.sh` のパス
# $2 `folder-deps.sh` のパス
# $3 `clippy-config-cases.sh` のパス
io_places_agreement_of() {
  local io_places io_crates table_places folder_places unreadable=no
  io_places="$(io_places_of "$1")"
  io_crates="$(io_crates_of "$3")"
  table_places="$(folder_io_places_of "$2" "$io_crates")"
  { [ -z "$io_places" ] || [ -z "$io_crates" ] || [ -z "$table_places" ]; } && unreadable=yes
  if [ "$unreadable" = yes ]; then
    echo 読めない
    return 0
  fi
  folder_places="$(printf '%s\ncrates/infrastructure/tests/\n' "$table_places" | LC_ALL=C sort)"
  if [ "$io_places" = "$folder_places" ]; then
    echo 一致
    return 0
  fi
  echo 食い違う
}

clippy_cases="$here/clippy-config-cases.sh"

mkdir -p "$work/copies" || exit 1
sed 's#^infrastructure/src/translation|application::dto$#& std::env#' "$here/folder-deps.sh" >"$work/copies/C2.sh" || exit 1
report 食い違う "$(io_places_agreement_of "$here/io-places.sh" "$work/copies/C2.sh" "$clippy_cases" 2>/dev/null)" \
  'C2 folder-deps.sh の写しで translation の行に std::env を足すと、io_places と食い違う'

sed 's#^infrastructure/src/translation|application::dto$#& std::net#' "$here/folder-deps.sh" >"$work/copies/C3.sh" || exit 1
report 食い違う "$(io_places_agreement_of "$here/io-places.sh" "$work/copies/C3.sh" "$clippy_cases" 2>/dev/null)" \
  'C3 folder-deps.sh の写しで translation の行に std::net を足すと、io_places と食い違う'

sed 's#^infrastructure/src/translation|application::dto$#& std::future_module#' "$here/folder-deps.sh" >"$work/copies/C4.sh" || exit 1
report 食い違う "$(io_places_agreement_of "$here/io-places.sh" "$work/copies/C4.sh" "$clippy_cases" 2>/dev/null)" \
  'C4 folder-deps.sh の写しで translation の行に std に後から足されるモジュール(std::future_module)を足すと、io_places と食い違う'

sed 's#^domain/src/entity|domain::value_object$#& std::f16#' "$here/folder-deps.sh" >"$work/copies/C5.sh" || exit 1
report 食い違う "$(io_places_agreement_of "$here/io-places.sh" "$work/copies/C5.sh" "$clippy_cases" 2>/dev/null)" \
  'C5 folder-deps.sh の写しで infrastructure の外(domain の entity の行)に std::f16 を足すと、io_places と食い違う'

sed 's#^domain/src/entity|domain::value_object$#domain/src/entity|* domain::value_object#' "$here/folder-deps.sh" >"$work/copies/C6.sh" || exit 1
report 食い違う "$(io_places_agreement_of "$here/io-places.sh" "$work/copies/C6.sh" "$clippy_cases" 2>/dev/null)" \
  'C6 folder-deps.sh の写しで I/O の crate でない domain の entity の行の、I/O を許さない相手より前に * を足すと(* domain::value_object)、io_places と食い違う'

sed 's#^tightrope/src/composition|\*$#tightrope/src/composition|std::fs#' "$here/folder-deps.sh" >"$work/copies/C7.sh" || exit 1
report 一致 "$(io_places_agreement_of "$here/io-places.sh" "$work/copies/C7.sh" "$clippy_cases" 2>/dev/null)" \
  'C7 folder-deps.sh の写しで infrastructure 以外の I/O の crate の行(tightrope の composition)の * を std::fs にしても、io_places と一致する'

sed 's#^io_crates=(infrastructure tightrope)$#io_crates=(infrastructure)#' "$clippy_cases" >"$work/copies/C8.sh" || exit 1
report 食い違う "$(io_places_agreement_of "$here/io-places.sh" "$here/folder-deps.sh" "$work/copies/C8.sh" 2>/dev/null)" \
  'C8 clippy-config-cases.sh の写しで io_crates から tightrope を消すと、tightrope の * の行が残り、io_places と食い違う'

awk '$0 == "io_crates=(infrastructure tightrope)" { print "io_crates=("; print "  infrastructure tightrope"; print ")"; next } { print }' \
  "$clippy_cases" >"$work/copies/C9.sh" || exit 1
report 読めない "$(io_places_agreement_of "$here/io-places.sh" "$here/folder-deps.sh" "$work/copies/C9.sh" 2>/dev/null)" \
  'C9 clippy-config-cases.sh の写しで io_crates を 1 行に書かないと、io_crates を読めない'

report 一致 "$(io_places_agreement_of "$here/io-places.sh" "$here/folder-deps.sh" "$clippy_cases" 2>/dev/null)" \
  'C10 io_places の全行が、folder-deps.sh の許可表で I/O を許しうる相手(std:: で始まる相手か *)を持つ行(clippy-config-cases.sh の io_crates のうち infrastructure 以外の crate の行を除く)と crates/infrastructure/tests/ に一致する'

tab=$'\t'
sed "s#^domain/src/entity|domain::value_object\$#&${tab}std::f16#" "$here/folder-deps.sh" >"$work/copies/C11.sh" || exit 1
report 食い違う "$(io_places_agreement_of "$here/io-places.sh" "$work/copies/C11.sh" "$clippy_cases" 2>/dev/null)" \
  'C11 folder-deps.sh の写しで domain の entity の行にタブで区切って std::f16 を足しても(domain::value_object<タブ>std::f16)、io_places と食い違う'


sed -e "s#^allowed_dependencies=\"\\\$(cat <<'allowed_dependencies'\$#allowed_dependencies=\"\$(cat <<'table'#" \
  -e 's#^allowed_dependencies$#table#' "$here/folder-deps.sh" >"$work/copies/C12.sh" || exit 1
report 読めない "$(io_places_agreement_of "$here/io-places.sh" "$work/copies/C12.sh" "$clippy_cases" 2>/dev/null)" \
  'C12 folder-deps.sh の写しで allowed_dependencies のヒアドキュメントの区切りの語を書き換えると(table)、許可表を読めない'

sed 's#^domain/src/entity|domain::value_object$#& std::*#' "$here/folder-deps.sh" >"$work/copies/C13.sh" || exit 1
report 食い違う "$(io_places_agreement_of "$here/io-places.sh" "$work/copies/C13.sh" "$clippy_cases" 2>/dev/null)" \
  'C13 folder-deps.sh の写しで domain の entity の行に std::* を足すと(domain::value_object std::*)、io_places と食い違う'

exit "$cases_failed"
