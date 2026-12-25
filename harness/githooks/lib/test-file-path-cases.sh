#!/usr/bin/env bash
#
# <根> の下の `*.rs` を awk へ渡す走査(`test-file-path.sh` の `awk_rs_files_under`)の判定表。
#
# 使い方: bash harness/githooks/lib/test-file-path-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# F1〜F9・F12 は関数をこのファイルから直に呼び、awk のプログラムはどのケースも `"$test_file_path_awk"'<プログラム>'` の形で連結して
# 渡す。根はそれらのケースごとに使い捨ての木(`$work`)の下に置く。awk のプログラムの `{}` は、ケースのデータとして変数に置いて
# 連結する。F10・F11 は `awk_rs_files_under` を呼ばず、根も置かずに、F9 が置いた偽の xargs を直に走らせる。
#
# ケース
# - F1: プログラムが `{}`(空の本体の関数・空の動作)を含んでも、根の下の `*.rs` をすべて読む(下のディレクトリのものも。
#   `*.rs` でないファイルは読まない)
# - F2: `-v` の値が `{}` を含んでも、その値を awk へ渡す
# - F3: 根の下に `*.rs` が無ければ awk を走らせず(BEGIN・END も)、標準入力も読まない
# - F4: `-` で始まる名前・`=` を含む名前も、ファイルとして読む。FILENAME は `./` 始まり
# - F5: 空白・改行を含む名前も、1 つのファイルとして読む
# - F6: awk が 0 以外で終われば、0 以外を返す
# - F7: 呼ぶ側が pipefail を立てていなくても、find が 0 以外で終われば 0 以外を返す(何も出さずに 1 で終わる偽の find を
#   PATH の先頭に置く)
# - F8: find と awk がどちらも 0 以外で終われば、find の終了コードを返す(根の下の `*.rs` を NUL 区切りで出してから 7 で
#   終わる偽の find を PATH の先頭に置き、awk を 3 で終わらせる)
# - F9: xargs が `-r` を受け付けなくても、根の下の `*.rs` をすべて読む(引数に `-r` があれば 1 で終わり、無ければ本物の
#   xargs(置いた時点の PATH で見つかるもの。同じ名前の関数・組み込みは見ない)へ exec する偽の xargs を PATH の先頭に置く)
# - F10: F9 が置いた偽の xargs は、`-r` を受け取ると、渡したコマンドを走らせずに 1 で終わる(`-r` の前に `-0` を渡す)
# - F11: F9 が置いた偽の xargs は、`-r` を `-0` の前に受け取っても、渡したコマンドを走らせずに 1 で終わる
# - F12: xargs がコマンドより前の選択肢に `-0`・`--null`・`--` しか受け付けなくても、根の下の `*.rs` をすべて読む(コマンドより前の
#   引数に `-0`・`--null`・`--` 以外で `-` から始まるものがあれば 1 で終わり、無ければ本物の xargs(置いた時点の PATH で見つかるもの。同じ
#   名前の関数・組み込みは見ない)へ exec する偽の xargs を PATH の先頭に置く。`--` と、`-` で始まらない最初の引数から後ろは見ない)。
#   実装の xargs に `-0`・`--null`・`--` 以外の選択肢を足すと F12 が落ちる。足すなら、`-r` と同じ働き(空の入力でコマンドを走らせない)
#   でないと確かめてから偽の xargs の許可リストに足す。実装の xargs の行を変えたら、1 段上の判定表(`test-file-path-cases-cases.sh`)の
#   D2〜D8 が実装の行を置き換える sed の式と、F12 のラベル(許可する選択肢を並べている)も合わせて直す

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/test-file-path.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# awk のプログラムに連結する、`{}` を含む断片(空の本体の関数と、空の動作)。
empty_braces_fragment='
function does_nothing() {}
/never matches this line/ {}
'

# `-v` で渡す、`{}` を含む値。
braced_value='before{}after'

# ファイルを置く。中身は 1 行。
#
# $1 置くファイルのパス(親のディレクトリが無ければ作る)
place_file() {
  mkdir -p -- "$(dirname -- "$1")" || return 1
  printf 'line\n' >"$1"
}

# 渡したコマンドを走らせ、`<終了コード>:<標準出力>` を 1 行で出す。標準出力は行を並べ替えて `|` で繋ぐ。標準エラーは捨てる。
#
# $@ 走らせるコマンドと引数(シェルの関数でもよい)
outcome_of() {
  local output status sorted
  output="$("$@" 2>/dev/null)"
  status=$?
  sorted="$(LC_ALL=C sort <<<"$output")"
  printf '%s:%s\n' "$status" "${sorted//$'\n'/|}"
}

# 終了コードが 0 か 0 以外かを出す。
#
# $1 終了コード
status_class_of() {
  if [ "$1" -eq 0 ]; then
    echo '0'
    return 0
  fi
  echo '0 以外'
}

place_file "$work/f1/a.rs" || exit 1
place_file "$work/f1/sub/b.rs" || exit 1
place_file "$work/f1/c.txt" || exit 1
report '0:2' "$(outcome_of awk_rs_files_under "$work/f1" \
  "$test_file_path_awk""$empty_braces_fragment"'FNR == 1 { files++ } END { print files + 0 }')" \
  'F1 プログラムが {} を含んでも、根の下の *.rs をすべて読む'

place_file "$work/f2/a.rs" || exit 1
report "0:$braced_value" "$(outcome_of awk_rs_files_under "$work/f2" -v value="$braced_value" \
  "$test_file_path_awk"'END { print value }')" \
  'F2 -v の値が {} を含んでも、その値を awk へ渡す'

place_file "$work/f3/a.txt" || exit 1
report '0:' "$(outcome_of awk_rs_files_under "$work/f3" \
  "$test_file_path_awk"'BEGIN { print "begin" } { print "line " $0 } END { print "end" }' <<<'from stdin')" \
  'F3 根の下に *.rs が無ければ awk を走らせず、標準入力も読まない'

place_file "$work/f4/-a.rs" || exit 1
place_file "$work/f4/x=y.rs" || exit 1
report '0:./-a.rs|./x=y.rs' "$(outcome_of awk_rs_files_under "$work/f4" \
  "$test_file_path_awk"'FNR == 1 { print FILENAME }')" \
  'F4 - で始まる名前・= を含む名前も、./ 始まりのファイルとして読む'

place_file "$work/f5/a b.rs" || exit 1
place_file "$work/f5/c"$'\n'"d.rs" || exit 1
report '0:2' "$(outcome_of awk_rs_files_under "$work/f5" \
  "$test_file_path_awk"'FNR == 1 { files++ } END { print files + 0 }')" \
  'F5 空白・改行を含む名前も、1 つのファイルとして読む'

place_file "$work/f6/a.rs" || exit 1
awk_rs_files_under "$work/f6" "$test_file_path_awk"'{ exit 3 }' 2>/dev/null
report '0 以外' "$(status_class_of "$?")" 'F6 awk が 0 以外で終われば、0 以外を返す'

place_file "$work/f7/a.rs" || exit 1
mkdir -p "$work/failing-find" || exit 1
printf '#!/bin/sh\nexit 1\n' >"$work/failing-find/find" || exit 1
chmod +x "$work/failing-find/find" || exit 1
(
  set +o pipefail
  PATH="$work/failing-find:$PATH"
  awk_rs_files_under "$work/f7" "$test_file_path_awk"'END { print "ran" }' 2>/dev/null
)
report '0 以外' "$(status_class_of "$?")" \
  'F7 pipefail が無くても、find が 0 以外で終われば 0 以外を返す'

place_file "$work/f8/a.rs" || exit 1
mkdir -p "$work/listing-then-failing-find" || exit 1
printf '#!/bin/sh\nprintf "./a.rs\\000"\nexit 7\n' >"$work/listing-then-failing-find/find" || exit 1
chmod +x "$work/listing-then-failing-find/find" || exit 1
(
  set +o pipefail
  PATH="$work/listing-then-failing-find:$PATH"
  awk_rs_files_under "$work/f8" "$test_file_path_awk"'END { exit 3 }' >/dev/null 2>&1
)
report '7' "$?" 'F8 find と awk がどちらも 0 以外で終われば、find の終了コードを返す'

place_file "$work/f9/a.rs" || exit 1
place_file "$work/f9/sub/b.rs" || exit 1
xargs_without_r_prefix="$(intercepting_program_path_prefix_in "$work/xargs-without-r" xargs <<'SH'
for argument in "$@"; do
  case "$argument" in
    -r) exit 1 ;;
  esac
done
SH
)" || exit 1
report '0:2' "$(
  PATH="$xargs_without_r_prefix$PATH"
  outcome_of awk_rs_files_under "$work/f9" "$test_file_path_awk"'FNR == 1 { files++ } END { print files + 0 }'
)" 'F9 xargs が -r を受け付けなくても、根の下の *.rs をすべて読む'

report '1:' "$(outcome_of "${xargs_without_r_prefix%:}/xargs" -0 -r echo ran <<<'input')" \
  'F10 F9 が置いた偽の xargs は、-r を受け取ると、渡したコマンドを走らせずに 1 で終わる'
report '1:' "$(outcome_of "${xargs_without_r_prefix%:}/xargs" -r -0 echo ran <<<'input')" \
  'F11 F9 が置いた偽の xargs は、-r を -0 の前に受け取っても、渡したコマンドを走らせずに 1 で終わる'

place_file "$work/f12/a.rs" || exit 1
place_file "$work/f12/sub/b.rs" || exit 1
xargs_null_only_prefix="$(intercepting_program_path_prefix_in "$work/xargs-null-only" xargs <<'SH'
for argument in "$@"; do
  case "$argument" in
    -0 | --null) ;;
    --) break ;;
    -*) exit 1 ;;
    *) break ;;
  esac
done
SH
)" || exit 1
report '0:2' "$(
  PATH="$xargs_null_only_prefix$PATH"
  outcome_of awk_rs_files_under "$work/f12" "$test_file_path_awk"'FNR == 1 { files++ } END { print files + 0 }'
)" 'F12 xargs がコマンドの前の選択肢に -0・--null・-- しか受け付けなくても、根の下の *.rs をすべて読む'

exit "$cases_failed"
