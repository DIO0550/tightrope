#!/usr/bin/env bash
#
# 判定表（`*-cases.sh`）が共有する、判定の読み取りと報告と、
# 判定表の最後の文の照合と、表のケースが 1 件以上走ったかの照合と、照合を 1 回呼んだときの判定の取り出しと、
# ファイルの一覧を 1 ファイルずつ照らした結果の報告。
#
# 使い方: source したうえで、ケースごとに `decide` で判定を決めて `report` に渡し、最後の文を
# `exit "$cases_failed"` にする（照合するのは `cases-report-cases.sh`）。根を渡して走らせた検出器の出力を、根を `<根>` に
# 置き換えた判定と行の並びの 1 行にするなら `root_masked_answer_of <標準出力> <終了コード> <見出しの正規表現> <根>` を使う。
# 表の期待に意図した取りこぼし `miss` を書くなら、判定を `normalize_miss` に通してから `report` に渡す。違反を分類で報告する
# 検出器の落とす側のケースで、報告のすべての行が期待した見出しで始まるかまで見るなら
# `all_in_category <報告> <見出しの正規表現>` を使う（正規表現はそのまま `grep -E` に渡るので、行頭は `^` で指定して渡す）。
# grep が選んだ行の件数を、grep の終了コードと照らしてから読むなら `selected_line_count_of <grep の引数>…` を使う。
# 判定表を 1 本走らせた終了コードと NG の行の数を 1 行にするなら `finished_table_run_answer_of <標準出力> <終了コード>` を使う。
# 表をループで回すなら、回す前に `cases_before=$cases_reported` を取り、ループの後（ヒアドキュメントなら終わりの区切りの次の行）で
# `report_cases_ran <表の名前> "$cases_before"` を呼ぶ（表の名前は報告に出すだけで、ヒアドキュメントなら区切り、
# here-string なら渡す変数の名前、for なら回すケースのまとまりに付けた名前）。deny でも exit 0 で JSON を返す
# PreToolUse フックの判定表は、`decide` の代わりに、フックを走らせるなら `hook_verdict_by_permission`（`bash` で
# 走らせる）/ `verdict_by_permission_of`（`bash` 以外のコマンドを通して走らせる）を呼ぶ（jq が要る。既に文字列で
# 持っている出力なら `decide_by_permission`）。`cases_failed` を立てて ok / NG の行を出す照合を 1 回呼んだ判定を
# 取るなら `reporting_verdict_of <関数> <引数>…` を呼ぶ（照合だけを別の状態の下で走らせるなら、`reporting_output_of` を
# その状態の下で走らせ、出力を `verdict_of_reporting_output` に渡す。出力に求める行があるかも見るなら、代わりに
# `verdict_requiring_line_of <出力> <求める行が含む綴り>` に渡す）。ファイルの一覧を、行を拾う関数で 1 ファイルずつ照らして
# 報告するなら `report_no_picked_lines_per_file` を呼ぶ（引数はその関数の doc）。ケースの並べ方と検出器の
# 呼び方は、判定表ごとに違う（走査ルートを絶対パスで渡すもの・`cd` してから相対で渡すもの、置くのが
# 1 ファイルか木か）ので、
# そこは各判定表が持つ。判定表の最後の文が `exit "$cases_failed"` かを照合するなら
# `report_exits_with_cases_failed <判定表> <報告に出す名前>` を呼ぶ（コメント行と空行を除いた最後の行だけを
# 読むなら `last_statement <ファイル>`）。前提が成り立たずにケースを走らせないときは、`cases-fixtures.sh` の
# `report_skipped_cases <理由> <ケース名>…` で飛ばしたことを出す（出す行と CI での扱いはその関数の doc）。
#
# 使う側は、このファイルを source する判定表（集めるのは `cases-report-cases.sh` の
# `tables_sourcing_cases_report`）と、判定表がこのファイルの後に source し、自分では source せずにこのファイルの
# 関数を呼ぶ lib（このファイルの関数の名前で grep して引く。いまは `harness/githooks/lib/cases-allowlist.sh`）。
# どの判定表・lib がどの関数を呼ぶかは持たない（同じく関数の名前で grep して引く）。
#
# **共有先を作ったのは、`.claude/hooks/lib/` の中に同じ関数が 2 本並んだため**
# （`rules/coding.md`「同じ処理が2箇所に現れたら共通化する」）。
#
# 判定は終了コードと報告の見出しを突き合わせて決める（`decide`）。終了コードを見る理由は
# `.claude/hooks/README.md`「終了コードまで見る」。
#
# このファイルと、これを source する判定表では、終了コードで結果を決める grep（`-q` の有無を問わない）へ出力を
# 渡すときは、パイプでなく here-string で渡す。結果が、grep が入力を最後まで読むかどうかに左右されないようにする
# ため（`set -o pipefail` の下では、一致で読むのをやめる `-q` のように grep が途中で閉じると、書いている側が
# SIGPIPE で落ちてパイプラインが失敗し、一致を不一致と読む）。here-string を一時ファイルに書けないとリダイレクトが
# 失敗し、grep（`selected_line_count_of` に渡すときはその関数）は走らずに不一致と同じ終了コード 1 と空の出力で
# 終わりうるので、その 1 や空の出力を pass・成功の側へ倒れる読み方にしない。jq へはパイプで渡す（理由は
# `verdict_by_permission_of` の doc）。

# 食い違ったケースがあれば 1 になる。
cases_failed=0

# `report` を呼んだ回数。
cases_reported=0

# grep に `-c` を付けて渡した引数で走らせ、選ばれた行の件数を 1 行出す。件数を確かめられない（正規表現が grep に
# 通らない・入力を読めない・grep が件数に合う終了コード（0 件なら 1、1 件以上なら 0）で終わらない・件数の行が
# 数だけではない）ときは、何も出さずに 1 を返す。入力を here-string で渡して一時ファイルに書けないときの
# 終わり方は、このファイルの冒頭の here-string の段落が持つ。
#
# $@ grep に渡す引数（`-c` は除く。ファイルを渡さなければ標準入力を読む。ファイルを 2 つ以上渡すと件数の行が
#    `<ファイル>:<件数>` になるので、確かめられないとして 1）
selected_line_count_of() {
  local count status none_selected=no some_selected=no
  count="$(grep -c "$@")"
  status=$?
  [ "$count" = "0" ] && [ "$status" = "1" ] && none_selected=yes
  [[ "$count" =~ ^[1-9][0-9]*$ ]] && [ "$status" = "0" ] && some_selected=yes
  if [ "$none_selected" = "yes" ] || [ "$some_selected" = "yes" ]; then
    printf '%s\n' "$count"
    return 0
  fi
  return 1
}

# 判定表を 1 本走らせた答えを `終了コード <n>・NG <`NG ` で始まる行の数> 行` の 1 行で出す。行の数を確かめられなければ、数を `?` にする。
#
# $1 判定表の標準出力
# $2 判定表の終了コード
finished_table_run_answer_of() {
  local ng_lines
  ng_lines="$(selected_line_count_of '^NG ' <<<"$1")" || ng_lines='?'
  echo "終了コード $2・NG $ng_lines 行"
}

# 検出器の出力と終了コードを突き合わせて、pass / deny / broken を決める。
#
# exit 0 で見出しが無ければ pass、exit 1 で見出しがあれば deny、それ以外（見出しを出したまま exit 0 /
# 見出しの無い exit 1 / exit 0・1 以外）は broken。見出しの有無を確かめられない（`selected_line_count_of` が
# 件数を出さずに失敗する）ときも、終了コードによらず broken。見出しは $3 に当たる行が 1 行でも
# あるかを見るので、$3 に当たらない見出しを出したまま exit 0 で終わる退行は pass と読む。exit 2 も broken にまとめ、
# 標準エラーを受け取らないので、決められないときに exit 2 で理由を出す約束は照らせない。照らすなら
# `harness/githooks/lib/cases-allowlist.sh` の `run_unavailable_case`。
#
# $1 検出器の標準出力
# $2 検出器の終了コード
# $3 報告の見出しの正規表現（`grep -E` に渡す。`grep -E` に通らなければ、見出しの有無を確かめられないとして broken）
decide() {
  local output="$1" status="$2" heading="$3" matched found="unchecked"
  if matched="$(selected_line_count_of -E "$heading" <<<"$output")"; then
    found="heading"
    [ "$matched" = "0" ] && found="no_heading"
  fi
  case "$status:$found" in
    0:no_heading) echo "pass" ;;
    1:heading) echo "deny" ;;
    *) echo "broken" ;;
  esac
}

# 根を渡して走らせた検出器の出力と終了コードを、根を `<根>` に置き換えてから、`decide` の判定と、出力の 2 行目からの行を
# `,` でつないだものを空白 1 つで並べた 1 行にして出す。出力が 1 行以下なら判定だけを出す。根を置き換えてから行に分けるので、
# 根が改行を含んでも、根の中で行を割らない。
#
# $1 検出器の標準出力
# $2 検出器の終了コード
# $3 報告の見出しの正規表現（`decide` に渡す）
# $4 根（字句のまま置き換える）
root_masked_answer_of() {
  local masked="${1//"$4"/<根>}" listed="" newline=$'\n'
  case "$masked" in
    *"$newline"*) listed=" ${masked#*"$newline"}" ;;
  esac
  printf '%s%s\n' "$(decide "$masked" "$2" "$3")" "${listed//"$newline"/,}"
}

# PreToolUse フックの出力と終了コードから、deny / pass / broken を決める（`verdict_by_permission_of`）。jq が要る。
#
# 既に文字列で持っている出力向けで、取り込んだフックの出力は渡さない（理由は `verdict_by_permission_of` の doc）。
#
# $1 フックの標準出力（jq へは後ろに改行を足して渡す）
# $2 フックの終了コード（deny でも 0）
decide_by_permission() {
  verdict_by_permission_of replay_hook_result "$1" "$2"
}

# 文字列で受け取ったフックの出力を 1 行出し、受け取った終了コードで終わる。
#
# $1 フックの標準出力
# $2 フックの終了コード
replay_hook_result() {
  printf '%s\n' "$1"
  return "$2"
}

# 標準入力をコマンドへ流し、出力と終了コードから deny / pass / broken を返す。jq が要る。
#
# PreToolUse フックは deny でも exit 0 で JSON を返すので、`decide`（exit 1 かつ見出しありを deny と読む）
# ではなく、出力を jq で読んで決める。exit 0 以外は、deny の JSON を出していても broken。
# exit 0 なら、出力に生の NUL のバイトが 1 つでもあれば、位置によらず broken。出力が空か、空白・タブ・改行・
# 復帰だけなら pass。それ以外は 1 つの JSON の値として読み、JSON として読めない・値が 2 つ以上続く・オブジェクトでない・
# トップレベルに `hookSpecificOutput` / `suppressOutput` / `systemMessage` の外のキーがある・`hookSpecificOutput` が
# オブジェクトでも null でもないなら broken。
# `hookSpecificOutput.permissionDecision` が `deny` なら、`hookSpecificOutput.hookEventName` が `PreToolUse` のときだけ
# deny で、それ以外は broken。`deny` でなければ pass。jq が答えを出さない（jq が無い・起動できない・途中で落ちた）
# ときも broken。jq は JSON の文法の外の形も読む（jq 1.7 は `nan`・`NaN`・`01`・`1.`・`.5`・出力の先頭の BOM 1 つを
# 受け入れる）ので、それを含む出力も deny と読みうる。
#
# 出力は変数に取り込まず、パイプでそのまま jq へ渡す。bash の変数は NUL のバイトを持てず、コマンド置換は NUL を
# 捨てて残りを返すので、取り込むと NUL を含む出力を含まない出力と読む。here-string でも渡さない（一時ファイルを
# 書けないときに、パイプの容量を超える deny の JSON を jq が読めず broken と読む）。出力の後には改行を 1 つ足して
# 渡す（jq 1.6 の `-R` は、改行の無いまま入力の終わりの直前にある NUL を捨てる）。コマンドはサブシェルで走らせ、
# 渡された関数が exit で終わっても改行を足す。jq は入力を最後まで読むので、
# 書く側が SIGPIPE で落ちるのは jq が起動できない・途中で落ちたときだけで、そのときは jq も答えを出さず broken。
#
# $@ PreToolUse フックを走らせるコマンドと引数
verdict_by_permission_of() {
  local verdict status
  local filter='def json_whitespace: [32, 9, 10, 13];
    def verdict_of_value:
      if type != "object" then "broken"
      elif (keys - ["hookSpecificOutput", "suppressOutput", "systemMessage"] | length) != 0 then "broken"
      elif .hookSpecificOutput.permissionDecision != "deny" then "pass"
      elif .hookSpecificOutput.hookEventName == "PreToolUse" then "deny"
      else "broken"
      end;
    explode as $codes
    | if any($codes[]; . == 0) then "broken"
      elif ($codes - json_whitespace | length) == 0 then "pass"
      else try (fromjson | verdict_of_value) catch "broken"
      end'
  verdict="$(
    {
      ("$@")
      hook_status=$?
      printf '\n'
      exit "$hook_status"
    } | jq -Rrs "$filter" 2>/dev/null
    exit "${PIPESTATUS[0]}"
  )"
  status=$?
  if [ "$status" -ne 0 ]; then
    echo "broken"
    return 0
  fi
  echo "${verdict:-broken}"
}

# 標準入力を PreToolUse フックへ流し、出力と終了コードから deny / pass / broken を返す（`verdict_by_permission_of`）。
#
# $1 フックのパス（`bash` で走らせる。相対なら呼び出し側のカレントディレクトリから辿る）
hook_verdict_by_permission() {
  verdict_by_permission_of bash "$1"
}

# 報告が 1 行以上あり、すべての行が期待した見出しで始まるか。違反を分類で報告する検出器の、落とす側の
# ケースに使う。すべての行が見出しで始まるかを確かめられない（`selected_line_count_of` が件数を出さずに
# 失敗する）ときも、始まるとは読まず失敗を返す。
#
# $1 検出器の報告
# $2 報告の見出しの正規表現（そのまま `grep -E` に渡す。行頭から当てるなら `^` を付けて渡す。`grep -E` に通らなければ、すべての行が見出しで始まるかを確かめられないとして失敗）
all_in_category() {
  local output="$1" heading="$2" unmatched
  [ -n "$output" ] || return 1
  unmatched="$(selected_line_count_of -vE "$heading" <<<"$output")" || return 1
  [ "$unmatched" = "0" ]
}

# 意図した取りこぼしは pass になるのが正解なので、表の綴りへ戻す。
#
# $1 表に書かれた期待
# $2 `decide` が返した判定
normalize_miss() {
  local expected="$1" decision="$2"
  if [ "$expected" = "miss" ] && [ "$decision" = "pass" ]; then
    echo "miss"
    return 0
  fi
  echo "$decision"
}

# 1 ケースの結果を 1 行で出し、走らせた件数 `cases_reported` を 1 増やす。食い違ったら `cases_failed` を立てる。
#
# $1 表に書かれた期待
# $2 実際の判定
# $3 ケース名
report() {
  local expected="$1" decision="$2" label="$3"
  cases_reported=$((cases_reported + 1))
  if [ "$decision" = "$expected" ]; then
    printf 'ok   %-4s %s\n' "$expected" "$label"
    return 0
  fi
  printf 'NG   expected=%s got=%s  %s\n' "$expected" "$decision" "$label"
  cases_failed=1
}

# 表のケースが 1 件以上走ったか（表を回す前より `cases_reported` が増えたか）を 1 行で出す。走っていない・
# 回す前の件数が非負整数でなければ `cases_failed` を立てる。
#
# 表の行を消す・`read` のフィールドがずれて全行を読み飛ばすと、ループは `report` を 1 回も呼ばずに終わり、
# 最後の文 `exit "$cases_failed"` は 0 のまま通る。
# 回す前の件数を先に数値か確かめるのは、`[[ -gt ]]` が空の綴りを 0 と読み、表の前に `report` があれば
# ok になるため。
#
# $1 報告に出す表の名前
# $2 表を回す前の `cases_reported`
report_cases_ran() {
  local table="$1" before="${2:-}"
  if ! [[ "$before" =~ ^[0-9]+$ ]]; then
    printf 'NG   %s を回す前の件数が数値ではない（%s）\n' "$table" "${before:-空}"
    cases_failed=1
    return 0
  fi
  if [[ "$cases_reported" -gt "$before" ]]; then
    printf 'ok   %s のケースが走った\n' "$table"
    return 0
  fi
  printf 'NG   %s のケースが 1 件も走っていない\n' "$table"
  cases_failed=1
}

# 照合の関数をサブシェルで 1 回呼び、出力と `cases_failed` から NG / ok / broken を 1 行で出す。`cases_failed` が
# 1 で `NG ` で始まる行があれば NG、`cases_failed` が 0 で出力が空でなく、すべての行が `ok ` で始まれば ok、
# それ以外（NG の行と `cases_failed` の片方だけ・`cases_failed` を残さずに終わった・呼ぶ関数が無い・すべての行が
# `ok ` で始まるかを確かめられない、など）は broken。
# NG には、字下げした `<パス>:<行番号>: …` の行の `<パス>:<行番号>` を出た順に空白区切りで続ける
# （`NG <パス>:<行番号> …`）。そうした行が無ければ `NG` だけを出す。
#
# $@ 呼び出す関数と引数
reporting_verdict_of() {
  verdict_of_reporting_output "$(reporting_output_of "$@")"
}

# `cases_failed` を 0 にしてから照合の関数を呼び、その出力に続けて `failed=<cases_failed>` の行を出す。呼んだシェルの
# `cases_failed` を書き換えるので、サブシェルで呼ぶ。
#
# $@ 呼び出す関数と引数
reporting_output_of() {
  cases_failed=0
  "$@"
  echo "failed=$cases_failed"
}

# `reporting_output_of` の出力から、NG / ok / broken を 1 行で出す（決め方は `reporting_verdict_of` の doc）。
#
# $1 `reporting_output_of` の出力
verdict_of_reporting_output() {
  local output="$1" failed reported failed_with_ng=no passed_with_only_ok=no
  failed="$(printf '%s\n' "$output" | sed -n 's/^failed=//p')"
  output="$(printf '%s\n' "$output" | grep -v '^failed=')"
  [ "$failed" = "1" ] && grep -q '^NG ' <<<"$output" && failed_with_ng=yes
  [ "$failed" = "0" ] && all_in_category "$output" '^ok ' && passed_with_only_ok=yes
  if [ "$failed_with_ng" = "yes" ]; then
    reported="$(printf '%s\n' "$output" | sed -nE 's/^[[:space:]]+([^[:space:]]+:[0-9]+): .*$/\1/p' | paste -sd ' ' -)"
    echo "NG${reported:+ $reported}"
  elif [ "$passed_with_only_ok" = "yes" ]; then
    echo "ok"
  else
    echo "broken"
  fi
}

# `reporting_output_of` の出力から `verdict_of_reporting_output` で読んだ判定を 1 行で出す。渡した綴りを含む行が出力に
# 無ければ、判定に続けて `・「<綴り>」の行が無い` を付ける。
#
# $1 `reporting_output_of` の出力
# $2 求める行が含む綴り（正規表現ではなく、そのままの綴り）
verdict_requiring_line_of() {
  local verdict
  verdict="$(verdict_of_reporting_output "$1")"
  grep -qF -- "$2" <<<"$1" || verdict+="・「$2」の行が無い"
  echo "$verdict"
}

# 渡した一覧のファイルごとに、行を拾う関数が何も拾わなければ ok の行を出し、拾えば NG の行に続けて `<根からのパス>:<拾った行>` を
# 字下げして並べる。行を拾う関数が 0 以外を返したファイルは、読めない旨の NG の行を出して次へ進む。一覧が空のときと、一覧を
# 1 行も読めないときも NG の行を出す。NG の行を出したら `cases_failed` を立てる。`cases_reported` は変えない。
#
# $1 行を拾う関数（ファイルのパスを渡して呼ぶ。拾った行を `<行番号>: ` で始めて出し、照らせなければ 0 以外を返すもの）
# $2 ファイルの一覧（1 行 1 本。パスは $4 の下）
# $3 一覧に並ぶものの名前（「<根> の下に」と「が見つからない」、「<根> の下の」と「の一覧を読めない」の間に置く。間を
#    空けるなら前後の空白も渡す）
# $4 根
# $5 行の頭（無ければ空。間を空けるなら後ろの空白も渡す）
# $6 拾った行が無いファイルの文（根からのパスの後ろに続ける。間を空けるなら前の空白も渡す）
# $7 拾った行があるファイルの文（$6 と同じ）
report_no_picked_lines_per_file() {
  local lines_of="$1" files="$2" kind="$3" root="$4" head="$5" none_picked_text="$6" some_picked_text="$7"
  local file label lines line scanned=0
  if [ -z "$files" ]; then
    printf 'NG   %s%s の下に%sが見つからない\n' "$head" "$root" "$kind"
    cases_failed=1
    return 0
  fi
  while IFS= read -r file; do
    scanned=$((scanned + 1))
    label="${file#"$root"/}"
    if ! lines="$("$lines_of" "$file")"; then
      printf 'NG   %s%s を読めない\n' "$head" "$label"
      cases_failed=1
      continue
    fi
    if [ -z "$lines" ]; then
      printf 'ok   %s%s%s\n' "$head" "$label" "$none_picked_text"
      continue
    fi
    printf 'NG   %s%s%s\n' "$head" "$label" "$some_picked_text"
    while LC_ALL=C IFS= read -r line; do
      printf '       %s:%s\n' "$label" "$line"
    done <<<"$lines"
    cases_failed=1
  done <<<"$files"
  [ "$scanned" -gt 0 ] && return 0
  printf 'NG   %s%s の下の%sの一覧を読めない\n' "$head" "$root" "$kind"
  cases_failed=1
}

# コメント行と空行を除いた、ファイルの最後の行を出す。1 行で書いた文を想定していて、複数行に
# わたる文では、その最後の行が返る。除いて残る行が無ければ空の行を出す。ファイルを読めない（`grep` が 2 以上で終わる）ときは、
# `grep` が行を出していても、何も出さずに 2 を返す。
#
# $1 ファイルのパス
last_statement() {
  local statements status
  statements="$(grep -vE '^[[:space:]]*(#|$)' "$1")"
  status=$?
  [ "$status" -ge 2 ] && return 2
  printf '%s\n' "${statements##*$'\n'}"
}

# 判定表の最後の文が `exit "$cases_failed"` と完全に一致するかを 1 行で出す。違えば `cases_failed` を
# 立てる。最後の文を読めなければ（`last_statement` が 0 以外を返せば）、読めない旨の NG の行を出して `cases_failed` を立てる。
#
# スクリプトの終了コードは最後の文の終了コードなので、この文が無い・後ろに文がある・`exit 0` なら、
# NG を出しても 0 で終わりうる。pre-push(`harness/githooks/lib/check-tally.sh` の `run_check`)は行頭が NG の行を
# 終了コードによらず失敗に数えるが、判定表を走らせて終了コードだけを見る側(直に走らせる人・
# `harness/records/count-cases-cases.sh` の C0 のように写しの判定表の終了コードを見るケース)には通って見える。
# 綴りを 1 通りに絞るのは、受け付ける形を増やすと照合の側が字句を解釈し始めるため。
# `trap 'exit "$cases_failed"' EXIT` は採らない（判定表がそれぞれ自前の `trap … EXIT` を張っていて
# 上書きされる）。判定表を走らせて終了コードを見る形も採らない（表ごとに要る道具と時間が増える）。
#
# $1 判定表のパス
# $2 報告に出す名前
report_exits_with_cases_failed() {
  local table="$1" label="$2" last
  if ! last="$(last_statement "$table")"; then
    printf 'NG   %s の最後の文を読めない\n' "$label"
    cases_failed=1
    return 0
  fi
  if [ "$last" = 'exit "$cases_failed"' ]; then
    printf 'ok   %s の最後の文が exit "$cases_failed" になっている\n' "$label"
    return 0
  fi
  printf 'NG   %s の最後の文が exit "$cases_failed" ではない（最後の文: %s）\n' "$label" "${last:-空}"
  cases_failed=1
}
