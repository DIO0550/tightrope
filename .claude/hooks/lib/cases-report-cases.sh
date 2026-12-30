#!/usr/bin/env bash
#
# `report` 自身（NG なら `cases_failed` を立て、ok なら立てない）と、
# 表のケースが走ったかの照合（`report_cases_ran`）と、
# 判定の読み取り（`decide` / `decide_by_permission` / `hook_verdict_by_permission` / `verdict_by_permission_of` / `normalize_miss`）と、
# 根を `<根>` に置き換えた判定と行の並び（`root_masked_answer_of`）と、
# 報告のすべての行が見出しで始まるかの確かめ（`all_in_category`）と、
# grep が選んだ行の件数の読み取り（`selected_line_count_of`）と、判定表を 1 本走らせた答え（`finished_table_run_answer_of`）と、
# 判定の取り出し（`reporting_verdict_of` / `verdict_requiring_line_of`）と、
# 1 ファイルずつの報告（`report_no_picked_lines_per_file`）の判定表。`report` の表は `report` だけを呼び、NG を出して
# `cases_failed` を立てるか ok だけを出すかを確かめる。
# 判定の読み取りの表は検出器を走らせず、表に書いた出力と終了コードを `decide` / `decide_by_permission` へ
# 渡して返る判定を確かめる（`hook_verdict_by_permission` だけは、表に書いた出力と終了コードを返すフックの
# スタブを一時ディレクトリに置いて流す）。`verdict_by_permission_of` は、`decide_by_permission` の表と
# `hook_verdict_by_permission` の表では両者が委ねる先として見て、`bash` 以外のコマンドを通して NUL を出すケースでは
# 単独の `report` で直に呼ぶ。最後の文の照合の表は一時ディレクトリに判定表の木を置いて
# `report_tables_exit_with_cases_failed` を呼び、最後に本物のリポジトリのルートでも呼んで、
# `cases-report.sh` を source するどの判定表も最後の文が `exit "$cases_failed"` かを確かめる。
# 本物のルートで集めた判定表に、相手役の `harness/githooks/lib/check-tally-cases.sh` が入っているかも確かめる(判定表の
# 一覧を出せなければ `一覧を出せなかった`)。
# 判定表の一覧を出す `grep`・最後の文を読む `grep` が落ちたとき・判定表が 1 本も無いとき・判定表がコメントだけのときの報告は、行を
# `/` でつないで全文で照らす。最後の文を読む `grep` が行を出してから落ちたときに、`last_statement` が何も出さずに 2 を返すかも、
# 出した行と終了コードの行を `/` でつないで照らす。
# 判定の取り出しの表は、表に書いた行を出して `cases_failed` へ表に書いた値を入れる偽の照合
# （`fake_reporting`）を `reporting_verdict_of` に渡し、返る綴り（NG と、NG に続く `<パス>:<行番号>` /
# ok / broken）を確かめる。`verdict_requiring_line_of` は表にせず、同じ偽の照合の出力を渡して、求める行があるときと
# 無いときの綴りを確かめる。
# `report_no_picked_lines_per_file` は、UTF-8 のロケールで呼び、UTF-8 の途中で切れたバイトで終わる行を含む 3 行を拾ったときの
# 報告を、改行を `/` に、そのバイトを `?` に替えて全文で照らす。ファイルの一覧を渡す here-string を読めないときの報告と、
# 名前に `\` と末尾の空白が、根に `[1]` があるファイル(拾う行の無いもの・置いていなくて読めないもの・拾う行のあるもの)の報告も、
# 改行を `/` に替えて全文で照らし、同じ一覧と空の一覧で続けて呼んでも `cases_reported` を変えないことは、呼ぶ前後の件数の差で
# 見る。ほかの枝は、この関数を呼ぶ判定表のケースが見る。
#
# `all_in_category` は表にせず直に呼び（grep の答えを決めるケースは grep を差し替えて呼ぶ）、
# 成功を `yes`、失敗を `no` にして確かめる。
# `selected_line_count_of` も表にせず直に呼び（grep の答えを決めるケースは grep を差し替えて呼ぶ）、成功を
# `件数=<出した件数>`、失敗を `失敗`（失敗しても何かを出したなら `失敗 出力=<出した行>`）にして確かめる。
# `root_masked_answer_of` も表にせず直に呼び、返る 1 行を確かめる。
#
# 使い方: bash .claude/hooks/lib/cases-report-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# **表をファイルに置くのは、共有の lib の NG・broken・失敗の枝が、実物を呼ぶ判定表からは届かないから。**
# `report` や `report_cases_ran` の NG、`reporting_verdict_of` や `decide` の broken、`all_in_category` や
# `selected_line_count_of` の失敗のどれを壊しても、実物を呼ぶ判定表は緑のまま残る。`decide` の broken の枝なら、
# 実物の検出器を呼ぶ判定表は検出器が退行しない限りそこへ届かない。
#
# ケースとして呼ぶ関数のうち `cases_failed` を立てうるものは、`reporting_verdict_of` でサブシェルに閉じて呼び
# （`走った` の行と `report_no_picked_lines_per_file` のケースと、最後の文の照合の報告を全文で照らすケースだけは、
# サブシェルで呼んだ出力だけを見る。そのうち `cases_reported` を見る 1 件は、出力の代わりに、同じサブシェルの中で取った前後の件数の差を見る）、
# そこでの `cases_failed` と出力の行を組にして判定を決める。求める行が出力にあるかも見るケースだけは、`reporting_output_of` の出力を `verdict_requiring_line_of` に渡す。
# そのうち、判定表の一覧がパイプの容量を超える根（`place_tables_past_pipe_capacity`）を
# `report_tables_exit_with_cases_failed` に渡すケースは、here-string の一時ファイルを `reporting_output_of` の間だけ
# 書けなくして、判定表の一覧を読めない行を出して NG になることを見る。`decide` / `normalize_miss` は判定を返すだけで
# `cases_failed` に触れないので、サブシェルを挟まず返った判定をそのまま `report` へ渡す。
#
# `report` 自身の表は `期待|ケース名|report に渡す期待|report に渡す判定` の 1 行 1 ケース。
# 最後の文の照合の表は `期待|ケース名|置くもの` の 1 行 1 ケースで、置くものは
# `パス=読み方:終わり方` の空白区切り（`-` なら何も置かない。読み方と終わり方は `table_sourcing` /
# `table_ending` の case）。走ったかの照合の表は `期待|ケース名|表の前の report の回数|表の中の report|回す前の件数`
# の 1 行 1 ケースで、表の中の report は `-`（呼ばない）/ `ok`（期待どおり）/ `NG`（食い違う）、回す前の件数は
# `取る` / `空`（`ran_row`）。`report` の表と最後の文の照合の表の期待は 2 つ（NG / ok）。
# 走ったかの照合の表は、それに `走った` を加えた 3 つ（表の中の NG で `cases_failed` が立つので、NG / ok では
# 見分けられない）。この 3 つの表の期待の意味は次のとおり。
#
# | 期待 | 意味 |
# | --- | --- |
# | `NG` | NG の行を出し、`cases_failed` を立ててほしい |
# | `ok` | ok の行だけを出し、`cases_failed` を立ててはいけない |
# | `走った` | `report_cases_ran` が ok の行を出し、NG の行を出さないでほしい（`cases_failed` は見ない） |
#
# 判定の取り出しの表は `期待|ケース名|出す行|cases_failed` の 1 行 1 ケースで、出す行は行の綴り（`reporting_line` の
# case と、出さずにそこで終わる `exit`）の空白区切り、cases_failed は偽の照合が最後に入れる値（`0` か `1`。
# ほかの値は、知らない行の綴りと同じく NG にする）。期待は上の表の意味ではなく、`reporting_verdict_of` が
# 返してほしい綴りそのもの（`NG` か、`NG` に `<パス>:<行番号>` を空白区切りで続けたもの / `ok` / `broken`）。
#
# 判定の読み取りの表は 4 つ。`decide` の表と `decide_by_permission` の表と `hook_verdict_by_permission` の表は
# `期待|ケース名|終了コード|出力`、
# `normalize_miss` と組み合わせた表は `期待|ケース名|表に書く期待|終了コード|出力` の 1 行 1 ケース。出力は
# 検出器（`decide_by_permission` の表では PreToolUse フック）の標準出力の 1 行で、`-` なら何も出さない。
# `hook_verdict_by_permission` の表だけは、出力をスタブが `printf` の書式として出す（後ろに改行を足さず、`\0` は
# NUL のバイト、`\\` は 1 つの `\`、`%` は書式の指定になるので `%%` が 1 つの `%`）。`\0` の直後に 0〜7 の数字を
# 置かない（続く数字が 8 進数の桁として読まれる）。`-` で始まる出力は `printf` のオプションと読まれる。
# `decide` の見出しの正規表現は `decide_row` の中で固定する。期待は返ってほしい判定の綴り
# そのもの（`pass` / `deny` / `broken` / `miss`）で、`report` へ直に渡す。
#
# 表の行にせず単独の `report` で置いたケースは、表の列では言えない呼び方をするもの（here-string の一時ファイルを
# 書けなくして呼ぶ・呼ぶ前に `cases_failed` を立てる・無い関数を呼ぶ・パイプの容量を超える値を渡す・
# `decide_row` が固定したのと違う見出しの正規表現を渡す・grep を差し替えて、決めた件数と終了コードを返させて呼ぶ・
# 落ちる偽の grep を PATH の先頭に足して呼ぶ・報告を全文で照らす・
# PATH から jq を外して呼ぶ・空白とタブだけの出力を渡す・pipefail を外して呼ぶ・NUL を含む出力を `bash` 以外の
# コマンドで出す・ロケールを変えて呼ぶ）と、
# 表を持たない `all_in_category` と `selected_line_count_of` と `last_statement` と `verdict_requiring_line_of` と `report_no_picked_lines_per_file` の
# ケースと、最後に本物のルートで呼ぶ照合。
set -uo pipefail

lib_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1

source "$lib_dir/cases-report.sh" || exit 1
source "$lib_dir/cases-fixtures.sh" || exit 1
work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

cases_before=$cases_reported
while IFS='|' read -r expected label report_expected report_decision; do
  [ -n "$label" ] || continue
  decision="$(reporting_verdict_of report "$report_expected" "$report_decision" "report のケース")"
  report "$expected" "$decision" "$label"
  # 食い違いを外側の `report` に任せず、ここで直に `cases_failed` を立てる。外側の `report` も同じ壊れ方を
  # していると、NG の行が出ても `cases_failed` が立たず exit 0 で通る。
  # 出力の NG 行を数え直す形は採らない（出力の形に依存する）。
  [ "$decision" = "$expected" ] || cases_failed=1
done <<'REPORT_CASES'
ok|期待と判定が一致すると ok の行だけを出し、cases_failed を立てない|deny|deny
NG|期待と判定が食い違うと NG の行を出し、cases_failed を立てる|deny|pass
REPORT_CASES
report_cases_ran REPORT_CASES "$cases_before"

# 偽の照合の表に書いた行の綴りを、照合が出す 1 行（`manyok` だけは ok の行を `pipe_overflow_lines` 行）にする。
# `-` は何も出さない。表に知らない綴りなら 1 を返す。
#
# $1 行の綴り（`ok` / `manyok` / `NG` / `at` / `at2` / `unnumbered` / `flat` / `note` / `ngloc` / `midng` /
#    `ngtight` / `midok` / `oktight` / `failedtext` / `spaced` / `nocolon` / `emptyno` / `tight` / `-`）
reporting_line() {
  case "$1" in
    ok) printf '%s\n' 'ok   偽の照合のケース' ;;
    manyok) lines_past_pipe_capacity 'ok   偽の照合のケース' ;;
    NG) printf '%s\n' 'NG   偽の照合のケース' ;;
    at) printf '%s\n' '       a-cases.sh:2: source "$lib_dir/cases-report.sh"' ;;
    at2) printf '%s\n' '       lib/b-cases.sh:4: . "$lib_dir/cases-report.sh"' ;;
    unnumbered) printf '%s\n' '       a-cases.sh: 行番号の無い行' ;;
    flat) printf '%s\n' 'a-cases.sh:2: source "$lib_dir/cases-report.sh"' ;;
    note) printf '%s\n' '照合の行ではない行' ;;
    ngloc) printf '%s\n' 'NG   偽の照合のケース a-cases.sh:2: 本文' ;;
    midng) printf '%s\n' 'ok   偽の照合の NG ケース' ;;
    ngtight) printf '%s\n' 'NG偽の照合のケース' ;;
    midok) printf '%s\n' '照合の行ではない ok の行' ;;
    oktight) printf '%s\n' 'okの行' ;;
    failedtext) printf '%s\n' 'ok   cases_failed=1 を含む見出し' ;;
    spaced) printf '%s\n' '       見出し a-cases.sh:2: 本文' ;;
    nocolon) printf '%s\n' '       a-cases.sh:2 で終わる行' ;;
    emptyno) printf '%s\n' '       a-cases.sh:: 本文' ;;
    tight) printf '%s\n' '       a-cases.sh:2:本文' ;;
    -) ;;
    *) return 1 ;;
  esac
}

# 表に書いた行の綴りが、すべて表の知るものかを返す。`exit` は行を出さずに終わる綴りとして知るものに数える。
#
# $@ 行の綴り
all_reporting_lines_known() {
  local spelling
  for spelling in "$@"; do
    [ "$spelling" = "exit" ] && continue
    reporting_line "$spelling" >/dev/null || return 1
  done
}

# 行の綴りを順に 1 行ずつ出し、最後に `cases_failed` へ最後の引数を入れる偽の照合。`exit` の綴りに来たら、
# そこで呼ばれたシェルごと 3 で終わる（`cases_failed` は入れない）。
#
# $@ 行の綴り（1 つ以上）と、最後に入れる `cases_failed`
fake_reporting() {
  while [ "$#" -gt 1 ]; do
    [ "$1" = "exit" ] && exit 3
    reporting_line "$1"
    shift
  done
  cases_failed="$1"
}

cases_before=$cases_reported
while IFS='|' read -r expected label lines failed; do
  [ -n "$label" ] || continue
  read -ra spellings <<<"$lines"
  row_known=no
  all_reporting_lines_known "${spellings[@]}" && [[ "$failed" == [01] ]] && row_known=yes
  decision="表に知らない綴りがある"
  if [ "$row_known" = "yes" ]; then
    decision="$(reporting_verdict_of fake_reporting "${spellings[@]}" "$failed")"
  fi
  report "$expected" "$decision" "$label"
done <<'REPORTING_VERDICT_CASES'
ok|ok の行だけを出し、cases_failed を立てなければ ok|ok|0
ok|ok の行を 2 行出し、cases_failed を立てなければ ok|ok ok|0
ok|ok の行の本文に cases_failed=1 があっても、cases_failed を立てなければ ok|failedtext|0
NG|NG の行を出し、cases_failed を立てれば NG|NG|1
NG|ok の行に NG の行が混ざり、cases_failed を立てれば NG|ok NG|1
broken|NG の行を出しても cases_failed を立てなければ broken|NG|0
broken|ok の行だけを出しても cases_failed を立てれば broken|ok|1
broken|行の途中に NG があるだけの行を出し、cases_failed を立てても broken|midng|1
broken|NG の後に空白の無い行を出し、cases_failed を立てても broken|ngtight|1
broken|何も出さず cases_failed も立てなければ broken|-|0
broken|ok の行に照合の行ではない行が混ざれば、cases_failed を立てなくても broken|ok note|0
broken|ok の行に、行の途中に ok があるだけの行が混ざれば、cases_failed を立てなくても broken|ok midok|0
broken|ok の行に、ok の後に空白の無い行が混ざれば、cases_failed を立てなくても broken|ok oktight|0
broken|字下げした行だけを出し、cases_failed を立てなければ broken|at|0
broken|ok の行を出した後、cases_failed を残さずに終われば broken|ok exit|0
broken|NG の行を出した後、cases_failed を残さずに終われば broken|NG exit|1
NG a-cases.sh:2|NG の行の後に字下げした <パス>:<行番号> の行が 1 行あれば、NG にその位置を続ける|NG at|1
NG a-cases.sh:2 lib/b-cases.sh:4|NG の行の後に字下げした <パス>:<行番号> の行が 2 行あれば、出た順に空白区切りで続ける|NG at at2|1
NG lib/b-cases.sh:4 a-cases.sh:2|字下げした <パス>:<行番号> の行が名前の順に並んでいなくても、NG に位置を出た順に続ける|NG at2 at|1
NG|字下げした行に行番号が無ければ、NG に位置を続けない|NG unnumbered|1
NG|字下げしていない <パス>:<行番号> の行は、NG に位置を続けない|NG flat|1
NG|NG の行の本文に <パス>:<行番号>: があっても、字下げした行でなければ NG に位置を続けない|ngloc|1
NG|字下げした行で <パス>:<行番号>: の前に語があれば、NG に位置を続けない|NG spaced|1
NG|字下げした行の <パス>:<行番号> の後に : が無ければ、NG に位置を続けない|NG nocolon|1
NG|字下げした行の <パス>: の後の行番号が空なら、NG に位置を続けない|NG emptyno|1
NG|字下げした行の <パス>:<行番号>: の後に空白が無ければ、NG に位置を続けない|NG tight|1
broken|字下げした <パス>:<行番号> の行があっても、cases_failed を立てなければ位置を続けず broken|NG at|0
NG|NG の行の後にパイプの容量を超える ok の行が続いても、cases_failed を立てれば NG|NG manyok|1
broken|ok の行の前に照合の行ではない行があり、パイプの容量を超える ok の行が続けば、cases_failed を立てなくても broken|note manyok|0
REPORTING_VERDICT_CASES
report_cases_ran REPORTING_VERDICT_CASES "$cases_before"

report broken "$(reporting_verdict_of missing_reporting 2>/dev/null)" "呼ぶ関数が無ければ broken"
report ok "$(cases_failed=1; reporting_verdict_of reporting_line ok)" "呼ぶ前に cases_failed が立っていても、cases_failed に触れない照合が ok の行だけを出せば ok"

report broken "$(with_unwritable_here_string reporting_verdict_of fake_reporting note manyok 0)" "here-string の一時ファイルを書けなくても、照合の行ではない行を含む出力を ok と読まず broken"

ng_output="$(reporting_output_of fake_reporting NG 1)"
report NG "$(verdict_requiring_line_of "$ng_output" 偽の照合のケース)" "求める行が出力にあれば、判定をそのまま返す"
report NG・「出していない綴り」の行が無い "$(verdict_requiring_line_of "$ng_output" 出していない綴り)" "求める行が出力に無ければ、判定に行が無いことを続ける"
report broken "$(verdict_requiring_line_of "$(reporting_output_of fake_reporting NG 0)" 偽の照合のケース)" "求める行が出力にあっても、cases_failed を立てていない NG の出力は NG と読まず broken"

picked_label="UTF-8 のロケールでも、拾った行を 1 行ずつ、途中で切れたバイトも含めて字のまま並べる"
picked_rows=('2:   \n と %s と & の行  ' $'3: caf\351' '4: 次の行')
if [ "$( (export LC_ALL=C.UTF-8; one=あ; echo "${#one}") 2>/dev/null)" = 1 ]; then
  picked_answer="拾う行を置けなかった"
  if printf '%s\n' "${picked_rows[@]}" >"$work/picked.txt"; then
    picked_answer="$(export LC_ALL=C.UTF-8; report_no_picked_lines_per_file cat "$work/picked.txt" ファイル "$work" '' ' に無い' ' にある' |
      LC_ALL=C tr '\n\351' '/?')"
  fi
  picked_expected="$(printf '%s\n' 'NG   picked.txt にある' "${picked_rows[@]/#/       picked.txt:}" | LC_ALL=C tr '\n\351' '/?')"
  report "$picked_expected" "$picked_answer" "$picked_label"
else
  report_skipped_cases 'LC_ALL を C.UTF-8 にした bash が「あ」を 1 文字と数える、が成り立たない' "$picked_label"
fi

unreadable_list_root="$work/unreadable-list"
unreadable_list_files="$(rows_repeated_past_pipe_capacity_of "$unreadable_list_root/a.txt")"
unreadable_list_answer="$(with_unwritable_here_string report_no_picked_lines_per_file cat "$unreadable_list_files" ファイル "$unreadable_list_root" '頭 ' ' に無い' ' にある' | paste -sd '/' -)"
report "NG   頭 $unreadable_list_root の下のファイルの一覧を読めない" "$unreadable_list_answer" "1 ファイルずつの報告は、一覧を渡す here-string を読めなければ、渡した頭と根を付けた、一覧を読めない行だけを出す"

literal_root="$work/root[1]"
literal_files="$literal_root/none\\t.txt "$'\n'"$literal_root/gone\\t.txt "$'\n'"$literal_root/some\\t.txt "
literal_answer="ファイルを置けなかった"
reported_growth="ファイルを置けなかった"
if place_file_under "$literal_root" 'none\t.txt ' </dev/null && place_file_under "$literal_root" 'some\t.txt ' <<<'2: 行'; then
  literal_answer="$(report_no_picked_lines_per_file cat "$literal_files" ファイル "$literal_root" '' に無い にある 2>/dev/null | paste -sd '/' -)"
  reported_growth="$(
    before=$cases_reported
    report_no_picked_lines_per_file cat "$literal_files" ファイル "$literal_root" '' に無い にある >/dev/null 2>&1
    report_no_picked_lines_per_file cat '' ファイル "$literal_root" '' に無い にある >/dev/null 2>&1
    echo "$((cases_reported - before))"
  )"
fi
literal_expected="$(printf '%s\n' 'ok   none\t.txt に無い' 'NG   gone\t.txt  を読めない' 'NG   some\t.txt にある' '       some\t.txt :2: 行' | paste -sd '/' -)"
report "$literal_expected" "$literal_answer" "1 ファイルずつの報告は、名前に \\ と末尾の空白が、根に [1] があるファイルも、読めないものを含めて、根からのパスを字のまま出す"
report 0 "$reported_growth" "1 ファイルずつの報告は、ok の行・拾った行のある NG の行・読めない行・見つからない行を出しても、走らせた件数 cases_reported を変えない"

# 判定の読み取りの表に書いた出力を、検出器の標準出力にする。
#
# $1 表に書いた出力。`-` なら何も出さない
row_output() {
  [ "$1" = "-" ] && return 0
  printf '%s\n' "$1"
}

# 表に書いた終了コードと出力から、`decide` の判定を返す。見出しの正規表現は `^\[alpha\]` に固定する。
#
# $1 表に書いた終了コード
# $2 表に書いた出力
decide_row() {
  decide "$(row_output "$2")" "$1" '^\[alpha\]'
}

cases_before=$cases_reported
while IFS='|' read -r expected label status output; do
  [ -n "$label" ] || continue
  report "$expected" "$(decide_row "$status" "$output")" "$label"
done <<'DECIDE_CASES'
pass|exit 0 で何も出さなければ pass|0|-
pass|exit 0 で見出しに当たらない行だけを出すなら pass|0|違反 0 件
deny|exit 1 で見出しを出せば deny|1|[alpha] 1 件
broken|exit 1 なのに何も出さなければ broken|1|-
broken|exit 1 なのに見出しに当たらない行だけを出すなら broken|1|違反 0 件
broken|見出しを出したまま exit 0 なら broken|0|[alpha] 1 件
broken|exit 2 で何も出さなければ broken|2|-
broken|exit 2 で見出しを出しても broken|2|[alpha] 1 件
DECIDE_CASES
report_cases_ran DECIDE_CASES "$cases_before"

headed_past_pipe_capacity="$(lines_past_pipe_capacity '[alpha] 1 件')"
unheaded_past_pipe_capacity="$(lines_past_pipe_capacity '違反 0 件')"
report broken "$(with_unwritable_here_string decide "$headed_past_pipe_capacity" 0 '^\[alpha\]')" "見出しの有無を確かめられなければ、見出しを出したまま exit 0 でも pass と読まず broken"
report broken "$(with_unwritable_here_string decide "$unheaded_past_pipe_capacity" 0 '^\[alpha\]')" "見出しの有無を確かめられなければ、見出しの無い exit 0 も pass と読まず broken"
report broken "$(decide '違反 0 件' 0 '[' 2>/dev/null)" "見出しの正規表現が grep -E に通らなければ、exit 0 でも pass と読まず broken"
report broken "$(decide '違反 0 件' 0 '(' 2>/dev/null)" "見出しの正規表現が基本正規表現としては通っても grep -E に通らなければ、exit 0 を pass と読まず broken"
report deny "$(decide '[beta] 1 件' 1 '^\[(alpha|beta)\]')" "見出しの正規表現を grep -E で読み、選択（|）で当たる見出しを exit 1 で出せば deny"
report broken "$(with_unwritable_here_string decide "$unheaded_past_pipe_capacity" 1 '^\[alpha\]')" "見出しの有無を確かめられなければ、見出しの無い exit 1 を deny と読まず broken"
report deny "$(decide "$headed_past_pipe_capacity" 1 '^\[alpha\]')" "パイプの容量を超える出力でも、exit 1 で見出しを出せば deny"

# `root_masked_answer_of` は表にせず直に呼ぶ。見出しの正規表現は `decide` の表と同じく `^\[alpha\]`。
newline=$'\n'
report "deny <根>/a,<根>/b" \
  "$(root_masked_answer_of "[alpha] 2 件${newline}r${newline}/a${newline}r${newline}/b" 1 '^\[alpha\]' "r$newline")" \
  "根が改行を含んでも、根を <根> に置き換えてから行に分け、2 行目からを , でつないで判定の後ろに並べる"
report "deny <根>/x,ab/x" "$(root_masked_answer_of "[alpha] 2 件${newline}a*/x${newline}ab/x" 1 '^\[alpha\]' 'a*')" \
  "根の中の * はパターンとして読まず、字句のまま置き換える"
report pass "$(root_masked_answer_of '' 0 '^\[alpha\]' r)" "出力が 1 行以下なら、判定だけを出す"
report deny "$(root_masked_answer_of '[alpha] 1 件' 1 '^\[alpha\]' r)" "出力が改行の無い空でない 1 行でも、判定だけを出す"

# grep を、渡した件数を 1 行出して渡した終了コードで終わる関数に差し替えたうえで、渡したコマンドをサブシェルで
# 1 回走らせ、その標準出力を返し、渡したコマンドの終了コードで終わる。GNU grep が入力を読めずに件数 0 と
# 終了コード 2 で終わる形は、`decide` と `all_in_category` の中の here-string からも、`selected_line_count_of` に
# here-string で渡す入力からも起こせないので、grep の答えのほうを差し替えて作る。
#
# $1 grep が出す件数
# $2 grep の終了コード
# $@（3 つ目から）走らせるコマンドと引数
with_grep_answering() (
  fake_grep_count="$1"
  fake_grep_status="$2"
  shift 2
  grep() {
    printf '%s\n' "$fake_grep_count"
    return "$fake_grep_status"
  }
  "$@"
)

report broken "$(with_grep_answering 0 2 decide '違反 0 件' 0 '^\[alpha\]')" "grep が件数 0 を出しても終了コード 2 で終われば、見出しの有無を確かめられないとして、検出器が exit 0 でも pass と読まず broken"
report broken "$(with_grep_answering 1 2 decide '[alpha] 1 件' 1 '^\[alpha\]')" "grep が見出しの件数を出しても終了コード 2 で終われば、検出器が exit 1 でも deny と読まず broken"
report no "$(with_grep_answering 0 2 all_in_category 'ok   ケース' '^ok ' && echo yes || echo no)" "grep が件数 0 を出しても終了コード 2 で終われば、すべての行が見出しで始まるとは読まない"
report yes "$(with_grep_answering 0 1 all_in_category 'ok   ケース' '^ok ' && echo yes || echo no)" "grep が件数 0 を出して終了コード 1 で終われば、すべての行が見出しで始まると読む"
report no "$(with_grep_answering 0 0 all_in_category 'ok   ケース' '^ok ' && echo yes || echo no)" "grep が件数 0 を出しても終了コード 0 で終われば、件数と終了コードが食い違うとして、すべての行が見出しで始まるとは読まない"
report no "$(all_in_category '(' '(' 2>/dev/null && echo yes || echo no)" "見出しの正規表現が grep -E に通らなければ、すべての行が見出しで始まるとは読まない"
report no "$(with_unwritable_here_string all_in_category "$(lines_past_pipe_capacity 'ok   ケース')" '^ok ' && echo yes || echo no)" "here-string の一時ファイルを書けなければ、すべての行が見出しで始まる報告でも、すべての行が見出しで始まるとは読まない"
report yes "$(all_in_category $'[alpha] 1 件\n[alpha] 2 件' '^\[alpha\]' && echo yes || echo no)" "渡した見出しの正規表現にすべての行が当たれば、すべての行が見出しで始まると読む"
report no "$(all_in_category $'[alpha] 1 件\n[beta] 2 件' '^\[alpha\]' && echo yes || echo no)" "渡した見出しの正規表現に当たらない行が 1 行でもあれば、すべての行が見出しで始まるとは読まない"
report broken "$(with_grep_answering 0 0 decide '違反 0 件' 0 '^\[alpha\]')" "grep が件数 0 を出しても終了コード 0 で終われば、件数と終了コードが食い違うとして、検出器が exit 0 でも pass と読まず broken"
report broken "$(with_grep_answering 1 1 decide '[alpha] 1 件' 1 '^\[alpha\]')" "grep が見出しの件数 1 を出しても終了コード 1 で終われば、件数と終了コードが食い違うとして、検出器が exit 1 でも deny と読まず broken"

# 渡したコマンドを 1 回走らせ、成功すれば `件数=<出した件数>`、失敗すれば `失敗`（失敗しても何かを出したなら
# `失敗 出力=<出した行>`）を出す。
#
# $@ 走らせるコマンドと引数
count_verdict_of() {
  local count
  if count="$("$@")"; then
    printf '件数=%s\n' "$count"
    return 0
  fi
  echo "失敗${count:+ 出力=$count}"
}

report 件数=0 "$(with_grep_answering 0 1 count_verdict_of selected_line_count_of -E '^\[alpha\]' <<<'[alpha] 1 件')" "grep が件数 0 を出して終了コード 1 で終われば、件数 0 を出す"
report 件数=3 "$(with_grep_answering 3 0 count_verdict_of selected_line_count_of -E '^\[alpha\]' <<<'[alpha] 1 件')" "grep が正の件数を出して終了コード 0 で終われば、その件数を出す"
report 失敗 "$(with_grep_answering 0 2 count_verdict_of selected_line_count_of -E '^\[alpha\]' <<<'違反 0 件')" "grep が件数 0 を出しても終了コード 2 で終われば、件数を出さずに失敗する"
report 失敗 "$(with_grep_answering 0 0 count_verdict_of selected_line_count_of -E '^\[alpha\]' <<<'違反 0 件')" "grep が件数 0 を出しても終了コード 0 で終われば、件数と終了コードが食い違うとして、件数を出さずに失敗する"
report 失敗 "$(with_grep_answering 1 1 count_verdict_of selected_line_count_of -E '^\[alpha\]' <<<'[alpha] 1 件')" "grep が件数 1 を出しても終了コード 1 で終われば、件数と終了コードが食い違うとして、件数を出さずに失敗する"
report 失敗 "$(with_grep_answering 1 2 count_verdict_of selected_line_count_of -E '^\[alpha\]' <<<'[alpha] 1 件')" "grep が件数 1 を出しても終了コード 2 で終われば、件数を出さずに失敗する"
report 失敗 "$(count_verdict_of selected_line_count_of -E '(' <<<'(' 2>/dev/null)" "正規表現が grep -E に通らなければ、件数を出さずに失敗する"
count_input="$(mktemp "$work/count-input.XXXXXX")" || exit 1
printf '[alpha] 1 件\n違反 0 件\n[alpha] 2 件\n' >"$count_input"
report 件数=2 "$(count_verdict_of selected_line_count_of -E '^\[alpha\]' "$count_input" </dev/null)" "ファイルを渡せば、そのファイルの中で正規表現に当たる行の件数を出す"
rm -f "$count_input"
report 失敗 "$(with_grep_answering 'f:1' 0 count_verdict_of selected_line_count_of -E '^\[alpha\]' <<<'[alpha] 1 件')" "grep が件数の行で数の前に別の語を出せば、終了コード 0 でも件数を出さずに失敗する"
report 失敗 "$(with_grep_answering '' 1 count_verdict_of selected_line_count_of -E '^\[alpha\]' <<<'違反 0 件')" "grep が件数の行を空で出せば、終了コード 1 でも件数 0 と読まずに失敗する"
count_files="$(mktemp -d "$work/count-files.XXXXXX")" || exit 1
printf '違反 0 件\n' >"$count_files/1-none.txt"
printf '[alpha] 1 件\n' >"$count_files/2-one.txt"
report 失敗 "$(cd "$count_files" && count_verdict_of selected_line_count_of -E '^\[alpha\]' 1-none.txt 2-one.txt </dev/null)" "ファイルを 2 つ渡せば、件数の行が <ファイル>:<件数> になるので、件数を出さずに失敗する"
rm -rf "$count_files"

ng_and_near_misses=$'NG   a\nok   b\nNG\n  NG   c\nNGx d\nNG   e'
report '終了コード 3・NG 2 行' "$(finished_table_run_answer_of "$ng_and_near_misses" 3)" \
  "判定表を走らせた答えは、渡した終了コードと、行頭が NG と空白の行だけを数えた数を出す"
report '終了コード 0・NG 0 行' "$(finished_table_run_answer_of 'ok   b' 0)" "判定表を走らせた答えは、NG の行が無ければ 0 行にする"
report '終了コード 1・NG ? 行' \
  "$(with_unwritable_here_string finished_table_run_answer_of "$(lines_past_pipe_capacity 'NG   a')" 1)" \
  "判定表の出力を渡す here-string を読めなければ、NG の行を 0 と読まず ? にする"

cases_before=$cases_reported
while IFS='|' read -r expected label status output; do
  [ -n "$label" ] || continue
  report "$expected" "$(decide_by_permission "$(row_output "$output")" "$status")" "$label"
done <<'PERMISSION_CASES'
deny|PreToolUse フックが exit 0 で deny の JSON を返せば deny|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}
pass|PreToolUse フックが exit 0 で何も出さなければ pass|0|-
pass|PreToolUse フックが exit 0 で additionalContext だけを返すなら pass|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"x"}}
pass|PreToolUse フックが exit 0 で ask の JSON を返すなら deny と読まず pass|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask"}}
pass|PreToolUse フックが exit 0 で allow の JSON を返すなら deny と読まず pass|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow"}}
broken|PreToolUse フックが deny の JSON を返しても exit 0 以外なら broken|1|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}
broken|閉じ括弧が欠けて JSON として読めない deny の出力は、exit 0 でも deny と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}
broken|JSON のオブジェクトになっていない permissionDecision と deny の綴りだけの出力は、exit 0 でも deny と読まず broken|0|"permissionDecision": "deny"
broken|permissionDecisionReason の引用符がエスケープされず JSON として読めない deny の出力は、exit 0 でも deny と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"a"b"}}
broken|deny の JSON の後に別の JSON が続く出力は、exit 0 でも deny と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}} {"x":1}
broken|hookEventName が PreToolUse でない deny の JSON は、exit 0 でも deny と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PostToolUse","permissionDecision":"deny"}}
broken|hookEventName の無い deny の JSON は、exit 0 でも deny と読まず broken|0|{"hookSpecificOutput":{"permissionDecision":"deny"}}
broken|hookSpecificOutput の外に permissionDecision の deny を置いた JSON は、exit 0 でも deny と読まず broken|0|{"permissionDecision":"deny"}
broken|JSON として読めない出力は、deny の綴りが無くても exit 0 を pass と読まず broken|0|deny と言いたかった行
broken|decision と reason を持つ旧い形の拒否の JSON は、想定外のトップレベルのキーとして exit 0 を pass と読まず broken|0|{"decision":"block","reason":"x"}
broken|オブジェクトでない数の値だけの出力は、exit 0 を pass と読まず broken|0|1
broken|オブジェクトでない null だけの出力は、exit 0 を pass と読まず broken|0|null
broken|PreToolUse の deny の JSON でも、トップレベルに decision のような想定外のキーを併せ持てば、exit 0 でも deny と読まず broken|0|{"decision":"block","hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}
broken|hookSpecificOutput がオブジェクトでも null でもない文字列の出力は、exit 0 を pass と読まず broken|0|{"hookSpecificOutput":"deny"}
deny|PreToolUse の deny の JSON がトップレベルに systemMessage を併せ持っても、exit 0 なら deny|0|{"systemMessage":"x","hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}
pass|hookEventName の無い allow の JSON は、deny でないので hookEventName を見ず exit 0 なら pass|0|{"hookSpecificOutput":{"permissionDecision":"allow"}}
PERMISSION_CASES
report_cases_ran PERMISSION_CASES "$cases_before"

no_jq_path="$work/no-jq-path"
mkdir -p "$no_jq_path" || exit 1
report broken "$(PATH="$no_jq_path" decide_by_permission '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}' 0 2>/dev/null)" "jq が無ければ、deny の JSON を exit 0 で返しても deny と読まず broken"
report pass "$(decide_by_permission $' \t\n\t ' 0)" "空白とタブだけの出力は、何も出さないのと同じく exit 0 なら pass"
denied_past_pipe_capacity="{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"deny\",\"permissionDecisionReason\":\"$(repeated_lines_of "$pipe_capacity_bytes" x | tr -d '\n')\"}}"
report deny "$(with_unwritable_here_string decide_by_permission "$denied_past_pipe_capacity" 0)" "here-string の一時ファイルを書けなくても、パイプの容量を超える deny の JSON は deny"
report broken "$(set +o pipefail; decide_by_permission '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}' 1)" "pipefail を外して呼んでも、フックが deny の JSON を返して exit 0 以外で終われば broken"

# 標準入力が `hook-input` のときだけ、表に書いた出力と終了コードを返す PreToolUse フックのスタブを置く。
# 標準入力が違えば exit 3 で落ちるので、フックへ標準入力を渡さない実装は broken になる。
#
# $1 表に書いた終了コード
# $2 表に書いた出力（スタブが `printf` の書式として出す。後ろに改行は足さない）
# $3 スタブを書くパス
place_permission_hook() {
  {
    printf '%s\n' '[ "$(cat)" = "hook-input" ] || exit 3'
    [ "$2" = "-" ] || printf 'printf %q\n' "$2"
    printf 'exit %s\n' "$1"
  } >"$3"
}

cases_before=$cases_reported
while IFS='|' read -r expected label status output; do
  [ -n "$label" ] || continue
  place_permission_hook "$status" "$output" "$work/hook.sh"
  report "$expected" "$(printf 'hook-input' | hook_verdict_by_permission "$work/hook.sh")" "$label"
done <<'HOOK_CASES'
deny|フックへ標準入力を渡し、exit 0 で deny の JSON が返れば deny|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}
pass|フックへ標準入力を渡し、exit 0 で何も返らなければ pass|0|-
broken|フックが deny の JSON を返しても exit 0 以外なら broken|1|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}
broken|フックが exit 0 で deny の JSON の後に NUL を出せば、deny と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}\0
broken|フックが exit 0 で deny の JSON の permissionDecisionReason の文字列の中に NUL を出せば、deny と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"a\0b"}}
broken|フックが exit 0 で deny の JSON のフィールドの間に NUL を出せば、deny と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse",\0"permissionDecision":"deny"}}
broken|フックが exit 0 で deny の JSON の前に NUL を出せば、deny と読まず broken|0|\0{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}
broken|フックが exit 0 で deny の JSON の数値の直後に NUL を出せば、deny と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","n":1\0}}
broken|フックが exit 0 で allow の JSON の数値の直後に NUL を出せば、pass と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow","n":1\0}}
broken|フックが exit 0 で allow の JSON の後に NUL を出せば、pass と読まず broken|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow"}}\0
broken|フックが exit 0 で NUL だけを出せば、何も出さないのと同じとは読まず broken|0|\0
deny|フックが exit 0 で deny の JSON の permissionDecisionReason に NUL をエスケープで書けば、生の NUL ではないので deny|0|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"a\\u0000b"}}
pass|フックが exit 0 で復帰と改行だけを出せば、空白と改行だけなので pass|0|\r\n
broken|フックが exit 0 で改ページだけを出せば、JSON の空白ではないので pass と読まず broken|0|\f
broken|フックが exit 0 で垂直タブだけを出せば、JSON の空白ではないので pass と読まず broken|0|\v
broken|フックが exit 0 で BOM だけを出せば、JSON の空白ではないので pass と読まず broken|0|\xef\xbb\xbf
HOOK_CASES
report_cases_ran HOOK_CASES "$cases_before"
report broken "$(verdict_by_permission_of printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"}}\0')" "bash 以外のコマンドを通して走らせたフックが、exit 0 で deny の JSON の後に NUL を出せば、deny と読まず broken"

cases_before=$cases_reported
while IFS='|' read -r expected label table_expected status output; do
  [ -n "$label" ] || continue
  decision="$(decide_row "$status" "$output")"
  report "$expected" "$(normalize_miss "$table_expected" "$decision")" "$label"
done <<'MISS_CASES'
miss|取りこぼしを期待した表で exit 0 かつ何も出さなければ miss|miss|0|-
pass|pass を期待した表で exit 0 かつ何も出さなければ miss と読まず pass|pass|0|-
deny|取りこぼしを期待した表でも exit 1 で見出しを出せば deny|miss|1|[alpha] 1 件
broken|取りこぼしを期待した表でも exit 2 なら miss と読まず broken|miss|2|-
broken|取りこぼしを期待した表でも見出しを出したまま exit 0 なら miss と読まず broken|miss|0|[alpha] 1 件
MISS_CASES
report_cases_ran MISS_CASES "$cases_before"

# 表を回したことにして、`report_cases_ran` を 1 回呼ぶ。件数を 0 から数え直すので、表の前の `report` の
# 回数は表に書いたものだけになる。
#
# $1 表の前に呼ぶ `report` の回数
# $2 表の中で呼ぶ `report`（`-` なら呼ばない。`ok` なら期待どおりの 1 件、`NG` なら食い違う 1 件）
# $3 回す前の件数の渡し方（`取る` なら回す前の `cases_reported`、`空` なら空の綴り）
ran_row() {
  local reported_before="$1" inside="$2" taken="$3" before="" n
  cases_reported=0
  for ((n = 0; n < reported_before; n++)); do report ok ok "表の前のケース"; done
  [ "$taken" = "取る" ] && before="$cases_reported"
  case "$inside" in
    ok) report ok ok "表の中のケース" ;;
    NG) report ok pass "表の中のケース" ;;
  esac
  report_cases_ran 表 "$before"
}

# 表の中の `report` が NG を出しても、`report_cases_ran` が走った 1 件に数えたかを返す。数えていれば
# `走った`、数えていなければ `走っていない`。`reporting_verdict_of` は使わない（表の中の NG で `cases_failed` が立つ）。
#
# $@ `ran_row` の引数
ran_counted() {
  local output
  local said_ran=false said_not_ran=false
  output="$(ran_row "$@")"
  grep -qx 'ok   表 のケースが走った' <<<"$output" && said_ran=true
  grep -q 'のケースが 1 件も走っていない' <<<"$output" && said_not_ran=true
  # ok と NG の両方を出す出力を、この行が走ったと読まないため。
  if [ "$said_ran" = true ] && [ "$said_not_ran" = false ]; then
    echo "走った"
    return 0
  fi
  echo "走っていない"
}

cases_before=$cases_reported
while IFS='|' read -r expected label reported_before inside taken; do
  [ -n "$label" ] || continue
  if [ "$expected" = "走った" ]; then
    decision="$(ran_counted "$reported_before" "$inside" "$taken")"
  else
    decision="$(reporting_verdict_of ran_row "$reported_before" "$inside" "$taken")"
  fi
  report "$expected" "$decision" "$label"
done <<'RAN_CASES'
NG|表の中で report を 1 回も呼ばなければ NG になり cases_failed を立てる|0|-|取る
ok|表の中で report を 1 回呼べば ok の行だけを出し cases_failed を立てない|0|ok|取る
NG|表の前に report を呼んでいても、表の中で 0 回なら NG|1|-|取る
走った|表の中の report が食い違って NG を出しても、走った 1 件に数える|0|NG|取る
NG|回す前の件数が数値でない（空）なら NG になり cases_failed を立てる|1|ok|空
RAN_CASES
report_cases_ran RAN_CASES "$cases_before"

# `cases-report.sh` を source している `*.sh` を、`<root>` の下から 1 行 1 本で出す。`<root>` の下の `node_modules/`・
# `.git/`・`target/` の下は見ない(`<root>` の名前は問わない)。1 本も無ければ何も出さずに 1 を返す。一覧にできなければ、途中まで
# 出していても 2 以上を返す。`<root>` が空なら、一覧にできないとして何も探さずに 2 を返す。
#
# $1 探すルート
tables_sourcing_cases_report() {
  [ -n "$1" ] || return 2
  grep -rlE --include='*.sh' --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=target \
    '^[[:space:]]*(source|\.)[[:space:]].*cases-report\.sh' "$1/" | sort
}

# `<root>` の下で `cases-report.sh` を source している判定表ごとに、最後の文が `exit "$cases_failed"` かを
# 1 行で出す。1 本も見つからなければ、集め方が壊れているので NG にする。
# 判定表を一覧にできないときは、一覧に出た判定表も照らさず、NG の行だけを出して `cases_failed` を立てる。
# 判定表の一覧を 1 行も読めないときも、NG の行を出して `cases_failed` を立てる。
#
# $1 探すルート
report_tables_exit_with_cases_failed() {
  local root="$1" tables table status
  local scanned=0
  tables="$(tables_sourcing_cases_report "$root")"
  status=$?
  if [ "$status" -ge 2 ]; then
    printf 'NG   %s の下の cases-report.sh を source する判定表を一覧にできない\n' "$root"
    cases_failed=1
    return 0
  fi
  if [ -z "$tables" ]; then
    printf 'NG   %s の下に cases-report.sh を source する判定表が見つからない\n' "$root"
    cases_failed=1
    return 0
  fi
  while IFS= read -r table; do
    scanned=$((scanned + 1))
    report_exits_with_cases_failed "$table" "${table#"$root"/}"
  done <<<"$tables"
  [ "$scanned" -gt 0 ] && return 0
  printf 'NG   %s の下の cases-report.sh を source する判定表の一覧を読めない\n' "$root"
  cases_failed=1
}

# 最後の文の照合の表に書いた終わり方を、判定表の末尾の行にする。表に知らない終わり方なら 1 を返す。
#
# $1 終わり方
table_ending() {
  case "$1" in
    exit) printf '%s\n' 'exit "$cases_failed"' ;;
    exit-then-comments) printf '%s\n' 'exit "$cases_failed"' '' '# 後ろはコメントだけ' '  # 字下げしたコメント' ;;
    exit-0) printf '%s\n' 'exit 0' ;;
    no-exit) ;;
    echo-after-exit) printf '%s\n' 'exit "$cases_failed"' 'echo "後ろの文"' ;;
    commented-exit) printf '%s\n' '# exit "$cases_failed"' ;;
    if-form)
      printf '%s\n' 'if [ "$cases_failed" -ne 0 ]; then' '  echo "判定表と食い違いがあります"' '  exit 1' 'fi' \
        'echo "期待どおり"'
      ;;
    unquoted) printf '%s\n' 'exit $cases_failed' ;;
    braced) printf '%s\n' 'exit "${cases_failed}"' ;;
    indented-exit) printf '%s\n' '  exit "$cases_failed"' ;;
    trailing-comment) printf '%s\n' 'exit "$cases_failed"  # 終わり' ;;
    *) return 1 ;;
  esac
}

# 最後の文の照合の表に書いた読み方を、`cases-report.sh` を読む行にする。`mention` はコメントで触れるだけ。
# 表に知らない読み方なら 1 を返す。
#
# $1 読み方
table_sourcing() {
  case "$1" in
    source) printf '%s\n' 'source "$lib_dir/cases-report.sh"' ;;
    dot) printf '%s\n' '. "$lib_dir/cases-report.sh"' ;;
    indented-source) printf '%s\n' '  source "$lib_dir/cases-report.sh"' ;;
    mention) printf '%s\n' '# source "$lib_dir/cases-report.sh" はしない' ;;
    *) return 1 ;;
  esac
}

# 最後の文の照合の表に書いた `読み方:終わり方` を、置く判定表の 2 行目から後の行にする。読み方か終わり方に表の知らない
# 綴りがあれば 1 を返す。
#
# $1 `読み方:終わり方`
placed_table_lines_of() {
  table_sourcing "${1%%:*}" || return 1
  printf '%s\n' 'report ok ok "ケース"'
  table_ending "${1#*:}"
}

cases_before=$cases_reported
report_placed_script_cases report_tables_exit_with_cases_failed placed_table_lines_of "$work/placed" <<'EXIT_CASES'
ok|最後の文が exit "$cases_failed" なら ok|a-cases.sh=source:exit
ok|exit "$cases_failed" の後ろがコメントと空行だけなら ok|a-cases.sh=source:exit-then-comments
NG|最後の文が exit 0 なら NG|a-cases.sh=source:exit-0
NG|exit を消して最後の文が report になっていれば NG|a-cases.sh=source:no-exit
NG|exit "$cases_failed" の後ろに echo があれば NG|a-cases.sh=source:echo-after-exit
NG|exit "$cases_failed" をコメントにしていれば NG|a-cases.sh=source:commented-exit
NG|cases_failed を if で見て echo で終わる形なら NG|a-cases.sh=source:if-form
NG|引用符の無い exit $cases_failed なら NG|a-cases.sh=source:unquoted
NG|exit "${cases_failed}" なら NG|a-cases.sh=source:braced
NG|字下げした exit "$cases_failed" なら NG|a-cases.sh=source:indented-exit
NG|行末にコメントのある exit "$cases_failed" なら NG|a-cases.sh=source:trailing-comment
NG|. で読む判定表が exit 0 なら NG|a-cases.sh=source:exit b-cases.sh=dot:exit-0
NG|字下げした source で読む判定表が exit 0 なら NG|a-cases.sh=source:exit b-cases.sh=indented-source:exit-0
ok|コメントで cases-report.sh に触れるだけのファイルは見ない|a-cases.sh=source:exit b.sh=mention:no-exit
ok|node_modules の下の判定表は見ない|a-cases.sh=source:exit node_modules/pkg/b-cases.sh=source:exit-0
ok|.git の下の判定表は見ない|a-cases.sh=source:exit .git/hooks/b-cases.sh=source:exit-0
ok|target の下の判定表は見ない|a-cases.sh=source:exit target/cases.x/b-cases.sh=source:exit-0
NG|cases-report.sh を source する判定表が 1 本も無ければ NG|-
NG|正しい判定表と exit 0 の判定表が並んでいれば NG|a-cases.sh=source:exit lib/b-cases.sh=source:exit-0
NG|exit 0 の判定表が正しい判定表より先に並んでいても NG|a-cases.sh=source:exit-0 lib/b-cases.sh=source:exit
EXIT_CASES
report_cases_ran EXIT_CASES "$cases_before"

past_root="$work/past-capacity"
past_decision="判定表を置けなかった"
if place_tables_past_pipe_capacity "$past_root"; then
  past_output="$(with_unwritable_here_string reporting_output_of report_tables_exit_with_cases_failed "$past_root")"
  past_decision="$(verdict_requiring_line_of "$past_output" 'の下の cases-report.sh を source する判定表の一覧を読めない')"
fi
report NG "$past_decision" "判定表の一覧を渡す here-string を読めず、1 本も照らせないと NG にする"

# 1 つ目の引数が渡した綴りのときだけ、渡した行を走らせてから 137 で終わり、それ以外は本物に渡す偽の grep を置き、PATH の先頭に足す値を
# 出す。置けなければ 1 を返す。
#
# $1 落ちる 1 つ目の引数の綴り
# $2 落ちる前に走らせる行
failing_grep_path_prefix_of() {
  printf '[ "${1:-}" != %q ] || { %s; exit 137; }\n' "$1" "$2" | intercepting_program_path_prefix_in "$work/failing-grep-bin" grep
}

# `failing_grep_path_prefix_of` の偽の grep の下で `report_tables_exit_with_cases_failed` を呼んだ報告を、行を `/` でつないで
# 出す。偽の grep を置けなければ `落ちる grep を置けなかった` を出す。
#
# $1 落ちる 1 つ目の引数の綴り
# $2 落ちる前に走らせる行
# $3 照らす根
exit_report_under_failing_grep_of() {
  local prefix
  prefix="$(failing_grep_path_prefix_of "$1" "$2")" || {
    echo "落ちる grep を置けなかった"
    return 0
  }
  (PATH="$prefix$PATH" && report_tables_exit_with_cases_failed "$3" 2>/dev/null) | paste -sd '/' -
}

unreadable_root="$work/unreadable"
listed_answer="判定表を置けなかった"
silent_answer="判定表を置けなかった"
unread_answer="判定表を置けなかった"
statement_answer="判定表か、落ちる grep を置けなかった"
if place_scripts_from_line_names placed_table_lines_of "a-cases.sh=source:exit b-cases.sh=source:exit-0" "$unreadable_root"; then
  printing_line="$(printf '%q "$@"' "$(type -P grep)")"
  listed_answer="$(exit_report_under_failing_grep_of -rlE "$printing_line" "$unreadable_root")"
  silent_answer="$(exit_report_under_failing_grep_of -rlE : "$unreadable_root")"
  unread_answer="$(exit_report_under_failing_grep_of -vE : "$unreadable_root")"
  if statement_grep_prefix="$(failing_grep_path_prefix_of -vE "$printing_line")"; then
    statement_answer="$( (PATH="$statement_grep_prefix$PATH" && last_statement "$unreadable_root/a-cases.sh"; echo "終了コード $?") | paste -sd '/' -)"
  fi
fi
unlisted_expected="NG   $unreadable_root の下の cases-report.sh を source する判定表を一覧にできない"
report "$unlisted_expected" "$listed_answer" "判定表の一覧を出してから grep が落ちれば、一覧に出た判定表を照らさず、根を付けた、一覧にできない行だけを出す"
report "$unlisted_expected" "$silent_answer" "判定表の一覧を出す grep が何も出さずに落ちれば、判定表が「見つからない」とは言わず、根を付けた、一覧にできない行だけを出す"
unread_expected="$(printf 'NG   %s の最後の文を読めない\n' a-cases.sh b-cases.sh | paste -sd '/' -)"
report "$unread_expected" "$unread_answer" "最後の文を読む grep が何も出さずに落ちれば、exit \"\$cases_failed\" で終わる判定表も exit 0 で終わる判定表も、最後の文が空とは言わず、読めない行だけを出す"
report '終了コード 2' "$statement_answer" "最後の文を読む grep が行を出してから落ちれば、last_statement は何も出さずに 2 を返す"

no_table_root="$work/no-table"
no_table_answer="根を置けなかった"
if mkdir "$no_table_root"; then
  no_table_answer="$(report_tables_exit_with_cases_failed "$no_table_root" 2>/dev/null | paste -sd '/' -)"
fi
report "NG   $no_table_root の下に cases-report.sh を source する判定表が見つからない" "$no_table_answer" "判定表が 1 本も無ければ、一覧にできないとは言わず、根を付けた、見つからない行だけを出す"

comment_only_answer="判定表を置けなかった"
if place_file_under "$work/comment-only" a-cases.sh <<<'# コメントだけ'; then
  comment_only_answer="$(report_exits_with_cases_failed "$work/comment-only/a-cases.sh" a-cases.sh 2>/dev/null | paste -sd '/' -)"
fi
report 'NG   a-cases.sh の最後の文が exit "$cases_failed" ではない（最後の文: 空）' "$comment_only_answer" "コメントだけの判定表は、最後の文を読めないとは言わず、最後の文が空の行だけを出す"

repo_root="$(cd "$lib_dir/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"
report_tables_exit_with_cases_failed "$repo_root"

# `repo_root` がずれると集める範囲が縮み、相手役の判定表が照合から外れても緑のまま残る。2 本が互いに
# 相手を照合する形なので、相手が集めた範囲に入っていることも見る。一覧を grep へ here-string で渡す理由と、一時ファイルに
# 書けないときの読み方は `cases-report.sh` の冒頭が持つ。
partner_table="harness/githooks/lib/check-tally-cases.sh"
partner_decision="範囲に無い"
if ! real_root_tables="$(tables_sourcing_cases_report "$repo_root")"; then
  partner_decision="一覧を出せなかった"
elif grep -qxF -- "$repo_root/$partner_table" <<<"$real_root_tables"; then
  partner_decision="範囲にある"
fi
report "範囲にある" "$partner_decision" "本物のルートで集めた判定表に $partner_table が入っている"

exit "$cases_failed"
