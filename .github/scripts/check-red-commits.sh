#!/usr/bin/env bash
#
# PR の Red のコミット(`red-commits.sh` が拾うもの)が変えた検査が、Red で落ち、PR の先端で通ることを確かめる。
# Red が 2 つ以上なら落とす(rules/tdd.md「Red はコミットに残し、落ちたのを確かめてから Green へ進む」)。
# git は呼んだ側のカレントのリポジトリへ打ち、呼んだ側の HEAD と作業ツリーは変えない。
#
# 使い方:
#   bash .github/scripts/check-red-commits.sh <base> <head>
#
# 引数が 2 つでないとき・一時ディレクトリを作れないとき・読み込む lib を読み込めないとき(127)・既定のシェルオプションへ
# 戻せないとき(2)のほかは、最後の行が `Red のコミットの検査: 結果 ` で始まり、`通過` / `失敗` / `確かめられない` の
# どれかが続く。pre-push の出力は標準エラーへ流す。
# 判定表は `.github/scripts/red-commits-cases.sh` と、EXIT の片付けを見る `.claude/hooks/lib/exit-trap-cases.sh`(K3・K5・K8)。
#
# 終了コード:
#   0 = 通過(Red で落ちて先端で通った・Red の印のコミットが無い)
#   1 = 失敗(Red が 2 つ以上ある・Red が検査を 1 つも変えていない・Red が変えた検査が先端の pre-push に無い・先端で落ちた・
#       Red が変えた検査が Red で落ちなかった)
#   2 = 確かめられない(引数が 2 つでない・消す git の環境変数の一覧を git から読めない・Red を拾えない・
#       Red を数えられない・Red が変えた検査を Red か先端の pre-push から読めない・先端の pre-push にあるかを照らせない・
#       pre-push の結果を読めない・結果の分け方に無い値が出た・一時ディレクトリを作れない・既定のシェルオプションへ戻せない)
#   127 = 読み込む `harness/githooks/lib/inherited-shell-state.sh` / `lib/usage.sh` を読み込めない
#
# 走らせる検査
# - Red と先端のそれぞれで、その木の pre-push の写しから、Red が変えた検査の行だけを残して走らせる。先端の検査の全体は見ない
#   (マージコミットで rust.yml の harness ジョブが見る)
# - 変えた検査は、`run_check "<名前>" bash <スクリプト>[ <引数>]` の 1 行のうち、スクリプトそのものを Red が変えたもの。Red が
#   `crates/` の下を変えたなら `harness/githooks/lib/rust-checks.sh test` の行も入る。スクリプトが読み込むファイルは見ない
# - 漏れの倒れる向き: この形に読めない行(折り返し・`;` `&` `|` を含む行・スクリプトを引用符や変数で書いた行など)は消さずに
#   走らせ、落ちればその側で落ちたと数える。ただし変えた検査には数えないので、読めた行に変えた検査が無ければ、走らせずに失敗になる
# - Red の pre-push からこの形に読めて残した行の `<スクリプト>[ <引数>]` が、1 つでも先端の側のものに無ければ、走らせずに失敗に
#   する。検査の名前は照らさない
# - 見ない形: 先端の pre-push に行はあるが `if` などで走らない検査・この形に読めない行が先端で消えること・行を囲む `for` の
#   回数や、`<スクリプト>[ <引数>]` が同じ行の数が先端で減ること
# - 前提: pre-push の検査は、手前の検査が作ったものに依らない。依る検査を足すと、手前の検査を消した写しでは作られていない
#   だけで落ち、それを Red で落ちたと数える
#
# Why(リポジトリの外に作業ツリーを作る): その場で Red を checkout すると、Red の木にはこのスクリプトが
# 無いことがあり、走っているスクリプトがその木のものに置き換わる。

scripts_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 127
command . "$scripts_dir/../../harness/githooks/lib/inherited-shell-state.sh" || exit 127
reset_inherited_shell_state check-red-commits || exit 2
set -uo pipefail

. "$scripts_dir/lib/usage.sh" || exit 127

[ $# -eq 2 ] || usage

prepush=harness/githooks/pre-push
passed_prefix='pre-push: 結果 すべて通過'
failed_pattern='^pre-push: 結果 失敗\(失敗 [1-9][0-9]* /'

work="$(mktemp -d)" || exit 2
tree="$work/tree"
red_prepush="$work/red-pre-push"
head_prepush="$work/head-pre-push"

# 作業ツリーが残っていれば外し、一時ディレクトリを消す。SIGINT は変えないので、呼ぶ側(EXIT の trap)が無視にしてから呼ぶ。
#
# Why: 作業ツリーの場所を固定にしておく。取り出しは `$(..)` の中で走るので、そこで決めた場所は
# この trap から見えない。
remove_work() {
  [ ! -d "$tree" ] || git worktree remove --force "$tree" >&2
  rm -rf "$work"
}
trap 'trap "" INT; remove_work' EXIT

# 最後の行を出して終わる。
#
# $1 終了コード
# $2 `Red のコミットの検査: 結果 ` に続ける見出し
exit_with_result() {
  echo "Red のコミットの検査: 結果 $2"
  exit "$1"
}

# Why: 外から受け継いだ GIT_DIR などが残ると、カレントではなくそちらのリポジトリを読む。
# linked worktree から push すると、pre-push とその子に GIT_DIR が渡る。
repository_variables="$(git rev-parse --local-env-vars)" ||
  exit_with_result 2 "確かめられない(消す git の環境変数の一覧を git から読めない)"
unset $repository_variables

# pre-push の終了コードと最後の行を、落ちた / 通った / 読めない に分ける。
#
# Why: 終了コードだけでは分けない。`finish_checks`(harness/githooks/lib/check-tally.sh)の戻り値は、落ちた検査が
# 無くても 1 になることがある。pre-push が無ければ 127 になる。
#
# $1 pre-push の終了コード
# $2 pre-push の最後の行
# 出力: `failed` / `passed` / `unreadable`
outcome_of() {
  local status="$1" last="$2" is_failed_run=no is_passed_run=no
  [ "$status" = 1 ] && [[ "$last" =~ $failed_pattern ]] && is_failed_run=yes
  [ "$status" = 0 ] && [[ "$last" == "$passed_prefix"* ]] && is_passed_run=yes
  if [ "$is_failed_run" = yes ]; then
    echo failed
    return 0
  fi
  if [ "$is_passed_run" = yes ]; then
    echo passed
    return 0
  fi
  echo unreadable
}

# コミットの pre-push から、Red が変えた検査の行だけを残した写しと、残した行の `<スクリプト>[ <引数>]` を 1 行ずつ並べた
# `<写し>.checks` を置く(残し方は冒頭「走らせる検査」)。Red が変えたファイルは `$work/changed-files` から読む。
#
# Why(ほかの検査の行を消さずに `:` に替える): `for` の中の行を消すと、中身が空になって構文エラーになる。
#
# $1 pre-push を読むコミット
# $2 写しを置くパス
# 戻り値: 置ければ 0(残した行が無くても)。pre-push を読めないか、置けなければそれ以外
place_changed_checks_prepush() {
  git show "$1:$prepush" >"$work/whole-pre-push" || return 2
  : >"$2.checks" || return 2
  KEPT_CHECKS="$2.checks" awk '
    FILENAME == ARGV[1] {
      changed[$0]
      if (index($0, "crates/") == 1) changes_crates = 1
      next
    }
    !/^[[:space:]]*run_check "[^"]*" bash [^[:space:]\\;&|"\047$]+( [^\\;&|]*)?$/ { print; next }
    {
      command_line = $0
      sub(/^[[:space:]]*run_check "[^"]*" bash /, "", command_line)
      script = command_line
      sub(/ .*/, "", script)
      is_changed_cargo_test = changes_crates && command_line == "harness/githooks/lib/rust-checks.sh test"
      is_changed = (script in changed) || is_changed_cargo_test
      if (is_changed) {
        print
        print command_line >ENVIRON["KEPT_CHECKS"]
        next
      }
      print ":"
    }
  ' "$work/changed-files" "$work/whole-pre-push" >"$2"
}

# コミットの木を一時ディレクトリに取り出し、`PRE_PUSH_REQUIRE_ALL=1` で pre-push を走らせて結果を分ける。
#
# $1 走らせるコミット
# $2 走らせる pre-push の写しの絶対パス
# 出力: `outcome_of` の出力。取り出せなければ `unreadable`
prepush_outcome_at() {
  local status last
  if ! git worktree add -q --detach "$tree" "$1" >&2; then
    echo unreadable
    return 0
  fi
  (cd "$tree" && PRE_PUSH_REQUIRE_ALL=1 bash "$2") 2>&1 | tee "$work/prepush.log" >&2
  status="${PIPESTATUS[0]}"
  last="$(tail -n 1 "$work/prepush.log")"
  git worktree remove --force "$tree" >&2
  outcome_of "$status" "$last"
}

reds="$(bash "$scripts_dir/red-commits.sh" "$1" "$2")" ||
  exit_with_result 2 "確かめられない(Red の印のコミットを拾えない)"
[ -n "$reds" ] || exit_with_result 0 "通過(Red の印のコミットが無い)"

red_count="$(grep -c '' <<<"$reds")" || exit_with_result 2 "確かめられない(Red のコミットを数えられない)"
[ "$red_count" -eq 1 ] || exit_with_result 1 "失敗(Red が 2 つ以上ある: ${red_count} 件)"
echo "Red のコミット: ${reds}"

# Why(パスの中の改行を `\001` に替える): 改行のままだと 1 つのパスが 2 行に割れ、変えていない検査が後ろの行に当たる。
git diff-tree -r -z --name-only "$reds^" "$reds" | tr '\n\0' '\001\n' >"$work/changed-files" &&
  place_changed_checks_prepush "$reds" "$red_prepush" ||
  exit_with_result 2 "確かめられない(Red のコミットが変えた検査を読めない)"
[ -s "$red_prepush.checks" ] || exit_with_result 1 "失敗(Red のコミットが検査を 1 つも変えていない: ${reds})"
place_changed_checks_prepush "$2" "$head_prepush" ||
  exit_with_result 2 "確かめられない(PR の先端の pre-push から、Red のコミットが変えた検査を読めない)"

comparing_status=0
missing_checks="$(grep -vxFf "$head_prepush.checks" "$red_prepush.checks")" || comparing_status=$?
case "$comparing_status" in
  0) exit_with_result 1 "失敗(Red のコミットが変えた検査が、PR の先端の pre-push に無い: ${missing_checks//$'\n'/, })" ;;
  1) ;;
  *) exit_with_result 2 "確かめられない(Red のコミットが変えた検査が、PR の先端の pre-push にあるかを照らせない)" ;;
esac

# Why: 先端を Red より先に走らせる。先端が落ちれば Red の結果によらず失敗なので、Red の分を省ける。
# Why(どちらの case にも `*)` を置く): bash の case は枝の網羅を確かめない。`outcome_of` の値を増やして枝を
# 直し忘れても、通過や Red の確かめへ素通りさせず、確かめられない側へ倒す。
head_outcome="$(prepush_outcome_at "$2" "$head_prepush")"
case "$head_outcome" in
  passed) ;;
  failed) exit_with_result 1 "失敗(PR の先端で検査が通らない)" ;;
  unreadable) exit_with_result 2 "確かめられない(PR の先端の pre-push の結果を読めない)" ;;
  *) exit_with_result 2 "確かめられない(PR の先端の結果が分け方に無い値: ${head_outcome})" ;;
esac

red_outcome="$(prepush_outcome_at "$reds" "$red_prepush")"
case "$red_outcome" in
  failed) exit_with_result 0 "通過(Red で落ち、PR の先端で通った)" ;;
  passed) exit_with_result 1 "失敗(Red のコミットが変えた検査が、Red で落ちない: ${reds})" ;;
  unreadable) exit_with_result 2 "確かめられない(Red のコミットの pre-push の結果を読めない)" ;;
  *) exit_with_result 2 "確かめられない(Red のコミットの結果が分け方に無い値: ${red_outcome})" ;;
esac
