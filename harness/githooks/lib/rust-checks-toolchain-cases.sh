#!/usr/bin/env bash
#
# cargo の検査(`rust-checks.sh`)が、rustup が選ぶ toolchain で道具ごと差し替わる形の判定表。どれも `rust-checks.sh` が
# 見ない形で、期待は通る(toolchain ファイルのうち先に落とすものは `toolchain-files.sh` の冒頭)。
#
# 何もせずに exit 0 で終わり、カレントディレクトリに `noop-ran` を置く cargo と cargo-clippy だけを `bin/` に持つ
# toolchain のディレクトリを置く。ケースごとに依存を持たない使い捨てのクレートを組み、M8〜M11 はそのクレートの
# `rust-toolchain.toml` の `[toolchain]` の `path` でその toolchain を指し、呼び出し側から受け継いだ `RUSTUP_TOOLCHAIN` を
# 外して検査を走らせる。M12 は toolchain ファイルを置かず、`RUSTUP_TOOLCHAIN` にその toolchain のディレクトリを渡す。
# 1 ケースの結果は、検査の終了コードが 0 か(`pass / fail`)と、`noop-ran` があるか(`noop / -`)を `:` でつないで照らす。
#
# rustup の cargo で走らせる前提で、rustup が無い環境では落ちる(pre-push は cargo か rustup が無ければ飛ばす)。
# rustup は入っているが、PATH の先に来る cargo が rustup の proxy でない手元(toolchain の bin を PATH の先頭に置いたもの
# など)では pre-push は飛ばさず、toolchain ファイルも `RUSTUP_TOOLCHAIN` も読まれないので 5 行とも落ちる(黙って通る向きではない)。
#
# 使い方: bash harness/githooks/lib/rust-checks-toolchain-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
script="$here/rust-checks.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 何もせずに exit 0 で終わり、カレントディレクトリに `noop-ran` を置く cargo と cargo-clippy だけを `bin/` に置いた、toolchain のディレクトリ。
noop_toolchain_dir="$work/noop-toolchain"
place_program "$noop_toolchain_dir/bin/cargo" <<<': >noop-ran' || exit 1
place_program "$noop_toolchain_dir/bin/cargo-clippy" <<<': >noop-ran' || exit 1

# 依存を持たないクレートを置き、そのディレクトリを出す。
#
# $1 ケースの名前(置き場のディレクトリ名)
empty_crate_of() {
  place_locked_crate "$work/$1/app" app || exit 1
  echo "$work/$1/app"
}

# クレートのディレクトリに、`[toolchain]` の `path` で `noop_toolchain_dir` を指す rust-toolchain.toml を置く。
#
# $1 クレートのディレクトリ
place_noop_toolchain_file() {
  printf '[toolchain]\npath = "%s"\n' "$noop_toolchain_dir" >"$1/rust-toolchain.toml"
}

# 呼び出し側から受け継いだ `RUSTUP_TOOLCHAIN` を外し、渡した環境変数を付けて、クレートのディレクトリをカレントにして
# 検査を走らせ、`pass / fail` と `noop / -` を `:` でつないで出す。
#
# $1 クレートのディレクトリ
# $2 検査の名前(`rust-checks.sh` の第 1 引数)
# $3 以降 付ける環境変数(`<名前>=<値>`)
outcome_of() {
  local crate="$1" check="$2" result=pass ran=-
  shift 2
  (cd "$crate" && env -u RUSTUP_TOOLCHAIN "$@" bash "$script" "$check") >/dev/null 2>&1 || result=fail
  [ -e "$crate/noop-ran" ] && ran=noop
  printf '%s:%s' "$result" "$ran"
}

for check in clippy doc fmt test; do
  crate="$(empty_crate_of "toolchain-file-$check")" || exit 1
  place_noop_toolchain_file "$crate" || exit 1
  case "$check" in
    clippy) label='M8 (見ない形)クレートの rust-toolchain.toml の [toolchain] path で何もせずに通る cargo と cargo-clippy の toolchain を指すと、clippy はその cargo-clippy を起動して通る' ;;
    doc) label='M9 (見ない形)M8 の toolchain を指すと、doc はその cargo を起動して通る' ;;
    fmt) label='M10 (見ない形)M8 の toolchain を指すと、fmt はその cargo を起動して通る' ;;
    test) label='M11 (見ない形)M8 の toolchain を指すと、test はその cargo を起動して通る' ;;
  esac
  report pass:noop "$(outcome_of "$crate" "$check")" "$label"
done
m12="$(empty_crate_of m12)" || exit 1
report pass:noop "$(outcome_of "$m12" clippy RUSTUP_TOOLCHAIN="$noop_toolchain_dir")" \
  'M12 (見ない形)RUSTUP_TOOLCHAIN に M8 の toolchain のディレクトリを渡すと、clippy はその cargo-clippy を起動して通る'

exit "$cases_failed"
