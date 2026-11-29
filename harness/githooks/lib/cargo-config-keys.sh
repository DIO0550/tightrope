#!/usr/bin/env bash
#
# cargo の設定ファイル(`.cargo/config.toml` / 旧名 `.cargo/config`)に、許したキー(下の `allowed_keys`)の行・空行・
# コメント行のどれでもない行が無いかの検査。検査の cargo が外さない入口のうち、リポジトリの中の設定ファイルから入るもの
# (`isolated-clippy.sh`・`rust-checks.sh` が、このファイルが落とすと書いている形)を、キーを 1 つずつ拒むのでは
# なく、許したキーのほかをすべて落として止める。
# 検査の clippy でどの入口が塞がるかは `isolated-clippy.sh` が持つ。
#
# 使い方: bash harness/githooks/lib/cargo-config-keys.sh [<根>]   (<根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に `<ファイル>:<行>: <行の中身>` と `<パス>: シンボリックリンク` を並べ替えて出し、exit 1。
# <ファイル> と <パス> は根からのパス(`.cargo/config.toml`・`crates/a/.cargo`)。
# 検査できないときは、理由を `cargo-config-keys: <理由>` で標準エラーへ出して exit 2。理由は
# 隣の `test-file-path.sh` を読み込めない / <根> がディレクトリでない / 走査(find か awk)に失敗した、のどれか。
#
# 拾う行
# - <根> の下(`<根>/target` と `<根>/.git` の下を除く)の `.cargo/config.toml` と `.cargo/config` の行のうち、
#   次のどれでもない行
#   - 空行(空白とタブだけの行を含む)と、コメント行(字下げの後が `#`)
#   - 許した見出し: ちょうど `[<表>]` で、<表> が `allowed_keys` のどれかの表
#   - 許したキーの行: ちょうど `<キー> = true` か `<キー> = "<文字列>"`(<文字列> は `"` も `\` も含まない)で、
#     直前の見出しの表と組んだ `<表>.<キー>` が `allowed_keys` にある
#   表とキーの名前は、英数字・`_`・`-` だけ
# - 見出しの行はどれも、そこから先の表を切り替える。許していない見出し(`[[unstable]]`・`[unstable.gitoxide]` を含む)の
#   下と、ファイルの最初の見出しより前では、許したキーの名前でも拾う
# - `.cargo` と、`.cargo/config.toml` / `.cargo/config` がシンボリックリンクなら、リンク先を開かずにその場所を出す
#   (リンク先がディレクトリ・ファイル・リンク切れのどれでも同じ)
#
# 漏れの倒れる向き
# - 許す側を一覧(`allowed_keys`)と行の形 2 つ(見出し・キーの行)で書く。一覧に無いキー・cargo の知らない表と、
#   許した形と 1 字でも違う書き方(根の点つきキー・引用符つきキー・見出しの中の空白・行末のコメント・リテラル文字列・
#   エスケープ・`=` の前後の空白・字下げ・CRLF の行末)は、cargo が許したキーと読む書き方でも落ちる。
#   一覧を空にすれば、空行とコメント行のほかはすべて落ちる
# - コメント行を読み飛ばしても漏れない。許した行(見出し・キーの行)はどれもその行で閉じて複数行の値(複数行の文字列・
#   配列・インラインの表)を開かないので、複数行の値は必ず許していない行が開き、そのファイルは落ちる。複数行の値の
#   途中にある `#` で始まる行はコメントではないが、読み飛ばしてもファイルは通らない
# - `.cargo` と設定ファイルのリンクは、リンク先を開かずに落とす。開くと根の外のファイルの行を出しうるうえ、リンク先が
#   FIFO なら読み終わらない
#
# 落とす側へ倒した代償と、避け方
# - 許していないキー(lint と関係の無い rustflags・`[alias]`・`[profile.*]` など) → 手元の `$CARGO_HOME/config.toml` に
#   置く。リポジトリに置くなら、`allowed_keys` の上に書いた条件を満たすキーだけを `allowed_keys` に足す
# - 許したキーの別の書き方(上の「漏れの倒れる向き」) → `[<表>]` の見出しの下に `<キー> = <値>` の形で書き、
#   行末にコメントを置かない
# - CRLF の行末 → 改行を LF にする。checkout で CRLF に変わるなら、`.gitattributes` で設定ファイルに `text eol=lf` を
#   付けるか、`core.autocrlf` を `false` か `input` にする
# - crate の下の設定ファイル(`crates/a/.cargo/config.toml`)と、git が追跡していない設定ファイル → 1 つ目と同じ
# - `.cargo` がファイルへのリンク・リンク切れのリンク → リンクをやめ、`.cargo` をディレクトリとして置く
# - 設定ファイルのリンク(リンク先が根の中のファイルでも) → リンクをやめ、ファイルとして置く
#
# 見ない形
# - `<根>/target` と `<根>/.git` の下の設定ファイル(commit したものも見ない。`<根>/target` は判定表が cargo を走らせる
#   `target/cases.*` の親でもある)
# - <根> より上の階層の設定ファイル・`$CARGO_HOME/config.toml`・`--config` の引数・
#   `.cargo` の外の名前の設定ファイル(`config.toml`・`.cargo/mutants.toml`)・`.cargo` 以外の名前の
#   ディレクトリへのシンボリックリンクの下(`find` は辿らない)
# - ファイルでもシンボリックリンクでもない `.cargo/config.toml` / `.cargo/config`(FIFO・ディレクトリ)
# - 許したキーの値(`global-min-publish-age = "0 days"` で cooldown を切る形・`incompatible-publish-age = "allow"` で
#   期間内の版を許す形)
# - このうち検査の clippy で効くものと効かないものは `isolated-clippy.sh` が持つ

set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'cargo-config-keys: %s\n' "$1" >&2
  exit 2
}

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"

root="${1:-.}"

# 許したキー。1 行 `<表>.<キー>` で、表は 1 段。
# 足すのは、検査を走らせる cargo の振る舞い(lint・ラッパ・起動するコマンド・target の場所・環境変数)を変えないキーだけ。
# 値の形(`true` と、`"` も `\` も含まない文字列)を広げるときも、その行で閉じる形だけを足す。閉じない形を足すなら、
# コメント行を読み飛ばすのもやめる(上の「漏れの倒れる向き」が崩れる)。
allowed_keys="$(cat <<'allowed_keys'
unstable.min-publish-age
registry.global-min-publish-age
resolver.incompatible-publish-age
allowed_keys
)"

# 許した見出しの形。表の名前が `allowed_keys` にあるかは awk が見る。
header_pattern='^\[[A-Za-z0-9_-]+\]$'
# 許したキーの行の形。`<表>.<キー>` が `allowed_keys` にあるかは awk が見る。
key_line_pattern='^[A-Za-z0-9_-]+ = (true|"[^"\\]*")$'

# 許したキーの行・空行・コメント行のどれでもない行を `<根からのパス>:<行>: <行の中身>` で出す awk。
# 一覧と式は環境変数 `ALLOWED_KEYS` / `HEADER_PATTERN` / `KEY_LINE_PATTERN` で受け取る(`-v` で渡すと awk が
# エスケープを読み替える)。今の表はファイルの頭(`FNR == 1`)と見出しの行で空に戻す。
found_awk='
BEGIN {
  count = split(ENVIRON["ALLOWED_KEYS"], keys, "\n")
  for (i = 1; i <= count; i++) {
    if (keys[i] == "") {
      continue
    }
    allowed_key[keys[i]] = 1
    table_name = keys[i]
    sub(/\.[^.]*$/, "", table_name)
    allowed_table[table_name] = 1
  }
}
FNR == 1 {
  table = ""
}
{
  is_blank_or_comment = ($0 ~ /^[ \t]*(#|$)/)
  if (is_blank_or_comment) {
    next
  }
  is_allowed_header = 0
  if ($0 ~ /^[ \t]*\[/) {
    table = ""
    table_name = substr($0, 2, length($0) - 2)
    is_allowed_header = ($0 ~ ENVIRON["HEADER_PATTERN"] && (table_name in allowed_table))
  }
  if (is_allowed_header) {
    table = table_name
    next
  }
  key = $0
  sub(/ = .*$/, "", key)
  is_allowed_key_line = ($0 ~ ENVIRON["KEY_LINE_PATTERN"] && ((table "." key) in allowed_key))
  if (is_allowed_key_line) {
    next
  }
  print relative_path_of(FILENAME) ":" FNR ": " $0
}
'

# 引数に受けたシンボリックリンク(`.cargo` と設定ファイル)を `<根からのパス>: シンボリックリンク` で出す awk。
# BEGIN だけなので、リンク先を開かない。
symlink_awk='
BEGIN {
  for (i = 1; i < ARGC; i++) {
    print relative_path_of(ARGV[i]) ": シンボリックリンク"
  }
}
'

if [ ! -d "$root" ]; then
  exit_unavailable "$root はディレクトリではありません"
fi

found="$(
  export ALLOWED_KEYS="$allowed_keys" HEADER_PATTERN="$header_pattern" KEY_LINE_PATTERN="$key_line_pattern" LC_ALL=C
  CDPATH= cd -- "$root" &&
    find . \( -path ./target -o -path ./.git \) -prune -o \
      -type l \( -name .cargo -o -path '*/.cargo/config' -o -path '*/.cargo/config.toml' \) \
      -exec awk "$test_file_path_awk$symlink_awk" {} + -o \
      -type f \( -path '*/.cargo/config' -o -path '*/.cargo/config.toml' \) \
      -exec awk "$test_file_path_awk$found_awk" {} +
)"
scan_status=$?
if [ "$scan_status" -ne 0 ]; then
  exit_unavailable "$root の走査に失敗しました(終了コード $scan_status)"
fi

if [ -z "$found" ]; then
  exit 0
fi

printf '%s\n' 'cargo の設定に、許したキーの行・空行・コメント行のどれでもない行と、シンボリックリンクの .cargo と設定ファイルがあります(許したキーは harness/githooks/lib/cargo-config-keys.sh の allowed_keys):'
printf '%s\n' "$found" | LC_ALL=C sort
exit 1
