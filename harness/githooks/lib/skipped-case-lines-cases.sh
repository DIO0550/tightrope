#!/usr/bin/env bash
#
# 判定表がケースを飛ばしたことを出す行の綴りの判定表(綴りの約束は `.claude/hooks/lib/cases-fixtures.sh` の
# `report_skipped_cases` の doc)。根の下の `*.sh`(`cases-fixtures.sh` の `shell_scripts_of`。`.git`・`target`・
# `node_modules` の下は見ない)から、出力の行頭にあたる位置に skip 系の語を書いた行(`skip_like_line_pattern`)を照らし、
# コメント行(字下げしたものも)と、許す範囲の行を除いて残ったものを報告する。
#
# 行頭にあたる位置は、`'`・`"` の直後、`\n` の直後、引用符の無い `echo`・`printf` の引数(前に `-e` などの短いオプションと
# `--` があってもよい)。そこから空白・`${…}`・`$(…)`・書式の指定(`%s`・`%b` など `%` と英字 1 字)・`\t`・`\r`・
# 色のエスケープ(`\e`・`\E`・`\033`・`\x1b`・`\u001b` と、その後ろに続いてもよい `[…m`)・`$名前`(後ろに今挙げたどれかが
# 続くもの。名前の字が続けば bash はそこまでを名前と読むので、`"$should_skip"` は拾わない)を挟んで `skip` が続き、その後ろが
# `_` 以外か行の終わりなら拾う。大文字小文字は問わない(`SKIP`・`Skip:` も拾う)。
#
# 許す範囲は 1 か所だけで、根の `.claude/hooks/lib/cases-fixtures.sh` の最初の `report_skipped_cases() {` だけの行と、その後ろで
# 最初に来る `}` だけの行に挟まれた行(関数の本体)。
#
# 照らすのは字句なので、次は見逃す: ヒアドキュメントの本文の行、複数行にわたる文字列の 2 行目以降、`[skip]` のように記号を
# 前に置いた綴り、`skip_` で始まる綴り、変数をつないで作る綴り(`"s${x}kip"`)、`${x:-skip}` のように `${…}` の中に置いた綴り、
# `m` で終わらない制御シーケンス(`\e[?25l`・`\033(B`)の後ろの綴り、`.sh` 以外のファイル。逆に、出力にしない値も拾う
# (`x='skip'`・`case` の `'skip')`・`gh label create "skip"`、bash の `echo` が `--` をそのまま出す `echo -- skip`)。そうした
# 値を書くときは `@skip@` と書き、`cases-fixtures.sh` の `spelled_out` で戻す。
#
# 漏れの倒れる向き
# - 拾う形(行頭にあたる位置と、挟んでよいもの)は拒否リストで、一覧に無い形は見逃しへ倒れる(一覧を空にすると何も拾わない)。
#   飛ばしの行を作る正しい綴りは共有の関数が持ち、CI の集計(`check-tally.sh` の `relay_rejecting_skipped_cases`)が最後に
#   数えるので、ここは綴りを外した書き方を広めに拾う側に置く
# - 許す範囲は許可リストで、範囲に無い行は落とす側へ倒れる(範囲を空にすると共有の関数の本体の行が落ちる)
#
# 使い方: bash harness/githooks/lib/skipped-case-lines-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# このファイルで行頭にあたる位置に skip 系の語を書くとき(フィクスチャ・ケース名)は `@skip@` / `@SKIP@` と書き、置くときと
# 出すときに戻す(`cases-fixtures.sh` の `spelled_out`)。
#
# ケース
# - R1: 本物の根で `report_stray_skip_lines` を呼ぶ
# - 照合の表(`期待|ケース名|置くもの`): 一時ディレクトリにファイルを置いて `report_stray_skip_lines` を呼ぶ。置くものは
#   `パス=行,行,…` の空白区切り(`-` なら何も置かない。行の綴りは `fixture_line_of` の表)で、ファイルの 1 行目は
#   `#!/usr/bin/env bash`、2 行目から書いた順に並ぶ。期待は `ok` か、`NG` に続けて報告してほしい行(`<根からのパス>:<行番号>`)を
#   空白区切りで並べたもの。
#   置くものに表に無い行の綴りがあるケース(N4)の期待は `表に知らない綴りがある`
#   - S1〜S18: 拾う形ごとに 1 行置き、その行を報告する(S4a〜S4f は色のエスケープの綴りごとで、S4f は `[…m` を続けない)。
#     S11 は許す範囲の外で、範囲の境界(最初の `report_skipped_cases() {` だけの行・その後ろで最初の `}` だけの行・開きより
#     前の行)ごとに 1 行ずつ置く。
#     S18 は 1 つのファイルの 9 行目と 10 行目に置き、行番号の数の順に報告する
#   - C1〜C7・C9・C10: 拾わない形を置いた木に、別のファイルに S1 の行を 1 件置き、その 1 件だけを報告する
#   - N1・N2: skip 系の行が無い木は ok、`.sh` が 1 本も無い木は NG
# - N3: 無い根を渡すと NG
# - E1〜E5: 照合の grep・一覧の find・許す範囲を取る awk・行を選ぶ awk・並べる sort を落とすと NG
# - E6: 一覧の find が一覧を出してから落ちると、skip 系の行が無い木でも NG
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 行頭にあたる位置(引用符の直後・`\n` の直後・引用符の無い echo / printf の引数)。
skip_like_line_start='['"'"'"]|\\n|(^|[^A-Za-z0-9_])(echo|printf)[[:space:]]+(-[A-Za-z]+[[:space:]]+|--[[:space:]]+)*'

# 行頭にあたる位置と skip 系の語の間に挟んでよいもののうち、`$名前` の後ろに置けるもの(空白・`${…}`・`$(…)`・書式の指定・
# `\t`・`\r`・色のエスケープ)。
skip_like_line_spacer='[[:space:]]|\$\{[^}]*\}|\$\([^)]*\)|%[A-Za-z]|\\[tr]|\\(e|033|x1b|u001b)(\[[0-9;]*m)?'

# 出力の行頭が skip 系の語になる行(ERE。大文字小文字を問わずに当てる)。
skip_like_line_pattern="(${skip_like_line_start})(${skip_like_line_spacer}|(\\\$[A-Za-z_][A-Za-z0-9_]*)+(${skip_like_line_spacer}))*@skip@([^_]|\$)"
skip_like_line_pattern="$(spelled_out "$skip_like_line_pattern")"

# 飛ばしの行を書いてよい関数を持つファイルの、根からのパス。
allowed_skip_lines_file=.claude/hooks/lib/cases-fixtures.sh

# ファイルの最初の `report_skipped_cases() {` だけの行と、その後ろで最初に来る `}` だけの行に挟まれた行の範囲を
# `<最初の行> <最後の行>` で出す。関数が無い・本体が空なら何も出さない。
#
# $1 ファイルのパス
#
# ファイルを読めなければ 0 以外を返す。
allowed_skip_line_range_of() {
  awk '
    !first {
      if ($0 == "report_skipped_cases() {") first = NR + 1
      next
    }
    !last {
      if ($0 == "}") last = NR - 1
    }
    END {
      body_found = first && last >= first
      if (body_found) print first, last
    }
  ' "$1"
}

# 根の下の `*.sh` のうち、出力の行頭にあたる位置に skip 系の語を書いた行(ファイルの冒頭を参照)を、コメント行と許す範囲の行を
# 除いて `<根からのパス>:<行番号>: <行>` で並べて出す。
#
# $1 探す根
#
# `*.sh` を一覧にできない・1 本も無い・照合の grep が 2 以上で終わる・許す範囲を取れない・行を選べない・並べられないときは、
# 2 を返す。それ以外は 0 を返す。
stray_skip_lines_of() {
  local root="$1" scripts script files=() allowed_range="" matches status stray
  scripts="$(shell_scripts_of "$root")" || return 2
  while IFS= read -r script; do
    [ -n "$script" ] && files+=("$script")
  done <<<"$scripts"
  [ "${#files[@]}" -gt 0 ] || return 2
  if [ -f "$root/$allowed_skip_lines_file" ]; then
    allowed_range="$(allowed_skip_line_range_of "$root/$allowed_skip_lines_file")" || return 2
  fi
  matches="$(LC_ALL=C grep -nHiE -- "$skip_like_line_pattern" "${files[@]}")"
  status=$?
  [ "$status" -ge 2 ] && return 2
  [ -n "$matches" ] || return 0
  stray="$(LC_ALL=C awk -v root="$root" -v allowed_file="$allowed_skip_lines_file" -v allowed_range="$allowed_range" '
    BEGIN {
      first = 1
      last = 0
      if (split(allowed_range, bounds, " ") == 2) {
        first = bounds[1] + 0
        last = bounds[2] + 0
      }
    }
    {
      rest = substr($0, length(root) + 2)
      if (!match(rest, /:[0-9]+:/)) {
        print rest
        next
      }
      path = substr(rest, 1, RSTART - 1)
      number = substr(rest, RSTART + 1, RLENGTH - 2) + 0
      text = substr(rest, RSTART + RLENGTH)
      if (text ~ /^[[:space:]]*#/) next
      in_allowed_range = path == allowed_file && number >= first && number <= last
      if (in_allowed_range) next
      print path ":" number ": " text
    }
  ' <<<"$matches")" || return 2
  [ -n "$stray" ] || return 0
  LC_ALL=C sort -t : -k1,1 -k2,2n <<<"$stray" || return 2
}

# `<root>` の下の `*.sh` に、出力の行頭にあたる位置に skip 系の語を書いた行(許す範囲を除く)が無ければ `ok   <ケース名>` を
# 1 行出す。あれば NG の行に続けて `<根からのパス>:<行番号>: <行>` を字下げして並べ、`cases_failed` を立てる。照らせない
# (`stray_skip_lines_of` が 2 を返す)ときも NG の行を出して `cases_failed` を立てる。
#
# $1 探す根
# $2 報告に出すケース名
report_stray_skip_lines() {
  local root="$1" label="$2" lines line
  if ! lines="$(stray_skip_lines_of "$root")"; then
    printf 'NG   %s(%s の下の .sh を照らせない)\n' "$label" "$root"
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

report_stray_skip_lines "$repo_root" "R1 本物の根の .sh に、report_skipped_cases の本体の外で、出力の行頭が skip 系の語になる行が無い"

# 照合の表に書いた行の綴りを、置くファイルの 1 行にする。表に知らない綴りなら 1 を返す。
#
# $1 行の綴り
fixture_line_of() {
  local wanted="$1" name line
  while IFS='|' read -r name line; do
    [ "$name" = "$wanted" ] || continue
    spelled_out "$line"
    return 0
  done <<'FIXTURE_LINES'
basic|printf '@skip@ %s(前提が成り立たないので飛ばした)\n' "$label"
upper|echo "@SKIP@: T1"
after-newline|printf 'ok   T1\n@skip@ T2\n'
escape-e|printf '\e[33m@skip@ T1\e[0m\n'
escape-upper-e|printf '\E[33m@skip@ T1\E[0m\n'
escape-octal|printf '\033[33m@skip@ T1\033[0m\n'
escape-hex|printf '\x1b[33m@skip@ T1\x1b[0m\n'
escape-unicode|printf '\u001b[33m@skip@ T1\u001b[0m\n'
escape-e-bare|printf '\e@skip@ T1\n'
format-s|printf '%s@skip@ %s\n' "$c"
format-b|printf '%b@skip@ T1\n' "$c"
tab|printf '\t@skip@ T1\n'
carriage-return|printf '\r@skip@ T1\n'
printf-end-of-options|printf -- @skip@
mid-line-echo|[ x ] || echo @SKIP@ T1
indented|printf '  @skip@ T1\n'
braced|printf "${yellow}@skip@ T1\n"
named|echo "$prefix @skip@ T1"
substituted|printf "$(tput setaf 3)@skip@ T1\n"
bare-echo|echo -e @skip@ T1
bare-printf|printf @skip@
comment|# printf '@skip@ T1\n'
indented-comment|  # echo "@skip@ T1"
underscore|printf '@skip@_following_checks\n'
mid-line|printf 'ok   allow T1 --@skip@=x @skip@ T2\n'
name-ending|printf '%s\n' "$should_@skip@"
prefixed-echo|myecho @skip@ T1
plain|printf 'ok   T1\n'
allowed-open|report_skipped_cases() {
close|}
FIXTURE_LINES
  return 1
}

# 表に書いた置くもの(`パス=行,行,…` の空白区切り。`-` なら何も置かない)を `<root>` の下へ置く。行に表の知らない綴りが
# あれば 1 を返す。
#
# $1 表に書いた置くもの
# $2 置くルート
place_skip_line_scripts() {
  local placements="$1" root="$2" placement lines line
  mkdir -p "$root" || return 1
  [ "$placements" = "-" ] && return 0
  for placement in $placements; do
    lines="${placement#*=}"
    {
      for line in ${lines//,/ }; do
        fixture_line_of "$line" || return 1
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
  if place_skip_line_scripts "$placements" "$root"; then
    decision="$(reporting_verdict_of report_stray_skip_lines "$root" "$label")"
  fi
  report "$expected" "$decision" "$(spelled_out "$label")"
done <<'STRAY_LINE_CASES'
NG a.sh:2|S1 引用符の直後に @skip@ と空白が続く行を拾う|a.sh=basic
NG a.sh:2|S2 大文字の @SKIP@ と、後ろが : の行を拾う|a.sh=upper
NG a.sh:2|S3 \n の直後の @skip@ を拾う|a.sh=after-newline
NG a.sh:2|S4a 色のエスケープ \e の後ろの @skip@ を拾う|a.sh=escape-e
NG a.sh:2|S4b 色のエスケープ \E の後ろの @skip@ を拾う|a.sh=escape-upper-e
NG a.sh:2|S4c 色のエスケープ \033 の後ろの @skip@ を拾う|a.sh=escape-octal
NG a.sh:2|S4d 色のエスケープ \x1b の後ろの @skip@ を拾う|a.sh=escape-hex
NG a.sh:2|S4e 色のエスケープ \u001b の後ろの @skip@ を拾う|a.sh=escape-unicode
NG a.sh:2|S4f 色のエスケープ \e の直後の @skip@ を拾う|a.sh=escape-e-bare
NG a.sh:2|S5 引用符の直後に空白を挟んだ @skip@ を拾う|a.sh=indented
NG a.sh:2|S6 ${…} を挟んだ @skip@ を拾う|a.sh=braced
NG a.sh:2|S7 $名前 と空白を挟んだ @skip@ を拾う|a.sh=named
NG a.sh:2|S8 $(…) を挟んだ @skip@ を拾う|a.sh=substituted
NG a.sh:2|S9 引用符の無い echo の、オプションの後ろの引数の @skip@ を拾う|a.sh=bare-echo
NG a.sh:2|S10 引用符の無い printf の引数で、行の終わりで終わる @skip@ を拾う|a.sh=bare-printf
NG .claude/hooks/lib/cases-fixtures.sh:2 .claude/hooks/lib/cases-fixtures.sh:6 .claude/hooks/lib/cases-fixtures.sh:9 lib/cases-fixtures.sh:3|S11 cases-fixtures.sh の最初の report_skipped_cases の本体の外(開きより前・最初の } より後・2 つめの同じ名前の関数の本体)の行と、別のパスの同じ名前の関数の本体の行を拾う|.claude/hooks/lib/cases-fixtures.sh=basic,allowed-open,basic,close,basic,close,allowed-open,basic,close lib/cases-fixtures.sh=allowed-open,basic,close
NG a.sh:2|S12 引用符の直後に書式の指定 %s を挟んだ @skip@ を拾う|a.sh=format-s
NG a.sh:2|S13 引用符の直後に書式の指定 %b を挟んだ @skip@ を拾う|a.sh=format-b
NG a.sh:2|S14 引用符の直後に \t を挟んだ @skip@ を拾う|a.sh=tab
NG a.sh:2|S15 引用符の直後に \r を挟んだ @skip@ を拾う|a.sh=carriage-return
NG a.sh:2|S16 引用符の無い printf の、-- の後ろの引数の @skip@ を拾う|a.sh=printf-end-of-options
NG a.sh:2|S17 行の途中の引用符の無い echo の引数の @SKIP@ を拾う|a.sh=mid-line-echo
NG a.sh:9 a.sh:10|S18 1 つのファイルの 9 行目と 10 行目の行を、行番号の数の順に拾う|a.sh=plain,plain,plain,plain,plain,plain,plain,basic,basic
NG control.sh:2|C1 コメント行は拾わない|a.sh=comment control.sh=basic
NG control.sh:2|C2 字下げしたコメント行は拾わない|a.sh=indented-comment control.sh=basic
NG control.sh:2|C3 @skip@ の後ろが _ の綴りは拾わない|a.sh=underscore control.sh=basic
NG control.sh:2|C4 行頭にあたらない位置の @skip@ は拾わない|a.sh=mid-line control.sh=basic
NG control.sh:2|C5 cases-fixtures.sh の report_skipped_cases の本体の行は拾わない|.claude/hooks/lib/cases-fixtures.sh=allowed-open,basic,close control.sh=basic
NG control.sh:2|C6 .git・target・node_modules の下の .sh は見ない|.git/hooks/a.sh=basic target/debug/a.sh=basic node_modules/pkg/a.sh=basic control.sh=basic
NG control.sh:2|C7 .sh 以外のファイルは見ない|a.bash=basic a.txt=basic control.sh=basic
NG control.sh:2|C9 名前の字が続いて変数の名前になる $名前@skip@ は拾わない|a.sh=name-ending control.sh=basic
NG control.sh:2|C10 名前の字が前に続く myecho の引数の @skip@ は拾わない|a.sh=prefixed-echo control.sh=basic
ok|N1 skip 系の行が無い木は ok|a.sh=plain
NG|N2 .sh が 1 本も無い木は NG|a.txt=basic
表に知らない綴りがある|N4 表に無い行の綴りを置こうとすると、置けなかったことを答えにする|a.sh=unlisted-spelling,plain b.sh=plain
STRAY_LINE_CASES
report_cases_ran STRAY_LINE_CASES "$cases_before"

report NG "$(reporting_verdict_of report_stray_skip_lines "$work/missing" "N3 無い根" 2>/dev/null)" "N3 無い根を渡すと NG にする"

# 置くものを置いた根で、渡したプログラムを落ちる偽物に差し替えて `report_stray_skip_lines` を呼び、判定を出す。置けなければ
# `表に知らない綴りがある`、偽物を置けなければ `偽の <プログラム> を置けなかった` を出す。
#
# $1 置くもの(照合の表と同じ綴り)
# $2 置くルート
# $3 報告に出すケース名
# $4 落とすプログラムの名前
# $5 落ちる引数の綴り(省くと、どの引数でも落ちる)
failing_program_verdict_of() {
  local placements="$1" root="$2" label="$3" prefix
  shift 3
  place_skip_line_scripts "$placements" "$root" || {
    echo "表に知らない綴りがある"
    return 0
  }
  prefix="$(failing_program_path_prefix "$root.bin" "$@")" || {
    echo "偽の $1 を置けなかった"
    return 0
  }
  PATH="$prefix$PATH" reporting_verdict_of report_stray_skip_lines "$root" "$label" 2>/dev/null
}

report NG "$(failing_program_verdict_of "a.sh=basic" "$work/e1" "E1 grep" grep "$work/e1/a.sh")" \
  "E1 照合の grep が 2 で終わると NG にする"
report NG "$(failing_program_verdict_of "a.sh=basic" "$work/e2" "E2 find" find)" \
  "E2 .sh を一覧にする find が落ちると NG にする"
report NG "$(failing_program_verdict_of ".claude/hooks/lib/cases-fixtures.sh=allowed-open,plain,close a.sh=basic" "$work/e3" "E3 範囲の awk" \
  awk "$work/e3/.claude/hooks/lib/cases-fixtures.sh")" \
  "E3 許す範囲を取る awk が落ちると NG にする"
report NG "$(failing_program_verdict_of "a.sh=basic" "$work/e4" "E4 行を選ぶ awk" awk "root=$work/e4")" \
  "E4 拾った行を選ぶ awk が落ちると NG にする"
report NG "$(failing_program_verdict_of "a.sh=basic" "$work/e5" "E5 sort" sort -k2,2n)" \
  "E5 選んだ行を並べる sort が落ちると NG にする"

listed_root="$work/e6"
listed_decision="表に知らない綴りがある"
if place_skip_line_scripts "a.sh=plain" "$listed_root"; then
  listed_decision="偽の find を置けなかった"
  if listed_prefix="$(listed_then_failing_find_path_prefix_of "$listed_root.bin")"; then
    listed_decision="$(PATH="$listed_prefix$PATH" reporting_verdict_of report_stray_skip_lines "$listed_root" \
      "E6 一覧を出してから落ちる find" 2>/dev/null)"
  fi
fi
report NG "$listed_decision" "E6 .sh を一覧にする find が一覧を出してから落ちると、skip 系の行が無い木でも NG にする"

exit "$cases_failed"
