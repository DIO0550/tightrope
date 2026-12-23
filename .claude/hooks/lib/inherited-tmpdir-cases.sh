#!/usr/bin/env bash
#
# 判定表・テストのスクリプト(`*-cases.sh` / `*-test.sh`)が受け継いだ `TMPDIR` の判定表。`cases-fixtures.sh` は、読まれた時点で
# 使えない `TMPDIR` を理由の行を出して止め、使える `TMPDIR` を書き換えずに通す(使えない値は `require_usable_tmpdir` の doc)。
# 根の下の判定表・テストのスクリプトに、`mktemp` に失敗しても止まらない行が無いかも字句で照らす。
#
# 使い方: bash .claude/hooks/lib/inherited-tmpdir-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# T・C のケースは、`cases-fixtures.sh` を写してコミットした使い捨てのリポジトリ(`repo`)と、その linked worktree(`linked`)と、
# リポジトリでない写し(`copy`)を置いて走らせる。T9 のほかは、渡した根の写しを読んでから受け継いだ `TMPDIR` を出すスクリプト
# (`probe.sh`)を、`TMPDIR` をケースの値にした(C5 は `TMPDIR` を未設定にして)環境で走らせる。渡す根は、T7 が `linked`、
# C6 が `copy`、残りが `repo`。T9 は、`probe.sh` の代わりに、`.claude/hooks` の直下の本物の `*-test.sh` を 1 本ずつ走らせる
# (1 本も無ければ NG)。カレントディレクトリは、どれもリポジトリの外の `cwd`。答えは
# `終了コード=<n> 標準出力=<無し / 受け継いだまま / ほか> 標準エラー=<無し / TMPDIR の理由だけ(<理由>) / ほか>`(`tmpdir_answer_of`)で、
# C7 は後ろに ` 残ったもの=<TMPDIR の直下の名前。読めなければ 読めなかった>` を付ける。
#
# T11 は、リポジトリの所有者が実行者と違うと git にみなさせる環境変数 `GIT_TEST_ASSUME_DIFFERENT_OWNER` を付けて走らせる。
# その変数を付けた git がリポジトリを断り、`-c 'safe.directory=*'` を足すと答える、が成り立たなければ T11 を飛ばす。
# T12 の `/proc` は、Linux では root でも直下に何も作れないディレクトリで、無い環境では T12 を飛ばす。直下に作れない
# `TMPDIR` を渡すのは、何も書かない `probe.sh` だけにする(R1 が見ない形で `mktemp` が落ちた後も進む判定表は、
# root だと `/` の直下へ書く)。
#
# M・D・R1 は `report_unguarded_mktemp` で照らす。照らすのは、`#` で始まらない(字下げしたものも)行のうち、`$(` の後ろに、`)` を
# 挟まずに `mktemp` があるもの。通すのは、行頭(字下げは可)か `'` の直後から
# `<シェルの変数名>="$(mktemp …)" || exit <1〜9>`(`$(` は `\$(` でも、`exit` は `return` でもよい)が始まる行だけで、
# `local` を付けた代入や引数へ渡す形など、ほかの形は報告する。`set -e` があっても通さない。`mktemp` の後ろの `…` に `;`・`&`・`|` が
# あるもの(`$(mktemp -d; true)` は、`mktemp` が失敗しても 0 で終わる)と、終了コードが 2 桁以上のもの(`exit 256` は 0 で終わる)も報告する。
#
# 次の形は、`mktemp` に失敗した後も進むものでも報告しない。
# - 関数やサブシェルの中で止めても、呼ぶ側が失敗を見ないもの。`|| return 1` で返す関数を `<関数> …` とだけ呼ぶ形や、`|| exit 1` で
#   止まる関数を `dir="$(<関数> …)"` と呼ぶ形(終わるのはサブシェルだけ)など
# - 逆引用符の中の `mktemp` と、`$(` を使わない `mktemp`
# - `$(` と `mktemp` の間に、`)` か改行があるもの
# - 通す形の後ろに、同じ行で続く 2 つ目の `mktemp`
#
# - M の表(`期待|ケース名|根からのパス|行`): 行を 2 行目に書いたスクリプトを、通す形の `z-cases.sh` と並べて置いて照らす。期待は
#   `ok` か、`NG` に続けて報告してほしい行(`<根からのパス>:<行番号>`)。報告される行は、このファイルが R1 に掛からないように
#   `@mktemp@` と書き、置くときに戻す(`cases-fixtures.sh` の `spelled_out`)
# - M17: 報告してほしい行が 2 行のスクリプト・無いスクリプト・1 行のスクリプトを並べた根で、3 行とも報告する
# - M22: パスに `&` と `|` があるスクリプトも、パスをそのまま出して報告する(`|` は M の表の区切りなので、表の外に置く)
# - D1〜D3: ファイルを読めない・一覧にできない・照らすものが 1 本も無いときに、通ったことにしない
# - D4: 報告する行のある判定表・照らす `awk` が落ちて読めない判定表・報告する行の無い判定表を並べた根と、`*.sh` の無い根で
#   `report_unguarded_mktemp` を呼んだ報告を、行を `/` でつないで全文で照らす
# - R1: 本物の根を照らす(判定表・テストのスクリプトごとに 1 行)
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd)" || exit 1

source "$here/cases-report.sh" || exit 1
source "$here/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 使い捨てのリポジトリ・linked worktree・リポジトリでない写しと、`TMPDIR` に渡すディレクトリ・リンク・ファイルと、`probe.sh` を
# `$work` の下に置く。置けなければ 0 以外を返す。
#
# `probe.sh` は、渡した根の `cases-fixtures.sh` を読んでから、子の bash が受け継いだ `TMPDIR` を、`env` に渡す綴り
# (`TMPDIR=<値>`。無ければ `-uTMPDIR`)で出す。
place_case_tree() {
  local lib=.claude/hooks/lib
  mkdir -p "$work/cwd" "$work/outside/tmp" "$work/outside/nested" "$work/repo/$lib" "$work/copy/$lib" "$work/repo/nested/tmp" || return 1
  cp -- "$here/cases-fixtures.sh" "$work/repo/$lib/" || return 1
  cp -- "$here/cases-fixtures.sh" "$work/copy/$lib/" || return 1
  git init -q "$work/repo" || return 1
  git init -q "$work/other" || return 1
  git -C "$work/repo" add -- "$lib" || return 1
  git -C "$work/repo" commit -q -m base || return 1
  git -C "$work/repo" worktree add -q --detach "$work/linked" || return 1
  ln -s "$work/repo/nested" "$work/outside/into-repo" || return 1
  ln -s "$work/outside/tmp" "$work/repo/out-of-repo" || return 1
  ln -s "$work/outside" "$work/outside-link" || return 1
  : >"$work/outside/file" || return 1
  place_program "$work/probe.sh" <<'SH'
source "$1/.claude/hooks/lib/cases-fixtures.sh" || exit 1
bash -c 'if [ "${TMPDIR+set}" = set ]; then printf "TMPDIR=%s\n" "$TMPDIR"; else echo -uTMPDIR; fi'
SH
}

# 標準エラーを受けたファイルの中身を、空なら `無し`、渡した `TMPDIR` の値が使えない理由の 1 行だけなら
# `TMPDIR の理由だけ(<理由>)`、それ以外(理由の行のほかに行があるときを含む)なら `ほか` と出す。
#
# $1 標準エラーを受けたファイル
# $2 渡した `TMPDIR` の値
stderr_kind_of() {
  local line reason kind=ほか
  if [ ! -s "$1" ]; then
    echo 無し
    return 0
  fi
  line="$(cat -- "$1")"
  reason="${line#*"TMPDIR($2)は使えません("}"
  [ "$reason" = "$line" ] || kind="TMPDIR の理由だけ(${reason%%)*})"
  [ "$(wc -l <"$1")" -eq 1 ] || kind=ほか
  echo "$kind"
}

# `TMPDIR` を渡した綴りで変えた環境で、スクリプトを `$work/cwd` をカレントにして `bash` で走らせ(標準入力は /dev/null)、
# 終了コードと、標準出力が渡した綴りの 1 行だけかと、標準エラーの種類(`stderr_kind_of`)を出す。
#
# $1   `env` に渡す綴り(`TMPDIR=<値>` か、無くすなら `-uTMPDIR`)
# $2.. `bash` に渡す引数(スクリプトの絶対パスとその引数。前に `bash` のオプションを置いてよい)
tmpdir_answer_of() {
  local spelling="$1" output status stdout_kind=ほか
  shift
  output="$(cd -- "$work/cwd" && env "$spelling" bash "$@" </dev/null 2>"$work/stderr")"
  status="$?"
  [ -n "$output" ] || stdout_kind=無し
  [ "$output" != "$spelling" ] || stdout_kind=受け継いだまま
  echo "終了コード=$status 標準出力=$stdout_kind 標準エラー=$(stderr_kind_of "$work/stderr" "${spelling#TMPDIR=}")"
}

# 使えない `TMPDIR` で、理由の 1 行だけを出して止まったときの `tmpdir_answer_of` の答えを出す。
#
# $1 理由
stopped_answer_of() {
  echo "終了コード=1 標準出力=無し 標準エラー=TMPDIR の理由だけ($1)"
}

# `GIT_TEST_ASSUME_DIFFERENT_OWNER=1` を付けた git が、所有者が違うとしてリポジトリを断り、`-c 'safe.directory=*'` を足すと
# 答えれば 0 を、そうでなければ 1 を返す。
#
# $1 リポジトリのディレクトリ
is_assumed_owner_respected_in() {
  local -x GIT_TEST_ASSUME_DIFFERENT_OWNER=1
  git -C "$1" rev-parse --git-dir >/dev/null 2>&1 && return 1
  git -c 'safe.directory=*' -C "$1" rev-parse --git-dir >/dev/null 2>&1
}

# `mktemp` に失敗すれば止まる行。`report_unguarded_mktemp` が通す形の例。
guarded_line='work="$(mktemp -d)" || exit 1'

# ファイルの、`mktemp` を使うのに通す形(ファイルの冒頭)でない行を `<行番号>: <行>` で出す。無ければ何も出さない。
#
# $1 ファイルのパス
#
# ファイルを読めなければ 0 以外を返す。
unguarded_mktemp_lines_of() {
  LC_ALL=C awk '
    !/^[[:space:]]*#/ && /[$][(]([^)]*[^A-Za-z0-9_@-])?mktemp/ &&
      !/(^[[:space:]]*|\047)[A-Za-z_][A-Za-z0-9_]*="\\?[$][(]mktemp( [^);&|]*)?[)]+" [|][|] (exit|return) [1-9]([^0-9]|$)/ { print FNR ": " $0 }
  ' "$1"
}

# `<root>` の下の判定表・テストのスクリプトごとに、`mktemp` の行がどれも通す形(ファイルの冒頭)かを 1 行で出す。違えば、NG の行に
# 続けて `<根からのパス>:<行番号>: <行>` を字下げして並べ、`cases_failed` を立てる。読めないファイルがある・一覧にできない・
# 1 本も見つからないときも、NG の行を出して `cases_failed` を立てる。
#
# $1 探す根
# $2 行の頭に出すケース名
report_unguarded_mktemp() {
  local root="$1" head="$2" scripts script label lines line checked=0
  if ! scripts="$(shell_scripts_of "$root")"; then
    printf 'NG   %s %s の下の *.sh を一覧にできない\n' "$head" "$root"
    cases_failed=1
    return 0
  fi
  while IFS= read -r script; do
    case "$script" in
      *-cases.sh | *-test.sh) ;;
      *) continue ;;
    esac
    checked=$((checked + 1))
    label="${script#"$root"/}"
    if ! lines="$(unguarded_mktemp_lines_of "$script")"; then
      printf 'NG   %s %s を読めない\n' "$head" "$label"
      cases_failed=1
      continue
    fi
    if [ -z "$lines" ]; then
      printf 'ok   %s %s に、失敗しても止まらない mktemp の行は無い\n' "$head" "$label"
      continue
    fi
    printf 'NG   %s %s に、`%s` の形(exit は return でもよい)でない mktemp の行がある\n' "$head" "$label" "$guarded_line"
    while IFS= read -r line; do
      printf '       %s:%s\n' "$label" "$line"
    done <<<"$lines"
    cases_failed=1
  done <<<"$scripts"
  [ "$checked" -eq 0 ] || return 0
  printf 'NG   %s %s の下に判定表・テストのスクリプトが見つからない\n' "$head" "$root"
  cases_failed=1
}

place_case_tree >/dev/null 2>&1 || {
  echo 'NG   使い捨てのリポジトリと写しを置けなかった'
  exit 1
}

not_absolute="$(stopped_answer_of 絶対パスでない)"
no_directory="$(stopped_answer_of ディレクトリが無い)"
inside_repository="$(stopped_answer_of 'git のリポジトリの中にある')"
not_creatable="$(stopped_answer_of 一時ディレクトリを作れない)"
passed='終了コード=0 標準出力=受け継いだまま 標準エラー=無し'

report "$not_absolute" "$(tmpdir_answer_of TMPDIR=../outside "$work/probe.sh" "$work/repo")" \
  'T1 相対パスの TMPDIR は、リポジトリの外の在るディレクトリを指していても止まる'
report "$inside_repository" "$(tmpdir_answer_of "TMPDIR=$work/repo/nested/tmp" "$work/probe.sh" "$work/repo")" \
  'T2 読むスクリプトのリポジトリの中の TMPDIR は止まる'
report "$inside_repository" "$(tmpdir_answer_of "TMPDIR=$work/repo" "$work/probe.sh" "$work/repo")" \
  'T3 リポジトリの根そのものの TMPDIR は止まる'
report "$inside_repository" "$(tmpdir_answer_of "TMPDIR=$work/outside/into-repo" "$work/probe.sh" "$work/repo")" \
  'T4 リポジトリの外に置いたリンクで、指す先がリポジトリの中の TMPDIR は止まる'
report "$inside_repository" "$(tmpdir_answer_of "TMPDIR=$work/outside/into-repo/../nested" "$work/probe.sh" "$work/repo")" \
  'T5 リンクの後ろに .. があり、たどるとリポジトリの中になる TMPDIR は止まる'
report "$inside_repository" "$(tmpdir_answer_of "TMPDIR=$work/repo/.git" "$work/probe.sh" "$work/repo")" \
  'T6 リポジトリの .git の中の TMPDIR は止まる'
report "$inside_repository" "$(tmpdir_answer_of "TMPDIR=$work/repo/nested/tmp" "$work/probe.sh" "$work/linked")" \
  'T7 linked worktree のスクリプトに渡した、本体の作業ツリーの中の TMPDIR は止まる'
report "$inside_repository" "$(tmpdir_answer_of "TMPDIR=$work/other" "$work/probe.sh" "$work/repo")" \
  'T8 読むスクリプトと無関係のリポジトリの中の TMPDIR は止まる'
cases_before=$cases_reported
for test_script in "$here"/../*-test.sh; do
  [ -f "$test_script" ] || continue
  report "$not_absolute" "$(tmpdir_answer_of TMPDIR=../outside "$test_script")" \
    "T9 本物の ${test_script##*/} は、相対パスの TMPDIR ではケースを走らせる前に止まる"
done
report_cases_ran '.claude/hooks の *-test.sh' "$cases_before"
report "$no_directory" "$(tmpdir_answer_of "TMPDIR=$work/missing" "$work/probe.sh" "$work/repo")" \
  'T10 無いディレクトリの TMPDIR は止まる'
t11_label='T11 所有者が実行者と違うリポジトリの中の TMPDIR は止まる'
if is_assumed_owner_respected_in "$work/other"; then
  report "$inside_repository" \
    "$(GIT_TEST_ASSUME_DIFFERENT_OWNER=1 tmpdir_answer_of "TMPDIR=$work/other" "$work/probe.sh" "$work/repo")" "$t11_label"
else
  report_skipped_cases "GIT_TEST_ASSUME_DIFFERENT_OWNER を付けた git がリポジトリを断り、safe.directory=* で答える、が成り立たない" \
    "$t11_label"
fi
t12_label='T12 在るが、直下に一時ディレクトリを作れない TMPDIR は止まる'
if [ -d /proc ]; then
  report "$not_creatable" "$(tmpdir_answer_of TMPDIR=/proc "$work/probe.sh" "$work/repo")" "$t12_label"
else
  report_skipped_cases '直下に何も作れない /proc が無い' "$t12_label"
fi
report "$no_directory" "$(tmpdir_answer_of "TMPDIR=$work/outside/file" "$work/probe.sh" "$work/repo")" \
  'T13 ディレクトリでなくファイルを指す TMPDIR は止まる'

report "$passed" "$(tmpdir_answer_of "TMPDIR=$work/outside" "$work/probe.sh" "$work/repo")" \
  'C1 リポジトリの外の絶対パスの TMPDIR は、そのまま子へ渡る'
report "$passed" "$(tmpdir_answer_of "TMPDIR=$work/outside-link" "$work/probe.sh" "$work/repo")" \
  'C2 リンクを通したリポジトリの外の TMPDIR は、リンクの綴りのまま子へ渡る'
report "$passed" "$(tmpdir_answer_of "TMPDIR=$work/repo/out-of-repo/../tmp" "$work/probe.sh" "$work/repo")" \
  'C3 リンクの後ろに .. があり、たどるとリポジトリの外になる TMPDIR は、綴りのまま子へ渡る'
report "$passed" "$(tmpdir_answer_of TMPDIR= "$work/probe.sh" "$work/repo")" \
  'C4 空の TMPDIR は、空のまま子へ渡る'
report "$passed" "$(tmpdir_answer_of -uTMPDIR -u "$work/probe.sh" "$work/repo")" \
  'C5 TMPDIR が無ければ、無い変数を読むと落ちる bash でも止まらず、子にも無い'
report "$passed" "$(tmpdir_answer_of "TMPDIR=$work/outside" "$work/probe.sh" "$work/copy")" \
  'C6 リポジトリでない写しのスクリプトに渡した、リポジトリの外の TMPDIR は、そのまま子へ渡る'
answer="$(tmpdir_answer_of "TMPDIR=$work/outside/tmp" "$work/probe.sh" "$work/repo")"
remaining="$(ls -A "$work/outside/tmp")" || remaining=読めなかった
report "$passed 残ったもの=" "$answer 残ったもの=$remaining" \
  'C7 使える TMPDIR の直下には、何も残らない'

tree_count=0
cases_before=$cases_reported
while IFS='|' read -r expected label path line; do
  [ -n "$label" ] || continue
  tree_count=$((tree_count + 1))
  tree="$work/tree-$tree_count"
  decision='スクリプトを置けなかった'
  if spelled_out "$line" | place_program "$tree/$path" && place_program "$tree/z-cases.sh" <<<"$guarded_line"; then
    decision="$(reporting_verdict_of report_unguarded_mktemp "$tree" M)"
  fi
  report "$expected" "$decision" "$label"
done <<'MKTEMP_CASES'
ok|M1 後ろに「または exit 1」があれば ok|a-cases.sh|work="$(@mktemp@ -d)" || exit 1
ok|M2 関数の中で「または return 1」があれば ok|a-cases.sh|  Dir2="$(@mktemp@ -d "$work/case.XXXXXX")" || return 1
NG a-cases.sh:2|M3 代入だけなら NG|a-cases.sh|work="$(@mktemp@ -d)"
NG a-test.sh:2|M4 テストのスクリプトの代入だけも NG|a-test.sh|dir="$(@mktemp@ -d "$work/case.XXXXXX")"
NG a-cases.sh:2|M5 local の代入は「または exit 1」があっても NG|a-cases.sh|  local dir="$(@mktemp@ -d)" || exit 1
NG a-cases.sh:2|M6 「または true」なら NG|a-cases.sh|work="$(@mktemp@ -d)" || true
NG a-cases.sh:2|M7 代入せずに引数へ渡せば「または exit 1」があっても NG|a-cases.sh|run "$(@mktemp@ -d)" || exit 1
NG a-cases.sh:2|M8 「または exit 0」なら NG|a-cases.sh|work="$(@mktemp@ -d)" || exit 0
ok|M9 コメント行は照らさない|a-cases.sh|  # work="$(@mktemp@ -d)"
ok|M10 判定表・テストのスクリプトでない .sh は照らさない|a.sh|work="$(@mktemp@ -d)"
NG a-cases.sh:2|M11 TMPDIR を付けて走らせる代入だけも NG|a-cases.sh|work="$(TMPDIR="$base" @mktemp@ -d)"
NG a-cases.sh:2|M12 引数を付けない代入だけも NG|a-cases.sh|json="$(@mktemp@)"
NG a-cases.sh:2|M13 引用符で囲まない代入だけも NG|a-cases.sh|work=$(@mktemp@ -d)
NG a-cases.sh:2|M14 代入だけなら、行末にコメントがあっても NG|a-cases.sh|work="$(@mktemp@ -d)" # 置き場
NG a-cases.sh:2|M15 絶対パスで呼ぶ代入だけも NG|a-cases.sh|work="$(/usr/bin/@mktemp@ -d)"
NG a-cases.sh:2|M16 「または return 0」なら NG|a-cases.sh|  work="$(@mktemp@ -d)" || return 0
NG a-cases.sh:2|M18 コマンド置換の中で ; の後ろに別のコマンドが続けば「または exit 1」があっても NG|a-cases.sh|dir="$(@mktemp@ -d; true)" || exit 1
NG a-cases.sh:2|M19 コマンド置換の中に「または true」があれば「または exit 1」があっても NG|a-cases.sh|dir="$(@mktemp@ -d || true)" || exit 1
NG a-cases.sh:2|M20 コマンド置換の中で & の後ろに別のコマンドが続けば「または exit 1」があっても NG|a-cases.sh|dir="$(@mktemp@ -d & true)" || exit 1
NG a-cases.sh:2|M21 0 で終わる「または exit 256」なら NG|a-cases.sh|work="$(@mktemp@ -d)" || exit 256
MKTEMP_CASES
report_cases_ran MKTEMP_CASES "$cases_before"

decision='スクリプトを置けなかった'
unguarded_line="$(spelled_out 'work="$(@mktemp@ -d)"')"
if printf '%s\n' "$unguarded_line" "$unguarded_line" | place_program "$work/several/a-cases.sh" &&
  place_program "$work/several/b-cases.sh" <<<"$guarded_line" &&
  place_program "$work/several/c-cases.sh" <<<"$unguarded_line"; then
  decision="$(reporting_verdict_of report_unguarded_mktemp "$work/several" M17)"
fi
report 'NG a-cases.sh:2 a-cases.sh:3 c-cases.sh:2' "$decision" \
  'M17 1 本に 2 行あっても、間に報告する行の無いスクリプトがあっても、すべての行を報告する'

decision='スクリプトを置けなかった'
if place_program "$work/symbols/a&b|c-cases.sh" <<<"$unguarded_line"; then
  decision="$(reporting_verdict_of report_unguarded_mktemp "$work/symbols" M22)"
fi
report 'NG a&b|c-cases.sh:2' "$decision" 'M22 パスに & と | があるスクリプトも、パスをそのまま出して報告する'

decision='落ちる awk を置けなかった'
if awk_prefix="$(failing_program_path_prefix "$work" awk "$work/tree-1/a-cases.sh")"; then
  decision="$(PATH="$awk_prefix$PATH" reporting_verdict_of report_unguarded_mktemp "$work/tree-1" D1 2>/dev/null)"
fi
report NG "$decision" 'D1 読めないスクリプトがあれば NG'

decision='一覧を出してから落ちる find を置けなかった'
if find_prefix="$(listed_then_failing_find_path_prefix_of "$work")"; then
  decision="$(PATH="$find_prefix$PATH" reporting_verdict_of report_unguarded_mktemp "$work/tree-1" D2)"
fi
report NG "$decision" 'D2 一覧を出してから find が落ちれば NG'

decision='スクリプトを置けなかった'
if place_program "$work/no-table/a.sh" <<<"$guarded_line"; then
  decision="$(reporting_verdict_of report_unguarded_mktemp "$work/no-table" D3)"
fi
report NG "$decision" 'D3 判定表・テストのスクリプトが 1 本も無ければ NG'

text_root="$work/text"
text_answer='スクリプトか、落ちる awk を置けなかった'
if mkdir "$work/empty" && printf '%s\n' "$unguarded_line" "$unguarded_line" | place_program "$text_root/a-cases.sh" &&
  place_program "$text_root/b-cases.sh" <<<"$guarded_line" && place_program "$text_root/c-cases.sh" <<<"$guarded_line" &&
  awk_prefix="$(failing_program_path_prefix "$work" awk "$text_root/b-cases.sh")"; then
  text_answer="$(PATH="$awk_prefix$PATH" && { report_unguarded_mktemp "$text_root" D4 && report_unguarded_mktemp "$work/empty" D4; } 2>/dev/null | paste -sd '/' -)"
fi
text_expected="$(printf '%s\n' \
  "NG   D4 a-cases.sh に、\`$guarded_line\` の形(exit は return でもよい)でない mktemp の行がある" \
  "       a-cases.sh:2: $unguarded_line" "       a-cases.sh:3: $unguarded_line" \
  'NG   D4 b-cases.sh を読めない' 'ok   D4 c-cases.sh に、失敗しても止まらない mktemp の行は無い' \
  "NG   D4 $work/empty の下に判定表・テストのスクリプトが見つからない" | paste -sd '/' -)"
report "$text_expected" "$text_answer" 'D4 報告する行のある・読めない・報告する行の無いスクリプトと、スクリプトの無い根の報告を、字のまま出す'

report_unguarded_mktemp "$repo_root" R1

exit "$cases_failed"
