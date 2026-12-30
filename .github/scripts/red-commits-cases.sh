#!/usr/bin/env bash
#
# `red-commits.sh`(PR の範囲から Red の印のコミットを拾う)と `check-red-commits.sh`(PR の Red の
# コミットが変えた検査が、Red で落ち、PR の先端で通ることを確かめる)の判定表。使い捨てのリポジトリに
# コミットを積んで走らせ、拾ったコミットの件名・終了コード・拾い方と確かめ方の標準エラーの理由の行・最後の行の見出し・
# 偽の pre-push が残したログを照らす。
#
# 拾い方が 2 で終わることを照らすケースは拾い方の標準エラーに、C10・C16 は確かめ方の標準エラーに、ケースごとの理由の行
# (L9・L15・C10・C16 は使い方の節の 2 行目)の全体に当たる行があるかを照らす(`cases-allowlist.sh` の `line_presence_of`)。
#
# 使い方: bash .github/scripts/red-commits-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# C17・C18 は、確かめ方の要約(`check_summary_of`)を出すときだけ、空白で区切った引数の並びに `-c` を含むなら落ち、それ以外は
# 本物の grep に渡す偽の grep を置いたディレクトリを PATH の先頭に足す。C17 は標準出力へ何も出さずに落ちる偽物
# (`cases-fixtures.sh` の `failing_program_path_prefix`)、C18 は `0` を出して落ちる偽物(`zero_count_failing_program_path_prefix`)。
#
# C21 は、空白で区切った引数の並びに `--local-env-vars` を含むなら、`GIT_INDEX_FILE` の 1 行を出してから 2 で落ち、それ以外は本物の
# git に渡す偽の git(`cases-fixtures.sh` の `failing_program_path_prefix_in`)を置いたディレクトリを PATH の先頭に足し、`GIT_DIR` に
# C14 と同じ形の別のリポジトリ(`main` と `pr` を持ち、Red の印が無い)の `.git` を入れて、確かめ方を走らせる。
# C22 は、C21 と同じ偽の git を PATH の先頭に足し、`git rev-parse --local-env-vars` が挙げる変数を 1 つも渡さずに確かめ方を走らせる。
# C30 は、空白で区切った引数の並びに `diff-tree` を含むなら標準出力へ何も出さずに落ち、それ以外は本物の git に渡す偽の git
# (`failing_program_path_prefix`)を置いたディレクトリを PATH の先頭に足して、確かめ方を走らせる。
# C44 は、C17 と同じ形の、引数の並びに `-vxFf` を含むなら落ちる偽の grep の下で、確かめ方を走らせる。
#
# 偽の git を置いたディレクトリを PATH の先頭に足して拾い方を走らせるケースの、偽の git は次のとおり。どれも、空白で区切った
# 引数の並びに次の綴りを含まなければ、本物の git に渡す。
# - L21: `log` を含むなら、pr の完全なハッシュの 1 行を出してから 2 で落ちる(`cases-fixtures.sh` の
#   `failing_program_path_prefix_in`)
# - L22: `--is-shallow-repository` を含むなら、`--is-shallow-repository` を出して 0 で終わる。`git rev-parse` は知らない
#   オプションをそのまま出して 0 で終わるので、`--is-shallow-repository` を知らない git と同じ答えになる
# - L23: `--is-shallow-repository` を含むなら、`false` の 1 行を出してから 2 で落ちる(`failing_program_path_prefix_in`)
#
# L24 は、偽の awk を置いたディレクトリを PATH の先頭に足して拾い方を走らせる。偽の awk は標準入力を読み切り、その中に Red の
# コミットの完全なハッシュがあれば、そのハッシュの 1 行を出してから 1 で落ち、無ければ読んだ中身を本物の awk に渡す。引数でなく中身で
# 選ぶのは、拾い方を包むスクリプトが同じ PATH の下で使う awk を落とさないため。Red の上にもう 1 つコミットを積むので、範囲の
# 両端のハッシュだけを持つ理由の行を読む awk は落ちない。L25 は、拾い方の標準出力を、読み取り専用で開いて書き込みが失敗する
# `/dev/null` の記述子にする。
#
# C38 は、L24 のリポジトリの先端にもう 1 つ Red を積み、L24 の偽の awk を置いたディレクトリを PATH の先頭に足して確かめ方を
# 走らせる。偽の awk は L24 の Red の完全なハッシュで落ちるかを選ぶので、そのコミットを持つ L24 のリポジトリを使う。拾い方は
# 2 つの Red のうち 1 つ目だけを出して 2 で終わる。
#
# L26 は、拾い方の標準エラーの全体を照らす。
#
# L19・L20・C19・C20 は、受け継いだシェルの状態の下で拾い方・確かめ方を走らせる。L19・C19 は、`lib/usage.sh` を除いた写しの根
# (`place_scripts_without_usage`)で、受け継がない側と `SHELLOPTS=posix` を受け継いだ側のどちらも 127 で終わり、標準エラーの最後の
# 行が写しの `lib/usage.sh` を指すかを照らす(`inherited_posix_summary_of`)。L20 は `true` を出すだけの関数 `git` を export した環境、
# C20 は `SHELLOPTS=keyword` を足した環境(`pick_summary_of`・`check_summary_of` の `inherited_assignment`)で、L1・C1 と同じ答えに
# なるかを照らす。
#
# 偽の pre-push は `FAKE_PREPUSH_LOG` へ `<目印> <受け取った PRE_PUSH_REQUIRE_ALL>` を 1 行足し、本物の
# `harness/githooks/lib/check-tally.sh` の `run_check` と `finish_checks` で結果行を出す。走らせる検査は、同じコミットに置く
# `harness/fake-cases.sh`。中身に目印が入るので、どのコミットもこの検査を変えたことになる。
# Why: 結果行を写さずに本物で作る。写しだと、`finish_checks` の行の形を変えた差分でもこの表が通り、
# 読む側(`check-red-commits.sh`)が古い形のままでも気づけない。
#
# C23〜C29・C32〜C37・C39〜C42・C45〜C49 は複数の偽の検査を持つリポジトリ(`start_checks_repo_on_main_with_red_pr`。C32・C33・
# C39〜C42・C45〜C49 はその `pr` の先端にコミットを 1 つ足す)で、C31 は本物の `harness/githooks/pre-push` を写したリポジトリで、
# Red の側で走った検査の並びも照らす。C25・C29・C31〜C34・C39〜C42・C45〜C49 は、先端の側で走った検査の並びも照らす。
# C40 は、先端に無い検査の名前まで含めた最後の行の全体が確かめ方の標準出力にあるかも、`line_presence_of` で照らす。
# C31 は `run_check` だけを、検査を走らせずに記録する偽物に替える。
# 本物の pre-push を写せなければ、表を止めずに C31 が NG になる(`red-commits-cases-cases.sh` の写しの木には pre-push が無い)。
set -uo pipefail

scripts_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$scripts_dir/../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"
red_commits_script="$scripts_dir/red-commits.sh"
check_script="$scripts_dir/check-red-commits.sh"
tally_script="$repo_root/harness/githooks/lib/check-tally.sh"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$repo_root/harness/githooks/lib/cases-allowlist.sh" || exit 1

# 外から受け継いだ PRE_PUSH_REQUIRE_ALL を消す。CI が渡し、残すと C6 は何を壊しても通る。
unset PRE_PUSH_REQUIRE_ALL

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT
export FAKE_PREPUSH_LOG="$work/prepush.log"
export FAKE_CHECKS_LOG="$work/checks.log"
pick_stderr="$work/pick.err"
check_stderr="$work/check.err"
check_stdout="$work/check.out"

co_author='Co-Authored-By: cases <cases@example.invalid>'
heading_prefix='Red のコミットの検査: 結果 '

# 使い捨てのリポジトリを `main` で作って cd し、`main` に base のコミットを置いてから `pr` を分ける。
# HEAD は `pr` に置いたまま終わる。
#
# $1 リポジトリの名前(ケースごとに違える)
start_repo() {
  mkdir -p "$work/$1" || exit 1
  git -C "$work/$1" init -q -b main || exit 1
  enter_repo "$work/$1"
  commit_with_prepush base pass base
  git checkout -q -b pr || exit 1
}

# 件名・本文・最後の段落(渡したトレーラと Co-Authored-By)を持つコミットメッセージを出す。
#
# $1 件名
# $2... 最後の段落の、Co-Authored-By より前に置く行
message_of() {
  printf '%s\n\n本文。\n\n' "$1"
  shift
  printf '%s\n' "$@" "$co_author"
}

# 渡したメッセージでコミットする。ステージした変更があればそれも含み、無ければ空のコミットになる。
#
# $1 コミットメッセージ
commit_with_message() {
  git commit -q --allow-empty -F - <<<"$1" || exit 1
}

# 渡した検査を走らせる偽の pre-push の中身を出す。
#
# $1 目印(ログに残す)
# $2 検査を走らせる行(`run_check` の行など。改行で区切る)
fake_prepush_running_of() {
  cat <<EOF
#!/usr/bin/env bash
echo "$1 \${PRE_PUSH_REQUIRE_ALL-}" >>"\$FAKE_PREPUSH_LOG"
source $(printf '%q' "$tally_script")
$2
finish_checks
EOF
}

# `harness/fake-cases.sh` を走らせる偽の pre-push の中身を出す。
#
# $1 目印(ログに残す)
# $2 結果(pass / fail = 検査を走らせる。通るか落ちるかは `fake_check_of` が決める /
#    skip = 飛ばした検査があるだけで、落ちた検査は無い / silent = 検査の行の手前で、結果行を出さずに exit 0)
fake_prepush_of() {
  local checks='run_check "偽の検査" bash harness/fake-cases.sh'
  case "$2" in
    pass | fail) ;;
    skip) checks=$'run_check 通る偽の検査 true\nskip_following_checks 偽の道具が無い\n'"$checks" ;;
    silent) checks=$'exit 0\n'"$checks" ;;
  esac
  fake_prepush_running_of "$1" "$checks"
}

# 偽の検査(`harness/fake-cases.sh`)の中身を出す。
#
# $1 目印(コミットごとに中身を変える)
# $2 結果(fail なら落ち、それ以外なら通る)
fake_check_of() {
  printf '# %s\n' "$1"
  [ "$2" != fail ] || echo 'exit 1'
}

# `harness/githooks/pre-push` と、それが走らせる `harness/fake-cases.sh` を偽物に差し替えてコミットする。
#
# $1 目印(偽の pre-push がログに残し、偽の検査の中身に入る)
# $2 偽の pre-push の結果(`fake_prepush_of` の $2。none なら pre-push を置かない)
# $3 コミットメッセージ
commit_with_prepush() {
  mkdir -p harness/githooks || exit 1
  fake_check_of "$1" "$2" >harness/fake-cases.sh
  if [ "$2" = none ]; then
    rm -f harness/githooks/pre-push
  else
    fake_prepush_of "$1" "$2" >harness/githooks/pre-push
  fi
  git add -A || exit 1
  commit_with_message "$3"
}

# `main` に base、`pr` に Red(`TDD: red`)と先端を積む。HEAD は `main` に戻して終わる。
#
# Why: HEAD を PR の先端と違うコミットに置く。同じだと、作業ツリーを作らずにその場で走らせた先端の結果も
# 正しく見える。
#
# $1 リポジトリの名前
# $2 Red の偽の pre-push の結果(`commit_with_prepush` の $2)
# $3 先端の偽の pre-push の結果
start_repo_on_main_with_red_pr() {
  start_repo "$1"
  commit_with_prepush red "$2" "$(message_of red 'TDD: red')"
  commit_with_prepush head "$3" head
  git checkout -q main || exit 1
}

# 木の目印と落とす検査を書き換え、ステージしていない変更ごとコミットする。
#
# $1 木の目印(偽の検査がログに残す)
# $2 落とす検査(`place_logging_check` の検査が残す `<ファイル名>[ <引数>]`。空なら落とさない)
# $3 コミットメッセージ
commit_with_marker() {
  echo "$1" >harness/marker
  printf '%s\n' "$2" >harness/failing
  git add -A || exit 1
  commit_with_message "$3"
}

# `<木の目印> <ファイル名>[ <引数>]` を `FAKE_CHECKS_LOG` に足し、`harness/failing` に `<ファイル名>[ <引数>]` の行があれば落ちる
# 偽の検査を置く。
#
# $1 置くパス
place_logging_check() {
  mkdir -p "$(dirname "$1")" || exit 1
  cat >"$1" <<'SH' || exit 1
checked="${0##*/}${1:+ $1}"
echo "$(cat harness/marker) $checked" >>"$FAKE_CHECKS_LOG"
! grep -qxF -e "$checked" harness/failing
SH
}

# 複数の偽の検査を持つ `main` に、検査を置いたコミット・Red(`TDD: red`)・先端を持つ `pr` を積む。先端ではどの検査も通る。
# HEAD は `main` に戻して終わる。
#
# $1 リポジトリの名前
# $2 Red で落とす検査(`commit_with_marker` の $2)
# $3 pre-push の最後に足す行(空なら足さない)
# $4... Red が変えるファイル(無ければ作る)
start_checks_repo_on_main_with_red_pr() {
  local repo="$1" failing="$2" extra_checks="$3" path checks
  shift 3
  start_repo "$repo"
  for path in harness/changed-cases.sh harness/changed-cases-cases.sh harness/looped.sh harness/continued.sh harness/joined.sh \
    harness/quoted.sh harness/githooks/lib/rust-checks.sh; do
    place_logging_check "$path"
  done
  checks="$(cat <<'SH'
run_check "fmt" bash harness/githooks/lib/rust-checks.sh fmt
run_check "clippy" bash harness/githooks/lib/rust-checks.sh clippy
run_check "test" bash harness/githooks/lib/rust-checks.sh test
run_check "変える偽の検査" bash harness/changed-cases.sh
run_check "変えない偽の検査" bash harness/changed-cases-cases.sh
for item in x y; do
  run_check "並べる偽の検査(${item})" bash harness/looped.sh "$item"
done
SH
)"
  fake_prepush_running_of checks "$checks"$'\n'"$extra_checks" >harness/githooks/pre-push
  commit_with_marker checks '' checks
  for path in "$@"; do
    mkdir -p "$(dirname "$path")" || exit 1
    echo '# red' >>"$path" || exit 1
  done
  commit_with_marker red "$failing" "$(message_of red 'TDD: red')"
  commit_with_marker head '' head
  git checkout -q main || exit 1
}

# `pr` の先端に、`harness/githooks/pre-push` を sed で書き換えたコミットを足す。どの検査も通る。HEAD は `main` に戻して終わる。
# 書き換わらなければ表ごと止める。
#
# $1 sed のスクリプト
add_head_with_edited_prepush() {
  git checkout -q pr || exit 1
  sed "$1" harness/githooks/pre-push >"$work/edited-pre-push" || exit 1
  ! cmp -s "$work/edited-pre-push" harness/githooks/pre-push || exit 1
  cp "$work/edited-pre-push" harness/githooks/pre-push || exit 1
  commit_with_marker head '' edited-pre-push
  git checkout -q main || exit 1
}

# 拾ったハッシュ 1 行を件名に直す。完全なハッシュでなければ `?<行>`。
#
# $1 拾い方が出した 1 行
subject_of() {
  local full
  full="$(git rev-parse -q --verify "$1^{commit}" 2>/dev/null)"
  if [ "$full" = "$1" ]; then
    git log -1 --format=%s "$1"
    return 0
  fi
  printf '?%s' "$1"
}

# 拾い方を走らせ、`exit=<終了コード> picked=<拾ったコミットの件名を , でつないだもの>` を出す。
# 拾い方の標準エラーは `$pick_stderr` に残す。`inherited_assignment` に `<名前>=<値>` を入れて呼ぶと、拾い方の環境にそれを足す。
#
# $@ `red-commits.sh` へ渡す引数
pick_summary_of() {
  local output status=0 line subjects=()
  output="$(env ${inherited_assignment:+"$inherited_assignment"} bash "$red_commits_script" "$@" 2>"$pick_stderr")" || status=$?
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    subjects+=("$(subject_of "$line")")
  done <<<"$output"
  printf 'exit=%s picked=%s' "$status" "$(IFS=,; printf '%s' "${subjects[*]}")"
}

# 拾い方を走らせ(`pick_summary_of`)、`exit=<終了コード> reason_on_stderr=<理由の行を照らした結果>` を出す。照らした結果は
# `line_presence_of` が出すもの。拾い方の標準エラーは `$pick_stderr` に残す。PATH を足して呼ぶと、理由の行を照らす `grep` と
# `sed` もその PATH から引くので、どちらかの偽物を置いた PATH では呼ばない。
#
# $1   標準エラーに出るはずの理由の行の全体
# $2.. `red-commits.sh` へ渡す引数
undecidable_pick_summary_of() {
  local reason_line="$1" pick_summary
  shift
  pick_summary="$(pick_summary_of "$@")"
  printf '%s reason_on_stderr=%s' "${pick_summary%% *}" "$(line_presence_of "$pick_stderr" "$reason_line")"
}

# 最後の行の見出しを出す。`Red のコミットの検査: 結果 ` を除き、最初の `:` より前だけを残す。
# その形でなければ `?<最後の行>`。
#
# Why: `:` の後ろはハッシュと件数で、ケースごとに変わる。
#
# $1 確かめ方の標準出力
heading_of() {
  local last
  last="$(tail -n 1 <<<"$1")"
  case "$last" in
    "$heading_prefix"*)
      last="${last#"$heading_prefix"}"
      printf '%s' "${last%%:*}"
      ;;
    *) printf '?%s' "$last" ;;
  esac
}

# 偽の pre-push が残した目印を , でつないで出す。
logged_markers() {
  cut -d ' ' -f 1 "$FAKE_PREPUSH_LOG" | paste -sd , -
}

# 偽の pre-push が残した `<目印>=<受け取った PRE_PUSH_REQUIRE_ALL>` を , でつないで出す。
logged_require_all() {
  tr ' ' '=' <"$FAKE_PREPUSH_LOG" | paste -sd , -
}

# 渡した目印の木で走った偽の検査を、走った順に , でつないで出す。
#
# $1 木の目印(`commit_with_marker` の $1)
logged_checks_of() {
  sed -n "s/^$1 //p" "$FAKE_CHECKS_LOG" | paste -sd , -
}

# 確かめ方を走らせ、`exit=<終了コード> heading=<見出し> log=<目印>` を出す。
# 確かめ方の標準出力は `$check_stdout`、標準エラーは `$check_stderr` に残す。`inherited_assignment` に `<名前>=<値>` を入れて呼ぶと、確かめ方の環境にそれを足す。
#
# $@ `check-red-commits.sh` へ渡す引数
check_summary_of() {
  local output status=0
  : >"$FAKE_PREPUSH_LOG"
  : >"$FAKE_CHECKS_LOG"
  output="$(env ${inherited_assignment:+"$inherited_assignment"} bash "$check_script" "$@" 2>"$check_stderr")" || status=$?
  printf '%s\n' "$output" >"$check_stdout"
  printf 'exit=%s heading=%s log=%s' "$status" "$(heading_of "$output")" "$(logged_markers)"
}

# `main` と `pr` で確かめ方を走らせ、`exit=<終了コード> heading=<見出し> red_checks=<Red の木で走った検査>` を出す。
red_checks_summary_of() {
  local summary
  summary="$(check_summary_of main pr)"
  printf '%s red_checks=%s' "${summary% log=*}" "$(logged_checks_of red)"
}

# `red_checks_summary_of` の答えに、` head_checks=<先端の木で走った検査>` を続けて出す。
both_checks_summary_of() {
  printf '%s head_checks=%s' "$(red_checks_summary_of)" "$(logged_checks_of head)"
}

# --- 拾い方(red-commits.sh) ---

start_repo l1
commit_with_message "$(message_of plain)"
commit_with_message "$(message_of red 'TDD: red')"
report "exit=0 picked=red" "$(pick_summary_of main pr)" \
  "L1 Co-Authored-By と同じ最後の段落に TDD: red を持つコミットを拾い、印の無いコミットは拾わない"

start_repo l2
commit_with_message "$(message_of lower 'tdd: red')"
report "exit=0 picked=lower" "$(pick_summary_of main pr)" "L2 キーが小文字の tdd: red でも拾う"

start_repo l3
commit_with_message "$(message_of capital 'TDD: Red')"
commit_with_message "$(message_of control 'TDD: red')"
report "exit=0 picked=control" "$(pick_summary_of main pr)" "L3 値が Red のものは拾わない"

start_repo l4
commit_with_message "$(message_of extra 'TDD: red extra')"
commit_with_message "$(message_of control 'TDD: red')"
report "exit=0 picked=control" "$(pick_summary_of main pr)" "L4 値が red extra のものは拾わない"

start_repo l5
commit_with_message "$(printf 'not-last\n\nTDD: red\n\n%s\n' "$co_author")"
commit_with_message "$(message_of control 'TDD: red')"
report "exit=0 picked=control" "$(pick_summary_of main pr)" "L5 最後の段落でない TDD: red は拾わない"

start_repo l6
commit_with_message 'TDD: red'
commit_with_message "$(message_of control 'TDD: red')"
report "exit=0 picked=control" "$(pick_summary_of main pr)" "L6 件名だけが TDD: red のものは拾わない"

start_repo l7
commit_with_message "$(message_of pr-red 'TDD: red')"
git checkout -q main || exit 1
commit_with_message "$(message_of main-red 'TDD: red')"
report "exit=0 picked=pr-red" "$(pick_summary_of main pr)" \
  "L7 PR が枝分かれした後に main 側で進めた(PR には取り込まない)コミットの印は拾わない"

start_repo l8
commit_with_message "$(message_of pr-red 'TDD: red')"
git checkout -q main || exit 1
commit_with_message "$(message_of main-red 'TDD: red')"
git checkout -q pr && git merge -q --no-edit main || exit 1
report "exit=0 picked=pr-red" "$(pick_summary_of main pr)" \
  "L8 PR が main を取り込んだマージを含んでも、取り込んだ main 側の印は拾わない"

start_repo l9
commit_with_message "$(message_of red 'TDD: red')"
pick_summary="$(pick_summary_of main)"
usage_on_stderr="$(line_presence_of "$pick_stderr" '  bash .github/scripts/red-commits.sh <base> <head>')"
report "exit=2 usage_on_stderr=yes" "${pick_summary%% *} usage_on_stderr=$usage_on_stderr" "L9 引数が 2 つでなければ使い方を出す"

start_repo l10
commit_with_message "$(message_of red 'TDD: red')"
report "exit=2 reason_on_stderr=yes" \
  "$(undecidable_pick_summary_of "red-commits: <head> の 'no-such-revision' をコミットへ解決できない" main no-such-revision)" \
  "L10 範囲を解決できない(存在しない revision)なら止まる"

start_repo l11-source
commit_with_message base2
commit_with_message "$(message_of red 'TDD: red')"
commit_with_message head
git clone -q --depth 2 "file://$work/l11-source" "$work/l11" || exit 1
enter_repo "$work/l11"
report "exit=2 reason_on_stderr=yes" \
  "$(undecidable_pick_summary_of 'red-commits: 浅いクローンでは範囲を辿り切れず Red を取りこぼしうるので止める(全履歴を取ってから走らせる)' HEAD~1 HEAD)" \
  "L11 浅いクローン(git clone --depth 2 file://…)なら、標準エラーに理由を出して止まる"

start_repo l12
commit_with_message "$(message_of two 'TDD: green' 'TDD: red')"
report "exit=0 picked=two" "$(pick_summary_of main pr)" "L12 TDD のトレーラが 2 つあり、片方が red なら拾う"

start_repo l13
commit_with_message "$(message_of folded 'TDD: red' '  extra')"
commit_with_message "$(message_of control 'TDD: red')"
report "exit=0 picked=control" "$(pick_summary_of main pr)" "L13 折り返した TDD: red と継続行は拾わない"

start_repo l14
commit_with_message "$(message_of order 'TDD: red' 'TDD: green')"
report "exit=0 picked=order" "$(pick_summary_of main pr)" "L14 TDD のトレーラが 2 つあり、red が先で後ろが green でも拾う"

start_repo l15
commit_with_message "$(message_of red 'TDD: red')"
pick_summary="$(pick_summary_of main pr extra)"
usage_on_stderr="$(line_presence_of "$pick_stderr" '  bash .github/scripts/red-commits.sh <base> <head>')"
report "exit=2 usage_on_stderr=yes" "${pick_summary%% *} usage_on_stderr=$usage_on_stderr" \
  "L15 引数が 3 つなら、標準エラーに使い方を出して止まる"

start_repo l16
commit_with_message "$(message_of tab $'TDD: green\tred')"
commit_with_message "$(message_of control 'TDD: red')"
report "exit=0 picked=control" "$(pick_summary_of main pr)" "L16 値が green<TAB>red のものは拾わない"

start_repo l17
commit_with_message "$(message_of red 'TDD: red')"
report "exit=2 reason_on_stderr=yes" \
  "$(undecidable_pick_summary_of "red-commits: <head> の '' をコミットへ解決できない" main '')" \
  "L17 head が空なら、HEAD と読まずに標準エラーに理由を出して止まる"

start_repo l18
commit_with_message "$(message_of red 'TDD: red')"
: >'main..unknown' || exit 1
report "exit=2 reason_on_stderr=yes" \
  "$(undecidable_pick_summary_of "red-commits: <head> の 'unknown' をコミットへ解決できない" main unknown)" \
  "L18 存在しない revision は、作業ツリーに同じ名前のパスがあっても、標準エラーに理由を出して止まる"

start_repo l21
commit_with_message "$(message_of red 'TDD: red')"
main_commit="$(git rev-parse main)" || exit 1
pr_commit="$(git rev-parse pr)" || exit 1
failing_log_git_prefix="$(failing_program_path_prefix_in "$work/fakes/l21" "$pr_commit" git log)" || exit 1
report "exit=2 reason_on_stderr=yes" \
  "$(PATH="$failing_log_git_prefix$PATH" undecidable_pick_summary_of "red-commits: $main_commit..$pr_commit のコミットを辿れない" main pr)" \
  "L21 範囲のコミットを git log で辿れなければ、標準エラーに理由を出して止まる"

unreadable_shallow_reason='red-commits: 浅いクローンかを git から読めないので止める(Red を取りこぼしうるかを決められない)'
real_git="$(command -v git)" || exit 1
place_program "$work/fakes/l22/git" <<SH || exit 1
case " \$* " in
  *' --is-shallow-repository '*) echo --is-shallow-repository; exit 0 ;;
esac
exec $(printf '%q' "$real_git") "\$@"
SH
start_repo l22
commit_with_message "$(message_of red 'TDD: red')"
report "exit=2 reason_on_stderr=yes" \
  "$(PATH="$work/fakes/l22:$PATH" undecidable_pick_summary_of "$unreadable_shallow_reason" main pr)" \
  "L22 浅いクローンかの git の答えが true でも false でもなければ、浅いクローンと読まずに、標準エラーに読めない理由を出して止まる"

failing_shallow_git_prefix="$(failing_program_path_prefix_in "$work/fakes/l23" false git --is-shallow-repository)" || exit 1
start_repo l23
commit_with_message "$(message_of red 'TDD: red')"
report "exit=2 reason_on_stderr=yes" \
  "$(PATH="$failing_shallow_git_prefix$PATH" undecidable_pick_summary_of "$unreadable_shallow_reason" main pr)" \
  "L23 浅いクローンかを尋ねた git が落ちたら、false を出していても浅くないと読まずに、標準エラーに読めない理由を出して止まる"

start_repo l24
commit_with_message "$(message_of red 'TDD: red')"
red_commit="$(git rev-parse HEAD)" || exit 1
commit_with_message head
main_commit="$(git rev-parse main)" || exit 1
pr_commit="$(git rev-parse pr)" || exit 1
real_awk="$(command -v awk)" || exit 1
place_program "$work/fakes/l24/awk" <<SH || exit 1
input="\$(cat)"
case "\$input" in
  *$red_commit*) echo $red_commit; exit 1 ;;
esac
printf '%s' "\$input" | $(printf '%q' "$real_awk") "\$@"
SH
report "exit=2 reason_on_stderr=yes" \
  "$(PATH="$work/fakes/l24:$PATH" undecidable_pick_summary_of "red-commits: $main_commit..$pr_commit の Red の印のコミットを出し切れない" main pr)" \
  "L24 Red の印のコミットを選ぶ awk が途中まで出して 1 で落ちたら、拾い終えたとせずに、標準エラーに理由を出して 2 で止まる"

start_repo l25
commit_with_message "$(message_of red 'TDD: red')"
main_commit="$(git rev-parse main)" || exit 1
pr_commit="$(git rev-parse pr)" || exit 1
pick_status=0
bash "$red_commits_script" main pr </dev/null 1<&0 2>"$pick_stderr" || pick_status=$?
reason_on_stderr="$(line_presence_of "$pick_stderr" \
  "red-commits: $main_commit..$pr_commit の Red の印のコミットを出し切れない")"
report "exit=2 reason_on_stderr=yes" "exit=$pick_status reason_on_stderr=$reason_on_stderr" \
  "L25 標準出力へ書けなければ、標準エラーに理由を出して止まる"

start_repo l26
commit_with_message "$(message_of red 'TDD: red')"
pick_summary="$(pick_summary_of main pr)"
stderr_empty=yes
[ ! -s "$pick_stderr" ] || stderr_empty=no
report "exit=0 picked=red stderr_empty=yes" "$pick_summary stderr_empty=$stderr_empty" \
  "L26 Red の印のコミットを拾い終えたら、標準エラーに何も出さずに 0 で終わる"

# --- 確かめ方(check-red-commits.sh) ---

start_repo_on_main_with_red_pr c1 fail pass
report "exit=0 heading=通過(Red で落ち、PR の先端で通った) log=head,red" "$(check_summary_of main pr)" \
  "C1 Red で落ち、先端で通れば通す"

start_repo_on_main_with_red_pr c2 pass pass
report "exit=1 heading=失敗(Red のコミットが変えた検査が、Red で落ちない log=head,red" "$(check_summary_of main pr)" \
  "C2 変えた検査が Red で通れば落とす"

start_repo_on_main_with_red_pr c3 pass fail
report "exit=1 heading=失敗(PR の先端で検査が通らない) log=head" "$(check_summary_of main pr)" \
  "C3 先端が落ちたら落とす(Red は通る偽物にして、先端と Red の順番の取り違えを落とす)"

start_repo c4
commit_with_prepush plain fail plain
commit_with_prepush head pass head
git checkout -q main || exit 1
report "exit=0 heading=通過(Red の印のコミットが無い) log=" "$(check_summary_of main pr)" \
  "C4 Red の印が無ければ、先端を走らせずに通す"

start_repo c5
commit_with_prepush red1 fail "$(message_of red1 'TDD: red')"
commit_with_prepush red2 fail "$(message_of red2 'TDD: red')"
commit_with_prepush head pass head
git checkout -q main || exit 1
report "exit=1 heading=失敗(Red が 2 つ以上ある log=" "$(check_summary_of main pr)" "C5 Red が 2 つ以上なら落とす"

start_repo_on_main_with_red_pr c6 fail pass
check_summary="$(check_summary_of main pr)"
report "exit=0 log=head=1,red=1" "${check_summary%% *} log=$(logged_require_all)" \
  "C6 検査には PRE_PUSH_REQUIRE_ALL=1 を渡す"

start_repo_on_main_with_red_pr c7 pass pass
check_summary="$(check_summary_of main pr)"
report "exit=1 worktrees=1" "${check_summary%% *} worktrees=$(git worktree list | grep -c '')" \
  "C7 Red が通って落としたときも、作業ツリーを残さない"

start_repo_on_main_with_red_pr c8 fail pass
head_before="$(git rev-parse HEAD)"
check_summary="$(check_summary_of main pr)"
head_moved=no
[ "$(git rev-parse HEAD)" = "$head_before" ] || head_moved=yes
report "exit=0 head_moved=no status=" \
  "${check_summary%% *} head_moved=$head_moved status=$(git status --porcelain)" \
  "C8 呼んだ側の HEAD と作業ツリーを変えない"

start_repo_on_main_with_red_pr c9 fail pass
report "exit=2 heading=確かめられない(Red の印のコミットを拾えない) log=" "$(check_summary_of no-such-revision pr)" \
  "C9 拾い方が失敗したら、Red 無しとして通さない"

start_repo_on_main_with_red_pr c10 fail pass
check_summary="$(check_summary_of main)"
usage_on_stderr="$(line_presence_of "$check_stderr" '  bash .github/scripts/check-red-commits.sh <base> <head>')"
report "exit=2 usage_on_stderr=yes log=" "${check_summary%% *} usage_on_stderr=$usage_on_stderr log=$(logged_markers)" \
  "C10 引数が 2 つでなければ使い方を出す"

start_repo_on_main_with_red_pr c11 none pass
report "exit=2 heading=確かめられない(Red のコミットが変えた検査を読めない) log=" "$(check_summary_of main pr)" \
  "C11 Red の木に pre-push が無ければ、先端も走らせずに確かめられないで止まる"

start_repo_on_main_with_red_pr c12 skip pass
report "exit=2 heading=確かめられない(Red のコミットの pre-push の結果を読めない) log=head,red" "$(check_summary_of main pr)" \
  "C12 Red の pre-push が飛ばしただけで落ちたなら通さない"

start_repo_on_main_with_red_pr c13 fail skip
report "exit=2 heading=確かめられない(PR の先端の pre-push の結果を読めない) log=head" "$(check_summary_of main pr)" \
  "C13 先端の pre-push が飛ばしただけで落ちたなら、先端の失敗ではなく「確かめられない」にする"

# GIT_DIR の向け先は main と pr を持ち Red の無いリポジトリにする。漏れを読むと「Red の印が無い」で通ってしまう。
start_repo c14-other
commit_with_message head
start_repo_on_main_with_red_pr c14 fail pass
report "exit=0 heading=通過(Red で落ち、PR の先端で通った) log=head,red" \
  "$(GIT_DIR="$work/c14-other/.git" check_summary_of main pr)" \
  "C14 外から GIT_DIR が渡っても、カレントのリポジトリを確かめる"

start_repo_on_main_with_red_pr c15 fail silent
report "exit=2 heading=確かめられない(PR の先端の pre-push の結果を読めない) log=head" "$(check_summary_of main pr)" \
  "C15 先端の pre-push が結果行を出さずに exit 0 なら、通ったと数えない"

start_repo_on_main_with_red_pr c16 fail pass
check_summary="$(check_summary_of main pr extra)"
usage_on_stderr="$(line_presence_of "$check_stderr" '  bash .github/scripts/check-red-commits.sh <base> <head>')"
report "exit=2 usage_on_stderr=yes log=" "${check_summary%% *} usage_on_stderr=$usage_on_stderr log=$(logged_markers)" \
  "C16 引数が 3 つなら、標準エラーに使い方を出して、pre-push を走らせずに止まる"

failing_count_grep_prefix="$(failing_program_path_prefix "$work" grep -c)" || exit 1
zero_count_failing_grep_prefix="$(zero_count_failing_program_path_prefix "$work" grep -c)" || exit 1

start_repo_on_main_with_red_pr c17 fail pass
report "exit=2 heading=確かめられない(Red のコミットを数えられない) log=" \
  "$(PATH="$failing_count_grep_prefix$PATH" check_summary_of main pr)" \
  "C17 Red が 1 つでも、その件数を数えられなければ、Red が 2 つ以上あるとせず、pre-push を走らせずに確かめられないで止まる"

start_repo_on_main_with_red_pr c18 fail pass
report "exit=2 heading=確かめられない(Red のコミットを数えられない) log=" \
  "$(PATH="$zero_count_failing_grep_prefix$PATH" check_summary_of main pr)" \
  "C18 Red の件数を数えるのに失敗して 0 が出ても、0 件と読まずに、pre-push を走らせずに確かめられないで止まる"

failing_local_env_vars_git_prefix="$(failing_program_path_prefix_in "$work/fakes/c21" GIT_INDEX_FILE git --local-env-vars)" || exit 1

start_repo c21-other
commit_with_message head
start_repo_on_main_with_red_pr c21 fail pass
report "exit=2 heading=確かめられない(消す git の環境変数の一覧を git から読めない) log=" \
  "$(PATH="$failing_local_env_vars_git_prefix$PATH" GIT_DIR="$work/c21-other/.git" check_summary_of main pr)" \
  "C21 消す git の環境変数の一覧を git から読めなければ、受け継いだ GIT_DIR のリポジトリの答えで通さずに、確かめられないで止まる"

start_repo_on_main_with_red_pr c22 fail pass
report "exit=2 heading=確かめられない(消す git の環境変数の一覧を git から読めない) log=" \
  "$(PATH="$failing_local_env_vars_git_prefix$PATH" check_summary_of main pr)" \
  "C22 GIT_DIR などを受け継いでいなくても、消す git の環境変数の一覧を git から読めなければ、確かめられないで止まる"

enter_repo "$work/l24"
commit_with_message "$(message_of red2 'TDD: red')"
report "exit=2 heading=確かめられない(Red の印のコミットを拾えない) log=" \
  "$(PATH="$work/fakes/l24:$PATH" check_summary_of main pr)" \
  "C38 拾い方が 2 つの Red のうち 1 つ目だけを出して失敗したら、Red が 1 つとして確かめずに、確かめられないで止まる"

# --- 受け継いだシェルの状態 ---

usage_missing_stderr="$work/usage-missing.err"

# 根の下に、`.github/scripts` と `.github/scripts/lib` の `*.sh`(`cases-fixtures.sh` の `place_script_copies`)から
# `lib/usage.sh` だけを除いた写しと、`harness/githooks/lib/inherited-shell-state.sh` の写しを、元と同じ根からのパスで置く。
# 置けなければ表ごと止める。
#
# $1 写しの根
place_scripts_without_usage() {
  place_script_copies "$scripts_dir" "$1/.github/scripts" || exit 1
  place_script_copies "$scripts_dir/lib" "$1/.github/scripts/lib" || exit 1
  rm "$1/.github/scripts/lib/usage.sh" || exit 1
  mkdir -p "$1/harness/githooks/lib" || exit 1
  cp "$repo_root/harness/githooks/lib/inherited-shell-state.sh" "$1/harness/githooks/lib/" || exit 1
}

# `place_scripts_without_usage` で置いた根の `.github/scripts` のスクリプトを、`<base> <head>` に `main pr` を渡して走らせ、
# `exit=<終了コード> usage_missing=<yes / no>` を出す。`usage_missing` は、標準エラーの最後の行が写しの `lib/usage.sh` のパスを
# 含むか。
#
# $1 写しの根
# $2 走らせるスクリプトのファイル名
# $3 走らせる環境に足す `<名前>=<値>`(空なら何も足さない)
usage_missing_summary_of() {
  local status=0 usage_missing=no
  env ${3:+"$3"} bash "$1/.github/scripts/$2" main pr >/dev/null 2>"$usage_missing_stderr" || status=$?
  case "$(tail -n 1 "$usage_missing_stderr")" in
    *"$1/.github/scripts/lib/usage.sh"*) usage_missing=yes ;;
  esac
  printf 'exit=%s usage_missing=%s' "$status" "$usage_missing"
}

# `usage_missing_summary_of` を、受け継がない側と `SHELLOPTS=posix` を受け継いだ側で走らせ、
# `受け継がない:<答え> posix:<答え>` を出す。
#
# $1 写しの根
# $2 走らせるスクリプトのファイル名
inherited_posix_summary_of() {
  printf '受け継がない:%s posix:%s' "$(usage_missing_summary_of "$1" "$2" '')" \
    "$(usage_missing_summary_of "$1" "$2" SHELLOPTS=posix)"
}

usage_missing_root="$work/usage-missing-root"
place_scripts_without_usage "$usage_missing_root"
usage_missing_expected='受け継がない:exit=127 usage_missing=yes posix:exit=127 usage_missing=yes'

start_repo l19
report "$usage_missing_expected" "$(inherited_posix_summary_of "$usage_missing_root" red-commits.sh)" \
  "L19 SHELLOPTS=posix を受け継いでも、lib/usage.sh を読み込めない拾い方は受け継がないときと同じ 127 で終わる"

start_repo l20
commit_with_message "$(message_of red 'TDD: red')"
report "exit=0 picked=red" "$(inherited_assignment='BASH_FUNC_git%%=() { echo true; }' pick_summary_of main pr)" \
  "L20 export された関数 git を受け継いでも、拾い方は本物の git で Red の印のコミットを拾う"

start_repo c19
report "$usage_missing_expected" "$(inherited_posix_summary_of "$usage_missing_root" check-red-commits.sh)" \
  "C19 SHELLOPTS=posix を受け継いでも、lib/usage.sh を読み込めない確かめ方は受け継がないときと同じ 127 で終わる"

start_repo_on_main_with_red_pr c20 fail pass
report "exit=0 heading=通過(Red で落ち、PR の先端で通った) log=head,red" \
  "$(inherited_assignment=SHELLOPTS=keyword check_summary_of main pr)" \
  "C20 SHELLOPTS=keyword を受け継いでも、Red で落ちて先端で通れば通す"

# --- Red が変えた検査だけを走らせる ---

passed_heading='exit=0 heading=通過(Red で落ち、PR の先端で通った)'
not_failing_heading='exit=1 heading=失敗(Red のコミットが変えた検査が、Red で落ちない'
folded_check=$'run_check "折り返した偽の検査" bash harness/continued.sh \\\n  extra'
joined_checks='run_check "; でつないだ偽の検査" bash harness/joined.sh; true
run_check "& でつないだ偽の検査" bash harness/joined.sh and && true
run_check "| でつないだ偽の検査" bash harness/joined.sh or || true'
quoted_checks=$'quoted_script=harness/quoted.sh
run_check "二重引用符で囲んだ偽の検査" bash "harness/quoted.sh"
run_check "一重引用符で囲んだ偽の検査" bash \'harness/quoted.sh\' single
run_check "変数で書いた偽の検査" bash $quoted_script variable'

start_checks_repo_on_main_with_red_pr c23 changed-cases.sh '' harness/changed-cases.sh
report "$passed_heading red_checks=changed-cases.sh" "$(red_checks_summary_of)" \
  "C23 変えた検査が Red で落ちれば通し、Red では変えた検査だけを走らせる"

start_checks_repo_on_main_with_red_pr c24 changed-cases-cases.sh '' harness/changed-cases.sh
report "$not_failing_heading red_checks=changed-cases.sh" "$(red_checks_summary_of)" \
  "C24 変えていない検査(名前の頭が変えた検査と同じもの)だけが Red で落ちるなら落とす"

start_checks_repo_on_main_with_red_pr c25 'continued.sh extra' "$folded_check" harness/helper.sh docs/crates/a.md
report "exit=1 heading=失敗(Red のコミットが検査を 1 つも変えていない red_checks= head_checks=" "$(both_checks_summary_of)" \
  "C25 Red が検査を 1 つも変えていなければ(補助と docs/crates/ の下だけを変えた)、1 行で読めない綴りの検査が落ちる木でも、どちらの側も走らせずに落とす"

start_checks_repo_on_main_with_red_pr c26 'rust-checks.sh test' '' crates/a/src/写し.rs
report "$passed_heading red_checks=rust-checks.sh test" "$(red_checks_summary_of)" \
  "C26 Red が crates/ の下(ASCII でない名前のファイル)を変えたら、Red では cargo test の検査だけを走らせる"

start_checks_repo_on_main_with_red_pr c27 'rust-checks.sh clippy' '' crates/a/src/lib.rs
report "$not_failing_heading red_checks=rust-checks.sh test" "$(red_checks_summary_of)" \
  "C27 Red が crates/ の下を変え、clippy だけが落ちるなら落とす"

start_checks_repo_on_main_with_red_pr c28 'looped.sh y' '' harness/looped.sh
report "$passed_heading red_checks=looped.sh x,looped.sh y" "$(red_checks_summary_of)" \
  "C28 for の中の検査を変えたら、その検査を for の回数だけ走らせる"

start_checks_repo_on_main_with_red_pr c29 changed-cases.sh "$folded_check"$'\n'"$joined_checks"$'\n'"$quoted_checks" \
  harness/changed-cases.sh
unreadable_kept_checks='changed-cases.sh,continued.sh extra,joined.sh,joined.sh and,joined.sh or,quoted.sh,quoted.sh single,quoted.sh variable'
report "$passed_heading red_checks=$unreadable_kept_checks head_checks=$unreadable_kept_checks" "$(both_checks_summary_of)" \
  "C29 1 行で読めない綴り(折り返し・; & | を含む行・スクリプトを引用符で囲んだ行・変数で書いた行)の検査は、変えていなくても、Red でも先端でも消さずに走らせる"

failing_diff_tree_git_prefix="$(failing_program_path_prefix "$work" git diff-tree)" || exit 1
start_repo_on_main_with_red_pr c30 fail pass
report "exit=2 heading=確かめられない(Red のコミットが変えた検査を読めない) log=" \
  "$(PATH="$failing_diff_tree_git_prefix$PATH" check_summary_of main pr)" \
  "C30 Red が変えたファイルを git diff-tree で読めなければ、どちらの pre-push も走らせずに確かめられないで止まる"

start_checks_repo_on_main_with_red_pr c32 changed-cases.sh '' harness/changed-cases.sh
git checkout -q pr || exit 1
commit_with_marker head changed-cases-cases.sh failing-head
git checkout -q main || exit 1
report "$passed_heading red_checks=changed-cases.sh head_checks=changed-cases.sh" "$(both_checks_summary_of)" \
  "C32 先端でも Red が変えた検査だけを走らせ、変えていない検査だけが落ちる先端は通す"

start_checks_repo_on_main_with_red_pr c33 changed-cases-cases.sh '' harness/changed-cases.sh
git checkout -q pr || exit 1
echo '# green' >>harness/changed-cases-cases.sh || exit 1
commit_with_marker head '' green
git checkout -q main || exit 1
report "$not_failing_heading red_checks=changed-cases.sh head_checks=changed-cases.sh" "$(both_checks_summary_of)" \
  "C33 Red より後のコミットだけが変えた検査は、Red でも先端でも走らせず、それだけが Red で落ちるなら落とす"

start_checks_repo_on_main_with_red_pr c34 'looped.sh y' '' crates/a/src/lib.rs harness/changed-cases.sh harness/looped.sh
changed_checks='rust-checks.sh test,changed-cases.sh,looped.sh x,looped.sh y'
report "$passed_heading red_checks=$changed_checks head_checks=$changed_checks" "$(both_checks_summary_of)" \
  "C34 Red が crates/ の下と検査 2 本を変え、最後の検査だけが落ちるなら通し、Red でも先端でも変えた検査をすべて走らせる"

start_checks_repo_on_main_with_red_pr c35 $'changed-cases-cases.sh\ncontinued.sh a' \
  'run_check "引数が 2 つの偽の検査" bash harness/continued.sh a b' harness/changed-cases.sh docs/changed-cases-cases.sh
report "$not_failing_heading red_checks=changed-cases.sh" "$(red_checks_summary_of)" \
  "C35 変えていない検査(変えたファイルとファイル名だけが同じもの・引数が 2 つのもの)は Red で走らせず、それだけが落ちるなら落とす"

start_checks_repo_on_main_with_red_pr c36 'rust-checks.sh test' '' crates-notes.md
report "exit=1 heading=失敗(Red のコミットが検査を 1 つも変えていない red_checks=" "$(red_checks_summary_of)" \
  "C36 名前の頭が crates なだけのファイルを変えても、crates/ の下を変えたと数えずに落とす"

start_checks_repo_on_main_with_red_pr c37 $'rust-checks.sh test\nchanged-cases-cases.sh' '' \
  $'docs/part\ncrates/a.md' $'docs/part\nharness/changed-cases-cases.sh'
report "exit=1 heading=失敗(Red のコミットが検査を 1 つも変えていない red_checks=" "$(red_checks_summary_of)" \
  "C37 名前の改行の後ろだけが crates/ の下・変えていない検査のパスに当たるファイルを変えても、検査を変えたと数えずに落とす"

missing_heading='exit=1 heading=失敗(Red のコミットが変えた検査が、PR の先端の pre-push に無い'

start_checks_repo_on_main_with_red_pr c39 changed-cases.sh '' harness/changed-cases.sh
add_head_with_edited_prepush '/ harness\/changed-cases\.sh$/d'
report "$missing_heading red_checks= head_checks=" "$(both_checks_summary_of)" \
  "C39 Red が変えた検査が先端の pre-push に 1 本も無ければ、どちらの側も走らせずに落とす"

start_checks_repo_on_main_with_red_pr c40 changed-cases.sh '' harness/changed-cases.sh harness/looped.sh
add_head_with_edited_prepush '/ harness\/changed-cases\.sh$/d'
checks_summary="$(both_checks_summary_of)"
missing_check_on_stdout="$(line_presence_of "$check_stdout" \
  "${heading_prefix}失敗(Red のコミットが変えた検査が、PR の先端の pre-push に無い: harness/changed-cases.sh)")"
report "$missing_heading red_checks= head_checks= missing_check_on_stdout=yes" \
  "$checks_summary missing_check_on_stdout=$missing_check_on_stdout" \
  "C40 Red が変えた 2 本の検査のうち 1 本が先端の pre-push に無ければ、もう 1 本があっても、どちらの側も走らせずに、無い 1 本だけを挙げて落とす"

start_checks_repo_on_main_with_red_pr c41 'continued.sh a' \
  'run_check "引数のある偽の検査" bash harness/continued.sh a' harness/continued.sh
add_head_with_edited_prepush 's/ harness\/continued\.sh a$/ harness\/continued.sh/'
report "$missing_heading red_checks= head_checks=" "$(both_checks_summary_of)" \
  "C41 Red が変えた検査のスクリプトが先端の pre-push にあっても、引数が違えば、無いとして落とす"

start_checks_repo_on_main_with_red_pr c42 changed-cases.sh '' harness/changed-cases.sh
add_head_with_edited_prepush 's/"変える偽の検査"/"改名した偽の検査"/'
report "$passed_heading red_checks=changed-cases.sh head_checks=changed-cases.sh" "$(both_checks_summary_of)" \
  "C42 Red が変えた検査の名前だけを先端の pre-push で変えても、スクリプトと引数が同じなら通す"

start_repo_on_main_with_red_pr c43 fail none
report "exit=2 heading=確かめられない(PR の先端の pre-push から、Red のコミットが変えた検査を読めない) log=" "$(check_summary_of main pr)" \
  "C43 先端の木に pre-push が無ければ、Red も走らせずに確かめられないで止まる"

failing_missing_check_grep_prefix="$(failing_program_path_prefix_in "$work/fakes/c44" '' grep -vxFf)" || exit 1
start_repo_on_main_with_red_pr c44 fail pass
report "exit=2 heading=確かめられない(Red のコミットが変えた検査が、PR の先端の pre-push にあるかを照らせない) log=" \
  "$(PATH="$failing_missing_check_grep_prefix$PATH" check_summary_of main pr)" \
  "C44 Red が変えた検査が先端の pre-push にあるかを照らす grep が落ちたら、あるとせずに確かめられないで止まる"

start_checks_repo_on_main_with_red_pr c45 'continued.sh extra' "$folded_check" harness/changed-cases.sh
git checkout -q pr || exit 1
commit_with_marker head 'continued.sh extra' failing-head
git checkout -q main || exit 1
report "exit=1 heading=失敗(PR の先端で検査が通らない) red_checks= head_checks=changed-cases.sh,continued.sh extra" \
  "$(both_checks_summary_of)" \
  "C45 1 行で読めない綴りの検査が Red でも先端でも落ちるなら、変えた検査が先端で通っても落とす"

start_checks_repo_on_main_with_red_pr c46 changed-cases.sh '' harness/changed-cases.sh harness/looped.sh
add_head_with_edited_prepush '/ harness\/changed-cases\.sh$/s/^/# /'
report "$missing_heading red_checks= head_checks=" "$(both_checks_summary_of)" \
  "C46 Red が変えた 2 本の検査のうち 1 本の行を先端の pre-push でコメントにしたら、無いとして落とす"

start_checks_repo_on_main_with_red_pr c47 changed-cases.sh '' crates/a/src/lib.rs harness/changed-cases.sh
add_head_with_edited_prepush '/rust-checks\.sh test$/d'
report "$missing_heading red_checks= head_checks=" "$(both_checks_summary_of)" \
  "C47 Red が crates/ の下と検査 1 本を変え、先端の pre-push に cargo test の検査だけが無ければ、fmt と clippy の検査があっても落とす"

start_checks_repo_on_main_with_red_pr c48 changed-cases.sh '' harness/changed-cases.sh
add_head_with_edited_prepush $'s/^run_check .* harness\\/changed-cases\\.sh$/if false; then\\\n&\\\nfi/'
report "exit=2 heading=確かめられない(PR の先端の pre-push の結果を読めない) red_checks= head_checks=" "$(both_checks_summary_of)" \
  "C48 Red が変えた検査の行が先端の pre-push にあっても、if で 1 本も走らなければ、通ったと数えない"

start_checks_repo_on_main_with_red_pr c49 changed-cases.sh '' harness/changed-cases.sh
add_head_with_edited_prepush 's/ harness\/changed-cases-cases\.sh$/ harness\/changed-cases.sh more/'
report "$passed_heading red_checks=changed-cases.sh head_checks=changed-cases.sh,changed-cases.sh more" "$(both_checks_summary_of)" \
  "C49 先端の pre-push から変えていない検査が消え、変えた検査の引数違いの行が増えても、変えた検査の行が残っていれば通す"

start_repo c31
mkdir -p crates/a/src harness/githooks/lib || exit 1
cp "$repo_root/harness/githooks/pre-push" harness/githooks/pre-push
cp "$repo_root/harness/githooks/lib/inherited-shell-state.sh" harness/githooks/lib/ || exit 1
{ printf 'source %q\n' "$tally_script" && cat <<'SH'; } >harness/githooks/lib/check-tally.sh || exit 1
run_check() {
  local marker
  marker="$(cat harness/marker)"
  shift
  echo "$marker $*" >>"$FAKE_CHECKS_LOG"
  if [ "$marker" = red ]; then
    checks_failed=$((checks_failed + 1))
    return 0
  fi
  checks_passed=$((checks_passed + 1))
}
SH
commit_with_marker checks '' checks
echo '// red' >crates/a/src/lib.rs
commit_with_marker red '' "$(message_of red 'TDD: red')"
commit_with_marker head '' head
git checkout -q main || exit 1
cargo_test_check='bash harness/githooks/lib/rust-checks.sh test'
report "$passed_heading red_checks=$cargo_test_check head_checks=$cargo_test_check" "$(both_checks_summary_of)" \
  "C31 本物の pre-push で、Red が crates/ の下だけを変えたら、Red でも先端でも cargo test の検査の 1 本だけを走らせる"

exit "$cases_failed"
