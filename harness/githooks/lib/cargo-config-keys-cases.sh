#!/usr/bin/env bash
#
# cargo の設定のキーの検査(`cargo-config-keys.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`。M1 はその下の `inner/`、E1 はファイル。cargo は走らせない)、
# 検査を走らせる。
# どのケースも `place_tree` が置く根(空の `.cargo/` だけを持つ)に、決まったパス(多くは `.cargo/config.toml`)へ
# 中身を直に書くか、このリポジトリの `.cargo/config.toml` を写して組む。
# 1 ケースの判定の綴りと、それをどう照らすかは `cases-allowlist.sh` の `decision_of`。期待の違反の行は、
# このファイルに直に書く。
# 走らせ方は、ケースの `run_case` / `run_unavailable_case` の後ろに渡すコマンド(多くは根を引数に渡す
# `run_with_root`)。例外は 5 つで、D1 は根をカレントにして引数なしで呼び(`run_in_root`)、E2 は失敗する awk を
# PATH の先頭に置いて、E3 は検査のスクリプトだけを別のディレクトリへ写して呼ぶ。C54 は許したキーの一覧
# (`allowed_keys`)の中身を空にした検査のスクリプトを、隣の `test-file-path.sh` と一緒に別のディレクトリへ写して呼ぶ。
# C66 は `allowed_keys` の `unstable.min-publish-age` の行の 2 列目を消した検査のスクリプトを、C54 と同じく写して呼ぶ。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。見出し「見ない形」の下のケースは検査が見ない形で、期待は `miss`。
# C56 と P5 は、期間の下限を検査のスクリプトの `allowed_keys` から読んで(`heredoc_of`)値を組む。
# C64 と P7 は、日数の桁数の上限を検査のスクリプトの `max_days_digits` から読んで値を組む。
#
# 使い方: bash harness/githooks/lib/cargo-config-keys-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
script="$here/cargo-config-keys.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh"
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh"
source "$here/cases-allowlist.sh"

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT

tree="$work/tree"

# 検査が違反を報告するときの見出し。
heading='^cargo の設定に、'

# 多くのケースが中身を書くファイル。
config_toml="$tree/.cargo/config.toml"

# 期間の下限。検査の `allowed_keys` の `registry.global-min-publish-age` の行の 2 列目(`"<日数> days"`)の日数で、読めなければ空。
lower_bound_days="$(heredoc_of "$script" allowed_keys 2>/dev/null |
  sed -n 's/^registry\.global-min-publish-age "\([1-9][0-9]*\) days"$/\1/p')"
[ -n "$lower_bound_days" ] || { printf '%s\n' 'cargo-config-keys-cases: allowed_keys から下限を読めない' >&2; exit 1; }

# 日数の桁数の上限。検査の `max_days_digits` の値。
max_days_digits="$(sed -n 's/^max_days_digits=\([1-9][0-9]*\)$/\1/p' "$script" 2>/dev/null)"
[ -n "$max_days_digits" ] || { printf '%s\n' 'cargo-config-keys-cases: max_days_digits から上限を読めない' >&2; exit 1; }

# 前のケースの木を消し、空の `.cargo/` だけを持つ根を置く。
place_tree() {
  rm -rf "$work/outer" "$tree" || return 1
  mkdir -p "$tree/.cargo" || return 1
}

# 落とす形: 許したキーの一覧に無いキー

place_tree || exit 1
printf '[env]\nCLIPPY_CONF_DIR = { value = "lint", force = true }\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [env]
.cargo/config.toml:2: CLIPPY_CONF_DIR = { value = "lint", force = true }' \
  'C1 [env] の表を落とし、見出しとキーの行を出す' run_with_root "$tree"

place_tree || exit 1
printf 'env.CLIPPY_ARGS = { value = "-Aclippy::all", force = true }\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: env.CLIPPY_ARGS = { value = "-Aclippy::all", force = true }' \
  'C2 点つきキー env.<名前> を落とす' run_with_root "$tree"

place_tree || exit 1
printf 'env = { CLIPPY_CONF_DIR = { value = "lint", force = true } }\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: env = { CLIPPY_CONF_DIR = { value = "lint", force = true } }' \
  'C3 インラインの表の env を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[env.CLIPPY_CONF_DIR]\nvalue = "lint"\nforce = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [env.CLIPPY_CONF_DIR]
.cargo/config.toml:2: value = "lint"
.cargo/config.toml:3: force = true' \
  'C4 [env.<名前>] の表を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nclippy = "check"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [alias]
.cargo/config.toml:2: clippy = "check"' \
  'C5 [alias] を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustc-wrapper = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [build]
.cargo/config.toml:2: rustc-wrapper = "/usr/bin/true"' \
  'C6 build.rustc-wrapper を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustc-workspace-wrapper = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [build]
.cargo/config.toml:2: rustc-workspace-wrapper = "/usr/bin/true"' \
  'C7 build.rustc-workspace-wrapper を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustdoc = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [build]
.cargo/config.toml:2: rustdoc = "/usr/bin/true"' \
  'C8 build.rustdoc を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustdocflags = ["-A", "warnings"]\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [build]
.cargo/config.toml:2: rustdocflags = ["-A", "warnings"]' \
  'C9 build.rustdocflags を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustc = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [build]
.cargo/config.toml:2: rustc = "/usr/bin/true"' \
  'C10 build.rustc を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[target.x86_64-unknown-linux-gnu]\nrunner = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [target.x86_64-unknown-linux-gnu]
.cargo/config.toml:2: runner = "/usr/bin/true"' \
  'C11 [target.<triple>] の runner を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\ntarget-dir = "crates/a/target"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [build]
.cargo/config.toml:2: target-dir = "crates/a/target"' \
  'C12 build.target-dir を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustflags = ["-A", "warnings"]\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [build]
.cargo/config.toml:2: rustflags = ["-A", "warnings"]' \
  'C13 build.rustflags を落とす' run_with_root "$tree"

place_tree || exit 1
printf 'include = ["../extra.toml"]\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: include = ["../extra.toml"]' \
  'C14 include を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[future-table]\nenabled = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [future-table]
.cargo/config.toml:2: enabled = true' \
  'C15 cargo の知らない表も落とす' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$work/script-no-keys" || exit 1
cp "$here/test-file-path.sh" "$work/script-no-keys/" || exit 1
[ ! -f "$script" ] || sed "/<<'allowed_keys'\$/,/^allowed_keys\$/{/^allowed_keys/!d}" "$script" >"$work/script-no-keys/cargo-config-keys.sh" || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
printf '  \n\t\n\t# x\n' >>"$config_toml" || exit 1
run_case deny '.cargo/config.toml:11: [unstable]
.cargo/config.toml:12: min-publish-age = true
.cargo/config.toml:14: [registry]
.cargo/config.toml:17: global-min-publish-age = "14 days"
.cargo/config.toml:19: [resolver]
.cargo/config.toml:22: incompatible-publish-age = "deny"' \
  'C54 許したキーの一覧を空にすると、空行とコメント行のほかはすべて落とす' \
  bash "$work/script-no-keys/cargo-config-keys.sh" "$tree"

# 落とす形: 表とキーの組

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true\n[build]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:3: [build]
.cargo/config.toml:4: min-publish-age = true' \
  'C16 許した表の後の許していない見出しの下では、許したキーの名前でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: min-publish-age = true' \
  'C17 許したキーを、許した別の表の下に置くと落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nbuild-std = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: build-std = true' \
  'C18 許した表の、許していないキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true\n[unstable.gitoxide]\nfetch = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:3: [unstable.gitoxide]
.cargo/config.toml:4: fetch = true' \
  'C19 許した表の下の表を落とす' run_with_root "$tree"

place_tree || exit 1
printf 'min-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: min-publish-age = true' \
  'C20 見出しより前に置いた許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf 'min-publish-age = true\n[unstable]\n' >"$config_toml" || exit 1
mkdir -p "$tree/crates/a/.cargo" || exit 1
printf 'min-publish-age = true\n[unstable]\n' >"$tree/crates/a/.cargo/config.toml" || exit 1
run_case deny '.cargo/config.toml:1: min-publish-age = true
crates/a/.cargo/config.toml:1: min-publish-age = true' \
  'C21 前のファイルの最後の表を、次のファイルの見出しより前へ持ち越さない' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true\n  [build]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:3:   [build]
.cargo/config.toml:4: min-publish-age = true' \
  'C50 字下げした見出しも表を切り替え、その下の許したキーの名前を落とす' run_with_root "$tree"

# 落とす形: 許したキーの、同じ意味の別の書き方

place_tree || exit 1
printf 'unstable.min-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: unstable.min-publish-age = true' \
  'C22 根の点つきキーで書いた許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\n"min-publish-age" = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: "min-publish-age" = true' \
  'C23 引用符つきキーで書いた許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[ unstable ]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [ unstable ]
.cargo/config.toml:2: min-publish-age = true' \
  'C24 空白を入れた見出しと、その下の許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true # cooldown\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: min-publish-age = true # cooldown' \
  'C25 行末にコメントを置いた許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable] # cooldown\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [unstable] # cooldown
.cargo/config.toml:2: min-publish-age = true' \
  'C26 行末にコメントを置いた見出しと、その下の許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf "[registry]\nglobal-min-publish-age = '14 days'\n" >"$config_toml" || exit 1
run_case deny ".cargo/config.toml:2: global-min-publish-age = '14 days'" \
  'C27 リテラル文字列の値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "14\\u0020days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: global-min-publish-age = "14\u0020days"' \
  'C28 エスケープを含む文字列の値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\n"min-publish-\\u0061ge" = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: "min-publish-\u0061ge" = true' \
  'C29 エスケープで綴った許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = 14\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: global-min-publish-age = 14' \
  'C30 true でも文字列でもない値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = false\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: min-publish-age = false' \
  'C31 値の false を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = """\n14 days"""\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: global-min-publish-age = """
.cargo/config.toml:3: 14 days"""' \
  'C32 複数行の文字列の値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age=true\n[resolver]\nincompatible-publish-age =  "deny"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: min-publish-age=true
.cargo/config.toml:4: incompatible-publish-age =  "deny"' \
  'C33 = の前後の空白が 1 つずつでない許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '  [unstable]\n  min-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1:   [unstable]
.cargo/config.toml:2:   min-publish-age = true' \
  'C34 字下げした見出しと許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[[unstable]]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [[unstable]]
.cargo/config.toml:2: min-publish-age = true' \
  'C35 表の配列の見出しと、その下の許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\r\nmin-publish-age = true\r\n' >"$config_toml" || exit 1
run_case deny $'.cargo/config.toml:1: [unstable]\r
.cargo/config.toml:2: min-publish-age = true\r' \
  'C49 行末が CRLF なら、行末の CR まで比べて落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = 1 # x = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: min-publish-age = 1 # x = true' \
  'C51 行末の一部が許したキーの行の形でも、行の頭から形が違えば落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable}\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [unstable}
.cargo/config.toml:2: min-publish-age = true' \
  'C52 閉じ括弧の違う見出しと、その下の許したキーを落とす' run_with_root "$tree"

# 落とす形: 許したキーの、cooldown を切る・弱める値

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true\n[registry]\nglobal-min-publish-age = "0 days"\n[resolver]\nincompatible-publish-age = "allow"\n' \
  >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:4: global-min-publish-age = "0 days"
.cargo/config.toml:6: incompatible-publish-age = "allow"' \
  'C55 cooldown を 0 日にする値と、期間内の版を許す値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "%s days"\n' "$((lower_bound_days - 1))" >"$config_toml" || exit 1
run_case deny ".cargo/config.toml:2: global-min-publish-age = \"$((lower_bound_days - 1)) days\"" \
  'C56 下限より 1 日短い期間を落とす' run_with_root "$tree"

# C57 と P6 の値は、下限が 2 桁のあいだ、日数を文字列として比べる誤りをどちらかが落とす。

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "9 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: global-min-publish-age = "9 days"' \
  'C57 下限より桁の少ない短い期間を、日数を数として比べて落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "336 hours"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: global-min-publish-age = "336 hours"' \
  'C58 days 以外の単位で書いた期間は、下限以上でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "014 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: global-min-publish-age = "014 days"' \
  'C59 0 で始まる日数は、下限以上でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = "true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: min-publish-age = "true"' \
  'C60 min-publish-age の文字列の値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[resolver]\nincompatible-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: incompatible-publish-age = true' \
  'C61 別の許したキーに許した値(true)でも、そのキーに許していなければ落とす' run_with_root "$tree"

place_tree || exit 1
printf '[resolver]\nincompatible-publish-age = "30 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: incompatible-publish-age = "30 days"' \
  'C62 期間の下限の比べ方を、global-min-publish-age のほかのキーに当てない' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "144115188075855872 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: global-min-publish-age = "144115188075855872 days"' \
  'C63 桁数の上限を超える日数は、下限以上でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "213503982334602 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: global-min-publish-age = "213503982334602 days"' \
  'C65 桁数の上限を超える 15 桁の日数は、下限以上でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "%s days"\n' "$((10 ** max_days_digits))" >"$config_toml" || exit 1
run_case deny ".cargo/config.toml:2: global-min-publish-age = \"$((10 ** max_days_digits)) days\"" \
  'C64 桁数が上限より 1 桁多い最小の日数を落とす' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$work/script-no-value" || exit 1
cp "$here/test-file-path.sh" "$work/script-no-value/" || exit 1
[ ! -f "$script" ] || sed "/<<'allowed_keys'\$/,/^allowed_keys\$/s/^unstable\.min-publish-age .*\$/unstable.min-publish-age/" \
  "$script" >"$work/script-no-value/cargo-config-keys.sh" || exit 1
printf '[unstable]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: min-publish-age = true' \
  'C66 許したキーの一覧で許す値を欠いたキーは、どの値も落とす' \
  bash "$work/script-no-value/cargo-config-keys.sh" "$tree"

# 落とす形: コメントと複数行

place_tree || exit 1
printf '# rustflags = ["-A", "warnings"]\n  # "rust\\u0066lags" = []\n[build]\nrustflags = ["-A", "warnings"]\n' \
  >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:3: [build]
.cargo/config.toml:4: rustflags = ["-A", "warnings"]' \
  'C36 コメント行(字下げしたものも)は出さない' run_with_root "$tree"

place_tree || exit 1
printf 'build = { target-dir = """\n# """, rustflags = ["-A", "warnings"] }\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: build = { target-dir = """' \
  'C37 複数行の文字列を開いた行を出し、その途中の # で始まる行は出さない' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustflags = [\n  "-A",\n  "warnings",\n]\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [build]
.cargo/config.toml:2: rustflags = [
.cargo/config.toml:3:   "-A",
.cargo/config.toml:4:   "warnings",
.cargo/config.toml:5: ]' \
  'C38 複数行の配列は、すべての行を出す' run_with_root "$tree"

# 落とす形: 場所

place_tree || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$tree/.cargo/config" || exit 1
run_case deny '.cargo/config:1: [env]
.cargo/config:2: CLIPPY_CONF_DIR = "lint"' \
  'C39 旧名の .cargo/config も見る' run_with_root "$tree"

place_tree || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
mkdir -p "$tree/crates/a/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$tree/crates/a/.cargo/config.toml" || exit 1
run_case deny 'crates/a/.cargo/config.toml:1: [alias]
crates/a/.cargo/config.toml:2: b = "build"' \
  'C40 crates/a/.cargo/config.toml も見る' run_with_root "$tree"

place_tree || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$config_toml" || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$tree/config.toml" || exit 1
mkdir -p "$tree/crates/a" || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$tree/crates/a/config.toml" || exit 1
printf 'additional_cargo_args = ["--config", "build.rustflags=[]"]\n' >"$tree/.cargo/mutants.toml" || exit 1
run_case deny '.cargo/config.toml:1: [env]
.cargo/config.toml:2: CLIPPY_CONF_DIR = "lint"' \
  'C41 .cargo の外の config.toml と、.cargo/mutants.toml は見ない' run_with_root "$tree"

place_tree || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$config_toml" || exit 1
mkdir -p "$tree/target/cases.x/.cargo" "$tree/.git/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$tree/target/cases.x/.cargo/config.toml" || exit 1
printf '[alias]\nb = "build"\n' >"$tree/.git/.cargo/config.toml" || exit 1
run_case deny '.cargo/config.toml:1: [env]
.cargo/config.toml:2: CLIPPY_CONF_DIR = "lint"' \
  'C42 根の target/ と .git/ の下は見ない' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$tree/linked.toml" || exit 1
ln -s ../linked.toml "$config_toml" || exit 1
run_case deny '.cargo/config.toml: シンボリックリンク' \
  'C43 .cargo/config.toml がファイルへのリンクなら、リンク先を読まずにその場所を出す' run_with_root "$tree"

place_tree || exit 1
rm -r "$tree/.cargo" || exit 1
mkdir -p "$work/outer/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$work/outer/.cargo/config.toml" || exit 1
ln -s ../outer/.cargo "$tree/.cargo" || exit 1
run_case deny '.cargo: シンボリックリンク' \
  'C44 .cargo がディレクトリへのリンクなら、リンク先を読まずにその場所を出す' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$config_toml" || exit 1
mkdir -p "$tree/crates/a" || exit 1
ln -s ../../missing "$tree/crates/a/.cargo" || exit 1
run_case deny '.cargo/config.toml:1: [alias]
.cargo/config.toml:2: b = "build"
crates/a/.cargo: シンボリックリンク' \
  'C45 crate の下の .cargo がリンク切れのリンクでも、その場所を出す' run_with_root "$tree"

place_tree || exit 1
rm -r "$tree/.cargo" || exit 1
mkdir -p "$work/outer" || exit 1
printf '[alias]\nb = "build"\n' >"$work/outer/cargo-file" || exit 1
ln -s ../outer/cargo-file "$tree/.cargo" || exit 1
run_case deny '.cargo: シンボリックリンク' \
  'C46 .cargo がファイルへのリンクでも、リンク先を読まずにその場所を出す' run_with_root "$tree"

place_tree || exit 1
ln -s ../missing.toml "$config_toml" || exit 1
run_case deny '.cargo/config.toml: シンボリックリンク' \
  'C47 .cargo/config.toml がリンク切れのリンクでも、その場所を出す' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$tree/linked.toml" || exit 1
ln -s ../linked.toml "$tree/.cargo/config" || exit 1
run_case deny '.cargo/config: シンボリックリンク' \
  'C48 旧名の .cargo/config がファイルへのリンクでも、リンク先を読まずにその場所を出す' run_with_root "$tree"

place_tree || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
mkdir -p "$tree/crates/a/target/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$tree/crates/a/target/.cargo/config.toml" || exit 1
run_case deny 'crates/a/target/.cargo/config.toml:1: [alias]
crates/a/target/.cargo/config.toml:2: b = "build"' \
  'C53 根の直下でない target/ の下は見る' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: [alias]
.cargo/config.toml:2: b = "build"' \
  'D1 引数なしで呼ぶと、カレントディレクトリを根として検査する' run_in_root "$tree"

# 拾わない形

place_tree || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
run_case pass '' 'P1 このリポジトリの .cargo/config.toml の写しなら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
rm -r "$tree/.cargo" || exit 1
printf '[package]\nname = "a"\n' >"$tree/Cargo.toml" || exit 1
run_case pass '' 'P2 設定ファイルが無い根なら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
: >"$config_toml" || exit 1
run_case pass '' 'P3 空の .cargo/config.toml なら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\n   \n\t\n\t# cooldown\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case pass '' 'P4 空白だけ・タブだけの行と、タブで字下げしたコメント行なら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "%s days"\n' "$lower_bound_days" >"$config_toml" || exit 1
run_case pass '' 'P5 下限ちょうどの期間なら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "100 days"\n' >"$config_toml" || exit 1
run_case pass '' 'P6 下限より桁の多い長い期間なら、日数を数として比べて exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "%s days"\n' "$((10 ** max_days_digits - 1))" >"$config_toml" || exit 1
run_case pass '' 'P7 桁数が上限ちょうどの最大の日数なら exit 0 で何も出さない' run_with_root "$tree"

# 見ない形

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$config_toml" || exit 1
mkdir -p "$tree/inner" || exit 1
run_case miss '' 'M1 根より上の階層の .cargo/config.toml は見ない' run_with_root "$tree/inner"

place_tree || exit 1
mkdir -p "$work/outer/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$work/outer/.cargo/config.toml" || exit 1
ln -s ../outer "$tree/linked" || exit 1
run_case miss '' 'M2 .cargo 以外の名前のディレクトリへのリンクは辿らない' run_with_root "$tree"

# 検査できない

place_tree || exit 1
printf 'x\n' >"$work/not-a-directory" || exit 1
run_unavailable_case '^cargo-config-keys: .*はディレクトリではありません' \
  'E1 根がディレクトリでなければ検査できない' run_with_root "$work/not-a-directory"

place_tree || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^cargo-config-keys: .*走査に失敗' \
  'E2 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
mkdir -p "$work/script-alone" || exit 1
# 検査のスクリプトが無ければ写さずに走らせ、このケースだけを落とす(続くケースも走らせる)。
[ ! -f "$script" ] || cp "$script" "$work/script-alone/" || exit 1
run_unavailable_case '^cargo-config-keys: .*test-file-path\.sh を読み込めません' \
  'E3 隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない' \
  bash "$work/script-alone/cargo-config-keys.sh" "$tree"

exit "$cases_failed"
