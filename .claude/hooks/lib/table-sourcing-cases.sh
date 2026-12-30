#!/usr/bin/env bash
#
# 判定表(`*-cases.sh`)が共有の lib(`cases-*.sh`)を読む行の判定表。すべての判定表について、lib を読む行の字面が
# `|| exit <1〜255>` で終わる 1 つの文かを照らす。lib の末尾を壊した写しで実際に 1 で終わるかを見るのは
# `harness/githooks/lib/chained-conditions-cases.sh` の 1 本だけ。
#
# 使い方: bash .claude/hooks/lib/table-sourcing-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 表は 2 つ。
#
# - 再現の表(`期待|ケース名|壊す lib`): 作業ツリーの `.claude/hooks/lib` と `harness/githooks/lib` を一時ディレクトリへ同じ
#   相対の並びで写し、写しの lib(根からのパス。`-` なら壊さない)の末尾に `)` だけの行を足して、写しの
#   `harness/githooks/lib/chained-conditions-cases.sh` を走らせる。判定は `<終了コード>:<ok / NG で始まる行の有無>`
#   (有無は `あり` / `無し` / `確かめられない`)。`chained-conditions-cases.sh` の出力を here-string の一時ファイルに書けない
#   ときに有無を `確かめられない` と読むかは、表の外の 1 件(R1)で見る。R1 は、パイプの容量を超える行を出して 1 で終わる
#   偽の `chained-conditions-cases.sh`(`cases-fixtures.sh` の `place_chained_conditions_past_pipe_capacity`)を置き、
#   一時ファイルを書けなくして(`cases-fixtures.sh` の `with_unwritable_here_string`)走らせる
# - 照合の表(`期待|ケース名|置くもの`): 一時ディレクトリに判定表の木を置いて `report_tables_fail_when_cases_lib_unreadable` を呼ぶ。
#   置くものは `パス=行,行,…` の空白区切り(`-` なら何も置かない。行の綴りは `sourcing_line` の case)で、判定表の 1 行目は
#   `#!/usr/bin/env bash`、2 行目から書いた順に並ぶ。期待は `ok`(ok の行だけを出し、`cases_failed` を立てない)か、
#   `NG` に続けて報告してほしい行(`<根からのパス>:<行番号>`)を空白区切りで並べたもの(NG の行を出し、`cases_failed` を
#   立てる)。置くものに表に無い行の綴りがあるケース(B25)の期待は `表に知らない綴りがある`。
#   ケース名の「または」は `||` を指す(`|` は表の区切り)
#
# 照合の表は `find` で集めた実在の判定表にしか照合の関数を呼ばず、root で走らせると読み取りの権限を外した判定表も
# 読めてしまうので、読めない判定表を表で置けない。照合の関数に無いファイルを渡したときに 0 以外を返すかは、表の外の
# 1 件(D1)で見る。判定表を並べた一覧がパイプの容量を超える根(`cases-fixtures.sh` の `place_tables_past_pipe_capacity`)で、
# 一覧を渡す here-string の一時ファイルを書けなくして照合の関数を呼び、判定表の一覧を読めない行を出して NG になるかは、表の外の
# 1 件(R2)で見る。守られていない行のある判定表・行を拾う関数の `grep` が落ちて読めない判定表・守られている判定表を並べた根と、
# 判定表の無い根の報告を、字のまま出すかは、行を `/` でつないで全文で照らす表の外の 1 件(R3)で見る。
# 行を拾う関数の最後の `sed` だけが落ちるとき、守られている判定表も守られていない行のある判定表も ok にせず、読めない行を出すかは、
# 同じく全文で照らす表の外の 1 件(R4)で見る。拾った行の中に `:` があっても、元の行の字を変えずに出すかは、同じく全文で照らす
# 表の外の 1 件(R5)で見る。判定表の一覧を出してから落ちる `find`(`cases-fixtures.sh` の `listed_then_failing_find_path_prefix_of`)の
# 下で、一覧に出た判定表を ok にも `見つからない` にもせず、一覧にできない行だけを出すかは、同じく全文で照らす表の外の
# 1 件(R6)で見る。何も出さずに落ちる `find`(`cases-fixtures.sh` の `failing_program_path_prefix`)の下でも、`見つからない` にせず、
# 一覧にできない行だけを出すかは、同じく全文で照らす表の外の 1 件(R7)で見る。行を拾う関数の、守られている行を除く `grep`
# (1 つ目の引数が `-vE` のもの)だけが 2 で落ちるとき、守られている判定表も守られていない行のある判定表も、読めない行だけを
# 出すかは、同じく全文で照らす表の外の 1 件(R8)で見る。
#
# 最後に本物のリポジトリのルートで `report_tables_fail_when_cases_lib_unreadable` を呼び、集めた判定表に
# `.github/scripts/check-pr-closing-issue-cases.sh` が入っているかも確かめる(判定表の一覧を出せなければ
# `一覧を出せなかった`)。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# `<root>` の下の判定表(`*-cases.sh`)を、1 行 1 本で並べて出す。`<root>` の下の `node_modules/`・`.git/`・`target/` の下は見ない
# (`<root>` の名前は問わない)。
#
# $1 探すルート
tables_of() {
  find "$1" -mindepth 1 \( -name .git -o -name target -o -name node_modules \) -prune -o -type f -name '*-cases.sh' -print | sort
}

# 判定表のうち、共有の lib(`cases-*.sh`)を `source` / `.` で読む行で、`source` / `.` から `;`・`&`・`|`・`#` の文字を
# 挟まずに `|| exit <1〜255>` で行を終えていないものを `<行番号>: <行>` で出す。コメント行は読む行に当たらない。ヒアドキュメントの
# 中も行として読む。`cases-*.sh` でない名前の lib・`if ! source`・`builtin source`・行継続で分けた読み方は照らさない。
#
# $1 判定表のパス
#
# 判定表を読めなければ何も出さずに 2 を返す。守られている行を除く `grep` が 2 以上で終われば 2 を返す(残る行が無いときの 1 では
# 返さない)。行番号の後ろに空白を足す `sed` が 0 以外で終われば、その終了コードを返す。それ以外は 0 を返す。
unguarded_cases_lib_sourcing_lines_of() {
  local sourcing status statuses
  sourcing="$(grep -nE '^[[:space:]]*(source|\.)[[:space:]].*cases-[A-Za-z0-9_-]*\.sh' "$1")"
  status=$?
  [ "$status" -ge 2 ] && return 2
  [ -n "$sourcing" ] || return 0
  printf '%s\n' "$sourcing" |
    grep -vE '^[0-9]+:[[:space:]]*(source|\.)[[:space:]][^;&|#]*\|\|[[:space:]]*exit[[:space:]]+([1-9]|[1-9][0-9]|1[0-9][0-9]|2[0-4][0-9]|25[0-5])[[:space:]]*$' |
    LC_ALL=C sed 's/:/: /'
  statuses=("${PIPESTATUS[@]}")
  [ "${statuses[1]}" -ge 2 ] && return 2
  return "${statuses[2]}"
}

# `<root>` の下の判定表ごとに、共有の lib を読む行がどれも読み込めなかったときに 0 以外で終えるかを
# `report_no_picked_lines_per_file` で報告する。判定表を一覧にできないときも、NG の行を出して `cases_failed` を立てる。
#
# $1 探すルート
report_tables_fail_when_cases_lib_unreadable() {
  local root="$1" tables
  if ! tables="$(tables_of "$root")"; then
    printf 'NG   %s の下の判定表を一覧にできない\n' "$root"
    cases_failed=1
    return 0
  fi
  report_no_picked_lines_per_file unguarded_cases_lib_sourcing_lines_of "$tables" 判定表 "$root" '' \
    ' は共有の lib を読み込めなければ 0 以外で終える' ' に、共有の lib を読み込めなくても続ける行がある'
}

# 作業ツリーの `.claude/hooks/lib` と `harness/githooks/lib` を `<tree>` の下へ同じ相対の並びで写す。
#
# $1 写す先の根
place_lib_dirs_copy() {
  local tree="$1"
  mkdir -p "$tree/.claude/hooks" "$tree/harness/githooks" || return 1
  cp -R "$repo_root/.claude/hooks/lib" "$tree/.claude/hooks/" || return 1
  cp -R "$repo_root/harness/githooks/lib" "$tree/harness/githooks/"
}

# 写しの `chained-conditions-cases.sh` を走らせ、`<終了コード>:<ok / NG で始まる行の有無>` を出す。有無は `あり` /
# `無し` で、出力を here-string で渡した grep の件数を確かめられなければ `確かめられない`(here-string で渡す理由と、
# 一時ファイルに書けないときの読み方は `cases-report.sh` の冒頭が持つ)。標準エラー(lib を読めなかったときに bash が
# 出す構文エラーを含む)は捨てる。
#
# $1 写しの根
chained_conditions_cases_outcome_of() {
  local output status count found="無し"
  output="$(bash "$1/harness/githooks/lib/chained-conditions-cases.sh" 2>/dev/null)"
  status=$?
  if ! count="$(selected_line_count_of -E '^(ok|NG)' <<<"$output")"; then
    found="確かめられない"
  elif [ "$count" != "0" ]; then
    found="あり"
  fi
  printf '%s:%s\n' "$status" "$found"
}

tree_count=0
cases_before=$cases_reported
while IFS='|' read -r expected label broken_lib; do
  [ -n "$label" ] || continue
  tree_count=$((tree_count + 1))
  tree="$work/tree-$tree_count"
  decision="写しを置けなかった"
  if place_lib_dirs_copy "$tree"; then
    [ "$broken_lib" = "-" ] || printf ')\n' >>"$tree/$broken_lib"
    decision="$(chained_conditions_cases_outcome_of "$tree")"
  fi
  report "$expected" "$decision" "$label"
done <<'UNREADABLE_LIB_CASES'
1:無し|A1 cases-pair-brackets-check.sh の末尾が構文エラーなら、ケースを走らせずに 1 で終わる|harness/githooks/lib/cases-pair-brackets-check.sh
1:無し|A2 cases-report.sh の末尾が構文エラーなら、ケースを走らせずに 1 で終わる|.claude/hooks/lib/cases-report.sh
1:無し|A3 cases-fixtures.sh の末尾が構文エラーなら、ケースを走らせずに 1 で終わる|.claude/hooks/lib/cases-fixtures.sh
1:無し|A4 cases-allowlist.sh の末尾が構文エラーなら、ケースを走らせずに 1 で終わる|harness/githooks/lib/cases-allowlist.sh
0:あり|A5 どの lib も壊さなければ、ケースを最後まで走らせて 0 で終わる|-
UNREADABLE_LIB_CASES
report_cases_ran UNREADABLE_LIB_CASES "$cases_before"

# 照合の表に書いた行の綴りを、判定表の 1 行にする。表に知らない綴りなら 1 を返す。
#
# $1 行の綴り
sourcing_line() {
  case "$1" in
    guarded) printf '%s\n' 'source "$here/cases-report.sh" || exit 1' ;;
    bare) printf '%s\n' 'source "$here/cases-report.sh"' ;;
    dot) printf '%s\n' '. "$here/cases-fixtures.sh"' ;;
    indented) printf '%s\n' '  source "$here/cases-allowlist.sh"' ;;
    exit-0) printf '%s\n' 'source "$here/cases-report.sh" || exit 0' ;;
    true) printf '%s\n' 'source "$here/cases-report.sh" || true' ;;
    trailing-comment) printf '%s\n' 'source "$here/cases-report.sh" || exit 1  # 読めなければ終える' ;;
    exit-99) printf '%s\n' 'source "$here/cases-report.sh" || exit 99' ;;
    exit-255) printf '%s\n' 'source "$here/cases-report.sh" || exit 255' ;;
    exit-256) printf '%s\n' 'source "$here/cases-report.sh" || exit 256' ;;
    commented-exit) printf '%s\n' 'source "$here/cases-report.sh" # || exit 1' ;;
    other-lib) printf '%s\n' 'source "$here/rust-tokens.sh"' ;;
    hyphenated) printf '%s\n' 'source "$here/cases-pair-brackets-check.sh"' ;;
    and-exit) printf '%s\n' 'source "$here/cases-report.sh" && exit 1' ;;
    two-libs) printf '%s\n' 'source "$here/cases-report.sh"; source "$here/cases-fixtures.sh" || exit 1' ;;
    semicolon) printf '%s\n' 'source "$here/cases-report.sh"; true || exit 1' ;;
    comment) printf '%s\n' '# source "$here/cases-report.sh"' ;;
    colon) printf '%s\n' 'source "${here:-.}/cases-report.sh"' ;;
    *) return 1 ;;
  esac
}

cases_before=$cases_reported
report_placed_script_cases report_tables_fail_when_cases_lib_unreadable sourcing_line "$work/placed" <<'SOURCING_CASES'
ok|B1 共有の lib を読む行が「または exit 1」で終われば ok|a-cases.sh=guarded
NG a-cases.sh:2|B2 共有の lib を読む行が「または exit」で終わらなければ NG|a-cases.sh=bare
NG a-cases.sh:2|B3 . で共有の lib を読む行が「または exit」で終わらなければ NG|a-cases.sh=dot
NG a-cases.sh:2|B4 字下げして共有の lib を読む行が「または exit」で終わらなければ NG|a-cases.sh=indented
NG a-cases.sh:2|B5 共有の lib を読む行が「または exit 0」で終われば NG|a-cases.sh=exit-0
NG a-cases.sh:2|B6 共有の lib を読む行が「または true」で終われば NG|a-cases.sh=true
NG a-cases.sh:2|B7 共有の lib を読む行の「または exit 1」の後ろに行末コメントがあれば NG|a-cases.sh=trailing-comment
NG a-cases.sh:3|B8 共有の lib を読む行が「または exit 99」で終われば報告しない|a-cases.sh=exit-99,bare
NG a-cases.sh:3|B9 cases-*.sh でない lib を読む行は見ない|a-cases.sh=other-lib,bare
NG a-cases.sh:3|B10 コメント行の source は見ない|a-cases.sh=comment,bare
NG|B11 判定表が 1 本も無ければ NG|-
NG lib/b-cases.sh:2|B12 正しい判定表と欠けた判定表が並んでいれば、欠けた判定表だけを報告する|a-cases.sh=guarded lib/b-cases.sh=bare
NG a-cases.sh:2|B13 欠けた判定表が正しい判定表より先に並んでいても、欠けた判定表だけを報告する|a-cases.sh=bare lib/b-cases.sh=guarded
NG a-cases.sh:2|B14 node_modules の下の判定表は見ない|a-cases.sh=bare node_modules/pkg/b-cases.sh=bare
NG a-cases.sh:2|B15 .git の下の判定表は見ない|a-cases.sh=bare .git/hooks/b-cases.sh=bare
NG a-cases.sh:2|B16 名前の cases- の後ろに - を含む共有の lib を読む行が「または exit」で終わらなければ NG|a-cases.sh=hyphenated
NG a-cases.sh:2|B17 共有の lib を読む行が && exit 1 で終われば NG|a-cases.sh=and-exit
NG a-cases.sh:2|B18 1 行に共有の lib を 2 つ読み、最後だけ「または exit 1」で終われば NG|a-cases.sh=two-libs
NG a-cases.sh:2|B19 共有の lib を読む文の後ろに ; で別の文を置き、「または exit 1」で終われば NG|a-cases.sh=semicolon
NG a-cases.sh:2 a-cases.sh:4 lib/b-cases.sh:2|B20 欠けた判定表が 2 本あり、1 本に守られていない行が 2 行あれば、すべての行を報告する|a-cases.sh=bare,guarded,dot lib/b-cases.sh=bare
NG a-cases.sh:2|B21 共有の lib を読む行の行末コメントの中に「または exit 1」があれば NG|a-cases.sh=commented-exit
NG a-cases.sh:2|B22 共有の lib を読む行が「または exit 256」で終われば NG|a-cases.sh=exit-256
NG a-cases.sh:3|B23 共有の lib を読む行が「または exit 255」で終われば報告しない|a-cases.sh=exit-255,bare
NG d#&1/a-cases.sh:2|B24 ディレクトリ名に # と & を含む判定表の守られていない行を、元のパスと行番号で報告する|d#&1/a-cases.sh=bare
表に知らない綴りがある|B25 表に無い行の綴りを置こうとすると、置けなかったことを答えにする|a-cases.sh=unlisted-spelling,guarded b-cases.sh=guarded
NG a-cases.sh:2|B26 target の下の判定表は見ない|a-cases.sh=bare target/cases.x/b-cases.sh=bare
SOURCING_CASES
report_cases_ran SOURCING_CASES "$cases_before"

missing_table_status="0"
unguarded_cases_lib_sourcing_lines_of "$work/missing-cases.sh" >/dev/null 2>&1 || missing_table_status="0 以外"
report "0 以外" "$missing_table_status" "D1 無い判定表を渡すと、守られていない行を探す関数が 0 以外を返す"

tree_count=$((tree_count + 1))
tree="$work/tree-$tree_count"
unwritable_decision="写しを置けなかった"
if place_chained_conditions_past_pipe_capacity "$tree" '偽の出力' 1; then
  unwritable_decision="$(with_unwritable_here_string chained_conditions_cases_outcome_of "$tree")"
fi
report "1:確かめられない" "$unwritable_decision" "R1 chained-conditions-cases.sh の出力を here-string の一時ファイルに書けなければ、ok / NG で始まる行の有無を無しと読まず、確かめられないと読む"

past_root="$work/past-capacity"
past_decision="判定表を置けなかった"
if place_tables_past_pipe_capacity "$past_root"; then
  past_output="$(with_unwritable_here_string reporting_output_of report_tables_fail_when_cases_lib_unreadable "$past_root")"
  past_decision="$(verdict_requiring_line_of "$past_output" 'の下の判定表の一覧を読めない')"
fi
report NG "$past_decision" "R2 判定表の一覧を渡す here-string を読めず、1 本も照らせないと NG にする"

text_root="$work/text"
text_answer="判定表か、落ちる grep を置けなかった"
if mkdir "$work/empty" &&
  place_scripts_from_line_names sourcing_line "a-cases.sh=bare,dot b-cases.sh=bare c-cases.sh=guarded" "$text_root" &&
  grep_prefix="$(failing_program_path_prefix "$work" grep "$text_root/b-cases.sh")"; then
  text_answer="$(PATH="$grep_prefix$PATH" && { report_tables_fail_when_cases_lib_unreadable "$text_root" && report_tables_fail_when_cases_lib_unreadable "$work/empty"; } 2>/dev/null | paste -sd '/' -)"
fi
text_expected="$(printf '%s\n' 'NG   a-cases.sh に、共有の lib を読み込めなくても続ける行がある' \
  "       a-cases.sh:2: $(sourcing_line bare)" "       a-cases.sh:3: $(sourcing_line dot)" \
  'NG   b-cases.sh を読めない' 'ok   c-cases.sh は共有の lib を読み込めなければ 0 以外で終える' \
  "NG   $work/empty の下に判定表が見つからない" | paste -sd '/' -)"
report "$text_expected" "$text_answer" "R3 守られていない行のある・読めない・守られている判定表と、判定表の無い根の報告を、字のまま出す"

failing_sed_root="$work/failing-sed"
failing_sed_answer="判定表か、落ちる sed を置けなかった"
if place_scripts_from_line_names sourcing_line "a-cases.sh=guarded b-cases.sh=bare" "$failing_sed_root" &&
  sed_prefix="$(failing_program_path_prefix "$work" sed)"; then
  failing_sed_answer="$(PATH="$sed_prefix$PATH" && report_tables_fail_when_cases_lib_unreadable "$failing_sed_root" 2>/dev/null | paste -sd '/' -)"
fi
failing_sed_expected="$(printf 'NG   %s を読めない\n' a-cases.sh b-cases.sh | paste -sd '/' -)"
report "$failing_sed_expected" "$failing_sed_answer" "R4 行番号の後ろに空白を足す sed が落ちれば、守られている判定表も守られていない行のある判定表も ok にせず、読めないと報告する"

colon_root="$work/colon"
colon_answer="判定表を置けなかった"
if place_scripts_from_line_names sourcing_line "a-cases.sh=colon" "$colon_root"; then
  colon_answer="$(report_tables_fail_when_cases_lib_unreadable "$colon_root" 2>/dev/null | paste -sd '/' -)"
fi
colon_expected="$(printf '%s\n' 'NG   a-cases.sh に、共有の lib を読み込めなくても続ける行がある' \
  '       a-cases.sh:2: source "${here:-.}/cases-report.sh"' | paste -sd '/' -)"
report "$colon_expected" "$colon_answer" "R5 守られていない行の中に : があっても、元の行の字を変えずに出す"

listed_root="$work/half-listed"
listed_answer="判定表か、一覧を出してから落ちる find を置けなかった"
if place_scripts_from_line_names sourcing_line "a-cases.sh=guarded b-cases.sh=bare" "$listed_root" &&
  find_prefix="$(listed_then_failing_find_path_prefix_of "$work")"; then
  listed_answer="$(PATH="$find_prefix$PATH" && report_tables_fail_when_cases_lib_unreadable "$listed_root" 2>/dev/null | paste -sd '/' -)"
fi
report "NG   $listed_root の下の判定表を一覧にできない" "$listed_answer" "R6 判定表の一覧を出してから find が落ちれば、一覧に出た判定表を ok にも「見つからない」にもせず、根を付けた、一覧にできない行だけを出す"

silent_root="$work/silent-find"
silent_answer="判定表か、何も出さずに落ちる find を置けなかった"
if place_scripts_from_line_names sourcing_line "a-cases.sh=guarded b-cases.sh=bare" "$silent_root" &&
  find_prefix="$(failing_program_path_prefix "$work" find)"; then
  silent_answer="$(PATH="$find_prefix$PATH" && report_tables_fail_when_cases_lib_unreadable "$silent_root" 2>/dev/null | paste -sd '/' -)"
fi
report "NG   $silent_root の下の判定表を一覧にできない" "$silent_answer" "R7 find が何も出さずに落ちれば、判定表が「見つからない」とは言わず、根を付けた、一覧にできない行だけを出す"

failing_exclusion_root="$work/failing-exclusion"
failing_exclusion_answer="判定表か、落ちる grep を置けなかった"
if place_scripts_from_line_names sourcing_line "a-cases.sh=guarded b-cases.sh=bare" "$failing_exclusion_root" &&
  grep_prefix="$(intercepting_program_path_prefix_in "$work/failing-exclusion-grep-bin" grep <<<'[ "${1:-}" != -vE ] || exit 2')"; then
  failing_exclusion_answer="$(PATH="$grep_prefix$PATH" && report_tables_fail_when_cases_lib_unreadable "$failing_exclusion_root" 2>/dev/null | paste -sd '/' -)"
fi
failing_exclusion_expected="$(printf 'NG   %s を読めない\n' a-cases.sh b-cases.sh | paste -sd '/' -)"
report "$failing_exclusion_expected" "$failing_exclusion_answer" "R8 守られている行を除く grep が落ちれば、守られている判定表も守られていない行のある判定表も、読めない行だけを出す"

report_tables_fail_when_cases_lib_unreadable "$repo_root"

farthest_table=".github/scripts/check-pr-closing-issue-cases.sh"
farthest_decision="範囲に無い"
# 一覧を grep へ here-string で渡す理由と、一時ファイルに書けないときの読み方は `cases-report.sh` の冒頭が持つ。
if ! real_root_tables="$(tables_of "$repo_root")"; then
  farthest_decision="一覧を出せなかった"
elif grep -qxF -- "$repo_root/$farthest_table" <<<"$real_root_tables"; then
  farthest_decision="範囲にある"
fi
report "範囲にある" "$farthest_decision" "C2 本物のルートで集めた判定表に $farthest_table が入っている"

exit "$cases_failed"
