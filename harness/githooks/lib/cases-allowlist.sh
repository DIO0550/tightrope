#!/usr/bin/env bash
#
# このファイルを source する判定表(`*-cases.sh`)が共有する、1 ケースの判定の綴りと、ケースの走らせ方と、検査のスクリプトの写しの置き方。
# 隣のファイルを 1 つ除いた写しを走らせるケース(`run_without_neighbor_case`)も、写しの置き方(`script_copy_of`)を使う。
# 表の中身をパイプの容量を超えるまで繰り返した写しを、一時ファイルを書けなくして走らせるケース(`run_past_capacity_rows_case`
# と、ヒアドキュメントの表の写しを置いてそれを呼ぶ `run_past_capacity_table_case`)もある。検査が読み込む隣のファイルの
# ヒアドキュメントの表の中身を、パイプの容量を超えるまで繰り返した写しも置ける(`script_copy_with_neighbor_table_past_capacity_of`)。
# ケースごとの workspace(`$work/<workspace のディレクトリの名前>`)で検査を走らせる関数(`infrastructure_dir_of`・`with_case_target`・`run_with_case_root`)もある。
#
# 使い方: 判定表が `cases-report.sh` を source した後に source する。`script_copy_of`・`run_without_neighbor_case`・
# `run_past_capacity_rows_case`・`run_past_capacity_table_case`・`script_copy_with_neighbor_table_past_capacity_of`・
# `run_with_root_within_cpu_seconds`・`run_within_virtual_memory_kib` は、`cases-fixtures.sh` を source した後に呼ぶ。次の大域変数を前提にする。
#   script   検査のスクリプトのパス。それを読む `run_with_root`・`run_with_relative_root`・`run_with_root_within_cpu_seconds`・`run_in_root`・`run_with_case_root`・`script_copy_of`・
#            `run_without_neighbor_case`・`run_past_capacity_rows_case`・`run_past_capacity_table_case`・
#            `script_copy_with_neighbor_table_past_capacity_of` を使う表だけが要る
#   work     標準出力・標準エラーを書き、ケースごとの workspace を置くディレクトリ
#   heading  検査が違反を報告するときの見出しの正規表現(`grep -E` に渡す)。判定を出す `decision_of` と、それを(直接か間接に)呼ぶ
#            `run_case`・`run_unavailable_case`・`run_without_neighbor_case`・`run_past_capacity_rows_case`・
#            `run_past_capacity_table_case`、違反の行を出す `violations_of`・`show_violation_lines` を使う表だけが要る

# 検査を走らせた後の標準出力・標準エラー・終了コードから、ケースの判定を出す。
#   unavailable  exit 2 で、標準出力が 0 バイト
#   pass         exit 0 で、標準出力・標準エラーとも 0 バイト。どちらかに 1 バイトでも(改行・空白・NUL だけでも)出ていれば
#                `pass(出力あり)`
#   deny         exit 1 で見出しを出し、見出しを除いた違反の行の集合が期待と完全一致する。違えば `deny(違反の行が違う)`
#   broken       それ以外(`decide` が broken を返したもの)
#
# コマンド置換は末尾の改行と、位置によらず NUL を落とすので、空かどうかは取り込んだ文字列でなくファイルの大きさで見る。
#
# $1 標準出力を書いたファイル
# $2 標準エラーを書いたファイル
# $3 終了コード
# $4 期待する違反の行(1 行 1 件。deny 以外では空)
decision_of() {
  local stdout_file="$1" stderr_file="$2" status="$3" expected_lines="$4" output decision
  local reported_unavailable=no printed_nothing=no
  output="$(cat "$stdout_file")"
  [ "$status" -eq 2 ] && [ ! -s "$stdout_file" ] && reported_unavailable=yes
  if [ "$reported_unavailable" = yes ]; then
    echo unavailable
    return 0
  fi
  decision="$(decide "$output" "$status" "$heading")"
  case "$decision" in
    pass)
      [ ! -s "$stdout_file" ] && [ ! -s "$stderr_file" ] && printed_nothing=yes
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

# 出力に当たる行が無かった綴りを、1 行 1 件で出す。すべて当たれば何も出さない。綴りを読めない(here-string を
# 一時ファイルに書けない)ときは、何も出さずに 1 を返す。
#
# $1 照らす出力(標準エラーか標準出力)を書いたファイル
# $2 当たるはずの行の拡張正規表現(1 行 1 件)
unmatched_patterns_of() {
  local output_file="$1" pattern
  while IFS= read -r pattern; do
    [ -n "$pattern" ] || continue
    grep -qE -- "$pattern" "$output_file" || printf '%s\n' "$pattern"
  done <<<"$2"
}

# 照らす行の全体(`literal_ere_of` に通して `^…$` で囲む)に当たる行が出力にあるかを、あれば `yes`、無ければ `no`、
# 照らせなければ(`unmatched_patterns_of` が 1 を返したら)`unverifiable` で出す。
#
# $1 照らす出力(標準エラーか標準出力)を書いたファイル
# $2 照らす行の全体(改行を含まない)
line_presence_of() {
  local missing
  if ! missing="$(unmatched_patterns_of "$1" "^$(literal_ere_of "$2")\$")"; then
    echo unverifiable
    return 0
  fi
  [ -z "$missing" ] && { echo yes; return 0; }
  echo no
}

# 検査を走らせて、検査できなかったこと(判定 unavailable)と、その理由が標準エラーに出たことを照らす。
# 当たる行が無い綴りがあれば、判定の後ろに `(理由が無い)` を付けて食い違いにし、その綴りと標準エラーを出す。
# 綴りを照らせなかった(`unmatched_patterns_of` が 1 を返した)ときは、判定の後ろに `(理由を確かめられない)` を付けて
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
  if ! missing_reasons="$(unmatched_patterns_of "$work/stderr" "$expected_reasons")"; then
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

# 根を渡し、検査と検査が起こすプロセスのそれぞれに CPU 時間の上限を掛けて走らせる(`cases-fixtures.sh` の `run_within_cpu_seconds`)。
# 上限を超えたプロセスは止まり、検査は unavailable(exit 2)になる。上限を掛けられなければ exit 3(判定表には終了コードだけが出る)。
#
# $1 CPU 時間の上限(秒)
# $2 workspace の根
run_with_root_within_cpu_seconds() {
  run_within_cpu_seconds "$1" bash "$script" "$2"
}

# 仮想メモリの上限を掛けて、残りの引数のコマンドを走らせる(`cases-fixtures.sh` の `run_within_resource_limit`)。上限はそのコマンドと、
# それが起こすプロセスのそれぞれに掛かる。終了コードはそのコマンドのもの。上限を掛けられなければ exit 3(判定表には終了コードだけが出る)。
#
# $1 仮想メモリの上限(KiB)
# $2… 走らせるコマンドと引数
run_within_virtual_memory_kib() {
  run_within_resource_limit -v "仮想メモリの上限($1 KiB)" "$@"
}

# 根をカレントにして、引数なしで検査を走らせる。
#
# $1 workspace の根
run_in_root() {
  (cd "$1" && bash "$script")
}

# ケースの workspace(`$work/<workspace のディレクトリの名前>`)の infrastructure の crate のディレクトリを出す。
#
# $1 workspace のディレクトリの名前(`P1` など。報告に出すケース名とは別)
infrastructure_dir_of() {
  printf '%s/%s/crates/infrastructure' "$work" "$1"
}

# target をケースの workspace の下に置いて、コマンドを走らせる。
#
# $1 workspace のディレクトリの名前(`P1` など。報告に出すケース名とは別)
# $2 以降 走らせるコマンド
with_case_target() {
  local workspace_name="$1"
  shift
  CARGO_TARGET_DIR="$work/$workspace_name/target" "$@"
}

# ケースの workspace の根を引数に渡して、検査を走らせる。
#
# $1 workspace のディレクトリの名前(`P1` など。報告に出すケース名とは別)
# $2 以降 検査に渡す環境変数(`<名前>=<値>`。省くと何も足さない)
run_with_case_root() {
  local workspace_name="$1"
  shift
  with_case_target "$workspace_name" env "$@" bash "$script" "$work/$workspace_name"
}

# 検査のスクリプト(`script`)の写しを、同じディレクトリの、実体が通常のファイルの `*.sh`(検査が読み込む隣のファイルを含む)ごと置き
# (`cases-fixtures.sh` の `place_script_copies`)、写しのパスを出す。`cases-fixtures.sh` を source した後に呼ぶ。
# ヒアドキュメントの名前を渡せば、写しの中のそのヒアドキュメントの中身を置き換える(`place_script_with_heredoc_body`)。
# 検査のスクリプトが無ければ写しを置かずにパスだけを出す(そのケースは写しを走らせて broken になり、続くケースも走る)。
#
# $1 写しを置くディレクトリ(既に写しがあれば置き換える)
# $2 ヒアドキュメントの名前(省くと置き換えない)
# $3 置き換えた後の中身(1 行 1 件。空なら中身を空にする)
script_copy_of() {
  local copy="$1/$(basename -- "$script")" has_heredoc_to_replace=no
  place_script_copies "$(dirname -- "$script")" "$1" || return 1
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

# 検査のスクリプト(`script`)の写しを、隣の、実体が通常のファイルの `*.sh` ごと `$work/without-<除くファイルの語幹>` に置き
# (`script_copy_of`)、そこから 1 つを除いて走らせ、検査できなかったことと、理由の行が
# `<検査の名前>: <写しのディレクトリ>/<除くファイル> を読み込めません` という 1 行として標準エラーに出たことを照らす
# (`run_unavailable_case`)。行の全体を綴りのまま照らすので、行の頭・後ろに続きがあるか、
# 写しのディレクトリでない場所(写す前のディレクトリや、別の親の下の同じ名前のディレクトリ)を指せば食い違いにする。
# 検査の名前は、`script` のファイル名から `.sh` を除いたもの。写しのディレクトリは、そのディレクトリに `cd` して `pwd` が
# 出す綴り(`.`・`..` を畳んだ絶対パス)で照らす。
# ケースが食い違っても 0 を返す。写しを置けない・写しのディレクトリに移れない・除くファイルを消せないときは、ケースを報告
# せずに 1 を返す。`cases-fixtures.sh` を source した後に呼ぶ。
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

# 表の中身をパイプの容量を超えるまで繰り返した検査の写しを、根を引数に渡し、一時ファイルを書けなくして
# (`cases-fixtures.sh` の `run_with_unwritable_temp_files`)走らせ、検査できなかったことと、理由の行が
# `<検査の名前>: <理由>` という 1 行として標準エラーに出たことを照らす(`run_unavailable_case`)。検査の名前は `script` の
# ファイル名から `.sh` を除いたもの。一時ファイルを書けない bash で、元の中身の here-string が通り、繰り返した後の here-string が
# 落ちる、が成り立たなければ、走らせずに飛ばしたことを `skip` の行で出す。表がヒアドキュメントでも、一時ファイルを書けない
# bash でヒアドキュメントと here-string が落ちる大きさの境目は同じなので、here-string で確かめる。写しと根は呼ぶ側が置く。
# 走らせるコマンドは `<前に置くコマンド> run_with_unwritable_temp_files bash <写し> <根>` で、前に置けるのは `"$@"` を呼ぶ
# シェル関数だけ(`<名前>=<値>` と `env` は置けない。環境変数を渡すなら、それを付けて `"$@"` を呼ぶ関数を置く)。
# `cases-fixtures.sh` を source した後に呼ぶ。ケースが食い違っても、飛ばしても 0 を返す。
#
# $1 表の元の中身
# $2 表の中身を繰り返した後の中身(写しの表の中身)
# $3 表の名前(`skip` の行に出す)
# $4 標準エラーに出るはずの、`<検査の名前>: ` の後ろの理由
# $5 ケース名
# $6 検査の写しのパス
# $7 写しに渡す根
# $8 以降 前に置くコマンド(省くと何も置かない)
run_past_capacity_rows_case() {
  local rows="$1" repeated="$2" table="$3" reason="$4" label="$5" copy="$6" root="$7" premise=no
  shift 7
  here_string_readable_without_temp_files "$rows" && ! here_string_readable_without_temp_files "$repeated" && premise=yes
  if [ "$premise" = no ]; then
    report_skipped_cases "一時ファイルを書けない bash で、元の $table の here-string が通り、繰り返した後の here-string が落ちる、が成り立たない" \
      "$label"
    return 0
  fi
  run_unavailable_case "^$(literal_ere_of "$(basename -- "$script" .sh): $reason")\$" "$label" \
    "$@" run_with_unwritable_temp_files bash "$copy" "$root"
}

# 検査のスクリプト(`script`)の `<名前>="$(cat <<'<名前>'` で始まるヒアドキュメントの表の中身を
# (`cases-fixtures.sh` の `heredoc_of`)、`cases-fixtures.sh` の `rows_repeated_past_pipe_capacity_of` で繰り返した写しを
# 置き(`script_copy_of`)、`run_past_capacity_rows_case` で走らせて照らす。走らせ方・照らし方・飛ばし方・前に置ける
# コマンドは `run_past_capacity_rows_case` の doc。根は呼ぶ側が置く。`cases-fixtures.sh` を source した後に呼ぶ。
# ケースが食い違っても、飛ばしても 0 を返す。表の中身を読めない(空のときも)・写しを置けないときは、ケースを報告せずに
# 1 を返す。
#
# $1 表の名前(ヒアドキュメントの名前)
# $2 標準エラーに出るはずの、`<検査の名前>: ` の後ろの理由
# $3 ケース名
# $4 写しを置くディレクトリ(既に写しがあれば置き換える)
# $5 写しに渡す根
# $6 以降 前に置くコマンド(省くと何も置かない)
run_past_capacity_table_case() {
  local table="$1" reason="$2" label="$3" copy_dir="$4" root="$5" rows repeated copy
  shift 5
  rows="$(heredoc_of "$script" "$table")" || return 1
  [ -n "$rows" ] || return 1
  repeated="$(rows_repeated_past_pipe_capacity_of "$rows")" || return 1
  copy="$(script_copy_of "$copy_dir" "$table" "$repeated")" || return 1
  run_past_capacity_rows_case "$rows" "$repeated" "$table" "$reason" "$label" "$copy" "$root" "$@"
}

# 検査のスクリプト(`script`)の写しを、同じディレクトリの、実体が通常のファイルの `*.sh` ごと置き(`script_copy_of`)、
# 写しの隣のファイルの `<名前>="$(cat <<'<名前>'` で始まるヒアドキュメントの表の中身を、元の隣のファイルの表の
# 中身(`cases-fixtures.sh` の `heredoc_of`)を `cases-fixtures.sh` の `rows_repeated_past_pipe_capacity_of` で繰り返したものに置き換えて
# (`place_script_with_heredoc_body`)、写しのパスを出す。繰り返した後の表の中身は、写しの隣のファイルから `heredoc_of` で
# 読める。`cases-fixtures.sh` を source した後に呼ぶ。元の表の中身を読めない(空のときも)・写しを置けないときは、何も出さずに
# 1 を返す。
#
# $1 写しを置くディレクトリ(既に写しがあれば置き換える)
# $2 表を持つ隣のファイルの名前(`io-places.sh` など)
# $3 表の名前(ヒアドキュメントの名前)
script_copy_with_neighbor_table_past_capacity_of() {
  local copy_dir="$1" neighbor="$2" table="$3" original rows repeated copy
  original="$(dirname -- "$script")/$neighbor"
  rows="$(heredoc_of "$original" "$table")" || return 1
  [ -n "$rows" ] || return 1
  repeated="$(rows_repeated_past_pipe_capacity_of "$rows")" || return 1
  copy="$(script_copy_of "$copy_dir")" || return 1
  place_script_with_heredoc_body "$original" "$table" "$repeated" "$copy_dir/$neighbor" || return 1
  echo "$copy"
}
