#!/usr/bin/env bash
#
# clippy の設定(根と crate ごとの clippy.toml・workspace の lint)の判定表。
#
# 実物の設定ファイル(根の Cargo.toml / Cargo.lock、根と各 crate の clippy.toml / .clippy.toml、各 crate の
# Cargo.toml)だけを写した workspace を使い捨ての置き場に組み、crate のディレクトリをカレントにして
# `rust-checks.sh clippy` を crate ごとに 2 回走らせる。各 crate の src/lib.rs は空で、実物のソースは写さない。
#   probe の run  place_probe_sources が置くソース(置くファイルの一覧はその doc)で走らせる。
#                 1 回の run に禁止を同居させるので終了コードでは照らさず、clippy の出力の見出し(`-->` が指す
#                 ファイルと、その直前の error / warning の行の組)で照らす(T1・T2・T4・T5・T7・T11・T12・T13)
#   例外の run    テストの中の unwrap() / expect() と、統合テストが `mod common;` で使う tests/common/mod.rs を
#                 置き、終了コードで照らす(T6)。食い違ったら、その run の error の行も出す
# T3 と T10 は実物の crate で clippy が読む設定ファイルを、T3 は根の clippy.toml の設定行と、T10 は
# disallowed-macros / disallowed-methods / disallowed-types に並ぶ項目を probe の表の項目と照らす。T1 が probe の表の
# 項目の欠けを、T10 が余分と欠けの両方を落とす。T8 は実物の crates/ を照らす。T9 は probe の表のケースが走ったかを見る。
#
# crate の一覧は実物の crates/*/Cargo.toml から 1 回だけ作り、workspace を置くのにも、run とケースを crate ごとに
# 回すのにも使う。
# I/O を持ってよい crate は io_crates に列挙したものだけで、crates/ のそれ以外はすべて I/O を持たない側として
# 照らす。一覧に無い crate は落ちる側を期待されるので、漏れは安全側に倒れる。
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。
#
# 使い方: bash harness/githooks/lib/clippy-config-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repository_root="$(CDPATH= cd -- "$here/../../.." && pwd -P && printf x)" || exit 1
repository_root="${repository_root%?x}"
script="$here/rust-checks.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# CI は CARGO_TERM_COLOR=always を渡す。色が付くと見出しの行が `error` / `warning` で始まらず、照合が外れる。
export CARGO_TERM_COLOR=never
export CARGO_TARGET_DIR="$work/target"

# I/O を持ってよい crate。1 行で書く(`io-outside-driver-cases.sh` の C で始まるケースがこの行を読む)。
io_crates=(infrastructure tightrope)

# 実物の crates/ にある crate の名前。
crate_names=()
for manifest in "$repository_root"/crates/*/Cargo.toml; do
  crate_names+=("$(basename "$(dirname "$manifest")")")
done

# clippy が読む設定ファイルの名前。両方あれば clippy は先の名前を読む。
config_names=(.clippy.toml clippy.toml)

# 禁止した項目(disallowed-macros / disallowed-methods / disallowed-types)の使用を報告する見出しの始まり。
# rust-checks.sh は clippy を `-D warnings` で走らせるので、見出しは `error: ` で始まる。
disallowed_heading_start='error: use of a disallowed '

# probe の表。1 行 1 項目で `<禁止する項目>|<それを使う関数 1 行>`。
probe_items=()
probe_bodies=()
while IFS='|' read -r item body; do
  probe_items+=("$item")
  probe_bodies+=("$body")
done <<'PROBES'
std::fs::read|pub fn probe() -> std::io::Result<Vec<u8>> { std::fs::read("probe") }
std::fs::read_to_string|pub fn probe() -> std::io::Result<String> { std::fs::read_to_string("probe") }
std::fs::write|pub fn probe() -> std::io::Result<()> { std::fs::write("probe", "x") }
std::fs::remove_file|pub fn probe() -> std::io::Result<()> { std::fs::remove_file("probe") }
std::fs::metadata|pub fn probe() -> bool { std::fs::metadata("probe").is_ok() }
std::fs::symlink_metadata|pub fn probe() -> bool { std::fs::symlink_metadata("probe").is_ok() }
std::fs::rename|pub fn probe() -> std::io::Result<()> { std::fs::rename("a", "b") }
std::fs::copy|pub fn probe() -> std::io::Result<u64> { std::fs::copy("a", "b") }
std::fs::hard_link|pub fn probe() -> std::io::Result<()> { std::fs::hard_link("a", "b") }
std::fs::soft_link|pub fn probe() -> std::io::Result<()> { std::fs::soft_link("a", "b") }
std::fs::read_link|pub fn probe() -> bool { std::fs::read_link("probe").is_ok() }
std::fs::canonicalize|pub fn probe() -> bool { std::fs::canonicalize("probe").is_ok() }
std::fs::create_dir|pub fn probe() -> std::io::Result<()> { std::fs::create_dir("probe") }
std::fs::create_dir_all|pub fn probe() -> std::io::Result<()> { std::fs::create_dir_all("probe") }
std::fs::remove_dir|pub fn probe() -> std::io::Result<()> { std::fs::remove_dir("probe") }
std::fs::remove_dir_all|pub fn probe() -> std::io::Result<()> { std::fs::remove_dir_all("probe") }
std::fs::read_dir|pub fn probe() -> bool { std::fs::read_dir("probe").is_ok() }
std::fs::set_permissions|pub fn probe(p: std::fs::Permissions) -> std::io::Result<()> { std::fs::set_permissions("probe", p) }
std::fs::exists|pub fn probe() -> std::io::Result<bool> { std::fs::exists("probe") }
std::path::Path::metadata|pub fn probe(p: &std::path::Path) -> bool { p.metadata().is_ok() }
std::path::Path::symlink_metadata|pub fn probe(p: &std::path::Path) -> bool { p.symlink_metadata().is_ok() }
std::path::Path::canonicalize|pub fn probe(p: &std::path::Path) -> bool { p.canonicalize().is_ok() }
std::path::Path::read_link|pub fn probe(p: &std::path::Path) -> bool { p.read_link().is_ok() }
std::path::Path::read_dir|pub fn probe(p: &std::path::Path) -> bool { p.read_dir().is_ok() }
std::path::Path::exists|pub fn probe(p: &std::path::Path) -> bool { p.exists() }
std::path::Path::try_exists|pub fn probe(p: &std::path::Path) -> bool { p.try_exists().is_ok() }
std::path::Path::is_file|pub fn probe(p: &std::path::Path) -> bool { p.is_file() }
std::path::Path::is_dir|pub fn probe(p: &std::path::Path) -> bool { p.is_dir() }
std::path::Path::is_symlink|pub fn probe(p: &std::path::Path) -> bool { p.is_symlink() }
std::os::unix::fs::symlink|pub fn probe() -> std::io::Result<()> { std::os::unix::fs::symlink("a", "b") }
std::os::unix::fs::chown|pub fn probe() -> std::io::Result<()> { std::os::unix::fs::chown("a", None, None) }
std::os::unix::fs::fchown|pub fn probe(fd: std::os::fd::BorrowedFd<'_>) -> std::io::Result<()> { std::os::unix::fs::fchown(fd, None, None) }
std::os::unix::fs::lchown|pub fn probe() -> std::io::Result<()> { std::os::unix::fs::lchown("a", None, None) }
std::os::unix::fs::chroot|pub fn probe() -> std::io::Result<()> { std::os::unix::fs::chroot("a") }
std::fs::File|pub fn probe() -> bool { std::fs::File::open("probe").is_ok() }
std::fs::OpenOptions|pub fn probe() -> bool { std::fs::OpenOptions::new().read(true).open("probe").is_ok() }
std::fs::DirBuilder|pub fn probe() -> std::io::Result<()> { std::fs::DirBuilder::new().create("probe") }
std::fs::ReadDir|pub fn probe(_: std::fs::ReadDir) {}
std::fs::DirEntry|pub fn probe(_: std::fs::DirEntry) {}
std::fs::Metadata|pub fn probe(_: std::fs::Metadata) {}
std::fs::FileType|pub fn probe(_: std::fs::FileType) {}
std::fs::Permissions|pub fn probe(_: std::fs::Permissions) {}
std::fs::FileTimes|pub fn probe() -> std::fs::FileTimes { std::fs::FileTimes::new() }
std::fs::TryLockError|pub fn probe(_: std::fs::TryLockError) {}
std::process::Command|pub fn probe() -> bool { std::process::Command::new("git").status().is_ok() }
std::print|pub fn probe() { print!("probe") }
std::println|pub fn probe() { println!("probe") }
std::eprint|pub fn probe() { eprint!("probe") }
std::eprintln|pub fn probe() { eprintln!("probe") }
std::dbg|pub fn probe() -> i32 { dbg!(1) }
std::io::stdin|pub fn probe() -> bool { std::io::stdin().lines().next().is_some() }
std::io::stdout|pub fn probe() -> std::io::Result<()> { std::io::Write::flush(&mut std::io::stdout()) }
std::io::stderr|pub fn probe() -> std::io::Result<()> { std::io::Write::flush(&mut std::io::stderr()) }
std::io::pipe|pub fn probe() -> bool { std::io::pipe().is_ok() }
std::io::IsTerminal::is_terminal|pub fn probe(fd: std::os::fd::BorrowedFd<'_>) -> bool { use std::io::*; fd.is_terminal() }
std::env::current_dir|pub fn probe() -> bool { std::env::current_dir().is_ok() }
std::env::set_current_dir|pub fn probe() -> std::io::Result<()> { std::env::set_current_dir("probe") }
std::env::vars|pub fn probe() -> usize { std::env::vars().count() }
std::env::vars_os|pub fn probe() -> usize { std::env::vars_os().count() }
std::env::var|pub fn probe() -> bool { std::env::var("probe").is_ok() }
std::env::var_os|pub fn probe() -> bool { std::env::var_os("probe").is_some() }
std::env::set_var|pub fn probe() { let _ = std::env::set_var::<&str, &str>; }
std::env::remove_var|pub fn probe() { let _ = std::env::remove_var::<&str>; }
std::env::split_paths|pub fn probe() -> usize { std::env::split_paths("a:b").count() }
std::env::join_paths|pub fn probe() -> bool { std::env::join_paths(["a", "b"]).is_ok() }
std::env::home_dir|pub fn probe() -> bool { std::env::home_dir().is_some() }
std::env::temp_dir|pub fn probe() -> std::path::PathBuf { std::env::temp_dir() }
std::env::current_exe|pub fn probe() -> bool { std::env::current_exe().is_ok() }
std::env::args|pub fn probe() -> usize { std::env::args().count() }
std::env::args_os|pub fn probe() -> usize { std::env::args_os().count() }
std::net::ToSocketAddrs::to_socket_addrs|pub fn probe() -> bool { use std::net::*; "localhost:80".to_socket_addrs().is_ok() }
std::io::Stdin|pub fn probe(_: std::io::Stdin) {}
std::io::StdinLock|pub fn probe(_: std::io::StdinLock<'_>) {}
std::io::Stdout|pub fn probe(_: std::io::Stdout) {}
std::io::StdoutLock|pub fn probe(_: std::io::StdoutLock<'_>) {}
std::io::Stderr|pub fn probe(_: std::io::Stderr) {}
std::io::StderrLock|pub fn probe(_: std::io::StderrLock<'_>) {}
std::io::IsTerminal|pub fn probe<T: std::io::IsTerminal>(_: &T) {}
std::env::Vars|pub fn probe(_: std::env::Vars) {}
std::env::VarsOs|pub fn probe(_: std::env::VarsOs) {}
std::env::VarError|pub fn probe(_: std::env::VarError) {}
std::env::SplitPaths|pub fn probe(_: std::env::SplitPaths<'_>) {}
std::env::JoinPathsError|pub fn probe(_: std::env::JoinPathsError) {}
std::env::Args|pub fn probe(_: std::env::Args) {}
std::env::ArgsOs|pub fn probe(_: std::env::ArgsOs) {}
std::net::TcpStream|pub fn probe() -> bool { std::net::TcpStream::connect("127.0.0.1:9").is_ok() }
std::net::TcpListener|pub fn probe() -> bool { std::net::TcpListener::bind("127.0.0.1:0").is_ok() }
std::net::Incoming|pub fn probe(_: std::net::Incoming<'_>) {}
std::net::UdpSocket|pub fn probe() -> bool { std::net::UdpSocket::bind("127.0.0.1:0").is_ok() }
std::net::Shutdown|pub fn probe(_: std::net::Shutdown) {}
std::net::ToSocketAddrs|pub fn probe<T: std::net::ToSocketAddrs>(_: T) {}
std::os::unix::net::UnixStream|pub fn probe() -> bool { std::os::unix::net::UnixStream::connect("probe").is_ok() }
std::os::unix::net::UnixListener|pub fn probe() -> bool { std::os::unix::net::UnixListener::bind("probe").is_ok() }
std::os::unix::net::UnixDatagram|pub fn probe() -> bool { std::os::unix::net::UnixDatagram::unbound().is_ok() }
std::os::unix::net::Incoming|pub fn probe(_: std::os::unix::net::Incoming<'_>) {}
std::os::unix::net::SocketAddr|pub fn probe(_: std::os::unix::net::SocketAddr) {}
std::fs::DirEntry::metadata|pub fn probe(e: &std::fs::DirEntry) -> bool { e.metadata().is_ok() }
std::fs::DirEntry::file_type|pub fn probe(e: &std::fs::DirEntry) -> bool { e.file_type().is_ok() }
std::fs::File::sync_all|pub fn probe(f: &std::fs::File) -> std::io::Result<()> { f.sync_all() }
std::fs::File::sync_data|pub fn probe(f: &std::fs::File) -> std::io::Result<()> { f.sync_data() }
std::fs::File::lock|pub fn probe(f: &std::fs::File) -> std::io::Result<()> { f.lock() }
std::fs::File::lock_shared|pub fn probe(f: &std::fs::File) -> std::io::Result<()> { f.lock_shared() }
std::fs::File::try_lock|pub fn probe(f: &std::fs::File) -> bool { f.try_lock().is_ok() }
std::fs::File::try_lock_shared|pub fn probe(f: &std::fs::File) -> bool { f.try_lock_shared().is_ok() }
std::fs::File::unlock|pub fn probe(f: &std::fs::File) -> std::io::Result<()> { f.unlock() }
std::fs::File::set_len|pub fn probe(f: &std::fs::File) -> std::io::Result<()> { f.set_len(0) }
std::fs::File::metadata|pub fn probe(f: &std::fs::File) -> bool { f.metadata().is_ok() }
std::fs::File::try_clone|pub fn probe(f: &std::fs::File) -> bool { f.try_clone().is_ok() }
std::fs::File::set_permissions|pub fn probe(f: &std::fs::File, p: std::fs::Permissions) -> std::io::Result<()> { f.set_permissions(p) }
std::fs::File::set_times|pub fn probe(f: &std::fs::File, t: std::fs::FileTimes) -> std::io::Result<()> { f.set_times(t) }
std::fs::File::set_modified|pub fn probe(f: &std::fs::File) -> std::io::Result<()> { f.set_modified(std::time::SystemTime::UNIX_EPOCH) }
std::os::unix::fs::FileExt::read_at|pub fn probe<F: std::os::unix::fs::FileExt>(f: &F) -> std::io::Result<usize> { f.read_at(&mut [0; 1], 0) }
std::os::unix::fs::FileExt::read_exact_at|pub fn probe<F: std::os::unix::fs::FileExt>(f: &F) -> std::io::Result<()> { f.read_exact_at(&mut [0; 1], 0) }
std::os::unix::fs::FileExt::write_at|pub fn probe<F: std::os::unix::fs::FileExt>(f: &F) -> std::io::Result<usize> { f.write_at(b"x", 0) }
std::os::unix::fs::FileExt::write_all_at|pub fn probe<F: std::os::unix::fs::FileExt>(f: &F) -> std::io::Result<()> { f.write_all_at(b"x", 0) }
std::fs::OpenOptions::open|pub fn probe(o: &std::fs::OpenOptions) -> bool { o.open("probe").is_ok() }
std::fs::DirBuilder::create|pub fn probe(b: &std::fs::DirBuilder) -> std::io::Result<()> { b.create("probe") }
std::process::Command::spawn|pub fn probe(c: &mut std::process::Command) -> bool { c.spawn().is_ok() }
std::process::Command::output|pub fn probe(c: &mut std::process::Command) -> bool { c.output().is_ok() }
std::process::Command::status|pub fn probe(c: &mut std::process::Command) -> bool { c.status().is_ok() }
std::os::unix::process::CommandExt::exec|pub fn probe<C: std::os::unix::process::CommandExt>(c: &mut C) -> std::io::Error { c.exec() }
std::process::Child::kill|pub fn probe(c: &mut std::process::Child) -> std::io::Result<()> { c.kill() }
std::process::Child::wait|pub fn probe(c: &mut std::process::Child) -> bool { c.wait().is_ok() }
std::process::Child::try_wait|pub fn probe(c: &mut std::process::Child) -> bool { c.try_wait().is_ok() }
std::process::Child::wait_with_output|pub fn probe(c: std::process::Child) -> bool { c.wait_with_output().is_ok() }
std::io::Stdin::read_line|pub fn probe(i: &std::io::Stdin) -> std::io::Result<usize> { i.read_line(&mut String::new()) }
std::io::Stdin::lines|pub fn probe(i: std::io::Stdin) -> usize { i.lines().count() }
std::io::Read::read|pub fn probe<R: std::io::Read>(mut r: R) -> std::io::Result<usize> { r.read(&mut [0; 1]) }
std::io::Read::read_vectored|pub fn probe<R: std::io::Read>(mut r: R) -> std::io::Result<usize> { r.read_vectored(&mut []) }
std::io::Read::read_to_end|pub fn probe<R: std::io::Read>(mut r: R) -> std::io::Result<usize> { r.read_to_end(&mut Vec::new()) }
std::io::Read::read_to_string|pub fn probe<R: std::io::Read>(mut r: R) -> std::io::Result<usize> { r.read_to_string(&mut String::new()) }
std::io::Read::read_exact|pub fn probe<R: std::io::Read>(mut r: R) -> std::io::Result<()> { r.read_exact(&mut [0; 1]) }
std::io::Read::by_ref|pub fn probe<R: std::io::Read>(mut r: R) { let _ = std::io::Read::by_ref(&mut r); }
std::io::Read::bytes|pub fn probe<R: std::io::Read>(r: R) -> usize { r.bytes().count() }
std::io::Read::chain|pub fn probe<R: std::io::Read>(r: R) { let _ = r.chain(std::io::empty()); }
std::io::Read::take|pub fn probe<R: std::io::Read>(r: R) { let _ = std::io::Read::take(r, 1); }
std::io::BufRead::fill_buf|pub fn probe<R: std::io::BufRead>(mut r: R) -> bool { r.fill_buf().is_ok() }
std::io::BufRead::consume|pub fn probe<R: std::io::BufRead>(mut r: R) { r.consume(1) }
std::io::BufRead::read_until|pub fn probe<R: std::io::BufRead>(mut r: R) -> std::io::Result<usize> { r.read_until(b'\n', &mut Vec::new()) }
std::io::BufRead::skip_until|pub fn probe<R: std::io::BufRead>(mut r: R) -> std::io::Result<usize> { r.skip_until(b'\n') }
std::io::BufRead::read_line|pub fn probe<R: std::io::BufRead>(mut r: R) -> std::io::Result<usize> { r.read_line(&mut String::new()) }
std::io::BufRead::split|pub fn probe<R: std::io::BufRead>(r: R) -> usize { r.split(b'\n').count() }
std::io::BufRead::lines|pub fn probe<R: std::io::BufRead>(r: R) -> usize { r.lines().count() }
std::io::Write::write|pub fn probe<W: std::io::Write>(mut w: W) -> std::io::Result<usize> { w.write(b"x") }
std::io::Write::write_vectored|pub fn probe<W: std::io::Write>(mut w: W) -> std::io::Result<usize> { w.write_vectored(&[]) }
std::io::Write::flush|pub fn probe<W: std::io::Write>(mut w: W) -> std::io::Result<()> { w.flush() }
std::io::Write::write_all|pub fn probe<W: std::io::Write>(mut w: W) -> std::io::Result<()> { w.write_all(b"x") }
std::io::Write::write_fmt|pub fn probe<W: std::io::Write>(mut w: W) -> std::io::Result<()> { write!(w, "x") }
std::io::Write::by_ref|pub fn probe<W: std::io::Write>(mut w: W) { let _ = std::io::Write::by_ref(&mut w); }
std::io::Seek::seek|pub fn probe<S: std::io::Seek>(mut s: S) -> std::io::Result<u64> { s.seek(std::io::SeekFrom::Start(0)) }
std::io::Seek::rewind|pub fn probe<S: std::io::Seek>(mut s: S) -> std::io::Result<()> { s.rewind() }
std::io::Seek::stream_position|pub fn probe<S: std::io::Seek>(mut s: S) -> std::io::Result<u64> { s.stream_position() }
std::io::Seek::seek_relative|pub fn probe<S: std::io::Seek>(mut s: S) -> std::io::Result<()> { s.seek_relative(0) }
std::io::copy|pub fn probe<R: std::io::Read, W: std::io::Write>(mut r: R, mut w: W) -> std::io::Result<u64> { std::io::copy(&mut r, &mut w) }
std::io::read_to_string|pub fn probe<R: std::io::Read>(r: R) -> std::io::Result<String> { std::io::read_to_string(r) }
std::io::BufReader::seek_relative|pub fn probe<R: std::io::Seek>(r: &mut std::io::BufReader<R>) -> std::io::Result<()> { r.seek_relative(0) }
std::io::BufWriter::into_inner|pub fn probe<W: std::io::Write>(w: std::io::BufWriter<W>) -> bool { w.into_inner().is_ok() }
std::io::LineWriter::into_inner|pub fn probe<W: std::io::Write>(w: std::io::LineWriter<W>) -> bool { w.into_inner().is_ok() }
std::io::PipeReader::try_clone|pub fn probe(r: &std::io::PipeReader) -> bool { r.try_clone().is_ok() }
std::io::PipeWriter::try_clone|pub fn probe(w: &std::io::PipeWriter) -> bool { w.try_clone().is_ok() }
std::os::fd::OwnedFd::try_clone|pub fn probe(f: &std::os::fd::OwnedFd) -> bool { f.try_clone().is_ok() }
std::os::fd::BorrowedFd::try_clone_to_owned|pub fn probe(f: std::os::fd::BorrowedFd<'_>) -> bool { f.try_clone_to_owned().is_ok() }
std::backtrace::Backtrace::capture|pub fn probe() -> std::backtrace::Backtrace { std::backtrace::Backtrace::capture() }
std::backtrace::Backtrace::force_capture|pub fn probe() -> std::backtrace::Backtrace { std::backtrace::Backtrace::force_capture() }
std::path::absolute|pub fn probe() -> bool { std::path::absolute("probe").is_ok() }
std::thread::available_parallelism|pub fn probe() -> bool { std::thread::available_parallelism().is_ok() }
std::thread::spawn|pub fn probe() -> bool { std::thread::spawn(|| ()).join().is_ok() }
std::thread::Scope::spawn|pub fn probe() { std::thread::scope(|s| { s.spawn(|| ()); }) }
std::thread::Builder::spawn|pub fn probe() -> bool { std::thread::Builder::new().stack_size(1 << 16).spawn(|| ()).is_ok() }
std::thread::Builder::spawn_scoped|pub fn probe() -> bool { std::thread::scope(|s| std::thread::Builder::new().stack_size(1 << 16).spawn_scoped(s, || ()).is_ok()) }
PROBES

# crate が I/O を持ってよい側(io_crates)に入っているか。
#
# $1 crate の名前
allows_io() {
  local io_crate
  for io_crate in "${io_crates[@]}"; do
    [ "$io_crate" = "$1" ] && return 0
  done
  return 1
}

# ディレクトリにある clippy の設定ファイルを、別のディレクトリへ写す。無い名前は飛ばす。
#
# $1 写す元のディレクトリ
# $2 写す先のディレクトリ
copy_configs() {
  local name
  for name in "${config_names[@]}"; do
    [ -f "$1/$name" ] || continue
    cp "$1/$name" "$2/" || return 1
  done
}

# 実物の設定ファイルだけを写した workspace を、crate_names の crate ごとに置く。各 crate の src/lib.rs は空。
# manifest と lock は実物のままなので `--locked` で通る。
#
# $1 置き場のディレクトリ
place_workspace() {
  local workspace="$1" crate
  mkdir -p "$workspace" || return 1
  cp "$repository_root/Cargo.toml" "$repository_root/Cargo.lock" "$workspace/" || return 1
  copy_configs "$repository_root" "$workspace" || return 1
  for crate in "${crate_names[@]}"; do
    mkdir -p "$workspace/crates/$crate/src" || return 1
    cp "$repository_root/crates/$crate/Cargo.toml" "$workspace/crates/$crate/" || return 1
    copy_configs "$repository_root/crates/$crate" "$workspace/crates/$crate" || return 1
    : >"$workspace/crates/$crate/src/lib.rs"
  done
}

# probe の表の項目を置くモジュールの名前を出す。
#
# $1 probe の表の添字
probe_module_of() {
  printf 'probe_%02d' "$1"
}

# probe の run のソースを置く。probe の表の項目を 1 つずつ src/probe_<nn>.rs に置き、src/inner/mod.rs と
# src/panics_outside_tests.rs(`#[cfg(test)]` の外の関数で unwrap() / expect() を使う)と src/io_free_std_items.rs
# (I/O を伴わない std の項目と、`#[cfg(test)]` の外の関数で unwrap() を使う)と合わせて src/lib.rs から読む。
#
# $1 crate のディレクトリ
place_probe_sources() {
  local crate_dir="$1" index module
  : >"$crate_dir/src/lib.rs"
  for index in "${!probe_items[@]}"; do
    module="$(probe_module_of "$index")"
    printf 'pub mod %s;\n' "$module" >>"$crate_dir/src/lib.rs"
    printf '%s\n' "${probe_bodies[$index]}" >"$crate_dir/src/$module.rs"
  done
  mkdir -p "$crate_dir/src/inner" || return 1
  printf 'pub fn inner() {}\n' >"$crate_dir/src/inner/mod.rs"
  printf 'pub mod inner;\n' >>"$crate_dir/src/lib.rs"
  cat >"$crate_dir/src/panics_outside_tests.rs" <<'EOF'
pub fn unwrapped() -> i32 {
    "1".parse::<i32>().unwrap()
}

pub fn expected() -> i32 {
    "1".parse::<i32>().expect("1 は数")
}
EOF
  printf 'pub mod panics_outside_tests;\n' >>"$crate_dir/src/lib.rs"
  cat >"$crate_dir/src/io_free_std_items.rs" <<'EOF'
use std::fmt::Write as _;

pub fn written() -> Result<String, std::fmt::Error> {
    let mut text = String::new();
    write!(text, "x")?;
    writeln!(text, "y")?;
    Ok(text)
}

pub fn position() -> u64 {
    std::io::Cursor::new(b"x").position()
}

pub fn os() -> &'static str {
    std::env::consts::OS
}

pub fn localhost() -> std::net::Ipv4Addr {
    std::net::Ipv4Addr::LOCALHOST
}

pub fn backtrace_status() -> std::backtrace::BacktraceStatus {
    std::backtrace::Backtrace::disabled().status()
}

pub fn rebuilt_path() -> std::path::PathBuf {
    std::path::Path::new("/a").components().collect::<std::path::PathBuf>()
}

pub fn unwrapped() -> i32 {
    "1".parse::<i32>().unwrap()
}
EOF
  printf 'pub mod io_free_std_items;\n' >>"$crate_dir/src/lib.rs"
}

# 例外の run のソースを置く。src/lib.rs のテストの中で unwrap() / expect() を使い、統合テスト tests/probe.rs が
# `mod common;` で tests/common/mod.rs を読む。
#
# $1 crate のディレクトリ
place_exception_sources() {
  local crate_dir="$1"
  cat >"$crate_dir/src/lib.rs" <<'EOF'
#[cfg(test)]
mod tests {
    fn parsed() -> Result<i32, std::num::ParseIntError> {
        "1".parse()
    }

    #[test]
    fn unwrap_and_expect() {
        assert_eq!(parsed().unwrap(), parsed().expect("1 は数"));
    }
}
EOF
  mkdir -p "$crate_dir/tests/common" || return 1
  cat >"$crate_dir/tests/common/mod.rs" <<'EOF'
pub fn one() -> i32 {
    1
}
EOF
  cat >"$crate_dir/tests/probe.rs" <<'EOF'
mod common;

#[test]
fn one() {
    assert_eq!(common::one(), 1);
}
EOF
}

# crate のソースとテストを消し、空の src/lib.rs だけに戻す。後の run(依存先として lint される crate を含む)へ残さない。
#
# $1 crate のディレクトリ
clear_sources() {
  rm -rf "$1/src" "$1/tests" || return 1
  mkdir -p "$1/src" || return 1
  : >"$1/src/lib.rs"
}

# crate のディレクトリをカレントにして clippy を走らせ、標準出力と標準エラーをまとめてファイルに書く。
# 終了コードは検査のもの。
#
# $1 crate のディレクトリ
# $2 出力を書くファイル
clippy_in() {
  (cd "$1" && bash "$script" clippy) >"$2" 2>&1
}

# clippy の出力から、`-->` の行ごとに、それが指すファイル(`:行:列` を除く)と直前の error / warning の見出しを
# `<ファイル><タブ><見出し>` の 1 行にして出す。1 つのファイルの別の箇所が同じ見出しで報告されるので、重複は除く。
#
# $1 clippy の出力を書いたファイル
headings_of() {
  awk '
    /^(error|warning)/ { heading = $0; next }
    /^ *--> / && heading != "" {
      file = $2
      sub(/:[0-9]+:[0-9]+$/, "", file)
      print file "\t" heading
      heading = ""
    }
  ' "$1" | sort -u
}

# 見出しの一覧に、そのファイルを指し、渡した綴りで始まる見出しがあるか。
#
# $1 見出しの一覧(`headings_of` の出力)を書いたファイル
# $2 見出しが指すファイル
# $3 見出しの始まりの綴り
has_heading() {
  awk -F '\t' -v file="$2" -v start="$3" '
    {
      is_wanted_heading = ($1 == file && index($2, start) == 1)
      if (is_wanted_heading) found = 1
    }
    END { exit !found }
  ' "$1"
}

# probe のファイルを指す見出しに、その項目の名前で禁止を報告するもの
# (disallowed_heading_start に続けて ``(macro|method|type) `<項目>` ``)があれば `deny`、無ければ `pass` を判定として出す。
# 1 つの probe のファイルに別の項目の見出しが混ざることがあるので、件数ではなく項目の名前で照らす。
#
# $1 見出しの一覧を書いたファイル
# $2 probe のファイル(workspace の根からの相対パス)
# $3 禁止する項目
probe_decision_of() {
  local kind
  for kind in macro method type; do
    has_heading "$1" "$2" "$disallowed_heading_start$kind \`$3\`" || continue
    echo deny
    return 0
  done
  echo pass
}

# 見出しの一覧に、そのファイルを指し、渡した綴りで始まる見出しがあれば `deny`、無ければ `pass` を判定として出す。
#
# $1 見出しの一覧を書いたファイル
# $2 見出しが指すファイル(workspace の根からの相対パス)
# $3 見出しの始まりの綴り
heading_decision_of() {
  if has_heading "$1" "$2" "$3"; then
    echo deny
    return 0
  fi
  echo pass
}

# 件数を、0 なら `なし`、それ以外なら `<件数>件` にして出す。件数が非負の整数でない(件数を数える側が何も
# 出さなかったときの空を含む)ときは `確かめられない` を出す。
#
# $1 件数
count_label_of() {
  if ! [[ "$1" =~ ^[0-9]+$ ]]; then
    echo 確かめられない
    return 0
  fi
  if [ "$1" -eq 0 ]; then
    echo なし
    return 0
  fi
  echo "$1件"
}

# 見出しの一覧のうち、clippy.toml / .clippy.toml を指すものの件数を出す。件数を確かめられない(awk が失敗した。
# `set -o pipefail` の下で、wc へ渡すパイプの awk の失敗を拾う)ときは何も出さずに 1 を返す。
#
# $1 見出しの一覧を書いたファイル
config_heading_count_of() {
  local count
  count="$(awk -F '\t' '$1 ~ /clippy\.toml$/' "$1" | wc -l)" || return 1
  printf '%s\n' "${count//[[:space:]]/}"
}

# 見出しの一覧のうち、禁止した項目の使用を報告するもの(disallowed_heading_start で始まる見出し)の件数を出す。
# 件数を確かめられない(awk が失敗した。`set -o pipefail` の下で、wc へ渡すパイプの awk の失敗を拾う)ときは
# 何も出さずに 1 を返す。
#
# $1 見出しの一覧を書いたファイル
disallowed_heading_count_of() {
  local count
  count="$(awk -F '\t' -v start="$disallowed_heading_start" 'index($2, start) == 1' "$1" | wc -l)" || return 1
  printf '%s\n' "${count//[[:space:]]/}"
}

# clippy の出力にあるコンパイルエラー(`error[E`)の件数を出す。件数を確かめられない(`selected_line_count_of` が
# 1 を返す)ときは何も出さずに 1 を返す。
#
# $1 clippy の出力を書いたファイル
compile_error_count_of() {
  selected_line_count_of '^error\[E' "$1"
}

# crate の clippy の設定ファイル(config_names)のうち、clippy が読むもののパスを出す。無ければ何も出さない。
#
# $1 crate のディレクトリ
read_config_of() {
  local name
  for name in "${config_names[@]}"; do
    [ -f "$1/$name" ] || continue
    echo "$1/$name"
    return 0
  done
}

# crate で clippy が読む設定ファイルが、根の clippy.toml の設定行(コメントと空行を除く)をすべて同じ綴りで含むかを、
# `写してある` / `写し漏れ` / `確かめられない` で出す。crate の設定ファイルが無ければ、根の clippy.toml を読まずに、根の
# 設定行の有無によらず `写し漏れ`。根の clippy.toml に設定行が無ければ `写してある`。根の clippy.toml・crate の設定ファイルの
# 設定行を読む grep が設定行の有無に合う終了コード(有れば 0、無ければ 1)で終わらない(根の clippy.toml が無い・読めないを
# 含む)、照らし合わせのパターンを一時ファイルに書けない、照らし合わせの件数を確かめられない(`selected_line_count_of` が
# 1 を返す)ときは `確かめられない`。
#
# $1 crate のディレクトリ
root_settings_state_of() {
  local config settings patterns status missing patterns_file="$work/root-settings.patterns"
  config="$(read_config_of "$1")"
  if [ -z "$config" ]; then
    echo 写し漏れ
    return 0
  fi
  settings="$(grep -vE '^[[:space:]]*(#|$)' "$repository_root/clippy.toml")"
  status=$?
  if [ "$status" -eq 1 ]; then
    echo 写してある
    return 0
  fi
  if [ "$status" -ne 0 ]; then
    echo 確かめられない
    return 0
  fi
  patterns="$(grep -vE '^[[:space:]]*(#|$)' "$config")"
  status=$?
  if [ "$status" -eq 1 ]; then
    echo 写し漏れ
    return 0
  fi
  if [ "$status" -ne 0 ]; then
    echo 確かめられない
    return 0
  fi
  if ! printf '%s\n' "$patterns" >"$patterns_file"; then
    echo 確かめられない
    return 0
  fi
  if ! missing="$(selected_line_count_of -vxF -f "$patterns_file" <<<"$settings")"; then
    echo 確かめられない
    return 0
  fi
  if [ "$missing" -ne 0 ]; then
    echo 写し漏れ
    return 0
  fi
  echo 写してある
}

# probe の表の項目を、1 行 1 つ、並べ替えて重複を除いて出す。並べ替えに失敗したら 0 以外を返す。
probe_item_set() {
  printf '%s\n' "${probe_items[@]}" | LC_ALL=C sort -u
}

# 設定ファイルの disallowed-macros / disallowed-methods / disallowed-types に並ぶ項目と probe の表の項目との
# 食い違いを、probe の表に無い項目は `余分 <項目>`、設定ファイルに無い項目は `欠け <項目>` の 1 行ずつで出す。
# 食い違いが無ければ何も出さない。食い違いを確かめられない(設定ファイルの項目を読めない・並べられない、probe の表の
# 項目を並べられない、並べた項目を一時ファイルに書けない、comm か sed が失敗した)ときは 1 を返す。そのとき出したものは
# 食い違いの一部か空。
#
# $1 設定ファイル
listing_differences_of() {
  local items_file="$work/listing.items" probe_items_file="$work/listing.probe-items"
  disallowed_items_of "$1" >"$items_file" || return 1
  probe_item_set >"$probe_items_file" || return 1
  LC_ALL=C comm -23 "$items_file" "$probe_items_file" | sed 's/^/余分 /' || return 1
  LC_ALL=C comm -13 "$items_file" "$probe_items_file" | sed 's/^/欠け /'
}

# crate で clippy が読む設定ファイルの disallowed-macros / disallowed-methods / disallowed-types に並ぶ項目が、
# probe の表の項目と過不足なく同じかを、`一致` / `食い違う` / `設定ファイルが無い` / `確かめられない` で出す。
# 食い違いを確かめられない(`listing_differences_of` が 1 を返す)ときは `確かめられない`。
#
# $1 crate のディレクトリ
listing_state_of() {
  local config differences
  config="$(read_config_of "$1")"
  if [ -z "$config" ]; then
    echo 設定ファイルが無い
    return 0
  fi
  if ! differences="$(listing_differences_of "$config")"; then
    echo 確かめられない
    return 0
  fi
  if [ -n "$differences" ]; then
    echo 食い違う
    return 0
  fi
  echo 一致
}

workspace="$work/workspace"
place_workspace "$workspace" || exit 1

# 例外の run の終了コード(crate_names と同じ添字)。
exception_run_statuses=()
for crate in "${crate_names[@]}"; do
  crate_dir="$workspace/crates/$crate"
  place_probe_sources "$crate_dir" || exit 1
  clippy_in "$crate_dir" "$work/probe.$crate.out"
  headings_of "$work/probe.$crate.out" >"$work/probe.$crate.headings" || exit 1
  clear_sources "$crate_dir" || exit 1

  place_exception_sources "$crate_dir" || exit 1
  status=0
  clippy_in "$crate_dir" "$work/exception.$crate.out" || status=$?
  exception_run_statuses+=("$status")
  clear_sources "$crate_dir" || exit 1
done

cases_before=$cases_reported
for crate in "${crate_names[@]}"; do
  allows_io "$crate" && continue
  for index in "${!probe_items[@]}"; do
    probe_file="crates/$crate/src/$(probe_module_of "$index").rs"
    report deny "$(probe_decision_of "$work/probe.$crate.headings" "$probe_file" "${probe_items[$index]}")" \
      "T1 I/O を持たない $crate で ${probe_items[$index]} を使うと clippy が落ち、その項目の名前で報告する"
  done
done
report_cases_ran PROBES "$cases_before"

for index in "${!crate_names[@]}"; do
  crate="${crate_names[$index]}"
  headings="$work/probe.$crate.headings"
  report deny "$(heading_decision_of "$headings" "crates/$crate/src/inner/mod.rs" 'error: `mod.rs` files are not allowed')" \
    "T2 $crate で src/inner/mod.rs を置くと clippy が落ちる"
  report deny "$(heading_decision_of "$headings" "crates/$crate/src/panics_outside_tests.rs" 'error: used `unwrap()`')" \
    "T11 $crate の本番コード(#[cfg(test)] の外)で unwrap() を使うと clippy が落ちる"
  report deny "$(heading_decision_of "$headings" "crates/$crate/src/panics_outside_tests.rs" 'error: used `expect()`')" \
    "T12 $crate の本番コード(#[cfg(test)] の外)で expect() を使うと clippy が落ちる"
  report なし "$(count_label_of "$(config_heading_count_of "$headings")")" \
    "T4 $crate の probe の run で、clippy.toml を指す警告が出ない"
  report なし "$(count_label_of "$(compile_error_count_of "$work/probe.$crate.out")")" \
    "T5 $crate の probe の run で、probe のコンパイルエラーが出ない"
  if allows_io "$crate"; then
    report なし "$(count_label_of "$(disallowed_heading_count_of "$headings")")" \
      "T7 I/O を持ってよい $crate では、probe の表の項目をすべて使っても禁止の見出しが出ない"
  else
    io_free_std_items_file="crates/$crate/src/io_free_std_items.rs"
    io_free_std_items_decisions="$(heading_decision_of "$headings" "$io_free_std_items_file" 'error: used `unwrap()`') $(heading_decision_of "$headings" "$io_free_std_items_file" "$disallowed_heading_start")"
    report 'deny pass' "$io_free_std_items_decisions" \
      "T13 I/O を持たない $crate で、I/O を伴わない std の項目(String への std::fmt::Write の write! / writeln!・std::io::Cursor・std::env::consts・std::net::Ipv4Addr・std::backtrace::Backtrace::disabled・std::path::Path::components)を使っても、同じファイルの unwrap() の見出しだけが出て禁止の見出しは出ない"
  fi

  exception_result=pass
  [ "${exception_run_statuses[$index]}" -eq 0 ] || exception_result=fail
  report pass "$exception_result" \
    "T6 $crate で、テストの中の unwrap() / expect() と、統合テストの tests/common/mod.rs では clippy が落ちない"
  [ "$exception_result" = pass ] && continue
  grep '^error' "$work/exception.$crate.out" | sort -u | sed 's/^/       /'
done

for crate in "${crate_names[@]}"; do
  allows_io "$crate" && continue
  crate_dir="$repository_root/crates/$crate"
  report 写してある "$(root_settings_state_of "$crate_dir")" \
    "T3 I/O を持たない $crate の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む"

  listing_state="$(listing_state_of "$crate_dir")"
  report 一致 "$listing_state" \
    "T10 I/O を持たない $crate の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ"
  [ "$listing_state" = 食い違う ] || continue
  listing_differences_of "$(read_config_of "$crate_dir")" | sed 's/^/       /'
done

for crate in "${io_crates[@]}"; do
  crate_presence=ない
  [ -f "$repository_root/crates/$crate/Cargo.toml" ] && crate_presence=ある
  report ある "$crate_presence" "T8 列挙した $crate が crates/ にある"
done

exit "$cases_failed"
