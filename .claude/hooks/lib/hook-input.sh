#!/usr/bin/env bash
#
# フックが標準入力の JSON から文字列の値を取り出す `extract`(出す)と `extracted_value_of`(変数に入れる)。source したうえで、標準入力を
# `input` に入れてから呼ぶ。使う側は `.claude/hooks/README.md`「配線」の `lib/hook-input.sh` の行。
#
# jq を使わず、生の JSON への正規表現で取り出す。jq の無い環境で黙って落ちると判定ごと消えるので、
# bash の組み込みだけで完結させる。同じキーが 2 回以上現れたら最初の一致を採る。値の中の `"` は
# `\"` にエスケープされているので、文字列の中に同じ綴りのキーがあっても当たらない。
#
# 出す値は、値の中の逃がしを JSON の規則どおりに戻したもの(`unescaped_json_string_of`)。戻すのは `\"`・`\\`・`\/`・`\b`・`\f`・
# `\n`・`\r`・`\t`・`\uXXXX`(16 進は大文字・小文字とも。サロゲートの対は 1 字に)で、戻せない綴り(JSON の文法の外の `\x`、`\u` の後ろが
# 16 進 4 桁でないもの、`\u0000`、対にならないサロゲート)は字のまま残す。戻した値は改行・タブ・制御文字を含みうる。
#
# 入力は JSON として正しい(文字列の中に生の制御文字が無い)ことを前提にし、戻す途中の番兵に U+0001 と U+0002 を使う。生の U+0001 は
# `\` に、生の U+0002 は `\u` の区切りに読み違える。受け継いだ nocasematch の下では `\N`・`\T` なども改行・タブに、`\U0041` なども `A` に戻る(フックは
# `BASHOPTS` のシェルオプションを戻さない。`.claude/hooks/README.md`「受け継いだシェルの設定を戻す」)。

# `input` の JSON から、キーに対応する文字列の値を出す。
#
# $1 キー
# 出力: 最初に当たったキーの値の逃がしを戻したもの。当たらなければ何も出さない(終了コードは 1)。呼ぶ側がコマンド置換で受けると、末尾の改行は落ちる
# (末尾の改行まで要るなら `extracted_value_of`)
extract() {
  extracted_value_of "$1" || return 1
  printf '%s' "$extracted_value"
}

# `input` の JSON から、キーに対応する文字列の値を取り出し、変数 `extracted_value` に入れる(出さずに変数に入れるので、`extract` を
# コマンド置換で受けると落ちる末尾の改行も残る)。呼ぶたびに上書きするので、呼ぶ側は次に呼ぶ前に自分の変数へ移す。
#
# $1 キー
# 最初に当たったキーの値の逃がしを戻したものを入れる。当たらなければ空を入れて 1 を返す
extracted_value_of() {
  local pattern="\"$1\"[[:space:]]*:[[:space:]]*\"(([^\"\\\\]|\\\\.)*)\""
  extracted_value=''
  [[ "$input" =~ $pattern ]] || return 1
  unescaped_json_string_of "${BASH_REMATCH[1]}"
  extracted_value="$unescaped_json_string"
}

# JSON の文字列の中身の逃がしを戻し、変数 `unescaped_json_string` に入れる(コマンド置換を通すと末尾の改行が落ちるので、出さずに
# 変数に入れる)。戻す綴りと字のまま残す綴りは、このファイルの冒頭。受け継いだロケールによらず、バイト単位(`LC_ALL=C`)で戻す
# (逃がしの綴りはどれも ASCII で、UTF-8 の 2 バイト目以降に同じバイトは現れない)。
#
# $1 JSON の文字列の中身(前後の `"` を除いた綴り)
unescaped_json_string_of() {
  local text="$1" pieces piece next code low_code i noglob_was_set=no
  local is_high_surrogate is_low_surrogate_next is_surrogate_pair is_lone_code_point
  local hex4_glob='[[:xdigit:]][[:xdigit:]][[:xdigit:]][[:xdigit:]]'
  local LC_ALL=C
  text="${text//\\\\/$'\001'}"
  text="${text//\\u/$'\002'}"
  text="${text//\\\"/\"}"
  text="${text//\\\//\/}"
  text="${text//\\b/$'\b'}"
  text="${text//\\f/$'\f'}"
  text="${text//\\n/$'\n'}"
  text="${text//\\r/$'\r'}"
  text="${text//\\t/$'\t'}"
  text="${text//$'\001'/\\}"
  [[ "$-" == *f* ]] && noglob_was_set=yes
  set -f
  local IFS=$'\002'
  text+=$'\002'
  pieces=($text)
  [ "$noglob_was_set" = yes ] || set +f
  unescaped_json_string="${pieces[0]}"
  for ((i = 1; i < ${#pieces[@]}; i++)); do
    piece="${pieces[i]}"
    next="${pieces[i + 1]:-}"
    code=-1
    low_code=-1
    [[ "${piece:0:4}" == $hex4_glob ]] && code=$((16#${piece:0:4}))
    [[ "${next:0:4}" == $hex4_glob ]] && low_code=$((16#${next:0:4}))
    is_high_surrogate=$((code >= 0xD800 && code <= 0xDBFF))
    is_low_surrogate_next=$((${#piece} == 4 && low_code >= 0xDC00 && low_code <= 0xDFFF))
    is_surrogate_pair=$((is_high_surrogate && is_low_surrogate_next))
    is_lone_code_point=$((code > 0 && (code < 0xD800 || code > 0xDFFF)))
    if ((is_surrogate_pair)); then
      append_utf8_bytes $((0x10000 + ((code - 0xD800) << 10) + (low_code - 0xDC00)))
      unescaped_json_string+="${next:4}"
      i=$((i + 1))
      continue
    fi
    if ((is_lone_code_point)); then
      append_utf8_bytes "$code"
      unescaped_json_string+="${piece:4}"
      continue
    fi
    unescaped_json_string+="\\u$piece"
  done
}

# 符号位置を UTF-8 のバイト列にして、変数 `unescaped_json_string` の後ろに足す。ロケールに頼らず、`printf` の `\xHH` で組む。
#
# $1 符号位置(1〜0x10FFFF の整数)
append_utf8_bytes() {
  local code="$1" format bytes
  if ((code < 0x80)); then
    printf -v format '\\x%02x' "$code"
  elif ((code < 0x800)); then
    printf -v format '\\x%02x\\x%02x' $((0xC0 | code >> 6)) $((0x80 | (code & 0x3F)))
  elif ((code < 0x10000)); then
    printf -v format '\\x%02x\\x%02x\\x%02x' $((0xE0 | code >> 12)) $((0x80 | (code >> 6 & 0x3F))) $((0x80 | (code & 0x3F)))
  else
    printf -v format '\\x%02x\\x%02x\\x%02x\\x%02x' $((0xF0 | code >> 18)) $((0x80 | (code >> 12 & 0x3F))) \
      $((0x80 | (code >> 6 & 0x3F))) $((0x80 | (code & 0x3F)))
  fi
  printf -v bytes "$format"
  unescaped_json_string+="$bytes"
}
