#!/usr/bin/env bash
#
# pre-push が受け継いだ `BASHOPTS` によらず、pre-push 自身と、pre-push が起こす検査の子の bash が既定のシェルオプションで
# 走るかの判定表。`BASH_COMPAT` による互換の水準は受け継いだまま保つかと、既定のシェルオプションを読めなければ検査を走らせずに
# 止まるかも照らす。
#
# 本物の `pre-push` と、それが読み込む `default-shell-options.sh` を使い捨てのリポジトリへ写し、集計の `check-tally.sh` だけを偽物に
# 差し替えて、git だけを置いた PATH で流す。
# 偽物は最初の `run_check` で、流したフック自身のシェルの `shopt -p`、子の bash(`"$BASH" -c`)の `shopt -p`、子の bash の
# `BASH_COMPAT` の値をファイルへ書き出し、検査は走らせない。受け継いだシェルオプションを戻す処理は `check-tally.sh` の外
# (pre-push の本体と `default-shell-options.sh`)に置く前提。
#
# 既定のシェルオプションは、環境を空にして起こした bash(`exec -c "$BASH" -c 'shopt -p'`)の答え。`BASHOPTS` に並べるのは、
# 既定で立っていないもののうち `compat<数字>`・`extdebug`・`login_shell`・`restricted_shell` を除いたすべて。既定と比べるときは、
# 両側から `compat<数字>` の行を除く。並びは表に書かず、走っている bash から組む。
#
# ケース
# - P0: 戻す処理を持たないフック(`check-tally.sh` を読んで `run_check` を 1 回呼ぶだけ)を P1・P2 と同じように流すと、検査の子の
#   bash もフック自身のシェルも、既定と違うオプションが `BASHOPTS` に並べたものと一致する(対照)
# - P1: pre-push が起こす検査の子の bash は、既定と違うオプションを持たない
# - P2: pre-push 自身のシェルは、既定と違うオプションを持たない
# - P3: `BASH_COMPAT=43` も付けて流しても、pre-push が起こす検査の子の bash の `BASH_COMPAT` は 43 のまま
# - P4: `BASHOPTS` を付けずに `BASH_COMPAT=43` だけを付けて流しても、pre-push が起こす検査の子の bash の `BASH_COMPAT` は 43 のまま
# - P5: P1〜P4 と別の使い捨てのリポジトリに、既定を尋ねる bash を起こす綴り(`exec -c "$BASH"`)を無いパスの bash を起こす綴りへ
#   書き換えた `default-shell-options.sh` の写しを置いて pre-push を流すと、標準エラーに `pre-push:` で始まる行を出し、検査を
#   走らせずに終了コード 1 で終わる。書き換える綴りが写しの `default-shell-options.sh` に無ければ NG
# `BASHOPTS=nocasematch` で起こした bash に nocasematch が立たない(`BASHOPTS` を受け継がない版の bash。`cases-fixtures.sh` の
# `nocasematch_inherited_from_bashopts` に走っている bash を渡して確かめる)なら、P0〜P3 を飛ばす(`report_skipped_nocasematch_cases`)。
#
# 使い方: bash harness/githooks/lib/pre-push-shell-options-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。既定のシェルオプションを読めない・`BASHOPTS` に並べるものが 1 つも
# 無ければ、ケースを走らせずに NG の行を出して exit 1。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$here/../../.." && pwd)"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

isolate_git_env

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT
repo="$work/repo"

# 使い捨てのリポジトリを置き、本物の `pre-push` と、それが読み込む `default-shell-options.sh` を元と同じ根からのパスへ写す。
# 置けなければ 1 を返す。
#
# $1 リポジトリのルート
place_hook_repo() {
  mkdir -p "$1/harness/githooks/lib" || return 1
  git -C "$1" init -q || return 1
  cp "$here/../pre-push" "$1/harness/githooks/pre-push" || return 1
  cp "$here/default-shell-options.sh" "$1/harness/githooks/lib/default-shell-options.sh"
}

place_hook_repo "$repo" || exit 1
printf '%s\n' '. harness/githooks/lib/check-tally.sh || exit 1' 'run_check 対照 :' >"$repo/harness/githooks/plain-hook" || exit 1

# git だけを置いた PATH(前提は pre-push の冒頭のコメント)。
git_only_bin="$work/git-only-bin"
mkdir -p "$git_only_bin" && ln -s "$(command -v git)" "$git_only_bin/git" || exit 1

# `shopt -p` の出力から `compat<数字>` の行を除く。
#
# 標準入力: `shopt -p` の出力
without_compat_lines() {
  awk '$3 !~ /^compat[0-9]+$/'
}

default_options="$( (exec -c "$BASH" -c 'shopt -p') | without_compat_lines)"
if [ -z "$default_options" ]; then
  echo 'NG   環境を空にして起こした bash から既定のシェルオプションを読めなかった'
  exit 1
fi
raised_options="$(
  awk -v unlisted='^(extdebug|login_shell|restricted_shell)$' '$2 == "-u" && $3 !~ unlisted { print $3 }' <<<"$default_options" |
    paste -sd ':' -
)"
if [ -z "$raised_options" ]; then
  echo 'NG   既定で立っていないオプションのうち、BASHOPTS に並べるものが 1 つも無い'
  exit 1
fi

# `shopt -p` の出力のうち、既定と値の違うオプションの名前を、並べ替えて `,` でつないで出す(`compat<数字>` の行は両側から除く)。
# 既定に無い行・既定にあって渡した出力に無い行も、違うものに数える。
#
# $1 `shopt -p` の出力
differing_options_of() {
  LC_ALL=C comm -3 <(LC_ALL=C sort <<<"$default_options") <(without_compat_lines <<<"$1" | LC_ALL=C sort) |
    awk '{ print $3 }' | grep -v '^$' | LC_ALL=C sort -u | paste -sd ',' -
}

# 既定と違うオプションの名前の並びを、照らす答えの形 `<数> 個(<名前>,…)` で出す。1 つも無ければ `無し`。
#
# $1 `differing_options_of` の出力
differing_answer_of() {
  local names="$1" count
  if [ -z "$names" ]; then
    echo 無し
    return 0
  fi
  count="$(tr ',' '\n' <<<"$names" | wc -l)"
  printf '%s 個(%s)\n' "${count//[[:space:]]/}" "$names"
}

# カレントディレクトリのリポジトリに偽の `check-tally.sh` を置く。最初の `run_check` で、自分のシェルの `shopt -p` を `own-shopt`、子の bash の `shopt -p` を
# `child-shopt`、子の bash の `BASH_COMPAT` の値(無ければ `未設定`)を `child-compat` として書き出し場所へ書く。検査は走らせない。
#
# $1 書き出し場所(無ければ作る)
place_observing_tally() {
  mkdir -p "$1" || return 1
  {
    printf 'observed_dir=%q\n' "$1"
    cat <<'TALLY'
run_check() {
  [ -e "$observed_dir/own-shopt" ] && return 0
  "$BASH" -c 'shopt -p' >"$observed_dir/child-shopt"
  "$BASH" -c 'printf "%s\n" "${BASH_COMPAT-未設定}"' >"$observed_dir/child-compat"
  shopt -p >"$observed_dir/own-shopt"
}
skip_following_checks() { :; }
resume_checks() { :; }
finish_checks() { return 0; }
TALLY
  } >harness/githooks/lib/check-tally.sh
}

# 偽の `check-tally.sh` を置いて、git だけを置いた PATH でカレントディレクトリのリポジトリのフックを流し、終了コードを出す。フックの標準出力は
# 書き出し場所の `hook-stdout`、標準エラーは `hook-stderr` へ書く。
#
# $1 書き出し場所
# $2 流すフック(写しのリポジトリのルートからのパス)
# $3.. `env` に渡すオプションと `<名前>=<値>`(無くてもよい)
hook_status_of() {
  local observed="$1" hook="$2"
  shift 2
  place_observing_tally "$observed" || return 1
  env "$@" PATH="$git_only_bin" "$BASH" "$hook" >"$observed/hook-stdout" 2>"$observed/hook-stderr"
  echo "$?"
}

# 並べたオプションを `BASHOPTS` に付けて、`hook_status_of` と同じようにフックを流し、終了コードを出す。
#
# $1 書き出し場所
# $2 流すフック(写しのリポジトリのルートからのパス)
# $3.. `env` に足して渡す `<名前>=<値>`(無くてもよい)
inheriting_hook_status_of() {
  local observed="$1" hook="$2"
  shift 2
  hook_status_of "$observed" "$hook" BASHOPTS="$raised_options" "$@"
}

# 書き出し場所のファイルの中身を、照らす答えの形で出す。ファイルが無ければ `検査が走らなかった(終了コード <n>)`。
#
# $1 書き出し場所
# $2 ファイル名
# $3 フックの終了コード
# $4 中身を答えの形へ直す関数(省くとそのまま出す)
observed_answer_of() {
  local file="$1/$2" status="$3" shape="${4:-}"
  if [ ! -f "$file" ]; then
    echo "検査が走らなかった(終了コード $status)"
    return 0
  fi
  if [ -z "$shape" ]; then
    cat "$file"
    return 0
  fi
  "$shape" "$(cat "$file")"
}

# `shopt -p` の出力を、既定と違うオプションの答えの形で出す。
#
# $1 `shopt -p` の出力
options_answer_of() {
  differing_answer_of "$(differing_options_of "$1")"
}

# 検査の子の bash とフック自身のシェルの、既定と違うオプションを `子 <答え> / 自身 <答え>` の形で出す。
#
# $1 書き出し場所
# $2 フックの終了コード
child_and_own_answer_of() {
  printf '子 %s / 自身 %s\n' \
    "$(observed_answer_of "$1" child-shopt "$2" options_answer_of)" \
    "$(observed_answer_of "$1" own-shopt "$2" options_answer_of)"
}

# リポジトリの写しの `default-shell-options.sh` の、既定を尋ねる bash を起こす綴り(`exec -c "$BASH"`)を、写しのリポジトリの
# ルートから見て無い相対パスの bash(`./no-such-dir/bash`)を起こす綴りへ書き換える(`cases-fixtures.sh` の
# `place_unstartable_shell_options_lib_copy`)。
#
# $1 リポジトリのルート
#
# 戻り値: 綴りが写しの `default-shell-options.sh` に 1 つも無い・書き換えられなければ 1
break_default_shell_options_copy() {
  local lib="$1/harness/githooks/lib/default-shell-options.sh"
  place_unstartable_shell_options_lib_copy "$lib" "$lib.broken" || return 1
  mv -- "$lib.broken" "$lib"
}

# 書き換えた pre-push を流した結果を、`終了コード <数 / 不明>・標準エラーに pre-push: の行 <有り / 無し>・検査 <走った / 走らなかった>`
# の形で出す。
#
# $1 書き出し場所
# $2 フックの終了コード
unstartable_answer_of() {
  local exit_answer=不明 line_answer=無し check_answer=走らなかった
  [[ "$2" =~ ^[0-9]+$ ]] && exit_answer="$2"
  grep -q '^pre-push:' "$1/hook-stderr" 2>/dev/null && line_answer=有り
  [ -e "$1/own-shopt" ] && check_answer=走った
  printf '終了コード %s・標準エラーに pre-push: の行 %s・検査 %s\n' "$exit_answer" "$line_answer" "$check_answer"
}

enter_repo "$repo"

p0_label="P0 戻す処理を持たないフックを同じように流すと、検査の子の bash もフック自身も、既定と違うオプションが BASHOPTS に並べたものと一致する(対照)"
p1_label="P1 BASHOPTS を受け継いで起こされても、pre-push が起こす検査の子の bash は既定のシェルオプションで走る"
p2_label="P2 BASHOPTS を受け継いで起こされても、pre-push 自身は既定のシェルオプションで走る"
p3_label="P3 BASH_COMPAT=43 を付けて起こされても、pre-push が起こす検査の子の bash の BASH_COMPAT は 43 のまま"
p4_label="P4 BASHOPTS を付けずに BASH_COMPAT=43 だけで起こされても、pre-push が起こす検査の子の bash の BASH_COMPAT は 43 のまま"
p5_label="P5 既定を尋ねる bash を起こせない default-shell-options.sh を読み込む pre-push は、標準エラーに pre-push: で始まる行を出し、検査を走らせずに終了コード 1 で終わる"

if ! nocasematch_inherited_from_bashopts "$BASH"; then
  report_skipped_nocasematch_cases "$p0_label" "$p1_label" "$p2_label" "$p3_label"
else
  raised_answer="$(differing_answer_of "$(tr ':' '\n' <<<"$raised_options" | LC_ALL=C sort | paste -sd ',' -)")"
  plain="$work/plain"
  plain_status="$(inheriting_hook_status_of "$plain" harness/githooks/plain-hook)"
  report "子 $raised_answer / 自身 $raised_answer" "$(child_and_own_answer_of "$plain" "$plain_status")" "$p0_label"

  inherited="$work/inherited"
  inherited_status="$(inheriting_hook_status_of "$inherited" harness/githooks/pre-push)"
  report 無し "$(observed_answer_of "$inherited" child-shopt "$inherited_status" options_answer_of)" "$p1_label"
  report 無し "$(observed_answer_of "$inherited" own-shopt "$inherited_status" options_answer_of)" "$p2_label"

  compat="$work/compat"
  compat_status="$(inheriting_hook_status_of "$compat" harness/githooks/pre-push BASH_COMPAT=43)"
  report 43 "$(observed_answer_of "$compat" child-compat "$compat_status")" "$p3_label"
fi

compat_only="$work/compat-only"
compat_only_status="$(hook_status_of "$compat_only" harness/githooks/pre-push -u BASHOPTS BASH_COMPAT=43)"
report 43 "$(observed_answer_of "$compat_only" child-compat "$compat_only_status")" "$p4_label"

unstartable_expected='終了コード 1・標準エラーに pre-push: の行 有り・検査 走らなかった'
unstartable_repo="$work/unstartable-repo"
place_hook_repo "$unstartable_repo" || exit 1
if break_default_shell_options_copy "$unstartable_repo"; then
  enter_repo "$unstartable_repo"
  unstartable="$work/unstartable"
  unstartable_status="$(inheriting_hook_status_of "$unstartable" harness/githooks/pre-push)"
  report "$unstartable_expected" "$(unstartable_answer_of "$unstartable" "$unstartable_status")" "$p5_label"
else
  report "$unstartable_expected" '写しの default-shell-options.sh に書き換える綴り exec -c "$BASH" が無い' "$p5_label"
fi

exit "$cases_failed"
