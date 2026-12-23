#!/usr/bin/env bash
#
# テストのスクリプト(`*-test.sh`)が、食い違ったケースの行(行頭が `FAIL`)を直に書かず、`.claude/hooks/lib/cases-fixtures.sh` の
# `failed_test_line_of` で出すかの判定表(綴りの約束はその関数の doc)。根の下の `*-test.sh`(`cases-fixtures.sh` の
# `shell_scripts_of` が並べるもののうち、名前が合うもの。`.git`・`target`・`node_modules` の下は見ない)を、次の 2 つの規則で
# 字句で照らす。
#
# 1. コメント行(字下げしたものも)でない行に `FAIL` があれば、行の中の位置を問わず、その行を報告する
# 2. 行頭(字下げしてよい)で `failed_test_line_of` を引数を付けて呼ぶ行が 1 つも無ければ、最後の行の番号で報告する。引数を付けて
#    呼ぶ行と数えるのは、関数名の後ろに空白類が 1 つ以上続き、その次の字が、コメント・制御演算子・リダイレクトの始まり
#    (`#` `;` `&` `|` `<` `>` `(` `)`)でないもの
#
# 規則 1 は、出力の行にならない `FAIL` も拾う(コードの行の末尾のコメント、`FAILED=1` のように `FAIL` を含む変数の名前や印)。
#
# 見逃す形
# - 規則 1 は、`FAIL` と続けて書いた字句だけを見る。つないで `FAIL` になる綴り(`F"AIL"` など)は見逃す
# - 規則 2 は、呼ぶ行があることだけを字句で見る。その行が走るか・出力が標準出力へ届くか・呼んだものが本物の関数かは見ない。
#   番号を付けたリダイレクトだけの呼び出し(`failed_test_line_of 2>/dev/null`)も、番号を引数と数えて見逃す
#
# 漏れの倒れる向き
# - 規則 1 は `FAIL` を含む行をすべて拾い、除くのはコメント行だけなので、知らない書き方は落とす側へ倒れる
# - 規則 2 は呼ぶ行と数える形が許可リストで、知らない呼び方(`report() { … || failed_test_line_of "$3"; }` の 1 行の形や、
#   リダイレクトを引数より先に書く `failed_test_line_of >&2 "$1"` など)は落とす側へ倒れる。その中で、引数の始まりと数えない字だけは
#   拒否リストで、並べていない字で始まるものは、引数でなくても見逃す側へ倒れる
#
# 使い方: bash harness/githooks/lib/failed-test-lines-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# ケース
# - R1: 本物の根で `report_lines_bypassing_failed_test_line` を呼ぶ
# - 照合の表(`期待|ケース名|置くもの`): 一時ディレクトリにファイルを置いて `report_lines_bypassing_failed_test_line` を呼ぶ。
#   置くものは `パス=行,行,…` の空白区切り(行の綴りは `failed_test_fixture_line_of` の表)で、ファイルの 1 行目は
#   `#!/usr/bin/env bash`、2 行目から書いた順に並ぶ。期待は `ok` か、`NG` に続けて報告してほしい行(`<根からのパス>:<行番号>`)を
#   空白区切りで並べたもの。
#   置くものに表に無い行の綴りがあるケース(N4)の期待は `表に知らない綴りがある`
#   - F1〜F5: 呼ぶ行を持つファイルに直に書いた `FAIL` を、書き方ごとに拾う
#   - F6〜F8・F10・F11・F14: 呼ぶ行と数えない形だけを持つファイルを、最後の行で報告する
#   - F9: 2 つの規則に外れるファイルと、規則 1 に外れる別のファイルの行を、すべて並べて報告する
#   - F12: `.claude/skills` の下の `send-test.sh` に直に書いた `FAIL` も拾う
#   - F13: `FAIL` で始まる長い語も拾い、1 つのファイルの中で規則 1 に外れる行をすべて並べて報告する
#   - C1〜C3: 拾わない形を置いた木に、規則 1 に外れるファイルを 1 件置き、その 1 件だけを報告する
#   - N1〜N3: すべて関数で出す木は、関数名と引数の区切りが空白 2 つやタブでも ok(N1・N3)、`*-test.sh` が 1 本も無い木は NG(N2)
# - E1・E2: 照らす awk を落とす・一覧の find が一覧を出してから落ちると、外れる行の無い木でも NG
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 根の下の `*-test.sh` のうち、ファイルの冒頭の 2 つの規則に外れた行を `<根からのパス>:<行番号>: <行か理由>` で並べて出す。
#
# $1 探す根
#
# `*.sh` を一覧にできない・`*-test.sh` が 1 本も無い・読めないファイルがある・外れた行を並べられないときは、2 を返す。それ以外は
# 0 を返す。
lines_bypassing_failed_test_line_of() {
  local root="$1" scripts script lines line test_found=no
  scripts="$(shell_scripts_of "$root")" || return 2
  while IFS= read -r script; do
    [[ "$script" == *-test.sh ]] || continue
    test_found=yes
    lines="$(LC_ALL=C awk '
      /^[[:space:]]*#/ { next }
      /FAIL/ { print FNR ": " $0 }
      /^[[:space:]]*failed_test_line_of[[:space:]]+[^[:space:]#;&|<>()]/ { called = 1 }
      END { if (!called) print NR ": 最後の行までに failed_test_line_of を呼ぶ行が無い" }
    ' "$script")" || return 2
    [ -n "$lines" ] || continue
    while IFS= read -r line; do
      printf '%s:%s\n' "${script#"$root"/}" "$line"
    done <<<"$lines" || return 2
  done <<<"$scripts"
  [ "$test_found" = yes ] || return 2
}

# `<root>` の下の `*-test.sh` に、ファイルの冒頭の 2 つの規則に外れた行が無ければ `ok   <ケース名>` を 1 行出す。あれば NG の行に
# 続けて `<根からのパス>:<行番号>: <行か理由>` を字下げして並べ、`cases_failed` を立てる。照らせない
# (`lines_bypassing_failed_test_line_of` が 2 を返す)ときも NG の行を出して `cases_failed` を立てる。
#
# $1 探す根
# $2 報告に出すケース名
report_lines_bypassing_failed_test_line() {
  local root="$1" label="$2" lines line
  if ! lines="$(lines_bypassing_failed_test_line_of "$root")"; then
    printf 'NG   %s(%s の下の *-test.sh を照らせない)\n' "$label" "$root"
    cases_failed=1
    return 0
  fi
  if [ -z "$lines" ]; then
    printf 'ok   %s\n' "$label"
    return 0
  fi
  printf 'NG   %s\n' "$label"
  while IFS= read -r line; do
    printf '       %s\n' "$line"
  done <<<"$lines"
  cases_failed=1
}

report_lines_bypassing_failed_test_line "$repo_root" "R1 本物の根の *-test.sh は、食い違ったケースの行を直に書かず failed_test_line_of で出す"

# 照合の表に書いた行の綴りを、置くファイルの 1 行にする。表に知らない綴りなら 1 を返す。
#
# $1 行の綴り
failed_test_fixture_line_of() {
  local wanted="$1" name line
  while IFS='|' read -r name line; do
    [ "$name" = "$wanted" ] || continue
    printf '%s\n' "$line"
    return 0
  done <<'FIXTURE_LINES'
called|  failed_test_line_of "$name" "$reason"
called-comment|  # failed_test_line_of "$name" "$reason"
called-prefixed|  my_failed_test_line_of "$name" "$reason"
called-bare|  failed_test_line_of
called-then-comment|  failed_test_line_of # 食い違ったケースの行を出す
called-then-or|  failed_test_line_of || true
called-two-spaces|  failed_test_line_of  "$name" "$reason"
called-tab|  failed_test_line_of	"$name" "$reason"
called-one-line|report() { [ "$1" = "$2" ] && echo "ok   $3" || failed_test_line_of "$3"; }
echo|  echo "FAIL: $1"
failed|  echo "FAILED $1"
printf|  printf 'FAIL %s\n' "$1"
mid-line|if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; fi
colored|  printf '\033[31mFAIL %s\033[0m\n' "$1"
heredoc-open|cat <<LINES
heredoc-body|FAIL $1
heredoc-close|LINES
lowercase-ng|  echo "ng $1"
comment|# 1 行で ok / FAIL を出す。
indented-comment|  # FAIL なら続けて理由を出す。
lowercase-fail|  fail=1
failures|  failures=$((failures + 1))
passed|  echo "ok   $1"
FIXTURE_LINES
  return 1
}

# 表に書いた置くもの(`パス=行,行,…` の空白区切り)を `<root>` の下へ置く。行に表の知らない綴りがあれば 1 を返す。
#
# $1 表に書いた置くもの
# $2 置くルート
place_failed_test_line_scripts() {
  local placements="$1" root="$2" placement lines line
  for placement in $placements; do
    lines="${placement#*=}"
    {
      for line in ${lines//,/ }; do
        failed_test_fixture_line_of "$line" || return 1
      done
    } | place_program "$root/${placement%%=*}" || return 1
  done
}

tree_count=0
cases_before=$cases_reported
while IFS='|' read -r expected label placements; do
  [ -n "$label" ] || continue
  tree_count=$((tree_count + 1))
  root="$work/tree-$tree_count"
  decision="表に知らない綴りがある"
  if place_failed_test_line_scripts "$placements" "$root"; then
    decision="$(reporting_verdict_of report_lines_bypassing_failed_test_line "$root" "$label")"
  fi
  report "$expected" "$decision" "$label"
done <<'BYPASSING_LINE_CASES'
NG a-test.sh:3|F1 echo で直に書いた FAIL を拾う|a-test.sh=called,echo
NG a-test.sh:3|F2 printf で直に書いた FAIL を拾う|a-test.sh=called,printf
NG a-test.sh:3|F3 行の途中で直に書いた FAIL を拾う|a-test.sh=called,mid-line
NG a-test.sh:3|F4 色のエスケープの後ろに直に書いた FAIL を拾う|a-test.sh=called,colored
NG a-test.sh:4|F5 ヒアドキュメントの中身に直に書いた FAIL を拾う|a-test.sh=called,heredoc-open,heredoc-body,heredoc-close
NG a-test.sh:3|F6 failed_test_line_of を呼ばずに小文字の ng で書けば、最後の行で NG|a-test.sh=lowercase-ng,passed
NG a-test.sh:3|F7 failed_test_line_of を呼ぶ行がコメントだけなら、最後の行で NG|a-test.sh=called-comment,passed
NG a-test.sh:3|F8 名前の後ろが failed_test_line_of と同じ別の関数を呼ぶだけなら、最後の行で NG|a-test.sh=called-prefixed,passed
NG a-test.sh:2 a-test.sh:3 lib/b-test.sh:3|F9 直に書いた FAIL と呼ぶ行が無いことが重なり、別のファイルにも直に書いた FAIL があれば、すべて並べる|a-test.sh=echo,passed lib/b-test.sh=called,printf
NG a-test.sh:3|F10 引数の無い failed_test_line_of だけなら、最後の行で NG|a-test.sh=called-bare,passed
NG a-test.sh:3|F11 failed_test_line_of を、1 行に書いた関数の本体の途中で呼ぶだけなら、最後の行で NG|a-test.sh=called-one-line,passed
NG .claude/skills/discord-notify/send-test.sh:3|F12 .claude/skills の下の send-test.sh も照らす|a-test.sh=called .claude/skills/discord-notify/send-test.sh=called,echo
NG a-test.sh:3 a-test.sh:4|F13 直に書いた FAILED も拾い、1 つのファイルに外れる行が 2 行あれば両方並べる|a-test.sh=called,failed,echo
NG a-test.sh:3 lib/b-test.sh:3|F14 引数の無い failed_test_line_of の後ろにコメントや制御演算子が続くだけなら、どちらも最後の行で NG|a-test.sh=called-then-comment,passed lib/b-test.sh=called-then-or,passed
NG control-test.sh:3|C1 コメント行の FAIL は、字下げしてあっても拾わない|a-test.sh=comment,indented-comment,called control-test.sh=called,echo
NG control-test.sh:3|C2 小文字の fail・failures は拾わない|a-test.sh=lowercase-fail,failures,called control-test.sh=called,echo
NG control-test.sh:3|C3 *-cases.sh・ほかの .sh・.sh 以外のファイルは見ない|a-cases.sh=echo lib/detector.sh=echo a-test.bash=echo control-test.sh=called,echo
ok|N1 食い違ったケースの行をすべて failed_test_line_of で出す木は ok|a-test.sh=called,passed lib/b-test.sh=passed,called
NG|N2 *-test.sh が 1 本も無い木は NG|a-cases.sh=called
ok|N3 failed_test_line_of と引数の区切りが空白 2 つでもタブでも ok|a-test.sh=called-two-spaces,passed lib/b-test.sh=called-tab,passed
表に知らない綴りがある|N4 表に無い行の綴りを置こうとすると、置けなかったことを答えにする|a-test.sh=unlisted-spelling,called b-test.sh=called
BYPASSING_LINE_CASES
report_cases_ran BYPASSING_LINE_CASES "$cases_before"

decision="スクリプトか、落ちる awk を置けなかった"
if place_failed_test_line_scripts a-test.sh=called "$work/unreadable" &&
  awk_prefix="$(failing_program_path_prefix "$work" awk "$work/unreadable/a-test.sh")"; then
  decision="$(PATH="$awk_prefix$PATH" reporting_verdict_of report_lines_bypassing_failed_test_line "$work/unreadable" E1 2>/dev/null)"
fi
report NG "$decision" "E1 照らす awk がファイルを読めなければ、外れる行の無い木でも NG にする"

decision="スクリプトか、一覧を出してから落ちる find を置けなかった"
if place_failed_test_line_scripts a-test.sh=called "$work/half-listed" &&
  find_prefix="$(listed_then_failing_find_path_prefix_of "$work")"; then
  decision="$(PATH="$find_prefix$PATH" reporting_verdict_of report_lines_bypassing_failed_test_line "$work/half-listed" E2 2>/dev/null)"
fi
report NG "$decision" "E2 *.sh を一覧にする find が一覧を出してから落ちれば、外れる行の無い木でも NG にする"

exit "$cases_failed"
