#!/usr/bin/env bash
#
# このファイルを source する `harness/githooks/lib/*-cases.sh`(検査の判定表)が共有する、1 ケースの判定の綴りと、ケースの走らせ方と、検査のスクリプトの写しの置き方。
# 隣のファイルを 1 つ除いた写しを走らせるケース(`run_without_neighbor_case`)も、写しの置き方(`script_copy_of`)を使う。
#
# 使い方: 判定表が `cases-report.sh` を source した後に source する。`script_copy_of` にヒアドキュメントの名前を渡すときは、
# `cases-fixtures.sh` を source した後に呼ぶ。次の大域変数を前提にする。
#   script   検査のスクリプトのパス
#   work     標準出力・標準エラーを書く置き場のディレクトリ
#   heading  検査が違反を報告するときの見出しの正規表現(`grep -E` に渡す)

# 検査を走らせた後の標準出力・標準エラー・終了コードから、ケースの判定を出す。
#   unavailable  exit 2 で、標準出力が空
#   pass         exit 0 で、標準出力・標準エラーとも空。どちらかに何か出ていれば `pass(出力あり)`
#   deny         exit 1 で見出しを出し、見出しを除いた違反の行の集合が期待と完全一致する。違えば `deny(違反の行が違う)`
#   broken       それ以外(`decide` が broken を返したもの)
#
# $1 標準出力を書いたファイル
# $2 標準エラーを書いたファイル
# $3 終了コード
# $4 期待する違反の行(1 行 1 件。deny 以外では空)
decision_of() {
  local stdout_file="$1" stderr_file="$2" status="$3" expected_lines="$4" output decision
  local reported_unavailable=no printed_nothing=no
  output="$(cat "$stdout_file")"
  [ "$status" -eq 2 ] && [ -z "$output" ] && reported_unavailable=yes
  if [ "$reported_unavailable" = yes ]; then
    echo unavailable
    return 0
  fi
  decision="$(decide "$output" "$status" "$heading")"
  case "$decision" in
    pass)
      [ -z "$output" ] && [ ! -s "$stderr_file" ] && printed_nothing=yes
      [ "$printed_nothing" = yes ] && { echo pass; return 0; }
      echo 'pass(出力あり)'
      ;;
    deny)
      [ "$(violations_of "$stdout_file")" = "$(sorted_lines_of "$expected_lines")" ] && { echo deny; return 0; }
      echo 'deny(違反の行が違う)'
      ;;
    *) echo "$decision" ;;
  esac
}

# 検査の標準出力から見出しを除いた行を、並べ替えて出す。
#
# $1 標準出力を書いたファイル
violations_of() {
  grep -vE "$heading" "$1" | LC_ALL=C sort
}

# 1 行 1 件の行を、空行を除いて並べ替えて出す。
#
# $1 行
sorted_lines_of() {
  printf '%s\n' "$1" | grep -v '^$' | LC_ALL=C sort
}

# 食い違ったケースの、期待した違反の行と実際の違反の行を字下げして出す。実際の行が無ければ `なし`。
#
# $1 標準出力を書いたファイル
# $2 期待する違反の行
show_violation_lines() {
  local actual
  sorted_lines_of "$2" | sed 's/^/       期待: /'
  actual="$(violations_of "$1")"
  if [ -z "$actual" ]; then
    echo '       実際: なし'
    return 0
  fi
  printf '%s\n' "$actual" | sed 's/^/       実際: /'
}

# 検査を走らせて、判定を表の期待と照らす。食い違ったら、期待した違反の行と実際の違反の行も出す。
# 期待が `miss`(意図した取りこぼし)なら、判定 pass を `miss` と読む(`normalize_miss`)。
#
# $1 期待する判定(pass / deny / unavailable / miss)
# $2 期待する違反の行(1 行 1 件。deny 以外では空)
# $3 ケース名
# $4 以降 検査を走らせるコマンド
run_case() {
  local expected="$1" expected_lines="$2" label="$3" status=0 decision
  shift 3
  "$@" >"$work/stdout" 2>"$work/stderr" || status=$?
  decision="$(normalize_miss "$expected" "$(decision_of "$work/stdout" "$work/stderr" "$status" "$expected_lines")")"
  report "$expected" "$decision" "$label"
  [ "$decision" = "$expected" ] && return 0
  printf '       終了コード: %s\n' "$status"
  [ "$expected" = deny ] && show_violation_lines "$work/stdout" "$expected_lines"
  return 0
}

# 標準エラーに当たる行が無かった綴りを、1 行 1 件で出す。すべて当たれば何も出さない。綴りを読めない(here-string を
# 一時ファイルに書けない)ときは、何も出さずに 1 を返す。
#
# $1 標準エラーを書いたファイル
# $2 当たるはずの行の拡張正規表現(1 行 1 件)
missing_reasons_of() {
  local stderr_file="$1" reason
  while IFS= read -r reason; do
    [ -n "$reason" ] || continue
    grep -qE -- "$reason" "$stderr_file" || printf '%s\n' "$reason"
  done <<<"$2"
}

# 検査を走らせて、検査できなかったこと(判定 unavailable)と、その理由が標準エラーに出たことを照らす。
# 当たる行が無い綴りがあれば、判定の後ろに `(理由が無い)` を付けて食い違いにし、その綴りと標準エラーを出す。
# 綴りを照らせなかった(`missing_reasons_of` が 1 を返した)ときは、判定の後ろに `(理由を確かめられない)` を付けて
# 食い違いにし、標準エラーを出す。
#
# $1 標準エラーに当たるはずの行の拡張正規表現(1 行 1 件)
# $2 ケース名
# $3 以降 検査を走らせるコマンド
run_unavailable_case() {
  local expected_reasons="$1" label="$2" status=0 decision missing_reasons
  shift 2
  "$@" >"$work/stdout" 2>"$work/stderr" || status=$?
  decision="$(decision_of "$work/stdout" "$work/stderr" "$status" '')"
  if ! missing_reasons="$(missing_reasons_of "$work/stderr" "$expected_reasons")"; then
    decision="$decision(理由を確かめられない)"
  elif [ -n "$missing_reasons" ]; then
    decision="$decision(理由が無い)"
  fi
  report unavailable "$decision" "$label"
  [ "$decision" = unavailable ] && return 0
  printf '       終了コード: %s\n' "$status"
  printf '%s\n' "$missing_reasons" | grep -v '^$' | sed 's/^/       無い理由: /'
  sed 's/^/       標準エラー: /' "$work/stderr"
  return 0
}

# 根を引数に渡して検査を走らせる。
#
# $1 workspace の根
run_with_root() {
  bash "$script" "$1"
}

# 親をカレントにして、相対の根を引数に渡し、標準入力を空にして検査を走らせる。
#
# $1 根の親
# $2 親から見た根の相対パス
run_with_relative_root() {
  (cd "$1" && bash "$script" "$2" </dev/null)
}

# 根をカレントにして、引数なしで検査を走らせる。
#
# $1 workspace の根
run_in_root() {
  (cd "$1" && bash "$script")
}

# 検査のスクリプト(`script`)の写しを、同じディレクトリの `*.sh`(検査が読み込む隣のファイルを含む)ごと置き、写しのパスを出す。
# ヒアドキュメントの名前を渡せば、写しの中のそのヒアドキュメントの中身を置き換える(`place_script_with_heredoc_body`)。
# 検査のスクリプトが無ければ写しを置かずにパスだけを出す(そのケースは写しを走らせて broken になり、続くケースも走る)。
#
# $1 写しを置くディレクトリ(既に写しがあれば置き換える)
# $2 ヒアドキュメントの名前(省くと置き換えない)
# $3 置き換えた後の中身(1 行 1 件。空なら中身を空にする)
script_copy_of() {
  local copy="$1/$(basename -- "$script")" has_heredoc_to_replace=no
  mkdir -p "$1" || return 1
  cp "$(dirname -- "$script")"/*.sh "$1/" || return 1
  [ -f "$script" ] && [ "$#" -ge 2 ] && has_heredoc_to_replace=yes
  if [ "$has_heredoc_to_replace" = yes ]; then
    place_script_with_heredoc_body "$script" "$2" "${3-}" "$copy" || return 1
  fi
  echo "$copy"
}

# 文字列を、その綴りだけに当たる拡張正規表現(`grep -E` に渡す)に直して出す。
#
# $1 文字列(改行を含まない)
literal_ere_of() {
  printf '%s\n' "$1" | sed 's/[][\.*^$+?(){}|]/\\&/g'
}

# 検査のスクリプト(`script`)の写しを、隣の `*.sh` から 1 つを除いて `$work/without-<除くファイルの語幹>` に置いて走らせ、
# 検査できなかったことと、理由の行が `<検査の名前>: <写しのディレクトリ>/<除くファイル> を読み込めません` という 1 行として
# 標準エラーに出たことを照らす(`run_unavailable_case`)。行の全体を綴りのまま照らすので、行の頭・後ろに続きがあるか、
# 写しのディレクトリでない場所(写す前のディレクトリや、別の親の下の同じ名前のディレクトリ)を指せば食い違いにする。
# 検査の名前は、`script` のファイル名から `.sh` を除いたもの。写しのディレクトリは、そのディレクトリに `cd` して `pwd` が
# 出す綴り(`.`・`..` を畳んだ絶対パス)で照らす。
# ケースが食い違っても 0 を返す。写しを置けない・写しのディレクトリに移れない・除くファイルを消せないときは、ケースを報告
# せずに 1 を返す。
#
# $1 除く隣のファイルの名前(`io-places.sh` など)
# $2 ケース名
# $3 以降 写しに渡す引数
run_without_neighbor_case() {
  local neighbor="$1" label="$2" stem="${1%.sh}" copy copy_dir reason
  shift 2
  copy="$(script_copy_of "$work/without-$stem")" || return 1
  copy_dir="$(CDPATH= cd -- "$work/without-$stem" && pwd)" || return 1
  rm -f -- "$copy_dir/$neighbor" || return 1
  reason="$(basename -- "$script" .sh): $copy_dir/$neighbor を読み込めません"
  run_unavailable_case "^$(literal_ere_of "$reason")\$" "$label" bash "$copy" "$@"
}
