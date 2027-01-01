#!/usr/bin/env bash
#
# 検査できなかった理由の照らし方(`cases-allowlist.sh` の `run_unavailable_case`)と、隣のファイルを 1 つ除いた写しを走らせる
# ケース(`cases-allowlist.sh` の `run_without_neighbor_case`)と、判定(`cases-allowlist.sh` の `decision_of`)が標準出力の空を
# 0 バイトで読むかと、行の全体の照らし方(`cases-allowlist.sh` の `line_presence_of`)と、ケースごとの workspace での走らせ方
# (`cases-allowlist.sh` の `run_with_case_root` など)と、CPU 時間の上限を掛けた走らせ方(`cases-allowlist.sh` の
# `run_with_root_within_cpu_seconds`)と、仮想メモリの上限を掛けた走らせ方(`cases-allowlist.sh` の `run_within_virtual_memory_kib`)の判定表。
#
# 使い方: bash harness/githooks/lib/cases-allowlist-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# U1〜U4 は、判定表が定義した検査の代わりのコマンドを `run_unavailable_case` に渡してコマンド置換の中で呼び、
# 出力を読む。U1 は、出力の最初の行(`report` が出した 1 行)だけを `cases-fixtures.sh` の `verdict_of_case` に渡して読んだ
# 先頭の語(`ok` / `NG`)を照らし、U3・U4 は、その行だけを `cases-fixtures.sh` の `reported_decision_of_case` に渡して読んだ
# 判定(`ok` の行なら期待、`NG` の行なら `got=` の値)を照らす。U2 は、`run_unavailable_case` が立てた `cases_failed` を照らす。
# `cases_failed` はコマンド置換の外へ出ないので、U2 は同じサブシェルの中で `run_unavailable_case` の後にその値を出力の最後の 1 行に
# 出させ(`run_unavailable_case_showing_failed`)、その行を読む。U5 は U4 と、U6 は U3 と同じ出力を読み、その最初の行の
# 全体(行頭の `NG`・期待・判定・ケース名)を照らす。U3・U4 は `ok` の行なら期待だけを、`NG` の行なら `got=` の値だけを
# 読むので、期待が `unavailable` でない値(判定と同じ値を含む)だったことに気づけず、それは U6・U5 が照らす。
#
# U1・U4 は、理由を標準エラーへ出して 2 を返すコマンドを、制限を掛けずに渡す。U2・U3 は、何も書かずに 2 を返す
# コマンドを、照らす理由の綴りを here-string の一時ファイルに書けない状態(`cases-fixtures.sh` の
# `with_unwritable_here_string`)で渡す。照らす理由は 2 行で、どちらも 1 行でパイプの容量を超える(理由の綴りの後ろに
# 空白を足したもの)。書けなくするのは `run_unavailable_case` の呼び出しと
# `cases_failed` の値を出す 1 行だけで(その 1 行の書き先はコマンド置換のパイプなので制限に掛からない)、
# 出力の行を読むのは制限の外で行う。
#
# N1〜N10 は、検査の代わりに置いた `fake-check.sh` を `script` にして `run_without_neighbor_case` をコマンド置換の中で呼び、
# 出力を読む。`fake-check.sh` は隣の `a.sh`・`b.sh` をこの順に読み込み、読み込めなければ理由の行を標準エラーへ出して 2 を
# 返す。理由の行は、既定では `fake-check: <写しのディレクトリ>/<読み込めないファイル> を読み込めません` で、環境変数
# `FAKE_REASON` で形を変える(`original` は写す前のディレクトリ `FAKE_ORIGINAL_DIR` のファイルを指し、`other-parent` は写しの
# ディレクトリの親の下の `other/<写しのディレクトリの名前>` のファイルを指し、`trailing` は行の後ろに続きを付け、`other-check` は
# 検査の名前を `not-fake-check` にする)。`FAKE_ARGS_FILE` を渡すと、受け取った引数の数と引数を
# `:` でつないだ 1 行をそのファイルに書く。N1 は出力の最初の行をケース名ごと照らし、N2 は U1 と同じく読んだ先頭の語と
# 書かれた引数の行を、N3・N4・N6・N7 は出力の最初の行から読んだ判定を、N5・N8〜N10 は戻り値と出力を照らす。
# N5 は写しのディレクトリの場所に通常のファイルを置いて、写しのディレクトリを作れなくする。N8 は写しのディレクトリの中に、除かない隣の
# `b.sh` と同じ名前のディレクトリを置いて、写しのディレクトリは作れて移れるが `b.sh` を写せなくする。N8 が除くのは N5 と同じ `a.sh`
# なので、`work` を別のディレクトリにして、写しのディレクトリを N5 と分ける。N9 は、写しを置いた後の `cd` を、1 を返すだけの同じ名前の
# 関数で落とし、写しのディレクトリに `fake-check.sh` が在る(写しを置いた後に落ちた)ことも照らす。`cd` の失敗で止まらない
# `run_without_neighbor_case` は根の直下の `/<除くファイル>` を `rm` に渡すので、N9 は `rm` も、何も消さずに、受け取った引数を
# 標準出力へ出すだけの同じ名前の関数にする。`rm` に届けばその行が出力に残り、`rm` の戻り値によらず食い違う。除かせるのは、隣に無い
# `n9-absent.sh`。
# N10 は、隣に無い `c.sh` を除かせ、写しのディレクトリの中にその名前のディレクトリを置いて、`rm -f` に消せなくする。N9 と同じく、写しの
# ディレクトリに `fake-check.sh` が在ることも照らす。
#
# D1〜D4・C1・C2・R1・R2 は、標準出力が 0 バイトでないものを空と読まないかを照らす。D1 は、標準出力へ改行だけを出してから
# 理由を標準エラーへ出して 2 を返すコマンド(`unavailable_with_reasons_after_newline`)を `run_unavailable_case` に渡し、U3・U4 と
# 同じく出力の最初の行から読んだ判定を照らす。D2〜D4・C1・C2・R1・R2 は、標準出力・標準エラーを書いたファイルと終了コードを
# `decision_of` に直接渡し、出た判定を照らす。標準出力は D2 が改行だけ、D3・D4 が NUL だけ、C1・C2 が 0 バイト、R1 が空白と
# 改行、R2 が改行の無い空白。D1・D3・R1 は 2 を返す側、D2・D4・R2 は 0 を返す側を照らす。C1 は D2・D4・R2 の対照(同じ終了
# コード 0 で、標準出力・標準エラーとも 0 バイトなら pass)、C2 は D3・R1 の対照(同じ理由を書いた標準エラーと終了コード 2 で、
# 標準出力が 0 バイトなら unavailable)。D1 の対照は U1(同じ理由を出し、標準出力へ何も出さなければ unavailable)。R1・R2 は
# 空白だけも空と読まないことを照らす。D3・D4 は、NUL を取り込むときの bash の警告を捨てる。
#
# L1〜L5 は、理由の行の全体に当たる行が標準エラーにあるか(`cases-allowlist.sh` の `line_presence_of`)を、標準エラーを
# 書いたファイルと理由の行を直接渡して照らす。標準エラーは `検査できない: 理由 A` と `検査できない: 理由 B` の 2 行。L1 は
# 1 行目の全体を渡して `yes`。L2 は行頭を欠いた `理由 A`、L3 は行末を欠いた `検査できない: 理由`、L4 は 1 行目の `:` を
# 正規表現で何にでも当たる `.` に変えた行を渡して、どれも `no`。L5 は U2・U3 と同じく、1 行でパイプの容量を超える理由の行を
# here-string の一時ファイルに書けない状態(`with_unwritable_here_string`)で渡して `unverifiable`。
#
# W1〜W3 は、別の `CARGO_TARGET_DIR` を受け継いだ中で、ケースごとの workspace の関数を呼ぶ。W1 は `infrastructure_dir_of` の出すパス、
# W2 は `with_case_target` が走らせたコマンドの `CARGO_TARGET_DIR`、W3 は `run_with_case_root` が `script` に渡す引数・渡した環境変数・
# `CARGO_TARGET_DIR` を照らす。
#
# T1〜T3 は、`ulimit -t` の値(ソフトの上限)・`ulimit -Ht` の値(ハードの上限)・引数の数・1 つ目の引数を `:` でつないで標準出力へ、
# 1 行を標準エラーへ出して 5 で終わる偽の検査 `cpu-limit-check.sh` を `script` にして、`run_with_root_within_cpu_seconds` を呼ぶ。T1 は上限を掛けられるときの標準出力・標準エラー・
# 終了コードを、T2 は数でない上限を渡したときの終了コード・標準出力・標準エラーの最後の行(その前の行には bash の `ulimit` が出すものが
# 出る)を、T3 は呼んだ後の呼んだ側のシェルの `ulimit -t` を照らす。V1〜V3 は `run_within_virtual_memory_kib` に `bash -c`・`echo`・
# `true` を渡し、T1〜T3 と同じものを `ulimit -v`・`ulimit -Hv` で照らす。V1・V3 は、`ulimit -v` で仮想メモリの上限を掛けられなければ飛ばす。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 検査が違反を報告するときの見出し(`decision_of` が読む。このファイルのコマンドとケースの標準出力は見出しを含まない)。
heading='^違反があります'

# 検査できなかった理由を 2 つ標準エラーへ出し、標準出力へは何も出さずに 2 を返す。
unavailable_with_reasons() {
  printf '%s\n' '検査できない: 理由 A' '検査できない: 理由 B' >&2
  return 2
}

# 標準出力へ改行だけを出し、`unavailable_with_reasons` と同じ理由を 2 つ標準エラーへ出して 2 を返す。
unavailable_with_reasons_after_newline() {
  echo
  unavailable_with_reasons
}

# 標準出力・標準エラーのどちらへも何も出さずに 2 を返す。
unavailable_silently() {
  return 2
}

# 渡した文字列の後ろに空白を `pipe_overflow_lines` の 4 倍のバイト数だけ足し、パイプの容量(64KiB)を超える 1 行で出す。
#
# $1 行の頭に置く文字列
single_line_past_pipe_capacity() {
  printf '%s%*s\n' "$1" "$((pipe_overflow_lines * 4))" ''
}

# `cases_failed` を 0 にしてから `run_unavailable_case` を走らせ、その出力に続けて、走らせた後の `cases_failed` を
# `cases_failed=<値>` の 1 行で出す。サブシェルで走らせるので、呼んだ側の `cases_failed` は変わらない。
#
# $@ `run_unavailable_case` に渡す引数
run_unavailable_case_showing_failed() (
  cases_failed=0
  run_unavailable_case "$@"
  printf 'cases_failed=%s\n' "$cases_failed"
)

# `run_unavailable_case_showing_failed` の出力の最後の行から、`cases_failed` の値を出す。最後の行が `cases_failed=`
# で始まらなければ `broken`。
#
# $1 `run_unavailable_case_showing_failed` の出力
cases_failed_of() {
  local last="${1##*$'\n'}"
  case "$last" in
    cases_failed=*) echo "${last#cases_failed=}" ;;
    *) echo broken ;;
  esac
}

reasons_in_stderr=$'理由 A\n理由 B'
reasons_with_one_missing=$'理由 A\n理由 C'
reasons_past_pipe_capacity="$(single_line_past_pipe_capacity '無い理由 A')"$'\n'"$(single_line_past_pipe_capacity '無い理由 B')"

outcome="$(run_unavailable_case "$reasons_in_stderr" 'U1' unavailable_with_reasons)"
report ok "$(verdict_of_case "${outcome%%$'\n'*}" U1)" 'U1 標準エラーに理由がすべて出ていれば ok'

outcome="$(with_unwritable_here_string run_unavailable_case_showing_failed "$reasons_past_pipe_capacity" 'U2' unavailable_silently)"
report 1 "$(cases_failed_of "$outcome")" 'U2 照らす理由を here-string の一時ファイルに書けなければ、照らせないことを表の失敗として立てる(`cases_failed` が 1)'

outcome="$(with_unwritable_here_string run_unavailable_case "$reasons_past_pipe_capacity" 'U3' unavailable_silently)"
report 'unavailable(理由を確かめられない)' "$(reported_decision_of_case "${outcome%%$'\n'*}" U3)" 'U3 照らす理由を here-string の一時ファイルに書けなければ、判定を unavailable(理由を確かめられない) にする'
report 'NG   expected=unavailable got=unavailable(理由を確かめられない)  U3' "${outcome%%$'\n'*}" \
  'U6 照らす理由を here-string の一時ファイルに書けなければ、期待 unavailable と判定 unavailable(理由を確かめられない) の食い違いを、ケース名の付いた NG の行で報告する'

outcome="$(run_unavailable_case "$reasons_with_one_missing" 'U4' unavailable_with_reasons)"
report 'unavailable(理由が無い)' "$(reported_decision_of_case "${outcome%%$'\n'*}" U4)" 'U4 標準エラーに無い理由があれば、判定を unavailable(理由が無い) にする'
report 'NG   expected=unavailable got=unavailable(理由が無い)  U4' "${outcome%%$'\n'*}" \
  'U5 標準エラーに無い理由があれば、期待 unavailable と判定 unavailable(理由が無い) の食い違いを、ケース名の付いた NG の行で報告する'

outcome="$(run_unavailable_case "$reasons_in_stderr" 'D1' unavailable_with_reasons_after_newline)"
report broken "$(reported_decision_of_case "${outcome%%$'\n'*}" D1)" \
  'D1 理由を標準エラーへ出して 2 を返しても、標準出力へ改行だけを出していれば、判定を unavailable にせず broken にする'

printf '%s\n' '検査できない: 理由 A' '検査できない: 理由 B' >"$work/reason-stderr" || exit 1
: >"$work/empty-stderr" || exit 1
: >"$work/empty-stdout" || exit 1
printf '\n' >"$work/newline-stdout" || exit 1
printf '\0' >"$work/nul-stdout" || exit 1
printf ' \n' >"$work/blank-stdout" || exit 1
printf ' ' >"$work/space-stdout" || exit 1

report 'pass(出力あり)' "$(decision_of "$work/newline-stdout" "$work/empty-stderr" 0 '')" \
  'D2 0 を返しても、標準出力へ改行だけを出していれば、判定を pass(出力あり) にする'

report broken "$(decision_of "$work/nul-stdout" "$work/reason-stderr" 2 '' 2>/dev/null)" \
  'D3 2 を返しても、標準出力へ NUL だけを出していれば、判定を unavailable にせず broken にする'

report pass "$(decision_of "$work/empty-stdout" "$work/empty-stderr" 0 '')" \
  'C1 0 を返し、標準出力・標準エラーとも 0 バイトなら、判定を pass にする'

report broken "$(decision_of "$work/blank-stdout" "$work/reason-stderr" 2 '')" \
  'R1 2 を返し、標準出力へ空白と改行だけを出していれば、判定を unavailable にせず broken にする'

report 'pass(出力あり)' "$(decision_of "$work/nul-stdout" "$work/empty-stderr" 0 '' 2>/dev/null)" \
  'D4 0 を返しても、標準出力へ NUL だけを出していれば、判定を pass(出力あり) にする'

report 'pass(出力あり)' "$(decision_of "$work/space-stdout" "$work/empty-stderr" 0 '')" \
  'R2 0 を返し、標準出力へ改行の無い空白だけを出していれば、判定を pass(出力あり) にする'

report unavailable "$(decision_of "$work/empty-stdout" "$work/reason-stderr" 2 '')" \
  'C2 2 を返し、理由を標準エラーへ出して標準出力が 0 バイトなら、判定を unavailable にする'

report yes "$(line_presence_of "$work/reason-stderr" '検査できない: 理由 A')" \
  'L1 標準エラーに理由の行の全体に当たる行があれば yes'

report no "$(line_presence_of "$work/reason-stderr" '理由 A')" \
  'L2 標準エラーの行の行末にだけ当たる綴り(行頭を欠いた理由の行)なら no'

report no "$(line_presence_of "$work/reason-stderr" '検査できない: 理由')" \
  'L3 標準エラーの行の行頭にだけ当たる綴り(行末を欠いた理由の行)なら no'

report no "$(line_presence_of "$work/reason-stderr" '検査できない. 理由 A')" \
  'L4 正規表現の . を文字どおりに照らす(標準エラーの行の : に当てない)ので no'

report unverifiable "$(with_unwritable_here_string line_presence_of "$work/reason-stderr" "$(single_line_past_pipe_capacity '無い理由 A')")" \
  'L5 照らす理由の行を here-string の一時ファイルに書けなければ unverifiable'

fake_lib="$work/fake-lib"
place_program "$fake_lib/fake-check.sh" <<'FAKE' || exit 1
here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 2
[ -z "${FAKE_ARGS_FILE-}" ] || { printf '%s' "$#" && printf ':%s' "$@" && echo; } >"$FAKE_ARGS_FILE" || exit 2
for lib in a.sh b.sh; do
  . "$here/$lib" 2>/dev/null && continue
  case "${FAKE_REASON-}" in
    original) printf 'fake-check: %s を読み込めません\n' "$FAKE_ORIGINAL_DIR/$lib" ;;
    other-parent) printf 'fake-check: %s を読み込めません\n' "${here%/*}/other/${here##*/}/$lib" ;;
    trailing) printf 'fake-check: %s を読み込めません(続き)\n' "$here/$lib" ;;
    other-check) printf 'not-fake-check: %s を読み込めません\n' "$here/$lib" ;;
    *) printf 'fake-check: %s を読み込めません\n' "$here/$lib" ;;
  esac >&2
  exit 2
done
FAKE
: >"$fake_lib/a.sh" || exit 1
: >"$fake_lib/b.sh" || exit 1
script="$fake_lib/fake-check.sh"

outcome="$(run_without_neighbor_case b.sh 'N1')"
report 'ok   unavailable N1' "${outcome%%$'\n'*}" 'N1 隣の b.sh だけを除いた写しは、a.sh を読み込んでから b.sh を読み込めないことを出すので、ケース名の付いた ok の行を出す'

outcome="$(FAKE_ARGS_FILE="$work/received-args" run_without_neighbor_case b.sh 'N2' 'given root' second)"
report 'ok 2:given root:second' "$(verdict_of_case "${outcome%%$'\n'*}" N2) $(cat "$work/received-args" 2>/dev/null)" \
  'N2 ケース名の後ろの引数を、そのまま、それだけを写しに渡す'

outcome="$(FAKE_REASON=original FAKE_ORIGINAL_DIR="$fake_lib" run_without_neighbor_case b.sh 'N3')"
report 'unavailable(理由が無い)' "$(reported_decision_of_case "${outcome%%$'\n'*}" N3)" \
  'N3 理由の行が写しのディレクトリでなく写す前のディレクトリの b.sh を指せば、判定を unavailable(理由が無い) にする'

outcome="$(FAKE_REASON=trailing run_without_neighbor_case b.sh 'N4')"
report 'unavailable(理由が無い)' "$(reported_decision_of_case "${outcome%%$'\n'*}" N4)" \
  'N4 理由の行が 読み込めません の後ろに続けば、判定を unavailable(理由が無い) にする'

: >"$work/without-a" || exit 1
status=0
outcome="$(run_without_neighbor_case a.sh 'N5' 2>/dev/null)" || status=$?
report '1:' "$status:$outcome" 'N5 写しを置けなければ、ケースを報告せずに 1 を返す'

outcome="$(FAKE_REASON=other-check run_without_neighbor_case b.sh 'N6')"
report 'unavailable(理由が無い)' "$(reported_decision_of_case "${outcome%%$'\n'*}" N6)" \
  'N6 理由の行が別の検査の名前(名前の後ろが検査の名前と同じ not-fake-check)で始まれば、判定を unavailable(理由が無い) にする'

outcome="$(FAKE_REASON=other-parent run_without_neighbor_case b.sh 'N7')"
report 'unavailable(理由が無い)' "$(reported_decision_of_case "${outcome%%$'\n'*}" N7)" \
  'N7 理由の行が別の親の下の同じ名前のディレクトリ(other/without-b)の b.sh を指せば、判定を unavailable(理由が無い) にする'

mkdir -p "$work/uncopyable-neighbor/without-a/b.sh" || exit 1
status=0
outcome="$(work="$work/uncopyable-neighbor" run_without_neighbor_case a.sh 'N8' 2>/dev/null)" || status=$?
report '1:' "$status:$outcome" 'N8 写しのディレクトリを作れても、隣のファイルを写せなければ、ケースを報告せずに 1 を返す'

status=0
outcome="$(
  cd() { return 1; }
  rm() { printf 'rm に届いた: %s\n' "$*"; }
  run_without_neighbor_case n9-absent.sh 'N9' 2>/dev/null
)" || status=$?
copy_placed=no
[ -f "$work/without-n9-absent/fake-check.sh" ] && copy_placed=yes
report '1: placed=yes' "$status:$outcome placed=$copy_placed" \
  'N9 写しを置けても、写しのディレクトリに移れなければ、写しを置いた後に、ケースを報告せずに 1 を返す'

mkdir -p "$work/without-c/c.sh" || exit 1
status=0
outcome="$(run_without_neighbor_case c.sh 'N10' 2>/dev/null)" || status=$?
copy_placed=no
[ -f "$work/without-c/fake-check.sh" ] && copy_placed=yes
report '1: placed=yes' "$status:$outcome placed=$copy_placed" \
  'N10 写しのディレクトリに移れても、除くファイルを消せなければ、写しを置いた後に、ケースを報告せずに 1 を返す'

report "$work/w1/crates/infrastructure" "$(infrastructure_dir_of w1)" \
  'W1 infrastructure_dir_of は、ケースの workspace の infrastructure の crate のディレクトリを出す'
report "$work/w2/target:a b" \
  "$(export CARGO_TARGET_DIR="$work/elsewhere"; with_case_target w2 bash -c 'echo "$CARGO_TARGET_DIR:$1"' bash 'a b')" \
  'W2 with_case_target は、別の CARGO_TARGET_DIR を受け継いでも、ケースの workspace の target を渡してコマンドを走らせる'
script="$work/printing-check.sh"
place_program "$script" <<<'echo "$#:$1:${GIVEN-}:$CARGO_TARGET_DIR"' || exit 1
report "1:$work/w3:x y:$work/w3/target 1:$work/w3::$work/w3/target" \
  "$(export CARGO_TARGET_DIR="$work/elsewhere"; echo "$(run_with_case_root w3 GIVEN='x y') $(run_with_case_root w3)")" \
  'W3 run_with_case_root は、ケースの workspace の根だけを引数に、渡した環境変数と target を付けて検査を走らせる'

limited_cpu_seconds=7
script="$work/cpu-limit-check.sh"
place_program "$script" <<<'echo "$(ulimit -t):$(ulimit -Ht):$#:$1"; echo 標準エラーへ >&2; exit 5' || exit 1
cpu_limited_stdout="$(run_with_root_within_cpu_seconds "$limited_cpu_seconds" 根 2>"$work/cpu-limited-stderr")"
report "終了コード 5・標準出力 $limited_cpu_seconds:$limited_cpu_seconds:1:根・標準エラー 標準エラーへ" \
  "終了コード $?・標準出力 $cpu_limited_stdout・標準エラー $(cat "$work/cpu-limited-stderr")" \
  'T1 run_with_root_within_cpu_seconds は、根だけを引数に、CPU 時間のソフトとハードの上限を掛けて検査を走らせ、検査の標準出力・標準エラー・終了コードをそのまま返す'
cpu_unlimited_stdout="$(run_with_root_within_cpu_seconds 数でない 根 2>"$work/cpu-unlimited-stderr")"
report '終了コード 3・標準出力 ・理由 CPU 時間の上限(数でない 秒)を掛けられない' \
  "終了コード $?・標準出力 $cpu_unlimited_stdout・理由 $(tail -n 1 "$work/cpu-unlimited-stderr")" \
  'T2 run_with_root_within_cpu_seconds は、上限を掛けられなければ、検査を走らせずに理由の行を標準エラーの最後に出して 3 で終わる'
report "$(ulimit -t)" "$(run_with_root_within_cpu_seconds "$limited_cpu_seconds" 根 >/dev/null 2>&1; ulimit -t)" \
  'T3 run_with_root_within_cpu_seconds は、呼んだ側のシェルの CPU 時間の上限を変えない'

limited_virtual_memory_kib=1048576
memory_limited_labels=(
  'V1 run_within_virtual_memory_kib は、渡した値をソフトとハードの上限に掛けてコマンドを走らせ、その標準出力・標準エラー・終了コードをそのまま返す'
  'V3 run_within_virtual_memory_kib は、呼んだ側のシェルの仮想メモリの上限を変えない'
)
if (ulimit -v "$limited_virtual_memory_kib") 2>/dev/null; then
  memory_limited_stdout="$(run_within_virtual_memory_kib "$limited_virtual_memory_kib" \
    bash -c 'echo "$(ulimit -v):$(ulimit -Hv)"; echo 標準エラーへ >&2; exit 5' 2>"$work/memory-limited-stderr")"
  report "終了コード 5・標準出力 $limited_virtual_memory_kib:$limited_virtual_memory_kib・標準エラー 標準エラーへ" \
    "終了コード $?・標準出力 $memory_limited_stdout・標準エラー $(cat "$work/memory-limited-stderr")" "${memory_limited_labels[0]}"
  report "$(ulimit -v)" "$(run_within_virtual_memory_kib "$limited_virtual_memory_kib" true; ulimit -v)" "${memory_limited_labels[1]}"
else
  report_skipped_cases "ulimit -v で仮想メモリの上限($limited_virtual_memory_kib KiB)を掛けられない" "${memory_limited_labels[@]}"
fi
memory_unlimited_stdout="$(run_within_virtual_memory_kib 数でない echo 走った 2>"$work/memory-unlimited-stderr")"
report '終了コード 3・標準出力 ・理由 仮想メモリの上限(数でない KiB)を掛けられない' \
  "終了コード $?・標準出力 $memory_unlimited_stdout・理由 $(tail -n 1 "$work/memory-unlimited-stderr")" \
  'V2 run_within_virtual_memory_kib は、上限を掛けられなければ、コマンドを走らせずに理由の行を標準エラーの最後に出して 3 で終わる'

exit "$cases_failed"
