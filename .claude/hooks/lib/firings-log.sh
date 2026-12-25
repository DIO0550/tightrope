#!/usr/bin/env bash
#
# スキル・サブエージェントの発火ログのパス。コードで組み立てるのは、書く `record-firings.sh` と読む
# `block-parent-session-edit.sh` の 2 本で、この 2 本の間で組み立てを割らないために 1 箇所に置く。
# `harness-record` の SKILL.md と `.claude/hooks/README.md` で手で打つコマンドは、パスをリテラルで書いている。
# 発火ログを直接読む判定表(`lib/parent-session-edit-cases.sh` の PR4)も、この lib を読まずにパスをリテラルで書く(読むと、この lib が
# 無いときに判定表が `NG` を出さずに止まり、`.claude/hooks/README.md`「配線」の、部品が無いと判定表が `NG` になる約束が崩れる)。

# セッションの発火ログのパスを出す。
#
# $1 session_id(空なら `unknown`。末尾の改行も綴りに入るので、書く側と読む側は同じく `lib/hook-input.sh` の `extracted_value_of` で受けた値を渡す)
# 出力: `${TMPDIR:-/tmp}/tightrope-firings-<session_id>.log`
firings_log_path() {
  printf '%s' "${TMPDIR:-/tmp}/tightrope-firings-${1:-unknown}.log"
}
