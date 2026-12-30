#!/usr/bin/env bash
#
# 呼んだスクリプトの冒頭にある「使い方:」の節を標準エラーへ出し、exit 2 で終わる。source して使う。
#
# 読むのは source した側の `$0`(このファイルではなく、走っているスクリプト)。節は `# 使い方:` の
# 行から、次の `#` だけの行まで。
#
# 使う側(どれも source して `usage` を呼ぶ)
# - .github/scripts/check-red-commits.sh: 引数の数が違えば呼ぶ
# - .github/scripts/check-timeout-minutes.sh: 引数か環境変数が受け付ける形でなければ呼ぶ
# - .github/scripts/lock-publish-age.sh: 引数の数が違えば呼ぶ
# - .github/scripts/red-commits.sh: 引数の数が違えば呼ぶ
# - .github/scripts/upsert-sticky-comment.sh: 引数か環境変数が受け付ける形でなければ呼ぶ

usage() {
  sed -n '/^# 使い方:/,/^#$/p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}
