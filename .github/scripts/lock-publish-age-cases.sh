#!/usr/bin/env bash
#
# `lock-publish-age.sh`(PR の範囲で Cargo.lock に足された crates.io の版が、足したコミットの時点で公開から
# 期間を経ていたかを確かめる)の判定表。使い捨てのリポジトリに committer の時刻を決めたコミットを積み、偽の
# sparse index を file:// で読ませて走らせる。
#
# 使い方: bash .github/scripts/lock-publish-age-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# 1 ケースの結果は、終了コードで次の要約にして照らす。
#   0 / 1  `pass` / `deny` に続けて `commits=<N> checked=<M> denied=<name@version,...>`。N と M は最後の行
#          `lock-publish-age: <base>..<head> の <N> コミットを見て、足した版 <M> 件を確かめた` から読み
#          (その形でなければ `?`)、denied は期間を経ていない版の行(`denied_line_pattern`)の版を名前の順に並べる。
#          後ろに、最後の行を除いた残りを照らした印(下)を付ける
#   2      `broken` の後ろに、標準出力の全体を照らした印(下)を付ける。決められない側のケースは、印が
#          付かず `broken` のままなら、後ろに ` reason=<照らした結果>` を足す(`undecidable_summary_of`)。
#          照らすのは、ケースごとに決めた理由の行の全体に当たる行が標準エラーにあるか(`cases-allowlist.sh` の
#          `line_presence_of`)で、あれば `yes`、無ければ `no`、照らせなければ `unverifiable`
#   それ以外 `exit<N>`
# 標準出力を照らした印は、期間を経ていない版の行(`denied_line_pattern`)のほかの行(exit 2 のときの件数の行など)があれば
# `(標準出力に余計な行)`、あるかを確かめられなければ `(標準出力を確かめられない)` で、無ければ何も付けない。
# 標準出力の末尾の空行は、どの終了コードでも見ない(コマンド置換が落とす)。
#
# 偽の index と設定は、環境変数 `LOCK_PUBLISH_AGE_INDEX_URL`(sparse index の根)と
# `LOCK_PUBLISH_AGE_CONFIG`(期間を読む設定ファイル)で渡す。設定を渡さないケースは、このリポジトリの
# `.cargo/config.toml` を読ませる。author の時刻は committer の時刻より前の決まった値にする。
#
# G17 は、`base@1.0.0`・`fresh@1.0.0` と path の版 `p00000@0.1.0@path`〜`p01199@0.1.0@path`(`path_package_count` 件)を
# 並べた Cargo.lock を 1 つのコミットで足す。G18 は G17 と同じリポジトリで、検出器を、書けるファイルの大きさを
# `to_check_overflow_file_size_limit_kib` に限って(`cases-fixtures.sh` の `run_with_file_size_limit`)走らせる。上限を 0 にしないのは、
# `git` が自分の一時ファイルを書く環境で、確かめる版の一覧の here-string より手前の `git` が落ちるのを避けるため。G18 は、同じ上限の
# bash で、その Cargo.lock の here-string が通り、pr のハッシュと committer の時刻で組んだ path の版の記録を `path_package_count` + 1 行
# 並べた here-string が落ちることを先に確かめ、成り立たなければ飛ばしたことを `skip` の行で出す。
# ケース名の「一時ファイル」は、確かめる版の一覧の here-string のもの。
#
# R26 は、公開から 4 日経って足した `four@1.0.0` を、設定の日数を大文字の `"3 DAYS"` で書いた設定で、`run_detector` と同じ設定と
# index に環境の `BASHOPTS=nocasematch` を足して検出器を呼んで照らす。そうして起こした bash が nocasematch を立てて走ること
# (`cases-fixtures.sh` の `nocasematch_inherited_from_bashopts`)を先に確かめ、成り立たなければ飛ばしたことを `skip` の行で出す。
#
# G22〜G35 は、検出器と、それが読み込む lib が決められないとして止める枝のうち、ケースの無かった枝ごとに、その枝の理由の行の全体を
# 照らす。コミットで足した [[package]] の一覧・確かめる crates.io の版の一覧を 1 行も読めない枝は、作れないので置かない。
# git・comm・sort・awk の呼び出しを落とすケースは、偽物を PATH の先頭に足して検出器を走らせる(`run_detector_with_path_prefix`)。
# 偽物は、G22・G25・G26・G29・G66 は `cases-fixtures.sh` の `failing_program_path_prefix` が、G33 は
# `comm_failing_after_first_path_prefix_of` が、G28・G30・G34 は `program_failing_on_matching_arguments_path_prefix_of` が置く。
# G28・G30・G34 の偽物が落とす呼び出しは、引数を 1 つずつ見る関数で選ぶ。G28 は `has_committer_time_format`、G30 は
# `is_field_separator_option`、G34 は `is_existing_file` で見る。
# G26・G28・G29 は、落とすコミットの後に lock を変えるコミットをもう 1 つ積み、理由の行が head でなく落としたコミットを指すかを見る。
#
# G36 は、期間を経ていない版の行を出した後に決められなくなる経路で、終了コードと理由の行と、標準出力に件数の行が無いことを照らす。
# G37・G38 は、決められる側の標準出力の行の全体を照らす(`stdout_summary_of_command`)。main を pr と分けた後に進めて、base の先頭
# 12 桁が分かれ目のコミットのものと違うようにする。G37 は、期間を経ていない版を、範囲の最初でも head でも head の親でもないコミットで足す。
# G39〜G42 は、検出器と、それが読み込む lib の写し(`place_detector_tree`)で検出器を走らせる。G40〜G42 は読み込む lib を 1 つずつ除き、
# G39 は除かない(対照)。`harness/githooks/lib/inherited-shell-state.sh` を読めないときは `inherited-shell-state-cases.sh` の N が見る。
# G43〜G47 は、検出器の代わりに、決めた行を出して 0・1 で終わる手作りのコマンド(`finish_with_lines`)を `summary_of_command` に
# 渡し、決められる側の要約に印が付くことを照らす。G43〜G45 は件数の行の前に余計な行を出す。G46・G47 は余計な行を出さず、要約を
# 作る間だけ sed・grep を偽物(`cases-fixtures.sh` の `failing_program_path_prefix`)で落とす。
# G50〜G55 は、同じコマンドに、期間を経ていない版の行の 1 箇所(G50 は公開の時刻、G51・G54 はハッシュ、G52・G55 は committer の
# 時刻、G53 は日数)だけを崩した行と件数の行を出させ、その行を版の行と数えずに印が付くことを照らす。崩した行は、G44 が使う
# 正しい行(`handmade_denied_line`)から、表 MALFORMED_DENIED_LINES(`番号|崩し方|崩す前の部分|崩した後の部分`)の崩す前の部分を崩した後の
# 部分に置き換えて作る。崩す前の部分が正しい行に無ければ、行は正しいままなので、`denied=two@1.0.0` が出て落ちる。1 で終わらせるのは、
# 2 で終わらせると `ok broken` で始まる行が増え、`lock-publish-age-cases-cases.sh` の K1 が落ちるため(印を付ける
# `extra_line_mark_of` は、2 で終わるときと同じ)。
#
# G48・G49 は、`$run_stderr` に手で 1 行残してから、要約の関数(G48 は `summary_of_command`、G49 は `stdout_summary_of_command`)で、
# 標準エラーに別の 1 行を出す手作りのコマンド(`finish_with_lines_after_stderr_line`)を走らせ、`$run_stderr` の行の全体(`|` で
# つないだもの)が、そのコマンドの出した 1 行だけであることを照らす。手で残す行はそのコマンドの出す行より長くし、切り詰めずに
# 頭から上書きしても後ろが残るようにする。G48 で手で残した行が残れば、決められない側のケースは、前の
# ケースが残した理由の行を自分のものとして照らしうる。G49 の関数で走らせた標準エラーを読むケースは G49 のほかに無く、G49 が守るのは、
# その関数の doc の約束(標準エラーは `$run_stderr` に残す)だけ。
#
# G56〜G61 は、Cargo は `fresh@1.0.0` を crates.io の版として読むが、Cargo が書き出す形ではない Cargo.lock を足す。見出しだけが
# 違うものは表 HANDWRITTEN_HEADINGS(`番号|書き方|見出し`)が持つ。G61 のリンク先の名前を `#` で始めるのは、git が中身として出す
# リンク先のパスがコメントの行の形になるように。G62 は G56〜G61 の対照で、ほかのケースが置かない、Cargo が書き出す
# 行(`replace` と、冒頭に残す手書きのコメント)のある Cargo.lock を足す。
#
# G63〜G67 は、Cargo.lock を git から読む呼び出しを見る。G63 は、中身が `#lock.toml` の通常のファイルの Cargo.lock を、`#lock.toml` への
# シンボリックリンクに変え(どちらも同じ blob で、種類だけが違う)、次のコミットで通常のファイルに戻す。戻すのは、head の種類だけを見ても
# 気づけないように。G64 は、base から Cargo.lock がシンボリックリンクのまま、リンク先だけを変える。G65 は、Cargo.lock の blob を git の
# オブジェクトの置き場から消す。G66 は git の `ls-tree` を偽物で落とし、G26 と同じく、落とすコミットの後にもう 1 つ積む。G67 は、Cargo.lock の
# 無いサブディレクトリから検出器を呼ぶ。
#
# G68・G76・G77 は、`fresh@1.0.0` の値の 1 つを escape で書いて足し(Cargo は escape を解き、同じ crates.io の版と読む)、期間を経た
# 後のコミットで直す。escape のまま別の版と読めば、後のコミットの時刻で見て通す。違いは表
# ESCAPED_FIELDS(`番号|キー|escape で書く部分|escape`)が持つ。
# G69・G70・G79 は、理由の行の前に出す、読めない所の行を照らす。G69 は、形でない行を 2 行置き、最初の行の番号が出ることを見る。
# G79 は、読めない [[package]] の見出しの行の番号が出ることを見る。G80 は、G79 の標準エラーに行の番号を言う行が 1 行だけであることを
# 見る。
#
# G71〜G75 は、Cargo が書き出す形の行を行の一部にだけ含む行で `fresh@1.0.0` を足す(Cargo は crates.io の版として読む)。G71 は見出しで、
# 表 HANDWRITTEN_HEADINGS に置く。`[[patch.unused]]` の行と読めば、版を数えないまま通す。G72〜G75 は、複数行の文字列を開く行と閉じる行の
# 終わりに形の行を置き、間に git の source の行を挟む。開く行と閉じる行を形の行と読めば、git の版と読んで通す。置く形の行は表
# LINES_INSIDE_STRING(`番号|形の行`)が持つ。
#
# G78 は、読めない Cargo.lock が main に既にあるとき、Cargo.lock を変えない範囲を止めないことを見る。G81・G82 は、ほかのケースが置かない、
# 実行権限の付いた Cargo.lock と `version = 3` の Cargo.lock を足し、読んで `fresh@1.0.0` を落とすことを見る。
#
# G83 は、`fresh@1.0.0` の source のホスト名を大文字で書いて足し(Cargo は同じ crates.io の版と読む)、期間を経た後のコミットで直す。
# 足した綴りの版は head に無いので、head にある版の source だけを見れば、後のコミットの時刻で見て通す。G84 は G83 の対照で、main の
# Cargo.lock にある別の registry の版を、main を取り込むマージで受け取る。
set -uo pipefail

scripts_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$scripts_dir/../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"
detector="$scripts_dir/lock-publish-age.sh"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$repo_root/harness/githooks/lib/cases-allowlist.sh" || exit 1

unset LOCK_PUBLISH_AGE_INDEX_URL LOCK_PUBLISH_AGE_CONFIG

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT
index="$work/index"
missing_index="$work/missing-index"
run_stderr="$work/run.err"

crates_io_source='registry+https://github.com/rust-lang/crates.io-index'
checksum='0000000000000000000000000000000000000000000000000000000000000000'

authored_at='2019-01-01T00:00:00Z'
based_at='2020-02-01T00:00:00Z'
added_at='2020-03-01T00:00:00Z'
next_day='2020-03-02T00:00:00Z'
later='2020-04-01T00:00:00Z'

long_ago='2019-12-01T00:00:00Z'
two_days_before='2020-02-28T00:00:00Z'
four_days_before='2020-02-26T00:00:00Z'

fourteen_days="$(publish_age_config_of "$work" 14)"
three_days="$(publish_age_config_of "$work" 3)"
no_age="$(config_of "$work" no-age.toml $'[registry]\n')"
upper_days="$(config_of "$work" upper-days.toml $'[registry]\nglobal-min-publish-age = "3 DAYS"\n')"

# 偽の index に、その版を公開した時刻つきで置く。
#
# $1 index の根からのパス
# $2 crate の名前
# $3 版
# $4 公開した時刻
publish() {
  put_index_line "$index" "$1" "{\"name\":\"$2\",\"vers\":\"$3\",\"pubtime\":\"$4\"}"
}

publish 3/o/old old 1.0.0 "$long_ago"
put_index_line "$index" 3/o/old '{"name":"old","vers":"2.0.0"}'
publish yo/un/young young 1.0.0 "$two_days_before"
publish fr/es/fresh fresh 1.0.0 "$two_days_before"
publish 1/a a 1.0.0 "$long_ago"
publish 1/a a 1.1.0 "$two_days_before"
publish 3/t/two two 1.0.0 "$two_days_before"
publish fo/ur/four four 1.0.0 "$four_days_before"
publish ot/he/other other 1.0.0 "$long_ago"

# Cargo.lock を、渡した版を渡した順に並べた中身で置き換える(Cargo が書くのと同じく名前の順に渡す)。
#
# $@ 版。`<name>@<version>` は crates.io の版。後ろに `@git` / `@path` / `@other`(crates.io 以外の registry)を
#    付けるとその source にする。version が空なら version の行を置かない
write_lock() {
  local spec name version kind
  printf '# This file is automatically @generated by Cargo.\n# It is not intended for manual editing.\nversion = 4\n' \
    >Cargo.lock
  for spec in "$@"; do
    IFS=@ read -r name version kind <<<"$spec"
    printf '\n[[package]]\nname = "%s"\n' "$name" >>Cargo.lock
    [ -z "$version" ] || printf 'version = "%s"\n' "$version" >>Cargo.lock
    case "${kind:-crates-io}" in
      crates-io) printf 'source = "%s"\nchecksum = "%s"\n' "$crates_io_source" "$checksum" ;;
      git) printf 'source = "git+https://github.com/example/%s?branch=main#%s"\n' "$name" "${checksum:0:40}" ;;
      other) printf 'source = "registry+https://example.invalid/index"\nchecksum = "%s"\n' "$checksum" ;;
      path) ;;
    esac >>Cargo.lock
  done
}

# 作業ツリーの変更をすべて含めて、committer の時刻を決めてコミットする。変更が無ければ空のコミットになる。
#
# $1 committer の時刻
# $2 件名
commit_at() {
  git add -A || exit 1
  GIT_COMMITTER_DATE="$1" GIT_AUTHOR_DATE="$authored_at" git commit -q --allow-empty -m "$2" || exit 1
}

# Cargo.lock に触れないコミットを積む。
#
# $1 committer の時刻
# $2 件名
note_at() {
  printf '%s\n' "$2" >>notes.txt
  commit_at "$1" "$2"
}

# ブランチをマージし、Cargo.lock を渡した版で置き換えたうえで、committer の時刻を決めてマージコミットにする。
#
# $1 committer の時刻
# $2 取り込むブランチ
# $3 以降 マージの後の Cargo.lock の版(`write_lock` の $@)
merge_at() {
  local at="$1" branch="$2"
  shift 2
  git merge -q --no-ff --no-commit "$branch" >/dev/null 2>&1
  git rev-parse -q --verify MERGE_HEAD >/dev/null || exit 1
  write_lock "$@"
  commit_at "$at" "merge $branch"
}

# 使い捨てのリポジトリを `main` で作って cd し、`main` に base の Cargo.lock(`base@1.0.0` と渡した版)を
# コミットしてから `pr` を分ける。HEAD は `pr` に置いたまま終わる。
#
# $1 リポジトリの名前(ケースごとに違える)
# $2 以降 base の Cargo.lock に `base@1.0.0` の後ろへ足す版
start_repo() {
  local name="$1"
  shift
  mkdir -p "$work/$name" || exit 1
  git -C "$work/$name" init -q -b main || exit 1
  enter_repo "$work/$name"
  write_lock base@1.0.0 "$@"
  commit_at "$based_at" base
  git checkout -q -b pr || exit 1
}

# 最後の行から `commits=<N> checked=<M>` を出す。その形でなければ `commits=? checked=?`。
#
# $1 検出器の標準出力
counts_of() {
  local last pattern
  last="$(tail -n 1 <<<"$1")"
  pattern='^lock-publish-age: [^ ]+\.\.[^ ]+ の ([0-9]+) コミットを見て、足した版 ([0-9]+) 件を確かめた$'
  if [[ "$last" =~ $pattern ]]; then
    printf 'commits=%s checked=%s' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
    return 0
  fi
  printf 'commits=? checked=?'
}

# UTC の時刻(`YYYY-MM-DDTHH:MM:SSZ`)に当たる拡張正規表現。
utc_time_pattern='[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z'

# 期間を経ていない版の行の全体に当たる拡張正規表現。行の形は検出器の冒頭の「出力(標準出力)」が持つ。ハッシュは 40 桁以上の 16 進。
denied_line_pattern="^lock-publish-age: [^ ]+ [^ ]+ は $utc_time_pattern の公開で、足したコミット [0-9a-f]{40,}（$utc_time_pattern）の時点で [0-9]+ 日経っていない\$"

# 期間を経ていない版の行(`denied_line_pattern`)の版を、`<name>@<version>` で名前の順に , でつないで出す。
#
# $1 検出器の標準出力
denied_of() {
  grep -E "$denied_line_pattern" <<<"$1" \
    | awk '{ print $2 "@" $3 }' | sort | paste -sd , -
}

# 標準出力に余計な行があるかを確かめられないときの印。
unverifiable_stdout_mark='(標準出力を確かめられない)'

# 標準入力の行を照らした印(このファイルの冒頭)を出す。行が 1 つも無ければ何も出さない。
extra_line_mark_of() {
  local extra_status=0
  grep -vE "$denied_line_pattern" >/dev/null || extra_status=$?
  case "$extra_status" in
    0) printf '(標準出力に余計な行)' ;;
    1) ;;
    *) printf '%s' "$unverifiable_stdout_mark" ;;
  esac
}

# 最後の行を除いた残りを照らした印(`extra_line_mark_of`)を出す。最後の行を除けなければ `unverifiable_stdout_mark` を出す。
#
# $1 検出器の標準出力
extra_line_mark_before_last_of() {
  local before_last
  # Why(後ろに x を足して外す): コマンド置換は末尾の改行を落とすので、最後の行のすぐ前の空行が見えなくなる。
  before_last="$(sed '$d' <<<"$1" && printf x)" || {
    printf '%s' "$unverifiable_stdout_mark"
    return 0
  }
  printf '%s' "${before_last%x}" | extra_line_mark_of
}

# 決められる側の要約のうち、`pass` / `deny` の後ろに続く部分(このファイルの冒頭)を出す。
#
# $1 検出器の標準出力
checked_versions_summary_of() {
  printf '%s denied=%s%s' "$(counts_of "$1")" "$(denied_of "$1")" "$(extra_line_mark_before_last_of "$1")"
}

# 偽の index の根と設定を渡して検出器を走らせる。
#
# $1 index の根のディレクトリ
# $2 設定ファイル(`-` なら渡さず、このリポジトリの .cargo/config.toml を読ませる)
# $3 以降 検出器へ渡す引数
run_detector() {
  local index_root="$1" config="$2"
  shift 2
  run_with_config LOCK_PUBLISH_AGE_CONFIG "$config" \
    env LOCK_PUBLISH_AGE_INDEX_URL="file://$index_root" bash "$detector" "$@"
}

# 渡したコマンドを走らせ、その終了コードごとの要約(このファイルの冒頭)を出す。標準エラーは `$run_stderr` に残す。
#
# $@ 走らせるコマンドと引数(`run_detector` か、それを包んだもの・その代わりの `finish_with_lines`・
#    `finish_with_lines_after_stderr_line`)
summary_of_command() {
  local output status=0
  output="$("$@" 2>"$run_stderr")" || status=$?
  case "$status" in
    0) printf 'pass %s' "$(checked_versions_summary_of "$output")" ;;
    1) printf 'deny %s' "$(checked_versions_summary_of "$output")" ;;
    2) printf 'broken%s' "$(printf '%s' "$output" | extra_line_mark_of)" ;;
    *) printf 'exit%s' "$status" ;;
  esac
}

# 渡したコマンドを走らせ、`exit=<終了コード> stdout=<標準出力の行を | でつないだもの>` を出す(末尾の空行は出さない)。標準エラーは
# `$run_stderr` に残す。
#
# $@ 走らせるコマンドと引数(`run_detector` か、それを包んだもの・その代わりの `finish_with_lines_after_stderr_line`)
stdout_summary_of_command() {
  local output status=0
  output="$("$@" 2>"$run_stderr")" || status=$?
  printf 'exit=%s stdout=%s' "$status" "$(paste -sd '|' - <<<"$output")"
}

# 渡した行を標準出力に出し、渡した終了コードを返す。
#
# $1   終了コード
# $2.. 標準出力に出す行
finish_with_lines() {
  local status="$1"
  shift
  printf '%s\n' "$@"
  return "$status"
}

# 渡した 1 行を標準エラーに出してから、残りの引数で `finish_with_lines` を呼び、その終了コードを返す。
#
# $1   標準エラーに出す行
# $2.. `finish_with_lines` へ渡す引数
finish_with_lines_after_stderr_line() {
  local stderr_line="$1"
  shift
  printf '%s\n' "$stderr_line" >&2
  finish_with_lines "$@"
}

# 検出器を走らせ(`run_detector`)、終了コードごとの要約を出す(`summary_of_command`)。標準エラーは `$run_stderr` に残す。
#
# $@ `run_detector` へ渡す引数
summary_of() {
  summary_of_command run_detector "$@"
}

# 渡したコマンドを走らせ、終了コードごとの要約を出す(`summary_of_command`)。要約が `broken` なら、理由の行を照らした結果
# ` reason=<yes|no|unverifiable>` を後ろに足す(照らし方はこのファイルの冒頭)。標準エラーは `$run_stderr` に残す。
#
# $1   標準エラーに出るはずの理由の行の全体
# $2.. 走らせるコマンドと引数(`run_detector` か、それを包んだもの)
undecidable_summary_of_command() {
  local reason_line="$1" summary
  shift
  summary="$(summary_of_command "$@")"
  if [ "$summary" != broken ]; then
    printf '%s' "$summary"
    return 0
  fi
  printf 'broken reason=%s' "$(line_presence_of "$run_stderr" "$reason_line")"
}

# 検出器を走らせ(`run_detector`)、要約に理由の行を照らした結果を足して出す(`undecidable_summary_of_command`)。標準エラーは
# `$run_stderr` に残す。
#
# $1   標準エラーに出るはずの理由の行の全体
# $2.. `run_detector` へ渡す引数
undecidable_summary_of() {
  local reason_line="$1"
  shift
  undecidable_summary_of_command "$reason_line" run_detector "$@"
}

# PATH の先頭に値を足して検出器を走らせる(`run_detector`)。
#
# $1   PATH の先頭に足す値(`failing_program_path_prefix` などが出すもの)
# $2.. `run_detector` へ渡す引数
run_detector_with_path_prefix() {
  local path_prefix="$1"
  shift
  PATH="$path_prefix$PATH" run_detector "$@"
}

# 1 回目だけを置いた時点の PATH で見つかる本物の `comm` へ受け取った引数のまま渡し、2 回目からは何も出さずに 1 で終わる偽の
# `comm` を、`<置き場>/comm-failing-after-first-bin/` に置き、PATH の先頭に足す値を出す。1 回目かは置き場の `comm-called-once` の
# 印で見る。置いた時点の PATH に `comm` が無い・置けなければ 1 を返す。
#
# $1 置き場のディレクトリ
comm_failing_after_first_path_prefix_of() {
  local called_once="$1/comm-called-once"
  intercepting_program_path_prefix_in "$1/comm-failing-after-first-bin" comm <<SH
[ ! -e $(printf '%q' "$called_once") ] || exit 1
: >$(printf '%q' "$called_once")
SH
}

# 引数が committer の時刻の書式(`%ct`)を含めば 0 を、含まなければ 1 を返す。
#
# $1 引数
has_committer_time_format() {
  [[ "$1" == *%ct* ]]
}

# 引数が sort の欄の区切りのオプション(`-t` か `--field-separator` で始まる)なら 0 を、そうでなければ 1 を返す。
#
# $1 引数
is_field_separator_option() {
  [[ "$1" == -t* || "$1" == --field-separator* ]]
}

# 引数が今あるファイルを指せば 0 を、そうでなければ 1 を返す。
#
# $1 引数
is_existing_file() {
  [ -e "$1" ]
}

# 受け取った引数を 1 つずつ渡した関数で見て、当たる引数が渡した数以上あれば、読めなかったと言って 2 で終わり、それ以外は置いた時点の
# PATH で見つかる同じ名前の本物のプログラムへ受け取った引数のまま渡す偽物を、
# `<置き場>/<名前>-failing-on-matching-arguments-bin/` に置き、PATH の先頭に足す値を出す。置いた時点の PATH に同じ名前のプログラムが無い・渡した関数が無い・置けなければ 1 を返す。
#
# $1 置き場のディレクトリ
# $2 プログラムの名前
# $3 落ちるのに要る、当たる引数の数
# $4 引数を 1 つ受け取り、当たれば 0 を返す関数の名前(定義を偽物へ写すので、ほかの関数や変数を使わないもの)
program_failing_on_matching_arguments_path_prefix_of() {
  local predicate
  predicate="$(declare -f "$4")" || return 1
  intercepting_program_path_prefix_in "$1/$2-failing-on-matching-arguments-bin" "$2" <<SH
$predicate
matching=0
for argument in "\$@"; do
  ! $4 "\$argument" || matching=\$((matching + 1))
done
[ "\$matching" -lt $3 ] || { echo $(printf '%q' "$2: cannot open") >&2; exit 2; }
SH
}

# 検出器と、それが読み込む lib を、元と同じ根からのパスで写したツリーを置き、渡した lib を除く。置けない・除く lib がツリーに
# 無ければ 1 を返す。
#
# $1 置くツリー
# $2 除く lib の根からのパス(省くと除かない)
place_detector_tree() {
  place_script_dir_copies "$repo_root" "$1" .github/scripts .github/scripts/lib harness/deps/lib harness/githooks/lib || return 1
  [ "$#" -lt 2 ] || rm -- "$1/$2"
}

# --- 足した時刻で見る ---

start_repo r1
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
report "pass commits=1 checked=1 denied=" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R1 期間を経てから足した版は通す。最後の行に件数"

start_repo r2
write_lock base@1.0.0 old@1.0.0 young@1.0.0
commit_at "$added_at" "adds old and young"
report "deny commits=1 checked=2 denied=young@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R2 足した時点で経ていなければ今でも落とす。同時に足した古い版は報告しない"

start_repo r3
write_lock base@1.0.0 young@1.0.0
commit_at "$added_at" "adds young"
write_lock base@1.0.0 old@1.0.0 young@1.0.0
commit_at "$later" "adds old"
report "deny commits=2 checked=2 denied=young@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R3 後から lock を変えるコミットがあっても足した時刻で見る"

start_repo r4
git checkout -q -b topic || exit 1
write_lock base@1.0.0 young@1.0.0
commit_at "$added_at" "adds young on topic"
git checkout -q pr || exit 1
note_at "$next_day" "note on pr"
merge_at "$later" topic base@1.0.0 young@1.0.0
report "deny commits=3 checked=1 denied=young@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R4 枝で足した版はマージでなく枝の時刻で見る"

# --- 範囲で足し、head にあり base に無い版だけを確かめる ---

start_repo r5
write_lock base@1.0.0 fresh@1.0.0 young@1.0.0
commit_at "$added_at" "adds fresh and young"
git checkout -q main || exit 1
write_lock base@1.0.0 young@1.0.0
commit_at "$added_at" "main adds young"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R5 main と PR が同じ版を足したら確かめない(対照 fresh)"

start_repo r6
write_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "adds fresh"
git checkout -q main || exit 1
write_lock base@1.0.0 young@1.0.0
commit_at "$added_at" "main adds young"
git checkout -q pr || exit 1
merge_at "$later" main base@1.0.0 fresh@1.0.0 young@1.0.0
report "deny commits=2 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R6 main を取り込むマージが持ち込んだ版は確かめない(対照 fresh)"

start_repo r7 young@1.0.0
write_lock base@1.0.0 fresh@1.0.0 young@1.0.0
commit_at "$added_at" "adds fresh"
git checkout -q main || exit 1
write_lock base@1.0.0
commit_at "$added_at" "main removes young"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R7 main で消した版を PR が持ち続けても確かめない(対照 fresh)"

start_repo r8
write_lock base@1.0.0 young@1.0.0
commit_at "$added_at" "adds young"
write_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "replaces young with fresh"
report "deny commits=2 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R8 範囲で足して消した版は確かめない(対照 fresh)"

start_repo r9 a@1.0.0
write_lock a@1.1.0 base@1.0.0
commit_at "$added_at" "bumps a"
report "deny commits=1 checked=1 denied=a@1.1.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R9 版上げは新しい版を足したと読む"

start_repo r10
note_at "$added_at" "first note"
note_at "$later" "second note"
report "pass commits=2 checked=0 denied=" "$(summary_of "$missing_index" "$fourteen_days" main pr)" \
  "R10 lock を変えるコミットが無ければ index を読めなくても通す"

start_repo r11
note_at "$added_at" "first note"
write_lock base@1.0.0 old@1.0.0
commit_at "$later" "adds old"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: old の版の一覧を file://$missing_index から読めない" \
  "$missing_index" "$fourteen_days" main pr)" \
  "R11 R10 と同じ読めない index で lock を変えれば exit 2(R10 の対照)"

# --- source ---

start_repo r12
write_lock base@1.0.0 fresh@1.0.0 gitdep@1.0.0@git
commit_at "$added_at" "adds fresh and gitdep"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R12 git 依存は確かめない(対照 fresh)"

start_repo r13
write_lock base@1.0.0 fresh@1.0.0 localdep@0.1.0@path
commit_at "$added_at" "adds fresh and localdep"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "R13 path 依存は確かめない(対照 fresh)"

start_repo r14
write_lock base@1.0.0 old@1.0.0 other@1.0.0@other
commit_at "$added_at" "adds old and other"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: other 1.0.0 の source 'registry+https://example.invalid/index' は crates.io 以外の registry で、公開の時刻を読む先が無い" \
  "$index" "$fourteen_days" main pr)" \
  "R14 crates.io 以外の registry は exit 2"

# --- 期間 ---

start_repo r15
write_lock base@1.0.0 four@1.0.0 old@1.0.0 two@1.0.0
commit_at "$added_at" "adds four, old and two"
report "deny commits=1 checked=3 denied=two@1.0.0" "$(summary_of "$index" "$three_days" main pr)" \
  "R15 期間は設定の日数(3 days)で決まる"
report "deny commits=1 checked=3 denied=four@1.0.0,two@1.0.0" "$(summary_of "$index" - main pr)" \
  "R16 差し替えなければ .cargo/config.toml(14 日)を読む"

start_repo r17
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $no_age の [registry] の global-min-publish-age を \"N days\" として 1 つ読めない" \
  "$index" "$no_age" main pr)" \
  "R17 設定に期間が無ければ exit 2"

nocasematch_label='R26 BASHOPTS で nocasematch を受け継いで呼んでも、大文字の 3 DAYS を日数として読まず exit 2'
if nocasematch_inherited_from_bashopts; then
  start_repo r26
  write_lock base@1.0.0 four@1.0.0
  commit_at "$added_at" "adds four"
  report "broken reason=yes" "$(undecidable_summary_of_command "lock-publish-age: $upper_days の [registry] の global-min-publish-age を \"N days\" として 1 つ読めない" \
    run_with_config LOCK_PUBLISH_AGE_CONFIG "$upper_days" \
    env LOCK_PUBLISH_AGE_INDEX_URL="file://$index" BASHOPTS=nocasematch bash "$detector" main pr)" \
    "$nocasematch_label"
else
  report_skipped_nocasematch_cases "$nocasematch_label"
fi

# --- index ---

start_repo r18
write_lock base@1.0.0 old@9.9.9
commit_at "$added_at" "adds old 9.9.9"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: old 9.9.9 が index に無い" "$index" "$fourteen_days" main pr)" \
  "R18 index に無い版は exit 2"

start_repo r19
write_lock base@1.0.0 old@2.0.0
commit_at "$added_at" "adds old 2.0.0"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: old 2.0.0 の pubtime が無い・読めない" "$index" "$fourteen_days" main pr)" \
  "R19 pubtime の無い版は exit 2"

start_repo r20
write_lock base@1.0.0 missing@1.0.0
commit_at "$added_at" "adds missing"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: missing の版の一覧を file://$index から読めない" \
  "$index" "$fourteen_days" main pr)" \
  "R20 index に crate のファイルが無ければ exit 2"

# --- 引数と範囲 ---

start_repo r21
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
report "broken reason=yes" \
  "$(undecidable_summary_of '  bash .github/scripts/lock-publish-age.sh <base> <head>' "$index" "$fourteen_days" main)" \
  "R21 引数が 2 つでなければ使い方を出して exit 2"

start_repo r22
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: <head> の 'no-such-revision' をコミットへ解決できない" \
  "$index" "$fourteen_days" main no-such-revision)" \
  "R22 解決できない rev は exit 2"

start_repo r23-source
note_at "$added_at" "first note"
write_lock base@1.0.0 old@1.0.0
commit_at "$later" "adds old"
git clone -q --depth 2 --branch pr "file://$work/r23-source" "$work/r23" || exit 1
enter_repo "$work/r23"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: 浅いクローンでは範囲を辿り切れず 足した版 を取りこぼしうるので止める(全履歴を取ってから走らせる)" \
  "$index" "$fourteen_days" HEAD~1 HEAD)" \
  "R23 浅いクローンは exit 2"

# --- Cargo.lock の読み方 ---

start_repo r24
write_lock base@1.0.0 noversion@ old@1.0.0
commit_at "$added_at" "adds noversion and old"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "R24 version の無い [[package]] は exit 2"

start_repo r25
mkdir -p nested || exit 1
(cd nested && write_lock old@1.0.0) || exit 1
commit_at "$added_at" "adds nested lock"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) がルート以外の Cargo.lock を変えている(ルートの Cargo.lock だけを確かめるので止める)" \
  "$index" "$fourteen_days" main pr)" \
  "R25 ルート以外の Cargo.lock を変えたら exit 2"


# --- Green の後に足した境界と網羅 ---

publish ed/ge/edge edge 1.0.0 '2020-02-16T00:00:00Z'
publish wa/si/wasi wasi 0.11.0 "$long_ago"
publish wa/si/wasi wasi 0.11.0+wasi-snapshot-preview1 "$two_days_before"

start_repo g1
write_lock base@1.0.0 edge@1.0.0
commit_at "$added_at" "adds edge"
report "pass commits=1 checked=1 denied=" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G1 公開からちょうど期間を経た時点で足した版は通す"

start_repo g2
write_lock base@1.0.0 edge@1.0.0
commit_at '2020-02-29T23:59:59Z' "adds edge"
report "deny commits=1 checked=1 denied=edge@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G2 期間に 1 秒足りない時点で足した版は落とす"

start_repo g3
write_lock base@1.0.0 fresh@1.0.0
printf '\n[[patch.unused]]\nname = "unused"\nversion = "1.0.0"\nsource = "%s"\n' "$crates_io_source" >>Cargo.lock
commit_at "$added_at" "adds fresh and an unused patch"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G3 [[patch.unused]] は確かめない(対照 fresh)"

start_repo g4
write_lock base@1.0.0 wasi@0.11.0+wasi-snapshot-preview1
commit_at "$added_at" "adds wasi"
report "deny commits=1 checked=1 denied=wasi@0.11.0+wasi-snapshot-preview1" \
  "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G4 build metadata 付きの版は、metadata を含めた版で index を引く"

mkdir -p "$work/g5" || exit 1
git -C "$work/g5" init -q -b main || exit 1
enter_repo "$work/g5"
note_at "$based_at" "base without Cargo.lock"
git checkout -q -b pr || exit 1
write_lock fresh@1.0.0 old@1.0.0
commit_at "$added_at" "adds the first Cargo.lock"
report "deny commits=1 checked=2 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G5 Cargo.lock の無い親から作ったコミットは、lock のすべての版を足したと読む"

start_repo g6
mkdir -p ネスト || exit 1
(cd ネスト && write_lock old@1.0.0) || exit 1
commit_at "$added_at" "adds a lock under a non-ASCII directory"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) がルート以外の Cargo.lock を変えている(ルートの Cargo.lock だけを確かめるので止める)" \
  "$index" "$fourteen_days" main pr)" \
  "G6 非 ASCII のディレクトリの Cargo.lock を変えたら exit 2"

publish ab/cd/abcde abcde 1.0.0 "$long_ago"

start_repo g7
write_lock 'abcd{e}@1.0.0' base@1.0.0
commit_at "$added_at" "adds a crate whose name is a curl glob"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: crate の名前 'abcd{e}' が crates.io の文字種(英数字・_・-)でない" \
  "$index" "$fourteen_days" main pr)" \
  "G7 crates.io の文字種でない crate 名は index を引かずに exit 2(glob が指す abcde は期間を経ている)"

# --- 実装の検証の後に足した、止める枝ごとのケース ---

start_repo g8
git checkout -q -b topic || exit 1
note_at "$added_at" "note on topic"
git checkout -q pr || exit 1
mkdir -p nested || exit 1
(cd nested && write_lock old@1.0.0) || exit 1
merge_at "$later" topic base@1.0.0
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) がルート以外の Cargo.lock を変えている(ルートの Cargo.lock だけを確かめるので止める)" \
  "$index" "$fourteen_days" main pr)" \
  "G8 マージコミットだけがルート以外の Cargo.lock を足しても exit 2"

start_repo g9
git checkout -q -b topic || exit 1
write_lock base@1.0.0 noversion@
commit_at "$added_at" "adds noversion on topic"
git checkout -q pr || exit 1
note_at "$next_day" "note on pr"
merge_at "$later" topic base@1.0.0 old@1.0.0
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse topic) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G9 範囲の途中のコミットの Cargo.lock を読めなければ、先端で直っていても exit 2(先端で足した old は期間を経ている)"

start_repo g10
write_lock base@1.0.0 fresh@1.0.0 localdep@@path
commit_at "$added_at" "adds fresh and a path package without version"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G10 version の無い path の [[package]] は、確かめない source でも exit 2"

start_repo g11
printf '\n[[package]] \nname = "old"\nversion = "1.0.0"\nsource = "%s"\nchecksum = "%s"\n' \
  "$crates_io_source" "$checksum" >>Cargo.lock
commit_at "$added_at" "adds old under a heading with a trailing space"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G11 [[package]] と読めない package の見出しは exit 2(old は期間を経ている)"

start_repo g12
printf '\n[[package]]\nversion = "1.0.0"\nsource = "%s"\nchecksum = "%s"\n' "$crates_io_source" "$checksum" \
  >>Cargo.lock
commit_at "$added_at" "adds a crates.io package without name"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G12 name の無い crates.io の [[package]] は exit 2"

# --- PR の bot レビューの後に足したケース ---

start_repo g13
printf '\n[[package]]\nname = "fresh"\nversion = "1.0.0"\n"source" = "%s"\nchecksum = "%s"\n' \
  "$crates_io_source" "$checksum" >>Cargo.lock
commit_at "$added_at" "adds fresh with a double-quoted source key"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G13 [[package]] の中の \"source\" のような引用符付きのキーは、source の無い path と読まずに exit 2"

start_repo g14
printf "\n[[package]]\nname = \"fresh\"\nversion = \"1.0.0\"\n'source' = \"%s\"\nchecksum = \"%s\"\n" \
  "$crates_io_source" "$checksum" >>Cargo.lock
commit_at "$added_at" "adds fresh with a single-quoted source key"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G14 [[package]] の中の 'source' のような引用符付きのキーも exit 2"

start_repo g15
write_lock base@1.0.0 fresh@1.0.0 gitdep@1.0.0@git
printf 'dependencies = [\n "gitdep 1.0.0 (git+https://github.com/example/gitdep?branch=main#%s)",\n]\n' \
  "${checksum:0:40}" >>Cargo.lock
commit_at "$added_at" "adds fresh and gitdep with a dependency entry holding '='"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G15 dependencies の要素の文字列が = を含んでも、引用符付きのキーと読まない(対照 fresh)"

# CI と同じく、PR を main へマージしたコミットを取り出し、ワークフローが渡す引数で走らせる。
start_repo g16
git checkout -q main || exit 1
write_lock base@1.0.0 young@1.0.0
commit_at "$added_at" "main adds young"
git checkout -q pr || exit 1
merge_at "$added_at" main base@1.0.0 young@1.0.0
write_lock base@1.0.0 fresh@1.0.0 young@1.0.0
commit_at "$added_at" "adds fresh"
git checkout -q main || exit 1
write_lock base@1.0.0
commit_at "$next_day" "main removes young"
git checkout -q --detach main || exit 1
merge_at "$later" pr base@1.0.0 fresh@1.0.0
workflow_args="$(sed -n 's|^[[:space:]]*run: bash \.github/scripts/lock-publish-age\.sh ||p' \
  "$repo_root/.github/workflows/lock-publish-age.yml")"
read -ra g16_args <<<"$workflow_args"
report "deny commits=3 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" "${g16_args[@]}")" \
  "G16 ワークフローの引数では、PR が main を取り込んだ後に main が消した版を確かめない。マージでも足した fresh は PR のコミットの時刻で見る"

# --- 確かめる版の一覧を読めないとき ---

start_repo g17
path_package_count=1200
path_packages=()
for ((n = 0; n < path_package_count; n++)); do
  path_packages+=("$(printf 'p%05d@0.1.0@path' "$n")")
done
write_lock base@1.0.0 fresh@1.0.0 "${path_packages[@]}"
commit_at "$added_at" "adds fresh and path packages"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G17 path の版を 1200 件と期間を経ていない fresh を足せば、確かめる版の一覧がパイプの容量を超えても fresh を落とす"

to_check_overflow_label='G18 G17 のリポジトリを一時ファイルを書けなくして走らせると、足した版 0 件として通さず、確かめる版の一覧を 1 行も読めないことを出して決められないとする'
path_package_record="$(printf 'p%05d\x1f0.1.0\x1f\x1f%s\x1f%s' 0 "$(git show -s --format=%ct pr)" "$(git rev-parse pr)")"
# 検出器が書けるファイルの大きさの上限(KiB)。16 KiB = 16384 バイトで、`lock-publish-age-cases-cases.sh` の偽の `git` が書く
# ファイルの大きさ(`git_temp_file_bytes` バイト)以上、かつ確かめる版の一覧の here-string の大きさより小さい。
to_check_overflow_file_size_limit_kib=16
to_check_overflow_premise=no
here_string_readable_with_file_size_limit "$to_check_overflow_file_size_limit_kib" "$(git show pr:Cargo.lock)" &&
  ! here_string_readable_with_file_size_limit "$to_check_overflow_file_size_limit_kib" "$(repeated_lines_of "$((path_package_count + 1))" "$path_package_record")" &&
  to_check_overflow_premise=yes
if [ "$to_check_overflow_premise" = no ]; then
  report_skipped_cases "$to_check_overflow_file_size_limit_kib KiB を超えるファイルを書けない bash で、その Cargo.lock の here-string が通り、pr のハッシュと committer の時刻で組んだ path の版の記録を $((path_package_count + 1)) 行並べた here-string が落ちる、が成り立たない" \
    "$to_check_overflow_label"
else
  to_check_overflow_summary="$(undecidable_summary_of_command 'lock-publish-age: 確かめる版の一覧を 1 行も読めない' \
    run_with_file_size_limit "$to_check_overflow_file_size_limit_kib" run_detector "$index" "$fourteen_days" main pr)"
  report "broken reason=yes" "$to_check_overflow_summary" "$to_check_overflow_label"
fi

start_repo g19 young@1.0.0
write_lock base@1.0.0
commit_at "$added_at" "removes young"
write_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "adds fresh"
report "deny commits=2 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G19 版を消すだけのコミットは足した版 0 件として読み、止めずに後のコミットの期間を経ていない fresh を落とす"

start_repo g20
write_lock base@1.0.0 localdep@0.1.0@path
commit_at "$added_at" "adds localdep"
report "pass commits=1 checked=0 denied=" "$(summary_of "$missing_index" "$fourteen_days" main pr)" \
  "G20 path の版だけを足すコミットは、確かめる crates.io の版 0 件として index を読めなくても通す"

start_repo g21
write_lock base@1.0.0 young@1.0.0
commit_at "$added_at" "adds young"
write_lock base@1.0.0
commit_at "$added_at" "removes young"
report "pass commits=2 checked=0 denied=" "$(summary_of "$missing_index" "$fourteen_days" main pr)" \
  "G21 範囲の中で足して消した版は、確かめる版 0 件として index を読めなくても通す"

# --- 決められない側の出どころごとのケース ---

start_repo g22
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
shallow_failing_path="$(failing_program_path_prefix "$work/fakes/g22" git --is-shallow-repository)" || exit 1
report "broken reason=yes" "$(undecidable_summary_of_command "lock-publish-age: 浅いクローンかを git から読めないので止める(足した版 を取りこぼしうるかを決められない)" \
  run_detector_with_path_prefix "$shallow_failing_path" "$index" "$fourteen_days" main pr)" \
  "G22 浅いクローンかを git から読めなければ、そのことを出して exit 2"

start_repo g23
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: <base> の 'no-such-revision' をコミットへ解決できない" \
  "$index" "$fourteen_days" no-such-revision pr)" \
  "G23 解決できない base の rev は exit 2"

start_repo g24
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $work/no-such-config.toml を読めない" \
  "$index" "$work/no-such-config.toml" main pr)" \
  "G24 設定ファイルを読めなければ exit 2"

start_repo g25
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
rev_list_failing_path="$(failing_program_path_prefix "$work/fakes/g25" git rev-list)" || exit 1
report "broken reason=yes" "$(undecidable_summary_of_command "lock-publish-age: $(git rev-parse main)..$(git rev-parse pr) のコミットを辿れない" \
  run_detector_with_path_prefix "$rev_list_failing_path" "$index" "$fourteen_days" main pr)" \
  "G25 範囲のコミットを git から辿れなければ exit 2"

start_repo g26
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
write_lock base@1.0.0 old@1.0.0 second@1.0.0
commit_at "$next_day" "adds second"
diff_tree_failing_path="$(failing_program_path_prefix "$work/fakes/g26" git diff-tree)" || exit 1
report "broken reason=yes" "$(undecidable_summary_of_command "lock-publish-age: $(git rev-parse pr~1) で変えたファイルを読めない" \
  run_detector_with_path_prefix "$diff_tree_failing_path" "$index" "$fourteen_days" main pr)" \
  "G26 コミットで変えたファイルを git から読めなければ exit 2"

# 壊れた lock のコミットは範囲の外で base でもないので、範囲のコミットの親としてだけ読まれる。
start_repo g27
write_lock base@1.0.0 noversion@
commit_at "$added_at" "breaks the lock"
git checkout -q main || exit 1
git merge -q --ff-only pr || exit 1
write_lock base@1.0.0
commit_at "$next_day" "mends the lock on main"
git checkout -q pr || exit 1
write_lock base@1.0.0 old@1.0.0
commit_at "$later" "adds old"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr~1) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G27 範囲の外にある base でない親の Cargo.lock を読めなければ exit 2"

start_repo g28
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
write_lock base@1.0.0 old@1.0.0 second@1.0.0
commit_at "$next_day" "adds second"
committer_time_failing_path="$(program_failing_on_matching_arguments_path_prefix_of "$work/fakes/g28" git 1 has_committer_time_format)" || exit 1
report "broken reason=yes" "$(undecidable_summary_of_command "lock-publish-age: $(git rev-parse pr~1) の committer の時刻を読めない" \
  run_detector_with_path_prefix "$committer_time_failing_path" "$index" "$fourteen_days" main pr)" \
  "G28 コミットの committer の時刻を git から読めなければ exit 2"

start_repo g29
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
write_lock base@1.0.0 old@1.0.0 second@1.0.0
commit_at "$next_day" "adds second"
comm_failing_path="$(failing_program_path_prefix "$work/fakes/g29" comm)" || exit 1
report "broken reason=yes" "$(undecidable_summary_of_command "lock-publish-age: $(git rev-parse pr~1) で足した [[package]] を比べられない" \
  run_detector_with_path_prefix "$comm_failing_path" "$index" "$fourteen_days" main pr)" \
  "G29 コミットで足した [[package]] を比べられなければ exit 2"

start_repo g30
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
time_sort_failing_path="$(program_failing_on_matching_arguments_path_prefix_of "$work/fakes/g30" sort 1 is_field_separator_option)" || exit 1
report "broken reason=yes" "$(undecidable_summary_of_command "lock-publish-age: 足した版を、足した時刻の早い順に並べられない" \
  run_detector_with_path_prefix "$time_sort_failing_path" "$index" "$fourteen_days" main pr)" \
  "G30 足した版を足した時刻の順に並べられなければ exit 2"

# head はマージで、壊れた lock を範囲の外の 1 つ目の親と同じまま持つので、head としてだけ読まれる。
start_repo g31
write_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "adds fresh"
git checkout -q -b broken-lock main || exit 1
write_lock base@1.0.0 noversion@
commit_at "$added_at" "breaks the lock outside the range"
git checkout -q main || exit 1
git merge -q --ff-only broken-lock || exit 1
write_lock base@1.0.0
commit_at "$next_day" "mends the lock on main"
git checkout -q broken-lock || exit 1
merge_at "$later" pr base@1.0.0 noversion@
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse broken-lock) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main broken-lock)" \
  "G31 head の Cargo.lock が範囲の外から受け継いだまま読めなければ exit 2"

# pr は base の親から分けたので、壊れた lock は base としてだけ読まれる。
start_repo g32
write_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "adds fresh"
git checkout -q main || exit 1
write_lock base@1.0.0 noversion@
commit_at "$added_at" "breaks the lock on main"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse main) の Cargo.lock の [[package]] を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G32 base の Cargo.lock を読めなければ exit 2"

# 範囲で lock を変えるコミットは 1 つなので、1 回目の comm はそのコミットで足した版を、2 回目は base と head を比べる。
start_repo g33
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
second_comm_failing_path="$(comm_failing_after_first_path_prefix_of "$work/fakes/g33")" || exit 1
report "broken reason=yes" "$(undecidable_summary_of_command "lock-publish-age: $(git rev-parse main) と $(git rev-parse pr) の Cargo.lock の [[package]] を比べられない" \
  run_detector_with_path_prefix "$second_comm_failing_path" "$index" "$fourteen_days" main pr)" \
  "G33 base と head の [[package]] を比べられなければ exit 2"

start_repo g34
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
narrowing_awk_failing_path="$(program_failing_on_matching_arguments_path_prefix_of "$work/fakes/g34" awk 2 is_existing_file)" || exit 1
report "broken reason=yes" "$(undecidable_summary_of_command "lock-publish-age: 確かめる版を絞れない" \
  run_detector_with_path_prefix "$narrowing_awk_failing_path" "$index" "$fourteen_days" main pr)" \
  "G34 確かめる版を絞れなければ exit 2"

put_index_line "$index" ga/rb/garbled 'not json'

start_repo g35
write_lock base@1.0.0 garbled@1.0.0
commit_at "$added_at" "adds garbled"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: garbled の版の一覧を JSON として読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G35 index の版の一覧を JSON として読めなければ exit 2"

# --- 標準出力の行 ---

start_repo g36
write_lock base@1.0.0 fresh@1.0.0 missing@1.0.0
commit_at "$added_at" "adds fresh and missing"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: missing の版の一覧を file://$index から読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G36 期間を経ていない版と index にファイルの無い crate の版を足せば、落とさずに exit 2 で、最後の件数の行を出さない"

start_repo g37
note_at "$based_at" "note before two"
write_lock base@1.0.0 two@1.0.0
commit_at "$added_at" "adds two"
adding_commit="$(git rev-parse pr)"
write_lock base@1.0.0 old@1.0.0 two@1.0.0
commit_at "$next_day" "adds old"
note_at "$later" "note after old"
git checkout -q main || exit 1
note_at "$next_day" "note on main"
denied_line="lock-publish-age: two 1.0.0 は $two_days_before の公開で、足したコミット $adding_commit（${added_at}）の時点で 3 日経っていない"
main_commit="$(git rev-parse main)"
pr_commit="$(git rev-parse pr)"
report "exit=1 stdout=$denied_line|lock-publish-age: ${main_commit:0:12}..${pr_commit:0:12} の 4 コミットを見て、足した版 2 件を確かめた" \
  "$(stdout_summary_of_command run_detector "$index" "$three_days" main pr)" \
  "G37 落とすときの標準出力は、期間を経ていない版の公開の時刻・足したコミット・その committer の時刻・設定の日数の行と、base と head の先頭 12 桁と件数の行だけ"

start_repo g38
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
git checkout -q main || exit 1
note_at "$next_day" "note on main"
main_commit="$(git rev-parse main)"
pr_commit="$(git rev-parse pr)"
report "exit=0 stdout=lock-publish-age: ${main_commit:0:12}..${pr_commit:0:12} の 1 コミットを見て、足した版 1 件を確かめた" \
  "$(stdout_summary_of_command run_detector "$index" "$fourteen_days" main pr)" \
  "G38 通すときの標準出力は、base と head の先頭 12 桁と件数の行だけ"

# --- 読み込む lib が無いとき ---

start_repo g39
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
place_detector_tree "$work/all-libs" || exit 1
report "pass commits=1 checked=1 denied=" \
  "$(detector="$work/all-libs/.github/scripts/lock-publish-age.sh" summary_of "$index" "$fourteen_days" main pr)" \
  "G39 読み込む lib がすべて在る写しは、期間を経た版を通す(G40〜G42 の対照)"

cases_before=$cases_reported
while IFS='|' read -r number lib; do
  [ -n "$lib" ] || continue
  place_detector_tree "$work/without-lib-$number" "$lib" || exit 1
  report exit127 \
    "$(detector="$work/without-lib-$number/.github/scripts/lock-publish-age.sh" summary_of "$index" "$fourteen_days" main pr)" \
    "$number 読み込む $lib が無ければ exit 127"
done <<'MISSING_LIBS'
G40|.github/scripts/lib/usage.sh
G41|.github/scripts/lib/commit-range.sh
G42|harness/deps/lib/publish-age.sh
MISSING_LIBS
report_cases_ran MISSING_LIBS "$cases_before"

# --- 決められる側の要約に付く印 ---

handmade_denied_line='lock-publish-age: two 1.0.0 は 2020-02-28T00:00:00Z の公開で、足したコミット 2222222222222222222222222222222222222222（2020-03-01T00:00:00Z）の時点で 3 日経っていない'
handmade_count_line='lock-publish-age: 000000000000..111111111111 の 1 コミットを見て、足した版 2 件を確かめた'
report "pass commits=1 checked=2 denied=(標準出力に余計な行)" \
  "$(summary_of_command finish_with_lines 0 '余計な行' "$handmade_count_line")" \
  "G43 件数の行の前に余計な行を出して 0 で終わるコマンドの要約は、標準出力に余計な行があることを示す"
report "deny commits=1 checked=2 denied=two@1.0.0(標準出力に余計な行)" \
  "$(summary_of_command finish_with_lines 1 "$handmade_denied_line" '余計な行' "$handmade_count_line")" \
  "G44 期間を経ていない版の行と件数の行の間に余計な行を出して 1 で終わるコマンドの要約は、標準出力に余計な行があることを示す"
report "pass commits=1 checked=2 denied=(標準出力に余計な行)" \
  "$(summary_of_command finish_with_lines 0 '' "$handmade_count_line")" \
  "G45 件数の行の前に空行を出して 0 で終わるコマンドの要約は、標準出力に余計な行があることを示す"

sed_failing_path="$(failing_program_path_prefix "$work/fakes/g46" sed)" || exit 1
report "pass commits=1 checked=2 denied=(標準出力を確かめられない)" \
  "$(PATH="$sed_failing_path$PATH" summary_of_command finish_with_lines 0 "$handmade_count_line" 2>/dev/null)" \
  "G46 件数の行だけを出して 0 で終わるコマンドの要約は、最後の行を除く sed が落ちれば、標準出力を確かめられないことを示す"

grep_failing_path="$(failing_program_path_prefix "$work/fakes/g47" grep)" || exit 1
report "pass commits=1 checked=2 denied=(標準出力を確かめられない)" \
  "$(PATH="$grep_failing_path$PATH" summary_of_command finish_with_lines 0 "$handmade_count_line" 2>/dev/null)" \
  "G47 件数の行だけを出して 0 で終わるコマンドの要約は、余計な行を探す grep が落ちれば、標準出力を確かめられないことを示す"

cases_before=$cases_reported
while IFS='|' read -r number flaw intact_part malformed_part; do
  [ -n "$malformed_part" ] || continue
  malformed_line=${handmade_denied_line/"$intact_part"/"$malformed_part"}
  report "deny commits=1 checked=2 denied=(標準出力に余計な行)" \
    "$(summary_of_command finish_with_lines 1 "$malformed_line" "$handmade_count_line")" \
    "$number 期間を経ていない版の行で、${flaw}、その行と件数の行を出して 1 で終わるコマンドの要約は、その版を並べず、標準出力に余計な行があることを示す"
done <<'MALFORMED_DENIED_LINES'
G50|公開の時刻の末尾に Z が無ければ|2020-02-28T00:00:00Z の公開|2020-02-28T00:00:00 の公開
G51|足したコミットのハッシュが 39 桁しか無ければ|コミット 2222222222222222222222222222222222222222（|コミット 222222222222222222222222222222222222222（
G52|committer の時刻が日付だけなら|（2020-03-01T00:00:00Z）|（2020-03-01）
G53|日数が数字でなければ|時点で 3 日|時点で 不明 日
G54|足したコミットのハッシュが 40 桁でも 16 進でない字があれば|コミット 2222222222222222222222222222222222222222（|コミット 222222222222222222222222222222222222222g（
G55|committer の時刻が括弧ごと無ければ|（2020-03-01T00:00:00Z）の時点|の時点
MALFORMED_DENIED_LINES
report_cases_ran MALFORMED_DENIED_LINES "$cases_before"

# --- 標準エラーを残すファイル ---

earlier_stderr_line='lock-publish-age: 前のケースが残した、走らせたコマンドが出す行より長い行'
own_stderr_line='lock-publish-age: 走らせたコマンドが出した行'
printf '%s\n' "$earlier_stderr_line" >"$run_stderr" || exit 1
summary_of_command finish_with_lines_after_stderr_line "$own_stderr_line" 0 "$handmade_count_line" >/dev/null
report "$own_stderr_line" "$(paste -sd '|' - <"$run_stderr")" \
  'G48 前のケースが標準エラーのファイルに行を残していても、`summary_of_command` で走らせた後に残るのは、走らせたコマンドが標準エラーに出した行だけ'

printf '%s\n' "$earlier_stderr_line" >"$run_stderr" || exit 1
stdout_summary_of_command finish_with_lines_after_stderr_line "$own_stderr_line" 0 "$handmade_count_line" >/dev/null
report "$own_stderr_line" "$(paste -sd '|' - <"$run_stderr")" \
  'G49 前のケースが標準エラーのファイルに行を残していても、`stdout_summary_of_command` で走らせた後に残るのは、走らせたコマンドが標準エラーに出した行だけ'

# --- Cargo が書き出す形でない Cargo.lock ---

fresh_fields="$(printf 'name = "fresh"\nversion = "1.0.0"\nsource = "%s"\nchecksum = "%s"' "$crates_io_source" "$checksum")"

# コミットの Cargo.lock を [[package]] として読めないときの理由の行を出す。
#
# $1 コミット
unreadable_lock_reason_of() {
  printf 'lock-publish-age: %s の Cargo.lock の [[package]] を読めない' "$(git rev-parse "$1")"
}

# Cargo.lock を、渡した版を並べた `#lock.toml` へのシンボリックリンクに置き換える。
#
# $@ 版(`write_lock` の $@)
write_linked_lock() {
  rm -f Cargo.lock || exit 1
  write_lock "$@"
  mv Cargo.lock '#lock.toml' || exit 1
  ln -s '#lock.toml' Cargo.lock || exit 1
}

cases_before=$cases_reported
while IFS='|' read -r number spelling heading; do
  [ -n "$heading" ] || continue
  start_repo "handwritten-heading-$number"
  printf '\n%s\n%s\n' "$heading" "$fresh_fields" >>Cargo.lock
  commit_at "$added_at" "adds fresh under a handwritten heading"
  report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr)" "$index" "$fourteen_days" main pr)" \
    "$number ${spelling}に書いた crates.io の版は、数えないまま通さずに exit 2"
done <<'HANDWRITTEN_HEADINGS'
G56|package の a を Unicode の escape で書いた見出し|[["p\u0061ckage"]]
G57|[root] の見出し|[root]
G71|[[package]] の後ろのコメントに [[patch.unused]] と書いた見出し|[[package]] # [[patch.unused]]
HANDWRITTEN_HEADINGS
report_cases_ran HANDWRITTEN_HEADINGS "$cases_before"

start_repo g58
printf 'version = 4\npackage = [{ name = "base", version = "1.0.0", source = "%s" }, { name = "fresh", version = "1.0.0", source = "%s" }]\n' \
  "$crates_io_source" "$crates_io_source" >Cargo.lock
commit_at "$added_at" "rewrites the lock as an inline array with fresh"
report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr)" "$index" "$fourteen_days" main pr)" \
  "G58 [[package]] をインラインの配列 package = [{ ... }] で書いた crates.io の版は、数えないまま通さずに exit 2"

start_repo g59
printf '\xef\xbb\xbf[[package]]\n%s\n\n[[package]]\nname = "base"\nversion = "1.0.0"\nsource = "%s"\nchecksum = "%s"\n' \
  "$fresh_fields" "$crates_io_source" "$checksum" >Cargo.lock
commit_at "$added_at" "adds fresh under the first heading after a BOM"
report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr)" "$index" "$fourteen_days" main pr)" \
  "G59 BOM のすぐ後の [[package]] に書いた crates.io の版は、数えないまま通さずに exit 2"

start_repo g60
printf '\n[[package]]\n%s\nnote = """\nsource = "git+https://github.com/example/fresh#%s"\n"""\n' \
  "$fresh_fields" "${checksum:0:40}" >>Cargo.lock
commit_at "$added_at" "adds fresh with a git source inside a multi-line string"
report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr)" "$index" "$fourteen_days" main pr)" \
  "G60 [[package]] の複数行の文字列の中に git の source の行があっても、crates.io の版を git の版と読んで通さずに exit 2"

start_repo g61
write_linked_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "replaces the lock with a symbolic link"
report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr)" "$index" "$fourteen_days" main pr)" \
  "G61 Cargo.lock を # で始まる名前の lock へのシンボリックリンクにすれば、リンク先の版を数えないまま通さずに exit 2"

start_repo g62
write_lock base@1.0.0 fresh@1.0.0@path fresh@1.0.0
printf 'replace = "fresh 1.0.0"\n' >>Cargo.lock
lock_with_comment="$(sed '2a # 手書きのコメント' Cargo.lock)" || exit 1
printf '%s\n' "$lock_with_comment" >Cargo.lock
commit_at "$added_at" "adds a replaced fresh and a top comment"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G62 replace の行と冒頭の手書きのコメントのある lock は、Cargo が書き出す形として読み、期間を経ていない fresh を落とす(G56〜G61 の対照)"

# --- Cargo.lock を git から読む呼び出し ---

start_repo g63
printf '#lock.toml' >Cargo.lock
commit_at "$added_at" "replaces the lock with a file holding a path"
write_linked_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "turns the lock into a symbolic link of the same blob"
rm Cargo.lock || exit 1
printf '#lock.toml' >Cargo.lock
commit_at "$next_day" "turns the lock back into a file of the same blob"
report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr~1)" "$index" "$fourteen_days" main pr)" \
  "G63 範囲の途中のコミットが Cargo.lock を同じ blob のままシンボリックリンクに変えれば、変わっていないと読んで通さずに exit 2"

start_repo g64
write_linked_lock base@1.0.0
commit_at "$based_at" "links the lock on base"
git branch -q -f main pr || exit 1
write_linked_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "adds fresh behind the link"
report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr)" "$index" "$fourteen_days" main pr)" \
  "G64 base から Cargo.lock がシンボリックリンクなら、リンク先だけに足した版を数えないまま通さずに exit 2"

start_repo g65
write_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "adds fresh"
lock_blob="$(git rev-parse pr:Cargo.lock)" || exit 1
rm -f -- ".git/objects/${lock_blob:0:2}/${lock_blob:2}" || exit 1
! git cat-file -e "$lock_blob" 2>/dev/null || exit 1
report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr)" "$index" "$fourteen_days" main pr)" \
  "G65 Cargo.lock の blob が git のオブジェクトの置き場に無ければ、Cargo.lock が無いと読んで通さずに exit 2"

start_repo g66
write_lock base@1.0.0 old@1.0.0
commit_at "$added_at" "adds old"
write_lock a@1.0.0 base@1.0.0 old@1.0.0
commit_at "$next_day" "adds a"
ls_tree_failing_path="$(failing_program_path_prefix "$work/fakes/g66" git ls-tree)" || exit 1
report "broken reason=yes" "$(undecidable_summary_of_command "$(unreadable_lock_reason_of pr~1)" \
  run_detector_with_path_prefix "$ls_tree_failing_path" "$index" "$fourteen_days" main pr)" \
  "G66 コミットの木の Cargo.lock の行を git から読めなければ、Cargo.lock が無いと読んで通さずに exit 2"

start_repo g67
mkdir sub || exit 1
write_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "adds fresh"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(cd sub && summary_of "$index" "$fourteen_days" main pr)" \
  "G67 Cargo.lock の無いサブディレクトリから呼んでも、ルートの Cargo.lock を読み、期間を経ていない fresh を落とす"

# --- 値の escape と、読めない所の行 ---

cases_before=$cases_reported
while IFS='|' read -r number key plain_part escaped_part; do
  [ -n "$escaped_part" ] || continue
  start_repo "escaped-field-$number"
  printf '\n[[package]]\n%s\n' "${fresh_fields/"$plain_part"/"$escaped_part"}" >>Cargo.lock
  commit_at "$added_at" "adds fresh with an escaped $key"
  write_lock base@1.0.0 fresh@1.0.0
  commit_at "$later" "unescapes the $key"
  report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr~1)" "$index" "$fourteen_days" main pr)" \
    "$number $key を Unicode の escape で書いて足し、期間を経た後のコミットで直した版は、後のコミットで足したと読んで通さずに exit 2"
done <<'ESCAPED_FIELDS'
G68|name|"fresh"|"fre\u0073h"
G76|version|"1.0.0"|"1.0\u002e0"
G77|source|crates.io-index|crates.io\u002dindex
ESCAPED_FIELDS
report_cases_ran ESCAPED_FIELDS "$cases_before"

start_repo g69
printf '\n[root]\n%s\nnote = "x"\n' "$fresh_fields" >>Cargo.lock
commit_at "$added_at" "adds two lines Cargo does not write"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) の Cargo.lock の 11 行目が Cargo の書き出す形でない" \
  "$index" "$fourteen_days" main pr)" \
  "G69 Cargo が書き出す形でない行が 2 行ある Cargo.lock は、最初の行の番号を出して exit 2"

start_repo g70
write_linked_lock base@1.0.0 fresh@1.0.0
commit_at "$added_at" "replaces the lock with a symbolic link"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) の Cargo.lock が通常のファイルでない" \
  "$index" "$fourteen_days" main pr)" \
  "G70 Cargo.lock がシンボリックリンクなら、通常のファイルでないことを出して exit 2"

# --- 形の行を行の一部にだけ含む行と、止めない側 ---

cases_before=$cases_reported
while IFS='|' read -r number written_line; do
  [ -n "$written_line" ] || continue
  start_repo "line-inside-string-$number"
  printf '\n[[package]]\n%s\nnote = """%s\nsource = "git+https://github.com/example/fresh#%s"\n""" # %s\n' \
    "$fresh_fields" "$written_line" "${checksum:0:40}" "$written_line" >>Cargo.lock
  commit_at "$added_at" "adds fresh with a git source between lines ending like Cargo's"
  report "broken reason=yes" "$(undecidable_summary_of "$(unreadable_lock_reason_of pr)" "$index" "$fourteen_days" main pr)" \
    "$number 複数行の文字列を開く行と閉じる行が「${written_line}」で終わり、間に git の source の行があっても、crates.io の版を git の版と読んで通さずに exit 2"
done <<'LINES_INSIDE_STRING'
G72|checksum = "x"
G73| "x",
G74|version = 4
G75|#
LINES_INSIDE_STRING
report_cases_ran LINES_INSIDE_STRING "$cases_before"

start_repo g78
printf '\n[metadata]\n' >>Cargo.lock
commit_at "$based_at" "adds a table the detector does not read on base"
git branch -q -f main pr || exit 1
note_at "$added_at" "note on pr"
report "pass commits=1 checked=0 denied=" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G78 読めない Cargo.lock が main に既にあっても、Cargo.lock を変えない PR は止めずに通す"

start_repo g79
write_lock base@1.0.0 noversion@ old@1.0.0
commit_at "$added_at" "adds noversion and old"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: $(git rev-parse pr) の Cargo.lock の 11 行目の [[package]] の name か version を読めない" \
  "$index" "$fourteen_days" main pr)" \
  "G79 version の無い [[package]] の後ろに別の [[package]] が続く Cargo.lock は、version の無いほうの見出しの行の番号を出して exit 2"
numbered_lines="$(selected_line_count_of 行目 "$run_stderr")" || numbered_lines=数えられない
report 1 "$numbered_lines" \
  "G80 G79 の標準エラーで、読めない所の行の番号を言う行は 1 行だけ"

start_repo g81
write_lock base@1.0.0 fresh@1.0.0
chmod +x Cargo.lock || exit 1
commit_at "$added_at" "adds fresh to an executable lock"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G81 実行権限の付いた Cargo.lock は通常のファイルとして読み、期間を経ていない fresh を落とす"

start_repo g82
write_lock base@1.0.0 fresh@1.0.0
version_3_lock="$(sed 's/^version = 4$/version = 3/' Cargo.lock)" || exit 1
printf '%s\n' "$version_3_lock" >Cargo.lock
commit_at "$added_at" "adds fresh to a version 3 lock"
report "deny commits=1 checked=1 denied=fresh@1.0.0" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G82 version = 3 の Cargo.lock も読み、期間を経ていない fresh を落とす"

# --- head に残っていない版の source ---

start_repo g83
printf '\n[[package]]\n%s\n' "${fresh_fields/github.com/GITHUB.COM}" >>Cargo.lock
commit_at "$added_at" "adds fresh with an upper-case host"
write_lock base@1.0.0 fresh@1.0.0
commit_at "$later" "lowers the host"
report "broken reason=yes" "$(undecidable_summary_of "lock-publish-age: fresh 1.0.0 の source 'registry+https://GITHUB.COM/rust-lang/crates.io-index' は crates.io 以外の registry で、公開の時刻を読む先が無い" \
  "$index" "$fourteen_days" main pr)" \
  "G83 source のホスト名を大文字で書いて足し、期間を経た後のコミットで直した版は、後のコミットで足したと読んで通さずに exit 2"

start_repo g84
git checkout -q main || exit 1
write_lock base@1.0.0 other@1.0.0@other
commit_at "$added_at" "main adds other"
git checkout -q pr || exit 1
merge_at "$next_day" main base@1.0.0 other@1.0.0@other
write_lock base@1.0.0 old@1.0.0 other@1.0.0@other
commit_at "$later" "adds old"
report "pass commits=2 checked=1 denied=" "$(summary_of "$index" "$fourteen_days" main pr)" \
  "G84 main にある crates.io 以外の registry の版を、main を取り込むマージで受け取っても止めず、足した old だけを確かめて通す(G83 の対照)"

exit "$cases_failed"
