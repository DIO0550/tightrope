#!/usr/bin/env bash
#
# rustfmt の設定ファイルの検査(`rustfmt-config-files.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`。M1 はその下の `inner/`、E1 はファイル。cargo も rustfmt も走らせない)、
# 検査を走らせる。1 ケースの判定の綴りと、それをどう照らすかは `cases-allowlist.sh` の `decision_of`。期待の違反の行は、
# このファイルに直に書く。走らせ方は根を引数に渡す `run_with_root` で、例外は 2 つ。D1 は根をカレントにして引数なしで
# 呼び(`run_in_root`)、E2 は失敗する find を PATH の先頭に置く。
# E3 は最後のケースで、検査のスクリプトだけを別のディレクトリへ写し、`script` をその写しへ向け直してから `run_with_root` で呼ぶ。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす。見出し「見ない形」の下の
# ケースは検査が見ない形で、期待は `miss`。
#
# 使い方: bash harness/githooks/lib/rustfmt-config-files-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
script="$here/rustfmt-config-files.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT

tree="$work/tree"

# 検査が違反を報告するときの見出し。
heading='^rustfmt の設定ファイルがあります'

# rustfmt の整形を止める設定の行。
disabling_config='disable_all_formatting = true'


# 落とす形

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" rustfmt.toml <<<"$disabling_config" || exit 1
run_case deny 'rustfmt.toml' 'C1 根の rustfmt.toml を落とし、根からのパスを出す' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" .rustfmt.toml <<<"$disabling_config" || exit 1
run_case deny '.rustfmt.toml' 'C2 根の .rustfmt.toml も落とす' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" rustfmt.toml <<<'max_width = 100' || exit 1
run_case deny 'rustfmt.toml' 'C3 中身が整形を止めないキー(max_width = 100)でも落とす' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" crates/a/rustfmt.toml <<<"$disabling_config" || exit 1
place_file_under "$tree" crates/a/src/.rustfmt.toml <<<"$disabling_config" || exit 1
place_file_under "$tree" crates/a/tests/rustfmt.toml <<<"$disabling_config" || exit 1
run_case deny $'crates/a/rustfmt.toml\ncrates/a/src/.rustfmt.toml\ncrates/a/tests/rustfmt.toml' \
  'C4 crate の下・src/ の下・tests/ の下も落とす' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" crates/a/target/rustfmt.toml <<<"$disabling_config" || exit 1
run_case deny 'crates/a/target/rustfmt.toml' 'C5 根の直下でない target/ の下も落とす' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" linked.toml <<<"$disabling_config" || exit 1
ln -s linked.toml "$tree/rustfmt.toml" || exit 1
run_case deny 'rustfmt.toml' 'C6 ファイルへのシンボリックリンクも落とす' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
ln -s missing "$tree/.rustfmt.toml" || exit 1
run_case deny '.rustfmt.toml' 'C7 リンク切れのリンクも落とす' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
mkdir -p "$tree/rustfmt.toml" || exit 1
run_case deny 'rustfmt.toml' 'C8 ディレクトリの rustfmt.toml も落とす' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" Rustfmt.toml <<<"$disabling_config" || exit 1
place_file_under "$tree" crates/a/.RUSTFMT.TOML <<<"$disabling_config" || exit 1
run_case deny $'Rustfmt.toml\ncrates/a/.RUSTFMT.TOML' 'C9 大文字小文字の違う名前も落とす' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" rustfmt.toml <<<"$disabling_config" || exit 1
place_file_under "$tree" .git/.rustfmt.toml <<<"$disabling_config" || exit 1
run_case deny 'rustfmt.toml' 'C10 根の .git/ の下は見ない' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
for name in rustfmt.toml rustfmt.toml.bak rustfmt.json my-rustfmt.toml .rustfmt.toml.orig rustfmt; do
  place_file_under "$tree" "$name" <<<"$disabling_config" || exit 1
done
run_case deny 'rustfmt.toml' 'C11 名前がちょうど同じものだけを出す' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" .rustfmt.toml <<<"$disabling_config" || exit 1
run_case deny '.rustfmt.toml' 'D1 引数なしで呼ぶと、カレントディレクトリを根として検査する' run_in_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" Cargo.toml <<<$'[package]\nname = "a"\n\n[package.metadata.rustfmt]\n'"$disabling_config" || exit 1
run_case pass '' 'P1 設定ファイルの無い根なら、Cargo.toml に rustfmt の設定を書いていても exit 0 で何も出さない' \
  run_with_root "$tree"


# 見ない形

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" rustfmt.toml <<<"$disabling_config" || exit 1
mkdir -p "$tree/inner" || exit 1
run_case miss '' 'M1 根より上の階層の rustfmt.toml は見ない' run_with_root "$tree/inner"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$work" outer/rustfmt.toml <<<"$disabling_config" || exit 1
ln -s ../outer "$tree/linked" || exit 1
run_case miss '' 'M2 名前の違うディレクトリへのリンクは辿らない' run_with_root "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
place_file_under "$tree" target/rustfmt.toml <<<"$disabling_config" || exit 1
place_file_under "$tree" target/domain/.rustfmt.toml <<<"$disabling_config" || exit 1
run_case miss '' 'M3 根の target/ の下は、crate の根を置いたメンバーの設定ファイルでも見ない' run_with_root "$tree"


# 検査できない

place_empty_tree "$tree" "$work/outer" || exit 1
printf 'x\n' >"$work/not-a-directory" || exit 1
run_unavailable_case '^rustfmt-config-files: .*はディレクトリではありません' \
  'E1 根がディレクトリでなければ検査できない' run_with_root "$work/not-a-directory"

place_empty_tree "$tree" "$work/outer" || exit 1
failing_find_prefix="$(failing_program_path_prefix "$work" find)" || exit 1
run_unavailable_case '^rustfmt-config-files: .*走査に失敗' \
  'E2 find が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_find_prefix$PATH" bash "$script" "$tree"

place_empty_tree "$tree" "$work/outer" || exit 1
mkdir -p "$work/script-alone" || exit 1
# 検査のスクリプトが無ければ写さずに走らせ、このケースだけを落とす。
[ ! -f "$script" ] || cp "$script" "$work/script-alone/" || exit 1
script="$work/script-alone/rustfmt-config-files.sh"
run_unavailable_case '^rustfmt-config-files: .*files-by-name\.sh を読み込めません' \
  'E3 隣の files-by-name.sh を読み込めなければ、そのことを出して検査できない' run_with_root "$tree"

exit "$cases_failed"
