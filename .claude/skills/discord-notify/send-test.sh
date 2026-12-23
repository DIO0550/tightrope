#!/usr/bin/env bash
# send.sh の割り方と送り方のテスト。割り方は、DISCORD_DRY_RUN=1 で送らずに、割った 1 通ごとの文字数を見る。送り方は、Discord の代わりに
# 状態を返す偽の curl の下で、終了コード・標準エラーに出す何通目かと、curl を呼んだ回数・渡した URL・ヘッダー・本文を見る。
set -u
# push のたびに走るので、send.sh の DISCORD_DRY_RUN の分岐が壊れていても、テストの本文を本物の Discord へ送らせない。未設定なら
# send.sh は curl を呼ぶ前に止まる。URL が要る送り方のケースは、ダミーの URL と、PATH の先頭に置いた偽の curl で走らせる。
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

expect "上限を 1 文字超える 1 行は、上限で切って 2 通に分ける" \
  $'chunk 1/2: 1906\nchunk 2/2: 7' "$(run "${long:0:1901}")"
expect "上限の 2 倍を超える 1 行は、上限ごとに切って 3 通に分ける" \
  $'chunk 1/3: 1906\nchunk 2/3: 1906\nchunk 3/3: 206' "$(run "$(printf 'c%.0s' $(seq 1 4000))")"
expect "短い行の後ろに上限を超える行が続いても、行の順を保つ" \
  $'chunk 1/3: 16\nchunk 2/3: 1906\nchunk 3/3: 606' "$(run "${short:0:10}"$'\n'"$long")"
expect "上限に収まる 2 行は、改行でつないで 1 通にまとめる" \
  "chunk 1/1: 201" "$(run "$short"$'\n'"$short")"
expect "改行を含めてちょうど上限になる 2 行は 1 通にまとめる" \
  "chunk 1/1: 1900" "$(run "${long:0:950}"$'\n'"${long:0:949}")"
expect "改行を含めると上限を 1 文字超える 2 行は 2 通に分ける" \
  $'chunk 1/2: 956\nchunk 2/2: 956' "$(run "${long:0:950}"$'\n'"${long:0:950}")"

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT
webhook_url=https://discord.invalid/webhook

# 呼ばれるたびに、渡された URL を calls へ 1 行、-H のヘッダーを headers へ、-d の本文を payloads へ足す偽の curl。本物と同じく、
# 状態は -w で求められたときだけ出す。出す状態は、FAKE_CURL_STATUSES に空白区切りで並べたうち呼ばれた回数の番目のもので、並べた数より多く
# 呼ばれたら最後のもの。
place_program "$work/bin/curl" <<'SH' || exit 1
url=""
written_format=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    -d) printf '%s\n' "$2" >>"$FAKE_CURL_RECORDS/payloads"; shift ;;
    -H) printf '%s\n' "$2" >>"$FAKE_CURL_RECORDS/headers"; shift ;;
    -w) written_format="$2"; shift ;;
    -o) shift ;;
    -*) ;;
    *) url="$1" ;;
  esac
  shift
done
printf '%s\n' "$url" >>"$FAKE_CURL_RECORDS/calls"
statuses=($FAKE_CURL_STATUSES)
called=$(($(wc -l <"$FAKE_CURL_RECORDS/calls")))
[ "$called" -le "${#statuses[@]}" ] || called="${#statuses[@]}"
[ "$written_format" != '%{http_code}' ] || printf '%s' "${statuses[called - 1]}"
SH

# 本文の中身を見ないケースのための、どう呼ばれても `{}` を出して成功する偽の jq。jq が無い環境でも、それらのケースを飛ばさずに走らせる。
place_program "$work/bin/jq" <<<"echo '{}'" || exit 1

# ダミーの URL と偽の curl で send.sh を走らせ、`終了コード=<n> curl=<呼んだ回数> 回` を出す。偽の curl の記録(calls・headers・
# payloads)と send.sh の標準エラー(stderr)は、呼ぶたびに空にしてから $work に残す。`$work/bin/jq` に偽の jq を置いている間は、
# payloads に入るのは本文ではなく偽の jq が出すもの。
sending_answer_of() { # <DISCORD_DRY_RUN の値> <偽の curl が呼ばれた順に返す状態(空白区切り。足りなければ最後のものを繰り返す)> <本文>
  local ended
  : >"$work/calls"
  : >"$work/headers"
  : >"$work/payloads"
  printf '%s' "$3" |
    PATH="$work/bin:$PATH" FAKE_CURL_RECORDS="$work" FAKE_CURL_STATUSES="$2" DISCORD_DRY_RUN="$1" \
      DISCORD_WEBHOOK_URL="$webhook_url" bash ./send.sh >/dev/null 2>"$work/stderr"
  ended=$?
  echo "終了コード=$ended curl=$(($(wc -l <"$work/calls"))) 回"
}

expect "DISCORD_DRY_RUN=1 なら、URL があっても curl を 1 回も呼ばない" \
  "終了コード=0 curl=0 回" "$(sending_answer_of 1 204 "$long")"
expect "2xx が返れば、割ったすべてを DISCORD_WEBHOOK_URL へ送って成功する" \
  "終了コード=0 curl=2 回"$'\n'"$webhook_url"$'\n'"$webhook_url" \
  "$(sending_answer_of "" 204 "$long"; cat "$work/calls")"
expect "2xx 以外が返れば、残りを送らず、何通目かを標準エラーに出して失敗する" \
  $'終了コード=1 curl=1 回\n1/2' \
  "$(sending_answer_of "" 400 "$long"; grep -oE '[0-9]+/[0-9]+' "$work/stderr")"
expect "500 が返っても、残りを送らず、何通目かを標準エラーに出して失敗する" \
  $'終了コード=1 curl=1 回\n1/2' \
  "$(sending_answer_of "" 500 "$long"; grep -oE '[0-9]+/[0-9]+' "$work/stderr")"
expect "3 通のうち 2 通目で 2xx 以外が返れば、3 通目を送らず、2/3 を標準エラーに出して失敗する" \
  $'終了コード=1 curl=2 回\n2/3' \
  "$(sending_answer_of "" "204 500" "$long$long"; grep -oE '[0-9]+/[0-9]+' "$work/stderr")"
expect "本文が JSON であることを、Content-Type のヘッダーで伝えて送る" \
  $'終了コード=0 curl=1 回\nContent-Type: application/json' \
  "$(sending_answer_of "" 204 "$short"; cat "$work/headers")"

# 2 通目の本文でだけ、JSON を出してから 1 で終わる偽の jq に置き換える。標準エラーには何も出さないので、下の照らす `jq` は send.sh が出したもの。
place_program "$work/bin/jq" <<'SH' || exit 1
echo '{}'
[[ "$*" != *'(2/3)'* ]]
SH
expect "3 通のうち 2 通目で jq が落ちれば、2 通目から先を送らず、2/3 と jq を標準エラーに出して失敗する" \
  $'終了コード=1 curl=1 回\n2/3\njq' \
  "$(sending_answer_of "" 204 "$long$long"; grep -oE '[0-9]+/[0-9]+|jq' "$work/stderr")"

# ここから下は偽の jq を使わない。jq が無いケースは、send.sh と偽の curl が使うものだけを並べた PATH で走らせる。
rm -- "$work/bin/jq" || exit 1
mkdir "$work/no-jq" || exit 1
for tool in bash cat wc; do
  ln -s "$(command -v "$tool")" "$work/no-jq/$tool" || exit 1
done
expect "jq が無ければ、curl を 1 回も呼ばず、何通目かを標準エラーに出して失敗する" \
  $'終了コード=1 curl=0 回\n1/2' \
  "$(PATH="$work/no-jq" sending_answer_of "" 204 "$long"; grep -oE '[0-9]+/[0-9]+' "$work/stderr")"

content_label="割った 1 通ごとに、(i/n) の行と本文の行を content に入れた JSON を、空行と行頭の字下げを保って送る"
single_content_label="1 通で収まる本文は、(i/n) の行を付けずにそのまま content に入れた JSON で送る"
if ! command -v jq >/dev/null 2>&1; then
  report_skipped_cases "jq が無い" "$content_label" "$single_content_label"
else
  sending_answer_of "" 200 'a "b" \c'$'\n\n'"  d"$'\n'"${long:0:1900}" >/dev/null
  expect "$content_label" \
    '{"content":"(1/2)\na \"b\" \\c\n\n  d"}'$'\n''{"content":"(2/2)\n'"${long:0:1900}"'"}' \
    "$(jq -c . "$work/payloads")"
  sending_answer_of "" 200 'e "f" \g'$'\n'"  h" >/dev/null
  expect "$single_content_label" '{"content":"e \"f\" \\g\n  h"}' "$(jq -c . "$work/payloads")"
fi

printf '' | DISCORD_DRY_RUN=1 bash ./send.sh >/dev/null 2>&1
expect "空の本文は送らず失敗する" 1 "$?"
exit "$fail"
