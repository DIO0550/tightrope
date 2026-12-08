#!/usr/bin/env bash
#
# 判定表（`*-cases.sh`）が共有する、判定の読み取りと報告と、検出器の種別の照合と、
# 判定表の最後の文の照合と、表のケースが 1 件以上走ったかの照合と、照合を 1 回呼んだときの判定の取り出し。
#
# 使い方: source したうえで、ケースごとに `decide` で判定を決めて `report` に渡し、最後の文を
# `exit "$cases_failed"` にする（照合するのは `cases-report-cases.sh`）。表の期待に意図した取りこぼし `miss` を
# 書くなら、判定を `normalize_miss` に通してから `report` に渡す。違反を分類で報告する検出器の落とす側の
# ケースで、報告のすべての行が期待した見出しで始まるかまで見るなら `all_in_category <報告> <見出しの正規表現>` を
# 使う（正規表現はそのまま `grep -E` に渡るので、行頭は `^` で指定して渡す）。grep が選んだ行の件数を、grep の
# 終了コードと照らしてから読むなら `selected_line_count_of <grep の引数>…` を使う。表をループで
# 回すなら、回す前に `cases_before=$cases_reported` を取り、ループの後（ヒアドキュメントなら終わりの区切りの次の行）で
# `report_cases_ran <表の名前> "$cases_before"` を呼ぶ（表の名前は報告に出すだけで、ヒアドキュメントなら区切り、
# here-string なら渡す変数の名前、for なら回すケースのまとまりに付けた名前）。deny でも exit 0 で JSON を返す
# PreToolUse フックの判定表は、`decide` の代わりに `decide_by_permission` を呼ぶ（フックを流すところから
# 任せるなら `hook_verdict_by_permission`）。`cases_failed` を立てて ok / NG の行を出す照合を 1 回呼んだ判定を
# 取るなら `reporting_verdict_of <関数> <引数>…` を呼ぶ。ケースの並べ方と検出器の
# 呼び方は、判定表ごとに違う（走査ルートを絶対パスで渡すもの・`cd` してから相対で渡すもの、置くのが
# 1 ファイルか木か）ので、
# そこは各判定表が持つ。検出器の種別を docstring の一覧と照合するなら
# `report_documented_kinds <検出器>`、表の期待がすべての種別を含むかも見るなら
# `report_covered_kinds <検出器> <期待に出た種別>` を呼ぶ。期待に出た種別を表の分類の欄から取るなら
# `kinds_in_categories <表> <接頭辞>` を使う。判定表の最後の文が `exit "$cases_failed"` かを照合するなら
# `report_exits_with_cases_failed <判定表> <報告に出す名前>` を呼ぶ（コメント行と空行を除いた最後の行だけを
# 読むなら `last_statement <ファイル>`）。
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
# 終わりうるので、その 1 や空の出力を pass・成功の側へ倒れる読み方にしない。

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

# 検出器の出力と終了コードを突き合わせて、pass / deny / broken を決める。
#
# exit 0 で見出しが無ければ pass、exit 1 で見出しがあれば deny、それ以外（見出しを出したまま exit 0 /
# 見出しの無い exit 1 / exit 0・1 以外）は broken。見出しの有無を確かめられない（`selected_line_count_of` が
# 件数を出さずに失敗する）ときも、終了コードによらず broken。見出しは $3 に当たる行が 1 行でも
# あるかを見るので、$3 に当たらない見出しを出したまま exit 0 で終わる退行は pass と読む。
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

# PreToolUse フックの出力と終了コードから、deny / pass / broken を決める。
#
# PreToolUse フックは deny でも exit 0 で JSON を返すので、`decide`（exit 1 かつ見出しありを deny と読む）
# ではなく、出力の `permissionDecision` を見て決める。exit 0 以外は、deny の JSON を出していても broken。
#
# $1 フックの標準出力
# $2 フックの終了コード（deny でも 0）
decide_by_permission() {
  local deny_pattern='"permissionDecision"[[:space:]]*:[[:space:]]*"deny"'
  if [ "$2" -ne 0 ]; then
    echo "broken"
    return 0
  fi
  if [[ "$1" =~ $deny_pattern ]]; then
    echo "deny"
    return 0
  fi
  echo "pass"
}

# 標準入力を PreToolUse フックへ流し、出力と終了コードから deny / pass / broken を返す（`decide_by_permission`）。
#
# $1 フックのパス（`bash` で走らせる。相対なら呼び出し側のカレントディレクトリから辿る）
hook_verdict_by_permission() {
  local output status
  output="$(bash "$1")"
  status=$?
  decide_by_permission "$output" "$status"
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
  local output failed reported failed_with_ng=no passed_with_only_ok=no
  output="$(
    cases_failed=0
    "$@"
    echo "failed=$cases_failed"
  )"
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

# 検出器が報告する種別を、実装に書いた順に 1 行 1 つ出す。読む形は 3 つで、`scan()` の
# `found: dict[str, list[str]] = {` に並ぶキー・行頭の `KINDS = (...)`・報告の行の頭
# （`f"[<種別>] `。初出順で重複を除く）。1 本が 2 つの形を持てば連結され、docstring の一覧と
# 食い違う。`{` を含む頭（`f"[{kind}] "`）は拾わない。検出器が `ts_sources.py` の `report` を
# 通さずに `f"[{kind}] "` を自前で書いたときに、それを種別と取り違えないため。
#
# $1 検出器のパス
reported_kinds() {
  sed -nE '/^    found: dict\[str, list\[str\]\] = \{$/,/^    \}$/s/^        "([^"]+)": .*,$/\1/p' "$1"
  sed -nE 's/^KINDS = \((.*)\)$/\1/p' "$1" | grep -oE '"[^"]+"' | tr -d '"'
  grep -oE 'f"\[[^]{}"]+\] ' "$1" | sed -E 's/^f"\[(.*)\] $/\1/' | awk '!seen[$0]++'
}

# 検出器の docstring が「報告する違反は次のとおり」に続けて並べた種別を、上から 1 行 1 つ出す。
# 箇条書き（`- `<種別>` — `）の字下げ 2 の継続行は読み飛ばし、箇条書きの外の行で終わる。
#
# $1 検出器のパス
documented_kinds() {
  sed -nE -e '/^報告する違反は次のとおり/{' -e ':blank' -e 'n' -e '/^$/bblank' \
    -e ':item' -e 's/^- `([^`]+)` — .*$/\1/p' -e ':rest' -e 'n' -e '/^  /brest' -e '/^- /bitem' -e '}' "$1"
}

# 実装と docstring のどちらからも種別を取り出せなかったか。
#
# $1 実装から取り出した種別
# $2 docstring から取り出した種別
nothing_extracted() {
  [ -z "$1" ] && [ -z "$2" ]
}

# 検出器の種別が、docstring の一覧と並びまで一致するかを 1 行で出す。食い違ったら `cases_failed` を立てる。
#
# 種別の一覧は検出器の docstring にだけ書き、README・rules へは写さない。写した一覧は照合されないまま
# 片方だけ古くなる。どちらも 0 件なら取り出しが壊れているので別の NG にする（0 件どうしの一致を
# 照合が通ったと読まないため）。
#
# $1 検出器のパス
report_documented_kinds() {
  local detector="$1" reported documented
  reported="$(reported_kinds "$detector")"
  documented="$(documented_kinds "$detector")"
  if nothing_extracted "$reported" "$documented"; then
    echo 'NG   検出器の種別を実装と docstring のどちらからも取り出せなかった'
    cases_failed=1
    return 0
  fi
  if [ "$reported" != "$documented" ]; then
    printf 'NG   検出器の種別が docstring の一覧と食い違う（実装: %s / docstring: %s）\n' \
      "$(printf '%s' "${reported:-空}" | paste -sd ' ' -)" "$(printf '%s' "${documented:-空}" | paste -sd ' ' -)"
    cases_failed=1
    return 0
  fi
  echo 'ok   検出器の種別が docstring の一覧と一致する'
}

# 表の分類の欄（`|` 区切りの 2 列目）に出た分類を、接頭辞を付けた種別の綴りで 1 行 1 つ出す。
# 分類の無いケース（`-`）は落とす。
#
# $1 判定表（1 行 1 ケース）
# $2 分類を種別の綴りにする接頭辞
kinds_in_categories() {
  printf '%s\n' "$1" | cut -d '|' -f 2 | grep -vx -- '-' | sed "s/^/$2/"
}

# 検出器が報告する種別ごとに、表の期待に出てくるかを 1 行で出す。出てこない種別があれば
# `cases_failed` を立てる。種別を足したときに表が追随しないと、その種別は誰にも守られないまま緑になる。
#
# $1 検出器のパス
# $2 表の期待に出た種別（1 行 1 つ）
report_covered_kinds() {
  local detector="$1" covered="$2" kind
  while IFS= read -r kind; do
    [ -n "$kind" ] || continue
    if grep -qxF -- "$kind" <<<"$covered"; then
      printf 'ok   %s を期待するケースがある\n' "$kind"
    else
      printf 'NG   %s を期待するケースが表に無い\n' "$kind"
      cases_failed=1
    fi
  done <<<"$(reported_kinds "$detector")"
}

# コメント行と空行を除いた、ファイルの最後の行を出す。1 行で書いた文を想定していて、複数行に
# わたる文では、その最後の行が返る。
#
# $1 ファイルのパス
last_statement() {
  grep -vE '^[[:space:]]*(#|$)' "$1" | tail -n 1
}

# 判定表の最後の文が `exit "$cases_failed"` と完全に一致するかを 1 行で出す。違えば `cases_failed` を
# 立てる。
#
# スクリプトの終了コードは最後の文の終了コードなので、この文が無い・後ろに文がある・`exit 0` なら、
# NG を出しても検査が通りうる。綴りを 1 通りに絞るのは、受け付ける形を増やすと照合の側が字句を
# 解釈し始めるため。
# `trap 'exit "$cases_failed"' EXIT` は採らない（判定表がそれぞれ自前の `trap … EXIT` を張っていて
# 上書きされる）。判定表を走らせて終了コードを見る形も採らない（表ごとに要る道具と時間が増える）。
#
# $1 判定表のパス
# $2 報告に出す名前
report_exits_with_cases_failed() {
  local table="$1" label="$2" last
  last="$(last_statement "$table")"
  if [ "$last" = 'exit "$cases_failed"' ]; then
    printf 'ok   %s の最後の文が exit "$cases_failed" になっている\n' "$label"
    return 0
  fi
  printf 'NG   %s の最後の文が exit "$cases_failed" ではない（最後の文: %s）\n' "$label" "${last:-空}"
  cases_failed=1
}
