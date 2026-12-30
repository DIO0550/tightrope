#!/usr/bin/env bash
#
# 検出器が受け継いだシェルオプション(`BASHOPTS` と `bash -O`)と `set -o` のオプション(`SHELLOPTS`・`POSIXLY_CORRECT` と
# コマンドラインのオプション)を既定へ戻す行の判定表。検出器を 2 通りで拾い、拾った検出器ごとに、
# 戻す lib(`harness/githooks/lib/inherited-shell-state.sh`)の冒頭の `# 使う側` の一覧(戻す検出器)か、下の表 `excluded_checks`
# (理由を付けて外す)のどちらか 1 つにだけ載ることを求め、戻す検出器が戻す行を持つかを字句で照らし、戻せないときに理由を出して
# exit 2 で終わるかを動かして照らす。
#
# 戻す検出器は、lib の `# 使う側` の一覧の項(`cases-fixtures.sh` の `lib_users_of`。lib と同じディレクトリの項は根からのパスへ
# 補う)。使い方の行で拾うディレクトリは、`lib-users.sh` の表 `checked_libs` の lib の行の照らすディレクトリ(`cases-fixtures.sh` の
# `checked_lib_scan_dirs_of`)。どちらかを読めなければ(lib が無い・一覧が空・表に lib の行が無い)、そのことを NG の行で出す。
#
# 拾い方(どちらかに当たる検出器を、根からのパスで拾う)
# - pre-push の `run_check` の行が `bash harness/githooks/lib/<名前>.sh` か `"$BASH" harness/githooks/lib/<名前>.sh` で走らせる
#   検査(`*-cases.sh` を除く。`cases-fixtures.sh` の `checks_run_by_pre_push_of`)
# - 使い方の行で拾うディレクトリの直下の `*.sh`(`*-cases.sh`・`*-test.sh` を除く)のうち、使い方の行を持つもの(`# 使い方:` に
#   続けて書く形と、`# 使い方:` の次の行に字下げして書く形。拾う形は `cases-fixtures.sh` の `checks_with_usage_line_of`)
# `excluded_checks` に書けるのは拾った検出器だけ。
#
# 戻す行の形(戻す検出器ごとに照らす。空行と `#` で始まる行(字下げしたものも)は読み飛ばし、残りの行を並びとして読む)
# - 置き場の行: `<名前>="$(CDPATH= cd -- "$(dirname ` で始まる最初の行。その前に、字下げしない `set`・`shopt` の行を持たず、ほかに
#   持ってよいのは字下げしない代入の行(`<名前>=` に、空白・`;`・`&`・`|`・`(`・`)`・`<`・`>`・`` ` `` を含まない値と、空白だけが続く行)
#   だけ。関数の定義の行(`<名前>() {`・`function <名前> {`)とその本体の行は、代入の行でない
# - 読む行: 置き場の行の次の行が、字下げに続けて `command` と空白・`.` か `source` と空白が続き `"…/inherited-shell-state.sh"` を
#   読む行
# - 戻す行: 読む行の次の行が、字下げに続けて `reset_inherited_shell_state` と空白・理由の頭(空白・`|`・`;`・`&`・`#` を含まない語)・
#   空白・`||` が続き、その後ろに空白でも `#` でもない字がある行
# 欠けは `<パス>(<欠けた形>)` で出す。欠けた形は、ファイルが無い・置き場の行が無い・置き場の行より前に set・shopt の行がある・
# 置き場の行より前に代入のほかの行がある・読む行が直後に無い・読む行が command で読まない(置き場の行の次の行が、`command` を
# 付けずに `.` か `source` で `"…/inherited-shell-state.sh"` を読む)・戻す行が直後に無い、の最初に当たったもの。
#
# 戻せないときの動き(戻す検出器ごとに動かす): 一時ディレクトリの根に、検出器と、既定を尋ねる bash を起こす綴りを無いパスの bash を
# 起こす綴りへ書き換えた lib の写し(`cases-fixtures.sh` の `place_unstartable_empty_env_bash_copy`)を元と同じ根からのパスで置き、
# 根をカレントにして標準入力を空にし、引数を渡さずに `bash <根からのパス>` で走らせる。答えは
# `終了コード <n>・標準エラー <戻せない理由で終わる / ほか>` で、`戻せない理由で終わる` は、同じ根で写しの lib を読んで検出器の理由の頭
# (ファイル名から `.sh` を除いたもの)を渡して `reset_inherited_shell_state` を呼んだときの標準エラーの最後の行(戻せない理由の行)が
# `<頭>: ` で始まり、検出器の標準エラーがその行で終わること(その前の、起こせなかった bash についての bash の行は、lib を読んだパスの
# 綴りが違うので比べない)。
#
# 戻す前と後の errtrace・functrace(`set -E`・`set -T`): 本物の lib を、表の `bash` のオプションで起こした bash で読み、
# `reset_inherited_shell_state` を呼ぶ前か呼んだ後(表の `前` / `後`)の `$-` に E・T があるかを `E=<yes / no> T=<yes / no>` で出す
# (`trace_options_of`)。lib を読めない・戻せなければ `戻せない`。
#
# ケース
# - L1: 戻す lib の `# 使う側` の一覧から戻す検出器を 1 本以上読み、`lib-users.sh` の表からその lib の照らすディレクトリを読む
# - G0: pre-push の `run_check` の行で 1 本以上、使い方の行で拾うディレクトリごとに 1 本以上を拾う(拾えなかった拾い方と
#   ディレクトリを出す)
# - C:<パス>: 拾った検出器は、戻す検出器と `excluded_checks` のどちらか 1 つにだけ行がある(`cases-fixtures.sh` の
#   `report_listed_once_cases`)
# - T:<パス>・X:<パス>: `excluded_checks` の検出器は、拾った検出器で(`report_picked_rows_cases`)、理由を持つ(`report_reasoned_rows_cases`)
# - G1: 戻す検出器は、すべて戻す行の形を持つ(期待は `欠け無し`。そうでなければ欠けを空白区切りで並べて出す。戻す検出器を読めなければ
#   `戻す検出器を読めない`)
# - U:<パス>: 戻す検出器は、戻せないとき `終了コード 2・標準エラー 戻せない理由で終わる`
# - S1〜S4: `bash -E`・`bash -T`・`bash -ET` で起こした bash は、戻した後は E・T のどちらも持たない(S1・S2 は片方だけ立てる)。
#   S4 は対照で、`bash -ET` で起こした bash は、戻す前は E・T を持つ。既定の `shopt -u extdebug` も E・T を下ろすので、コマンドライン
#   から立てたほかの `set -o` を戻すことは `inherited-shell-state-cases.sh` の A が見る
# - K1〜K13: 対照。一時ディレクトリの根に、偽の pre-push と偽の検出器と、戻せずに理由の行を出して 1 を返す偽の lib を置く。
#   K1 は 2 通りの拾い方(pre-push の `bash`・`"$BASH"`、使い方の行の 2 つの形)で偽の検出器 8 本を拾い、K2〜K8 は戻す行の形を
#   照らして、戻す行の形を持つ `restoring.sh` だけが欠け無しで、ほかは欠けた形ごとの欠けを出し、K9・K10 は戻せないときの動きを
#   動かして、`restoring.sh` は `終了コード 2・標準エラー 戻せない理由で終わる`、戻す行の形を持ちつつ `|| exit 0` で終わる
#   `exits-zero.sh` は `終了コード 0・…` になる。K11〜K13 は K1 で拾わない偽の検出器で戻す行の形を照らし、置き場の行より前に
#   `set` の行を持つ `set-first.sh` と、`command` を付けずに読む `bare-read.sh` と、置き場の行より前に `shopt` の行を持つ
#   `shopt-first.sh` がそれぞれの欠けを出す
# - K14・K15: 対照。K1 で拾わない偽の検出器で戻す行の形を照らし、置き場の行より前に `<名前>() {` の形で関数を定義する
#   `function-first.sh` と、`function <名前> {` の形で定義する `function-keyword-first.sh` が、置き場の行より前に代入のほかの行がある
# - K16〜K19: 対照。K1 で拾わない偽の検出器で戻す行の形を照らし、置き場の行より前に、代入に続けて `;` で関数を定義する行
#   (`a=1;f(){ :;}`)を持つ `chained-first.sh`・値がコマンド置換の代入の行(`x=$(cmd)`)を持つ `substitution-first.sh`・字下げした代入の行
#   (`  x=1`)を持つ `indented-first.sh`・`export` の行(`export x=1`)を持つ `export-first.sh` が、どれも置き場の行より前に代入のほかの
#   行がある
# - W1・W2: パイプの容量を超える並びを、here-string の一時ファイルを書けなくして(`cases-fixtures.sh` の
#   `with_unwritable_here_string`)渡すと、G1 の答え(W1)も G0 の答え(W2)も `照らせない` になる。並びの行はどれも、読めれば欠け・0 本と
#   答えるもの
# - W3・W4: 空の並びを渡すと、G1 の答え(W3)も G0 の答え(W4)も `照らせない` になる
#
# 使い方: bash harness/githooks/lib/check-shell-options-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 戻さない検出器。1 行 `<根からのパス>|<理由>`。理由には、表が前提にする呼び方で答えが変わらないわけと、その呼び方の外で走らせたときの扱いを書く。
excluded_checks="$(cat <<'excluded_checks'
harness/githooks/lib/isolated-clippy.sh|inherited-shell-state.sh を読まない。rust-checks.sh と、disallowed-clippy.sh を読む io-outside-driver.sh・spawn-outside-thread-driver.sh が、どれも戻した後に子として起こすので、受け継いだ関数・FUNCNEST・TMOUT・BASH_ENV・set -o は届かず、シェルオプションは呼ぶ側が戻した既定を受け継ぐ。自分の照合はパスの / と . だけを見る。直接走らせたときは受け継いだものをそのまま使う(TMOUT を受け継ぐと PATH を読めずに 127)
excluded_checks
)"

# 戻す lib の根からのパス。
shell_options_lib=harness/githooks/lib/inherited-shell-state.sh

# 読む行の拡張正規表現。
shell_options_read_pattern='^[[:space:]]*command[[:space:]]+(\.|source)[[:space:]]+"[^"]*/inherited-shell-state\.sh"'

# command を付けずに読む行の拡張正規表現。
bare_read_pattern='^[[:space:]]*(\.|source)[[:space:]]+"[^"]*/inherited-shell-state\.sh"'

# 置き場の行より前に持ってよい代入の行の拡張正規表現。
assignment_pattern='^[A-Za-z_][A-Za-z0-9_]*=[^[:space:];&|()<>`]*[[:space:]]*$'

# 戻す行の拡張正規表現。
restore_pattern='^[[:space:]]*reset_inherited_shell_state[[:space:]]+[^[:space:]|;&#]+[[:space:]]+\|\|[[:space:]]*[^[:space:]#]'

# 戻せないときの動きの期待。
unrestorable_expected='終了コード 2・標準エラー 戻せない理由で終わる'


# 拾う

# 根の pre-push の `run_check` の行が走らせる `harness/githooks/lib` の検査を、根からのパスで 1 行 1 つ出す。pre-push を読めなければ
# 1 を返す。
#
# $1 根
checks_run_by_pre_push_under() {
  local names name
  names="$(checks_run_by_pre_push_of "$1/harness/githooks/pre-push")" || return 1
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    printf 'harness/githooks/lib/%s.sh\n' "$name"
  done <<<"$names"
}

# 根の下の、渡したディレクトリごとの使い方の行を持つ検出器(`checks_with_usage_line_of`)を、根からのパスで 1 行 1 つ出す。
# 読めなければ 1 を返す。
#
# $1   根
# $2.. 使い方の行で拾うディレクトリ(根からのパス)
checks_with_usage_line_under() {
  local root="$1" dir
  shift
  for dir in "$@"; do
    checks_with_usage_line_of "$root" "$dir" || return 1
  done
}

# 拾えた本数の並び(1 行 `<拾い方>|<本数>`)を、どれも 1 本以上なら `どれも1本以上`、そうでなければ 0 本の拾い方を
# `0 本: <拾い方> …` で出す。
# 並びを 1 行も読めなければ `照らせない` を出す。
#
# $1 拾えた本数の並び
picked_count_decision_of() {
  local way count missing=""
  local scanned=0
  while IFS='|' read -r way count; do
    [ -n "$way" ] || continue
    scanned=$((scanned + 1))
    [ "$count" -gt 0 ] || missing="$missing $way"
  done <<<"$1"
  [ "$scanned" -gt 0 ] || { echo 照らせない; return 0; }
  if [ -z "$missing" ]; then
    echo どれも1本以上
    return 0
  fi
  echo "0 本:$missing"
}


# 戻す行の形を照らす

# 検出器の戻す行の形の、最初に当たった欠けた形を出す。欠けが無ければ何も出さない。
#
# $1 検出器のパス
restoration_gap_of() {
  if [ ! -f "$1" ]; then
    echo ファイルが無い
    return 0
  fi
  SHELL_OPTIONS_READ_PATTERN="$shell_options_read_pattern" BARE_READ_PATTERN="$bare_read_pattern" RESTORE_PATTERN="$restore_pattern" \
    ASSIGNMENT_PATTERN="$assignment_pattern" awk '
    /^[[:space:]]*#/ { next }
    /^[[:space:]]*$/ { next }
    stage == 0 {
      if ($0 ~ /^(set|shopt)([[:space:]]|$)/) options_set_before = 1
      else if ($0 ~ /^[A-Za-z_][A-Za-z0-9_]*="\$\(CDPATH= cd -- "\$\(dirname /) {
        stage = 1
        disallowed_before = (options_set_before || non_assignment_before)
      }
      else if ($0 !~ ENVIRON["ASSIGNMENT_PATTERN"]) non_assignment_before = 1
      next
    }
    disallowed_before { exit }
    stage == 1 {
      if ($0 ~ ENVIRON["BARE_READ_PATTERN"]) bare_read = 1
      if ($0 !~ ENVIRON["SHELL_OPTIONS_READ_PATTERN"]) exit
      stage = 2
      next
    }
    stage == 2 {
      if ($0 ~ ENVIRON["RESTORE_PATTERN"]) stage = 3
      exit
    }
    END {
      read_without_command = (stage == 1 && bare_read)
      if (stage == 0) print "置き場の行が無い"
      else if (options_set_before) print "置き場の行より前に set・shopt の行がある"
      else if (non_assignment_before) print "置き場の行より前に代入のほかの行がある"
      else if (read_without_command) print "読む行が command で読まない"
      else if (stage == 1) print "読む行が直後に無い"
      else if (stage == 2) print "戻す行が直後に無い"
    }
  ' "$1"
}

# 根の下の検出器ごとに戻す行の形を照らし、欠けを `<パス>(<欠けた形>)` で 1 行 1 つ出す。
# 検出器を 1 つも読めなければ `照らせない` を出す。
#
# $1 根
# $2 検出器(根からのパス。1 行 1 つ)
restoration_gaps_of() {
  local check gap
  local scanned=0
  while IFS= read -r check; do
    [ -n "$check" ] || continue
    scanned=$((scanned + 1))
    gap="$(restoration_gap_of "$1/$check")" || gap='照らせない'
    [ -z "$gap" ] || printf '%s(%s)\n' "$check" "$gap"
  done <<<"$2"
  [ "$scanned" -gt 0 ] || echo 照らせない
}

# 欠けの並びを、空なら `欠け無し`、そうでなければ空白区切りで 1 行にして出す。
#
# $1 欠け(1 行 1 つ)
gap_decision_of() {
  if [ -z "$1" ]; then
    echo 欠け無し
    return 0
  fi
  printf '%s\n' "$1" | paste -sd ' ' -
}


# 戻せないときの動き

# 根に置いた検出器を、根をカレントにして標準入力を空にし、引数を渡さずに `bash <根からのパス>` で走らせ、
# `終了コード <n>・標準エラー <戻せない理由で終わる / ほか>` を出す(冒頭)。
#
# $1 根
# $2 検出器(根からのパス)
unrestorable_answer_of() {
  local name="${2##*/}" head reason stderr status stderr_answer=ほか ends_with_reason=no
  head="${name%.sh}"
  reason="$(cd "$1" && bash -c '. "$1" || exit 99; reset_inherited_shell_state "$2"' _ "$shell_options_lib" "$head" 2>&1 >/dev/null)"
  reason="${reason##*$'\n'}"
  stderr="$(cd "$1" && bash "$2" </dev/null 2>&1 >/dev/null; status=$?; printf x; exit "$status")"
  status=$?
  stderr="${stderr%x}"
  [[ "$reason" == "$head: "* ]] && [ "$stderr" = "${stderr%"$reason"$'\n'}$reason"$'\n' ] && ends_with_reason=yes
  [ "$ends_with_reason" = yes ] && stderr_answer=戻せない理由で終わる
  printf '終了コード %s・標準エラー %s\n' "$status" "$stderr_answer"
}


# 戻す前と後の set のオプション

# 本物の lib を、渡したオプションで起こした bash で読み、`reset_inherited_shell_state` を呼ぶ前か呼んだ後の `$-` の E・T を
# `E=<yes / no> T=<yes / no>` で出す。lib を読めない・戻せなければ `戻せない`。
#
# $1   `前`(呼ぶ前)か `後`(呼んだ後)
# $2.. bash に渡すオプション(無くてよい)
trace_options_of() {
  local when="$1"
  shift
  bash "$@" -c '
    . "$1" 2>/dev/null || { echo 戻せない; exit 0; }
    if [ "$2" = 後 ]; then
      reset_inherited_shell_state trace 2>/dev/null || { echo 戻せない; exit 0; }
    fi
    errtrace=no
    functrace=no
    [[ "$-" == *E* ]] && errtrace=yes
    [[ "$-" == *T* ]] && functrace=yes
    echo "E=$errtrace T=$functrace"
  ' _ "$repo_root/$shell_options_lib" "$when"
}


# 本物の根

restoring_checks=""
users="$(lib_users_of "$repo_root" "$shell_options_lib" 2>/dev/null)" && restoring_checks="$(sorted_unique_lines_of "$users")"
usage_line_dirs=()
while IFS= read -r dir; do
  [ -n "$dir" ] && usage_line_dirs+=("$dir")
done <<<"$(checked_lib_scan_dirs_of "$here/lib-users.sh" "$shell_options_lib")"
lists_answer=読めた
[ -n "$restoring_checks" ] || lists_answer="$shell_options_lib の # 使う側 の一覧から戻す検出器を読めない"
[ "${#usage_line_dirs[@]}" -gt 0 ] || lists_answer="${lists_answer#読めた} lib-users.sh の表に $shell_options_lib の照らすディレクトリが無い"
report 読めた "$lists_answer" \
  'L1 戻す lib の # 使う側 の一覧から戻す検出器を、lib-users.sh の表からその lib の照らすディレクトリを読む'

run_by_pre_push="$(checks_run_by_pre_push_under "$repo_root")" || {
  echo 'NG   pre-push の run_check の行から検出器を拾えなかった'
  cases_failed=1
}
picked_counts="pre-push|$(sorted_unique_lines_of "$run_by_pre_push" | grep -c .)"
with_usage_line=""
for dir in "${usage_line_dirs[@]}"; do
  in_dir="$(checks_with_usage_line_of "$repo_root" "$dir")" || {
    echo "NG   使い方の行から $dir の検出器を拾えなかった"
    cases_failed=1
  }
  picked_counts="$picked_counts"$'\n'"使い方の行の$dir|$(sorted_unique_lines_of "$in_dir" | grep -c .)"
  with_usage_line="$with_usage_line"$'\n'"$in_dir"
done
[ "${#usage_line_dirs[@]}" -gt 0 ] || picked_counts="$picked_counts"$'\n'"使い方の行|0"
report どれも1本以上 "$(picked_count_decision_of "$picked_counts")" \
  'G0 pre-push の run_check の行と、使い方の行で拾うディレクトリごとの使い方の行から、それぞれ検出器を 1 本以上拾う'

picked="$(sorted_unique_lines_of "$run_by_pre_push" "$with_usage_line")"

report_listed_once_cases "$picked" "$restoring_checks" "$excluded_checks" \
  '拾った検出器は、戻す検出器か外す表のどちらか 1 つにだけ載る' 拾った検出器
report_picked_rows_cases "$picked" "$excluded_checks" '外す表の検出器は、拾った検出器' excluded_checks
report_reasoned_rows_cases "$excluded_checks"

gap_answer=戻す検出器を読めない
[ -z "$restoring_checks" ] || gap_answer="$(gap_decision_of "$(restoration_gaps_of "$repo_root" "$restoring_checks")")"
report 欠け無し "$gap_answer" \
  'G1 戻す検出器は、すべて置き場の行より前に set・shopt の行と代入のほかの行を持たず、置き場の行の次の行で command を付けて inherited-shell-state.sh を読み、その次の行で reset_inherited_shell_state <頭> || を呼ぶ'

unrestorable="$work/unrestorable"
cases_before=$cases_reported
if [ -n "$restoring_checks" ]; then
  place_unstartable_empty_env_bash_copy "$repo_root/$shell_options_lib" "$unrestorable/$shell_options_lib" || exit 1
fi
while IFS= read -r check; do
  [ -n "$check" ] || continue
  answer=写せない
  place_file_under "$unrestorable" "$check" <"$repo_root/$check" && answer="$(unrestorable_answer_of "$unrestorable" "$check")"
  report "$unrestorable_expected" "$answer" \
    "U:$check 戻す検出器は、既定のシェルオプションへ戻せないとき、標準エラーを lib が出す戻せない理由の行で終えて exit 2"
done <<<"$restoring_checks"
report_cases_ran 戻せないときの動き "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r label when options expected sentence; do
  [ -n "$sentence" ] || continue
  report "$expected" "$(trace_options_of "$when" ${options:+"$options"})" "$label $sentence"
done <<'TRACES'
S1|後|-E|E=no T=no|bash -E で起こした bash は、既定のシェルオプションへ戻した後は errtrace も functrace も持たない
S2|後|-T|E=no T=no|bash -T で起こした bash は、既定のシェルオプションへ戻した後は errtrace も functrace も持たない
S3|後|-ET|E=no T=no|bash -ET で起こした bash は、既定のシェルオプションへ戻した後は errtrace も functrace も持たない
S4|前|-ET|E=yes T=yes|対照: bash -ET で起こした bash は、既定のシェルオプションへ戻す前は errtrace と functrace を持つ
TRACES
report_cases_ran TRACES "$cases_before"


# 対照

control="$work/control"
control_lib_name="${shell_options_lib##*/}"
place_file_under "$control" harness/githooks/pre-push <<'SH' || exit 1
run_check "戻す偽の検出器" bash harness/githooks/lib/restoring.sh
run_check "|| の無い偽の検出器" "$BASH" harness/githooks/lib/no-or.sh
run_check "|| exit 0 の偽の検出器" bash harness/githooks/lib/exits-zero.sh
run_check "偽の判定表" bash harness/githooks/lib/fake-cases.sh
SH
place_file_under "$control" "$shell_options_lib" <<'SH' || exit 1
reset_inherited_shell_state() {
  printf '%s: 偽の lib は戻せない\n' "$1" >&2
  return 1
}
SH
place_program "$control/harness/githooks/lib/restoring.sh" <<SH || exit 1
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"

# 次の行で戻す lib を読む
command . "\$here/$control_lib_name"
reset_inherited_shell_state restoring || exit 2
set -uo pipefail
. "\$here/other.sh" || exit 2
SH
place_program "$control/harness/githooks/lib/no-or.sh" <<SH || exit 1
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name"
reset_inherited_shell_state no-or
SH
place_program "$control/harness/githooks/lib/exits-zero.sh" <<SH || exit 1
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name"
reset_inherited_shell_state exits-zero || exit 0
SH
place_program "$control/harness/githooks/lib/unplaced.sh" <<SH || exit 1
# 使い方: bash harness/githooks/lib/unplaced.sh
command . "$control_lib_name"
reset_inherited_shell_state unplaced || exit 2
SH
place_program "$control/harness/githooks/lib/fake-cases.sh" <<'SH' || exit 1
# 使い方: bash harness/githooks/lib/fake-cases.sh
SH
place_program "$control/harness/deps/other-lib-first.sh" <<SH || exit 1
# 使い方: bash harness/deps/other-lib-first.sh <x>
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
. "\$here/other.sh" || exit 2
command . "\$here/../githooks/lib/$control_lib_name"
reset_inherited_shell_state other-lib-first || exit 2
SH
place_program "$control/harness/deps/work-before-read.sh" <<SH || exit 1
# 使い方: harness/deps/work-before-read.sh
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
x=1
command . "\$here/../githooks/lib/$control_lib_name"
reset_inherited_shell_state work-before-read || exit 2
SH
place_program "$control/.github/scripts/commented-restore.sh" <<SH || exit 1
# 使い方:
#   bash .github/scripts/commented-restore.sh <x>
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/../../harness/githooks/lib/$control_lib_name"
# reset_inherited_shell_state commented-restore || exit 2
. "\$here/other.sh" || exit 2
SH
place_program "$control/.github/scripts/work-before-restore.sh" <<SH || exit 1
# 使い方:
#   work-before-restore.sh
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/../../harness/githooks/lib/$control_lib_name"
x=1
reset_inherited_shell_state work-before-restore || exit 2
SH
place_program "$control/harness/githooks/lib/set-first.sh" <<SH || exit 1
set -uo pipefail
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name"
reset_inherited_shell_state set-first || exit 2
SH
place_program "$control/harness/githooks/lib/bare-read.sh" <<SH || exit 1
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
. "\$here/$control_lib_name"
reset_inherited_shell_state bare-read || exit 2
set -uo pipefail
SH
place_program "$control/harness/githooks/lib/shopt-first.sh" <<SH || exit 1
shopt -s nullglob
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name"
reset_inherited_shell_state shopt-first || exit 2
SH
place_program "$control/harness/githooks/lib/function-first.sh" <<SH || exit 1
exit_unavailable() {
  exit 2
}
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name" || exit_unavailable
reset_inherited_shell_state function-first || exit 2
SH
place_program "$control/harness/githooks/lib/function-keyword-first.sh" <<SH || exit 1
function exit_unavailable {
  exit 2
}
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name" || exit_unavailable
reset_inherited_shell_state function-keyword-first || exit 2
SH
place_program "$control/harness/githooks/lib/chained-first.sh" <<SH || exit 1
a=1;f(){ :;}
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name"
reset_inherited_shell_state chained-first || exit 2
SH
place_program "$control/harness/githooks/lib/substitution-first.sh" <<SH || exit 1
x=\$(cmd)
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name"
reset_inherited_shell_state substitution-first || exit 2
SH
place_program "$control/harness/githooks/lib/indented-first.sh" <<SH || exit 1
  x=1
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name"
reset_inherited_shell_state indented-first || exit 2
SH
place_program "$control/harness/githooks/lib/export-first.sh" <<SH || exit 1
export x=1
here="\$(CDPATH= cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"
command . "\$here/$control_lib_name"
reset_inherited_shell_state export-first || exit 2
SH

control_picked="$(sorted_unique_lines_of "$(checks_run_by_pre_push_under "$control")" \
  "$(checks_with_usage_line_under "$control" harness/githooks/lib harness/deps .github/scripts)")"
report '.github/scripts/commented-restore.sh .github/scripts/work-before-restore.sh harness/deps/other-lib-first.sh harness/deps/work-before-read.sh harness/githooks/lib/exits-zero.sh harness/githooks/lib/no-or.sh harness/githooks/lib/restoring.sh harness/githooks/lib/unplaced.sh' \
  "$(printf '%s\n' "$control_picked" | paste -sd ' ' -)" \
  'K1 対照: pre-push の bash・"$BASH" の run_check の行と、使い方の行の 2 つの形(# 使い方: に続けて書く形・次の行に字下げして書く形)で拾い、*-cases.sh は拾わない'

cases_before=$cases_reported
while IFS='|' read -r label check expected sentence; do
  [ -n "$sentence" ] || continue
  gap="$(restoration_gap_of "$control/$check")" || gap='照らせない'
  report "$expected" "${gap:-欠け無し}" "$label 対照: $sentence"
done <<'GAPS'
K2|harness/githooks/lib/restoring.sh|欠け無し|置き場の行・コメント・読む行・戻す行・set の行・別の lib を読む行の順に持つ検出器は、欠け無し
K3|harness/deps/other-lib-first.sh|読む行が直後に無い|置き場の行の次に別の lib を読む検出器は、読む行が直後に無い
K4|.github/scripts/commented-restore.sh|戻す行が直後に無い|戻す行をコメントにした検出器は、戻す行が直後に無い
K5|harness/githooks/lib/no-or.sh|戻す行が直後に無い|戻す行に || が無い検出器は、戻す行が直後に無い
K6|harness/githooks/lib/unplaced.sh|置き場の行が無い|置き場の行を持たない検出器は、置き場の行が無い
K7|harness/deps/work-before-read.sh|読む行が直後に無い|置き場の行と読む行の間に別の処理がある検出器は、読む行が直後に無い
K8|.github/scripts/work-before-restore.sh|戻す行が直後に無い|読む行と戻す行の間に別の処理がある検出器は、戻す行が直後に無い
K11|harness/githooks/lib/set-first.sh|置き場の行より前に set・shopt の行がある|置き場の行より前に set の行を持つ検出器は、置き場の行より前に set・shopt の行がある
K12|harness/githooks/lib/bare-read.sh|読む行が command で読まない|置き場の行の次の行で command を付けずに lib を読む検出器は、読む行が command で読まない
K13|harness/githooks/lib/shopt-first.sh|置き場の行より前に set・shopt の行がある|置き場の行より前に shopt の行を持つ検出器は、置き場の行より前に set・shopt の行がある
K14|harness/githooks/lib/function-first.sh|置き場の行より前に代入のほかの行がある|置き場の行より前に name() { の形で関数を定義する検出器は、置き場の行より前に代入のほかの行がある
K15|harness/githooks/lib/function-keyword-first.sh|置き場の行より前に代入のほかの行がある|置き場の行より前に function name { の形で関数を定義する検出器は、置き場の行より前に代入のほかの行がある
K16|harness/githooks/lib/chained-first.sh|置き場の行より前に代入のほかの行がある|置き場の行より前に、代入に続けて ; で関数を定義する行を持つ検出器は、置き場の行より前に代入のほかの行がある
K17|harness/githooks/lib/substitution-first.sh|置き場の行より前に代入のほかの行がある|置き場の行より前に、値がコマンド置換の代入の行を持つ検出器は、置き場の行より前に代入のほかの行がある
K18|harness/githooks/lib/indented-first.sh|置き場の行より前に代入のほかの行がある|置き場の行より前に、字下げした代入の行を持つ検出器は、置き場の行より前に代入のほかの行がある
K19|harness/githooks/lib/export-first.sh|置き場の行より前に代入のほかの行がある|置き場の行より前に export の行を持つ検出器は、置き場の行より前に代入のほかの行がある
GAPS
report_cases_ran GAPS "$cases_before"

report "$unrestorable_expected" "$(unrestorable_answer_of "$control" harness/githooks/lib/restoring.sh)" \
  'K9 対照: 戻せずに理由の行を出す lib を読む、戻す行の形を持つ検出器は、標準エラーを lib の理由の行で終えて exit 2'
report '終了コード 0・標準エラー 戻せない理由で終わる' "$(unrestorable_answer_of "$control" harness/githooks/lib/exits-zero.sh)" \
  'K10 対照: 戻す行の形を持ちつつ || exit 0 で終わる検出器は、戻せないときに exit 0 で終わり、戻せないときの動きの期待と食い違う'

repeated_checks="$(rows_repeated_past_pipe_capacity_of absent.sh)" || exit 1
report 照らせない \
  "$(gap_decision_of "$(with_unwritable_here_string restoration_gaps_of "$control" "$repeated_checks")")" \
  'W1 戻す検出器の並びを渡す here-string を読めなければ、欠け無しと答えず、照らせないと答える'
repeated_picked_counts="$(rows_repeated_past_pipe_capacity_of 'pre-push|0')" || exit 1
report 照らせない \
  "$(with_unwritable_here_string picked_count_decision_of "$repeated_picked_counts")" \
  'W2 拾えた本数の並びを渡す here-string を読めなければ、どれも1本以上と答えず、照らせないと答える'
report 照らせない "$(gap_decision_of "$(restoration_gaps_of "$control" '')")" \
  'W3 戻す検出器の並びが空なら、欠け無しと答えず、照らせないと答える'
report 照らせない "$(picked_count_decision_of '')" \
  'W4 拾えた本数の並びが空なら、どれも1本以上と答えず、照らせないと答える'

exit "$cases_failed"
