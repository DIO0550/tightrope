#!/usr/bin/env bash
#
# workspace のメンバーの crate が、根の `[workspace.lints]` を `[lints]` の下の `workspace = true` で受けているかの検査。
#
# 使い方: bash harness/githooks/lib/lints-inheritance.sh [<workspace の根>]   (<workspace の根> の既定は .)
# 受けていない crate が無ければ何も出さずに exit 0。
# あれば、見出しの下に受けていない crate の package の名前を 1 行ずつ出して exit 1。
#
# メンバーは `<workspace の根>/Cargo.toml` を渡した `cargo metadata --no-deps` で数え(`crates/` の外のメンバーも
# 照らす)、各メンバーの Cargo.toml を 1 行ずつ読む。
#
# 「受けている」と読む書き方は 1 つだけ。見出しの行 `[lints]` の後、次の見出しの行(行頭の空白の後が `[` の行)までに
# `workspace = true` の行があること。見出しの行は行頭・括弧の内側・`]` の後に、`workspace = true` の行は行頭・
# `=` の前後・行末に空白かタブがあってよく、どちらの行も行末に `#` からのコメントがあってよい。
#
# それ以外の書き方は、cargo が受けても「受けていない」と読んで落とす(読み方の漏れを落とす側に倒す)。
# - 点つきキー(`lints.workspace = true`)・インラインの表(`lints = { workspace = true }`)
# - 引用符つきの見出し(`["lints"]`)・引用符つきのキー(`"workspace" = true`)
# - 改行が CRLF の行
#
# 検査できなかったとき(cargo metadata からメンバーを読めない(理由は隣の cargo-metadata.sh の冒頭と関数の doc) /
# cargo metadata から作ったメンバーの行を 1 つも読めない / メンバーの Cargo.toml を読めない /
# メンバーの Cargo.toml に 3 重引用符(`"""` / `'''`)がある / 隣の cargo-metadata.sh を読み込めない /
# 既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む))は、理由を標準エラーへ出して exit 2。
# 3 重引用符の文字列は複数の行にまたがり、中の行を見出しやキーと区別して読めないので、受けているとも
# 受けていないとも言わない。
# メンバーの Cargo.toml のパスは、jq で `\`・タブ・改行を `\\`・`\t`・`\n` に逃がして受け取り、`printf '%b'` で戻してから
# 読むので、パス(根の名前を含む)にタブ・改行・CR・`\`・`%` があっても、書いたとおりのパスで読む。
# 複数行のインラインの表の中の `workspace = true` は「受けている」と読んでしまうが、cargo が
# `invalid type: boolean` で落とすので、cargo metadata が落ちたとして exit 2 になる。
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "lints-inheritance: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { echo "lints-inheritance: $here/inherited-shell-state.sh を読み込めません" >&2; exit 2; }
reset_inherited_shell_state lints-inheritance || exit 2
set -uo pipefail
source "$here/cargo-metadata.sh" || {
  echo 'lints-inheritance: 隣の cargo-metadata.sh を読み込めません' >&2
  exit 2
}

root="${1:-.}"

heading='[lints] の下に workspace = true と書いていない crate があります(読む書き方は harness/githooks/lib/lints-inheritance.sh の冒頭)'

# 空白とタブ。`[[:space:]]` は CR にも当たり CRLF の行を通すので使わない。
blank=$'[ \t]*'
# 行末のコメント。CR を含む行には当たらない。
comment=$'(#[^\r]*)?'
section_pattern="^${blank}\\["
lints_section_pattern="^${blank}\\[${blank}lints${blank}\\]${blank}${comment}\$"
inheriting_line_pattern="^${blank}workspace${blank}=${blank}true${blank}${comment}\$"
triple_quoted_pattern="(\"\"\"|''')"

# Cargo.toml が `[lints]` の下の `workspace = true` で受けているかを、`inherits`(受けている)/ `missing`(受けていない)/
# `triple_quoted`(3 重引用符があり読めない)で出す。
#
# $1 Cargo.toml のパス
inheritance_of() {
  local line section=other inherited=no
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ "$line" =~ $triple_quoted_pattern ]]; then
      echo triple_quoted
      return 0
    fi
    if [[ "$line" =~ $lints_section_pattern ]]; then
      section=lints
      continue
    fi
    if [[ "$line" =~ $section_pattern ]]; then
      section=other
      continue
    fi
    [ "$section" = lints ] || continue
    [[ "$line" =~ $inheriting_line_pattern ]] && inherited=yes
  done <"$1"

  if [ "$inherited" = yes ]; then
    echo inherits
    return 0
  fi
  echo missing
}

metadata="$(cargo_metadata_of "$root" lints-inheritance)" || exit 2

# 1 行 1 件で、`<package の名前><TAB><Cargo.toml のパス>` の行を出す。どちらの値も `\`・タブ・改行を `\\`・`\t`・`\n` に
# 逃がす(`\` の綴りはこの 3 つだけを出す)。
member_lines="$(workspace_member_lines_of "$root" lints-inheritance '
  def escaped_field: gsub("\\\\"; "\\\\") | gsub("\t"; "\\t") | gsub("\n"; "\\n");
  workspace_member_packages[] | [.name, .manifest_path] | map(escaped_field) | join("\t")
' <<<"$metadata")" || exit 2

missing=()
read_member=no
while IFS=$'\t' read -r name escaped_manifest; do
  printf -v manifest '%b' "$escaped_manifest"
  read_member=yes
  manifest_readable=no
  [ -f "$manifest" ] && [ -r "$manifest" ] && manifest_readable=yes
  if [ "$manifest_readable" = no ]; then
    printf 'lints-inheritance: %s の Cargo.toml(%s)を読めません\n' "$name" "$manifest" >&2
    exit 2
  fi

  # 知らない答えは「受けていない」へ倒す。
  case "$(inheritance_of "$manifest")" in
    inherits) continue ;;
    triple_quoted)
      printf 'lints-inheritance: %s の Cargo.toml(%s)に 3 重引用符の文字列があり、行で読めません\n' "$name" "$manifest" >&2
      exit 2
      ;;
  esac
  missing+=("$name")
done <<<"$member_lines"
if [ "$read_member" = no ]; then
  printf 'lints-inheritance: %s/Cargo.toml の cargo metadata から作ったメンバーの行を 1 つも読めません\n' "$root" >&2
  exit 2
fi

if [ "${#missing[@]}" -eq 0 ]; then
  exit 0
fi

echo "$heading"
printf '%s\n' "${missing[@]}"
exit 1
