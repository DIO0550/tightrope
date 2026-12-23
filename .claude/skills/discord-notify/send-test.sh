#!/usr/bin/env bash
# send.sh の割り方のテスト。DISCORD_DRY_RUN=1 で送らずに、割った 1 通ごとの文字数を見る。
set -u
# push のたびに走るので、send.sh の DISCORD_DRY_RUN の分岐が壊れていても、テストの本文を本物の Discord へ送らせない。未設定なら
# send.sh は curl を呼ぶ前に止まる。
unset DISCORD_WEBHOOK_URL
CDPATH= cd -- "$(dirname -- "$0")" || exit 1
source "../../hooks/lib/cases-fixtures.sh" || exit 1
fail=0

run() { printf '%s' "$1" | DISCORD_DRY_RUN=1 bash ./send.sh; }
expect() { # <名前> <期待する出力> <実際の出力>
  if [ "$2" = "$3" ]; then
    echo "ok: $1"
    return 0
  fi
  failed_test_line_of "$1" "「$2」ではなく「$3」"
  fail=1
}

short="$(printf 'a%.0s' $(seq 1 100))"
expect "上限に収まる本文は 1 通で送る" "chunk 1/1: 100" "$(run "$short")"

# C.UTF-8 の無い端末では、親のロケールによって send.sh の bash が「あ」を 3 文字と数えるので、このケースだけを飛ばす。ロケールの名前は
# send.sh から読まずにここへ書く。send.sh の LC_ALL の行が壊れたときは、飛ばさずに FAIL にするため。
characters_label="2000 文字を超える本文は行の境界で割る（文字数で数える）"
counted_characters="$(bash -c 'export LC_ALL=C.UTF-8; one=あ; echo "${#one}"' 2>/dev/null)"
if [ "$counted_characters" != 1 ]; then
  report_skipped_cases 'LC_ALL を C.UTF-8 にした bash が「あ」を 1 文字と数える、が成り立たない' "$characters_label"
else
  line="$(printf 'あ%.0s' $(seq 1 1000))"
  expect "$characters_label" \
    $'chunk 1/2: 1006\nchunk 2/2: 1006' "$(run "$line"$'\n'"$line")"
fi

long="$(printf 'b%.0s' $(seq 1 2500))"
expect "1 行が上限を超えるときだけ行の途中で切る" \
  $'chunk 1/2: 1906\nchunk 2/2: 606' "$(run "$long")"

printf '' | DISCORD_DRY_RUN=1 bash ./send.sh >/dev/null 2>&1
expect "空の本文は送らず失敗する" 1 "$?"
exit "$fail"
