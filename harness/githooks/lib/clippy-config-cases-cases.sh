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
#   1 つ欠いた domain・probe の表に無い項目を 1 つ持つ domain を `食い違う` と読むか。設定ファイルの無い domain を
#   `設定ファイルが無い` と読むか
#   食い違うと読んだ domain の T10 の詳細の行に、禁止の一覧が欠いた項目を `欠け`、probe の表に無い項目を `余分` の印で出すか
#   `確かめられない`・`設定ファイルが無い`・`一致` と読む domain の T10 が、詳細の行を出さないか
#   見出しの一覧を作れないとき、ケースを報告せずに 1 で終わるか
# あわせて、落ちる grep を置く補助(`cases-fixtures.sh`)が置いたものが、`-c` を受けたときに出すものと終了コード、
# `-c` を含まない引数を本物の grep に渡すか、この表の関数が置く偽の wc・awk・sort が、置く関数の doc のとおりに振る舞うかを
# 確かめる。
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
# 写しは 8 つで、写したものに次の手を加える。crate の設定ファイルは、`clippy-config-cases.sh` と同じ順(.clippy.toml、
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
#   domain の設定ファイルが無い写し      domain の設定ファイルを消す
# 表の 3 列目の組ごとに、その組の写しをもう一度写した組のツリーを `runs/` の下に置き、その `clippy-config-cases.sh` を、その組の
# 偽のプログラムの置き場を PATH の先頭に足して 1 回だけ走らせる(標準エラーは捨てる)。組はすべて `cases-fixtures.sh` の
# `run_in_parallel_per_tree` で同時に走らせる。下の表の「写しの domain の設定ファイル」は、組のツリーのもの。置き場は
# 一時ディレクトリの下に組ごとに分ける(置く補助は置き場の下の決まった名前のディレクトリに置くので、同じ置き場に同じ
# プログラムを置くと、後に置いたものが先のものを上書きする)。
#   awk が落ちる                     基本の写し。空白で区切った引数の並びに `-F` を含むなら読めなかったと言って 2 で終わる awk
#                                    (`failing_program_path_prefix`。置き場は一時ディレクトリ。見出しの一覧を作る `-F` の
#                                    無い awk は本物に渡る)
#   grep -c が件数 0 で落ちる         基本の写し。空白で区切った引数の並びに `-c` を含むなら `0` を出して 2 で終わる grep
#                                    (`zero_count_failing_program_path_prefix`。置き場は一時ディレクトリ)
#   wc が件数を空白で詰める           基本の写し。本物の wc の件数の行の前に空白を詰めて 8 文字にして出す wc(置き場は
#                                    一時ディレクトリ)
#                                    K1・K2 はこの組を借りる(grep -c の組では照らし合わせを確かめられず K2 が `確かめられない` になる)。
#                                    表の外の L17 もこの組の出力を読む(写しの domain の設定ファイルは元のまま)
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
#   domain の設定ファイルが無い         domain の設定ファイルが無い写し。偽のプログラムを置かない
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
# 続く 11 件は、この表の関数が置いた偽の wc(W3〜W5。`wc が件数を空白で詰める` の組のもの)・awk(H3〜H6。
# `見出しの一覧を作る awk が落ちる` の組のもの)・sort(S1〜S4。`probe の表の項目を並べる sort が落ちる` の組のもので、落ちる行は
# `std::fs::read`)を走らせる。W3 は、置く関数が返した値を PATH の先頭に足して名前で引き、上の 3 件と同じ形の答えを組む。
# ほかは同じく置いたパスで直に走らせ、H4・S2 は標準エラーを、残りは `placed_program_result_of` の答えを見る。
# 次の形に壊しても、この表は落ちない。
#   wc    本物へ渡す引数を変える(1 つにまとめる・3 つ目から先を落とす)・本物が落ちたとき、その終了コードによらず 1 で終わる
#   awk   照らす行や字を狭める(先頭の行を飛ばす・最後の行だけを見る・`--> ` の前に空白がある行、行頭が ` --> ` の行、
#         `--> src/` を含む行だけで落ちる)・行の前後の空白を除いて照らす・最後の引数が通常のファイルかでなく、そのパスに
#         何かがあるかだけを見る・引数無しで呼んだときの渡し方を変える・本物の標準エラーを捨てる
#   sort  落ちる行で終わる行でも落ちる・行の前後の空白を除いて照らす・本物へ渡す引数の 3 つ目から先を落とす・本物の 0 でない
#         終了コードを 1 に変える・一時ファイルを置き場の下以外の書ける場所に書く、名前を固定する、作れない・書けないときの
#         終わり方を変える
#   どれも 本物のプログラムが見つからないときに 1 を返さない
#   T10 の詳細(`食い違う` でないとき) T10 の報告の行より前に出す・domain 以外の crate でだけ出す・7 字の空白だけの行を出す・
#         `listing_differences_of` が欠けを余分より先に出すように変えたうえで、`確かめられない` のときにも出す
#
# 最後の 8 件のうち L12〜L14・L16・L17 は表の外で、表の `domain の禁止の一覧が 1 項目欠けた`・`domain の禁止の一覧に余分がある`・
# `余分のある domain で欠けを出す comm が落ちる`・`domain の設定ファイルが無い`・`wc が件数を空白で詰める` の組の写しの出力から、
# domain の T10 の行のすぐ後ろに続く詳細の行を `details_of_case` で読む。L12・L13 は印と項目を照らし、L14・L16・L17 は詳細の
# 行が無いことを見る(T10 の行が無ければ `該当 0 行` になり、空にならない)。L14・L16 の T10 の答えは、同じ出力を読む L9・L15 が
# 見る。L17 の T10 の答えが `一致` であることは、この表では見ない。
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

# 本物の wc の件数の行の前に空白を詰めて 8 文字にして出す wc を置き、PATH の先頭に足す値を出す。置く wc は、本物の wc が
# 落ちたら標準出力へ何も出さずに同じ終了コードで終わる。本物の wc が見つからなければ、何も置かずに 1 を返す。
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

# 写しの `clippy-config-cases.sh` を、渡した値を PATH の先頭に足して走らせ、標準出力を出す(標準エラーは捨てる)。写しの
# 終了コードを `<ツリー>.status` に書く。
#
# $1 写したツリー
# $2 PATH の先頭に足す値
run_copy() {
  PATH="$2$PATH" bash "$1/harness/githooks/lib/clippy-config-cases.sh" 2>/dev/null
  echo "$?" >"$1.status"
}

# 写しを組のツリーへ写し、`run_in_parallel_per_tree` へ渡す `runs` に、そのツリーと PATH の先頭に足す値を足す。組のツリーが
# 既にあるか、写せなければ、理由を `NG` の行で出して 1 を返す。
#
# $1 組のツリーの名前(`$runs_root` の下)
# $2 写しの名前(`$work` の下)
# $3 PATH の先頭に足す値
add_run() {
  if [ -e "$runs_root/$1" ]; then
    echo "NG   $1 の写しの置き場が既にある(組の名前が重なっている)"
    return 1
  fi
  cp -R "$work/$2" "$runs_root/$1" || { echo "NG   $1 の写しを置けなかった"; return 1; }
  runs+=("$runs_root/$1" "$3")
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
# 標準エラーは捨てる)。標準入力は呼んだ側のものをそのまま渡す。標準出力の行数を数えられないときは何も出さずに 1 を返す。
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
place_copy "$work/extra-listing-item" || exit 1
sed 's/^  "std::fs::read",$/&\
  "std::fs::read_extra_probe",/' "$domain_source_config" \
  >"$work/extra-listing-item/crates/domain/$domain_config_name" || exit 1
place_copy "$work/no-crate-config" || exit 1
rm "$work/no-crate-config/crates/domain/$domain_config_name" || exit 1
mkdir "$work/runs" || exit 1
runs_root="$(CDPATH= cd -- "$work/runs" && pwd -P)" || exit 1
printf 'probe\n' >"$work/grep-input" || exit 1
repeated_lines_of 12 probe >"$work/wc-input" || exit 1
printf 'probe\n --> src/lib.rs:1:1' >"$work/awk-failing-input" || exit 1
printf -- '-->probe\n' >"$work/awk-passing-input" || exit 1
printf 'std::fs::write\nstd::fs::read' >"$work/sort-failing-input" || exit 1
printf 'std::fs::write\nstd::fs::read_to_string\nstd::fs::write\n' >"$work/sort-passing-input" || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk -F)" || exit 1
zero_count_grep_prefix="$(zero_count_failing_program_path_prefix "$work" grep -c)" || exit 1
padding_wc_prefix="$(padding_wc_path_prefix "$work")" || exit 1
failing_grep_prefix="$(failing_program_path_prefix "$work" grep -c)" || exit 1
failing_root_settings_grep_prefix="$(failing_program_path_prefix "$work/root-settings" grep -vE)" || exit 1
failing_headings_awk_prefix="$(clippy_output_failing_awk_path_prefix "$work")" || exit 1
failing_crate_settings_grep_prefix="$(failing_program_path_prefix "$work/crate-settings" grep "$runs_root/failing-crate-settings-grep/crates/domain/$domain_config_name")" || exit 1
failing_comm_prefix="$(failing_program_path_prefix "$work" comm)" || exit 1
failing_extra_comm_prefix="$(failing_program_path_prefix "$work/extra-items" comm -23)" || exit 1
failing_missing_comm_prefix="$(failing_program_path_prefix "$work/missing-items" comm -13)" || exit 1
failing_sed_prefix="$(failing_program_path_prefix "$work" sed)" || exit 1
failing_listing_sort_prefix="$(line_failing_sort_path_prefix "$work/both-listings" std::fs::write)" || exit 1
failing_probe_listing_sort_prefix="$(line_failing_sort_path_prefix "$work/probe-listing" std::fs::read)" || exit 1
failing_crate_listing_awk_prefix="$(failing_program_path_prefix "$work/crate-listing" awk "$runs_root/failing-crate-listing-awk/crates/domain/$domain_config_name")" || exit 1
failing_extra_listing_missing_comm_prefix="$(failing_program_path_prefix "$work/extra-listing-missing-items" comm -13)" || exit 1
failing_crate_only_listing_sort_prefix="$(line_failing_sort_path_prefix "$work/crate-only-listing" std::fs::read_extra_probe)" || exit 1
runs=()
add_run failing-awk copy "$failing_awk_prefix" || exit 1
add_run zero-count-grep copy "$zero_count_grep_prefix" || exit 1
add_run padding-wc copy "$padding_wc_prefix" || exit 1
add_run failing-root-settings-grep copy "$failing_root_settings_grep_prefix" || exit 1
add_run no-root-config no-root-config "" || exit 1
add_run no-root-settings no-root-settings "" || exit 1
add_run failing-crate-settings-grep copy "$failing_crate_settings_grep_prefix" || exit 1
add_run no-crate-settings no-crate-settings "" || exit 1
add_run truncated-crate-setting truncated-crate-setting "" || exit 1
add_run failing-headings-awk copy "$failing_headings_awk_prefix" || exit 1
add_run missing-listing-item missing-listing-item "" || exit 1
add_run failing-comm missing-listing-item "$failing_comm_prefix" || exit 1
add_run failing-extra-comm missing-listing-item "$failing_extra_comm_prefix" || exit 1
add_run failing-missing-comm missing-listing-item "$failing_missing_comm_prefix" || exit 1
add_run failing-sed missing-listing-item "$failing_sed_prefix" || exit 1
add_run failing-listing-sort missing-listing-item "$failing_listing_sort_prefix" || exit 1
add_run failing-probe-listing-sort missing-listing-item "$failing_probe_listing_sort_prefix" || exit 1
add_run failing-crate-listing-awk missing-listing-item "$failing_crate_listing_awk_prefix" || exit 1
add_run extra-listing-item extra-listing-item "" || exit 1
add_run failing-extra-listing-missing-comm extra-listing-item "$failing_extra_listing_missing_comm_prefix" || exit 1
add_run failing-crate-only-listing-sort extra-listing-item "$failing_crate_only_listing_sort_prefix" || exit 1
add_run no-crate-config no-crate-config "" || exit 1
run_in_parallel_per_tree run_copy "${runs[@]}" || exit 1
failing_awk_output="$(<"$runs_root/failing-awk.out")"
zero_count_grep_output="$(<"$runs_root/zero-count-grep.out")"
padding_wc_output="$(<"$runs_root/padding-wc.out")"
failing_root_settings_grep_output="$(<"$runs_root/failing-root-settings-grep.out")"
no_root_config_output="$(<"$runs_root/no-root-config.out")"
no_root_settings_output="$(<"$runs_root/no-root-settings.out")"
failing_crate_settings_grep_output="$(<"$runs_root/failing-crate-settings-grep.out")"
no_crate_settings_output="$(<"$runs_root/no-crate-settings.out")"
truncated_crate_setting_output="$(<"$runs_root/truncated-crate-setting.out")"
failing_headings_awk_output="$(<"$runs_root/failing-headings-awk.out")"
failing_headings_awk_status="$(<"$runs_root/failing-headings-awk.status")"
missing_listing_item_output="$(<"$runs_root/missing-listing-item.out")"
failing_comm_output="$(<"$runs_root/failing-comm.out")"
failing_extra_comm_output="$(<"$runs_root/failing-extra-comm.out")"
failing_missing_comm_output="$(<"$runs_root/failing-missing-comm.out")"
failing_sed_output="$(<"$runs_root/failing-sed.out")"
failing_listing_sort_output="$(<"$runs_root/failing-listing-sort.out")"
failing_probe_listing_sort_output="$(<"$runs_root/failing-probe-listing-sort.out")"
failing_crate_listing_awk_output="$(<"$runs_root/failing-crate-listing-awk.out")"
extra_listing_item_output="$(<"$runs_root/extra-listing-item.out")"
failing_extra_listing_missing_comm_output="$(<"$runs_root/failing-extra-listing-missing-comm.out")"
failing_crate_only_listing_sort_output="$(<"$runs_root/failing-crate-only-listing-sort.out")"
no_crate_config_output="$(<"$runs_root/no-crate-config.out")"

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
    'domain の設定ファイルが無い') output="$no_crate_config_output" ;;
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
設定ファイルが無い|L15 設定ファイルの無い domain の T10 は 設定ファイルが無い と読む|domain の設定ファイルが無い|T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ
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

(PATH="$padding_wc_prefix$PATH"; wc -l <"$work/wc-input") >"$work/named-wc-stdout"
named_wc_status=$?
report '1 行 \ \ \ \ \ \ 12 終了コード 0' \
  "$(printf '%s 行 %q 終了コード %s' "$(grep -c '' "$work/named-wc-stdout")" "$(<"$work/named-wc-stdout")" "$named_wc_status")" \
  "W3 padding_wc_path_prefix が返した値を PATH の先頭に足して名前で引いた wc は、2 桁の件数の行を、前に空白を詰めて 8 文字にして出す"
report "0 行 '' 終了コード 1" "$(placed_program_result_of "$padding_wc_prefix" wc -l "$work/missing-input" "$work/wc-input")" \
  "W4 padding_wc_path_prefix で置いた wc は、本物の wc が件数の行を出してから落ちても、何も出さずに同じ終了コードで終わる"
report '1 行 \ \ \ \ \ \ \ 1 終了コード 0' "$(placed_program_result_of "$padding_wc_prefix" wc -l <"$work/grep-input")" \
  "W5 padding_wc_path_prefix で置いた wc は、1 桁の件数の行も、前に空白を詰めて 8 文字にして出す"

report "0 行 '' 終了コード 2" "$(placed_program_result_of "$failing_headings_awk_prefix" awk '{ print }' "$work/awk-failing-input")" \
  "H3 clippy_output_failing_awk_path_prefix で置いた awk は、最後の引数のファイルの最後の行(改行で終わらない)だけが --> と空白を含んでも、何も出さずに 2 で終わる"
report 'awk: cannot open' "$("${failing_headings_awk_prefix%:}/awk" '{ print }' "$work/awk-failing-input" 2>&1 >/dev/null)" \
  "H4 clippy_output_failing_awk_path_prefix で置いた awk は、落ちるときに読めなかったと標準エラーへ出す"
report "3 行 \$'probe\\n --> src/lib.rs:1:1\\n-->probe' 終了コード 3" \
  "$(placed_program_result_of "$failing_headings_awk_prefix" awk '{ print } END { exit 3 }' "$work/awk-failing-input" "$work/awk-passing-input")" \
  "H5 clippy_output_failing_awk_path_prefix で置いた awk は、最後の引数のファイルに --> と空白を含む行が無ければ、前の引数のファイルにあっても、引数のまま本物に渡してその終了コードで終わる"
report '1 行 \ --\>\ src/lib.rs:1:1 終了コード 3' \
  "$(placed_program_result_of "$failing_headings_awk_prefix" awk -v code=3 '/--> / { print; exit code }' <"$work/awk-failing-input")" \
  "H6 clippy_output_failing_awk_path_prefix で置いた awk は、最後の引数がファイルでなければ、引数のまま標準入力を本物に渡してその終了コードで終わる"

report "0 行 '' 終了コード 2" "$(placed_program_result_of "$failing_probe_listing_sort_prefix" sort <"$work/sort-failing-input")" \
  "S1 line_failing_sort_path_prefix で置いた sort は、落ちる行が標準入力の最後の行(改行で終わらない)だけでも、何も出さずに 2 で終わる"
report 'sort: cannot read' "$("${failing_probe_listing_sort_prefix%:}/sort" <"$work/sort-failing-input" 2>&1 >/dev/null)" \
  "S2 line_failing_sort_path_prefix で置いた sort は、落ちるときに読めなかったと標準エラーへ出す"
report "2 行 \$'std::fs::write\\nstd::fs::read_to_string' 終了コード 0" \
  "$(TMPDIR="$work/missing-directory" placed_program_result_of "$failing_probe_listing_sort_prefix" sort -r -u <"$work/sort-passing-input")" \
  "S3 line_failing_sort_path_prefix で置いた sort は、落ちる行を一部に含むだけの行なら、TMPDIR に頼らずに、入力を引数のまま本物に渡す"
report "0 行 '' 終了コード 1" "$(placed_program_result_of "$failing_probe_listing_sort_prefix" sort -c <"$work/sort-passing-input")" \
  "S4 line_failing_sort_path_prefix で置いた sort は、本物に渡したらその終了コードで終わる"

report "欠け std::fs::read" "$(details_of_case "$missing_listing_item_output" 'T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ')" \
  "L12 禁止の一覧が probe の表の項目を 1 つ欠いた domain の T10 は、その項目を 欠け の印で詳細に出す"
report "余分 std::fs::read_extra_probe" "$(details_of_case "$extra_listing_item_output" 'T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ')" \
  "L13 禁止の一覧に probe の表に無い項目が 1 つある domain の T10 は、その項目を 余分 の印で詳細に出す"
report "" "$(details_of_case "$failing_extra_listing_missing_comm_output" 'T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ')" \
  "L14 余分を出した後に欠けを出す comm(-13)が落ちて 確かめられない と読んだ domain の T10 は、出した余分を詳細に出さない"
report "" "$(details_of_case "$no_crate_config_output" 'T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ')" \
  "L16 設定ファイルの無い domain の T10 は、欠けを詳細に出さない"
report "" "$(details_of_case "$padding_wc_output" 'T10 I/O を持たない domain の clippy.toml(または .clippy.toml)の disallowed-macros / disallowed-methods / disallowed-types が、probe の表の項目と過不足なく同じ')" \
  "L17 禁止の一覧が probe の表の項目と過不足なく同じ domain の T10 は、詳細の行を出さない"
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
