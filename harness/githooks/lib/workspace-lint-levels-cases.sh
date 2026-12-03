#!/usr/bin/env bash
#
# 根の Cargo.toml の workspace の lint の水準の検査(`workspace-lint-levels.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`。cargo は走らせない)、検査を走らせる。
# どのケースも `place_tree` が置く空の根から組み、多くは根の `Cargo.toml` へ中身を直に書くか、
# このリポジトリの `Cargo.toml` を写す。1 ケースの判定の綴りと、それをどう照らすかは
# `cases-allowlist.sh` の `decision_of`。期待の違反の行は、このファイルに直に書く。
# 走らせ方は、ケースの `run_case` / `run_unavailable_case` の後ろに渡すコマンド(多くは根を引数に渡す
# `run_with_root`)。例外は 3 つで、T2 は根をカレントにして引数なしで呼び(`run_in_root`)、T4 は根の親をカレントにして
# `=` を含む相対の根を渡し、標準入力を空にして呼び(`run_with_relative_root`)、E3 は失敗する awk を PATH の先頭に置いて呼ぶ。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。見出し「見ない形」の下のケースは検査が見ない形で、期待は `miss`。
# 見出し「出す順」の下のケースは `run_case` を通さず(`run_case` は違反の行を並べ替えて照らす)、標準出力を行の順まで
# 照らす。
#
# 使い方: bash harness/githooks/lib/workspace-lint-levels-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
script="$here/workspace-lint-levels.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh"
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh"
source "$here/cases-allowlist.sh"

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT

tree="$work/tree"

# 検査が違反を報告するときの見出し。
heading='^根の Cargo\.toml に、'

# 多くのケースが中身を書くファイル。
manifest="$tree/Cargo.toml"

# このリポジトリの根の Cargo.toml。
real_manifest="$here/../../../Cargo.toml"

# 前のケースの木を消し、空の根を置く。
place_tree() {
  rm -rf "$tree" || return 1
  mkdir -p "$tree" || return 1
}

# 親をカレントにして、相対の根を引数に渡し、標準入力を空にして検査を走らせる。
#
# $1 根の親
# $2 親から見た根の相対パス
run_with_relative_root() {
  (cd "$1" && bash "$script" "$2" </dev/null)
}

# 落とす形: 水準

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = "allow"' \
  'L1 [workspace.lints.clippy] の allow を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.rust]\nunsafe_code = "warn"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unsafe_code = "warn"' \
  'L2 [workspace.lints.rust] の warn を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = { level = "allow", priority = 1 }\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = { level = "allow", priority = 1 }' \
  'L3 インラインの表の level の allow を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = { level = "warn" }\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = { level = "warn" }' \
  'L4 インラインの表の level の warn を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = "expect"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = "expect"' \
  'L5 deny / forbid 以外の水準の expect を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = "deny"\nexpect_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:3: expect_used = "allow"' \
  'L6 同じ表の deny の行は出さず、allow の行だけを出す' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = "\\u0061llow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = "\u0061llow"' \
  'L7 エスケープで綴った allow を落とす' run_with_root "$tree"

# 落とす形: workspace の lints の別の書き方(値が deny でも落とす)

place_tree || exit 1
printf '[workspace.lints]\nclippy.unwrap_used = "deny"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: [workspace.lints]
Cargo.toml:2: clippy.unwrap_used = "deny"' \
  'W1 [workspace.lints] の見出しと、その下の点つきキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace]\nlints.clippy.unwrap_used = "deny"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: lints.clippy.unwrap_used = "deny"' \
  'W2 [workspace] の下の点つきキーの lints を落とす' run_with_root "$tree"

place_tree || exit 1
printf 'workspace.lints.clippy.unwrap_used = "deny"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: workspace.lints.clippy.unwrap_used = "deny"' \
  'W3 見出しより前の点つきキーの workspace.lints を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace]\nlints = { clippy = { unwrap_used = "deny" } }\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: lints = { clippy = { unwrap_used = "deny" } }' \
  'W4 [workspace] の下のインラインの表の lints を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy.unwrap_used]\nlevel = "deny"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: [workspace.lints.clippy.unwrap_used]
Cargo.toml:2: level = "deny"' \
  'W5 [workspace.lints.<ツール>.<lint>] の見出しと、その下の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[[workspace.lints.clippy]]\nunwrap_used = "deny"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: [[workspace.lints.clippy]]
Cargo.toml:2: unwrap_used = "deny"' \
  'W6 表の配列の見出しと、その下の行を落とす' run_with_root "$tree"

# 落とす形: 見出しの書き方

place_tree || exit 1
printf '["workspace".lints.clippy]\nunwrap_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: ["workspace".lints.clippy]
Cargo.toml:2: unwrap_used = "allow"' \
  'H1 引用符つきの名前を含む見出しと、その下の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace . lints . clippy]\nunwrap_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: [workspace . lints . clippy]
Cargo.toml:2: unwrap_used = "allow"' \
  'H2 点の前後に空白を入れた見出しと、その下の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace."lint\\u0073".clippy]\nunwrap_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: [workspace."lint\u0073".clippy]
Cargo.toml:2: unwrap_used = "allow"' \
  'H3 エスケープで綴った名前を含む見出しと、その下の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy] # x\nunwrap_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: [workspace.lints.clippy] # x
Cargo.toml:2: unwrap_used = "allow"' \
  'H4 行末にコメントを置いた見出しと、その下の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '  [workspace.lints.clippy]\nunwrap_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1:   [workspace.lints.clippy]
Cargo.toml:2: unwrap_used = "allow"' \
  'H5 字下げした見出しと、その下の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\r\nunwrap_used = "allow"\r\n' >"$manifest" || exit 1
run_case deny $'Cargo.toml:1: [workspace.lints.clippy]\r
Cargo.toml:2: unwrap_used = "allow"\r' \
  'H6 行末が CRLF なら、行末の CR まで比べて見出しとその下の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf "[target.'cfg(unix)'.dependencies]\nlibc = \"0.2\"\n" >"$manifest" || exit 1
run_case deny "Cargo.toml:1: [target.'cfg(unix)'.dependencies]
Cargo.toml:2: libc = \"0.2\"" \
  'H7 見ない表でも、引用符つきの名前を含む見出しと、その下の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace] # x\nlints.clippy.unwrap_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: [workspace] # x
Cargo.toml:2: lints.clippy.unwrap_used = "allow"' \
  'H8 行末にコメントを置いた [workspace] の見出しと、その下の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace]\r\nlints.clippy.unwrap_used = "allow"\r\n' >"$manifest" || exit 1
run_case deny $'Cargo.toml:1: [workspace]\r
Cargo.toml:2: lints.clippy.unwrap_used = "allow"\r' \
  'H9 行末が CRLF の [workspace] の見出しと、その下の行を落とす' run_with_root "$tree"

# 落とす形: 水準の行の書き方(値が deny でも落とす)

place_tree || exit 1
printf '[workspace.lints.clippy]\n"unwrap_used" = "deny"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: "unwrap_used" = "deny"' \
  'F1 引用符つきキーの行を落とす' run_with_root "$tree"

place_tree || exit 1
printf "[workspace.lints.clippy]\nunwrap_used = 'deny'\n" >"$manifest" || exit 1
run_case deny "Cargo.toml:2: unwrap_used = 'deny'" \
  'F2 リテラル文字列の値の行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = "deny" # x\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = "deny" # x' \
  'F3 行末にコメントを置いた行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = { priority = 1, level = "deny" }\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = { priority = 1, level = "deny" }' \
  'F4 インラインの表で priority を level より先に書いた行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = {\n  level = "deny"\n}\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = {
Cargo.toml:3:   level = "deny"
Cargo.toml:4: }' \
  'F5 複数行のインラインの表は、すべての行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used="deny"\n  expect_used = "deny"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used="deny"
Cargo.toml:3:   expect_used = "deny"' \
  'F6 = の前後に空白の無い行と、字下げした行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\na = { level = "deny", priority = "1" }\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: a = { level = "deny", priority = "1" }' \
  'F7 インラインの表の priority が整数でない行を落とす' run_with_root "$tree"

# 落とす形: 行で閉じない値(開く行だけを出す)

place_tree || exit 1
printf '[workspace]\nmetadata = [\n[1]\n]\nlints.clippy.unwrap_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: metadata = [' \
  'C1 [workspace] の複数行の配列は、中の見出しの形の行で表を見失っても開く行で落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace]\nmetadata = """\n[workspace.dependencies]\n"""\nlints.clippy.unwrap_used = "allow"\n' \
  >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: metadata = """' \
  'C2 [workspace] の複数行の文字列は、中の見出しの形の行で表を見失っても開く行で落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace]\nmetadata = ["""]\n[workspace.dependencies]\n"""]\nlints.clippy.unwrap_used = "allow"\n' \
  >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: metadata = ["""]' \
  'C3 閉じた配列に見える、複数行の文字列を開く行を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace]\nresolver = 3\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: resolver = 3' \
  'C4 [workspace] の下の文字列でも文字列の配列でもない値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[workspace]\nmembers = ["a\\\\b"]\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: members = ["a\\b"]' \
  'C5 [workspace] の下の \ を含む文字列の配列を落とす' run_with_root "$tree"

# 落とす形: 表の切り替えと根

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = "deny"\n[workspace.metadata]\nallow = "allow"\n[workspace.lints.rust]\nwarnings = "allow"\n' \
  >"$manifest" || exit 1
run_case deny 'Cargo.toml:6: warnings = "allow"' \
  'T1 見ない表の行は出さず、その後の lint の表の allow を出す' run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = "allow"\n' >"$manifest" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = "allow"' \
  'T2 引数なしで呼ぶと、カレントディレクトリを根として検査する' run_in_root "$tree"

place_tree || exit 1
printf '%s\n' '[[bin]]' 'name = "x"' '[workspace.lints.clippy]' 'unwrap_used = "deny"' >"$manifest" || exit 1
run_case deny 'Cargo.toml:1: [[bin]]
Cargo.toml:2: name = "x"' \
  'T3 読めない見出しの下の行は、次の lint の表の見出しまでで拾うのをやめる' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$tree/team=tools" || exit 1
printf '[workspace.lints.clippy]\nunwrap_used = "allow"\n' >"$tree/team=tools/Cargo.toml" || exit 1
run_case deny 'Cargo.toml:2: unwrap_used = "allow"' \
  'T4 = を含む相対の根でも、その根の Cargo.toml を読んで allow を出す' run_with_relative_root "$tree" 'team=tools'

# 拾わない形

place_tree || exit 1
cp "$real_manifest" "$manifest" || exit 1
run_case pass '' 'P1 このリポジトリの Cargo.toml の写しなら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
printf '%s\n' '[workspace]' 'members = ["crates/*"]' 'exclude = []' '' '[workspace.lints.rust]' 'unsafe_code = "forbid"' \
  'missing_docs = "deny"' 'a = { level = "deny" }' 'b = { level = "forbid", priority = -1 }' \
  'c = { level = "deny", priority = 2 }' '[workspace.lints.clippy]' 'x = "allow"' >"$manifest" || exit 1
run_case deny 'Cargo.toml:12: x = "allow"' \
  'P2 deny / forbid の文字列とインラインの表・[workspace] の文字列の配列は出さず、対照の allow だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '[workspace.lints.rust]\n\n   \n\t# x\n# unsafe_code = "allow"\nunsafe_code = "forbid"\n[workspace.lints.clippy]\nx = "allow"\n' \
  >"$manifest" || exit 1
run_case deny 'Cargo.toml:8: x = "allow"' \
  'P3 空行・空白だけの行・字下げしたコメント行・コメントの allow は出さず、対照の allow だけを出す' run_with_root "$tree"

place_tree || exit 1
printf '%s\n' '[workspace.metadata.x]' 'list = [' '  "a",' '  "b",' ']' 'text = """' 'allow' '"""' 't = { a = "allow" }' \
  '[workspace.lints.clippy]' 'x = "allow"' >"$manifest" || exit 1
run_case deny 'Cargo.toml:11: x = "allow"' \
  'P4 見ない表の複数行の値は出さず、その後の lint の表の対照の allow だけを出す' run_with_root "$tree"

place_tree || exit 1
printf '%s\n' 'cargo-features = []' '[workspace]' 'members = ["crates/*", "a]b"]' '[workspace.lints.clippy]' 'x = "allow"' \
  >"$manifest" || exit 1
run_case deny 'Cargo.toml:5: x = "allow"' \
  'P5 根の表の空の配列と、] を含む文字列の配列は出さず、対照の allow だけを出す' run_with_root "$tree"

# 見ない形

place_tree || exit 1
cp "$real_manifest" "$manifest" || exit 1
mkdir -p "$tree/crates/a" || exit 1
printf '[package]\nname = "a"\n[lints.clippy]\nunwrap_used = "allow"\n' >"$tree/crates/a/Cargo.toml" || exit 1
run_case miss '' 'M1 メンバーの Cargo.toml の [lints] は見ない' run_with_root "$tree"

place_tree || exit 1
printf '[package]\nname = "a"\n[lints.clippy]\nunwrap_used = "allow"\n' >"$manifest" || exit 1
run_case miss '' 'M2 根の package の [lints] は見ない' run_with_root "$tree"

# 検査できない

place_tree || exit 1
run_unavailable_case '^workspace-lint-levels: .*Cargo\.toml を読めません' \
  'E1 根に Cargo.toml が無ければ検査できない' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$manifest" || exit 1
run_unavailable_case '^workspace-lint-levels: .*Cargo\.toml を読めません' \
  'E2 根の Cargo.toml がディレクトリなら検査できない' run_with_root "$tree"

place_tree || exit 1
cp "$real_manifest" "$manifest" || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^workspace-lint-levels: .*走査に失敗' \
  'E3 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

# 出す順

place_tree || exit 1
printf '%s\n' '[workspace.lints.clippy]' 'a = "allow"' 'b = "deny"' 'c = "deny"' 'd = "deny"' 'e = "deny"' 'f = "deny"' \
  'g = "deny"' 'h = "allow"' 'i = "deny"' 'j = "allow"' >"$manifest" || exit 1
order_expected='根の Cargo.toml に、deny / forbid 以外の lint の水準の行と、workspace の lints を行で読めない行があります(読む書き方は harness/githooks/lib/workspace-lint-levels.sh の冒頭):
Cargo.toml:2: a = "allow"
Cargo.toml:9: h = "allow"
Cargo.toml:11: j = "allow"'
order_output="$(run_with_root "$tree")"
order_status=$?
order_decision="$(decide "$order_output" "$order_status" "$heading")"
[ "$order_output" = "$order_expected" ] || order_decision="$order_decision(行の順か中身が違う)"
report deny "$order_decision" 'O1 違反の行を、辞書順(11 → 2 → 9)ではなくファイルの行の順(2 → 9 → 11)に出す'
[ "$order_decision" = deny ] || printf '%s\n' "$order_output" | sed 's/^/       実際: /'

exit "$cases_failed"
