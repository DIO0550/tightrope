#!/usr/bin/env bash
#
# push 前の検査の集計(`check-tally.sh`)の判定表。
#
# 実物の検査は走らせず、`true` / `false` / `exit 2` のスタブを流して、終了コードと出力の行を
# 見る。**名前は出力全体ではなく内訳の行から探す。** `run_check` の見出しにはどの検査の名前も
# 出るので、全体から探すと集計を壊しても通る。
#
# 終わりに配線を 11 個見る: `pre-push` の最後の文が `finish_checks` であること、
# `.claude/hooks/lib/cases-report-cases.sh` の最後の文が `exit "$cases_failed"` で、本物のルートで
# 判定表の最後の文を確かめる呼び出しを持つこと、`.claude/hooks/lib/table-sourcing-cases.sh` が本物のルートで
# 判定表が共有の lib(`cases-*.sh`)を読めないときに失敗するかを照らす呼び出しを持つこと、
# `harness/githooks/lib/self-location-cd-cases.sh` が本物のルートで自分の置き場を素の `cd` で解決する行を照らす
# 呼び出しを持つこと、同じ判定表が本物のルートで自分の置き場の行の終わり方を照らす呼び出しを持つこと、
# `harness/githooks/lib/skipped-case-lines-cases.sh` が本物のルートで飛ばしたケースの行の綴りを照らす
# 呼び出しを持ち、pre-push がそれを `run_check` で走らせること、
# pre-push が `.claude/skills/discord-notify/send-test.sh` を `run_check` で走らせること、
# `harness/githooks/lib/failed-test-lines-cases.sh` が本物のルートでテストのスクリプトの食い違ったケースの行の出し方を照らす
# 呼び出しを持ち、pre-push がそれを `run_check` で走らせること、
# `harness/githooks/lib/checkout-root-cases.sh` が本物のルートでチェックアウトの根を求める行の読み方・止まり方と、拾わない候補を照らす
# 呼び出しを持ち、pre-push がそれを `run_check` で走らせること、
# `.github/workflows/rust.yml` の harness ジョブで pre-push を走らせるステップの `env:` に
# `PRE_PUSH_REQUIRE_ALL` と並んで `PRE_PUSH_REQUIRE_ALL_CASES` があること、`.github/workflows/red-commits.yml` と
# `.github/scripts/check-red-commits.sh` に `PRE_PUSH_REQUIRE_ALL_CASES` が無いこと。
#
# 飛ばしたケースの行は、作る側(`.claude/hooks/lib/cases-fixtures.sh` の `report_skipped_cases`)に作らせて流し、作る側と
# 数える側をつなぐ。それ以外で行頭が skip 系になる文字列(スタブの出力)は `@skip@` と書き、`spelled_out` で戻す
# (書いたままにすると `skipped-case-lines-cases.sh` に掛かる)。
#
# 食い違ったケースの行(行頭が `NG`)も、作る側(`.claude/hooks/lib/cases-report.sh` の `report`)に作らせて流す。`$(…)` の
# サブシェルで呼ぶので、この表の `cases_failed`・`cases_reported` は変わらない。この表の標準出力に行頭が `NG` の行が出ると、
# この表自身の食い違いと見分けられないので、その行を期待に含めて照らすときは行を `|` でつなぐ。
#
# テストのスクリプト(`*-test.sh`)が食い違ったケースに出す行(行頭が `FAIL`)も、作る側(`.claude/hooks/lib/cases-fixtures.sh` の
# `failed_test_line_of`)に作らせて流す。作る側が出さない綴り(`FAIL` だけの行・`FAILED`・小文字の `fail` など)はスタブに直に書く。
# この表の標準出力に行頭が `FAIL` の行が出ると pre-push がこの表を失敗に数えるので、その行を期待に含めて照らすときも行を `|` でつなぐ。
#
# 使い方: bash harness/githooks/lib/check-tally-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
lib="$here/check-tally.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 集計を新しいシェルで走らせ、出力を `$work/out`、終了コードを `$work/status` に残す。
#
# $1 集計の手順(`run_check` などを並べた文字列。最後に `finish_checks` を足す)
tally() {
  (
    # pre-push を PRE_PUSH_REQUIRE_ALL=1 / PRE_PUSH_REQUIRE_ALL_CASES=1 で走らせるとここへも引き継がれるので、
    # 各ケースの手順が書いたときだけ効くように外す。
    unset PRE_PUSH_REQUIRE_ALL PRE_PUSH_REQUIRE_ALL_CASES
    # pre-push は pipefail を立てずに run_check を呼ぶので、同じ条件で走らせる(この表の `set -o pipefail` を
    # 引き継ぐと、PIPESTATUS を見ずにパイプラインの終了コードだけを見る run_check でも落ちた検査が失敗に数えられ、
    # その取り違えを止められない)。
    set +o pipefail
    # shellcheck source=/dev/null
    . "$lib" || exit 99
    eval "$1"
    finish_checks
  ) >"$work/out" 2>&1
  echo "$?" >"$work/status"
}

last_line() { tail -n 1 "$work/out"; }
status() { cat "$work/status"; }

# 内訳の行(`pre-push: <見出し>: ` の後ろ)。行が無ければ空。
#
# $1 見出し(`失敗した検査` / `飛ばした検査`)
breakdown() {
  sed -n "s#^pre-push: $1: ##p" "$work/out"
}

stub_exit_2() { return 2; }

# 判定表が前提の成り立たないケースを飛ばしたときに出す行。
skipped_case_line="$(report_skipped_cases '前提が成り立たない' T2)"

stub_skip_then_pass() { printf 'ok   allow T1\n%s\n' "$skipped_case_line"; }
stub_skip_then_fail() { printf '%s\n' "$skipped_case_line"; return 1; }
stub_skip_on_stderr() { printf '%s\n' "$skipped_case_line" >&2; }
stub_skip_without_newline() { printf 'ok   allow T1\n%s' "$skipped_case_line"; }
stub_two_skipped_cases() { report_skipped_cases '前提が成り立たない' T2 T3; }
stub_bare_skip_and_tab_skip() { printf '%b\n' "$(spelled_out '@skip@\n@skip@\tT3(前提が成り立たないので飛ばした)')"; }
stub_skip_inside_other_words() {
  printf '%b\n %s\n%b\n' "$(spelled_out 'ok   deny T6 --skip=shown\nskip_following_checks\tx\n@skip@ped 1')" "$skipped_case_line" \
    "$(spelled_out '@SKIP@ T4\n@skip@: T5')"
}
stub_skip_in_mixed_case_then_pass() { printf '%b\n' "$(spelled_out 'ok   allow T1\n@SKIP@ T4\n@Skip@ T5')"; }
stub_skip_in_mixed_case_with_skipped_case() {
  printf '%b\n%s\n' "$(spelled_out 'ok   allow T1\n@SKIP@ T4\n@Skip@ T5')" "$skipped_case_line"
}

# 行頭の空白・バックスラッシュ・`-n` を含む、検査が出す行。流した後もこのまま残るかを見る。報告の行に skip の行が
# 行頭のまま出ると、この表そのものが PRE_PUSH_REQUIRE_ALL_CASES=1 の pre-push で数えられるので、照らすときは行を `|` でつなぐ。
literal_lines="$(printf '  ok   allow T1(行頭の空白)\n%s\n-n\na\\nb\\\\c' "$skipped_case_line")"
stub_literal_lines() { printf '%s\n' "$literal_lines"; }

# 判定表がケースの期待と実際が食い違ったときに出す行。
failed_case_line="$(report deny pass T2)"

stub_failed_case_then_pass() { printf 'ok   allow T1\n%s\n' "$failed_case_line"; }
stub_failed_case_on_stderr() { printf '%s\n' "$failed_case_line" >&2; }
stub_failed_case_without_newline() { printf 'ok   allow T1\n%s' "$failed_case_line"; }
stub_bare_ng_and_tab_ng() { printf 'NG\nNG\tT3(期待と実際が食い違った)\n'; }
stub_ng_inside_other_words() {
  printf '%s\n' 'ok   deny T6 got=NG' 'ok   NG   I1(NG を期待するケース)' 'NGINX' 'NG: T4' " $failed_case_line" 'ng   T5' \
    "$failed_case_line"
}
stub_ng_in_mixed_case_then_pass() { printf '%s\n' 'ng   T5' 'Ng   T6' 'ok   allow T1'; }
stub_failed_case_then_fail() { printf '%s\n' "$failed_case_line"; return 1; }
stub_skip_and_failed_case() { printf '%s\n%s\n' "$skipped_case_line" "$failed_case_line"; }

# 行頭の空白・バックスラッシュ・`-n` と、食い違ったケースの行を含む、検査が出す行。既定でも流した後にこのまま残るかを見る。
literal_lines_with_failed_case="$(printf '  ok   allow T1(行頭の空白)\n%s\n-n\na\\nb\\\\c' "$failed_case_line")"
stub_literal_lines_with_failed_case() { printf '%s\n' "$literal_lines_with_failed_case"; }

# テストのスクリプト(`*-test.sh`)がケースの期待と実際が食い違ったときに出す行と、理由を付けずに出す行と、1 件数えたときに出す行。
failed_test_line="$(failed_test_line_of T2 '終了コードが 0 ではなく 1')"
failed_test_line_without_reason="$(failed_test_line_of '整形した結果がファイルに書き戻されている')"
failed_test_message='pre-push: テスト は行頭が FAIL の行が 1 件あるため、終了コードによらず失敗に数えます'

stub_failed_test_then_pass() { printf '%s\n' 'ok   T1' "$failed_test_line" '     | stderr の行'; }
stub_failed_test_on_stderr() { printf '%s\n' "$failed_test_line" >&2; }
stub_failed_test_without_newline() { printf 'ok   T1\n%s' "$failed_test_line"; }
stub_bare_fail_and_tab_fail() { printf 'FAIL\nFAIL\tT3: 終了コードが 0 ではなく 1\n'; }
stub_fail_inside_other_words() {
  printf '%s\n' 'ok   FAIL: 対照の理由 L1' 'ok   T6 got=FAIL' 'FAILED' 'FAIL: T4' " $failed_test_line" 'fail T5' \
    'test result: FAILED. 0 passed; 1 failed' "$failed_test_line_without_reason" "$failed_test_line"
}
stub_fail_in_mixed_case_then_pass() { printf '%s\n' 'fail T5' 'Fail T6' 'ok   T1'; }
stub_failed_test_then_fail() { printf '%s\n' "$failed_test_line"; return 1; }
stub_failed_case_and_failed_test() { printf '%s\n%s\n' "$failed_case_line" "$failed_test_line"; }

# 行頭の空白・バックスラッシュ・`-n` と、テストのスクリプトが食い違ったケースに出す行を含む、検査が出す行。流した後も
# このまま残るかを見る。
literal_lines_with_failed_test="$(printf '  ok   T1(行頭の空白)\n%s\n-n\na\\nb\\\\c' "$failed_test_line")"
stub_literal_lines_with_failed_test() { printf '%s\n' "$literal_lines_with_failed_test"; }

# bash が nocasematch を受け継いで起動したときと同じく、lib を読む前に nocasematch を立てて `tally` で走らせる。
#
# $1 集計の手順(`tally` の $1 と同じ)
tally_inheriting_nocasematch() ( shopt -s nocasematch; tally "$1" )

tally 'run_check "型" true; run_check "lint" true'
report 0 "$(status)" "すべて通れば exit 0"
report "pre-push: 結果 すべて通過(失敗 0 / 通過 2 / 飛ばした 0)" "$(last_line)" \
  "すべて通れば最後の行が「すべて通過」になる"

tally "run_check \"型\" false; run_check \"lint\" touch \"$work/ran-after-failure\""
report yes "$([ -f "$work/ran-after-failure" ] && echo yes || echo no)" "1 つ落ちても後ろの検査は走る"

tally 'run_check "型" false; run_check "lint" true'
report 1 "$(status)" "1 つでも落ちれば exit 1"
report "pre-push: 結果 失敗(失敗 1 / 通過 1 / 飛ばした 0)" "$(last_line)" \
  "1 つでも落ちれば最後の行が「失敗」になる"
report "型" "$(breakdown 失敗した検査)" "失敗の内訳には落ちた検査だけが出て、通った検査は出ない"

tally 'run_check "型" stub_exit_2'
report 1 "$(status)" "exit 2(検査できなかった)も失敗に数える"

tally "skip_following_checks \"python3 が使えない\"; run_check \"doc\" touch \"$work/ran-while-skipping\"; run_check \"import\" true; resume_checks; run_check \"型\" true"
report no "$([ -f "$work/ran-while-skipping" ] && echo yes || echo no)" "飛ばしている区間の検査は走らせない"
report 0 "$(status)" "飛ばした検査があっても落ちた検査が無ければ exit 0"
report "pre-push: 結果 飛ばした検査があるまま通過(失敗 0 / 通過 1 / 飛ばした 2)" "$(last_line)" \
  "飛ばした検査があれば「すべて通過」ではなく飛ばしたことを最後の行で言い、区間の検査をすべて数える"
report "doc / import" "$(breakdown 飛ばした検査)" "飛ばした検査の内訳に、区間の検査の名前がすべて出る"

tally "skip_following_checks \"jq が無い\"; run_check \"カナリア\" true; resume_checks; run_check \"型\" touch \"$work/ran-after-resume\""
report yes "$([ -f "$work/ran-after-resume" ] && echo yes || echo no)" "飛ばす区間を閉じたあとの検査は走る"

tally 'PRE_PUSH_REQUIRE_ALL=1; run_check "型" true; skip_following_checks "jq が無い"; run_check "カナリア" true'
report 1 "$(status)" "PRE_PUSH_REQUIRE_ALL=1 で飛ばした検査があれば exit 1"
report "pre-push: 結果 失敗(失敗 0 / 通過 1 / 飛ばした 1。PRE_PUSH_REQUIRE_ALL=1 のため飛ばした検査も失敗に数える)" \
  "$(last_line)" "PRE_PUSH_REQUIRE_ALL=1 で飛ばした検査があれば、飛ばしたことが原因の失敗だと言う"

tally 'PRE_PUSH_REQUIRE_ALL=0; run_check "型" true; skip_following_checks "jq が無い"; run_check "カナリア" true'
report 0 "$(status)" "PRE_PUSH_REQUIRE_ALL が 1 でなければ、飛ばした検査を失敗に数えない"

tally 'PRE_PUSH_REQUIRE_ALL=1; run_check "型" true'
report 0 "$(status)" "PRE_PUSH_REQUIRE_ALL=1 でもすべて走って通れば exit 0"

tally 'PRE_PUSH_REQUIRE_ALL=1; run_check "型" false; skip_following_checks "jq が無い"; run_check "カナリア" true'
report "pre-push: 結果 失敗(失敗 1 / 通過 0 / 飛ばした 1)" "$(last_line)" \
  "落ちた検査があれば、PRE_PUSH_REQUIRE_ALL=1 で飛ばしもあっても、飛ばしを原因とは言わない"

tally 'run_check "型" false; skip_following_checks "jq が無い"; run_check "カナリア" true'
report 1 "$(status)" "落ちた検査と飛ばした検査が両方あれば exit 1"
report "型|カナリア" "$(breakdown 失敗した検査)|$(breakdown 飛ばした検査)" \
  "落ちた検査と飛ばした検査は別の行に分けて出る"

tally 'skip_following_checks "pnpm が無い"; run_check "型" true'
report "pre-push: 結果 飛ばした検査があるまま通過(失敗 0 / 通過 0 / 飛ばした 1)" "$(last_line)" \
  "すべて飛んだときは「すべて通過」と言わず飛ばしたことを言う"

tally ':'
report 1 "$(status)" "検査を 1 つも走らせず飛ばしも無ければ exit 1"
report "pre-push: 結果 失敗(検査を 1 つも走らせていない)" "$(last_line)" \
  "検査を 1 つも走らせず飛ばしも無ければ「すべて通過」と言わない"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_skip_then_pass'
report 1 "$(status)" "R1 PRE_PUSH_REQUIRE_ALL_CASES=1 なら、0 で終わった検査でも出力に行頭が skip の行があれば exit 1"
report "pre-push: 結果 失敗(失敗 1 / 通過 0 / 飛ばした 0)" "$(last_line)" \
  "R2 PRE_PUSH_REQUIRE_ALL_CASES=1 で skip の行を出した検査は、最後の行で失敗に数える"
report "判定表" "$(breakdown 失敗した検査)" "R3 PRE_PUSH_REQUIRE_ALL_CASES=1 で skip の行を出した検査の名前が、失敗の内訳に出る"
report yes "$(grep -qxF 'pre-push: 判定表 は飛ばしたケースが 1 件あるため、PRE_PUSH_REQUIRE_ALL_CASES=1 では失敗に数えます' "$work/out" && echo yes || echo no)" \
  "R6 PRE_PUSH_REQUIRE_ALL_CASES=1 で skip の行を出した検査は、飛ばしたケースの件数と失敗に数える理由を言う"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_skip_on_stderr'
report 1 "$(status)" "R4 PRE_PUSH_REQUIRE_ALL_CASES=1 なら、標準エラーに出た skip の行も数えて exit 1"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_skip_without_newline'
report 1 "$(status)" "R5 PRE_PUSH_REQUIRE_ALL_CASES=1 なら、末尾に改行の無い skip の行も数えて exit 1"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_bare_skip_and_tab_skip'
report yes "$(grep -qxF 'pre-push: 判定表 は飛ばしたケースが 2 件あるため、PRE_PUSH_REQUIRE_ALL_CASES=1 では失敗に数えます' "$work/out" && echo yes || echo no)" \
  "R8 PRE_PUSH_REQUIRE_ALL_CASES=1 なら、skip だけの行と、skip の後ろがタブの行も数える"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_two_skipped_cases'
report yes "$(grep -qxF 'pre-push: 判定表 は飛ばしたケースが 2 件あるため、PRE_PUSH_REQUIRE_ALL_CASES=1 では失敗に数えます' "$work/out" && echo yes || echo no)" \
  "P1 PRE_PUSH_REQUIRE_ALL_CASES=1 なら、report_skipped_cases に 2 つのケース名を渡して出した行を 2 件と数える"

tally 'run_check "判定表" stub_skip_then_pass'
report "0|pre-push: 結果 すべて通過(失敗 0 / 通過 1 / 飛ばした 0)" "$(status)|$(last_line)" \
  "C1 PRE_PUSH_REQUIRE_ALL_CASES が無ければ、skip の行を出した検査も通過に数える"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=0; run_check "判定表" stub_skip_then_pass'
report 0 "$(status)" "C2 PRE_PUSH_REQUIRE_ALL_CASES が 1 でなければ、skip の行を数えない"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_skip_inside_other_words'
report 0 "$(status)" \
  "C3 PRE_PUSH_REQUIRE_ALL_CASES=1 でも、行の途中の skip・skip に続く語(skip_following_checks・skipped)・行頭に空白のある skip・大文字の SKIP・skip: は数えない"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_literal_lines'
report "$(printf '%s\n' "$literal_lines" | tr '\n' '|')" "$(sed -n '2,5p' "$work/out" | tr '\n' '|')" \
  "C4 PRE_PUSH_REQUIRE_ALL_CASES=1 でも、検査の出力の行は行頭の空白・バックスラッシュ・-n を含めてそのまま残る"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_skip_then_fail'
report "pre-push: 結果 失敗(失敗 1 / 通過 0 / 飛ばした 0)" "$(last_line)" \
  "C5 PRE_PUSH_REQUIRE_ALL_CASES=1 で skip の行を出して落ちた検査は、失敗を 1 つだけ数える"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "型" false'
report "1|型" "$(status)|$(breakdown 失敗した検査)" \
  "C6 PRE_PUSH_REQUIRE_ALL_CASES=1 でも、skip の行を出さずに落ちた検査は失敗に数える"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "型" true'
report "0|pre-push: 結果 すべて通過(失敗 0 / 通過 1 / 飛ばした 0)" "$(status)|$(last_line)" \
  "C7 PRE_PUSH_REQUIRE_ALL_CASES=1 でも、skip の行を出さずに通った検査は通過に数える"

tally 'PRE_PUSH_REQUIRE_ALL=1; run_check "判定表" stub_skip_then_pass'
report "0|pre-push: 結果 すべて通過(失敗 0 / 通過 1 / 飛ばした 0)" "$(status)|$(last_line)" \
  "C8 PRE_PUSH_REQUIRE_ALL=1 だけなら、skip の行を出した検査も通過に数える(手元の push 前手順)"

tally "PRE_PUSH_REQUIRE_ALL_CASES=1; skip_following_checks \"jq が無い\"; run_check \"カナリア\" touch \"$work/ran-while-skipping-cases\"; resume_checks; run_check \"型\" true"
report "no|pre-push: 結果 飛ばした検査があるまま通過(失敗 0 / 通過 1 / 飛ばした 1)" \
  "$([ -f "$work/ran-while-skipping-cases" ] && echo yes || echo no)|$(last_line)" \
  "C10 PRE_PUSH_REQUIRE_ALL_CASES=1 でも、飛ばしている区間の検査は走らせず、飛ばした検査に数える"

tally_inheriting_nocasematch 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_skip_in_mixed_case_with_skipped_case'
report 'pre-push: 判定表 は飛ばしたケースが 1 件あるため、PRE_PUSH_REQUIRE_ALL_CASES=1 では失敗に数えます' \
  "$(sed -n '/^pre-push: 判定表 は/p' "$work/out")" \
  "C11 PRE_PUSH_REQUIRE_ALL_CASES=1 で nocasematch を受け継いでも、大文字の SKIP・Skip は飛ばしたケースに数えない"

tally_inheriting_nocasematch 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "飛ばしの行を出す" stub_skip_then_pass; run_check "大文字の SKIP・Skip を出す" stub_skip_in_mixed_case_then_pass'
report "飛ばしの行を出す|pre-push: 結果 失敗(失敗 1 / 通過 1 / 飛ばした 0)" "$(breakdown 失敗した検査)|$(last_line)" \
  "C12 PRE_PUSH_REQUIRE_ALL_CASES=1 で nocasematch を受け継いでも、大文字の SKIP・Skip だけを出して 0 で終わった検査は通過に数える"

tally_inheriting_nocasematch "shopt -s lastpipe; run_check \"判定表\" stub_failed_case_then_pass; shopt -q nocasematch && touch \"$work/nocasematch-kept-after-failed-case\"; run_check \"型\" true; shopt -q nocasematch && touch \"$work/nocasematch-kept-after-pass\""
report "yes|yes" \
  "$([ -f "$work/nocasematch-kept-after-failed-case" ] && echo yes || echo no)|$([ -f "$work/nocasematch-kept-after-pass" ] && echo yes || echo no)" \
  "S1 bash が nocasematch を受け継ぎ lastpipe を立てていても、run_check は呼んだシェルの nocasematch を外さない(中継が 1 を返しても 0 を返しても)"

tally_inheriting_nocasematch "PRE_PUSH_REQUIRE_ALL_CASES=1; shopt -s lastpipe; run_check \"判定表\" stub_skip_then_pass; shopt -q nocasematch && touch \"$work/nocasematch-kept-after-skipped-case\"; run_check \"型\" true; shopt -q nocasematch && touch \"$work/nocasematch-kept-after-pass-requiring-all-cases\""
report "yes|yes" \
  "$([ -f "$work/nocasematch-kept-after-skipped-case" ] && echo yes || echo no)|$([ -f "$work/nocasematch-kept-after-pass-requiring-all-cases" ] && echo yes || echo no)" \
  "S2 PRE_PUSH_REQUIRE_ALL_CASES=1 で最後の段が飛ばしたケースの中継になっても、run_check は呼んだシェルの nocasematch を外さない(中継が 1 を返しても 0 を返しても)"

tally 'run_check "判定表" stub_failed_case_then_pass'
report 1 "$(status)" "N1 PRE_PUSH_REQUIRE_ALL_CASES が無くても、0 で終わった検査の出力に行頭が NG の行があれば exit 1"
report "pre-push: 結果 失敗(失敗 1 / 通過 0 / 飛ばした 0)" "$(last_line)" \
  "N2 PRE_PUSH_REQUIRE_ALL_CASES が無くても、NG の行を出して 0 で終わった検査は、最後の行で失敗に数える"
report "判定表" "$(breakdown 失敗した検査)" "N3 NG の行を出して 0 で終わった検査の名前が、失敗の内訳に出る"
report yes "$(grep -qxF 'pre-push: 判定表 は行頭が NG の行が 1 件あるため、終了コードによらず失敗に数えます' "$work/out" && echo yes || echo no)" \
  "N4 NG の行を出して 0 で終わった検査は、NG の行の件数と失敗に数える理由を言う"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_failed_case_then_pass'
report 1 "$(status)" "N5 PRE_PUSH_REQUIRE_ALL_CASES=1 でも、0 で終わった検査の出力に行頭が NG の行があれば exit 1"

tally 'run_check "判定表" stub_failed_case_on_stderr'
report 1 "$(status)" "N6 標準エラーに出た NG の行も数えて exit 1"

tally 'run_check "判定表" stub_failed_case_without_newline'
report 1 "$(status)" "N7 末尾に改行の無い NG の行も数えて exit 1"

tally 'run_check "判定表" stub_bare_ng_and_tab_ng'
report yes "$(grep -qxF 'pre-push: 判定表 は行頭が NG の行が 2 件あるため、終了コードによらず失敗に数えます' "$work/out" && echo yes || echo no)" \
  "N8 NG だけの行と、NG の後ろがタブの行も数える"

tally 'run_check "判定表" stub_ng_inside_other_words'
report yes "$(grep -qxF 'pre-push: 判定表 は行頭が NG の行が 1 件あるため、終了コードによらず失敗に数えます' "$work/out" && echo yes || echo no)" \
  "N9 行の途中の NG・ok の行の中の NG・NG に続く語(NGINX)・NG:・行頭に空白のある NG・小文字の ng は数えない"

tally 'run_check "判定表" stub_failed_case_then_fail'
report "pre-push: 結果 失敗(失敗 1 / 通過 0 / 飛ばした 0)" "$(last_line)" \
  "N10 NG の行を出して落ちた検査は、失敗を 1 つだけ数える"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "判定表" stub_skip_and_failed_case'
report "pre-push: 結果 失敗(失敗 1 / 通過 0 / 飛ばした 0)" "$(last_line)" \
  "N11 PRE_PUSH_REQUIRE_ALL_CASES=1 で skip の行と NG の行を出して 0 で終わった検査は、失敗を 1 つだけ数える"

tally 'run_check "判定表" stub_literal_lines_with_failed_case'
report "$(printf '%s\n' "$literal_lines_with_failed_case" | tr '\n' '|')" "$(sed -n '2,5p' "$work/out" | tr '\n' '|')" \
  "N12 PRE_PUSH_REQUIRE_ALL_CASES が無くても、検査の出力の行は行頭の空白・バックスラッシュ・-n・NG の行を含めてそのまま残る"

tally 'PRE_PUSH_REQUIRE_ALL=1; run_check "判定表" stub_failed_case_then_pass'
report 1 "$(status)" \
  "N13 PRE_PUSH_REQUIRE_ALL=1 だけでも、0 で終わった検査の出力に行頭が NG の行があれば exit 1(手元の push 前手順)"

tally_inheriting_nocasematch 'run_check "判定表" stub_ng_inside_other_words'
report 'pre-push: 判定表 は行頭が NG の行が 1 件あるため、終了コードによらず失敗に数えます' \
  "$(sed -n '/^pre-push: 判定表 は/p' "$work/out")" \
  "N14 nocasematch を受け継いでも、N9 の数えない綴り(小文字の ng など)は数えない"

tally_inheriting_nocasematch 'run_check "NG を出す" stub_failed_case_then_pass; run_check "小文字を含む ng・Ng を出す" stub_ng_in_mixed_case_then_pass'
report "NG を出す|pre-push: 結果 失敗(失敗 1 / 通過 1 / 飛ばした 0)" "$(breakdown 失敗した検査)|$(last_line)" \
  "N15 nocasematch を受け継いでも、ng・Ng だけを出して 0 で終わった検査は通過に数える"

tally 'run_check "テスト" stub_failed_test_then_pass'
report 1 "$(status)" "F1 PRE_PUSH_REQUIRE_ALL_CASES が無くても、0 で終わった検査の出力に行頭が FAIL の行があれば exit 1"
report "pre-push: 結果 失敗(失敗 1 / 通過 0 / 飛ばした 0)" "$(last_line)" \
  "F2 PRE_PUSH_REQUIRE_ALL_CASES が無くても、FAIL の行を出して 0 で終わった検査は、最後の行で失敗に数える"
report "テスト" "$(breakdown 失敗した検査)" "F3 FAIL の行を出して 0 で終わった検査の名前が、失敗の内訳に出る"
report yes "$(grep -qxF "$failed_test_message" "$work/out" && echo yes || echo no)" \
  "F4 FAIL の行を出して 0 で終わった検査は、FAIL の行の件数と失敗に数える理由を言う"

tally 'PRE_PUSH_REQUIRE_ALL_CASES=1; run_check "テスト" stub_failed_test_then_pass'
report 1 "$(status)" "F5 PRE_PUSH_REQUIRE_ALL_CASES=1 でも、0 で終わった検査の出力に行頭が FAIL の行があれば exit 1"

tally 'run_check "テスト" stub_failed_test_on_stderr'
report 1 "$(status)" "F6 標準エラーに出た FAIL の行も数えて exit 1"

tally 'run_check "テスト" stub_failed_test_without_newline'
report 1 "$(status)" "F7 末尾に改行の無い FAIL の行も数えて exit 1"

tally 'run_check "テスト" stub_bare_fail_and_tab_fail'
report yes "$(grep -qxF 'pre-push: テスト は行頭が FAIL の行が 2 件あるため、終了コードによらず失敗に数えます' "$work/out" && echo yes || echo no)" \
  "F8 FAIL だけの行と、FAIL の後ろがタブの行も数える"

tally 'run_check "テスト" stub_fail_inside_other_words'
report yes "$(grep -qxF 'pre-push: テスト は行頭が FAIL の行が 4 件あるため、終了コードによらず失敗に数えます' "$work/out" && echo yes || echo no)" \
  "F9 行頭の FAIL で始まる行(FAIL の後ろが空白と日本語の行・FAILED・FAIL: を含む 4 件)は数え、行の途中の FAIL・ok の行の中の FAIL・行頭に空白のある FAIL・小文字の fail は数えない"

tally 'run_check "テスト" stub_failed_test_then_fail'
report "pre-push: 結果 失敗(失敗 1 / 通過 0 / 飛ばした 0)" "$(last_line)" \
  "F10 FAIL の行を出して落ちた検査は、失敗を 1 つだけ数える"

tally 'run_check "テスト" stub_failed_case_and_failed_test'
report "pre-push: 結果 失敗(失敗 1 / 通過 0 / 飛ばした 0)" "$(last_line)" \
  "F11 NG の行と FAIL の行を出して 0 で終わった検査は、失敗を 1 つだけ数える"
report "yes|yes" \
  "$(grep -qxF 'pre-push: テスト は行頭が NG の行が 1 件あるため、終了コードによらず失敗に数えます' "$work/out" && echo yes || echo no)|$(grep -qxF "$failed_test_message" "$work/out" && echo yes || echo no)" \
  "F12 NG の行と FAIL の行を出して 0 で終わった検査は、NG の行と FAIL の行のそれぞれの件数と失敗に数える理由を言う"

tally 'PRE_PUSH_REQUIRE_ALL=1; run_check "テスト" stub_failed_test_then_pass'
report 1 "$(status)" \
  "F13 PRE_PUSH_REQUIRE_ALL=1 だけでも、0 で終わった検査の出力に行頭が FAIL の行があれば exit 1(手元の push 前手順)"

tally 'run_check "テスト" stub_literal_lines_with_failed_test'
report "$(printf '%s\n' "$literal_lines_with_failed_test" | tr '\n' '|')" "$(sed -n '2,5p' "$work/out" | tr '\n' '|')" \
  "F14 PRE_PUSH_REQUIRE_ALL_CASES が無くても、検査の出力の行は行頭の空白・バックスラッシュ・-n・FAIL の行を含めてそのまま残る"

tally_inheriting_nocasematch 'run_check "テスト" stub_fail_inside_other_words'
report 'pre-push: テスト は行頭が FAIL の行が 4 件あるため、終了コードによらず失敗に数えます' \
  "$(sed -n '/^pre-push: テスト は/p' "$work/out")" \
  "F15 nocasematch を受け継いでも、F9 の数えない綴り(小文字の fail など)は数えず、F9 と同じ 4 件と言う"

tally_inheriting_nocasematch 'run_check "FAIL を出す" stub_failed_test_then_pass; run_check "小文字を含む fail・Fail を出す" stub_fail_in_mixed_case_then_pass'
report "FAIL を出す|pre-push: 結果 失敗(失敗 1 / 通過 1 / 飛ばした 0)|yes" \
  "$(breakdown 失敗した検査)|$(last_line)|$(grep -qxF 'pre-push: FAIL を出す は行頭が FAIL の行が 1 件あるため、終了コードによらず失敗に数えます' "$work/out" && echo yes || echo no)" \
  "F16 nocasematch を受け継いでも、fail・Fail だけを出して 0 で終わった検査は通過に数え、FAIL の行を出した検査はその名前で失敗に数える理由を言う"

tally "set -e; run_check \"テスト\" stub_failed_test_then_pass; touch \"$work/ran-after-failed-test-under-errexit\""
report "yes|no" \
  "$(grep -qxF "$failed_test_message" "$work/out" && echo yes || echo no)|$([ -f "$work/ran-after-failed-test-under-errexit" ] && echo yes || echo no)" \
  "F17 PRE_PUSH_REQUIRE_ALL_CASES が無いとき、set -e を立てて check-tally.sh を読んだ呼び側は、行頭が FAIL の行を出して 0 で終わった検査の run_check で止まる"

tally_inheriting_nocasematch "shopt -s lastpipe; run_check \"テスト\" stub_failed_test_then_pass; shopt -q nocasematch && touch \"$work/nocasematch-kept-after-failed-test\"; run_check \"型\" true; shopt -q nocasematch && touch \"$work/nocasematch-kept-after-pass-following-failed-test\""
report "yes|yes" \
  "$([ -f "$work/nocasematch-kept-after-failed-test" ] && echo yes || echo no)|$([ -f "$work/nocasematch-kept-after-pass-following-failed-test" ] && echo yes || echo no)" \
  "S3 bash が nocasematch を受け継ぎ lastpipe を立てていても、FAIL の行を出した検査の後で、run_check は呼んだシェルの nocasematch を外さない(中継が 1 を返しても 0 を返しても)"

# pre-push の終了コードは最後の文の終了コードなので、`finish_checks` の後ろに文があると
# 集計が失敗を返しても push が通る。上のケースは lib だけを見るので、ここで配線を見る。
report "finish_checks" "$(last_statement "$here/../pre-push")" "pre-push の最後の文が finish_checks で、その終了コードがフックの終了コードになる"

# 判定表の最後の文は cases-report-cases.sh が集めて確かめるが、集める側は自分自身の最後の文と
# 集める呼び出しを守れないので、その 2 つはここで見る。
cases_report_cases="$here/../../../.claude/hooks/lib/cases-report-cases.sh"
report_exits_with_cases_failed "$cases_report_cases" ".claude/hooks/lib/cases-report-cases.sh"
report yes "$(grep -qxF 'report_tables_exit_with_cases_failed "$repo_root"' "$cases_report_cases" && echo yes || echo no)" \
  "cases-report-cases.sh が、本物のリポジトリのルートで判定表の最後の文を確かめている"

# 判定表が共有の lib を読む行は table-sourcing-cases.sh が照らすが、照らす側は本物のルートでの呼び出しを
# 自分では守れないので、ここで見る。
table_sourcing_cases="$here/../../../.claude/hooks/lib/table-sourcing-cases.sh"
report yes "$(grep -qxF 'report_tables_fail_when_cases_lib_unreadable "$repo_root"' "$table_sourcing_cases" && echo yes || echo no)" \
  "table-sourcing-cases.sh が、本物のリポジトリのルートで判定表が共有の lib を読む行を照らしている"

# self-location-cd-cases.sh が、本物のルートで自分の置き場を素の cd で解決する行を照らす関数を呼んでいるか。
self_location_cd_cases="$here/self-location-cd-cases.sh"
report yes "$(grep -qE '^report_bare_cd_self_location "\$repo_root"([[:space:]]|$)' "$self_location_cd_cases" && echo yes || echo no)" \
  "self-location-cd-cases.sh が、本物のリポジトリのルートで自分の置き場を素の cd で解決する行を照らしている"

# 同じ判定表が、本物のルートで自分の置き場の行の終わり方を照らす関数を呼んでいるか。
report yes "$(grep -qE '^report_misended_self_location "\$repo_root"([[:space:]]|$)' "$self_location_cd_cases" && echo yes || echo no)" \
  "self-location-cd-cases.sh が、本物のリポジトリのルートで自分の置き場の行の終わり方を照らしている"

# skipped-case-lines-cases.sh が、本物のルートで飛ばしたケースの行の綴りを照らす関数を呼び、pre-push がそれを run_check で
# 走らせているか。
skipped_case_lines_cases="$here/skipped-case-lines-cases.sh"
report "yes|yes" \
  "$(grep -qE '^report_stray_skip_lines "\$repo_root"([[:space:]]|$)' "$skipped_case_lines_cases" && echo yes || echo no)|$(grep -qE '^run_check "[^"]+" bash harness/githooks/lib/skipped-case-lines-cases\.sh$' "$here/../pre-push" && echo yes || echo no)" \
  "W1 skipped-case-lines-cases.sh が本物のリポジトリのルートで飛ばしたケースの行の綴りを照らし、pre-push がそれを run_check で走らせている"

# pre-push が、discord-notify の send-test.sh を run_check で走らせているか。テストのスクリプト(`*-test.sh`)が pre-push から走るかを
# まとめて照らす検査が無いので、ここで名指しにする。
report yes "$(grep -qE '^run_check "[^"]+" bash \.claude/skills/discord-notify/send-test\.sh$' "$here/../pre-push" && echo yes || echo no)" \
  "W2 pre-push が、discord-notify の send-test.sh を run_check で走らせている"

# failed-test-lines-cases.sh が、本物のルートでテストのスクリプトの食い違ったケースの行の出し方を照らす関数を呼び、pre-push が
# それを run_check で走らせているか。
failed_test_lines_cases="$here/failed-test-lines-cases.sh"
report "yes|yes" \
  "$(grep -qE '^report_lines_bypassing_failed_test_line "\$repo_root"([[:space:]]|$)' "$failed_test_lines_cases" && echo yes || echo no)|$(grep -qE '^run_check "[^"]+" bash harness/githooks/lib/failed-test-lines-cases\.sh$' "$here/../pre-push" && echo yes || echo no)" \
  "W3 failed-test-lines-cases.sh が本物のリポジトリのルートでテストのスクリプトの食い違ったケースの行の出し方を照らし、pre-push がそれを run_check で走らせている"

# checkout-root-cases.sh が、本物のルートでチェックアウトの根を求める行の読み方(V)・止まり方(S)と、拾わない候補(C)を照らす
# 関数を呼び、pre-push がそれを run_check で走らせているか。
checkout_root_cases="$here/checkout-root-cases.sh"
report "yes|yes|yes|yes" \
  "$(grep -qE '^report_checkout_root_lines "\$repo_root" V$' "$checkout_root_cases" && echo yes || echo no)|$(grep -qE '^report_checkout_root_lines "\$repo_root" S$' "$checkout_root_cases" && echo yes || echo no)|$(grep -qE '^report_unchecked_root_candidates "\$repo_root"$' "$checkout_root_cases" && echo yes || echo no)|$(grep -qE '^run_check "[^"]+" bash harness/githooks/lib/checkout-root-cases\.sh$' "$here/../pre-push" && echo yes || echo no)" \
  "W4 checkout-root-cases.sh が本物のリポジトリのルートでチェックアウトの根を求める行の読み方・止まり方と拾わない候補を照らし、pre-push がそれを run_check で走らせている"

# rust.yml のジョブ `harness` で `bash harness/githooks/pre-push` を走らせるステップのうち、`env:` に
# `PRE_PUSH_REQUIRE_ALL: "1"` と `PRE_PUSH_REQUIRE_ALL_CASES: "1"` を並べて持つものの数を出す。
#
# $1 ワークフローのファイル
prepush_steps_requiring_all_cases_of() {
  awk '
    function close_step(   requires_both) {
      requires_both = runs_prepush && requires_all && requires_all_cases
      if (requires_both) found++
      runs_prepush = 0; requires_all = 0; requires_all_cases = 0; in_env = 0
    }
    function read_step_key(text) {
      in_env = text ~ /^env:[ ]*$/
      if (text ~ /^run:[ ]+bash harness\/githooks\/pre-push[ ]*$/) runs_prepush = 1
    }
    /^  [^ #]/ { close_step(); in_harness = $0 ~ /^  harness:[ ]*$/; next }
    /^    [^ ]/ { close_step(); next }
    !in_harness { next }
    /^      - / { close_step(); read_step_key(substr($0, 9)); next }
    /^        [A-Za-z_-]+:/ { read_step_key(substr($0, 9)); next }
    in_env && /^          PRE_PUSH_REQUIRE_ALL: "1"[ ]*$/ { requires_all = 1 }
    in_env && /^          PRE_PUSH_REQUIRE_ALL_CASES: "1"[ ]*$/ { requires_all_cases = 1 }
    END { close_step(); print found + 0 }
  ' "$1"
}

# skip の行を失敗に数えるのは run_check が変数を読んだときだけなので、CI が変数を渡しているかをここで見る。
workflows_dir="$here/../../../.github/workflows"
report 1 "$(prepush_steps_requiring_all_cases_of "$workflows_dir/rust.yml")" \
  "R7 rust.yml の harness ジョブで pre-push を走らせるステップの env: に、PRE_PUSH_REQUIRE_ALL と並んで PRE_PUSH_REQUIRE_ALL_CASES がある"

# Red のコミットの pre-push は、結果の行の「失敗 N」を Red で落ちたと数えるので、skip の行を失敗に数えさせない。
check_red_commits="$here/../../../.github/scripts/check-red-commits.sh"
report "0|0" \
  "$(selected_line_count_of -F PRE_PUSH_REQUIRE_ALL_CASES "$workflows_dir/red-commits.yml")|$(selected_line_count_of -F PRE_PUSH_REQUIRE_ALL_CASES "$check_red_commits")" \
  "C9 red-commits.yml と check-red-commits.sh は PRE_PUSH_REQUIRE_ALL_CASES を渡さない"

exit "$cases_failed"
