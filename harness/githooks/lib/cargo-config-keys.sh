#!/usr/bin/env bash
#
# cargo の設定ファイル(`.cargo/config.toml` / 旧名 `.cargo/config`)に、許したキーと値(下の `allowed_keys`)の行・空行・
# コメント行のどれでもない行が無いかの検査。検査の cargo が外さない入口のうち、リポジトリの中の設定ファイルから入るもの
# (`isolated-clippy.sh`・`rust-checks.sh` が、このファイルが落とすと書いている形)を、キーを 1 つずつ拒むのでは
# なく、許したキーのほかをすべて落として止める。許したキー(cooldown の 3 つ)も、許した値のほかを落とし、cooldown を
# 切る・弱める値を止める。
# 検査の clippy でどの入口が塞がるかは `isolated-clippy.sh` が持つ。
#
# 使い方: bash harness/githooks/lib/cargo-config-keys.sh [<根>]   (<根> の既定は .)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に `<ファイル>:<行>: <理由>` と `<パス>: シンボリックリンク` を並べ替えて出し、exit 1。
# <ファイル> と <パス> は根からのパス(`.cargo/config.toml`・`crates/a/.cargo`)。拾った行の中身は出さない。
# <理由> は決まった 2 つの文だけで、直す先(値か、キーの置き場所と書き方か)で分ける。
# - 許した見出しの下で、行の頭から最初の ` = ` までがキーの名前で、その表と組んだ `<表>.<キー>` が `allowed_keys` に
#   ある行(値の形は問わない) → `<表>.<キー> の値が許す値に当たらない`
# - それ以外の拾った行(字下げ・`=` の前の空白・` = ` の無い行を含む) → `許した見出しとキーの行のどれでもない`
# 中身を出さない基準: 読むファイルが、ツールが資格情報を読む置き場なら、git が追跡しているかにかかわらず、そのファイル
# から写した字を診断に出さない。cargo は設定ファイルから `registries.<名前>.token` や `http.proxy` を読み、この検査は
# git を使わず作業ツリーを `find` で読むので、追跡していないファイルも commit 前の変更も読む。
# 検査できないときは、理由を `cargo-config-keys: <理由>` で標準エラーへ出して exit 2。理由は
# 隣の `root-directory.sh` か `test-file-path.sh` を読み込めない / 許したキーと値の表 `allowed_keys` を読めない /
# <根> がディレクトリでない / 走査(find・sh・awk)に失敗した /
# 既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)、のどれか。
#
# 拾う行
# - <根> の下(`<根>/target` と `<根>/.git` の下を除く)の `.cargo/config.toml` と `.cargo/config` の行のうち、
#   次のどれでもない行
#   - 空行(空白とタブだけの行を含む)と、コメント行(字下げの後が `#`)
#   - 許した見出し: ちょうど `[<表>]` で、<表> が `allowed_keys` のどれかの表
#   - 許したキーの行: ちょうど `<キー> = true` か `<キー> = "<文字列>"`(<文字列> は `"` も `\` も含まない)で、
#     直前の見出しの表と組んだ `<表>.<キー>` が `allowed_keys` にあり、`=` の右がその行の許す値に当たる
#   表とキーの名前は、英数字・`_`・`-` だけ
# - 許す値に当たる: 許す値が `"<日数> days"`(<日数> は 0 で始まらない数字の並び)なら、値も同じ形で、日数の桁数が
#   `max_days_digits`(上限)以下で、日数を数として比べて許す値の日数(下限)以上。それ以外の許す値なら、許す値と
#   ちょうど同じ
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
# - 拾った行から写して出す字は、`allowed_keys` の綴りと一字違わず同じ `<表>.<キー>` だけ。<理由> の境目を間違えても
#   2 つの文のどちらかに倒れるだけで、一覧を空にすれば 1 字も写さない
# - 許したキーの値も、許す側を `allowed_keys` の 2 列目で書く。2 列目を欠いた行とキーの行の形に無い値は、どの値も
#   許さない側へ倒れる。days 以外の単位と 0 で始まる日数は、cargo が下限以上と読む書き方(`"336 hours"`・
#   `"014 days"`)でも落ちる
# - 桁数が上限を超える日数は、cargo が期間として読む値でも落ちる。cargo は日数を秒に直すときに桁があふれ、
#   `"144115188075855872 days"` は cooldown を 0 に、`"213503982334602 days"` は 17 時間にする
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
# - 下限以上の期間の別の書き方(days 以外の単位・0 で始まる日数) → `"<日数> days"` の形で書く
# - 桁数が上限を超える期間 → 桁数を `max_days_digits` 以内にして書く
# - 期間を下限より縮める → `allowed_keys` の下限も同じ差分で下げる
# - 期間内の版を緊急で取り込む → 設定ファイルを書き換えず、`--config` の引数で渡す(手順は `harness/deps/README.md`
#   「前提として引き受けること」)
# - CRLF の行末 → 改行を LF にする。checkout で CRLF に変わるなら、`.gitattributes` で設定ファイルに `text eol=lf` を
#   付けるか、`core.autocrlf` を `false` か `input` にする
# - crate の下の設定ファイル(`crates/a/.cargo/config.toml`)と、git が追跡していない設定ファイル → 1 つ目と同じ
# - `.cargo` がファイルへのリンク・リンク切れのリンク → リンクをやめ、`.cargo` をディレクトリとして置く
# - 設定ファイルのリンク(リンク先が根の中のファイルでも) → リンクをやめ、ファイルとして置く
#
# 見ない形
# - `<根>/target` と `<根>/.git` の下の設定ファイル(commit したものも見ない。`files-by-name.sh` と同じ範囲で、範囲を決め直す
#   ときは 2 つをまとめて直す。`<根>/target` は、cargo を走らせる判定表が `make_crate_workdir` で使い捨てのクレートを置く
#   `target/cases.*` の親でもある)
# - <根> より上の階層の設定ファイル・`$CARGO_HOME/config.toml`・`--config` の引数・
#   `.cargo` の外の名前の設定ファイル(`config.toml`・`.cargo/mutants.toml`)・`.cargo` 以外の名前の
#   ディレクトリへのシンボリックリンクの下(`find` は辿らない)
# - ファイルでもシンボリックリンクでもない `.cargo/config.toml` / `.cargo/config`(FIFO・ディレクトリ)
# - 許したキーの行を消して cargo の既定に戻す形
# - このうち検査の clippy で効くものと効かないものは `isolated-clippy.sh` が持つ

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "cargo-config-keys: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'cargo-config-keys: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state cargo-config-keys || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'cargo-config-keys: %s\n' "$1" >&2
  exit 2
}

. "$here/root-directory.sh" || exit_unavailable "$here/root-directory.sh を読み込めません"
. "$here/test-file-path.sh" || exit_unavailable "$here/test-file-path.sh を読み込めません"

root="${1:-.}"

# 許したキーと値。1 行 `<表>.<キー> <許す値>` で、表は 1 段。<許す値> は `=` の右に書く形のまま(引用符も含む)で、
# どの値に当たるかは上の「拾う行」。
# 足すのは、検査を走らせる cargo の振る舞い(lint・ラッパ・起動するコマンド・target の場所・環境変数)を変えないキーだけ。
# 値の形(`true` と、`"` も `\` も含まない文字列)を広げるときも、その行で閉じる形だけを足す。閉じない形を足すなら、
# コメント行を読み飛ばすのもやめる(上の「漏れの倒れる向き」が崩れる)。
allowed_keys="$(cat <<'allowed_keys'
unstable.min-publish-age true
registry.global-min-publish-age "14 days"
resolver.incompatible-publish-age "deny"
allowed_keys
)" || exit_unavailable '許したキーと値の表 allowed_keys を読めません'

# `"<日数> days"` の値で許す日数の桁数の上限。どの値に当たるかは上の「拾う行」。判定表がこの `max_days_digits=<数>` の
# 行から読む。
max_days_digits=5

# 許した見出しの形。表の名前が `allowed_keys` にあるかは awk が見る。
header_pattern='^\[[A-Za-z0-9_-]+\]$'
# 許したキーの行の形。`<表>.<キー>` が `allowed_keys` にあるかと、値が許す値に当たるかは awk が見る。
key_line_pattern='^[A-Za-z0-9_-]+ = (true|"[^"\\]*")$'

# 許したキーと値の行・空行・コメント行のどれでもない行を `<根からのパス>:<行>: <理由>` で出す awk。<理由> と、行から
# 写して出す字は冒頭のとおり。
# 一覧・上限・式は環境変数 `ALLOWED_KEYS` / `MAX_DAYS_DIGITS` / `HEADER_PATTERN` / `KEY_LINE_PATTERN` で受け取る
# (`-v` で渡すと awk がエスケープを読み替える)。今の表はファイルの頭(`FNR == 1`)と見出しの行で空に戻す。
found_awk='
function is_allowed_value(listed, value,    days_pattern, days) {
  days_pattern = "^\"[1-9][0-9]* days\"$"
  if (listed !~ days_pattern) {
    return (value == listed)
  }
  if (value !~ days_pattern) {
    return 0
  }
  days = substr(value, 2)
  sub(/ days"$/, "", days)
  if (length(days) > ENVIRON["MAX_DAYS_DIGITS"] + 0) {
    return 0
  }
  return (days + 0) >= (substr(listed, 2) + 0)
}
BEGIN {
  count = split(ENVIRON["ALLOWED_KEYS"], keys, "\n")
  for (i = 1; i <= count; i++) {
    if (keys[i] == "") {
      continue
    }
    listed_key = keys[i]
    sub(/ .*$/, "", listed_key)
    listed_value[listed_key] = substr(keys[i], length(listed_key) + 2)
    table_name = listed_key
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
  has_spaced_equals = sub(/ = .*$/, "", key)
  value = substr($0, length(key) + 4)
  qualified_key = table "." key
  assigns_listed_key = (has_spaced_equals && (qualified_key in listed_value))
  is_allowed_key_line = (assigns_listed_key && $0 ~ ENVIRON["KEY_LINE_PATTERN"] && is_allowed_value(listed_value[qualified_key], value))
  if (is_allowed_key_line) {
    next
  }
  if (assigns_listed_key) {
    reason = qualified_key " の値が許す値に当たらない"
  } else {
    reason = "許した見出しとキーの行のどれでもない"
  }
  print relative_path_of(FILENAME) ":" FNR ": " reason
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

# awk のプログラムは環境変数で渡す。find の引数に置くと、プログラムが `{}` を含むときに、`{}` を 2 つ以上持つ
# `-exec … {} +` として find が失敗する。
found="$(
  export ALLOWED_KEYS="$allowed_keys" MAX_DAYS_DIGITS="$max_days_digits" HEADER_PATTERN="$header_pattern" \
    KEY_LINE_PATTERN="$key_line_pattern" LC_ALL=C \
    SYMLINK_PROGRAM="$test_file_path_awk$symlink_awk" FOUND_PROGRAM="$test_file_path_awk$found_awk"
  with_root_as_cwd "$root" find . \( -path ./target -o -path ./.git \) -prune -o \
    -type l \( -name .cargo -o -path '*/.cargo/config' -o -path '*/.cargo/config.toml' \) \
    -exec sh -c 'exec awk "$SYMLINK_PROGRAM" "$@"' sh {} + -o \
    -type f \( -path '*/.cargo/config' -o -path '*/.cargo/config.toml' \) \
    -exec sh -c 'exec awk "$FOUND_PROGRAM" "$@"' sh {} +
)"
scan_status=$?
if [ "$scan_status" -ne 0 ]; then
  exit_unavailable "$root の走査に失敗しました(終了コード $scan_status)"
fi

if [ -z "$found" ]; then
  exit 0
fi

printf '%s\n' 'cargo の設定に、許したキーと値の行・空行・コメント行のどれでもない行と、シンボリックリンクの .cargo と設定ファイルがあります(許したキーと値は harness/githooks/lib/cargo-config-keys.sh の allowed_keys):'
printf '%s\n' "$found" | LC_ALL=C sort
exit 1
