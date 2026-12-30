#!/usr/bin/env bash
#
# pre-push が受け継いだ環境によらず、pre-push 自身と、pre-push が起こす検査の子・孫の bash が既定のシェルオプションで走り、受け継いだ
# 関数・変数を持たないかの判定表。受け継ぐ形は `BASHOPTS`・`SHELLOPTS`・`POSIXLY_CORRECT`・`BASH_ENV`・export された関数・`FUNCNEST`・
# `TMOUT`。`BASH_COMPAT`・`BASHOPTS` の `compat<数字>` による互換の水準は子が受け継ぐかと、既定のシェルオプションを読めなければ検査を
# 走らせずに止まるかも照らす。
#
# 本物の `pre-push` と、それが読み込む `inherited-shell-state.sh` を使い捨てのリポジトリへ写し、集計の `check-tally.sh` だけを偽物に
# 差し替えて、git だけを置いた PATH で流す。使い捨てのリポジトリには空の `crates/a/src` も置く。
# 偽物の `run_check` は、呼ばれるたびに引数を空白でつないだ 1 行を `run-check-args` へ足し、最初の呼び出しでだけ次をファイルへ書き出す。
# 検査は走らせない。関数の一覧は、`declare` と同じ名前の関数を受け継いでも読めるように `builtin declare -F` で読む。
# - フック自身のシェルの `shopt -p`・`set +o`・関数の一覧、`FUNCNEST`・`TMOUT` の値
# - 子の bash(`"$BASH" -c`)の `shopt -p`・`set +o`・関数の一覧・export された変数の名前(`compgen -e`)、`BASH_COMPAT`・`POSIXLY_CORRECT`・
#   `FUNCNEST`・`TMOUT` の値
# - `set -o noclobber` を立てた子の bash が起こした孫の bash の `set +o`、`shopt -s nullglob` を立てた子の bash が起こした孫の bash の
#   `shopt -p`
# 値は、無ければ `未設定` と書き出す。受け継いだものを戻す・消す処理は `check-tally.sh` の外(pre-push の本体と
# `inherited-shell-state.sh`)に置く前提。
#
# 既定のシェルオプションは、環境を空にして起こした bash の答え(`shopt` は `exec -c "$BASH" -c 'shopt -p'`、`set -o` は
# `exec -c "$BASH" -c 'set +o'`)。既定と比べるときは、両側から `compat<数字>` の行を除く。並びは表に書かず、走っている bash から組む。
# - `BASHOPTS` に並べるのは、既定で立っていない shopt のうち `compat<数字>`・`extdebug`・`login_shell`・`restricted_shell` を除いたすべて
# - P8・P9・Q1 で `SHELLOPTS` に並べるのは、`cases-fixtures.sh` の `raised_set_options_of` の並び(除くオプションとその理由は
#   その関数の doc)。除いた emacs は P28 が見る。除いた posix は、pre-push 自身を P27、検査の子の bash を P10・P11 が見る
#
# `BASH_ENV` には、読まれるたびに同じ 1 行を `bash-env-reads` へ足し、export しない関数 `function_from_bash_env` を定義するファイルを
# 渡す。どのシェルが読んだかは見分けず、`bash-env-reads` の行の数(読まれた回数)だけを照らす。export する関数は
# `function_from_environment`(環境の `BASH_FUNC_function_from_environment%%`)。
#
# P30〜P33・Q12 は、フックを時間制限付きで流す(`hook_wait_tries` × 0.1 秒のうちに終わらなければ、フックをプロセスグループごと止めて
# `時間切れ` と答える)。
#
# ケース
# - P0: 戻す処理を持たないフック(`check-tally.sh` を読んで `run_check` を 1 回呼ぶだけ)を P1・P2 と同じように流すと、検査の子の
#   bash もフック自身のシェルも、既定と違うオプションが `BASHOPTS` に並べたものと一致する(対照)
# - P1: pre-push が起こす検査の子の bash は、既定と違うオプションを持たない
# - P2: pre-push 自身のシェルは、既定と違うオプションを持たない
# - P3: `BASH_COMPAT=43` も付けて流しても、pre-push が起こす検査の子の bash の `BASH_COMPAT` は 43 のまま
# - P4: `BASHOPTS` を付けずに `BASH_COMPAT=43` だけを付けて流しても、pre-push が起こす検査の子の bash の `BASH_COMPAT` は 43 のまま
# - P5: P1〜P4 と別の使い捨てのリポジトリに、既定を尋ねる bash を起こす綴り(`exec -c "$BASH"`)を無いパスの bash を起こす綴りへ
#   書き換えた `inherited-shell-state.sh` の写しを置いて pre-push を流すと、標準エラーに `pre-push:` で始まる行を出し、検査を
#   走らせずに終了コード 1 で終わる。書き換える綴りが写しの `inherited-shell-state.sh` に無ければ NG
# - P6: `SHELLOPTS=noglob` で流しても、pre-push はテストのファイルの行数の検査へ `crates/*/src` を展開した `crates/a/src` を渡す
# - P7: `inherited-shell-state.sh` を消した使い捨てのリポジトリで `SHELLOPTS=posix` で流しても、pre-push は標準エラーに `pre-push:` で
#   始まる行を出し、検査を走らせずに終了コード 1 で終わる
# - P8: 上の並びを `SHELLOPTS` に付けて流しても、pre-push 自身のシェルは既定と違う `set -o` を持たない
# - P9: P8 と同じに流しても、pre-push が起こす検査の子の bash は既定と違う `set -o` を持たない
# - P10: `SHELLOPTS=posix` で流しても、pre-push が起こす検査の子の bash は既定と違う `set -o` を持たない
# - P11: `POSIXLY_CORRECT=1` で流しても、pre-push が起こす検査の子の bash は既定と違う `set -o` を持たない
# - P12: `POSIXLY_CORRECT=1` で流しても、pre-push が起こす検査の子の bash の `POSIXLY_CORRECT` は `未設定`
# - P13: `SHELLOPTS=noglob` で流しても、pre-push が起こした子の bash が立てた `set -o` は孫の bash へ渡らない(孫は既定と違う `set -o` を
#   持たない)
# - P14: `BASH_ENV` を付けて流すと、それが読まれるのは pre-push 自身が読む 1 回だけ(`bash-env-reads` がちょうど 1 行。pre-push が起こす
#   子・孫の bash は読まない)。1 行も無ければ NG
# - P15・P16: export された関数を付けて流しても、pre-push 自身のシェルも、pre-push が起こす検査の子の bash もそれを持たない
# - P17・P18: `FUNCNEST=1`・`TMOUT=5` で流しても、pre-push が起こす検査の子の bash のそれぞれは `未設定`
# - P19: P1〜P4 と別の使い捨てのリポジトリに、既定の `set -o` を尋ねる bash を起こす綴り(`exec -c "$BASH"`)を無いパスの bash を起こす
#   綴りへ書き換えた `pre-push` の写しを置いて流すと、標準エラーに `pre-push:` で始まる行を出し、検査を走らせずに終了コード 1 で終わる。
#   書き換える綴りが写しの `pre-push` に無ければ NG
# - P20・P21: P17・P18 と同じに流しても、pre-push 自身のシェルの `FUNCNEST`・`TMOUT` は `未設定`
# - P22: `BASH_ENV` を付けて流しても、pre-push 自身のシェルは、そのファイルが定義した export しない関数を持たない
# - P23: `BASHOPTS` を付けて流しても、pre-push が起こした子の bash が立てた shopt は孫の bash へ渡らない(孫は既定と違う shopt を持たない)
# - P24: `SHELLOPTS=allexport` で流しても、pre-push が起こす検査の子の bash の環境に、何も付けずに流したときに無い変数が無い(付けた
#   `SHELLOPTS` は数えない)
# - P25: 組み込みの `eval`・`set`・`export`・`exec` と同じ名前の export された関数(どれも何もしない)と、`git` の export された関数(使い捨ての
#   リポジトリと別の空のディレクトリを根として出す)を付け、`SHELLOPTS=keyword:noglob` で流しても、pre-push 自身は既定と違う `set -o` を
#   持たない
# - P26: P25 と同じに流しても、pre-push はテストのファイルの行数の検査へ P6 と同じ `crates/a/src` を渡す
# - P27: `SHELLOPTS=posix` で流しても、pre-push 自身は既定と違う `set -o` を持たない
# - P28: `SHELLOPTS=emacs` で流しても、pre-push 自身は既定と違う `set -o` を持たない
# - P29: `BASH_COMPAT` を付けずに `BASHOPTS=compat43` だけを付けて流しても、pre-push が起こす検査の子の bash の `BASH_COMPAT` は 43
# - P30〜P32: 0 を返す `read`・何もしない `declare`・何もしない `unset` の export された関数のそれぞれを、`function_from_environment` と
#   一緒に付けて流しても、pre-push は時間内に終わって検査を走らせ、pre-push 自身はその関数も `function_from_environment` も持たない
# - P33: `IFS` を改行とタブに絞る `BASH_ENV` と `function_from_environment` を付けて流しても、pre-push は時間内に終わって検査を走らせ、
#   pre-push 自身は `function_from_environment` を持たない
# - P34: `PS4` を外して `SHELLOPTS=xtrace` で流しても、pre-push の標準エラーに、最初の文より後ろの根へ移る行・lib を読む行・戻す行の
#   xtrace の痕跡(`git rev-parse --show-toplevel`・`cd `・`. harness/githooks/lib/inherited-shell-state.sh`・
#   `reset_inherited_shell_state ` で始まる痕跡)が無い(最初の文自身の痕跡は数えない。`traced_commands_answer_of`)
# - P35: `TMOUT=0.000001` と P25 の `git` の export された関数を付けて流しても、pre-push は根へ移ってテストのファイルの行数の検査へ P6 と
#   同じ `crates/a/src` を渡す
# - P36: `readonly TMOUT=0.000001` を置く `BASH_ENV` と P25 の `git` の export された関数を付けて流しても、P35 と同じ。ok かどうかは
#   偽物の `run_check` が書く `run-check-args` だけで決まる(pre-push の終了コードは、何も渡さなかったときの答えに添えるだけ)
# - P37: 既定の値のまま `readonly IFS` とする `BASH_ENV` と P25 の `git` の export された関数を付けて流しても、P35 と同じ
# - P38・P39: 何もせずに 0 を返す `reset_inherited_shell_state` だけを定義する偽の `inherited-shell-state.sh` を置いた使い捨てのリポジトリで、
#   名前にパターンの字を持つ export された関数 `a*`(環境の `BASH_FUNC_a*%%`)と、`BASHOPTS=nullglob`(P38)・`BASHOPTS=failglob`(P39)を
#   付けて流しても、pre-push 自身は `a*` を持たない(最初の文だけで消す)
# - P40: 何もしない `declare`・`unset` の export された関数と、P25 の `git` の export された関数と、それと同じ名前の変数 `git=1` を付けて
#   流しても、P35 と同じ
# P11 は子の bash が posix で走るかを、P12 は bash でない子が読む環境の `POSIXLY_CORRECT` を見る。bash でない子(GNU grep などは
# `POSIXLY_CORRECT` でオプションの読み方を変える)は bash の posix の状態を見ず、環境の変数だけを読むので、P12 を P11 と別に置く。
# 子の bash の `set -o` は export された `SHELLOPTS` からしか来ないので、P9 は P8 と一緒にしか落ちない(子が既定と違う `set -o` を持つのは、
# `SHELLOPTS` の export が残り、かつ pre-push 自身が既定へ戻していないときだけ)。pre-push が `SHELLOPTS`・`BASHOPTS` の export を外し、
# 子の bash が立てたものを孫の bash が受け継がないことは、P13(`set -o`)・P23(shopt)が見る。
#
# 対照の Q は、戻す処理を持たないフック(P0 と同じ)を P と同じように流し、受け継いだものが偽物の書き出しまで届くことを示す。
# Q7 だけは pre-push を流し、P7 の落ち方が `SHELLOPTS=posix` によることを示す。Q15 だけはフックを流さず、受け継がせる関数の返す値を示す。
#
# | 対照 | どの P の | 仕様の文 |
# | --- | --- | --- |
# | Q1 | P8・P9・P25 | 上の並びを `SHELLOPTS` に付けて流すと、子の bash もフック自身も、既定と違う `set -o` が並べたものと一致する |
# | Q2 | P10・P27 | `SHELLOPTS=posix` で流すと、子の bash もフック自身も posix を立てて走る |
# | Q3 | P11・P12 | `POSIXLY_CORRECT=1` で流すと、子の bash は posix を立てて走り、その `POSIXLY_CORRECT` は 1 |
# | Q4 | P13 | `SHELLOPTS=noglob` で流すと、子の bash が立てた noclobber が、受け継いだ noglob と並んで孫の bash へ渡る |
# | Q5 | P14・P22 | `BASH_ENV` を付けて流すと、フック自身のほかに子・孫の bash もそれを読み(`bash-env-reads` が 2 行以上)、フック自身はそのファイルが定義した関数を持つ |
# | Q6 | P15・P16 | export された関数を付けて流すと、フック自身も子の bash もそれを持つ |
# | Q7 | P7 | `inherited-shell-state.sh` を消した使い捨てのリポジトリで `SHELLOPTS` を付けずに流すと、pre-push は `pre-push:` で始まる行を出し、検査を走らせずに 1 で終わる |
# | Q8 | P17・P18・P20・P21 | `FUNCNEST=1`・`TMOUT=5` で流すと、子の bash もフック自身も、それぞれ 1・5 を持つ |
# | Q9 | P23 | `BASHOPTS=nocasematch` で流すと、子の bash が立てた nullglob が、受け継いだ nocasematch と並んで孫の bash へ渡る |
# | Q10 | P24 | `SHELLOPTS=allexport` で流すと、子の bash の環境に、何も付けずに流したときに無い変数(偽物が代入した変数 `observed_dir`)がある |
# | Q11 | P28 | `SHELLOPTS=emacs` で流すと、フック自身は emacs を立てて走る |
# | Q12 | P30〜P33 | P30〜P32 の関数をすべてと `function_from_environment` を付けて時間制限付きで流すと、フック自身はそれらの関数をすべて持つ |
# | Q13 | P34 | `PS4` を外して `SHELLOPTS=xtrace` で流すと、フックの標準エラーに `. harness/githooks/lib/check-tally.sh` の xtrace の痕跡がある |
# | Q14 | P38・P39 | `a*` と `BASHOPTS=nullglob` を付けて流すと、フック自身は `a*` を持つ |
# | Q15 | P30 | P30 の関数 `read` を受け継いだ素の bash では、読む行の無い `read` が 0 を返す |
#
# `BASHOPTS=nocasematch` で起こした bash に nocasematch が立たない(`BASHOPTS` を受け継がない版の bash。`cases-fixtures.sh` の
# `nocasematch_inherited_from_bashopts` に走っている bash を渡して確かめる)なら、P0〜P3・P23・P29・Q9 を飛ばす
# (`report_skipped_nocasematch_cases`)。
#
# 使い方: bash harness/githooks/lib/pre-push-shell-options-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。既定のシェルオプションを読めない・`BASHOPTS`・`SHELLOPTS` に並べるものが
# 1 つも無ければ、ケースを走らせずに NG の行を出して exit 1。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

# フックを時間制限付きで流すときに、終わったかを 0.1 秒ごとに見る回数の上限。
hook_wait_tries=200

# P35・P36 が受け継がせる `TMOUT`。
tiny_timeout=0.000001

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT
repo="$work/repo"

# 使い捨てのリポジトリを置き、本物の `pre-push` と、それが読み込む `inherited-shell-state.sh` を元と同じ根からのパスへ写す。空の
# `crates/a/src` も置く。置けなければ 1 を返す。
#
# $1 リポジトリのルート
place_hook_repo() {
  mkdir -p "$1/harness/githooks/lib" "$1/crates/a/src" || return 1
  git -C "$1" init -q || return 1
  cp "$here/../pre-push" "$1/harness/githooks/pre-push" || return 1
  cp "$here/inherited-shell-state.sh" "$1/harness/githooks/lib/inherited-shell-state.sh"
}

place_hook_repo "$repo" || exit 1
printf '%s\n' '. harness/githooks/lib/check-tally.sh || exit 1' 'run_check 対照 :' >"$repo/harness/githooks/plain-hook" || exit 1

# git だけを置いた PATH(前提は pre-push の冒頭のコメント)。
git_only_bin="$work/git-only-bin"
place_program_links "$git_only_bin" git || exit 1

default_shopt_options="$( (exec -c "$BASH" -c 'shopt -p') | without_compat_lines)"
if [ -z "$default_shopt_options" ]; then
  echo 'NG   環境を空にして起こした bash から既定のシェルオプションを読めなかった'
  exit 1
fi
raised_options="$(
  awk -v unlisted='^(extdebug|login_shell|restricted_shell)$' '$2 == "-u" && $3 !~ unlisted { print $3 }' <<<"$default_shopt_options" |
    paste -sd ':' -
)"
if [ -z "$raised_options" ]; then
  echo 'NG   既定で立っていないオプションのうち、BASHOPTS に並べるものが 1 つも無い'
  exit 1
fi

default_set_options="$(exec -c "$BASH" -c 'set +o')"
if [ -z "$default_set_options" ]; then
  echo 'NG   環境を空にして起こした bash から既定の set -o のオプションを読めなかった'
  exit 1
fi
raised_set_options="$(raised_set_options_of "$default_set_options")"
if [ -z "$raised_set_options" ]; then
  echo 'NG   既定で立っていない set -o のオプションのうち、SHELLOPTS に並べるものが 1 つも無い'
  exit 1
fi

# `:` でつないだオプションの名前の並びを、`differing_answer_of` の答えの形で出す。
#
# $1 `:` でつないだ名前の並び
listed_answer_of() {
  differing_answer_of "$(tr ':' '\n' <<<"$1" | LC_ALL=C sort -u | paste -sd ',' -)"
}

# カレントディレクトリのリポジトリに偽の `check-tally.sh` を置く。`run_check` は、呼ばれるたびに引数を空白でつないだ 1 行を
# `run-check-args` へ足す。最初の呼び出しでだけ、次を書き出し場所へ書く(値は、無ければ `未設定`)。検査は走らせない。
# - 自分のシェルの `shopt -p` を `own-shopt`、`set +o` を `own-set`、`builtin declare -F` を `own-functions`、`FUNCNEST`・`TMOUT` の値を
#   `own-funcnest`・`own-tmout`
# - 子の bash の `shopt -p` を `child-shopt`、`set +o` を `child-set`、`builtin declare -F` を `child-functions`、`compgen -e` を
#   `child-exported`、`BASH_COMPAT`・`POSIXLY_CORRECT`・`FUNCNEST`・`TMOUT` の値を `child-compat`・`child-posixly-correct`・
#   `child-funcnest`・`child-tmout`
# - `set -o noclobber` を立てた子の bash が起こした孫の bash の `set +o` を `grandchild-set`、`shopt -s nullglob` を立てた子の bash が
#   起こした孫の bash の `shopt -p` を `grandchild-shopt`
# `own-shopt` を最後に書く。
#
# $1 書き出し場所(無ければ作る)
place_observing_tally() {
  mkdir -p "$1" || return 1
  {
    printf 'observed_dir=%q\n' "$1"
    cat <<'TALLY'
run_check() {
  printf '%s\n' "$*" >>"$observed_dir/run-check-args"
  [ -e "$observed_dir/own-shopt" ] && return 0
  "$BASH" -c 'shopt -p' >"$observed_dir/child-shopt"
  "$BASH" -c 'set +o' >"$observed_dir/child-set"
  "$BASH" -c 'builtin declare -F' >"$observed_dir/child-functions"
  "$BASH" -c 'compgen -e' >"$observed_dir/child-exported"
  "$BASH" -c 'printf "%s\n" "${BASH_COMPAT-未設定}"' >"$observed_dir/child-compat"
  "$BASH" -c 'printf "%s\n" "${POSIXLY_CORRECT-未設定}"' >"$observed_dir/child-posixly-correct"
  "$BASH" -c 'printf "%s\n" "${FUNCNEST-未設定}"' >"$observed_dir/child-funcnest"
  "$BASH" -c 'printf "%s\n" "${TMOUT-未設定}"' >"$observed_dir/child-tmout"
  "$BASH" -c 'set -o noclobber; "$BASH" -c "set +o"' >"$observed_dir/grandchild-set"
  "$BASH" -c 'shopt -s nullglob; "$BASH" -c "shopt -p"' >"$observed_dir/grandchild-shopt"
  set +o >"$observed_dir/own-set"
  builtin declare -F >"$observed_dir/own-functions"
  printf '%s\n' "${FUNCNEST-未設定}" >"$observed_dir/own-funcnest"
  printf '%s\n' "${TMOUT-未設定}" >"$observed_dir/own-tmout"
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

# `hook_status_of` と同じようにフックを流し、終了コードを出す。フックが 0.1 秒ごとに `hook_wait_tries` 回見るうちに終わらなければ、
# フックをプロセスグループごと止めて `時間切れ` を出す。
#
# $1 書き出し場所
# $2 流すフック(写しのリポジトリのルートからのパス)
# $3.. `env` に渡すオプションと `<名前>=<値>`(無くてもよい)
time_limited_hook_status_of() {
  local observed="$1" pid tries
  mkdir -p "$observed" || return 1
  set -m
  hook_status_of "$@" >"$observed/hook-status" &
  pid=$!
  set +m
  for ((tries = 0; tries < hook_wait_tries; tries++)); do
    if ! kill -0 "$pid" 2>/dev/null; then
      wait "$pid"
      cat "$observed/hook-status"
      return 0
    fi
    sleep 0.1
  done
  kill -KILL -- "-$pid" 2>/dev/null
  wait "$pid" 2>/dev/null
  echo 時間切れ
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

# 流したフックの結果を出す。時間切れなら `時間切れ`、書き出し場所に `own-functions` が無ければ
# `検査が走らなかった(終了コード <n>)`、あれば `残った関数 <名前>` を出す。名前は、渡した名前のうちフック自身が持っていたものを並べ替えて
# `,` でつないだもので、1 つも無ければ `無し`。
#
# $1 書き出し場所
# $2 `hook_status_of` か `time_limited_hook_status_of` の出力
# $3.. 関数の名前
remaining_functions_answer_of() {
  local observed="$1" status="$2" names
  shift 2
  if [ "$status" = 時間切れ ]; then
    echo 時間切れ
    return 0
  fi
  if [ ! -f "$observed/own-functions" ]; then
    echo "検査が走らなかった(終了コード $status)"
    return 0
  fi
  names="$(
    awk 'NR == FNR { listed[$0] = 1; next } $3 in listed { print $3 }' <(printf '%s\n' "$@") "$observed/own-functions" |
      LC_ALL=C sort -u | paste -sd ',' -
  )"
  echo "残った関数 ${names:-無し}"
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
  differing_answer_of "$(differing_options_of "$default_shopt_options" "$1")"
}

# `set +o` の出力を、既定と違うオプションの答えの形で出す。
#
# $1 `set +o` の出力
set_options_answer_of() {
  differing_answer_of "$(differing_options_of "$default_set_options" "$1")"
}

# `declare -F` の出力が関数 `function_from_environment` を持てば `有り`、持たなければ `無し` を出す。
#
# $1 `declare -F` の出力
environment_function_answer_of() {
  function_answer_of function_from_environment "$1"
}

# `declare -F` の出力が関数 `function_from_bash_env` を持てば `有り`、持たなければ `無し` を出す。
#
# $1 `declare -F` の出力
bash_env_function_answer_of() {
  function_answer_of function_from_bash_env "$1"
}

# `declare -F` の出力が渡した名前の関数を持てば `有り`、持たなければ `無し` を出す。
#
# $1 関数の名前
# $2 `declare -F` の出力
function_answer_of() {
  local answer=無し
  awk -v name="$1" '$3 == name { found = 1 } END { exit found ? 0 : 1 }' <<<"$2" && answer=有り
  echo "$answer"
}

# 検査の子の bash とフック自身のシェルの、既定と違うオプションを `子 <答え> / 自身 <答え>` の形で出す。
#
# $1 書き出し場所
# $2 フックの終了コード
# $3 書き出したファイルの名前の、`child-`・`own-` に続く部分(`shopt`・`set`・`functions`(`declare -F`)のどれか)
# $4 中身を答えの形へ直す関数
child_and_own_answer_of() {
  printf '子 %s / 自身 %s\n' \
    "$(observed_answer_of "$1" "child-$3" "$2" "$4")" \
    "$(observed_answer_of "$1" "own-$3" "$2" "$4")"
}

# `run_check` に渡した引数の行のうち、テストのファイルの行数の検査(`harness/githooks/lib/test-file-length.sh`)へ渡した引数を、
# `,` でつないで出す。そうした行が無ければ `テストのファイルの行数の検査へ何も渡さなかった(終了コード <n>)`。
#
# $1 書き出し場所
# $2 フックの終了コード
test_file_length_arguments_of() {
  local arguments
  arguments="$(
    awk '{ for (k = 1; k < NF; k++) if ($k == "harness/githooks/lib/test-file-length.sh") print $(k + 1) }' "$1/run-check-args" 2>/dev/null |
      paste -sd ',' -
  )"
  if [ -z "$arguments" ]; then
    echo "テストのファイルの行数の検査へ何も渡さなかった(終了コード $2)"
    return 0
  fi
  echo "$arguments"
}

# `BASH_ENV` に渡すファイルを置く。読まれるたびに同じ 1 行を書き出し場所の `bash-env-reads` へ足し、export しない関数
# `function_from_bash_env` を定義する。置いたファイルのパスを出す。置けなければ 1 を返す。
#
# $1 書き出し場所(無ければ作る)
bash_env_file_of() {
  mkdir -p "$1" || return 1
  {
    printf 'echo 読んだ >>%q\n' "$1/bash-env-reads"
    echo 'function_from_bash_env() { :; }'
  } >"$1/bash-env" || return 1
  echo "$1/bash-env"
}

# 書き出し場所の `bash-env-reads` の行の数(`BASH_ENV` が読まれた回数)を、`0 回`・`1 回`・`2 回以上` のどれかで出す。
# `bash-env-reads` が無ければ `0 回`。書き出し場所に `own-shopt` が無ければ `検査が走らなかった(終了コード <n>)`。
#
# $1 書き出し場所
# $2 フックの終了コード
bash_env_reads_answer_of() {
  local count=0
  if [ ! -f "$1/own-shopt" ]; then
    echo "検査が走らなかった(終了コード $2)"
    return 0
  fi
  [ -f "$1/bash-env-reads" ] && count="$(wc -l <"$1/bash-env-reads")"
  count="${count//[[:space:]]/}"
  if [ "$count" -ge 2 ]; then
    echo '2 回以上'
    return 0
  fi
  echo "$count 回"
}

# `IFS` を改行とタブに絞る、`BASH_ENV` に渡すファイルを書き出し場所に置き、そのパスを出す。置けなければ 1 を返す。
#
# $1 書き出し場所(無ければ作る)
ifs_narrowing_bash_env_file_of() {
  mkdir -p "$1" || return 1
  cat >"$1/ifs-narrowing-bash-env" <<'BASH_ENV_FILE' || return 1
IFS=$'\n\t'
BASH_ENV_FILE
  echo "$1/ifs-narrowing-bash-env"
}

# 何かを付けて流したときの子の bash の環境の変数の名前のうち、何も付けずに流したときの子の bash の環境に無く、付けたものでもない
# 名前を、並べ替えて `,` でつないで出す。1 つも無ければ `無し`。どちらかの `child-exported` が無ければ
# `検査が走らなかった(終了コード <n>)`。
#
# $1 何かを付けて流したときの書き出し場所
# $2 そのときのフックの終了コード
# $3 何も付けずに流したときの書き出し場所
# $4.. 付けた変数の名前
added_exported_answer_of() {
  local observed="$1" status="$2" baseline="$3" names
  shift 3
  if [ ! -f "$observed/child-exported" ] || [ ! -f "$baseline/child-exported" ]; then
    echo "検査が走らなかった(終了コード $status)"
    return 0
  fi
  names="$(
    LC_ALL=C comm -23 <(LC_ALL=C sort -u "$observed/child-exported") \
      <( { cat "$baseline/child-exported"; printf '%s\n' "$@"; } | LC_ALL=C sort -u) |
      paste -sd ',' -
  )"
  echo "${names:-無し}"
}

# 既定の値のまま `readonly IFS` とする、`BASH_ENV` に渡すファイルを書き出し場所に置き、そのパスを出す。置けなければ 1 を返す。
#
# $1 書き出し場所(無ければ作る)
readonly_ifs_bash_env_file_of() {
  mkdir -p "$1" || return 1
  printf '%s\n' 'readonly IFS' >"$1/readonly-ifs-bash-env" || return 1
  echo "$1/readonly-ifs-bash-env"
}

# `readonly TMOUT=<tiny_timeout>` を置く、`BASH_ENV` に渡すファイルを書き出し場所に置き、そのパスを出す。置けなければ 1 を返す。
#
# $1 書き出し場所(無ければ作る)
readonly_timeout_bash_env_file_of() {
  mkdir -p "$1" || return 1
  printf 'readonly TMOUT=%s\n' "$tiny_timeout" >"$1/readonly-timeout-bash-env" || return 1
  echo "$1/readonly-timeout-bash-env"
}

# リポジトリの写しの `inherited-shell-state.sh` の、既定を尋ねる bash を起こす綴り(`exec -c "$BASH"`)を、写しのリポジトリの
# ルートから見て無い相対パスの bash(`./no-such-dir/bash`)を起こす綴りへ書き換える(`cases-fixtures.sh` の
# `place_unstartable_empty_env_bash_copy`)。
#
# $1 リポジトリのルート
#
# 戻り値: 綴りが写しの `inherited-shell-state.sh` に 1 つも無い・書き換えられなければ 1
break_inherited_shell_state_copy() {
  local lib="$1/harness/githooks/lib/inherited-shell-state.sh"
  place_unstartable_empty_env_bash_copy "$lib" "$lib.broken" || return 1
  mv -- "$lib.broken" "$lib"
}

# リポジトリの写しの `pre-push` の、既定の `set -o` を尋ねる bash を起こす綴り(`exec -c "$BASH"`)を、写しのリポジトリのルートから
# 見て無い相対パスの bash(`./no-such-dir/bash`)を起こす綴りへ書き換える(`cases-fixtures.sh` の `place_unstartable_empty_env_bash_copy`)。
#
# $1 リポジトリのルート
#
# 戻り値: 綴りが写しの `pre-push` に 1 つも無い・書き換えられなければ 1
break_pre_push_copy() {
  local hook="$1/harness/githooks/pre-push"
  place_unstartable_empty_env_bash_copy "$hook" "$hook.broken" || return 1
  mv -- "$hook.broken" "$hook"
}

# 書き出し場所の `hook-stderr` の xtrace の痕跡の行(1 つ以上の `+` と空白で始まる行)のうち、`+` と空白を除いた残りが渡した頭の
# どれかで始まるものの残りを、出た順に `,` でつないで出す。1 行も無ければ `無し`。書き出し場所に `own-shopt` が無ければ
# `検査が走らなかった(終了コード <n>)`。
#
# $1   書き出し場所
# $2   フックの終了コード
# $3.. 痕跡の頭
traced_commands_answer_of() {
  local observed="$1" status="$2" traced
  shift 2
  if [ ! -f "$observed/own-shopt" ]; then
    echo "検査が走らなかった(終了コード $status)"
    return 0
  fi
  traced="$(
    awk '
      NR == FNR { heads[++count] = $0; next }
      /^\++ / {
        traced_line = $0
        sub(/^\++ /, "", traced_line)
        for (k = 1; k <= count; k++) if (index(traced_line, heads[k]) == 1) { print traced_line; next }
      }
    ' <(printf '%s\n' "$@") "$observed/hook-stderr" | paste -sd ',' -
  )"
  echo "${traced:-無し}"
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
p5_label="P5 既定を尋ねる bash を起こせない inherited-shell-state.sh を読み込む pre-push は、標準エラーに pre-push: で始まる行を出し、検査を走らせずに終了コード 1 で終わる"
p23_label="P23 BASHOPTS を受け継いで起こされても、pre-push が起こした子の bash が立てた shopt は孫の bash へ渡らない"
q9_label="Q9 戻す処理を持たないフックを BASHOPTS=nocasematch で流すと、子の bash が立てた nullglob が、受け継いだ nocasematch と並んで孫の bash へ渡る(P23 の対照)"
p29_label="P29 BASH_COMPAT を付けずに BASHOPTS=compat43 だけで起こされても、pre-push が起こす検査の子の bash の BASH_COMPAT は 43"

if ! nocasematch_inherited_from_bashopts "$BASH"; then
  report_skipped_nocasematch_cases "$p0_label" "$p1_label" "$p2_label" "$p3_label" "$p23_label" "$p29_label" "$q9_label"
else
  raised_answer="$(listed_answer_of "$raised_options")"
  plain="$work/plain"
  plain_status="$(inheriting_hook_status_of "$plain" harness/githooks/plain-hook)"
  report "子 $raised_answer / 自身 $raised_answer" "$(child_and_own_answer_of "$plain" "$plain_status" shopt options_answer_of)" "$p0_label"

  inherited="$work/inherited"
  inherited_status="$(inheriting_hook_status_of "$inherited" harness/githooks/pre-push)"
  report 無し "$(observed_answer_of "$inherited" child-shopt "$inherited_status" options_answer_of)" "$p1_label"
  report 無し "$(observed_answer_of "$inherited" own-shopt "$inherited_status" options_answer_of)" "$p2_label"

  compat="$work/compat"
  compat_status="$(inheriting_hook_status_of "$compat" harness/githooks/pre-push BASH_COMPAT=43)"
  report 43 "$(observed_answer_of "$compat" child-compat "$compat_status")" "$p3_label"

  bashopts_compat="$work/bashopts-compat"
  bashopts_compat_status="$(hook_status_of "$bashopts_compat" harness/githooks/pre-push -u BASH_COMPAT BASHOPTS=compat43)"
  report 43 "$(observed_answer_of "$bashopts_compat" child-compat "$bashopts_compat_status")" "$p29_label"

  report 無し "$(observed_answer_of "$inherited" grandchild-shopt "$inherited_status" options_answer_of)" "$p23_label"
  nocasematch_plain="$work/nocasematch-plain"
  nocasematch_plain_status="$(hook_status_of "$nocasematch_plain" harness/githooks/plain-hook BASHOPTS=nocasematch)"
  report '2 個(nocasematch,nullglob)' \
    "$(observed_answer_of "$nocasematch_plain" grandchild-shopt "$nocasematch_plain_status" options_answer_of)" "$q9_label"
fi

compat_only="$work/compat-only"
compat_only_status="$(hook_status_of "$compat_only" harness/githooks/pre-push -u BASHOPTS BASH_COMPAT=43)"
report 43 "$(observed_answer_of "$compat_only" child-compat "$compat_only_status")" "$p4_label"

unstartable_expected='終了コード 1・標準エラーに pre-push: の行 有り・検査 走らなかった'
unstartable_repo="$work/unstartable-repo"
place_hook_repo "$unstartable_repo" || exit 1
if break_inherited_shell_state_copy "$unstartable_repo"; then
  enter_repo "$unstartable_repo"
  unstartable="$work/unstartable"
  unstartable_status="$(inheriting_hook_status_of "$unstartable" harness/githooks/pre-push)"
  report "$unstartable_expected" "$(unstartable_answer_of "$unstartable" "$unstartable_status")" "$p5_label"
else
  report "$unstartable_expected" '写しの inherited-shell-state.sh に書き換える綴り exec -c "$BASH" が無い' "$p5_label"
fi

p19_label="P19 既定の set -o を尋ねる bash を起こせない pre-push は、標準エラーに pre-push: で始まる行を出し、検査を走らせずに終了コード 1 で終わる"
unstartable_hook_repo="$work/unstartable-hook-repo"
place_hook_repo "$unstartable_hook_repo" || exit 1
if break_pre_push_copy "$unstartable_hook_repo"; then
  enter_repo "$unstartable_hook_repo"
  unstartable_hook="$work/unstartable-hook"
  unstartable_hook_status="$(hook_status_of "$unstartable_hook" harness/githooks/pre-push)"
  report "$unstartable_expected" "$(unstartable_answer_of "$unstartable_hook" "$unstartable_hook_status")" "$p19_label"
else
  report "$unstartable_expected" '写しの pre-push に書き換える綴り exec -c "$BASH" が無い' "$p19_label"
fi

enter_repo "$repo"

noglob="$work/noglob"
noglob_status="$(hook_status_of "$noglob" harness/githooks/pre-push SHELLOPTS=noglob)"
report crates/a/src "$(test_file_length_arguments_of "$noglob" "$noglob_status")" \
  "P6 SHELLOPTS=noglob を受け継いで起こされても、pre-push はテストのファイルの行数の検査へ crates/*/src を展開して渡す"
report 無し "$(observed_answer_of "$noglob" grandchild-set "$noglob_status" set_options_answer_of)" \
  "P13 SHELLOPTS=noglob を受け継いで起こされても、pre-push が起こした子の bash が立てた set -o は孫の bash へ渡らない"
noglob_plain="$work/noglob-plain"
noglob_plain_status="$(hook_status_of "$noglob_plain" harness/githooks/plain-hook SHELLOPTS=noglob)"
report '2 個(noclobber,noglob)' "$(observed_answer_of "$noglob_plain" grandchild-set "$noglob_plain_status" set_options_answer_of)" \
  "Q4 戻す処理を持たないフックを SHELLOPTS=noglob で流すと、子の bash が立てた noclobber が、受け継いだ noglob と並んで孫の bash へ渡る(P13 の対照)"

raised_set_answer="$(listed_answer_of "$raised_set_options")"
set_inherited="$work/set-inherited"
set_inherited_status="$(hook_status_of "$set_inherited" harness/githooks/pre-push SHELLOPTS="$raised_set_options")"
report 無し "$(observed_answer_of "$set_inherited" own-set "$set_inherited_status" set_options_answer_of)" \
  "P8 既定で立っていない set -o を SHELLOPTS で受け継いで起こされても、pre-push 自身は既定の set -o で走る"
report 無し "$(observed_answer_of "$set_inherited" child-set "$set_inherited_status" set_options_answer_of)" \
  "P9 既定で立っていない set -o を SHELLOPTS で受け継いで起こされても、pre-push が起こす検査の子の bash は既定の set -o で走る"
set_plain="$work/set-plain"
set_plain_status="$(hook_status_of "$set_plain" harness/githooks/plain-hook SHELLOPTS="$raised_set_options")"
report "子 $raised_set_answer / 自身 $raised_set_answer" "$(child_and_own_answer_of "$set_plain" "$set_plain_status" set set_options_answer_of)" \
  "Q1 戻す処理を持たないフックを同じように流すと、子の bash もフック自身も、既定と違う set -o が SHELLOPTS に並べたものと一致する(P8・P9・P25 の対照)"

other_root="$work/other-root"
mkdir -p "$other_root" || exit 1
other_root_git="BASH_FUNC_git%%=() { echo $(printf '%q' "$other_root"); }"
builtin_functions="$work/builtin-functions"
builtin_functions_status="$(
  hook_status_of "$builtin_functions" harness/githooks/pre-push SHELLOPTS=keyword:noglob \
    "$(silent_function_entry_of eval)" "$(silent_function_entry_of set)" "$(silent_function_entry_of export)" \
    "$(silent_function_entry_of exec)" \
    "$other_root_git"
)"
report 無し "$(observed_answer_of "$builtin_functions" own-set "$builtin_functions_status" set_options_answer_of)" \
  "P25 eval・set・export・exec と同じ名前の export された関数を受け継いで起こされても、pre-push 自身は既定の set -o で走る"
report crates/a/src "$(test_file_length_arguments_of "$builtin_functions" "$builtin_functions_status")" \
  "P26 別の根を出す git の export された関数を受け継いで起こされても、pre-push は根へ移ってテストのファイルの行数の検査へ crates/*/src を展開して渡す"

tiny_timeout_git="$work/tiny-timeout-git"
tiny_timeout_git_status="$(hook_status_of "$tiny_timeout_git" harness/githooks/pre-push TMOUT="$tiny_timeout" "$other_root_git")"
report crates/a/src "$(test_file_length_arguments_of "$tiny_timeout_git" "$tiny_timeout_git_status")" \
  "P35 TMOUT=$tiny_timeout と別の根を出す git の export された関数を受け継いで起こされても、pre-push は根へ移ってテストのファイルの行数の検査へ crates/*/src を展開して渡す"

readonly_timeout_git="$work/readonly-timeout-git"
readonly_timeout_file="$(readonly_timeout_bash_env_file_of "$readonly_timeout_git")" || exit 1
readonly_timeout_git_status="$(
  hook_status_of "$readonly_timeout_git" harness/githooks/pre-push BASH_ENV="$(bash_env_value_of "$readonly_timeout_file")" "$other_root_git"
)"
report crates/a/src "$(test_file_length_arguments_of "$readonly_timeout_git" "$readonly_timeout_git_status")" \
  "P36 readonly TMOUT=$tiny_timeout を置く BASH_ENV と別の根を出す git の export された関数を受け継いで起こされても、pre-push は根へ移ってテストのファイルの行数の検査へ crates/*/src を展開して渡す"

readonly_ifs_git="$work/readonly-ifs-git"
readonly_ifs_file="$(readonly_ifs_bash_env_file_of "$readonly_ifs_git")" || exit 1
readonly_ifs_git_status="$(hook_status_of "$readonly_ifs_git" harness/githooks/pre-push BASH_ENV="$(bash_env_value_of "$readonly_ifs_file")" "$other_root_git")"
report crates/a/src "$(test_file_length_arguments_of "$readonly_ifs_git" "$readonly_ifs_git_status")" \
  "P37 既定の値のまま readonly IFS とする BASH_ENV と別の根を出す git の export された関数を受け継いで起こされても、pre-push は根へ移ってテストのファイルの行数の検査へ crates/*/src を展開して渡す"

silent_builtins_git="$work/silent-builtins-git"
silent_builtins_git_status="$(
  hook_status_of "$silent_builtins_git" harness/githooks/pre-push "$(silent_function_entry_of declare)" "$(silent_function_entry_of unset)" \
    "$other_root_git" git=1
)"
report crates/a/src "$(test_file_length_arguments_of "$silent_builtins_git" "$silent_builtins_git_status")" \
  "P40 何もしない declare・unset の export された関数と、別の根を出す git の export された関数とそれと同じ名前の変数を受け継いで起こされても、pre-push は根へ移ってテストのファイルの行数の検査へ crates/*/src を展開して渡す"

glob_named_function="$(silent_function_entry_of 'a*')"
glob_named_plain="$work/glob-named-plain"
glob_named_plain_status="$(hook_status_of "$glob_named_plain" harness/githooks/plain-hook BASHOPTS=nullglob "$glob_named_function")"
report '残った関数 a*' "$(remaining_functions_answer_of "$glob_named_plain" "$glob_named_plain_status" 'a*')" \
  "Q14 戻す処理を持たないフックを、名前にパターンの字を持つ export された関数 a* と BASHOPTS=nullglob を付けて流すと、フック自身は a* を持つ(P38・P39 の対照)"

emacs="$work/emacs"
emacs_status="$(hook_status_of "$emacs" harness/githooks/pre-push SHELLOPTS=emacs)"
report 無し "$(observed_answer_of "$emacs" own-set "$emacs_status" set_options_answer_of)" \
  "P28 SHELLOPTS=emacs を受け継いで起こされても、pre-push 自身は emacs を立てずに走る"
emacs_plain="$work/emacs-plain"
emacs_plain_status="$(hook_status_of "$emacs_plain" harness/githooks/plain-hook SHELLOPTS=emacs)"
report '1 個(emacs)' "$(observed_answer_of "$emacs_plain" own-set "$emacs_plain_status" set_options_answer_of)" \
  "Q11 戻す処理を持たないフックを SHELLOPTS=emacs で流すと、フック自身は emacs を立てて走る(P28 の対照)"

posix="$work/posix"
posix_status="$(hook_status_of "$posix" harness/githooks/pre-push SHELLOPTS=posix)"
report 無し "$(observed_answer_of "$posix" child-set "$posix_status" set_options_answer_of)" \
  "P10 SHELLOPTS=posix を受け継いで起こされても、pre-push が起こす検査の子の bash は posix で走らない"
report 無し "$(observed_answer_of "$posix" own-set "$posix_status" set_options_answer_of)" \
  "P27 SHELLOPTS=posix を受け継いで起こされても、pre-push 自身は posix で走らない"
posix_plain="$work/posix-plain"
posix_plain_status="$(hook_status_of "$posix_plain" harness/githooks/plain-hook SHELLOPTS=posix)"
report '子 1 個(posix) / 自身 1 個(posix)' "$(child_and_own_answer_of "$posix_plain" "$posix_plain_status" set set_options_answer_of)" \
  "Q2 戻す処理を持たないフックを SHELLOPTS=posix で流すと、子の bash もフック自身も posix で走る(P10・P27 の対照)"

posixly_correct="$work/posixly-correct"
posixly_correct_status="$(hook_status_of "$posixly_correct" harness/githooks/pre-push POSIXLY_CORRECT=1)"
report 無し "$(observed_answer_of "$posixly_correct" child-set "$posixly_correct_status" set_options_answer_of)" \
  "P11 POSIXLY_CORRECT=1 を受け継いで起こされても、pre-push が起こす検査の子の bash は posix で走らない"
report 未設定 "$(observed_answer_of "$posixly_correct" child-posixly-correct "$posixly_correct_status")" \
  "P12 POSIXLY_CORRECT=1 を受け継いで起こされても、pre-push が起こす検査の子の環境に POSIXLY_CORRECT は無い"
posixly_correct_plain="$work/posixly-correct-plain"
posixly_correct_plain_status="$(hook_status_of "$posixly_correct_plain" harness/githooks/plain-hook POSIXLY_CORRECT=1)"
report '1 個(posix) / 1' \
  "$(observed_answer_of "$posixly_correct_plain" child-set "$posixly_correct_plain_status" set_options_answer_of) / $(observed_answer_of "$posixly_correct_plain" child-posixly-correct "$posixly_correct_plain_status")" \
  "Q3 戻す処理を持たないフックを POSIXLY_CORRECT=1 で流すと、子の bash は posix で走り、その POSIXLY_CORRECT は 1(P11・P12 の対照)"

bash_env="$work/bash-env"
bash_env_file="$(bash_env_file_of "$bash_env")" || exit 1
bash_env_status="$(hook_status_of "$bash_env" harness/githooks/pre-push BASH_ENV="$(bash_env_value_of "$bash_env_file")")"
report '1 回' "$(bash_env_reads_answer_of "$bash_env" "$bash_env_status")" \
  "P14 BASH_ENV を受け継いで起こされても、それが読まれるのは pre-push 自身が読む 1 回だけで、pre-push が起こす子・孫の bash は読まない"
report 無し "$(observed_answer_of "$bash_env" own-functions "$bash_env_status" bash_env_function_answer_of)" \
  "P22 BASH_ENV を受け継いで起こされても、pre-push 自身は、そのファイルが定義した export しない関数を持たない"
bash_env_plain="$work/bash-env-plain"
bash_env_plain_file="$(bash_env_file_of "$bash_env_plain")" || exit 1
bash_env_plain_status="$(hook_status_of "$bash_env_plain" harness/githooks/plain-hook BASH_ENV="$(bash_env_value_of "$bash_env_plain_file")")"
report '2 回以上 / 有り' \
  "$(bash_env_reads_answer_of "$bash_env_plain" "$bash_env_plain_status") / $(observed_answer_of "$bash_env_plain" own-functions "$bash_env_plain_status" bash_env_function_answer_of)" \
  "Q5 戻す処理を持たないフックを BASH_ENV を付けて流すと、フック自身のほかに子・孫の bash もそれを読み、フック自身はそのファイルが定義した関数を持つ(P14・P22 の対照)"

exported_function="$(silent_function_entry_of function_from_environment)"
function_inherited="$work/function-inherited"
function_inherited_status="$(hook_status_of "$function_inherited" harness/githooks/pre-push "$exported_function")"
report 無し "$(observed_answer_of "$function_inherited" own-functions "$function_inherited_status" environment_function_answer_of)" \
  "P15 export された関数を受け継いで起こされても、pre-push 自身はその関数を持たない"
report 無し "$(observed_answer_of "$function_inherited" child-functions "$function_inherited_status" environment_function_answer_of)" \
  "P16 export された関数を受け継いで起こされても、pre-push が起こす検査の子の bash はその関数を持たない"
function_plain="$work/function-plain"
function_plain_status="$(hook_status_of "$function_plain" harness/githooks/plain-hook "$exported_function")"
report '子 有り / 自身 有り' \
  "$(child_and_own_answer_of "$function_plain" "$function_plain_status" functions environment_function_answer_of)" \
  "Q6 戻す処理を持たないフックを export された関数を付けて流すと、子の bash もフック自身もその関数を持つ(P15・P16 の対照)"

returning_read="$(returning_function_entry_of read)"
silent_declare="$(silent_function_entry_of declare)"
silent_unset="$(silent_function_entry_of unset)"

read_inherited="$work/read-inherited"
read_inherited_status="$(time_limited_hook_status_of "$read_inherited" harness/githooks/pre-push "$returning_read" "$exported_function")"
report '残った関数 無し' "$(remaining_functions_answer_of "$read_inherited" "$read_inherited_status" read function_from_environment)" \
  "P30 0 を返す read の export された関数をほかの export された関数と受け継いで起こされても、pre-push は時間内に終わって検査を走らせ、自身はどちらも持たない"

declare_inherited="$work/declare-inherited"
declare_inherited_status="$(time_limited_hook_status_of "$declare_inherited" harness/githooks/pre-push "$silent_declare" "$exported_function")"
report '残った関数 無し' "$(remaining_functions_answer_of "$declare_inherited" "$declare_inherited_status" declare function_from_environment)" \
  "P31 何もしない declare の export された関数をほかの export された関数と受け継いで起こされても、pre-push は時間内に終わって検査を走らせ、自身はどちらも持たない"

unset_inherited="$work/unset-inherited"
unset_inherited_status="$(time_limited_hook_status_of "$unset_inherited" harness/githooks/pre-push "$silent_unset" "$exported_function")"
report '残った関数 無し' "$(remaining_functions_answer_of "$unset_inherited" "$unset_inherited_status" unset function_from_environment)" \
  "P32 何もしない unset の export された関数をほかの export された関数と受け継いで起こされても、pre-push は時間内に終わって検査を走らせ、自身はどちらも持たない"

narrowed_ifs="$work/narrowed-ifs"
narrowed_ifs_file="$(ifs_narrowing_bash_env_file_of "$narrowed_ifs")" || exit 1
narrowed_ifs_status="$(
  time_limited_hook_status_of "$narrowed_ifs" harness/githooks/pre-push BASH_ENV="$(bash_env_value_of "$narrowed_ifs_file")" "$exported_function"
)"
report '残った関数 無し' "$(remaining_functions_answer_of "$narrowed_ifs" "$narrowed_ifs_status" function_from_environment)" \
  "P33 IFS を改行とタブに絞る BASH_ENV と export された関数を受け継いで起こされても、pre-push は時間内に終わって検査を走らせ、自身はその関数を持たない"

builtin_names_plain="$work/builtin-names-plain"
builtin_names_plain_status="$(
  time_limited_hook_status_of "$builtin_names_plain" harness/githooks/plain-hook \
    "$returning_read" "$silent_declare" "$silent_unset" "$exported_function"
)"
report '残った関数 declare,function_from_environment,read,unset' \
  "$(remaining_functions_answer_of "$builtin_names_plain" "$builtin_names_plain_status" read declare unset function_from_environment)" \
  "Q12 戻す処理を持たないフックを read・declare・unset とほかの export された関数を付けて時間制限付きで流すと、フック自身はそれらをすべて持つ(P30〜P33 の対照)"

report 0 "$(env "$returning_read" "$BASH" -c 'read -r line </dev/null; echo "$?"')" \
  "Q15 0 を返す read の export された関数を受け継いだ素の bash では、読む行の無い read が 0 を返す(P30 の対照)"

xtrace="$work/xtrace"
xtrace_status="$(hook_status_of "$xtrace" harness/githooks/pre-push -u PS4 SHELLOPTS=xtrace)"
report 無し "$(
  traced_commands_answer_of "$xtrace" "$xtrace_status" 'git rev-parse --show-toplevel' 'cd ' \
    '. harness/githooks/lib/inherited-shell-state.sh' 'reset_inherited_shell_state '
)" \
  "P34 SHELLOPTS=xtrace を受け継いで起こされても、pre-push の標準エラーに、最初の文より後ろの根へ移る行・lib を読む行・戻す行の xtrace の痕跡は無い"
xtrace_plain="$work/xtrace-plain"
xtrace_plain_status="$(hook_status_of "$xtrace_plain" harness/githooks/plain-hook -u PS4 SHELLOPTS=xtrace)"
report '. harness/githooks/lib/check-tally.sh' \
  "$(traced_commands_answer_of "$xtrace_plain" "$xtrace_plain_status" '. harness/githooks/lib/check-tally.sh')" \
  "Q13 戻す処理を持たないフックを SHELLOPTS=xtrace で流すと、フックの標準エラーに check-tally.sh を読む行の xtrace の痕跡がある(P34 の対照)"

limits="$work/limits"
limits_status="$(hook_status_of "$limits" harness/githooks/pre-push FUNCNEST=1 TMOUT=5)"
report 未設定 "$(observed_answer_of "$limits" child-funcnest "$limits_status")" \
  "P17 FUNCNEST=1 を受け継いで起こされても、pre-push が起こす検査の子の環境に FUNCNEST は無い"
report 未設定 "$(observed_answer_of "$limits" child-tmout "$limits_status")" \
  "P18 TMOUT=5 を受け継いで起こされても、pre-push が起こす検査の子の環境に TMOUT は無い"
report 未設定 "$(observed_answer_of "$limits" own-funcnest "$limits_status")" \
  "P20 FUNCNEST=1 を受け継いで起こされても、pre-push 自身の FUNCNEST は未設定"
report 未設定 "$(observed_answer_of "$limits" own-tmout "$limits_status")" \
  "P21 TMOUT=5 を受け継いで起こされても、pre-push 自身の TMOUT は未設定"
limits_plain="$work/limits-plain"
limits_plain_status="$(hook_status_of "$limits_plain" harness/githooks/plain-hook FUNCNEST=1 TMOUT=5)"
report '子 1・5 / 自身 1・5' \
  "子 $(observed_answer_of "$limits_plain" child-funcnest "$limits_plain_status")・$(observed_answer_of "$limits_plain" child-tmout "$limits_plain_status") / 自身 $(observed_answer_of "$limits_plain" own-funcnest "$limits_plain_status")・$(observed_answer_of "$limits_plain" own-tmout "$limits_plain_status")" \
  "Q8 戻す処理を持たないフックを FUNCNEST=1・TMOUT=5 で流すと、子の bash もフック自身もそれぞれ 1・5 を持つ(P17・P18・P20・P21 の対照)"

baseline="$work/baseline"
hook_status_of "$baseline" harness/githooks/pre-push >/dev/null
allexport="$work/allexport"
allexport_status="$(hook_status_of "$allexport" harness/githooks/pre-push SHELLOPTS=allexport)"
report 無し "$(added_exported_answer_of "$allexport" "$allexport_status" "$baseline" SHELLOPTS)" \
  "P24 SHELLOPTS=allexport を受け継いで起こされても、pre-push が起こす検査の子の環境に、何も付けずに流したときに無い変数は無い"
baseline_plain="$work/baseline-plain"
hook_status_of "$baseline_plain" harness/githooks/plain-hook >/dev/null
allexport_plain="$work/allexport-plain"
allexport_plain_status="$(hook_status_of "$allexport_plain" harness/githooks/plain-hook SHELLOPTS=allexport)"
report observed_dir "$(added_exported_answer_of "$allexport_plain" "$allexport_plain_status" "$baseline_plain" SHELLOPTS)" \
  "Q10 戻す処理を持たないフックを SHELLOPTS=allexport で流すと、子の bash の環境に、何も付けずに流したときに無い変数がある(P24 の対照)"

silent_lib_repo="$work/silent-lib-repo"
place_hook_repo "$silent_lib_repo" || exit 1
printf '%s\n' 'reset_inherited_shell_state() { return 0; }' >"$silent_lib_repo/harness/githooks/lib/inherited-shell-state.sh" || exit 1
enter_repo "$silent_lib_repo"
for glob_case in P38:nullglob P39:failglob; do
  glob_option="${glob_case#*:}"
  glob_named="$work/glob-named-$glob_option"
  glob_named_status="$(hook_status_of "$glob_named" harness/githooks/pre-push BASHOPTS="$glob_option" "$glob_named_function")"
  report '残った関数 無し' "$(remaining_functions_answer_of "$glob_named" "$glob_named_status" 'a*')" \
    "${glob_case%%:*} 何もしない inherited-shell-state.sh を置いたリポジトリで、名前にパターンの字を持つ export された関数 a* と BASHOPTS=$glob_option を受け継いで起こされても、pre-push 自身は a* を持たない"
done

no_lib_repo="$work/no-lib-repo"
place_hook_repo "$no_lib_repo" || exit 1
rm -f -- "$no_lib_repo/harness/githooks/lib/inherited-shell-state.sh" || exit 1
enter_repo "$no_lib_repo"
no_lib_expected='終了コード 1・標準エラーに pre-push: の行 有り・検査 走らなかった'
no_lib_posix="$work/no-lib-posix"
no_lib_posix_status="$(hook_status_of "$no_lib_posix" harness/githooks/pre-push SHELLOPTS=posix)"
report "$no_lib_expected" "$(unstartable_answer_of "$no_lib_posix" "$no_lib_posix_status")" \
  "P7 SHELLOPTS=posix を受け継いで inherited-shell-state.sh を読めない pre-push は、標準エラーに pre-push: で始まる行を出し、検査を走らせずに終了コード 1 で終わる"
no_lib="$work/no-lib"
no_lib_status="$(hook_status_of "$no_lib" harness/githooks/pre-push)"
report "$no_lib_expected" "$(unstartable_answer_of "$no_lib" "$no_lib_status")" \
  "Q7 SHELLOPTS を付けずに inherited-shell-state.sh を読めない pre-push は、標準エラーに pre-push: で始まる行を出し、検査を走らせずに終了コード 1 で終わる(P7 の対照)"

exit "$cases_failed"
