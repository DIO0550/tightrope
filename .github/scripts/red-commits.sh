#!/usr/bin/env bash
#
# PR の範囲(`<base>..<head>`)の中で Red の印を持つコミットを、完全なハッシュで 1 行に 1 つ出す。
# 2 で終わるときも、途中までのハッシュを出していることがある。
# git は呼んだ側のカレントのリポジトリへ打つ。
#
# 使い方:
#   bash .github/scripts/red-commits.sh <base> <head>
#
# Red の印は、コミットメッセージの最後の段落のトレーラ `TDD: red`。キーの大文字小文字は区別せず、
# 値は `red` と完全に一致するものだけを拾う(`Red` や `red extra` は拾わない)。
# 判定表は `.github/scripts/red-commits-cases.sh`。
#
# 終了コード:
#   0 = 拾い終えた(Red が 0 件でも 0)
#   2 = 引数が 2 つでない・引数をコミットへ解決できない(空・存在しない revision)・浅いクローン・浅いクローンかを
#       git から読めない・`git log` が失敗した・Red の印のコミットを出し切れない(選ぶ awk が失敗した・標準出力へ
#       書けない)・既定のシェルオプションへ戻せない。どれも理由を標準エラーに出す
#   127 = 読み込む `harness/githooks/lib/inherited-shell-state.sh` / `lib/usage.sh` / `lib/commit-range.sh` を
#         読み込めない

scripts_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 127
command . "$scripts_dir/../../harness/githooks/lib/inherited-shell-state.sh" || exit 127
reset_inherited_shell_state red-commits || exit 2
set -uo pipefail
. "$scripts_dir/lib/usage.sh" || exit 127
. "$scripts_dir/lib/commit-range.sh" || exit 127

[ $# -eq 2 ] || usage

# Why: 浅いクローンでは切れた先の Red を黙って取りこぼす。理由を出すのは、出力が空なのを「Red が 0 件」と
# 読み違えさせないため。
stop_if_shallow_clone Red

base="$(commit_of '<base>' "$1")" || exit 2
head="$(commit_of '<head>' "$2")" || exit 2

# 1 コミットにつき、ハッシュの行に続けて TDD のトレーラの値を 1 つずつ、行頭にタブを付けた行で出す。
# Why(値ごとに 1 行): 値はタブを含みうるので、タブで割ると `green<TAB>red` を `red` と取り違える。
# `unfold` した値は改行を含まないので、行で区切れば git が読んだ値の境界が保たれる。
# Why not(値を NUL で区切る): bash の変数に NUL は入らず、awk が NUL を区切りに使えるかも POSIX で決まっていない。
# Why(`unfold`): 無いと、折り返した `TDD: red` と継続行が別の値に割れ、`red` だけの値として拾ってしまう。
log="$(git log --reverse --format='%H%n%x09%(trailers:key=TDD,valueonly,unfold,separator=%x0a%x09)' \
  "$base..$head" --)" || {
  echo "red-commits: $base..$head のコミットを辿れない" >&2
  exit 2
}

# Why not(1 つ目の値だけ見る): TDD のトレーラを 2 つ持つコミットの 2 つ目の `red` を取りこぼす。
awk '
  !/^\t/ { commit = $0; picked = 0; next }
  picked { next }
  substr($0, 2) == "red" { print commit; picked = 1 }
' <<<"$log" || {
  echo "red-commits: $base..$head の Red の印のコミットを出し切れない" >&2
  exit 2
}
