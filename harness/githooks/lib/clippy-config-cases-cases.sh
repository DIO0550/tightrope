#!/usr/bin/env bash
#
# `clippy-config-cases.sh` の判定表の判定表。次を確かめる。
#   件数を数える補助(awk・`grep -c`)が件数を確かめられないとき、T4・T5・T7 が件数を `なし` と読まないか
#   wc が件数を空白で詰めて出すとき、T4・T7 が本来の答えと読めるか
#   根の clippy.toml の設定行と照らし合わせられない(根を読む grep が落ちる・根の clippy.toml が無い・crate の設定ファイルを
#   読む grep が落ちる・照らし合わせの `grep -c` が落ちる)とき、T3 が `写してある` と読まないか。照らし合わせられるときは、
#   設定行をすべて含む crate を `写してある`、1 行欠いた crate・設定行の無い crate・根の設定行の末尾を 1 文字欠いた行を
#   持つ crate を `写し漏れ`、根に設定行が無ければ `写してある` と読むか
#   禁止の一覧と probe の表の項目を照らし合わせられない(comm が落ちる・余分を出す comm だけ・欠けを出す comm だけが落ちる・
#   食い違いに印を付ける sed が落ちる・両側の項目を並べる sort が落ちる・probe の表の項目を並べる sort だけ・禁止の一覧の
#   項目を並べる sort だけが落ちる・domain の禁止の一覧を読む awk が落ちる)とき、T10 が `一致`・`食い違う` と読まないか
#   (余分を出した後に欠けを出す comm が落ちたときも含む)。照らし合わせられるときは、禁止の一覧が probe の表の項目を
#   1 つ欠いた domain・probe の表に無い項目を 1 つ持つ domain を `食い違う` と読むか
#   食い違うと読んだ domain の T10 の詳細の行に、禁止の一覧が欠いた項目を `欠け`、probe の表に無い項目を `余分` の印で出すか
#   見出しの一覧を作れないとき、ケースを報告せずに 1 で終わるか
# あわせて、落ちる grep を置く補助(`cases-fixtures.sh`)が置いたものが、`-c` を受けたときに出すものと終了コード、
# `-c` を含まない引数を本物の grep に渡すかを確かめる。
#
# 使い方: bash harness/githooks/lib/clippy-config-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `harness/githooks/lib/clippy-config-cases.sh`・`.claude/hooks/lib/cases-report.sh`・
# `.claude/hooks/lib/cases-fixtures.sh`・根の Cargo.toml / Cargo.lock / clippy.toml・crates/*/Cargo.toml と、crates/*/ の
# clippy の設定ファイル(.clippy.toml・clippy.toml のうちあるもの)を元と同じ相対パスで写し、
# `harness/githooks/lib/rust-checks.sh` の代わりに、clippy を走らせずに次の 3 組の見出しを一度に出して終了コード 0 で
# 終わる偽物を置く。どの crate で走らせても同じものを出す。
#   clippy.toml を指す警告(T4 が数える)
#   src/lib.rs を指す `error[E0425]`(T5 が数える)
#   crates/infrastructure/src/probe_00.rs を指す禁止の見出し(I/O を持ってよい crate の T7 が数える)
# 写しは 7 つで、写したものに次の手を加える。crate の設定ファイルは、`clippy-config-cases.sh` と同じ順(.clippy.toml、
# clippy.toml)で元の crate にあるもののうち最初のもの(`crate_config_path_of`)を選び、写しの同じ名前のファイルへ書く。
#   基本の写し                         presentation の設定ファイルから根の設定行 `allow-expect-in-tests = true` を抜く
#   根の clippy.toml が無い写し         根の clippy.toml を消す
#   根の clippy.toml に設定行が無い写し  根の clippy.toml をコメント 1 行と空行 1 行だけにする
#   domain の設定行が無い写し           domain の設定ファイルをコメント 1 行と空行 1 行だけにする
#   domain の設定行の末尾が欠けた写し    domain の設定ファイルの設定行 `allow-expect-in-tests = true` を
#                                      `allow-expect-in-tests = tru` にする
#   domain の禁止の一覧が 1 項目欠けた写し domain の設定ファイルから禁止の一覧の項目の行 `  "std::fs::read",` を抜く
#   domain の禁止の一覧に余分がある写し  domain の設定ファイルの禁止の一覧の項目の行 `  "std::fs::read",` の後ろに、probe の
#                                      表に無い項目の行 `  "std::fs::read_extra_probe",` を足す
# 写しの `clippy-config-cases.sh` を、表の 3 列目の組ごとに、その組の写しで、その組の偽のプログラムの置き場を PATH の先頭に
# 足して 1 回だけ走らせる(標準エラーは捨てる)。置き場は一時ディレクトリの下に組ごとに分ける(置く補助は置き場の下の
# 決まった名前のディレクトリに置くので、同じ置き場に同じプログラムを置くと、後に置いたものが先のものを上書きする)。
#   awk が落ちる                     基本の写し。空白で区切った引数の並びに `-F` を含むなら読めなかったと言って 2 で終わる awk
#                                    (`failing_program_path_prefix`。置き場は一時ディレクトリ。見出しの一覧を作る `-F` の
#                                    無い awk は本物に渡る)
#   grep -c が件数 0 で落ちる         基本の写し。空白で区切った引数の並びに `-c` を含むなら `0` を出して 2 で終わる grep
#                                    (`zero_count_failing_program_path_prefix`。置き場は一時ディレクトリ)
#   wc が件数を空白で詰める           基本の写し。本物の wc の件数の行の前に空白を詰めて 8 文字にして出す wc(置き場は
#                                    一時ディレクトリ)
#                                    K1・K2 はこの組を借りる(grep -c の組では照らし合わせを確かめられず K2 が `確かめられない` になる)
#   根の設定行を読む grep が落ちる     基本の写し。空白で区切った引数の並びに `-vE` を含むなら読めなかったと言って 2 で終わる
#                                    grep(`failing_program_path_prefix`。置き場は一時ディレクトリの下の `root-settings/`)。
#                                    写しで `-vE` を受ける grep は clippy.toml の設定行を読むものだけで、T3 は根を先に読む
#   domain の設定行を読む grep が落ちる 基本の写し。空白で区切った引数の並びに写しの domain の設定ファイルの絶対パス
#                                    (`pwd -P` で解決したもの)を含むなら読めなかったと言って 2 で終わる grep
#                                    (`failing_program_path_prefix`。置き場は一時ディレクトリの下の `crate-settings/`)。
#                                    写しでそのパスを受ける grep は、T3 が domain の設定行を読むものだけ
#   見出しの一覧を作る awk が落ちる    基本の写し。最後の引数が通常のファイルで、その中に `--> ` を含む行があるなら
#                                    読めなかったと言って 2 で終わる awk(`clippy_output_failing_awk_path_prefix`。置き場は
#                                    一時ディレクトリ)。写しの awk はどれも最後の引数に読むファイルを受け、そのうち
#                                    `--> ` を含む行を持つ clippy の出力を読むのは `headings_of` の awk だけ(ほかの awk が
#                                    読む見出しの一覧と clippy.toml には `--> ` を含む行が無い)
#   根の clippy.toml が無い           根の clippy.toml が無い写し。偽のプログラムを置かない
#   根の clippy.toml に設定行が無い    根の clippy.toml に設定行が無い写し。偽のプログラムを置かない
#   domain の設定行が無い              domain の設定行が無い写し。偽のプログラムを置かない
#   domain の設定行の末尾が欠けた       domain の設定行の末尾が欠けた写し。偽のプログラムを置かない
#   domain の禁止の一覧が 1 項目欠けた   domain の禁止の一覧が 1 項目欠けた写し。偽のプログラムを置かない
#   domain の禁止の一覧に余分がある      domain の禁止の一覧に余分がある写し。偽のプログラムを置かない
#   comm が落ちる                      domain の禁止の一覧が 1 項目欠けた写し。どの引数でも読めなかったと言って 2 で終わる comm
#                                    (`failing_program_path_prefix`。置き場は一時ディレクトリ)
#   余分を出す comm が落ちる            domain の禁止の一覧が 1 項目欠けた写し。空白で区切った引数の並びに `-23` を含むなら
#                                    読めなかったと言って 2 で終わる comm(`failing_program_path_prefix`。置き場は一時
#                                    ディレクトリの下の `extra-items/`)
#   欠けを出す comm が落ちる            domain の禁止の一覧が 1 項目欠けた写し。空白で区切った引数の並びに `-13` を含むなら
#                                    読めなかったと言って 2 で終わる comm(`failing_program_path_prefix`。置き場は一時
#                                    ディレクトリの下の `missing-items/`)
#   sed が落ちる                       domain の禁止の一覧が 1 項目欠けた写し。どの引数でも読めなかったと言って 2 で終わる sed
#                                    (`failing_program_path_prefix`。置き場は一時ディレクトリ)
#   両側の項目を並べる sort が落ちる     domain の禁止の一覧が 1 項目欠けた写し。標準入力に `std::fs::write` だけの行があれば
#                                    読めなかったと言って 2 で終わる sort(`line_failing_sort_path_prefix`。置き場は一時
#                                    ディレクトリの下の `both-listings/`)。写しの domain の禁止の一覧と probe の表の両方が
#                                    その項目を持つ
#   probe の表の項目を並べる sort が落ちる domain の禁止の一覧が 1 項目欠けた写し。標準入力に `std::fs::read` だけの行があれば
#                                    読めなかったと言って 2 で終わる sort(`line_failing_sort_path_prefix`。置き場は一時
#                                    ディレクトリの下の `probe-listing/`)。写しの domain の禁止の一覧はその項目を欠くので、
#                                    domain の T10 では probe の表の項目を並べる sort だけが落ちる
#   domain の禁止の一覧を読む awk が落ちる domain の禁止の一覧が 1 項目欠けた写し。空白で区切った引数の並びに写しの domain の
#                                    設定ファイルの絶対パス(`pwd -P` で解決したもの)を含むなら読めなかったと言って 2 で
#                                    終わる awk(`failing_program_path_prefix`。置き場は一時ディレクトリの下の `crate-listing/`)
#   余分のある domain で欠けを出す comm が落ちる domain の禁止の一覧に余分がある写し。空白で区切った引数の並びに `-13` を
#                                    含むなら読めなかったと言って 2 で終わる comm(`failing_program_path_prefix`。置き場は
#                                    一時ディレクトリの下の `extra-listing-missing-items/`)。余分を出す comm は本物に渡るので、
#                                    domain の T10 は余分を出した後に欠けを出す comm で落ちる
#   禁止の一覧にだけある項目を並べる sort が落ちる domain の禁止の一覧に余分がある写し。標準入力に `std::fs::read_extra_probe`
#                                    だけの行があれば読めなかったと言って 2 で終わる sort(`line_failing_sort_path_prefix`。
#                                    置き場は一時ディレクトリの下の `crate-only-listing/`)。写しの domain の禁止の一覧だけが
#                                    その項目を持つので、domain の T10 では禁止の一覧の項目を並べる sort だけが落ちる
# comm から下の 9 組の偽物を受ける呼び出しのうち、答えに効くのは T10 の照らし合わせ(`listing_differences_of`)だけ。
# 写しで comm を呼ぶのはそこだけ。sed は T6 が落ちたときの詳細と T10 が `食い違う` のときの詳細でも呼ぶが、偽の
# rust-checks.sh は 0 で終わるので T6 は落ちず、T10 の詳細は T10 を報告した後に出る。sort は T6 が落ちたときの詳細と
# `headings_of` でも呼ぶが、`headings_of` が並べる見出しの一覧の行はタブを含むので項目 1 つの行と一致しない。写しの
# domain の設定ファイルのパスを受ける awk は、T10 で禁止の一覧を読む `disallowed_items_of` だけ(ほかの awk が受けるのは
# clippy の出力と見出しの一覧)。
#
# 表(`期待|ケース名|組|対象のケース名`)の答えは、その組の写しの出力から `answer_of_case` で読んだもの。
# `見出しの一覧を作る awk が落ちる` の組だけは、答えの後ろに ` 終了コード <写しの終了コード>` を足す。
# 偽の rust-checks.sh は I/O を持たない crate の probe のファイルを指す見出しを出さないので、基本の写しはケースを報告すれば
# T1 が NG になって 1 で終わる。`該当 0 行 終了コード 1` は、ケースを 1 件も報告する前に 1 で止まったと読む
# (`該当 0 行 終了コード 0` は、止まったのに成功と読める終わり方)。
#
# 表の後の 1 件(D1)は、写しを走らせずに組んだ出力(空白でない字の直後にケース名が続く `ok` の行と、行末が空白とケース名の
# `NG` の行)を `answer_of_case` に直に渡し、`NG` の行の答えだけを読むかを見る。
#
# その後の 3 件は、`grep -c が件数 0 で落ちる` の組で置いた grep と、`failing_program_path_prefix` で `-c` を受けたら
# 落ちるように置いた grep を、PATH から引かずに置いたパスで直に走らせ、`<標準出力の行数> 行 <標準出力> 終了コード <終了コード>`
# を見る(`placed_program_result_of`)。入力は `probe` の 1 行だけのファイル。
#
# 最後の 5 件のうち L12・L13 は表の外で、表の `domain の禁止の一覧が 1 項目欠けた`・`domain の禁止の一覧に余分がある` の
# 組の写しの出力から、domain の T10 の行のすぐ後ろに続く詳細の行を `details_of_case` で読み、印と項目を照らす。
# D2〜D4 は、写しを走らせずに組んだ出力を `details_of_case` に直に渡す。D2 は対象のケースの報告の行に続く詳細だけを
# 読むか、D3 は対象のケースの報告の行が 2 行ある出力で詳細を読まずに `case_line_of` の出力を出すかを見る。D4 は、対象の
# ケースの報告の行と詳細の行に続けてパイプの容量を超える行を並べた出力を、here-string の一時ファイルを書けなくして
# (`with_unwritable_here_string`)渡し、詳細を読まずに `出力を読めない` を出すかを見る。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# crate の clippy の設定ファイルの名前。`clippy-config-cases.sh` の config_names と同じ順に並べる。
crate_config_names=(.clippy.toml clippy.toml)

# ツリーの crate の clippy の設定ファイル(crate_config_names)のうち、最初にあるもののパスを出す。無ければ何も出さずに
# 1 を返す。
#
# $1 ツリー
# $2 crate の名前
crate_config_path_of() {
  local name
  for name in "${crate_config_names[@]}"; do
    [ -f "$1/crates/$2/$name" ] || continue
    echo "$1/crates/$2/$name"
    return 0
  done
  return 1
}

# `<ツリー>` に写しの組を置く。写せなければ 1 を返す。
#
# $1 写す先のツリー
place_copy() {
  local tree="$1" manifest crate name
  mkdir -p "$tree/harness/githooks/lib" "$tree/.claude/hooks/lib" || return 1
  cp "$repo_root/harness/githooks/lib/clippy-config-cases.sh" "$tree/harness/githooks/lib/" || return 1
  cp "$repo_root/.claude/hooks/lib/cases-report.sh" "$repo_root/.claude/hooks/lib/cases-fixtures.sh" \
    "$tree/.claude/hooks/lib/" || return 1
  cp "$repo_root/Cargo.toml" "$repo_root/Cargo.lock" "$repo_root/clippy.toml" "$tree/" || return 1
  for manifest in "$repo_root"/crates/*/Cargo.toml; do
    crate="$(basename "$(dirname "$manifest")")"
    mkdir -p "$tree/crates/$crate" || return 1
    cp "$manifest" "$tree/crates/$crate/" || return 1
    for name in "${crate_config_names[@]}"; do
      [ -f "$repo_root/crates/$crate/$name" ] || continue
      cp "$repo_root/crates/$crate/$name" "$tree/crates/$crate/" || return 1
    done
  done
  place_program "$tree/harness/githooks/lib/rust-checks.sh" <<'SH'
printf '%s\n' \
  'warning: unknown field `probe`' \
  ' --> clippy.toml:1:1' \
  'error[E0425]: cannot find value `probe` in this scope' \
  ' --> src/lib.rs:1:1' \
  'error: use of a disallowed method `std::fs::read`' \
  ' --> crates/infrastructure/src/probe_00.rs:1:1'
SH
}

# 本物の wc の件数の行の前に空白を詰めて 8 文字にして出す wc を置き、PATH の先頭に足す値を出す。本物の wc が
# 見つからなければ、何も置かずに 1 を返す。
#
# $1 置き場のディレクトリ(その下の `padding-wc-bin/` に置く)
padding_wc_path_prefix() {
  local directory="$1/padding-wc-bin" real_wc
  real_wc="$(type -P wc)" || return 1
  place_program "$directory/wc" <<SH || return 1
count="\$($(printf '%q' "$real_wc") "\$@")" || exit
printf '%8s\n' "\$count"
SH
  printf '%s:' "$directory"
}

# 最後の引数が通常のファイルで、その中に `--> ` を含む行(clippy の出力の、見出しが指す位置の行)があれば読めなかったと
# 言って 2 で終わり、それ以外は本物の awk に渡す awk を置き、PATH の先頭に足す値を出す。本物の awk が見つからなければ、
# 何も置かずに 1 を返す。
#
# $1 置き場のディレクトリ(その下の `clippy-output-failing-awk-bin/` に置く)
clippy_output_failing_awk_path_prefix() {
  local directory="$1/clippy-output-failing-awk-bin" real_awk
  real_awk="$(type -P awk)" || return 1
  place_program "$directory/awk" <<SH || return 1
[ "\$#" -gt 0 ] || exec $(printf '%q' "$real_awk")
input="\${!#}"
[ -f "\$input" ] || exec $(printf '%q' "$real_awk") "\$@"
while IFS= read -r line || [ -n "\$line" ]; do
  [[ "\$line" == *'--> '* ]] || continue
  echo 'awk: cannot open' >&2
  exit 2
done <"\$input"
exec $(printf '%q' "$real_awk") "\$@"
SH
  printf '%s:' "$directory"
}

# 標準入力に渡した行と同じ行があれば読めなかったと言って 2 で終わり、それ以外は読んだ入力を本物の sort に渡す sort を置き、
# PATH の先頭に足す値を出す。読んだ入力は置き場の下の一時ファイルに書く。本物の sort が見つからなければ、何も置かずに
# 1 を返す。置く sort は並べる行を標準入力から読むので、ファイルを引数に渡す呼び出しには使えない。
#
# $1 置き場のディレクトリ(その下の `line-failing-sort-bin/` に置く)
# $2 落ちる行
line_failing_sort_path_prefix() {
  local directory="$1/line-failing-sort-bin" real_sort
  real_sort="$(type -P sort)" || return 1
  place_program "$directory/sort" <<SH || return 1
input="\$(mktemp $(printf '%q' "$directory/input.XXXXXX"))" || exit 2
cat >"\$input" || exit 2
while IFS= read -r line || [ -n "\$line" ]; do
  [ "\$line" = $(printf '%q' "$2") ] || continue
  echo 'sort: cannot read' >&2
  exit 2
done <"\$input"
exec $(printf '%q' "$real_sort") "\$@" <"\$input"
SH
  printf '%s:' "$directory"
}

# 写しの `clippy-config-cases.sh` を、渡した値を PATH の先頭に足して走らせ、標準出力を返す(標準エラーは捨てる)。
# 終了コードは写しのもの。
#
# $1 写したツリー
# $2 PATH の先頭に足す値
run_copy() {
  PATH="$2$PATH" bash "$1/harness/githooks/lib/clippy-config-cases.sh" 2>/dev/null
}

# 報告の 1 行から答えを出す。`ok` の行は 2 つ目の語、`NG` の行は `got=` の値(前後の空白を除く)。
#
# $1 報告の行
# $2 その行のケース名
answer_of_line() {
  local line="$1" target="$2" answer rest
  if [[ "$line" == "ok "* ]]; then
    read -r _ answer _ <<<"$line"
    echo "$answer"
    return 0
  fi
  rest="${line#*got=}"
  read -r answer <<<"${rest%"  $target"}"
  echo "$answer"
}

# `cases-fixtures.sh` の `case_line_of`(当てる関数は `is_report_line_of_case`)で選んだ行の答え(`answer_of_line`)を出す。
# 選べなければ `case_line_of` の出力をそのまま出す。
#
# $1 写しの `clippy-config-cases.sh` の出力
# $2 対象のケース名
answer_of_case() {
  local line
  if ! line="$(case_line_of "$1" "$2" is_report_line_of_case)"; then
    echo "$line"
    return 0
  fi
  answer_of_line "$line" "$2"
}

# `cases-fixtures.sh` の `case_line_of`(当てる関数は `is_report_line_of_case`)で対象のケースの報告の行を選び、その行に
# 続く詳細の行(行頭が 7 字の空白の行。次の行頭が 7 字の空白でない行の手前まで)を、行頭の 7 字を除いて `; ` でつないだ
# 1 行で出す。詳細の行が無ければ空の 1 行を出す。選べなければ `case_line_of` の出力をそのまま出す。
#
# $1 写しの `clippy-config-cases.sh` の出力
# $2 対象のケース名
details_of_case() {
  local detail_indent='       ' line selected inside=no details=""
  if ! selected="$(case_line_of "$1" "$2" is_report_line_of_case)"; then
    echo "$selected"
    return 0
  fi
  while IFS= read -r line; do
    if [[ "$line" != "$detail_indent"* ]]; then
      inside=no
      is_report_line_of_case "$line" "$2" && inside=yes
      continue
    fi
    [ "$inside" = yes ] || continue
    details="${details:+$details; }${line#"$detail_indent"}"
  done <<<"$1"
  printf '%s\n' "$details"
}

# 置き場に置いた偽のプログラムを、PATH から引かずに置いたパスで直に走らせ、
# `<標準出力の行数> 行 <標準出力> 終了コード <終了コード>` を出す(標準出力は `printf %q` の綴り。空なら `''`。
# 標準エラーは捨てる)。標準出力の行数を数えられないときは何も出さずに 1 を返す。
#
# $1 置き場(置く補助が返した、PATH の先頭に足す値)
# $2 プログラムの名前
# $3 以降 プログラムに渡す引数
placed_program_result_of() {
  local directory="${1%:}" program="$2" stdout_file="$work/placed-program-stdout" status lines
  "$directory/$program" "${@:3}" >"$stdout_file" 2>/dev/null
  status=$?
  lines="$(wc -l <"$stdout_file")" || return 1
  printf '%s 行 %q 終了コード %s\n' "${lines//[[:space:]]/}" "$(<"$stdout_file")" "$status"
}

presentation_config="$(crate_config_path_of "$repo_root" presentation)" || exit 1
domain_source_config="$(crate_config_path_of "$repo_root" domain)" || exit 1
domain_config_name="$(basename "$domain_source_config")" || exit 1
place_copy "$work/copy" || exit 1
grep -vxF -- 'allow-expect-in-tests = true' "$presentation_config" \
  >"$work/copy/crates/presentation/$(basename "$presentation_config")" || exit 1
place_copy "$work/no-root-config" || exit 1
rm "$work/no-root-config/clippy.toml" || exit 1
place_copy "$work/no-root-settings" || exit 1
printf '# 設定行の無い根の clippy.toml\n\n' >"$work/no-root-settings/clippy.toml" || exit 1
place_copy "$work/no-crate-settings" || exit 1
printf '# 設定行の無い domain の設定ファイル\n\n' >"$work/no-crate-settings/crates/domain/$domain_config_name" || exit 1
place_copy "$work/truncated-crate-setting" || exit 1
sed 's/^allow-expect-in-tests = true$/allow-expect-in-tests = tru/' "$domain_source_config" \
  >"$work/truncated-crate-setting/crates/domain/$domain_config_name" || exit 1
place_copy "$work/missing-listing-item" || exit 1
grep -vxF -- '  "std::fs::read",' "$domain_source_config" \
  >"$work/missing-listing-item/crates/domain/$domain_config_name" || exit 1
missing_listing_item_config="$(CDPATH= cd -- "$work/missing-listing-item/crates/domain" && pwd -P)/$domain_config_name" || exit 1
place_copy "$work/extra-listing-item" || exit 1
sed 's/^  "std::fs::read",$/&\
  "std::fs::read_extra_probe",/' "$domain_source_config" \
  >"$work/extra-listing-item/crates/domain/$domain_config_name" || exit 1
domain_config="$(CDPATH= cd -- "$work/copy/crates/domain" && pwd -P)/$domain_config_name" || exit 1
printf 'probe\n' >"$work/grep-input" || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk -F)" || exit 1
zero_count_grep_prefix="$(zero_count_failing_program_path_prefix "$work" grep -c)" || exit 1
padding_wc_prefix="$(padding_wc_path_prefix "$work")" || exit 1
failing_grep_prefix="$(failing_program_path_prefix "$work" grep -c)" || exit 1
failing_root_settings_grep_prefix="$(failing_program_path_prefix "$work/root-settings" grep -vE)" || exit 1
failing_headings_awk_prefix="$(clippy_output_failing_awk_path_prefix "$work")" || exit 1
failing_crate_settings_grep_prefix="$(failing_program_path_prefix "$work/crate-settings" grep "$domain_config")" || exit 1
failing_comm_prefix="$(failing_program_path_prefix "$work" comm)" || exit 1
failing_extra_comm_prefix="$(failing_program_path_prefix "$work/extra-items" comm -23)" || exit 1
failing_missing_comm_prefix="$(failing_program_path_prefix "$work/missing-items" comm -13)" || exit 1
failing_sed_prefix="$(failing_program_path_prefix "$work" sed)" || exit 1
failing_listing_sort_prefix="$(line_failing_sort_path_prefix "$work/both-listings" std::fs::write)" || exit 1
failing_probe_listing_sort_prefix="$(line_failing_sort_path_prefix "$work/probe-listing" std::fs::read)" || exit 1
failing_crate_listing_awk_prefix="$(failing_program_path_prefix "$work/crate-listing" awk "$missing_listing_item_config")" || exit 1
failing_extra_listing_missing_comm_prefix="$(failing_program_path_prefix "$work/extra-listing-missing-items" comm -13)" || exit 1
failing_crate_only_listing_sort_prefix="$(line_failing_sort_path_prefix "$work/crate-only-listing" std::fs::read_extra_probe)" || exit 1
failing_awk_output="$(run_copy "$work/copy" "$failing_awk_prefix")"
zero_count_grep_output="$(run_copy "$work/copy" "$zero_count_grep_prefix")"
padding_wc_output="$(run_copy "$work/copy" "$padding_wc_prefix")"
failing_root_settings_grep_output="$(run_copy "$work/copy" "$failing_root_settings_grep_prefix")"
no_root_config_output="$(run_copy "$work/no-root-config" "")"
no_root_settings_output="$(run_copy "$work/no-root-settings" "")"
failing_crate_settings_grep_output="$(run_copy "$work/copy" "$failing_crate_settings_grep_prefix")"
no_crate_settings_output="$(run_copy "$work/no-crate-settings" "")"
truncated_crate_setting_output="$(run_copy "$work/truncated-crate-setting" "")"
failing_headings_awk_output="$(run_copy "$work/copy" "$failing_headings_awk_prefix")"
failing_headings_awk_status=$?
missing_listing_item_output="$(run_copy "$work/missing-listing-item" "")"
failing_comm_output="$(run_copy "$work/missing-listing-item" "$failing_comm_prefix")"
failing_extra_comm_output="$(run_copy "$work/missing-listing-item" "$failing_extra_comm_prefix")"
failing_missing_comm_output="$(run_copy "$work/missing-listing-item" "$failing_missing_comm_prefix")"
failing_sed_output="$(run_copy "$work/missing-listing-item" "$failing_sed_prefix")"
failing_listing_sort_output="$(run_copy "$work/missing-listing-item" "$failing_listing_sort_prefix")"
failing_probe_listing_sort_output="$(run_copy "$work/missing-listing-item" "$failing_probe_listing_sort_prefix")"
failing_crate_listing_awk_output="$(run_copy "$work/missing-listing-item" "$failing_crate_listing_awk_prefix")"
extra_listing_item_output="$(run_copy "$work/extra-listing-item" "")"
failing_extra_listing_missing_comm_output="$(run_copy "$work/extra-listing-item" "$failing_extra_listing_missing_comm_prefix")"
failing_crate_only_listing_sort_output="$(run_copy "$work/extra-listing-item" "$failing_crate_only_listing_sort_prefix")"

cases_before=$cases_reported
while IFS='|' read -r expected label kind target; do
  [ -n "$label" ] || continue
  status_suffix=""
  case "$kind" in
    'awk が落ちる') output="$failing_awk_output" ;;
    'grep -c が件数 0 で落ちる') output="$zero_count_grep_output" ;;
    'wc が件数を空白で詰める') output="$padding_wc_output" ;;
    '根の設定行を読む grep が落ちる') output="$failing_root_settings_grep_output" ;;
    '根の clippy.toml が無い') output="$no_root_config_output" ;;
    '根の clippy.toml に設定行が無い') output="$no_root_settings_output" ;;
    'domain の設定行を読む grep が落ちる') output="$failing_crate_settings_grep_output" ;;
    'domain の設定行が無い') output="$no_crate_settings_output" ;;
    'domain の設定行の末尾が欠けた') output="$truncated_crate_setting_output" ;;
    'domain の禁止の一覧が 1 項目欠けた') output="$missing_listing_item_output" ;;
    'comm が落ちる') output="$failing_comm_output" ;;
    '余分を出す comm が落ちる') output="$failing_extra_comm_output" ;;
    '欠けを出す comm が落ちる') output="$failing_missing_comm_output" ;;
    'sed が落ちる') output="$failing_sed_output" ;;
    '両側の項目を並べる sort が落ちる') output="$failing_listing_sort_output" ;;
    'probe の表の項目を並べる sort が落ちる') output="$failing_probe_listing_sort_output" ;;
    'domain の禁止の一覧を読む awk が落ちる') output="$failing_crate_listing_awk_output" ;;
    'domain の禁止の一覧に余分がある') output="$extra_listing_item_output" ;;
    '余分のある domain で欠けを出す comm が落ちる') output="$failing_extra_listing_missing_comm_output" ;;
    '禁止の一覧にだけある項目を並べる sort が落ちる') output="$failing_crate_only_listing_sort_output" ;;
    '見出しの一覧を作る awk が落ちる')
      output="$failing_headings_awk_output"
      status_suffix=" 終了コード $failing_headings_awk_status"
      ;;
    *) output="" ;;
  esac
  report "$expected" "$(answer_of_case "$output" "$target")$status_suffix" "$label"
done <<'CASES'
1件|C1 awk が落ちても、grep で数える domain の T5 は probe のコンパイルエラーを 1件 と読む|awk が落ちる|T5 domain の probe の run で、probe のコンパイルエラーが出ない
確かめられない|A1 awk が落ちたら、domain の T4 は clippy.toml を指す警告を なし と読まない|awk が落ちる|T4 domain の probe の run で、clippy.toml を指す警告が出ない
確かめられない|A2 awk が落ちたら、infrastructure の T7 は禁止の見出しを なし と読まない|awk が落ちる|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
1件|C2 grep -c が落ちても、awk で数える domain の T4 は clippy.toml を指す警告を 1件 と読む|grep -c が件数 0 で落ちる|T4 domain の probe の run で、clippy.toml を指す警告が出ない
1件|C3 grep -c が落ちても、awk で数える infrastructure の T7 は禁止の見出しを 1件 と読む|grep -c が件数 0 で落ちる|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
確かめられない|G1 grep -c が件数 0 を出して落ちたら、domain の T5 は probe のコンパイルエラーを なし と読まない|grep -c が件数 0 で落ちる|T5 domain の probe の run で、probe のコンパイルエラーが出ない
1件|W1 wc が件数を空白で詰めても、domain の T4 は clippy.toml を指す警告を 1件 と読む|wc が件数を空白で詰める|T4 domain の probe の run で、clippy.toml を指す警告が出ない
1件|W2 wc が件数を空白で詰めても、infrastructure の T7 は禁止の見出しを 1件 と読む|wc が件数を空白で詰める|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
確かめられない|R1 根の設定行を読む grep が落ちたら、domain の T3 は 写してある と読まない|根の設定行を読む grep が落ちる|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
確かめられない|R2 根の clippy.toml が無ければ、domain の T3 は 写してある と読まない|根の clippy.toml が無い|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
確かめられない|R3 照らし合わせの grep -c が件数 0 を出して落ちたら、domain の T3 は 写してある と読まない|grep -c が件数 0 で落ちる|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
確かめられない|R4 domain の設定行を読む grep が落ちたら、domain の T3 は 写してある・写し漏れ と読まない|domain の設定行を読む grep が落ちる|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
該当 0 行 終了コード 1|H1 見出しの一覧を作る awk が落ちたら、domain の T4 を なし と報告せずに 1 で終わる|見出しの一覧を作る awk が落ちる|T4 domain の probe の run で、clippy.toml を指す警告が出ない
該当 0 行 終了コード 1|H2 見出しの一覧を作る awk が落ちたら、infrastructure の T7 を なし と報告せずに 1 で終わる|見出しの一覧を作る awk が落ちる|T7 I/O を持ってよい infrastructure では、probe の表の項目をすべて使っても禁止の見出しが出ない
写してある|K1 根の設定行を読めれば、設定行をすべて含む domain の T3 は 写してある と読む|wc が件数を空白で詰める|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
写し漏れ|K2 根の設定行を 1 行欠いた presentation の T3 は 写し漏れ と読む|wc が件数を空白で詰める|T3 I/O を持たない presentation の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
写してある|K3 根の clippy.toml に設定行が無ければ、domain の T3 は 写してある と読む|根の clippy.toml に設定行が無い|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
写し漏れ|K4 設定行の無い domain の T3 は 写し漏れ と読む|domain の設定行が無い|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
写し漏れ|K5 根の設定行の末尾を 1 文字欠いた行を持つ domain の T3 は 写し漏れ と読む|domain の設定行の末尾が欠けた|T3 I/O を持たない domain の clippy.toml(または .clippy.toml)が、根の clippy.toml の設定行をすべて含む
食い違う|L1 禁止の一覧が probe の表の項目を 1 つ欠いた domain の T10 は 食い違う と読む|domain の禁止の一覧が 1 項目欠けた|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
確かめられない|L2 comm が落ちたら、禁止の一覧が 1 項目欠けた domain の T10 は 一致 と読まない|comm が落ちる|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
確かめられない|L3 余分を出す comm(-23)だけが落ちたら、禁止の一覧が 1 項目欠けた domain の T10 は 一致・食い違う と読まない|余分を出す comm が落ちる|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
確かめられない|L4 食い違いに印を付ける sed が落ちたら、禁止の一覧が 1 項目欠けた domain の T10 は 一致 と読まない|sed が落ちる|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
確かめられない|L5 禁止の一覧と probe の表の項目を並べる sort が両方落ちたら、禁止の一覧が 1 項目欠けた domain の T10 は 一致 と読まない|両側の項目を並べる sort が落ちる|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
確かめられない|L6 probe の表の項目を並べる sort だけが落ちたら、禁止の一覧が 1 項目欠けた domain の T10 は 一致・食い違う と読まない|probe の表の項目を並べる sort が落ちる|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
確かめられない|L7 domain の禁止の一覧を読む awk が落ちたら、domain の T10 は 一致・食い違う と読まない|domain の禁止の一覧を読む awk が落ちる|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
確かめられない|L8 欠けを出す comm(-13)だけが落ちたら、禁止の一覧が 1 項目欠けた domain の T10 は 一致 と読まない|欠けを出す comm が落ちる|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
確かめられない|L9 余分を出した後に欠けを出す comm(-13)が落ちたら、禁止の一覧に probe の表に無い項目が 1 つある domain の T10 は 食い違う と読まない|余分のある domain で欠けを出す comm が落ちる|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
食い違う|L10 禁止の一覧に probe の表に無い項目が 1 つある domain の T10 は 食い違う と読む|domain の禁止の一覧に余分がある|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
確かめられない|L11 禁止の一覧の項目を並べる sort だけが落ちたら、禁止の一覧に probe の表に無い項目が 1 つある domain の T10 は 一致・食い違う と読まない|禁止の一覧にだけある項目を並べる sort が落ちる|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
CASES
report_cases_ran CASES "$cases_before"

decoy_answer_output="$(printf '%s\n' 'ok   1件   前D1対象' 'NG   expected=1件 got=確かめられない  D1対象')"
report 確かめられない "$(answer_of_case "$decoy_answer_output" D1対象)" \
  "D1 answer_of_case は、空白でない字の直後にケース名が続く行を選ばず、行末が空白とケース名の行の答えを読む"

report "1 行 0 終了コード 2" "$(placed_program_result_of "$zero_count_grep_prefix" grep -c probe "$work/grep-input")" \
  "Z1 zero_count_failing_program_path_prefix で置いた grep は、-c を受けたら 0 の 1 行を出して 2 で終わる"
report "1 行 1:probe 終了コード 0" "$(placed_program_result_of "$zero_count_grep_prefix" grep -n probe "$work/grep-input")" \
  "Z2 zero_count_failing_program_path_prefix で置いた grep は、-c を含まない引数(-n)なら本物の grep に渡す"
report "0 行 '' 終了コード 2" "$(placed_program_result_of "$failing_grep_prefix" grep -c probe "$work/grep-input")" \
  "F1 failing_program_path_prefix で -c を受けたら落ちるように置いた grep は、-c を受けたら何も出さずに 2 で終わる"

report "欠け std::fs::read" "$(details_of_case "$missing_listing_item_output" 'T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ')" \
  "L12 禁止の一覧が probe の表の項目を 1 つ欠いた domain の T10 は、その項目を 欠け の印で詳細に出す"
report "余分 std::fs::read_extra_probe" "$(details_of_case "$extra_listing_item_output" 'T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ')" \
  "L13 禁止の一覧に probe の表に無い項目が 1 つある domain の T10 は、その項目を 余分 の印で詳細に出す"
decoy_details_output="$(printf '%s\n' '       余分 y' 'ok   一致 前D2対象' '       余分 z' 'NG   expected=一致 got=食い違う  D2対象' '       欠け a' '       余分 a2' \
  'ok   一致 後D2対象' '       余分 b' 'NG   expected=一致 got=食い違う  別のケース' '       余分 c')"
report "欠け a; 余分 a2" "$(details_of_case "$decoy_details_output" D2対象)" \
  "D2 details_of_case は、対象のケースの報告の行に続く詳細の行だけを読んで ; でつなぎ、どの報告の行にも続かない詳細・前のケースの詳細・名前に対象のケース名を含むケースの詳細・後ろのケースの詳細を読まない"
duplicated_details_output="$(printf '%s\n' 'NG   expected=一致 got=食い違う  D3対象' '       欠け a' 'ok   一致 D3対象')"
report "該当 2 行" "$(details_of_case "$duplicated_details_output" D3対象)" \
  "D3 details_of_case は、対象のケースの報告の行が 2 行あれば詳細を読まず、該当 2 行 を出す"
unreadable_details_output="$(printf '%s\n' 'NG   expected=一致 got=食い違う  D4対象' '       欠け a'; lines_past_pipe_capacity '埋め草の行')"
report 出力を読めない "$(with_unwritable_here_string details_of_case "$unreadable_details_output" D4対象)" \
  "D4 details_of_case は、here-string の一時ファイルを書けず出力を読めなければ、詳細を読まずに 出力を読めない を出す"

exit "$cases_failed"
