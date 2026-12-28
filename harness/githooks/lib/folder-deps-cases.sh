#!/usr/bin/env bash
#
# フォルダの依存の許可表の検査(`folder-deps.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`)、本物の cargo で検査を走らせる。
# どのケースも基準の木 B(中身は `place_tree_b`)に手を入れて組む。違反は新しいファイル(`<場所>/r1.rs` など)に
# 置き、lib.rs・mod.rs のように場所そのものを見るケースだけ既存のファイルを書き換える・置き換える。
# 1 ケースの判定の綴りと、それをどう照らすかは `cases-allowlist.sh` の `decision_of`。期待の違反の行は、
# このファイルに直に書く。
# 走らせ方は、ケースの `run_case` / `run_unavailable_case` の後ろに渡すコマンド(多くは根を引数に渡す `run_with_root`)。
# E20・E46・E47・E68 は `run_without_neighbor_case` で呼ぶ(除くのはそれぞれ `test-file-path.sh`・`rust-lexical.sh`・`root-directory.sh`・
# `cargo-metadata.sh`)。
# E48 は対照の違反を置いた木で、検査を `BASH_COMPAT=50` を付けて一時ファイルを書けなくして(`cases-fixtures.sh` の
# `run_with_unwritable_temp_files`)呼ぶ。E48 は、一時ファイルを書けなくして `BASH_COMPAT=50` を付けた bash で、小さな here-string が
# 落ちることを先に確かめ、成り立たなければ飛ばしたことを `skip` の行で出す。E49〜E51 は、検査の写しの `allowed_dependencies`・
# `non_io_modules`・`io_module_exceptions` の中身をパイプの容量を超えるまで繰り返し、その写しを一時ファイルを書けなくして呼ぶ
# (`cases-allowlist.sh` の `run_past_capacity_table_case`。走らせる前に確かめる前提と `skip` の行は、それが呼ぶ
# `run_past_capacity_rows_case` の doc に書く)。E50・E51 は、表を読めずに空のまま進めば違反になる参照(`std::fmt`・
# `std::io::Error`)を domain/src/entity/r1.rs に置く。
# E52 は `io_module_exceptions` の 2 行目に `std::FMT::Thing` を足した写しを、環境に `BASHOPTS=nocasematch` を付けて呼ぶ。E52 は、そうして起こした
# bash が nocasematch を立てて走ること(`cases-fixtures.sh` の `nocasematch_inherited_from_bashopts`)を先に確かめ、成り立たなければ
# 飛ばしたことを `skip` の行で出す。
# E73 は、基準の木のメンバーの行をパイプの容量を超えるまで繰り返して出す偽の jq を PATH の先頭に置き、検査を一時ファイルを書けなくして
# 呼ぶ。E73 は、一時ファイルを書けなくした bash で、その木の cargo metadata の出力の here-string が通り、偽の jq の出力の here-string が
# 落ちることを先に確かめ、成り立たなければ飛ばしたことを `skip` の行で出す。
# F55・F56 は、use の木の波括弧を深さ 5 万に入れ子にした中身(`repeated_lines_of`)を置き、検査と検査が起こすプロセスに CPU 時間の
# 上限と仮想メモリの上限を掛けて呼ぶ(`run_within_virtual_memory_kib` で `run_with_root_within_cpu_seconds` を呼ぶ)。`ulimit -v` で
# 上限を掛けられないときは、飛ばしたことを `skip` の行で出す。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。見出し「見ない形」の下のケースは検査が見ない形で、期待は `miss`
# (M12 は、対照の 1 行だけが出る `deny`)。見出し「一覧の照合」の下のケースは検査を走らせず、`folder-deps.sh` の
# `io_module_exceptions` と `crates/domain/clippy.toml` の禁止の一覧(またはどちらかの写し)を読んで照らす。
#
# 使い方: bash harness/githooks/lib/folder-deps-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
script="$here/folder-deps.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# CI は CARGO_TERM_COLOR=always を渡す。色が付くと cargo の標準エラーの行が `error:` で始まらず、照合が外れる。
export CARGO_TERM_COLOR=never

tree="$work/tree"

# 検査が違反を報告するときの見出し。
heading='^フォルダの依存が許可表にありません'

# 木の中のファイルの先頭に 1 行足す。
#
# $1 根からのパス
# $2 足す行
prepend_to_file() {
  { printf '%s\n' "$2" && cat "$tree/$1"; } >"$tree/$1.next" || return 1
  mv "$tree/$1.next" "$tree/$1"
}

# `folder-deps.sh` のヒアドキュメントの中身に、2 行目として 1 行足したものを出す。中身が 2 行以上なら足した行は
# 一覧の先頭でも末尾でもなく、1 行以下なら何も足さない。
#
# $1 ヒアドキュメントの名前
# $2 足す行
heredoc_with_second_line_of() {
  heredoc_of "$script" "$1" | LINE="$2" awk 'NR == 2 { print ENVIRON["LINE"] } { print }'
}

# 前のケースの木を消し、基準の木 B を置く。各 crate の場所ごとに、許可表で許された相手を参照するファイルを置く。
place_tree_b() {
  local member
  rm -rf "$tree" || return 1
  mkdir -p "$tree/crates" || return 1
  printf '[workspace]\nmembers = ["crates/*"]\nresolver = "3"\n' >"$tree/Cargo.toml" || return 1
  for member in domain application infrastructure presentation tightrope; do
    place_member "$tree/crates/$member" "$member" || return 1
  done

  place_file_under "$tree" crates/domain/src/lib.rs <<'RS' || return 1
pub mod aggregate;
pub mod entity;
pub mod policy;
pub mod value_object;
pub mod workflow;
RS
  place_file_under "$tree" crates/domain/src/value_object.rs <<<'pub struct Strength;' || return 1
  place_file_under "$tree" crates/domain/src/entity.rs <<<'use crate::value_object::Strength;' || return 1
  place_file_under "$tree" crates/domain/src/policy.rs <<<'pub mod lean;' || return 1
  place_file_under "$tree" crates/domain/src/policy/lean.rs <<<'use super::super::value_object::Strength;' || return 1
  place_file_under "$tree" crates/domain/src/aggregate.rs <<<'use crate::{entity::Module, value_object::Strength};' || return 1
  place_file_under "$tree" crates/domain/src/workflow/report/step/resolve.rs \
    <<<'use super::super::super::super::{aggregate::Module, entity, policy::Lean, value_object::Strength};' || return 1
  place_file_under "$tree" crates/domain/tests/model.rs <<'RS' || return 1
use domain::entity::Module;
use domain::value_object::Strength;
RS

  place_file_under "$tree" crates/application/src/lib.rs <<'RS' || return 1
pub mod dto;
pub mod error;
pub mod mapping;
pub mod port;
pub mod usecase;
RS
  place_file_under "$tree" crates/application/src/dto.rs <<'RS' || return 1
#[derive(serde::Serialize)]
pub struct Report;
RS
  place_file_under "$tree" crates/application/src/port.rs <<<'use crate::dto::Report;' || return 1
  place_file_under "$tree" crates/application/src/mapping.rs <<'RS' || return 1
use crate::dto::Report;
use domain::entity::Module;
RS
  place_file_under "$tree" crates/application/src/usecase.rs <<'RS' || return 1
use crate::{dto::Report, error::Failure, mapping::Rows, port::Source};
use domain::workflow::Run;
RS
  place_file_under "$tree" crates/application/src/error.rs <<<'use crate::dto::Report;' || return 1
  place_file_under "$tree" crates/application/tests/flow.rs <<'RS' || return 1
use application::usecase::Run;
use domain::entity::Module;
#[derive(serde::Serialize)]
struct Row;
RS

  place_file_under "$tree" crates/infrastructure/src/lib.rs <<'RS' || return 1
pub mod adapter;
pub mod driver;
pub mod translation;
RS
  place_file_under "$tree" crates/infrastructure/src/driver.rs <<'RS' || return 1
use std::fs;
use std::os::unix::fs::PermissionsExt;
use std::process::Command;
RS
  place_file_under "$tree" crates/infrastructure/src/translation.rs <<<'use application::dto::Report;' || return 1
  place_file_under "$tree" crates/infrastructure/src/adapter.rs <<'RS' || return 1
use crate::{driver::Files, translation::Rows};
use application::{dto::Report, port::Source};
RS
  place_file_under "$tree" crates/infrastructure/tests/io.rs <<'RS' || return 1
use std::fs;
use application::port::Source;
use infrastructure::adapter::Store;
RS

  place_file_under "$tree" crates/presentation/src/lib.rs <<'RS' || return 1
pub mod controller;
pub mod presenter;
pub mod view;
pub mod view_model;
RS
  place_file_under "$tree" crates/presentation/src/controller.rs <<<'use application::dto::Report;' || return 1
  place_file_under "$tree" crates/presentation/src/view_model.rs <<<'pub struct Page;' || return 1
  place_file_under "$tree" crates/presentation/src/presenter.rs <<'RS' || return 1
use crate::view_model::Page;
use application::{dto::Report, error::Failure};
RS
  place_file_under "$tree" crates/presentation/src/view.rs <<'RS' || return 1
use crate::view_model::Page;
use application::dto::Report;
RS
  place_file_under "$tree" crates/presentation/tests/render.rs <<'RS' || return 1
use presentation::view::Page;
use application::{dto::Report, error::Failure};
RS

  place_file_under "$tree" crates/tightrope/src/lib.rs <<'RS' || return 1
pub mod composition;
pub mod exit_code;
pub mod sink;

pub use presentation::controller::cli;
RS
  place_file_under "$tree" crates/tightrope/src/main.rs <<<'fn main() { tightrope::composition::run(); }' || return 1
  place_file_under "$tree" crates/tightrope/src/composition.rs <<'RS' || return 1
use domain::policy::Lean;
use infrastructure::adapter::Store;
RS
  place_file_under "$tree" crates/tightrope/src/sink.rs <<<'use std::fs::File;' || return 1
  place_file_under "$tree" crates/tightrope/src/exit_code.rs <<'RS' || return 1
#[derive(serde::Serialize)]
pub struct ExitCode;
RS
  place_file_under "$tree" crates/tightrope/tests/cli.rs <<'RS' || return 1
use std::process::Command;
use tightrope::composition::run;
RS
}

# 表

place_tree_b || exit 1
run_case pass '' 'P1 基準の木 B(どの場所も許可表で許された相手だけを参照する)は通る' run_with_root "$tree"

place_tree_b || exit 1
rm -rf "$tree/crates/application" || exit 1
run_case pass '' 'P2 表にあって木に無い crate(application)があっても通る' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' 'presentation = { path = "../presentation" }' '' '[dependencies.domain]' 'path = "../domain"' \
  >>"$tree/crates/tightrope/Cargo.toml" || exit 1
run_case pass '' 'P3 依存の path = があっても検査できないとしない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' '["package"]' '"name" = "domain"' 'version = "0.1.0"' 'edition = "2024"' '' "['lib']" "'name' = 'domain'" \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_case pass '' 'P4 引用符付きの見出しとキーで name をディレクトリ名と同じに書けば通る' run_with_root "$tree"

place_tree_b || exit 1
printf '\357\273\277[package]\nname = "domain"\nversion = "0.1.0"\nedition = "2024"\n' >"$tree/crates/domain/Cargo.toml" || exit 1
run_case pass '' 'P5 1 行目の BOM の後ろの [package] の name をディレクトリ名と同じに書けば通る' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[workspace.dependencies]\ns = { package = "serde", version = "1" }\n' >>"$tree/Cargo.toml" || exit 1
run_case pass '' 'P6 根の [workspace.dependencies] の依存の別名を、どのメンバーも使っていなければ通る' run_with_root "$tree"

place_tree_b || exit 1
printf '[package]\nname = """domain"""\nversion = "0.1.0"\nedition = "2024"\n' >"$tree/crates/domain/Cargo.toml" || exit 1
run_case pass '' 'P7 [package] の name を 3 重引用符の文字列でディレクトリ名と同じに書けば通る' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[lib]\npath = "src/lib.rs"\n\n[[bin]]\nname = "x"\npath = "src/main.rs"\n' >>"$tree/crates/tightrope/Cargo.toml" || exit 1
run_case pass '' 'P8 [lib] と [[bin]] の path = が cargo の既定の場所を指していれば通る' run_with_root "$tree"

place_tree_b || exit 1
prepend_to_file crates/domain/src/lib.rs 'use std::fs;' || exit 1
place_file_under "$tree" crates/domain/src/value_object/r1.rs <<<'use std::process::Command;' || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use std::os::unix::fs::PermissionsExt;' || exit 1
place_file_under "$tree" crates/domain/src/policy/r1.rs <<<'use crate::entity::Module;' || exit 1
place_file_under "$tree" crates/domain/src/aggregate/r1.rs <<<'use crate::policy::Lean;' || exit 1
place_file_under "$tree" crates/domain/src/workflow/r1.rs <<<'#[derive(serde::Serialize)] struct Step;' || exit 1
prepend_to_file crates/application/src/lib.rs 'use domain::entity::Module;' || exit 1
place_file_under "$tree" crates/application/src/dto/r1.rs <<<'use domain::entity::Module;' || exit 1
place_file_under "$tree" crates/application/src/port/r1.rs <<<'use crate::mapping::Rows;' || exit 1
place_file_under "$tree" crates/application/src/mapping/r1.rs <<<'use crate::usecase::Run;' || exit 1
place_file_under "$tree" crates/application/src/usecase/r1.rs <<<'use std::fs;' || exit 1
place_file_under "$tree" crates/application/src/error/r1.rs <<<'use crate::port::Source;' || exit 1
prepend_to_file crates/infrastructure/src/lib.rs 'use application::dto::Report;' || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<<'use application::dto::Report;' || exit 1
place_file_under "$tree" crates/infrastructure/src/translation/r1.rs <<<'use std::process::Command;' || exit 1
place_file_under "$tree" crates/infrastructure/src/adapter/r1.rs <<<'use std::os::unix::fs::PermissionsExt;' || exit 1
prepend_to_file crates/presentation/src/lib.rs 'use std::process::exit;' || exit 1
place_file_under "$tree" crates/presentation/src/controller/r1.rs <<<'use std::fs;' || exit 1
place_file_under "$tree" crates/presentation/src/view_model/r1.rs <<<'use application::dto::Report;' || exit 1
place_file_under "$tree" crates/presentation/src/presenter/r1.rs <<<'use crate::controller::cli;' || exit 1
place_file_under "$tree" crates/presentation/src/view/r1.rs <<<'use std::os::fd::AsFd;' || exit 1
place_file_under "$tree" crates/domain/tests/r1.rs <<<'use application::dto::Report;' || exit 1
place_file_under "$tree" crates/application/tests/r1.rs <<<'use presentation::view::Page;' || exit 1
place_file_under "$tree" crates/infrastructure/tests/r1.rs <<<'#[derive(serde::Deserialize)] struct Row;' || exit 1
place_file_under "$tree" crates/presentation/tests/r1.rs <<<'use std::fs;' || exit 1
run_case deny 'crates/domain/src/lib.rs:1: std::fs(許可表の行 domain/src/lib.rs|)
crates/domain/src/value_object/r1.rs:1: std::process(許可表の行 domain/src/value_object|)
crates/domain/src/entity/r1.rs:1: std::os(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/policy/r1.rs:1: domain::entity(許可表の行 domain/src/policy|domain::value_object)
crates/domain/src/aggregate/r1.rs:1: domain::policy(許可表の行 domain/src/aggregate|domain::entity domain::value_object)
crates/domain/src/workflow/r1.rs:1: serde(許可表の行 domain/src/workflow|domain::policy domain::aggregate domain::entity domain::value_object)
crates/application/src/lib.rs:1: domain::entity(許可表の行 application/src/lib.rs|)
crates/application/src/dto/r1.rs:1: domain::entity(許可表の行 application/src/dto|serde)
crates/application/src/port/r1.rs:1: application::mapping(許可表の行 application/src/port|application::dto)
crates/application/src/mapping/r1.rs:1: application::usecase(許可表の行 application/src/mapping|application::dto domain::*)
crates/application/src/usecase/r1.rs:1: std::fs(許可表の行 application/src/usecase|application::port application::mapping application::dto application::error domain::*)
crates/application/src/error/r1.rs:1: application::port(許可表の行 application/src/error|application::dto)
crates/infrastructure/src/lib.rs:1: application::dto(許可表の行 infrastructure/src/lib.rs|)
crates/infrastructure/src/driver/r1.rs:1: application::dto(許可表の行 infrastructure/src/driver|std::fs std::process std::os std::env std::net std::io)
crates/infrastructure/src/translation/r1.rs:1: std::process(許可表の行 infrastructure/src/translation|application::dto)
crates/infrastructure/src/adapter/r1.rs:1: std::os(許可表の行 infrastructure/src/adapter|infrastructure::driver infrastructure::translation application::port application::dto)
crates/presentation/src/lib.rs:1: std::process(許可表の行 presentation/src/lib.rs|)
crates/presentation/src/controller/r1.rs:1: std::fs(許可表の行 presentation/src/controller|application::dto)
crates/presentation/src/view_model/r1.rs:1: application::dto(許可表の行 presentation/src/view_model|)
crates/presentation/src/presenter/r1.rs:1: presentation::controller(許可表の行 presentation/src/presenter|presentation::view_model application::dto application::error)
crates/presentation/src/view/r1.rs:1: std::os(許可表の行 presentation/src/view|presentation::view_model application::dto)
crates/domain/tests/r1.rs:1: application::dto(許可表の domain/src の行の和集合)
crates/application/tests/r1.rs:1: presentation::view(許可表の application/src の行の和集合)
crates/infrastructure/tests/r1.rs:1: serde(許可表の infrastructure/src の行の和集合)
crates/presentation/tests/r1.rs:1: std::fs(許可表の presentation/src の行の和集合)' \
  'R1 * 以外の 21 行と 4 つの crate の tests/ に許可されていない相手を 1 つずつ足すと 25 行出る' run_with_root "$tree"

place_tree_b || exit 1
io_and_serde='use std::fs;
use std::process::Command;
use std::os::unix::fs::PermissionsExt;
#[derive(serde::Serialize)] struct Row;'
for member in domain application infrastructure presentation; do
  prepend_to_file "crates/$member/src/lib.rs" "$io_and_serde" || exit 1
  place_file_under "$tree" "crates/$member/tests/r1.rs" <<<"$io_and_serde" || exit 1
done
for folder in domain/src/value_object domain/src/entity domain/src/policy domain/src/aggregate domain/src/workflow \
  application/src/dto application/src/port application/src/mapping application/src/usecase application/src/error \
  infrastructure/src/driver infrastructure/src/translation infrastructure/src/adapter \
  presentation/src/controller presentation/src/view_model presentation/src/presenter presentation/src/view; do
  place_file_under "$tree" "crates/$folder/r1.rs" <<<"$io_and_serde" || exit 1
done
run_case deny 'crates/domain/src/lib.rs:1: std::fs(許可表の行 domain/src/lib.rs|)
crates/domain/src/lib.rs:2: std::process(許可表の行 domain/src/lib.rs|)
crates/domain/src/lib.rs:3: std::os(許可表の行 domain/src/lib.rs|)
crates/domain/src/lib.rs:4: serde(許可表の行 domain/src/lib.rs|)
crates/domain/src/value_object/r1.rs:1: std::fs(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:2: std::process(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:3: std::os(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:4: serde(許可表の行 domain/src/value_object|)
crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::process(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::os(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: serde(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/policy/r1.rs:1: std::fs(許可表の行 domain/src/policy|domain::value_object)
crates/domain/src/policy/r1.rs:2: std::process(許可表の行 domain/src/policy|domain::value_object)
crates/domain/src/policy/r1.rs:3: std::os(許可表の行 domain/src/policy|domain::value_object)
crates/domain/src/policy/r1.rs:4: serde(許可表の行 domain/src/policy|domain::value_object)
crates/domain/src/aggregate/r1.rs:1: std::fs(許可表の行 domain/src/aggregate|domain::entity domain::value_object)
crates/domain/src/aggregate/r1.rs:2: std::process(許可表の行 domain/src/aggregate|domain::entity domain::value_object)
crates/domain/src/aggregate/r1.rs:3: std::os(許可表の行 domain/src/aggregate|domain::entity domain::value_object)
crates/domain/src/aggregate/r1.rs:4: serde(許可表の行 domain/src/aggregate|domain::entity domain::value_object)
crates/domain/src/workflow/r1.rs:1: std::fs(許可表の行 domain/src/workflow|domain::policy domain::aggregate domain::entity domain::value_object)
crates/domain/src/workflow/r1.rs:2: std::process(許可表の行 domain/src/workflow|domain::policy domain::aggregate domain::entity domain::value_object)
crates/domain/src/workflow/r1.rs:3: std::os(許可表の行 domain/src/workflow|domain::policy domain::aggregate domain::entity domain::value_object)
crates/domain/src/workflow/r1.rs:4: serde(許可表の行 domain/src/workflow|domain::policy domain::aggregate domain::entity domain::value_object)
crates/application/src/lib.rs:1: std::fs(許可表の行 application/src/lib.rs|)
crates/application/src/lib.rs:2: std::process(許可表の行 application/src/lib.rs|)
crates/application/src/lib.rs:3: std::os(許可表の行 application/src/lib.rs|)
crates/application/src/lib.rs:4: serde(許可表の行 application/src/lib.rs|)
crates/application/src/dto/r1.rs:1: std::fs(許可表の行 application/src/dto|serde)
crates/application/src/dto/r1.rs:2: std::process(許可表の行 application/src/dto|serde)
crates/application/src/dto/r1.rs:3: std::os(許可表の行 application/src/dto|serde)
crates/application/src/port/r1.rs:1: std::fs(許可表の行 application/src/port|application::dto)
crates/application/src/port/r1.rs:2: std::process(許可表の行 application/src/port|application::dto)
crates/application/src/port/r1.rs:3: std::os(許可表の行 application/src/port|application::dto)
crates/application/src/port/r1.rs:4: serde(許可表の行 application/src/port|application::dto)
crates/application/src/mapping/r1.rs:1: std::fs(許可表の行 application/src/mapping|application::dto domain::*)
crates/application/src/mapping/r1.rs:2: std::process(許可表の行 application/src/mapping|application::dto domain::*)
crates/application/src/mapping/r1.rs:3: std::os(許可表の行 application/src/mapping|application::dto domain::*)
crates/application/src/mapping/r1.rs:4: serde(許可表の行 application/src/mapping|application::dto domain::*)
crates/application/src/usecase/r1.rs:1: std::fs(許可表の行 application/src/usecase|application::port application::mapping application::dto application::error domain::*)
crates/application/src/usecase/r1.rs:2: std::process(許可表の行 application/src/usecase|application::port application::mapping application::dto application::error domain::*)
crates/application/src/usecase/r1.rs:3: std::os(許可表の行 application/src/usecase|application::port application::mapping application::dto application::error domain::*)
crates/application/src/usecase/r1.rs:4: serde(許可表の行 application/src/usecase|application::port application::mapping application::dto application::error domain::*)
crates/application/src/error/r1.rs:1: std::fs(許可表の行 application/src/error|application::dto)
crates/application/src/error/r1.rs:2: std::process(許可表の行 application/src/error|application::dto)
crates/application/src/error/r1.rs:3: std::os(許可表の行 application/src/error|application::dto)
crates/application/src/error/r1.rs:4: serde(許可表の行 application/src/error|application::dto)
crates/infrastructure/src/lib.rs:1: std::fs(許可表の行 infrastructure/src/lib.rs|)
crates/infrastructure/src/lib.rs:2: std::process(許可表の行 infrastructure/src/lib.rs|)
crates/infrastructure/src/lib.rs:3: std::os(許可表の行 infrastructure/src/lib.rs|)
crates/infrastructure/src/lib.rs:4: serde(許可表の行 infrastructure/src/lib.rs|)
crates/infrastructure/src/driver/r1.rs:4: serde(許可表の行 infrastructure/src/driver|std::fs std::process std::os std::env std::net std::io)
crates/infrastructure/src/translation/r1.rs:1: std::fs(許可表の行 infrastructure/src/translation|application::dto)
crates/infrastructure/src/translation/r1.rs:2: std::process(許可表の行 infrastructure/src/translation|application::dto)
crates/infrastructure/src/translation/r1.rs:3: std::os(許可表の行 infrastructure/src/translation|application::dto)
crates/infrastructure/src/translation/r1.rs:4: serde(許可表の行 infrastructure/src/translation|application::dto)
crates/infrastructure/src/adapter/r1.rs:1: std::fs(許可表の行 infrastructure/src/adapter|infrastructure::driver infrastructure::translation application::port application::dto)
crates/infrastructure/src/adapter/r1.rs:2: std::process(許可表の行 infrastructure/src/adapter|infrastructure::driver infrastructure::translation application::port application::dto)
crates/infrastructure/src/adapter/r1.rs:3: std::os(許可表の行 infrastructure/src/adapter|infrastructure::driver infrastructure::translation application::port application::dto)
crates/infrastructure/src/adapter/r1.rs:4: serde(許可表の行 infrastructure/src/adapter|infrastructure::driver infrastructure::translation application::port application::dto)
crates/presentation/src/lib.rs:1: std::fs(許可表の行 presentation/src/lib.rs|)
crates/presentation/src/lib.rs:2: std::process(許可表の行 presentation/src/lib.rs|)
crates/presentation/src/lib.rs:3: std::os(許可表の行 presentation/src/lib.rs|)
crates/presentation/src/lib.rs:4: serde(許可表の行 presentation/src/lib.rs|)
crates/presentation/src/controller/r1.rs:1: std::fs(許可表の行 presentation/src/controller|application::dto)
crates/presentation/src/controller/r1.rs:2: std::process(許可表の行 presentation/src/controller|application::dto)
crates/presentation/src/controller/r1.rs:3: std::os(許可表の行 presentation/src/controller|application::dto)
crates/presentation/src/controller/r1.rs:4: serde(許可表の行 presentation/src/controller|application::dto)
crates/presentation/src/view_model/r1.rs:1: std::fs(許可表の行 presentation/src/view_model|)
crates/presentation/src/view_model/r1.rs:2: std::process(許可表の行 presentation/src/view_model|)
crates/presentation/src/view_model/r1.rs:3: std::os(許可表の行 presentation/src/view_model|)
crates/presentation/src/view_model/r1.rs:4: serde(許可表の行 presentation/src/view_model|)
crates/presentation/src/presenter/r1.rs:1: std::fs(許可表の行 presentation/src/presenter|presentation::view_model application::dto application::error)
crates/presentation/src/presenter/r1.rs:2: std::process(許可表の行 presentation/src/presenter|presentation::view_model application::dto application::error)
crates/presentation/src/presenter/r1.rs:3: std::os(許可表の行 presentation/src/presenter|presentation::view_model application::dto application::error)
crates/presentation/src/presenter/r1.rs:4: serde(許可表の行 presentation/src/presenter|presentation::view_model application::dto application::error)
crates/presentation/src/view/r1.rs:1: std::fs(許可表の行 presentation/src/view|presentation::view_model application::dto)
crates/presentation/src/view/r1.rs:2: std::process(許可表の行 presentation/src/view|presentation::view_model application::dto)
crates/presentation/src/view/r1.rs:3: std::os(許可表の行 presentation/src/view|presentation::view_model application::dto)
crates/presentation/src/view/r1.rs:4: serde(許可表の行 presentation/src/view|presentation::view_model application::dto)
crates/domain/tests/r1.rs:1: std::fs(許可表の domain/src の行の和集合)
crates/domain/tests/r1.rs:2: std::process(許可表の domain/src の行の和集合)
crates/domain/tests/r1.rs:3: std::os(許可表の domain/src の行の和集合)
crates/domain/tests/r1.rs:4: serde(許可表の domain/src の行の和集合)
crates/application/tests/r1.rs:1: std::fs(許可表の application/src の行の和集合)
crates/application/tests/r1.rs:2: std::process(許可表の application/src の行の和集合)
crates/application/tests/r1.rs:3: std::os(許可表の application/src の行の和集合)
crates/infrastructure/tests/r1.rs:4: serde(許可表の infrastructure/src の行の和集合)
crates/presentation/tests/r1.rs:1: std::fs(許可表の presentation/src の行の和集合)
crates/presentation/tests/r1.rs:2: std::process(許可表の presentation/src の行の和集合)
crates/presentation/tests/r1.rs:3: std::os(許可表の presentation/src の行の和集合)
crates/presentation/tests/r1.rs:4: serde(許可表の presentation/src の行の和集合)' \
  'R2 std::fs・std::process・std::os を許すのは driver の行だけ、serde を許すのは dto の行だけで、tests/ はその crate の src の行の和集合で照らす' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::env::var;
use std::net::TcpStream;
fn f() { std::env::set_current_dir("x"); }
fn g() -> std::net::UdpSocket { todo!() }
RS
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<'RS' || exit 1
use std::env::var;
use std::net::TcpStream;
RS
place_file_under "$tree" crates/infrastructure/src/translation/r1.rs <<<'use std::env::var;' || exit 1
place_file_under "$tree" crates/presentation/src/view/r1.rs <<<'use std::net::TcpStream;' || exit 1
place_file_under "$tree" crates/domain/tests/r1.rs <<<'use std::env::var;' || exit 1
place_file_under "$tree" crates/infrastructure/tests/r1.rs <<'RS' || exit 1
use std::env::var;
use std::net::TcpStream;
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::net(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: std::net(許可表の行 domain/src/entity|domain::value_object)
crates/infrastructure/src/translation/r1.rs:1: std::env(許可表の行 infrastructure/src/translation|application::dto)
crates/presentation/src/view/r1.rs:1: std::net(許可表の行 presentation/src/view|presentation::view_model application::dto)
crates/domain/tests/r1.rs:1: std::env(許可表の domain/src の行の和集合)' \
  'R3 std::env・std::net を許すのは driver の行だけで、tests/ はその crate の src の行の和集合で照らす' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use std::io::stdin;' || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<'RS' || exit 1
use std::io;
use std::io::stdin;
RS
place_file_under "$tree" crates/infrastructure/src/translation/r1.rs <<<'fn f() -> std::io::Stdout { todo!() }' || exit 1
place_file_under "$tree" crates/presentation/src/view/r1.rs <<<'use std::io::stdin;' || exit 1
place_file_under "$tree" crates/domain/tests/r1.rs <<<'use std::io::stdin;' || exit 1
place_file_under "$tree" crates/infrastructure/tests/r1.rs <<<'use std::io::stdin;' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/infrastructure/src/translation/r1.rs:1: std::io(許可表の行 infrastructure/src/translation|application::dto)
crates/presentation/src/view/r1.rs:1: std::io(許可表の行 presentation/src/view|presentation::view_model application::dto)
crates/domain/tests/r1.rs:1: std::io(許可表の domain/src の行の和集合)' \
  'R4 std::io を許すのは driver の行だけで、tests/ はその crate の src の行の和集合で照らす' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/application/src/mapping/r1.rs <<'RS' || exit 1
use presentation::view::Page;
use domain::workflow::Run;
RS
run_case deny 'crates/application/src/mapping/r1.rs:1: presentation::view(許可表の行 application/src/mapping|application::dto domain::*)' \
  'T1 domain::* は domain の下だけを通し、domain 以外の crate は通さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/infrastructure/tests/r1.rs <<'RS' || exit 1
use std::process::Command;
use application::port::Source;
use infrastructure::adapter::Store;
use domain::entity::Module;
RS
run_case deny 'crates/infrastructure/tests/r1.rs:4: domain::entity(許可表の infrastructure/src の行の和集合)' \
  'T2 結合テストは、その crate の src の行の和集合と各フォルダで照らす' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use crate::policy::Lean;' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)' \
  'D1 引数なしで呼ぶとカレントディレクトリを根として検査する' run_in_root "$tree"

# 参照の綴り

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() -> Vec<crate::policy::Lean> { crate::aggregate::build() }
fn g() { crate::value_object::std::fs::read(); }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:1: domain::aggregate(許可表の行 domain/src/entity|domain::value_object)' \
  'F1 式の中のパスとジェネリクスの中のパスを拾い、パスの続きの段(::std)は拾わない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use crate::{
    value_object::Strength,
    policy::Lean,
    aggregate::Module,
};
RS
run_case deny 'crates/domain/src/entity/r1.rs:3: domain::policy(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: domain::aggregate(許可表の行 domain/src/entity|domain::value_object)' \
  'F2 複数行の use crate::{…} は要素の行で出す' run_with_root "$tree"

place_tree_b || exit 1
printf 'use std::\nfs::File;\n' | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'F58 use の葉の段が行をまたいでも(use std::<改行>fs::File;)、葉の最初の段の行で出す' run_with_root "$tree"

place_tree_b || exit 1
printf 'use std::io::{\n*};\nuse std::io::{Read,\n*};\n' | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:2: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: std::io(許可表の行 domain/src/entity|domain::value_object)' \
  'F59 use のグループの中で次の行に置いた *(use std::io::{<改行>*}; と use std::io::{Read,<改行>*};)は * の行で出す' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use std::{fs::{self, File}, io};' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:1: std::io(許可表の行 domain/src/entity|domain::value_object)' \
  'F3 入れ子のグループと self は展開し、同じ行の同じ参照先は 1 行にまとめる' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use {crate::policy::Lean, ::std::fs::read};' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'F4 トップのグループと先頭の :: を読む' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use super::super::policy::Lean;
fn f() { self::super::super::aggregate::build(); super::Sibling; }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: domain::aggregate(許可表の行 domain/src/entity|domain::value_object)' \
  'F5 super と self::super が根まで上がれば次の段をフォルダとし、自分のフォルダに留まる super は出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'macro_rules! lean { () => { $crate::policy::Lean } }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)' \
  'F6 macro_rules! の中の $crate:: は crate:: と読む' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/policy/r1.rs <<'RS' || exit 1
pub(crate) fn a() {}
pub(super) fn b() {}
pub(in crate::policy) fn c() {}
fn d() { crate::entity::Module; }
RS
run_case deny 'crates/domain/src/policy/r1.rs:4: domain::entity(許可表の行 domain/src/policy|domain::value_object)' \
  'F7 pub(crate) / pub(super) / pub(in crate::policy) は出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use crate::policy as p;' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)' \
  'F8 フォルダに as で別名を付けても、参照先はそのフォルダ' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/application/src/port/r1.rs <<'RS' || exit 1
use serde_json::Value;
#[serde(rename = "x")]
struct Query;
RS
run_case deny 'crates/application/src/port/r1.rs:2: serde(許可表の行 application/src/port|application::dto)' \
  'F9 serde は名前がどこに出ても serde と数え、serde_json は数えない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::os::unix::fs::MetadataExt;
use std::os::fd::AsFd;
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::os(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::os(許可表の行 domain/src/entity|domain::value_object)' \
  'F10 std::os の下はどの段も std::os と数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/value_object/r1.rs <<'RS' || exit 1
fn a() -> i32 { return ::std::process::exit(1); }
fn b(p: &str) { for _e in ::std::fs::read_dir(p) {} }
fn c(f: &mut ::std::fs::File) {}
impl ::std::process::Termination for Strength {}
fn d(x: &dyn ::std::os::fd::AsFd) {}
fn e() -> i32 { if ::std::fs::exists("x") { 1 } else { 0 } }
RS
run_case deny 'crates/domain/src/value_object/r1.rs:1: std::process(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:2: std::fs(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:3: std::fs(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:4: std::process(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:5: std::os(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:6: std::fs(許可表の行 domain/src/value_object|)' \
  'F12 キーワード(return / in / mut / impl / dyn / if)の直後の ::std はパスの続きの段と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/value_object/r1.rs <<'RS' || exit 1
fn d() -> ::std::process::ExitCode { todo!() }
fn e(x: u8) { match x { 0 => {} _ => ::std::fs::remove_file("x") } }
fn g() -> ::domain::entity::Module { todo!() }
RS
run_case deny 'crates/domain/src/value_object/r1.rs:1: std::process(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:2: std::fs(許可表の行 domain/src/value_object|)
crates/domain/src/value_object/r1.rs:3: domain::entity(許可表の行 domain/src/value_object|)' \
  'F13 -> と => の後ろの ::std と ::<crate> はパスの続きの段と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/value_object/r1.rs <<'RS' || exit 1
fn f() { foo::std::fs::read("x"); r#return::std::process::exit(1); }
fn g() { ::std::fs::read("x"); }
RS
run_case deny 'crates/domain/src/value_object/r1.rs:2: std::fs(許可表の行 domain/src/value_object|)' \
  'F14 キーワードでない識別子の後ろの ::std はパスの続きの段として拾わない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() { std::/**/fs::read("x"); }
fn g() { crate::/**/policy::Lean; }
fn h() { crate::value_object::Strength::<u8>::new(); }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(:: の後ろが識別子でないパス)
crates/domain/src/entity/r1.rs:2: 読めない参照の形(:: の後ろが識別子でないパス)' \
  'F15 :: の後ろが識別子でないパスは読めない形で、型引数の ::< は出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/application/src/port/r1.rs <<'RS' || exit 1
use crate::dto::serde::Serialize;
use crate::dto::Report;
RS
run_case deny 'crates/application/src/port/r1.rs:1: serde(許可表の行 application/src/port|application::dto)' \
  'F16 use の中でも、serde はパスのどの段に出ても serde と数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/value_object/r1.rs <<'RS' || exit 1
fn f<'a>(x: &'a ::std::fs::File) {}
RS
run_case deny 'crates/domain/src/value_object/r1.rs:1: std::fs(許可表の行 domain/src/value_object|)' \
  'F17 ライフタイムの後ろの ::std はパスの続きの段と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() { std::env::future_item(); }
use std::net::FutureSocket;
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::net(許可表の行 domain/src/entity|domain::value_object)' \
  'F18 std に無い名前でも std::env・std::net の下なら I/O と数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::env;
use std::net::*;
use std::{env as e, net::{self}};
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::net(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::net(許可表の行 domain/src/entity|domain::value_object)' \
  'F19 std::env・std::net をモジュールのまま use する形(glob・self・別名)も I/O と数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::net::{AddrParseError, IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr, SocketAddrV4, SocketAddrV6};
fn os() -> &'static str { std::env::consts::OS }
use std::env::consts::*;
fn home() -> bool { std::env::var("HOME").is_ok() }
RS
run_case deny 'crates/domain/src/entity/r1.rs:4: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'F20 I/O を伴わない std の項目(std::env::consts・std::net::Ipv4Addr など)とその下の名前は数えず、同じファイルの std::env::var だけを出す' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::net::{
    Ipv4Addr,
    TcpStream,
};
RS
run_case deny 'crates/domain/src/entity/r1.rs:3: std::net(許可表の行 domain/src/entity|domain::value_object)' \
  'F21 複数行のグループで I/O を伴わない項目と伴う項目を並べると、伴う項目の行だけを出す' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
pub use std::net::Ipv4Addr;
pub use std::env::var;
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: 読めない参照の形(I/O か serde の再エクスポート)' \
  'F22 pub use で I/O を伴わない項目を再エクスポートしても出さず、std::env の項目なら参照と再エクスポートの両方を出す' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() -> &'static str { std::env!("PATH") }
fn g() -> &'static str { env!("PATH") }
fn h() { std::env::future_macro!() }
fn i() { application::future_macro!() }
RS
run_case deny 'crates/domain/src/entity/r1.rs:3: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: application::future_macro(許可表の行 domain/src/entity|domain::value_object)' \
  'F23 std の直下のマクロの呼び出し(std::env!(…))とパスの無い env!(…) は数えず、std::env の下と crate の直下のマクロの呼び出しは参照と数える' \
  run_with_root "$tree"

place_tree_b || exit 1
no_exceptions_script="$(script_copy_of "$work/no-exceptions-script" io_module_exceptions '')" || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn os() -> &'static str { std::env::consts::OS }
fn home() -> bool { std::env::var("HOME").is_ok() }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'F24 folder-deps.sh の写しで io_module_exceptions を空にすると、I/O を伴わない項目(std::env::consts)も I/O と数える' \
  bash "$no_exceptions_script" "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() -> &'static str { std::env::constsx::OS }
fn g() -> std::net::Ipv4AddrV2 { todo!() }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::net(許可表の行 domain/src/entity|domain::value_object)' \
  'F25 I/O を伴わない項目と前方だけ一致する名前は I/O と数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() -> std::env::Ipv4Addr { todo!() }
fn g() -> &'static str { std::process::consts::OS }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::process(許可表の行 domain/src/entity|domain::value_object)' \
  'F26 I/O を伴わない項目の名前でも、別の I/O のモジュールの下なら I/O と数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'fn f() -> bool { std::env::/**/var("HOME").is_ok() }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:1: 読めない参照の形(:: の後ろが識別子でないパス)' \
  'F27 std の 2 段で止まるパスは、! が続かなければマクロの呼び出しと読まない(std::env::/**/var は std::env と数える)' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'fn f() { m!(std::fs ! ::read("x")) }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'F28 std の 2 段のパスに続く ! の次が ( / [ / { でなければ、マクロの呼び出しと読まない(std::fs ! ::read は std::fs と数える)' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'fn a() { m!(std::fs::{read}) }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:1: 読めない参照の形(:: の後ろが識別子でないパス)' \
  'F29 std の 2 段のパスの次が ! でなければ、その次が ( / [ / { でもマクロの呼び出しと読まない(std::fs::{read} は std::fs と数える)' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() -> &'static str { std::env!["PATH"] }
fn g() -> &'static str { std::env!{"PATH"} }
fn h() -> bool { std::env::var("HOME").is_ok() }
RS
run_case deny 'crates/domain/src/entity/r1.rs:3: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'F30 std の直下のマクロを [ / { で呼んでも数えず(std::env![…]・std::env!{…})、同じファイルの std::env::var だけを出す' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() -> u64 { std::random::random() }
use std::future_module::Thing;
RS
place_file_under "$tree" crates/infrastructure/src/translation/r1.rs <<<'use std::future_module::Thing;' || exit 1
place_file_under "$tree" crates/presentation/src/view/r1.rs <<<'use std::future_module::Thing;' || exit 1
place_file_under "$tree" crates/domain/tests/r1.rs <<<'use std::future_module::Thing;' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::random(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::future_module(許可表の行 domain/src/entity|domain::value_object)
crates/infrastructure/src/translation/r1.rs:1: std::future_module(許可表の行 infrastructure/src/translation|application::dto)
crates/presentation/src/view/r1.rs:1: std::future_module(許可表の行 presentation/src/view|presentation::view_model application::dto)
crates/domain/tests/r1.rs:1: std::future_module(許可表の domain/src の行の和集合)' \
  'F31 non_io_modules に無い std の直下のモジュール(std に後から足されるものと unstable のもの)は I/O のモジュールと数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<'RS' || exit 1
use std::io::stdin;
use std::future_module::Thing;
RS
place_file_under "$tree" crates/tightrope/src/composition/r1.rs <<<'use std::future_module::Thing;' || exit 1
run_case deny 'crates/infrastructure/src/driver/r1.rs:2: std::future_module(許可表の行 infrastructure/src/driver|std::fs std::process std::os std::env std::net std::io)' \
  'F32 driver でも、行に無い std のモジュール(std に後から足されるもの)は出し、相手が * の行は出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn a() { let _ = std::io::pipe(); }
use std::io::PipeReader;
fn b() { std::io::future_item(); }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::io(許可表の行 domain/src/entity|domain::value_object)' \
  'F33 clippy の一覧に無い std::io の I/O を伴う項目(std::io::PipeReader)と、一覧に並ぶ std::io::pipe も名前で数え、std に無い名前も I/O と数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn position() -> std::io::Result<u64> { Ok(std::io::Cursor::new(b"x").position()) }
use std::io::{Error, ErrorKind, SeekFrom};
fn kind(e: &std::io::Error) -> std::io::ErrorKind { e.kind() }
fn input() -> std::io::Stdin { std::io::stdin() }
RS
run_case deny 'crates/domain/src/entity/r1.rs:4: std::io(許可表の行 domain/src/entity|domain::value_object)' \
  'F34 I/O を伴わない std::io の項目(T13 の Cursor と、Result・Error など)とその下の名前は数えず、同じファイルの std::io::stdin だけを出す' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::io;
use std::io::*;
use std::{io as i, fmt};
use std::io::{self, Write};
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: std::io(許可表の行 domain/src/entity|domain::value_object)' \
  'F35 std::io をモジュールのまま use する形(glob・self・別名)は I/O と数える' run_with_root "$tree"

place_tree_b || exit 1
no_non_io_modules_script="$(script_copy_of "$work/no-non-io-modules-script" non_io_modules '')" || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::collections::HashMap;
fn f(x: &dyn std::fmt::Debug) {}
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::collections(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::fmt(許可表の行 domain/src/entity|domain::value_object)' \
  'F36 folder-deps.sh の写しで non_io_modules を空にすると、non_io_modules のモジュール(std::collections・std::fmt)も I/O と数える' \
  bash "$no_non_io_modules_script" "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::format;
fn f() -> String { std::format!("x") }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::format(許可表の行 domain/src/entity|domain::value_object)' \
  'F37 std の直下のマクロを use で取り込む形(use std::format;)はモジュールと見分けずに I/O と数え、呼び出し(std::format!(…))は数えない' \
  run_with_root "$tree"

place_tree_b || exit 1
printf 'use std::\342\200\216fs;\nuse std::\342\200\216fmt;\n' | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'F38 std:: の直後に U+200E を挟んでも、I/O のモジュール(std::fs)は数え、non_io_modules のモジュール(std::fmt)は数えない' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::collections::HashMap;
use std::time::Instant;
use std::thread::spawn;
fn f() -> std::path::PathBuf { std::path::PathBuf::new() }
use std::sync::Arc;
fn g() -> std::f64::consts::PI { todo!() }
use std::future_module::Thing;
RS
run_case deny 'crates/domain/src/entity/r1.rs:7: std::future_module(許可表の行 domain/src/entity|domain::value_object)' \
  'F39 non_io_modules のモジュール(std::collections・std::time・std::thread・std::path など)の下は数えず、同じファイルの一覧に無いモジュールだけを出す' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::collectionsx::HashMap;
fn f() -> std::f::X { todo!() }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::collectionsx(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::f(許可表の行 domain/src/entity|domain::value_object)' \
  'F40 non_io_modules の行と前方だけ一致する名前・行の一部だけの名前は I/O のモジュールと数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::path::Path;
use std::io::Cursor;
use std::fmt;
fn f() { std::fs::write("a", "b"); }
RS
run_case deny 'crates/domain/src/entity/r1.rs:4: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'F41 non_io_modules のモジュール(std::path・std::fmt)と、std::io の I/O を伴わない項目(std::io::Cursor)は照らさない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::io::Cursor;
use std::io::prelude::*;
fn f(r: &mut dyn std::io::prelude::Read) {}
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::io(許可表の行 domain/src/entity|domain::value_object)' \
  'F42 std::io::prelude とその下は(glob も、prelude を通した Read も)I/O と数え、同じファイルの std::io::Cursor は数えない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::io::{Bytes, Chain, Empty, IntoInnerError, IoSlice, IoSliceMut};
fn a(_: std::io::Lines<&[u8]>, _: std::io::Repeat, _: std::io::Sink) {}
use std::io::{Split, Take, WriterPanicked};
fn b() -> (std::io::Empty, std::io::Sink) { (std::io::empty(), std::io::sink()) }
fn c() -> std::io::Repeat { std::io::repeat(0) }
fn input() -> std::io::Stdin { std::io::stdin() }
RS
run_case deny 'crates/domain/src/entity/r1.rs:6: std::io(許可表の行 domain/src/entity|domain::value_object)' \
  'F43 I/O と数えない(io_module_exceptions に残す)std::io の項目のうち F34 が名指ししないもの(Bytes・Lines・Sink・empty・sink など 15 項目)は数えず、同じファイルの std::io::stdin だけを出す' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::alloc::Layout;
fn f() -> std::vec::Vec<u8> { std::vec::Vec::new() }
use std::future_module::Thing;
RS
run_case deny 'crates/domain/src/entity/r1.rs:3: std::future_module(許可表の行 domain/src/entity|domain::value_object)' \
  'F44 non_io_modules の先頭と末尾の行のモジュール(std::alloc・std::vec)の下は数えず、同じファイルの一覧に無いモジュールだけを出す' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::io::Read;
use std::io::Write;
use std::io::BufRead;
fn f(_: &mut dyn std::io::Seek) {}
fn g(_: std::io::BufReader<&[u8]>) {}
fn h() { let _ = std::io::read_to_string(std::io::empty()); }
fn i() { let _ = std::io::copy(&mut std::io::empty(), &mut std::io::sink()); }
fn j(_: std::io::BufWriter<Vec<u8>>) {}
fn k(_: std::io::LineWriter<Vec<u8>>) {}
fn position() -> std::io::Result<u64> { Ok(std::io::Cursor::new(b"x").position()) }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:5: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:6: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:7: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:8: std::io(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:9: std::io(許可表の行 domain/src/entity|domain::value_object)' \
  'F45 clippy の一覧に並ぶ、またはメソッドを並べた std::io の項目(Read・Write・BufRead・Seek・BufReader・read_to_string・copy・BufWriter・LineWriter)は 1 行ずつ I/O と数え、同じファイルの std::io::Cursor と Result は数えない' \
  run_with_root "$tree"

place_tree_b || exit 1
no_table_script="$(script_copy_of "$work/no-table-script" allowed_dependencies '')" || exit 1
run_case deny 'application/src/dto: 許可表に行が無い場所
application/src/error: 許可表に行が無い場所
application/src/lib.rs: 許可表に行が無い場所
application/src/mapping: 許可表に行が無い場所
application/src/port: 許可表に行が無い場所
application/src/usecase: 許可表に行が無い場所
application/tests: 許可表に行が無い場所
domain/src/aggregate: 許可表に行が無い場所
domain/src/entity: 許可表に行が無い場所
domain/src/lib.rs: 許可表に行が無い場所
domain/src/policy: 許可表に行が無い場所
domain/src/value_object: 許可表に行が無い場所
domain/src/workflow: 許可表に行が無い場所
domain/tests: 許可表に行が無い場所
infrastructure/src/adapter: 許可表に行が無い場所
infrastructure/src/driver: 許可表に行が無い場所
infrastructure/src/lib.rs: 許可表に行が無い場所
infrastructure/src/translation: 許可表に行が無い場所
infrastructure/tests: 許可表に行が無い場所
presentation/src/controller: 許可表に行が無い場所
presentation/src/lib.rs: 許可表に行が無い場所
presentation/src/presenter: 許可表に行が無い場所
presentation/src/view: 許可表に行が無い場所
presentation/src/view_model: 許可表に行が無い場所
presentation/tests: 許可表に行が無い場所
tightrope/src/composition: 許可表に行が無い場所
tightrope/src/exit_code: 許可表に行が無い場所
tightrope/src/lib.rs: 許可表に行が無い場所
tightrope/src/main.rs: 許可表に行が無い場所
tightrope/src/sink: 許可表に行が無い場所
tightrope/tests: 許可表に行が無い場所' \
  'F46 folder-deps.sh の写しで allowed_dependencies を空にすると、検査できないとせず、どの場所も許可表に行が無い場所として出す' \
  bash "$no_table_script" "$tree"

place_tree_b || exit 1
{
  for whitespace in '\v' '\f' '\302\205' '\342\200\216' '\342\200\217' '\342\200\250' '\342\200\251'; do
    printf "fn f() { m!(std${whitespace}::fs::read(1)); }\n"
  done
  printf 'fn g() { crate\v::policy::x(); super\342\200\216::super::aggregate::x(); }\n'
} | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:5: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:6: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:7: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:8: domain::policy(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:8: domain::aggregate(許可表の行 domain/src/entity|domain::value_object)' \
  'F47 パスの根(super を重ねた根の途中を含む)と :: の間に、rustc が空白とみなす字(垂直タブ・改ページ・U+0085・U+200E・U+200F・U+2028・U+2029)を挟んだパスも、マクロの引数の中のものを含めて参照に数える' run_with_root "$tree"

place_tree_b || exit 1
printf 'use\fstd::fs::File;\nuse std\342\200\216::fs;\nuse std\v::{process::Command,\fnet::TcpStream};\nuse\vfoo\f::bar;\nuse crate::value_object\342\200\216::Strength;\n' |
  place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::process(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::net(許可表の行 domain/src/entity|domain::value_object)' \
  'F48 use の木の中に、rustc が空白とみなす字を挟んでも、use の木と出さずに読み、許可されていない相手だけを出す' run_with_root "$tree"

place_tree_b || exit 1
printf 'fn f() { foo\f::std::fs::read(1); foo::\342\200\216std::process::id(); }\nconst A: &str = std::env\f!("A");\nfn g() { std::env::args(); }\n' |
  place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:3: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'F49 rustc が空白とみなす字を挟んだパスの途中の std(foo::std::fs)と std の直下のマクロの呼び出し(std::env!)は、参照に数えない' run_with_root "$tree"

place_tree_b || exit 1
printf '\357\273\277// use std::fs;\nuse std::env::Args;\n' | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'F50 1 行目の BOM の後ろの // の行の中身は、参照に数えない' run_with_root "$tree"

place_tree_b || exit 1
printf 'fn f() { std\t::fs::read(1); std\r::process::id(); }\nuse std::{\r\n\tenv::Args,\r\n\tnet::TcpStream,\r\n};\r\n' |
  place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:1: std::process(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: std::net(許可表の行 domain/src/entity|domain::value_object)' \
  'F51 パスの根と :: の間のタブと復帰、use の木の中のタブの字下げと CRLF の改行は、半角の空白と同じに読む' run_with_root "$tree"

place_tree_b || exit 1
printf 'mod m {\n\t// use std::fs::File;\n\tuse std::env::Args;\n}\n' | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:3: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'F52 タブで字下げした // の行の中身は、参照に数えない' run_with_root "$tree"

place_tree_b || exit 1
printf 'pub use a::b::c::d::e::f::g::serde::X;\npub use a::{b::{c::{d::{e::{f::{g::{serde::X}}}}}}};\npub use a::b::c::d::e::f::serde::{self};\npub use x::{\nserde::A,\nB,\n};\npub use serde::{\na::serde::X,\nB,\n};\n' |
  place_file_under "$tree" crates/application/src/dto/r1.rs || exit 1
run_case deny 'crates/application/src/dto/r1.rs:1: 読めない参照の形(I/O か serde の再エクスポート)
crates/application/src/dto/r1.rs:2: 読めない参照の形(I/O か serde の再エクスポート)
crates/application/src/dto/r1.rs:3: 読めない参照の形(I/O か serde の再エクスポート)
crates/application/src/dto/r1.rs:5: 読めない参照の形(I/O か serde の再エクスポート)
crates/application/src/dto/r1.rs:9: 読めない参照の形(I/O か serde の再エクスポート)
crates/application/src/dto/r1.rs:10: 読めない参照の形(I/O か serde の再エクスポート)' \
  'F53 pub の付いた use の serde は、照らすのに要る段数より後ろの段(a::b::c::d::e::f::g::serde::X の葉・入れ子のグループの中の葉・グループの中の self で閉じた接頭辞)でも I/O か serde の再エクスポートとして出し、グループの中では葉ごとに数える(pub use x::{<改行>serde::A,<改行>B,<改行>}; は serde::A の行だけ、pub use serde::{<改行>a::serde::X,<改行>B,<改行>}; は 2 つの葉の行の両方)' run_with_root "$tree"

place_tree_b || exit 1
prepend_to_file crates/domain/src/lib.rs $'use std::{fs, env::consts};\nconst OS: &str = std::env::consts::OS;' || exit 1
run_case deny 'crates/domain/src/lib.rs:1: std::fs(許可表の行 domain/src/lib.rs|)' \
  'F54 src からの深さが 0 の場所(domain/src/lib.rs)でも、std の I/O のモジュールの下の I/O と数えない項目(std::env::consts)は use のグループの中の葉でも式の中のパスでも照らさず、同じグループの std::fs だけを出す' run_with_root "$tree"

nested_use_tree_labels=(
  'F55 use の木の波括弧(b::{)を深さ 5 万に入れ子にした use も、プロセスごとの CPU 時間 5 秒と仮想メモリ 512 MiB の上限のうちに検査できなくならずに読み終え、後ろに置いた use の std::fs を出す'
  'F56 use の木の波括弧を、段ごとに葉を 1 つ置いて(x, b::{)深さ 5 万に入れ子にした use も、プロセスごとの CPU 時間 5 秒と仮想メモリ 512 MiB の上限のうちに検査できなくならずに読み終え、後ろに置いた use の std::fs を出す'
)
nested_use_tree_virtual_memory_kib=524288
if (ulimit -v "$nested_use_tree_virtual_memory_kib") 2>/dev/null; then
  place_tree_b || exit 1
  { printf 'use a::{\n' && repeated_lines_of 49999 'b::{' && printf 'c\n' && repeated_lines_of 50000 '}' && printf ';\nuse std::fs;\n'; } |
    place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
  run_case deny 'crates/domain/src/entity/r1.rs:100003: std::fs(許可表の行 domain/src/entity|domain::value_object)' "${nested_use_tree_labels[0]}" \
    run_within_virtual_memory_kib "$nested_use_tree_virtual_memory_kib" run_with_root_within_cpu_seconds 5 "$tree"

  place_tree_b || exit 1
  { printf 'use a::{\n' && repeated_lines_of 49999 'x, b::{' && printf 'c\n' && repeated_lines_of 50000 '}' && printf ';\nuse std::fs;\n'; } |
    place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
  run_case deny 'crates/domain/src/entity/r1.rs:100003: std::fs(許可表の行 domain/src/entity|domain::value_object)' "${nested_use_tree_labels[1]}" \
    run_within_virtual_memory_kib "$nested_use_tree_virtual_memory_kib" run_with_root_within_cpu_seconds 5 "$tree"
else
  report_skipped_cases "ulimit -v で仮想メモリの上限($nested_use_tree_virtual_memory_kib KiB)を掛けられない" "${nested_use_tree_labels[@]}"
fi

place_tree_b || exit 1
printf 'use self::super::super::y;\nuse self::super::super::super::y;\n' | place_file_under "$tree" crates/domain/src/entity/p/r.rs || exit 1
run_case deny 'crates/domain/src/entity/p/r.rs:2: domain::y(許可表の行 domain/src/entity|domain::value_object)' \
  'F57 src からの深さが 3 の場所(domain/src/entity/p/r.rs)でも、use の self と super が根まで届けば 5 段目を根の次の段として照らし(self::super::super::super::y は domain::y)、根まで届かない self::super::super::y は出さない' run_with_root "$tree"

# 場所

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/policy/lean/tests.rs <<'RS' || exit 1
use super::*;
use crate::entity::Module;
RS
place_file_under "$tree" crates/domain/src/policy/lean/tests/edge.rs <<<'use crate::aggregate::Module;' || exit 1
run_case deny 'crates/domain/src/policy/lean/tests.rs:2: domain::entity(許可表の行 domain/src/policy|domain::value_object)
crates/domain/src/policy/lean/tests/edge.rs:1: domain::aggregate(許可表の行 domain/src/policy|domain::value_object)' \
  'L1 単体テスト(tests.rs と tests/<観点>.rs)は、そのフォルダの行で照らす' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/service.rs <<<'use crate::entity::Module;' || exit 1
place_file_under "$tree" crates/domain/src/service/r1.rs <<<'use std::fs;' || exit 1
run_case deny 'domain/src/service: 許可表に行が無い場所' \
  'L2 許可表に行が無いフォルダは、ファイルがいくつあっても 1 行だけ出し、参照は照らさない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/build.rs <<<'use std::fs;' || exit 1
place_file_under "$tree" crates/domain/examples/demo.rs <<<'fn main() {}' || exit 1
place_file_under "$tree" crates/domain/src/tests.rs <<<'use crate::entity::Module;' || exit 1
run_case deny 'domain/build.rs: 許可表に行が無い場所
domain/examples: 許可表に行が無い場所
domain/src/tests: 許可表に行が無い場所' \
  'L3 build.rs・examples/・src/tests.rs は許可表に行が無い場所' run_with_root "$tree"

place_tree_b || exit 1
printf '[workspace]\nmembers = ["crates/*"]\nexclude = ["crates/scratch"]\nresolver = "3"\n' >"$tree/Cargo.toml" || exit 1
place_member "$tree/crates/extra" extra || exit 1
place_file_under "$tree" crates/extra/src/lib.rs <<<'use std::fs;' || exit 1
place_file_under "$tree" crates/scratch/src/lib.rs <<<'use std::fs;' || exit 1
run_case deny 'extra/src/lib.rs: 許可表に行が無い場所
scratch/src: 許可表に行が無い場所' \
  'L4 表に無いメンバーと Cargo.toml の無いディレクトリは許可表に行が無い場所' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/tests/fixtures/deep/a.rs <<<'use std::fs;' || exit 1
place_file_under "$tree" crates/domain/tests/support/deep/b.rs <<<'use std::process;' || exit 1
place_file_under "$tree" crates/domain/src/value_object/fixtures/c.rs <<<'use std::fs;' || exit 1
run_case deny 'crates/domain/src/value_object/fixtures/c.rs:1: std::fs(許可表の行 domain/src/value_object|)
crates/domain/tests/support/deep/b.rs:1: std::process(許可表の domain/src の行の和集合)' \
  'L5 見ないのは crate の tests/fixtures/ の下だけ' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/tests/r1.rs <<'RS' || exit 1
use crate::helper;
use self::fixture;
use super::shared;
use domain::entity::Module;
use application::dto::Report;
RS
run_case deny 'crates/domain/tests/r1.rs:5: application::dto(許可表の domain/src の行の和集合)' \
  'L6 結合テストの crate:: / self:: / super:: は照らさず、crate 名で書いた参照は照らす' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/lib.rs <<'RS' || exit 1
pub mod aggregate;
pub mod entity;
pub mod policy;
pub mod value_object;
pub mod workflow;
pub use self::entity::Module;
RS
run_case deny 'crates/domain/src/lib.rs:6: domain::entity(許可表の行 domain/src/lib.rs|)' \
  'L7 lib.rs の pub mod は通し、pub use self::entity::Module; は落とす' run_with_root "$tree"

place_tree_b || exit 1
rm -f "$tree/crates/domain/src/policy.rs" || exit 1
place_file_under "$tree" crates/domain/src/policy/mod.rs <<'RS' || exit 1
pub mod lean;
use super::entity::Module;
RS
run_case deny 'crates/domain/src/policy/mod.rs:2: domain::entity(許可表の行 domain/src/policy|domain::value_object)' \
  'L8 mod.rs は 1 段浅く数える' run_with_root "$tree"

place_tree_b || exit 1
ln -s policy.rs "$tree/crates/domain/src/linked.rs" || exit 1
ln -s policy "$tree/crates/domain/src/linked_dir" || exit 1
mkdir -p "$tree/crates/domain/tests/fixtures" || exit 1
ln -s ../model.rs "$tree/crates/domain/tests/fixtures/linked.rs" || exit 1
run_case deny 'crates/domain/src/linked.rs: 読めない参照の形(シンボリックリンク)
crates/domain/src/linked_dir: 読めない参照の形(シンボリックリンク)' \
  'L9 ファイルとディレクトリへのシンボリックリンクを出し、tests/fixtures/ の下のものは出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'mod inner { use super::super::policy::Lean; }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)' \
  'L10 inline の mod の中の super は数えず、誤検知の側にずれる' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/tests/fixtures/main.rs <<<'use std::fs;' || exit 1
place_file_under "$tree" crates/domain/tests/fixtures/mod.rs <<<'pub mod deep;' || exit 1
place_file_under "$tree" crates/domain/tests/fixtures/deep.rs <<<'use std::fs;' || exit 1
place_file_under "$tree" crates/domain/tests/fixtures/sub/main.rs <<<'use std::fs;' || exit 1
run_case deny 'crates/domain/tests/fixtures/main.rs: 読めない参照の形(tests/fixtures の main.rs か mod.rs)
crates/domain/tests/fixtures/mod.rs: 読めない参照の形(tests/fixtures の main.rs か mod.rs)' \
  'L11 tests/fixtures の直下の main.rs と mod.rs は読めない形で、その他の fixtures は見ない' run_with_root "$tree"

place_tree_b || exit 1
mkdir -p "$tree/crates/domain/tests/fixtures" || exit 1
ln -s ../model.rs "$tree/crates/domain/tests/fixtures/main.rs" || exit 1
ln -s ../model.rs "$tree/crates/domain/tests/fixtures/linked.rs" || exit 1
run_case deny 'crates/domain/tests/fixtures/main.rs: 読めない参照の形(シンボリックリンク)' \
  'L12 tests/fixtures の直下の main.rs のシンボリックリンクは出し、その他の fixtures のリンクは出さない' run_with_root "$tree"

place_tree_b || exit 1
place_member "$tree/crates/extra" extra || exit 1
place_file_under "$tree" crates/extra/tests/x.rs <<<'use std::fs;' || exit 1
run_case deny 'extra/tests: 許可表に行が無い場所' \
  'L13 表に無いメンバーの tests/ は、src の行が 1 つも無いので許可表に行が無い場所' run_with_root "$tree"

place_tree_b || exit 1
for target_source in src/bin/x.rs src/bin/y/main.rs examples/e/main.rs benches/b.rs benches/c/main.rs tests/t/main.rs; do
  place_file_under "$tree" "crates/domain/$target_source" <<<'fn main() {}' || exit 1
done
run_case deny 'domain/benches: 許可表に行が無い場所
domain/examples: 許可表に行が無い場所
domain/src/bin: 許可表に行が無い場所' \
  'L14 cargo が既定の場所で見つける bin・example・bench・test は、検査できないとせずに場所で照らす' run_with_root "$tree"

# 読めない形

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std as standard;
use crate as this;
use super::super as up;
use domain;
use std;
use self::super::super as up_again;
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(根の別名)
crates/domain/src/entity/r1.rs:2: 読めない参照の形(根の別名)
crates/domain/src/entity/r1.rs:3: 読めない参照の形(根の別名)
crates/domain/src/entity/r1.rs:4: 読めない参照の形(根の別名)
crates/domain/src/entity/r1.rs:5: 読めない参照の形(根の別名)
crates/domain/src/entity/r1.rs:6: 読めない参照の形(根の別名)' \
  'U1 根そのものを use する 6 つの形(as の有無を問わない)は読めない形' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::*;
use crate::*;
use super::super::*;
use application::*;
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(根の glob)
crates/domain/src/entity/r1.rs:2: 読めない参照の形(根の glob)
crates/domain/src/entity/r1.rs:3: 読めない参照の形(根の glob)
crates/domain/src/entity/r1.rs:4: 読めない参照の形(根の glob)' \
  'U2 根の glob の 4 つの形は読めない形' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use super::super::super::Module;' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(根より上の super)' \
  'U3 根より上へ上がる super は読めない形' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'extern crate std as standard;' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(extern crate)' \
  'U4 extern crate は読めない形' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
#[path = "x.rs"] mod a;
#[cfg_attr(unix, path = "y.rs")] mod b;
fn f() { let path = 1; }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(#[path])
crates/domain/src/entity/r1.rs:2: 読めない参照の形(#[path])' \
  'U5 #[path] と cfg_attr の中の path は読めない形で、let path = 1; は出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'include!("x.rs");' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(include!)' \
  'U6 include! は読めない形' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'std::include!("x.rs");' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(include!)' \
  'U18 std:: を付けた include!(std::include!("x.rs"))も読めない形で、std のモジュールへの参照とは読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'std::prelude::v1::include!("x.rs");' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(include!)' \
  'U19 途中の段を通って書いた include!(std::prelude::v1::include!("x.rs"))も読めない形' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'macro_rules! reexport { ($p:path) => { use $p; } }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(use の木)' \
  'U7 macro_rules! の中の use $p; は use の木' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<'RS' || exit 1
pub use std;
pub use std::fs as f;
pub(crate) use std::process::Command;
pub use std::os::unix;
use std::fs::read;
RS
run_case deny 'crates/infrastructure/src/driver/r1.rs:1: 読めない参照の形(根の別名)
crates/infrastructure/src/driver/r1.rs:2: 読めない参照の形(I/O か serde の再エクスポート)
crates/infrastructure/src/driver/r1.rs:3: 読めない参照の形(I/O か serde の再エクスポート)
crates/infrastructure/src/driver/r1.rs:4: 読めない参照の形(I/O か serde の再エクスポート)' \
  'U8 driver が pub の付いた use で I/O を再エクスポートする形は読めない形で、use std::fs::read; は出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<'RS' || exit 1
pub use std::io::stdin;
pub use std::future_module::Thing;
pub use std::io::Cursor;
RS
run_case deny 'crates/infrastructure/src/driver/r1.rs:1: 読めない参照の形(I/O か serde の再エクスポート)
crates/infrastructure/src/driver/r1.rs:2: std::future_module(許可表の行 infrastructure/src/driver|std::fs std::process std::os std::env std::net std::io)
crates/infrastructure/src/driver/r1.rs:2: 読めない参照の形(I/O か serde の再エクスポート)' \
  'U12 driver が pub use で std::io の I/O を伴う項目(std::io::stdin)と std に後から足されるモジュール(std::future_module)を再エクスポートする形は読めない形で、I/O を伴わない項目(pub use std::io::Cursor;)は出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/application/src/dto/r1.rs <<<'pub use serde::Serialize;' || exit 1
place_file_under "$tree" crates/domain/src/aggregate/r1.rs <<<'pub use crate::entity::Module;' || exit 1
run_case deny 'crates/application/src/dto/r1.rs:1: 読めない参照の形(I/O か serde の再エクスポート)' \
  'U9 dto の pub use serde::Serialize; は読めない形で、フォルダの再エクスポートは出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/tightrope/src/sink/r1.rs <<'RS' || exit 1
use std as standard;
pub use std::fs;
RS
run_case deny 'crates/tightrope/src/sink/r1.rs:1: 読めない参照の形(根の別名)
crates/tightrope/src/sink/r1.rs:2: 読めない参照の形(I/O か serde の再エクスポート)' \
  'U10 相手の列が * の場所でも読めない形は出す' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use std::{self as s};
use crate::{self as c};
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(根の別名)
crates/domain/src/entity/r1.rs:2: 読めない参照の形(根の別名)' \
  'U11 グループの中の self で根に別名を付ける use std::{self as s}; と use crate::{self as c}; は根の別名' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'mod a { #![cfg_attr(unix, path = "y.rs")] }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(#[path])' \
  'U13 内側の属性(#![cfg_attr(unix, path = "y.rs")])の中の path も読めない形' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn g() {}
#!x
fn f() { let path = 1; }
RS
run_case pass '' 'U14 ! の後ろが [ でない #(#!x)は属性を開かず、後ろの let path = 1; を属性の中の path と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'fn f() { let mut path = 0; let _ = [path = 1]; }' || exit 1
run_case pass '' 'U15 # の無い [ (let _ = [path = 1];)は属性を開かず、中の path = を属性の中の path と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
#!/x use a
use std::fs::File;
RS
printf '\357\273\277#!/x use a\nuse std::env::Args;\n' | place_file_under "$tree" crates/domain/src/entity/r2.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(shebang)
crates/domain/src/entity/r1.rs:2: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r2.rs:1: 読めない参照の形(shebang)
crates/domain/src/entity/r2.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'U16 1 行目の shebang(先頭に BOM のあるものを含む)は読めない形で、その行の use を開かず、次の行の参照も出す' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
#![cfg_attr(unix, allow(dead_code))] use std::fs::File;
RS
printf '#! \t[allow(dead_code)] use std::env::Args;\n' | place_file_under "$tree" crates/domain/src/entity/r2.rs || exit 1
place_file_under "$tree" crates/domain/tests/fixtures/a.rs <<<'#!/x' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r2.rs:1: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'U17 1 行目の内側の属性(#! と [ の間に空白とタブを挟んだものを含む)は shebang と読まず同じ行の参照を出し、tests/fixtures の下の shebang は見ない' run_with_root "$tree"

place_tree_b || exit 1
printf '#!\v\f\r[allow(dead_code)] use std::env::Args;\n' | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'U20 1 行目の #! と [ の間に垂直タブ・改ページ・復帰を挟んだ内側の属性は shebang と読まず、同じ行の参照を出す' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<'RS' || exit 1
fn f() -> &'static str { ") use std::process::Command;" }
pub(in (crate)) use std::fs;
fn g() -> &'static str { "pub(in (self) use std::env::Args;" }
RS
cp "$tree/crates/infrastructure/src/driver/r1.rs" "$tree/crates/infrastructure/src/driver/r2.rs" || exit 1
run_case deny 'crates/infrastructure/src/driver/r1.rs:2: 読めない参照の形(I/O か serde の再エクスポート)
crates/infrastructure/src/driver/r2.rs:2: 読めない参照の形(I/O か serde の再エクスポート)' \
  'U21 入れ子の括弧を持つ pub(in (crate)) の付いた use は再エクスポートで、対の無い ) と、対の無い ( の内側で閉じた括弧(前のファイルのものを含む)の後ろの use は再エクスポートと読まない' run_with_root "$tree"

place_tree_b || exit 1
printf 'include\f!("x.rs");\nextern\342\200\216crate std as s;\n#\f[path = "a.rs"] mod a;\n#[path\v= "b.rs"] mod b;\nmod c { #\v!\f[cfg_attr(unix, path = "c.rs")] }\n' |
  place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(include!)
crates/domain/src/entity/r1.rs:2: 読めない参照の形(extern crate)
crates/domain/src/entity/r1.rs:3: 読めない参照の形(#[path])
crates/domain/src/entity/r1.rs:4: 読めない参照の形(#[path])
crates/domain/src/entity/r1.rs:5: 読めない参照の形(#[path])' \
  'U22 include!・extern crate・#[path] の字句の間に、rustc が空白とみなす字を挟んだ形も読めない形' run_with_root "$tree"

place_tree_b || exit 1
printf 'pub\fuse std::fs::File;\npub\v(crate)\342\200\216use std::process::Command;\n' |
  place_file_under "$tree" crates/infrastructure/src/driver/r1.rs || exit 1
run_case deny 'crates/infrastructure/src/driver/r1.rs:1: 読めない参照の形(I/O か serde の再エクスポート)
crates/infrastructure/src/driver/r1.rs:2: 読めない参照の形(I/O か serde の再エクスポート)' \
  'U23 pub と use の間と、pub と (crate) の間に、rustc が空白とみなす字を挟んだ I/O の再エクスポートも読めない形' run_with_root "$tree"

place_tree_b || exit 1
printf '\357\273\277use std as s;\n' | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
printf '\357\273\277extern crate std as s;\n' | place_file_under "$tree" crates/domain/src/entity/r2.rs || exit 1
printf '\357\273\277include!("x.rs");\n' | place_file_under "$tree" crates/domain/src/entity/r3.rs || exit 1
printf '\357\273\277pub use std::fs::File;\n' | place_file_under "$tree" crates/infrastructure/src/driver/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(根の別名)
crates/domain/src/entity/r2.rs:1: 読めない参照の形(extern crate)
crates/domain/src/entity/r3.rs:1: 読めない参照の形(include!)
crates/infrastructure/src/driver/r1.rs:1: 読めない参照の形(I/O か serde の再エクスポート)' \
  'U24 1 行目の BOM の直後の use・extern crate・include!・pub も、BOM の無いものと同じに読む' run_with_root "$tree"

place_tree_b || exit 1
printf '#!\342\200\216[allow(dead_code)]\nuse std::env::Args;\n' | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'U25 1 行目の #! と [ の間に U+200E を挟んだ内側の属性は shebang と読まず、次の行の参照だけを出す' run_with_root "$tree"

# 字句を読まないこと

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'fn f() -> &'"'"'static str { "crate::policy" }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)' \
  'S1 文字列の中のパスも参照に数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'fn f() -> &'"'"'static str { "please use the --x flag" }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(use の木)' \
  'S2 文字列の中の use は use の木' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
// use crate::policy::Lean;
/// crate::policy::Lean
//! std::fs
    // serde
fn f() { crate::aggregate::build(); } // crate::policy::Lean
RS
run_case deny 'crates/domain/src/entity/r1.rs:5: domain::aggregate(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:5: domain::policy(許可表の行 domain/src/entity|domain::value_object)' \
  'S3 行頭(字下げを除く)が // の行は数えず、行末の // の後ろは数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f<'a>(x: &'a u8) -> impl Sized + use<'a> { x }
fn g() { crate::policy::Lean; }
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: domain::policy(許可表の行 domain/src/entity|domain::value_object)' \
  'S4 impl Sized + use<'"'"'a> は use の宣言と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'fn r#use() {} fn g() { r#serde(); }' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: serde(許可表の行 domain/src/entity|domain::value_object)' \
  'S5 r#use は use と読まず、r#serde は serde と読む' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn 名前() -> &'static str { let 値 = "あいう"; crate::policy::値::std::fs::read(); 値 }
fn g(c: char) -> bool { c == 'あ' }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)' \
  'S6 非 ASCII の識別子は字句を崩さない(値::std はパスの続きの段)' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!("a"x::std::fs::read);
m!(r"a"xyz::std::env::var);
m!(r##"a"##x::std::net::lookup_host);
m!("a
b"x::std::process::exit);
m!(r#"a
b"#x::std::os::fd::AsFd);
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::net(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:5: std::process(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:7: std::os(許可表の行 domain/src/entity|domain::value_object)' \
  'S7 文字列・raw 文字列(行をまたぐものを含む)の接尾辞の後ろの ::std は、パスの続きの段と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/application/src/mapping/r1.rs <<'RS' || exit 1
m!("a"domain::std::fs::read);
m!('a'self::std::env::var);
RS
run_case deny 'crates/application/src/mapping/r1.rs:1: std::fs(許可表の行 application/src/mapping|application::dto domain::*)
crates/application/src/mapping/r1.rs:2: std::env(許可表の行 application/src/mapping|application::dto domain::*)' \
  'S8 接尾辞の綴りがパスの根(domain / self)でも、後ろの ::std をその根のパスの段と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!("a"use x as std::fs::File;);
m!('a'use x as std::env::Args;);
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S9 接尾辞の綴りが use でも、後ろの as std を use の別名と読んで飛ばさない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!("a"r#crate::policy::Lean);
m!('a'r#crate::aggregate::Module);
m!(r#"a"#r#crate::workflow::Run);
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: domain::aggregate(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: domain::workflow(許可表の行 domain/src/entity|domain::value_object)' \
  'S10 接尾辞の r と後ろの #crate を、生の識別子 r#crate と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!('a'x::std::fs::read);
m!('\''x::std::env::var);
fn f<'r#a>(x: &'r#a ::std::net::TcpStream) {}
m!("a"1x::std::process::exit);
m!("a" x::std::os::fd::AsFd);
m!("a"x, y::std::fs::read);
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::net(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: std::process(許可表の行 domain/src/entity|domain::value_object)' \
  'S11 文字の接尾辞・生のライフタイム・数字で始まる語の後ろの ::std は参照に数え、リテラルから空白で離れた語(x・y)の後ろはパスの続きの段と読む' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!("a"#x::std::fs::read);
fn f() -> &'static str { "x::std::env::var" }
fn g() -> &'static str { "use foo::{std::net, x};" }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: std::net(許可表の行 domain/src/entity|domain::value_object)' \
  'S12 文字列を読み分けないので、"a"#x の x も文字列の頭の x・use も接尾辞と区別せず、後ろの std から始まるパスを参照に数える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
const C: &str = "
#include <a>
##x::std::env::var
";
use std::fs::File;
RS
run_case deny 'crates/domain/src/entity/r1.rs:5: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'S13 行頭の # に続く語(#include・##x)を引用符に続く語と読まず、後ろの行の参照まで読み終える' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'m!("a"r#x::std::fs::read);' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'S14 引用符に続く r# の後ろの語も引用符に続く語と読み、後ろの ::std をパスの続きの段と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'m!("a"use std as x;);' || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(根の別名)' \
  'S15 引用符に続く use も use の宣言として照らし、use std as x; は根の別名' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!(""x);
m!(""x);
fn f() { r#x::std::fs::read(); }
use std::env::Args;
RS
place_file_under "$tree" crates/domain/src/entity/r2.rs <<'RS' || exit 1
fn f() { r#x::std::fs::read(); }
m!(""x);
RS
run_case deny 'crates/domain/src/entity/r1.rs:4: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S16 引用符に続く語の印を、どちらのファイルを先に読んでも次のファイルの同じ位置の字句(r#x)へ持ち越さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!('a'#x::std::fs::read);
m!('a'x::std::env::var);
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S17 '"'"' の後ろの # に続く語('"'"'a'"'"'#x の x)は引用符に続く語と読まず、'"'"' に空白なしで続く語('"'"'a'"'"'x の x)は読む' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f(s: &str) { if s == " use x as" { use std::fs::File; } }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:1: 読めない参照の形(use の木)' \
  'S18 文字列の中の use の木が as で終わっても、閉じの引用符を別名と読んで後ろの use を隠さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() {} // use a
use std::fs::File;
struct T; /// use x as
use std::env::Args;
struct U; /// use a,
use ::std::net::TcpStream;
fn g() { let _ = 1; /// use a
std::process::exit; }
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: 読めない参照の形(use の木)
crates/domain/src/entity/r1.rs:4: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: 読めない参照の形(use の木)
crates/domain/src/entity/r1.rs:6: std::net(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:6: 読めない参照の形(use の木)
crates/domain/src/entity/r1.rs:8: std::process(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:8: 読めない参照の形(use の木)' \
  'S19 行末のコメント(doc を含む)の中の use の木は、次の行の use・式のパスまで続けて読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
struct S(u8, /// foo
::std::fs::File);
struct T(u8, /// foo::
std::env::Args);
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S20 行末のコメントの最後の字句(foo・foo::)を、次の行のパスの前の段と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!(1_0e+_1::std::fs::read);
m!(2.5E-_3f64::std::env::var);
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S21 _ で始まる指数部(1_0e+_1)の後ろの ::std を、パスの続きの段と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
const S: &str = " use a
//";
use std::fs::File;
/** use a,
// */
use std::env::Args;
struct S(u8, /** see foo
// bar */
::std::process::Child);
RS
run_case deny 'crates/domain/src/entity/r1.rs:3: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:3: 読めない参照の形(use の木)
crates/domain/src/entity/r1.rs:6: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:6: 読めない参照の形(use の木)
crates/domain/src/entity/r1.rs:9: std::process(許可表の行 domain/src/entity|domain::value_object)' \
  'S22 行頭が // の行が文字列かブロックコメントを閉じるとき、その中の use の木・最後の字句を次の行へ続けて読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!(1 + _1::std::fs::read);
m!(0x1e+_1::std::fs::read);
m!(xe+_1::std::fs::read);
fn f() -> &'static str { "1e, _1::std::fs::read" }
m!(1e5::std::env::var);
RS
run_case deny 'crates/domain/src/entity/r1.rs:5: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S23 _ で始まる語が指数部でなければ(1 + _1・0x1e+_1・xe+_1・1e, _1)、後ろの ::std をパスの続きの段と読む' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() { g("https://a"); use foo::{std, x}; foo::std::fs::read(); }
use std::env::Args;
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S24 文字列の中に // を持つ行でも、行の途中の use の木とパス(foo::std)は続けて読む' run_with_root "$tree"

place_tree_b || exit 1
printf '\n\n\n\n\n\n\n\nfn f() {} // use' | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
printf '\n\n\n\n\n\n\nfn f() {} // use x as' | place_file_under "$tree" crates/domain/src/entity/r2.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:9: 読めない参照の形(use の木)
crates/domain/src/entity/r2.rs:8: 読めない参照の形(use の木)' \
  'S25 行末のコメントの use か as で終わるファイルは、その行を use の木として出す' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
use foo::{a,
// 注
std::fs::File,
/// 注
b};
fn f() { foo::
// 注
std::fs::read(); }
use std::env::Args;
RS
run_case deny 'crates/domain/src/entity/r1.rs:9: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S26 引用符も */ も持たない行頭の // の行を挟む use のグループとパスは、続けて読む' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() { std::mem::a::b::c::d::/**/e(); }
fn g() { std::mem::a::b::c::d::e::/**/f(); }
fn h() { std::fs::a::b::c::d::e::/**/f(); }
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(:: の後ろが識別子でないパス)
crates/domain/src/entity/r1.rs:3: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'S27 照らすのに要る段数(深さ 2 のファイルで 6 段)より後ろの :: の後ろは見ず、上限までの同じ形と、上限で止めたパスの根の次の段は出す' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/a/b/c/r1.rs <<'RS' || exit 1
fn f() { self::super::super::super::super::super::policy::lean::a::b::c(); }
fn g() { self::super::super::super::super::super::super::policy::lean(); }
RS
run_case deny 'crates/domain/src/entity/a/b/c/r1.rs:1: domain::policy(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/a/b/c/r1.rs:2: 読めない参照の形(根より上の super)' \
  'S28 深いフォルダのファイルで super を重ねた式のパスも、根の次の段と根より上へ上がることまで読む' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m! { use x }
use std::fs::File;
RS
run_case deny 'crates/domain/src/entity/r1.rs:1: 読めない参照の形(use の木)
crates/domain/src/entity/r1.rs:2: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'S29 マクロの引数の中の ; の無い use は、余った } で読むのをやめ、次の行の use を隠さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() {} // use std::fs::read
struct T;
use std::env::Args;
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: 読めない参照の形(use の木)
crates/domain/src/entity/r1.rs:3: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S30 use の木が途切れたら途切れた字句から読み直し、木の中で読んだ字句は読み直さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
const A: usize = 1 / foo::
std::fs::LEN;
use foo::{a,
// * 注
std::fs::File,
// /* 注
b};
use std::env::Args;
RS
run_case deny 'crates/domain/src/entity/r1.rs:8: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S31 / を 1 つだけ持つ行(割り算)と、* か /* を持つ行頭の // の行を挟むパスと use のグループは、続けて読む' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!(1e5 + _1::std::fs::read);
m!(_1e+_1::std::fs::read);
m!(1e5::std::env::var);
RS
run_case deny 'crates/domain/src/entity/r1.rs:3: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S32 指数部が済んだ数(1e5)と e で終わる識別子(_1e)の後ろの + _1 は指数部と読まない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() -> &'static str { "std::mem::as::x::" }
use std::env::Args;
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'S33 式のパスは途中の段がキーワードならその段までで終え、その後ろの :: は見ない' run_with_root "$tree"

place_tree_b || exit 1
{
  printf 'fn f() { "a\n\f// "; std::fs::write(1, 2); "b"; }\n'
  printf 'fn g() { "a\n\342\200\216// "; std::env::args(); "b"; }\n'
  printf 'fn h() { "a\n\357\273\277// "; std::process::id(); "b"; }\n'
  printf 'fn i() { /* a\n\r// */ let _ = std::net::TcpStream::connect("x"); }\n'
} | place_file_under "$tree" crates/domain/src/entity/r1.rs || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:2: std::fs(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:4: std::env(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:6: std::process(許可表の行 domain/src/entity|domain::value_object)
crates/domain/src/entity/r1.rs:8: std::net(許可表の行 domain/src/entity|domain::value_object)' \
  'S34 改ページ・U+200E・2 行目以降の BOM・復帰の後ろの // は行頭の // と読まず、複数行の文字列かブロックコメントをその行で閉じた後ろの参照も数える' run_with_root "$tree"

# 検査できない

place_tree_b || exit 1
rm -rf "$tree/crates" || exit 1
run_unavailable_case '^folder-deps: .*crates はディレクトリではありません' \
  'E1 crates が無ければ検査できない' run_with_root "$tree"

place_tree_b || exit 1
rm -f "$tree"/crates/*/Cargo.toml || exit 1
run_unavailable_case '^folder-deps: .*crates/\*/Cargo\.toml が 1 つもありません' \
  'E2 crates/*/Cargo.toml が 1 つも無ければ検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '[package]\nname = "dom"\nversion = "0.1.0"\nedition = "2024"\n' >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[package\] の name' \
  'E3 [package] の name がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '[package]\nversion = "0.1.0"\nedition = "2024"\n' >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*cargo metadata が落ちました
^error:' \
  'E4 [package] の name が無く cargo が Cargo.toml を拒めば、cargo metadata が落ちたことと cargo の error: を出して検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[lib]\nname = "dom"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  'E5 [lib] の name がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
place_member "$tree/crates/foo-bar" foo-bar || exit 1
run_unavailable_case '^folder-deps: .*crates/foo-bar の名前に - があります' \
  'E6 crates の下のディレクトリ名に - があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' 'app = { package = "application", path = "../application" }' >>"$tree/crates/infrastructure/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/infrastructure/Cargo\.toml に依存の別名\(package =\)があります' \
  'E7 インラインの依存の別名(package =)があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[dependencies.app]\npackage = "application"\npath = "../application"\n' >>"$tree/crates/presentation/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/presentation/Cargo\.toml に依存の別名\(package =\)があります' \
  'E8 [dependencies.app] の package = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[workspace.dependencies]\ns = { package = "serde", version = "1" }\n' >>"$tree/Cargo.toml" || exit 1
printf 's.workspace = true\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml に依存の別名\(package =\)があります' \
  'E9 根の [workspace.dependencies] の依存の別名をメンバーが使っていれば、そのメンバーを出して検査できない' run_with_root "$tree"

place_tree_b || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^folder-deps: .*走査に失敗' \
  'E10 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

place_tree_b || exit 1
printf '\n[ lib ]\nname = "dom"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  'E11 見出しに空白がある [ lib ] の name がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf 'lib.name = "dom"\n\n[package]\nname = "domain"\nversion = "0.1.0"\nedition = "2024"\n' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  'E12 見出しの外の lib.name = がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf 'lib = { name = "dom" }\n\n[package]\nname = "domain"\nversion = "0.1.0"\nedition = "2024"\n' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  'E13 見出しの外の lib = { … } の name がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[lib]\npath = "tests/fixtures/lib.rs"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] に path = があります' \
  'E14 [lib] の path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[[bin]]\nname = "x"\npath = "tests/fixtures/x.rs"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[bin\] に path = があります' \
  'E15 [[bin]] の path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[[test]]\nname = "x"\npath = "tests/fixtures/x.rs"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[test\] に path = があります' \
  'E16 [[test]] の path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[[example]]\nname = "x"\npath = "tests/fixtures/x.rs"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[example\] に path = があります' \
  'E17 [[example]] の path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[[bench]]\nname = "x"\npath = "tests/fixtures/x.rs"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[bench\] に path = があります' \
  'E18 [[bench]] の path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '[package]\nname = "domain"\nbuild = "tests/fixtures/build.rs"\nversion = "0.1.0"\nedition = "2024"\n' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[package\] に build = があります' \
  'E19 [package] の build = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
run_without_neighbor_case test-file-path.sh \
  'E20 隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

place_tree_b || exit 1
printf '\n["lib"]\nname = "dom"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  'E21 二重引用符の見出し ["lib"] の name がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf "\n['lib']\nname = 'dom'\n" >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  "E22 一重引用符の見出し ['lib'] の name がディレクトリ名と違えば検査できない" run_with_root "$tree"

place_tree_b || exit 1
printf '\n[lib]\n"name" = "dom"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  'E23 [lib] の二重引用符のキー "name" がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf "\n[lib]\n'name' = \"dom\"\n" >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  "E24 [lib] の一重引用符のキー 'name' がディレクトリ名と違えば検査できない" run_with_root "$tree"

place_tree_b || exit 1
printf '\n["lib"]\n"path" = "tests/fixtures/lib.rs"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] に path = があります' \
  'E25 ["lib"] の "path" = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[["bin"]]\nname = "x"\npath = "tests/fixtures/x.rs"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[bin\] に path = があります' \
  'E26 [["bin"]] の path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf "['package']\nname = 'domain'\n\"build\" = 'tests/fixtures/build.rs'\nversion = '0.1.0'\nedition = '2024'\n" \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[package\] に build = があります' \
  "E27 ['package'] の \"build\" = があれば検査できない" run_with_root "$tree"

place_tree_b || exit 1
printf "\n[lib]\nname = '''dom'''\n" >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name\(dom\)がディレクトリ名\(domain\)と違います' \
  "E28 [lib] の name が 3 重引用符の '''dom''' なら、ディレクトリ名と違うとして検査できない" run_with_root "$tree"

place_tree_b || exit 1
printf '\n[lib]\nname = """dom"""\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name\(dom\)がディレクトリ名\(domain\)と違います' \
  'E29 [lib] の name が 3 重引用符の """dom""" なら、ディレクトリ名と違うとして検査できない' run_with_root "$tree"

place_tree_b || exit 1
failing_symlink_find_prefix="$(failing_program_path_prefix "$work" find '-type l')" || exit 1
run_unavailable_case '^folder-deps: .*crates のシンボリックリンクの走査に失敗しました' \
  'E33 シンボリックリンクを探す find が落ちれば、その走査に失敗したことを出して検査できない' \
  env PATH="$failing_symlink_find_prefix$PATH" bash "$script" "$tree"

place_tree_b || exit 1
edited_script="$(script_copy_of "$work/edited-script" io_module_exceptions \
  "$(heredoc_with_second_line_of io_module_exceptions std::net::Ipv4Addr::LOCALHOST)")" || exit 1
run_unavailable_case '^folder-deps: io_module_exceptions の行\(std::net::Ipv4Addr::LOCALHOST\)が std::<モジュール>::<項目> の 3 段ではありません' \
  'E34 io_module_exceptions に 3 段でない行があれば、その行を出して検査できない' \
  bash "$edited_script" "$tree"

edited_script="$(script_copy_of "$work/edited-script" io_module_exceptions \
  "$(heredoc_with_second_line_of io_module_exceptions std::net)")" || exit 1
run_unavailable_case '^folder-deps: io_module_exceptions の行\(std::net\)が std::<モジュール>::<項目> の 3 段ではありません' \
  'E38 io_module_exceptions に 2 段の行(std::net)があれば、その行を出して検査できない' \
  bash "$edited_script" "$tree"

edited_script="$(script_copy_of "$work/edited-script" io_module_exceptions \
  "$(heredoc_with_second_line_of io_module_exceptions std::fmt::Debug)")" || exit 1
run_unavailable_case '^folder-deps: io_module_exceptions の行\(std::fmt::Debug\)のモジュールが non_io_modules にあります' \
  'E40 io_module_exceptions に non_io_modules のモジュールの行(std::fmt::Debug)があれば、その行を出して検査できない' \
  bash "$edited_script" "$tree"

edited_script="$(script_copy_of "$work/edited-script" non_io_modules \
  "$(heredoc_with_second_line_of non_io_modules std::fmt)")" || exit 1
run_unavailable_case '^folder-deps: non_io_modules の行\(std::fmt\)が std の下の段の名前ではありません' \
  'E41 non_io_modules に段の名前でない行があれば、その行を出して検査できない' \
  bash "$edited_script" "$tree"

edited_script="$(script_copy_of "$work/edited-script" non_io_modules \
  "$(heredoc_with_second_line_of non_io_modules os)")" || exit 1
run_unavailable_case '^folder-deps: allowed_dependencies の相手\(std::os\)のモジュールが non_io_modules にあります' \
  'E42 許可表の相手の std::<モジュール> が non_io_modules にあれば(driver の行の 3 つ目の相手 std::os)、その相手を出して検査できない' \
  bash "$edited_script" "$tree"

edited_script="$(script_copy_of "$work/edited-script" allowed_dependencies \
  "$(heredoc_of "$script" allowed_dependencies | sed 's#^infrastructure/src/translation|application::dto$#& std::fmt#')")" || exit 1
run_unavailable_case '^folder-deps: allowed_dependencies の相手\(std::fmt\)のモジュールが non_io_modules にあります' \
  'E43 std:: で始まらない相手の後ろの相手(translation の行の application::dto の後ろの std::fmt)も照らし、検査できない' \
  bash "$edited_script" "$tree"

tab=$'\t'
edited_script="$(script_copy_of "$work/edited-script" allowed_dependencies \
  "$(heredoc_of "$script" allowed_dependencies |
    sed "s#^infrastructure/src/translation|application::dto\$#infrastructure/src/translation|std::fmt${tab}application::dto#")")" || exit 1
run_unavailable_case '^folder-deps: allowed_dependencies の相手\(std::fmt\)のモジュールが non_io_modules にあります' \
  'E44 タブで区切った相手(translation の行の std::fmt<タブ>application::dto)も、許可表と同じく 2 つの相手に分けて照らし、検査できない' \
  bash "$edited_script" "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use std::fs;' || exit 1
edited_script="$(script_copy_of "$work/edited-script" io_module_exceptions \
  "$(heredoc_with_second_line_of io_module_exceptions std::i::Thing)")" || exit 1
run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
  'E45 io_module_exceptions の 2 行目のモジュールが non_io_modules の行と前方か後方だけ一致する名前(std::i::Thing の i。i8・ascii)なら、検査できないとせずに照らす' \
  bash "$edited_script" "$tree"

place_tree_b || exit 1
run_without_neighbor_case rust-lexical.sh \
  'E46 隣の rust-lexical.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

place_tree_b || exit 1
run_without_neighbor_case root-directory.sh \
  'E47 隣の root-directory.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

compat_label='E48 対照の違反を置いた木を、一時ファイルを書けなくして BASH_COMPAT=50 で走らせると、許可表に行が無い場所を出さず、許可表 allowed_dependencies を読めないことを出して検査できない'
if run_with_unwritable_temp_files env BASH_COMPAT=50 bash -c ': <<<x' >/dev/null 2>&1; then
  report_skipped_cases '一時ファイルを書けなくして BASH_COMPAT=50 を付けた bash で、小さな here-string が落ちる、が成り立たない' \
    "$compat_label"
else
  place_tree_b || exit 1
  place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use std::fs;' || exit 1
  run_unavailable_case '^folder-deps: 許可表 allowed_dependencies を読めません$' \
    "$compat_label" run_with_unwritable_temp_files env BASH_COMPAT=50 bash "$script" "$tree"
fi

place_tree_b || exit 1
run_past_capacity_table_case allowed_dependencies '許可表 allowed_dependencies を読めません' \
  'E49 allowed_dependencies の中身をパイプの容量を超えるまで繰り返した写しを、一時ファイルを書けなくして走らせると、許可表に行が無い場所を出さず、allowed_dependencies を読めないことを出して検査できない' \
  "$work/past-capacity-script" "$tree" || exit 1

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use std::fmt;' || exit 1
run_past_capacity_table_case non_io_modules 'I/O と数えないモジュールの表 non_io_modules を読めません' \
  'E50 non_io_modules の中身をパイプの容量を超えるまで繰り返した写しを、一時ファイルを書けなくして走らせると、std::fmt を I/O と数えず、non_io_modules を読めないことを出して検査できない' \
  "$work/past-capacity-script" "$tree" || exit 1

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use std::io::Error;' || exit 1
run_past_capacity_table_case io_module_exceptions 'I/O と数えない項目の表 io_module_exceptions を読めません' \
  'E51 io_module_exceptions の中身をパイプの容量を超えるまで繰り返した写しを、一時ファイルを書けなくして走らせると、std::io::Error を I/O と数えず、io_module_exceptions を読めないことを出して検査できない' \
  "$work/past-capacity-script" "$tree" || exit 1

nocasematch_label='E52 BASHOPTS で nocasematch を受け継いで呼んでも、io_module_exceptions の 2 行目のモジュール FMT を non_io_modules の fmt と読まずに照らす'
if nocasematch_inherited_from_bashopts; then
  place_tree_b || exit 1
  place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'use std::fs;' || exit 1
  edited_script="$(script_copy_of "$work/edited-script" io_module_exceptions \
    "$(heredoc_with_second_line_of io_module_exceptions std::FMT::Thing)")" || exit 1
  run_case deny 'crates/domain/src/entity/r1.rs:1: std::fs(許可表の行 domain/src/entity|domain::value_object)' \
    "$nocasematch_label" env BASHOPTS=nocasematch bash "$edited_script" "$tree"
else
  report_skipped_nocasematch_cases "$nocasematch_label"
fi

place_tree_b || exit 1
printf '\357\273\277[[bin]]\nname = "x"\npath = "tests/fixtures/x.rs"\n\n[package]\nname = "domain"\n' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[bin\] に path = があります' \
  'E53 1 行目の BOM の後ろの [[bin]] の path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\357\273\277[lib]\nname = "dom"\n\n[package]\nname = "domain"\n' >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  'E54 1 行目の BOM の後ろの [lib] の name がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\357\273\277lib.path = "tests/fixtures/lib.rs"\n\n[package]\nname = "domain"\n' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] に path = があります' \
  'E55 1 行目の BOM の後ろの、見出しの外の lib.path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\357\273\277dependencies.app = { package = "application", path = "../application" }\n\n[package]\nname = "domain"\n' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml に依存の別名\(package =\)があります' \
  'E56 1 行目の BOM の後ろの依存の別名(package =)があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf 'x = """\n\357\273\277[y]\n"""\nlib.path = "tests/fixtures/lib.rs"\n\n[package]\nname = "domain"\n' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] に path = があります' \
  'E57 複数行の文字列の中の、行頭が BOM の [y] の後ろの、見出しの外の lib.path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\357\273\277workspace.dependencies.app = { package = "application", path = "crates/application" }\nworkspace.members = ["crates/*"]\nworkspace.resolver = "3"\n' \
  >"$tree/Cargo.toml" || exit 1
printf 'app.workspace = true\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml に依存の別名\(package =\)があります' \
  'E58 根の Cargo.toml の 1 行目の BOM の後ろの依存の別名をメンバーが使っていれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf 'bin = [{ name = "x", path = "../elsewhere/main.rs" }]\n\n[package]\nname = "domain"\nversion = "0.1.0"\nedition = "2024"\n' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[bin\] に path = があります' \
  'E59 見出しの外の bin = [{ path = … }] があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' '' '["l\u0069b"]' '"p\u0061th" = "tests/fixtures/lib.rs"' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] に path = があります' \
  'E60 見出しとキーを \u で書いた [lib] の path = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' '' '[lib]' '"n\u0061me" = "dom"' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  'E61 キーを \u で書いた [lib] の name がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' '[package]' 'name = "domain"' 'version = "0.1.0"' 'edition = "2024"' '"b\u0075ild" = "tests/fixtures/build.rs"' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[package\] に build = があります' \
  'E62 キーを \u で書いた [package] の build = があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' 'app = { "p\u0061ckage" = "application", path = "../application" }' >>"$tree/crates/infrastructure/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/infrastructure/Cargo\.toml に依存の別名\(package =\)があります' \
  'E63 キーを \u で書いた依存の別名(package =)があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '\n[lib]\nx = """\n[y]\n"""\npath = "tests/fixtures/lib.rs"\n' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] に path = があります' \
  'E64 [lib] の path = の前に、[ で始まる行を持つ複数行の文字列があっても検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '[package]\nname = "domain"\nversion = "0.1.0"\nedition = "2024"\nmetadata.x = [\n[1],\n]\nbuild = "tests/fixtures/build.rs"\n' \
  >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[package\] に build = があります' \
  'E65 [package] の build = の前に、[ で始まる行を持つ複数行の配列があっても検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '[workspace]\nmembers = ["crates/*"]\nexclude = ["crates/domain"]\nresolver = "3"\n' >"$tree/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml が workspace のメンバーではありません' \
  'E66 crates の下の crate が workspace のメンバーから外れていれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
place_member "$tree/tools/x" x || exit 1
printf '[workspace]\nmembers = ["crates/*", "tools/x"]\nresolver = "3"\n' >"$tree/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*tools/x/Cargo\.toml は .*/crates/ の直下の crate ではありません' \
  'E67 workspace のメンバーが crates の直下に無ければ検査できない' run_with_root "$tree"

place_tree_b || exit 1
run_without_neighbor_case cargo-metadata.sh \
  'E68 隣の cargo-metadata.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

place_tree_b || exit 1
printf '%s\n' '' "[target.'cfg(unix)'.build-dependencies]" 'app = { package = "application", path = "../application" }' \
  >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml に依存の別名\(package =\)があります\(app\)$' \
  'E69 target 付きの build-dependencies の依存の別名があれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' '' '[lib]' 'proc-macro = true' 'path = "tests/fixtures/lib.rs"' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] に path = があります' \
  'E70 proc-macro = true の [lib] の path = が決まった場所の外にあれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' '' '[lib]' 'proc-macro = true' 'name = "dom"' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] の name' \
  'E71 proc-macro = true の [lib] の name がディレクトリ名と違えば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' '' '[lib]' 'path = "src/lib.rs.txt"' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*crates/domain/Cargo\.toml の \[lib\] に path = があります' \
  'E72 [lib] の path = が .rs で終わらないファイル(src/lib.rs.txt)を指していれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
unreadable_member_label='E73 メンバーの行がパイプの容量を超える木を一時ファイルを書けなくして走らせると、メンバーではないとせず、cargo metadata から作ったメンバーの行を 1 つも読めないことを出して検査できない'
tree_metadata="$(cargo metadata --no-deps --format-version 1 --locked --offline --manifest-path "$tree/Cargo.toml" 2>/dev/null)" || exit 1
repeated_member_lines="$(rows_repeated_past_pipe_capacity_of \
  "$(printf 'member\t%s\n' domain application infrastructure presentation tightrope)")" || exit 1
printf '%s\n' "$repeated_member_lines" >"$work/repeated-member-lines" || exit 1
place_program "$work/repeating-jq-bin/jq" <<<"exec cat $(printf '%q' "$work/repeated-member-lines")" || exit 1
unreadable_member_premise=no
here_string_readable_without_temp_files "$tree_metadata" &&
  ! here_string_readable_without_temp_files "$repeated_member_lines" &&
  unreadable_member_premise=yes
if [ "$unreadable_member_premise" = no ]; then
  report_skipped_cases '一時ファイルを書けない bash で、その木の cargo metadata の出力の here-string が通り、偽の jq の出力の here-string が落ちる、が成り立たない' \
    "$unreadable_member_label"
else
  run_unavailable_case "^$(literal_ere_of "folder-deps: $tree/Cargo.toml の cargo metadata から作ったメンバーの行を 1 つも読めません")\$" \
    "$unreadable_member_label" run_with_unwritable_temp_files env PATH="$work/repeating-jq-bin:$PATH" bash "$script" "$tree"
fi

place_tree_b || exit 1
printf '%s\n' '' '[lib]' 'path = "src/policy.rs"' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*/crates/domain/Cargo\.toml の \[lib\] に path = があります\(.*/crates/domain/src/policy\.rs は crate の本体の決まった場所ではありません\)$' \
  'E74 [lib] の path = が src の中の決まった場所でないファイル(src/policy.rs)を指していれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' '' '[[bin]]' 'name = "x"' 'path = "src/policy.rs"' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*/crates/domain/Cargo\.toml の \[bin\] に path = があります\(.*/crates/domain/src/policy\.rs は crate の本体の決まった場所ではありません\)$' \
  'E75 [[bin]] の path = が src の中の決まった場所でないファイル(src/policy.rs)を指していれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
place_member "$tree/crates/app" app || exit 1
printf '[workspace]\nmembers = ["crates/*"]\nexclude = ["crates/app"]\nresolver = "3"\n' >"$tree/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*/crates/app/Cargo\.toml が workspace のメンバーではありません$' \
  'E76 workspace のメンバーから外れた crate の名前(app)がメンバーの名前(application)の頭と同じでも検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '%s\n' '' '[lib]' 'path = "src/lib_rs"' >>"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*/crates/domain/Cargo\.toml の \[lib\] に path = があります\(.*/crates/domain/src/lib_rs は crate の本体の決まった場所ではありません\)$' \
  'E77 [lib] の path = が .rs の . を別の字にしたファイル(src/lib_rs)を指していれば検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '[package]\nname = "dom"\nversion = "0.1.0"\nedition = "2024"\n' >"$tree/crates/domain/Cargo.toml" || exit 1
run_unavailable_case '^folder-deps: .*/crates/domain/Cargo\.toml の \[package\] の name\(dom\)がディレクトリ名\(domain\)と違います$' \
  'E78 [package] の name がディレクトリ名と違えば、両方の名前を出して検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '[workspace]\nmembers = ["crates/domain", "crates/application", "crates/infrastructure", "crates/presentation", "crates/tightrope"]\nresolver = "3"\n' \
  >"$tree/Cargo.toml" || exit 1
place_file_under "$tree" 'crates/domain application/Cargo.toml' <<<'[package]' || exit 1
run_unavailable_case '^folder-deps: .*/crates/domain application/Cargo\.toml が workspace のメンバーではありません$' \
  'E79 名前に空白を含むディレクトリ(domain application)がメンバーでなければ、2 つのメンバー名に割って読まずに検査できない' run_with_root "$tree"

place_tree_b || exit 1
printf '[workspace]\nmembers = ["crates/domain", "crates/application", "crates/infrastructure", "crates/presentation", "crates/tightrope"]\nresolver = "3"\n' \
  >"$tree/Cargo.toml" || exit 1
place_file_under "$tree" 'crates/*/Cargo.toml' <<<'[package]' || exit 1
run_unavailable_case '^folder-deps: .*/crates/\*/Cargo\.toml が workspace のメンバーではありません$' \
  'E80 名前が * のディレクトリがメンバーでなければ、カレントディレクトリのファイル名に展開せずに検査できない' run_with_root "$tree"

# 見ない形

place_tree_b || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<<'macro_rules! read_all { () => { std::fs::read("x") } }' || exit 1
place_file_under "$tree" crates/infrastructure/src/translation/r1.rs <<<'fn f() { let _ = read_all!(); }' || exit 1
run_case miss '' 'M1 #[macro_use] で他のフォルダのマクロが展開する I/O は見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'fn f(p: &std::path::Path) -> bool { p.exists() }' || exit 1
run_case miss '' 'M2 名前に出ない I/O(Path::exists などのメソッド)は見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<<'pub type Handle = std::fs::File;' || exit 1
place_file_under "$tree" crates/infrastructure/src/adapter/r1.rs <<<'use crate::driver::Handle;' || exit 1
run_case miss '' 'M3 driver の pub type を経由した I/O の型は見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
/// ```
/// use std::fs;
/// ```
pub fn f() {}
RS
run_case miss '' 'M4 doc の中の例(行頭が // の行の中身)は見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'#[cfg_attr(feature = "]", path = "x.rs")] mod a;' || exit 1
run_case miss '' 'M5 属性の中の文字列が ] を含むとき、その後ろの path = は見ない' run_with_root "$tree"

place_tree_b || exit 1
: >"$tree/crates/domain/src/service.rs" || exit 1
run_case miss '' 'M6 許可表に行が無いフォルダの空のファイルは、行が無いことを出さない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<'RS' || exit 1
use std::fs as x;
pub use self::x as reexported;
RS
run_case miss '' 'M7 I/O に付けた別名を pub use で再エクスポートする形は見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() -> &'static str { "a
///"; std::fs::write("x", "y"); "b" }
RS
run_case miss '' 'M9 複数行の文字列の中で行頭が // になった行の後ろのコードは見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
/*
/// */ use std::fs;
RS
run_case miss '' 'M10 ブロックコメントの中で行頭が // になった行の後ろのコードは見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/infrastructure/src/driver/r1.rs <<<'pub/**/use std::fs::File;' || exit 1
run_case miss '' 'M11 pub と use の間にコメントを挟んだ再エクスポートは見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
fn f() -> bool { std::net::Ipv4Addr::connect_somewhere() }
fn g() -> bool { std::env::var("HOME").is_ok() }
RS
run_case deny 'crates/domain/src/entity/r1.rs:2: std::env(許可表の行 domain/src/entity|domain::value_object)' \
  'M12 I/O を伴わない項目の下の名前は、I/O を伴う名前でも見ない(同じファイルの std::env::var だけを出す)' \
  run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
m!(use x as std::fs::File;);
RS
run_case miss '' 'M13 マクロの引数の中で、use の木の形をしていないのに ; まで読める use の後ろの参照は見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<'RS' || exit 1
#[cfg_attr(unix, /* ] */ path = "y.rs")] mod x;
RS
run_case miss '' 'M14 属性の中のコメントが ] を含むとき、その後ろの path = は見ない' run_with_root "$tree"

place_tree_b || exit 1
place_file_under "$tree" crates/domain/src/entity/r1.rs <<<'fn f() { let _ = std/**/::fs::read("x"); }' || exit 1
run_case miss '' 'M15 パスの根と :: の間にコメントを挟んだパスは見ない' run_with_root "$tree"

# 一覧の照合

# folder-deps.sh の `io_module_exceptions` の項目と clippy の設定ファイルの禁止の一覧(`disallowed_items_of`)の項目が、
# 段の単位の前方一致で重なるか(片方がもう片方と同じか、その下か)を出す。どちらかが空なら `読めない`、重なる組が
# あれば `重なる`、無ければ `重ならない`。
#
# $1 `folder-deps.sh` のパス
# $2 clippy の設定ファイルのパス
io_module_exceptions_overlap_of() {
  local exceptions items unreadable=no
  exceptions="$(heredoc_of "$1" io_module_exceptions)"
  items="$(disallowed_items_of "$2")"
  { [ -z "$exceptions" ] || [ -z "$items" ]; } && unreadable=yes
  if [ "$unreadable" = yes ]; then
    echo 読めない
    return 0
  fi
  if printf '%s\n' "$items" | EXCEPTIONS="$exceptions" awk '
    function overlaps(a, b) { return a == b || index(a, b "::") == 1 || index(b, a "::") == 1 }
    BEGIN {
      count = split(ENVIRON["EXCEPTIONS"], lines, "\n")
      for (i = 1; i <= count; i++) if (lines[i] != "") exception[lines[i]]
    }
    { for (item in exception) if (overlaps($0, item)) found = 1 }
    END { exit !found }
  '; then
    echo 重なる
    return 0
  fi
  echo 重ならない
}

domain_clippy_config="$here/../../../crates/domain/clippy.toml"
mkdir -p "$work/copies" || exit 1

report 重ならない "$(io_module_exceptions_overlap_of "$script" "$domain_clippy_config" 2>/dev/null)" \
  'C1 io_module_exceptions の項目は、crates/domain/clippy.toml の禁止の一覧の項目と重ならない'

place_script_with_heredoc_body "$script" io_module_exceptions \
  "$(heredoc_of "$script" io_module_exceptions)"$'\nstd::net::TcpStream' "$work/copies/C2.sh" || exit 1
report 重なる "$(io_module_exceptions_overlap_of "$work/copies/C2.sh" "$domain_clippy_config" 2>/dev/null)" \
  'C2 folder-deps.sh の写しで io_module_exceptions に禁止の一覧の項目(std::net::TcpStream)を足すと重なる'

place_script_with_heredoc_body "$script" io_module_exceptions \
  "$(heredoc_of "$script" io_module_exceptions)"$'\nstd::os::unix' "$work/copies/C3.sh" || exit 1
report 重なる "$(io_module_exceptions_overlap_of "$work/copies/C3.sh" "$domain_clippy_config" 2>/dev/null)" \
  'C3 folder-deps.sh の写しで io_module_exceptions に禁止の一覧の項目を下に持つ項目(std::os::unix)を足すと重なる'

printf '%s\n' 'disallowed-types = [ { path = "std::net::TcpStream", reason = "I/O" } ]' >"$work/copies/C4.toml" || exit 1
report 重なる "$(io_module_exceptions_overlap_of "$work/copies/C2.sh" "$work/copies/C4.toml" 2>/dev/null)" \
  'C4 禁止の一覧に表の形({ path = …, reason = … })で書いた項目も照らし、写しで足した std::net::TcpStream と重なる'

exit "$cases_failed"
