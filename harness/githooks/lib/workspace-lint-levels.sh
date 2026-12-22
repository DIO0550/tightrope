#!/usr/bin/env bash
#
# 根の `Cargo.toml` の `[workspace.lints]` に、lint の水準を deny / forbid 以外(`allow` / `warn` と、インラインの表の
# `level` のそれら。`expect` は cargo も manifest を読めずに落とす)にする行が無いかの検査(rules/coding.md「禁止事項」)。
# lint の水準を変えるほかの経路と、それを扱う検査は下の「見ない形」。
#
# 使い方: bash harness/githooks/lib/workspace-lint-levels.sh [<根>]   (<根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に `Cargo.toml:<行>: <行の中身>` をファイルの行の順に出し、exit 1。
# 検査できないときは、理由を `workspace-lint-levels: <理由>` で標準エラーへ出して exit 2。理由は
# `<根>/Cargo.toml` が読めるファイルでない(無い・ディレクトリ・読む権限が無い)/ 走査(awk)に失敗した /
# 既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)、のどれか。
#
# 拾う行
# - 行を上から読み、見出しの行(字下げの後が `[`)で今の表を切り替える。最初の見出しより前は根の表
#   - ちょうど `[workspace.lints.<ツール>]` → lint の表
#   - ちょうど `[workspace]` → `[workspace]`
#   - ちょうど `[<名前>.<名前>…]` で、`workspace.lints` でも `workspace.lints.` で始まるものでもない → 見ない表
#   - それ以外(引用符・空白・エスケープ・行末のコメント・字下げ・`[[..]]`・`[workspace.lints]`・
#     `[workspace.lints.<ツール>.<lint>]`・CRLF の行末) → 見出しの行も、その下の行もすべて拾う表
#   名前は、英数字・`_`・`-` だけ
# - 空行(空白とタブだけの行を含む)とコメント行(字下げの後が `#`)は読み飛ばす
# - lint の表では、ちょうど `<lint> = "deny"` / `"forbid"` か `<lint> = { level = "deny" }` / `"forbid"`
#   (`, priority = <整数>` を続けてよい)のどれでもない行を拾う
# - 根の表と `[workspace]` では、ちょうど `<キー> = "<文字列>"` か `<キー> = ["<文字列>", …]`(空の配列を含む。
#   <文字列> は `"` も `\` も含まない)のどれでもない行を拾う
# - 見ない表の行は読まない
#
# 漏れの倒れる向き
# - 許す側を行の形で書く。形の外の行は、cargo が deny と読む書き方でも落ちる
# - 許す行はどれもその行で閉じて複数行の値(複数行の文字列・配列・インラインの表)を開かないので、根の表・
#   `[workspace]`・lint の表の複数行の値は開く行で落ちる。値の中の見出しの形の行で表を見失っても、そのファイルは
#   通らない
# - `workspace.lints` を決められるのは、根の表と `[workspace]`(どちらも点つきキーとインラインの表)・
#   `workspace.lints` で始まる見出しの 3 か所だけ。見ない表はこの 3 つのどれでもない
#
# 落とす側へ倒した代償と、避け方
# - 根の表と `[workspace]` の複数行の配列 → 1 行に書く
# - 根の表と `[workspace]` の文字列でも文字列の配列でもない値 → `[workspace.metadata]` へ置く
# - lint の水準の別の書き方(引用符つきキー・リテラル文字列・`=` の前後の空白・字下げ・`priority` を先に書いた表・
#   複数行のインラインの表・`[workspace.lints]` の下の点つきキー) → 上の形で書き、行末にコメントを置かない
# - CRLF の行末 → 改行を LF にする
# - 見ない表の 3 重引用符の中の、見出しの形の行 → 置かない(読み違えた見出しの下の行を拾いうる)
# - 見ない表の引用符つきの見出し(`[patch."https://…"]`・`[target.'cfg(unix)'.dependencies]`)と `[[bin]]` →
#   要るようになった回に、判定表にケースを足して許す見出しの形を足す
# - 見ない表の入れ子の配列で、続きの行が `[` で始まるもの → 1 行に書くか、続きの行を `[` で始めない
#
# 見ない形
# - メンバーと根の package の `[lints]`(メンバーが `[workspace.lints]` を受けているかは `lints-inheritance.sh`)
# - ソースの lint の水準の属性(`lint-level-attributes.sh` が落とす)
# - `.cargo/config.toml` と環境変数の rustflags(rustc の `-A` / `-W` を渡す形。isolated-clippy.sh と cargo-config-keys.sh)
# - `[profile.*]` の rustflags。nightly の `cargo-features = ["profile-rustflags"]` が要り、stable の CI では
#   cargo が manifest を読めずに落ちる
# - lint の表の `priority` の値と、lint の名前(clippy にも rustc にも無い名前でも落とさない)

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "workspace-lint-levels: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'workspace-lint-levels: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state workspace-lint-levels || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'workspace-lint-levels: %s\n' "$1" >&2
  exit 2
}

root="${1:-.}"
manifest="$root/Cargo.toml"

# lint の表の見出しの形。
lint_header_pattern='^\[workspace\.lints\.[A-Za-z0-9_-]+\]$'
# 名前だけでできた見出しの形。`[workspace]` か、見ない表か、`workspace.lints` を別の形で書いたものかは awk が見る。
plain_header_pattern='^\[[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)*\]$'
# lint の表で許す行の形。
lint_line_pattern='^[A-Za-z0-9_-]+ = ("(deny|forbid)"|\{ level = "(deny|forbid)"(, priority = -?[0-9]+)? \})$'
# `workspace.*` のキーを書ける表(根の表と `[workspace]`)で許す行の形。
workspace_key_line_pattern='^[A-Za-z0-9_-]+ = ("[^"\\]*"|\[("[^"\\]*"(, "[^"\\]*")*)?\])$'

# 許していない行を `Cargo.toml:<行>: <行の中身>` で出す awk。
# 式は環境変数 `LINT_HEADER_PATTERN` / `PLAIN_HEADER_PATTERN` / `LINT_LINE_PATTERN` / `WORKSPACE_KEY_LINE_PATTERN` で
# 受け取る(`-v` で渡すと awk がエスケープを読み替える)。今の表は `root` / `workspace` / `lint` / `ignored` / `unreadable`。
found_awk='
BEGIN {
  table = "root"
}
{
  is_blank_or_comment = ($0 ~ /^[ \t]*(#|$)/)
  if (is_blank_or_comment) {
    next
  }
  if ($0 ~ /^[ \t]*\[/) {
    table = table_of_header($0)
    if (table == "unreadable") {
      print "Cargo.toml:" FNR ": " $0
    }
    next
  }
  if (table == "ignored") {
    next
  }
  is_allowed_lint_line = (table == "lint" && $0 ~ ENVIRON["LINT_LINE_PATTERN"])
  is_workspace_key_table = (table == "root" || table == "workspace")
  is_allowed_workspace_key_line = (is_workspace_key_table && $0 ~ ENVIRON["WORKSPACE_KEY_LINE_PATTERN"])
  if (is_allowed_lint_line || is_allowed_workspace_key_line) {
    next
  }
  print "Cargo.toml:" FNR ": " $0
}

function table_of_header(header,    name, names_workspace_lints) {
  if (header ~ ENVIRON["LINT_HEADER_PATTERN"]) {
    return "lint"
  }
  if (header !~ ENVIRON["PLAIN_HEADER_PATTERN"]) {
    return "unreadable"
  }
  name = substr(header, 2, length(header) - 2)
  if (name == "workspace") {
    return "workspace"
  }
  names_workspace_lints = (name == "workspace.lints" || index(name, "workspace.lints.") == 1)
  if (names_workspace_lints) {
    return "unreadable"
  }
  return "ignored"
}
'

manifest_is_readable_file=no
[ -f "$manifest" ] && [ -r "$manifest" ] && manifest_is_readable_file=yes
if [ "$manifest_is_readable_file" = no ]; then
  exit_unavailable "$manifest を読めません"
fi

found="$(
  LINT_HEADER_PATTERN="$lint_header_pattern" PLAIN_HEADER_PATTERN="$plain_header_pattern" \
    LINT_LINE_PATTERN="$lint_line_pattern" WORKSPACE_KEY_LINE_PATTERN="$workspace_key_line_pattern" \
    LC_ALL=C awk "$found_awk" <"$manifest"
)"
scan_status=$?
if [ "$scan_status" -ne 0 ]; then
  exit_unavailable "$manifest の走査に失敗しました(終了コード $scan_status)"
fi

if [ -z "$found" ]; then
  exit 0
fi

printf '%s\n' '根の Cargo.toml に、deny / forbid 以外の lint の水準の行と、workspace の lints を行で読めない行があります(読む書き方は harness/githooks/lib/workspace-lint-levels.sh の冒頭):'
printf '%s\n' "$found"
exit 1
