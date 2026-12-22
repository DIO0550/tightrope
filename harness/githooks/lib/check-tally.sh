#!/usr/bin/env bash
#
# push 前の検査(`harness/githooks/pre-push`)の集計。source して使う。
#
# 使い方: 検査ごとに `run_check` を呼び、最後に `finish_checks` を呼んでその終了コードで
# 抜ける。道具が無くて走らせられない区間は `skip_following_checks` と `resume_checks` で
# 挟む(検査の名前を走らせる側と飛ばす側に 2 回書かずに済む)。
# 最後の行の読み方と、止めずに走らせる理由は `harness/githooks/README.md`「結果の読み方」。

checks_passed=0
checks_failed=0
checks_skipped=0
failed_names=""
skipped_names=""
skip_reason=""

# 名前の並びへ 1 つ足す。
#
# $1 これまでの並び(空なら先頭になる)
# $2 足す名前
# 出力: ` / ` で区切った並び
append_name() {
  if [ -z "$1" ]; then
    printf '%s' "$2"
    return 0
  fi
  printf '%s / %s' "$1" "$2"
}

# 以降の `run_check` を、走らせずに飛ばした検査として数える。`resume_checks` で戻す。
#
# $1 飛ばす理由(「◯◯が無い」の形。出力では末尾に「ため」を付ける)
skip_following_checks() {
  skip_reason="$1"
}

# `skip_following_checks` で飛ばしていた `run_check` を、また走らせるようにする。
resume_checks() {
  skip_reason=""
}

# 検査の出力を 1 行ずつ変えずに流し、渡した正規表現に合う行を数える。改行で終わらない最後の行も 1 行として流し、改行を
# 足す。bash の組み込みだけで流す。大文字・小文字は、立っている `nocasematch` によらず区別して照らし、呼んだシェルの
# シェルオプションは変えない。
#
# $1 検査の名前(数えた行があるときに出す行に入る)
# $2 数える行の正規表現(bash の `[[ =~ ]]` の右辺に渡す)
# $3 数える行の呼び名(出す行の「は」と「が」の間に入る)
# $4 出す行の結び(「あるため、」の後ろに入る。失敗に数えることを言う文末)
# 標準入力: 検査の出力
# 戻り値: 数えた行が無ければ 0。1 行以上あれば、件数と失敗に数える理由を言う行を出して 1
relay_rejecting_matching_lines() (
  shopt -u nocasematch
  local name="$1" pattern="$2" lines_label="$3" consequence="$4" line matched=0
  while IFS= read -r line || [ -n "$line" ]; do
    printf '%s\n' "$line"
    if [[ "$line" =~ $pattern ]]; then
      matched=$((matched + 1))
    fi
  done
  [ "$matched" -eq 0 ] && return 0
  echo "pre-push: ${name} は${lines_label}が ${matched} 件あるため、${consequence}"
  return 1
)

# 検査の出力を `relay_rejecting_matching_lines` で流し、判定表が前提の成り立たないケースを飛ばしたときに出す行(行頭が
# `skip` で、次が空白か行の終わり)を数える。別の綴り(`SKIP`・`skip:`・行頭に空白のある `skip`)は数えない。飛ばしの行を
# 作る側と、その綴りの約束は `.claude/hooks/lib/cases-fixtures.sh` の `report_skipped_cases` の doc。
#
# $1 検査の名前(数えた行があるときに出す行に入る)
# 標準入力: 検査の出力
# 戻り値: 数えた行が無ければ 0。1 行以上あれば、件数と失敗に数える理由を言う行を出して 1
relay_rejecting_skipped_cases() {
  local skipped_case_pattern='^skip([[:space:]]|$)'
  relay_rejecting_matching_lines "$1" "$skipped_case_pattern" 飛ばしたケース 'PRE_PUSH_REQUIRE_ALL_CASES=1 では失敗に数えます'
}

# 検査の出力を `relay_rejecting_matching_lines` で流し、判定表がケースの期待と実際が食い違ったときに出す行(行頭が `NG` で、
# 次が空白か行の終わり)を数える。数えるのは、`.claude/hooks/lib/cases-report.sh` の `report` などが出す行と、判定表が自分で
# 出す同じ綴りの行。別の綴り(小文字の `ng`・`NG:`・`NGINX`・行頭に空白のある `NG`)は数えない。数え漏らした行は、終了
# コードだけで成否が決まる側へ倒れる。テストのスクリプト(`*-test.sh`)が出す行頭の `FAIL` は `relay_rejecting_failed_tests` が
# 数える。
#
# $1 検査の名前(数えた行があるときに出す行に入る)
# 標準入力: 検査の出力
# 戻り値: 数えた行が無ければ 0。1 行以上あれば、件数と失敗に数える理由を言う行を出して 1
relay_rejecting_failed_cases() {
  local failed_case_pattern='^NG([[:space:]]|$)'
  relay_rejecting_matching_lines "$1" "$failed_case_pattern" '行頭が NG の行' '終了コードによらず失敗に数えます'
}

# 検査の出力を `relay_rejecting_matching_lines` で流し、テストのスクリプト(`*-test.sh`)がケースの期待と実際が食い違ったときに
# 出す行(行頭が `FAIL` で始まる行。`FAIL:`・`FAILED` も含む)を数える。別の綴り(行頭に空白のある `FAIL`・小文字の
# `fail`・大文字と小文字の混じった `Fail`)は数えない。`.claude/hooks` の `*-test.sh` の行を作る側と、その綴りの
# 約束は `.claude/hooks/lib/cases-fixtures.sh` の `failed_test_line_of` の doc。
#
# $1 検査の名前(数えた行があるときに出す行に入る)
# 標準入力: 検査の出力
# 戻り値: 数えた行が無ければ 0。1 行以上あれば、件数と失敗に数える理由を言う行を出して 1
relay_rejecting_failed_tests() {
  local failed_test_pattern='^FAIL'
  relay_rejecting_matching_lines "$1" "$failed_test_pattern" '行頭が FAIL の行' '終了コードによらず失敗に数えます'
}

# 検査を 1 つ走らせ、成否を数える。落ちても止めない。飛ばしている区間なら走らせずに数える。
#
# 検査の標準出力と標準エラーを 1 本にまとめて `relay_rejecting_failed_cases`・`relay_rejecting_failed_tests` の順に通し、
# `PRE_PUSH_REQUIRE_ALL_CASES=1` なら続けて `relay_rejecting_skipped_cases` にも通す。検査と中継のすべての段が 0 で終わった
# ときだけ通過に数え、どれかが 0 以外なら失敗を 1 つだけ数える。検査はいつもパイプラインの中(サブシェル)で走るので、
# 検査のコマンドが変えたシェルの変数は呼んだ側へ戻らない。また、検査が起こした子が標準出力か標準エラーを開いたまま
# 居残ると、その子が閉じるまで待つ。
# 検査の標準出力と標準エラーは端末ではなくパイプになるので、端末かどうかで出力を変える検査は端末向けの出力(色・
# 進捗表示など)を出さない。パイプラインは条件の外で走るので、`set -e` を立てて source すると、最後の中継の段が 1 を
# 返したとき(既定では行頭が FAIL の行を、`PRE_PUSH_REQUIRE_ALL_CASES=1` では飛ばしたケースの行を数えたとき。`pipefail` も
# 立てていれば、どれかの段が 0 以外で終わったときも)呼んだ側のシェルが止まる。
#
# $1 検査の名前(見出しと内訳に出る)
# $2... 走らせるコマンド。終了コード 0 だけを通過とし、それ以外(違反ありの 1・検査できなかった 2 を含む)はすべて失敗に
#       数える。0 で終わっても、行頭が NG か FAIL の行を出した検査と、`PRE_PUSH_REQUIRE_ALL_CASES=1` なら飛ばしたケースの行を
#       出した検査は失敗に数える
run_check() {
  local name="$1"
  shift
  if [ -n "$skip_reason" ]; then
    echo "pre-push: ${name} は${skip_reason}ため飛ばします"
    checks_skipped=$((checks_skipped + 1))
    skipped_names="$(append_name "$skipped_names" "$name")"
    return 0
  fi
  echo "pre-push: ${name}"
  local statuses status every_stage_passed=yes
  if [ "${PRE_PUSH_REQUIRE_ALL_CASES:-}" = "1" ]; then
    "$@" 2>&1 | relay_rejecting_failed_cases "$name" | relay_rejecting_failed_tests "$name" | relay_rejecting_skipped_cases "$name"
    statuses=("${PIPESTATUS[@]}")
  else
    "$@" 2>&1 | relay_rejecting_failed_cases "$name" | relay_rejecting_failed_tests "$name"
    statuses=("${PIPESTATUS[@]}")
  fi
  for status in "${statuses[@]}"; do
    [ "$status" -eq 0 ] || every_stage_passed=no
  done
  if [ "$every_stage_passed" = "yes" ]; then
    checks_passed=$((checks_passed + 1))
    return 0
  fi
  checks_failed=$((checks_failed + 1))
  failed_names="$(append_name "$failed_names" "$name")"
}

# 内訳と結果の行を出し、終了コードを返す。
#
# 最後の行は `pre-push: 結果 ` で始まり、`すべて通過` / `飛ばした検査があるまま通過` /
# `失敗` のどれかが続く。`.github/scripts/check-red-commits.sh` がこの行の `すべて通過` と `失敗 <N>` を読む。
#
# 戻り値: 失敗が 1 つでもあれば 1。`PRE_PUSH_REQUIRE_ALL=1` なら飛ばした検査があっても 1。
#         検査を 1 つも走らせず飛ばしも無ければ 1(何も確かめていないものを通過にしない)
finish_checks() {
  local counts="失敗 ${checks_failed} / 通過 ${checks_passed} / 飛ばした ${checks_skipped}"
  local ran=$((checks_passed + checks_failed))
  local skip_is_failure=0
  [ "${PRE_PUSH_REQUIRE_ALL:-}" = "1" ] && [ "$checks_skipped" -gt 0 ] && skip_is_failure=1

  [ -n "$failed_names" ] && echo "pre-push: 失敗した検査: ${failed_names}"
  [ -n "$skipped_names" ] && echo "pre-push: 飛ばした検査: ${skipped_names}"

  if [ "$checks_failed" -gt 0 ]; then
    echo "pre-push: 結果 失敗(${counts})"
    return 1
  fi
  if [ "$skip_is_failure" -eq 1 ]; then
    echo "pre-push: 結果 失敗(${counts}。PRE_PUSH_REQUIRE_ALL=1 のため飛ばした検査も失敗に数える)"
    return 1
  fi
  if [ "$checks_skipped" -gt 0 ]; then
    echo "pre-push: 結果 飛ばした検査があるまま通過(${counts})"
    return 0
  fi
  if [ "$ran" -eq 0 ]; then
    echo "pre-push: 結果 失敗(検査を 1 つも走らせていない)"
    return 1
  fi
  echo "pre-push: 結果 すべて通過(${counts})"
}
