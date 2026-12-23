#!/usr/bin/env bash
#
# 判定表・テストのスクリプト(`*-cases.sh` / `*-test.sh`)が受け継いだ `TMPDIR` の判定表。`cases-fixtures.sh` は、読まれた時点で
# 使えない `TMPDIR` を理由の行を出して止め、使える `TMPDIR` を書き換えずに通す(使えない値は `require_usable_tmpdir` の doc)。
#
# 使い方: bash .claude/hooks/lib/inherited-tmpdir-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# `cases-fixtures.sh` を写してコミットした使い捨てのリポジトリ(`repo`)と、その linked worktree(`linked`)と、リポジトリでない
# 写し(`copy`)を置く。T9 のほかは、渡した根の写しを読んでから受け継いだ `TMPDIR` を出すスクリプト(`probe.sh`)を、`TMPDIR` を
# ケースの値にした(C5 は `TMPDIR` を未設定にして)環境で走らせる。渡す根は、T7 が `linked`、C6 が `copy`、残りが `repo`。T9 は、
# `probe.sh` の代わりに、`.claude/hooks` の直下の本物の `*-test.sh` を 1 本ずつ走らせる(1 本も無ければ NG)。カレント
# ディレクトリは、どれもリポジトリの外の `cwd`。答えは
# `終了コード=<n> 標準出力=<無し / 受け継いだまま / ほか> 標準エラー=<無し / TMPDIR の理由だけ(<理由>) / ほか>`(`tmpdir_answer_of`)で、
# C7 は後ろに ` 残ったもの=<TMPDIR の直下の名前>` を付ける。
#
# T11 は、リポジトリの所有者が実行者と違うと git にみなさせる環境変数 `GIT_TEST_ASSUME_DIFFERENT_OWNER` を付けて走らせる。
# その変数を付けた git がリポジトリを断り、`-c 'safe.directory=*'` を足すと答える、が成り立たなければ T11 を飛ばす。
# T12 の `/proc` は、Linux では root でも直下に何も作れないディレクトリで、無い環境では T12 を飛ばす。直下に作れない
# `TMPDIR` を渡すのは、何も書かない `probe.sh` だけにする(`mktemp` が落ちた後も進む判定表は、root だと `/` の直下へ書く)。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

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
report "$passed 残ったもの=" \
  "$(tmpdir_answer_of "TMPDIR=$work/outside/tmp" "$work/probe.sh" "$work/repo") 残ったもの=$(ls -A "$work/outside/tmp")" \
  'C7 使える TMPDIR の直下には、何も残らない'

exit "$cases_failed"
