#!/usr/bin/env bash
#
# 判定表・テストのスクリプト(`*-cases.sh` / `*-test.sh`)の EXIT の trap の判定表。片付けの途中に届いた SIGINT で一時ディレクトリが
# 残らないかを、代表の判定表を偽の `rm` の下で走らせて見て、すべての判定表・テストのスクリプトの EXIT の trap の行を字句で照らす。
#
# 使い方: bash .claude/hooks/lib/exit-trap-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 字句で照らす行は、`#` で始まらない(字下げしたものも)行のうち、語 `trap` の後に空白が続く行。規則 1 に一致する行は規則 2 を
# 満たさなければ報告し、一致しない行は、その行の語 `trap` の後に空白が続くところのどれかが規則 3 を満たさなければ報告する。
# ヒアドキュメントの中も行として読む。照らすのは字句で、一致しない形(複数行に分けた trap・EXIT や 0 や変数を渡す trap を含む)は
# 報告する側へ倒す。
#
# - 規則 1: 行の全体が、字下げに続く `trap 'remove_ignoring_interrupts "$<名前>"' EXIT`(`${<名前>}`・`${<名前>:?}` も可)。
#   行末のコメント・後ろの空白も許さない
# - 規則 2: その行より前に、`cases-fixtures.sh` を `source` / `.` で読む行(コメント行は数えない)がある
# - 規則 3: `trap` と空白の後が、`-p` / `-l` / `--` の 0 個以上、その行で閉じた単引用符・二重引用符の文字列か `-` の 0 か 1 個、
#   シグナルの名前(`HUP`・`INT`・`QUIT`・`TERM`・`XFSZ`。`SIG` を前に付けたものも)の 1 個以上を空白で区切って並べたもので、
#   最後の名前の後が、行末・空白に続く行末か `;` `&` `|` `)`、または間を空けずに続く引用符か `` ` `` で終わる(EXIT・0・数字・
#   変数・大小の違う名前は名前に数えない)
#
# このファイルで照らす綴りを書くとき(フィクスチャ・ケース名)は `@trap@` と書き、置くときと出すときに戻す(`cases-fixtures.sh` の
# `spelled_out`)。判定表・テストのスクリプトの一覧は `cases-fixtures.sh` の `shell_scripts_of` から名前で絞り、偽の `rm` の下で
# 走らせた答えは `cases-fixtures.sh` の `interrupted_cleanup_answer_of` で出す。
#
# ケース
# - C1: 偽の `rm` の下で、`rm` を直に呼ぶ EXIT の trap を持つスクリプトを走らせると、一時ディレクトリを残して 130 で終わる
#   (偽の `rm` が SIGINT を届けていることの対照)
# - C2: 偽の `rm` の下で、一時ディレクトリの中のディレクトリを `rm` で消す EXIT の trap を持つスクリプトを走らせると、偽の `rm` は
#   SIGINT を送らず、0 で終わって一時ディレクトリが 1 つ残り、片付けの rm に数えない(片付けの rm の数え方の対照)
# - E1〜E4:本物の `comment-style-cases.sh`(`set -uo pipefail` で、検出器を子のプロセスで走らせる判定表)・
#   `check-roots-cases.sh`(作業ディレクトリが `$work` の中にあるまま終わる判定表)・`session-url-notice-test.sh`
#   (`set -euo pipefail` のフックのテスト)・`root-directory-cases.sh`(`set -uo pipefail` で、照らす関数を読み込んで直に呼ぶ
#   判定表)を、空の TMPDIR で偽の `rm` の下と無しの 2 回走らせる(TMPDIR は回ごとに別のディレクトリ、偽の `rm` は判定表を
#   起こすコマンドの PATH にだけ足す)。答えは `終了コード=<n> 残り=<TMPDIR に残ったものの数> 片付けの rm=<偽の rm が TMPDIR の直下を消そうとした回数>` で、
#   期待は終了コードを偽の `rm` 無しの回から取り、残りを 0、片付けの rm を 1 とする。E の 4 本とそれが走らせる検出器が、
#   片付けとは別に TMPDIR の直下を `rm` で消さないことを前提にする
# - C1・C2・E1〜E4 は、この判定表が SIGINT を無視したまま起こされた(`cases-fixtures.sh` の `is_started_ignoring_interrupts`)なら、
#   偽の `rm` の SIGINT が届かないので飛ばす
# - 照合の表(`期待|ケース名|置くもの`): 一時ディレクトリにファイルを置いて `report_unguarded_exit_traps` を呼ぶ。置くものは
#   `パス=行,行,…` の空白区切り(`-` なら何も置かない。行の綴りは `exit_trap_fixture_line_of` の case)で、ファイルの 1 行目は
#   `#!/usr/bin/env bash`、2 行目から書いた順に並ぶ。期待は `ok` か、`NG` に続けて報告してほしい行(`<根からのパス>:<行番号>`)を
#   空白区切りで並べたもの
# - S1: 本物の根で集めた判定表・テストのスクリプトの一覧に `.github/scripts/red-commits-cases.sh` と
#   `.claude/hooks/session-url-notice-test.sh` が入っている
# - R1: 本物の根で `report_unguarded_exit_traps` を呼ぶ(判定表・テストのスクリプトごとに 1 行)
# - D1: 照合の関数に無いファイルを渡すと 0 以外を返す
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd)" || exit 1

source "$here/cases-report.sh" || exit 1
source "$here/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 根の下の判定表・テストのスクリプト(名前が `*-cases.sh` / `*-test.sh` の `*.sh`。`shell_scripts_of` が見ない場所は見ない)を、
# 1 行 1 本で並べて出す。`*.sh` を一覧にできなければ 0 以外を返す。
#
# $1 探す根
exit_trap_scripts_of() {
  local scripts script
  scripts="$(shell_scripts_of "$1")" || return 1
  [ -n "$scripts" ] || return 0
  while IFS= read -r script; do
    case "${script##*/}" in
      *-cases.sh | *-test.sh) printf '%s\n' "$script" ;;
    esac
  done <<<"$scripts"
}

# ファイルのうち、語 `trap` の後に空白が続く行で、規則 1 に一致して規則 2 を満たさない行と、規則 1 に一致せず規則 3 を
# 満たさない行(ファイルの冒頭)を `<行番号>: <理由>: <行>` で出す。
#
# $1 ファイルのパス
#
# ファイルを読めなければ 0 以外を返す。
unguarded_exit_trap_lines_of() {
  LC_ALL=C awk '
    function is_closed_non_exit_trap(rest) {
      while (match(rest, /^(-p|-l|--)[[:space:]]+/)) rest = substr(rest, RLENGTH + 1)
      if (match(rest, /^(\047[^\047]*\047|"[^"]*"|-)[[:space:]]+/)) rest = substr(rest, RLENGTH + 1)
      while (match(rest, /^(SIG)?(HUP|INT|QUIT|TERM|XFSZ)/)) {
        rest = substr(rest, RLENGTH + 1)
        if (rest == "" || rest ~ /^[\047"`;&|)]/) return 1
        if (!match(rest, /^[[:space:]]+/)) return 0
        rest = substr(rest, RLENGTH + 1)
        if (rest == "" || rest ~ /^[;&|)]/) return 1
      }
      return 0
    }
    /^[[:space:]]*#/ { next }
    /^[[:space:]]*(source|\.)[[:space:]][^#]*\/cases-fixtures\.sh/ { fixtures_read = 1 }
    $0 !~ /(^|[^A-Za-z0-9_])trap[[:space:]]/ { next }
    /^[[:space:]]*trap[ ]\047remove_ignoring_interrupts "\$([A-Za-z_][A-Za-z0-9_]*|[{][A-Za-z_][A-Za-z0-9_]*(:[?])?[}])"\047 EXIT$/ {
      if (!fixtures_read) print FNR ": cases-fixtures.sh を読む行より前で片付ける: " $0
      next
    }
    {
      rest = $0
      while (match(rest, /(^|[^A-Za-z0-9_])trap[[:space:]]+/)) {
        rest = substr(rest, RSTART + RLENGTH)
        if (is_closed_non_exit_trap(rest)) continue
        print FNR ": 補助の形でも、EXIT 以外のシグナルの名前だけを 1 行で指定する形でもない: " $0
        next
      }
    }
  ' "$1"
}

# `<root>` の下の判定表・テストのスクリプトごとに、EXIT の片付けを補助を通して `cases-fixtures.sh` を読んだ後に行うかを 1 行で
# 出す。行わない行があれば、NG の行に続けて `<根からのパス>:<行番号>: <理由>: <行>` を字下げして並べ、`cases_failed` を立てる。
# 読めないファイルは、その旨の NG の行を出して `cases_failed` を立てる。一覧にできない・1 本も見つからないときも NG の行を出して
# `cases_failed` を立てる。
#
# $1 探すルート
# $2 行の頭に出すケース名
report_unguarded_exit_traps() {
  local root="$1" head="$2" scripts script label lines line
  if ! scripts="$(exit_trap_scripts_of "$root")"; then
    printf 'NG   %s %s の下の判定表・テストのスクリプトを一覧にできない\n' "$head" "$root"
    cases_failed=1
    return 0
  fi
  if [ -z "$scripts" ]; then
    printf 'NG   %s %s の下に判定表・テストのスクリプトが見つからない\n' "$head" "$root"
    cases_failed=1
    return 0
  fi
  while IFS= read -r script; do
    label="${script#"$root"/}"
    if ! lines="$(unguarded_exit_trap_lines_of "$script")"; then
      printf 'NG   %s %s を読めない\n' "$head" "$label"
      cases_failed=1
      continue
    fi
    if [ -z "$lines" ]; then
      printf 'ok   %s %s に、EXIT の片付けを補助を通さない・cases-fixtures.sh を読む前に行う行は無い\n' "$head" "$label"
      continue
    fi
    printf 'NG   %s %s に、EXIT の片付けを補助を通さない・cases-fixtures.sh を読む前に行う行がある\n' "$head" "$label"
    while IFS= read -r line; do
      printf '       %s:%s\n' "$label" "$line"
    done <<<"$lines"
    cases_failed=1
  done <<<"$scripts"
}

# 置き場の下の空の `tmp/` を TMPDIR にして、スクリプトを `bash` で走らせ(標準入力は /dev/null、出力は捨てる)、終了コードを出す。
# 置き場を作れなければ `置き場を作れなかった` を出す。
#
# $1 スクリプト
# $2 置き場(無いディレクトリ)
cleanup_status_of() {
  mkdir -p "$2/tmp" || {
    echo "置き場を作れなかった"
    return 0
  }
  TMPDIR="$2/tmp" bash "$1" </dev/null >/dev/null 2>&1
  echo "$?"
}

# 片付けの途中の SIGINT で見る本物の判定表・テストのスクリプトの、根からのパス(並びが E1〜E4)。
interrupted_tables=(
  harness/githooks/lib/comment-style-cases.sh
  harness/githooks/lib/check-roots-cases.sh
  .claude/hooks/session-url-notice-test.sh
  harness/githooks/lib/root-directory-cases.sh
)

c1_label="$(spelled_out 'C1 rm を直に呼ぶ EXIT の @trap@ を持つスクリプトは、偽の rm の下で一時ディレクトリを残して 130 で終わる')"
c2_label="$(spelled_out 'C2 一時ディレクトリの中のディレクトリを rm で消す EXIT の @trap@ を持つスクリプトは、偽の rm の下でも 0 で終わり、片付けの rm に数えない')"
interrupted_labels=()
for ((n = 0; n < ${#interrupted_tables[@]}; n++)); do
  interrupted_labels+=("E$((n + 1)) 片付けの rm に SIGINT が届いても、${interrupted_tables[n]##*/} は一時ディレクトリを残さず、終了コードは届かなかったときと同じ")
done

if is_started_ignoring_interrupts; then
  report_skipped_cases 'この判定表が SIGINT を無視したまま起こされ、偽の rm の SIGINT が届かない' "$c1_label" "$c2_label" \
    "${interrupted_labels[@]}"
else
  spelled_out '@trap@ '\''rm -rf "$work"'\'' EXIT' |
    { printf '%s\n' 'work="$(mktemp -d)" || exit 1' && cat; } |
    place_program "$work/direct-rm/script.sh"
  report "終了コード=130 残り=1 片付けの rm=1" \
    "$(interrupted_cleanup_answer_of "$work/direct-rm/script.sh" "$work/direct-rm/interrupted")" "$c1_label"

  spelled_out '@trap@ '\''rm -rf "$work/sub"'\'' EXIT' |
    { printf '%s\n' 'work="$(mktemp -d)" || exit 1' 'mkdir "$work/sub" || exit 1' && cat; } |
    place_program "$work/nested-rm/script.sh"
  report "終了コード=0 残り=1 片付けの rm=0" \
    "$(interrupted_cleanup_answer_of "$work/nested-rm/script.sh" "$work/nested-rm/interrupted")" "$c2_label"

  for ((n = 0; n < ${#interrupted_tables[@]}; n++)); do
    table="$repo_root/${interrupted_tables[n]}"
    control_status="$(cleanup_status_of "$table" "$work/e$((n + 1))/control")"
    report "終了コード=$control_status 残り=0 片付けの rm=1" \
      "$(interrupted_cleanup_answer_of "$table" "$work/e$((n + 1))/interrupted")" "${interrupted_labels[n]}"
  done
fi

# 照合の表に書いた行の綴りを、置くファイルの 1 行にする。表に知らない綴りなら 1 を返す。
#
# $1 行の綴り
exit_trap_fixture_line_of() {
  case "$1" in
    fixtures) printf '%s\n' 'source "$here/cases-fixtures.sh" || exit 1' ;;
    fixtures-dot) printf '%s\n' '. "$here/cases-fixtures.sh" || exit 1' ;;
    fixtures-bare) printf '%s\n' 'source "$here/cases-fixtures.sh"' ;;
    fixtures-comment) printf '%s\n' '# source "$here/cases-fixtures.sh" || exit 1' ;;
    report-only) printf '%s\n' 'source "$here/cases-report.sh" || exit 1' ;;
    helper) spelled_out '@trap@ '\''remove_ignoring_interrupts "$work"'\'' EXIT' ;;
    helper-checked) spelled_out '@trap@ '\''remove_ignoring_interrupts "${work:?}"'\'' EXIT' ;;
    helper-braced) spelled_out '@trap@ '\''remove_ignoring_interrupts "${work}"'\'' EXIT' ;;
    helper-indented) spelled_out '  @trap@ '\''remove_ignoring_interrupts "$work"'\'' EXIT' ;;
    helper-tail-comment) spelled_out '@trap@ '\''remove_ignoring_interrupts "$work"'\'' EXIT  # 片付ける' ;;
    helper-lowercase) spelled_out '@trap@ '\''remove_ignoring_interrupts "$work"'\'' exit' ;;
    helper-zero) spelled_out '@trap@ '\''remove_ignoring_interrupts "$work"'\'' 0' ;;
    helper-dashdash) spelled_out '@trap@ -- '\''remove_ignoring_interrupts "$work"'\'' EXIT' ;;
    helper-after-cd) spelled_out 'cd "$work" && @trap@ '\''remove_ignoring_interrupts "$work"'\'' EXIT' ;;
    comment) spelled_out '# @trap@ '\''rm -rf "$work"'\'' EXIT' ;;
    ignore-int) spelled_out '@trap@ '\'''\'' INT' ;;
    direct) spelled_out '@trap@ '\''rm -rf "$work"'\'' EXIT' ;;
    cd-root) spelled_out '@trap@ '\''cd / && rm -rf "$work"'\'' EXIT' ;;
    inline-ignore) spelled_out '@trap@ '\''@trap@ "" INT; rm -rf "$work"'\'' EXIT' ;;
    function) spelled_out '@trap@ remove_work EXIT' ;;
    multiline-open) spelled_out '@trap@ '\''' ;;
    multiline-body) printf '%s\n' '  rm -rf "$work"' ;;
    multiline-close) printf '%s\n' "' EXIT" ;;
    heredoc-open) printf '%s\n' 'cat >"$work/s.sh" <<SCRIPT' ;;
    heredoc-close) printf '%s\n' 'SCRIPT' ;;
    fixtures-copied) printf '%s\n' 'cp "$here/cases-fixtures.sh" "$work/fixtures.sh"' ;;
    comment-indented) spelled_out '  # @trap@ '\''rm -rf "$work"'\'' EXIT' ;;
    continued-action) spelled_out '@trap@ '\''rm -rf "$work"'\'' \' ;;
    continued-signal) printf '%s\n' '  EXIT' ;;
    continued-bare) spelled_out '@trap@ \' ;;
    continued-rest) printf '%s\n' '  '\''rm -rf "$work"'\'' EXIT' ;;
    double-quoted-open) spelled_out '@trap@ "' ;;
    double-quoted-body) printf '%s\n' '  rm -rf -- \$work' ;;
    double-quoted-close) printf '%s\n' '" EXIT' ;;
    direct-zeros) spelled_out '@trap@ '\''rm -rf "$work"'\'' 00' ;;
    direct-variable) spelled_out '@trap@ '\''rm -rf "$work"'\'' "$sig"' ;;
    *) return 1 ;;
  esac
}

# 表に書いた置くもの(`パス=行,行,…` の空白区切り。`-` なら何も置かない)を `<root>` の下へ置く。行に表の知らない
# 綴りがあれば 1 を返す。
#
# $1 表に書いた置くもの
# $2 置くルート
place_exit_trap_scripts() {
  local placements="$1" root="$2" placement lines line
  mkdir -p "$root" || return 1
  [ "$placements" = "-" ] && return 0
  for placement in $placements; do
    lines="${placement#*=}"
    {
      for line in ${lines//,/ }; do
        exit_trap_fixture_line_of "$line" || return 1
      done
    } | place_program "$root/${placement%%=*}" || return 1
  done
}

tree_count=0
cases_before=$cases_reported
while IFS='|' read -r expected label placements; do
  [ -n "$label" ] || continue
  tree_count=$((tree_count + 1))
  root="$work/tree-$tree_count"
  decision="表に知らない綴りがある"
  if place_exit_trap_scripts "$placements" "$root"; then
    decision="$(reporting_verdict_of report_unguarded_exit_traps "$root" T)"
  fi
  report "$expected" "$decision" "$(spelled_out "$label")"
done <<'EXIT_TRAP_CASES'
ok|T1 補助の形の @trap@ を cases-fixtures.sh を読む行より後に置けば ok|a-cases.sh=fixtures,helper
NG a-cases.sh:4|T2 ${名前:?} を渡す補助の形は報告しない|a-cases.sh=fixtures,helper-checked,direct
NG a-cases.sh:4|T3 . で cases-fixtures.sh を読んだ後の補助の形は報告しない|a-cases.sh=fixtures-dot,helper,direct
NG a-cases.sh:4|T4 または exit の無い source で cases-fixtures.sh を読んだ後の補助の形は報告しない|a-cases.sh=fixtures-bare,helper,direct
NG a-cases.sh:4|T5 コメント行の @trap@ は報告しない|a-cases.sh=fixtures,comment,direct
NG a-cases.sh:4|T6 EXIT を含まない @trap@ '' INT は報告しない|a-cases.sh=fixtures,ignore-int,direct
NG a-cases.sh:3|T7 rm を直に呼ぶ @trap@ は NG|a-cases.sh=fixtures,direct
NG a-cases.sh:3|T8 cd / の後に rm を呼ぶ @trap@ は NG|a-cases.sh=fixtures,cd-root
NG a-cases.sh:3|T9 @trap@ "" INT を書き込んでから rm を呼ぶ @trap@ は NG|a-cases.sh=fixtures,inline-ignore
NG a-cases.sh:3|T10 関数の名前だけを渡す @trap@ は NG|a-cases.sh=fixtures,function
NG a-cases.sh:3|T11 EXIT の代わりに 0 を書いた補助の形は NG|a-cases.sh=fixtures,helper-zero
NG a-cases.sh:2|T12 補助の形でも cases-fixtures.sh を読む行より前なら NG|a-cases.sh=helper,fixtures
NG a-cases.sh:3|T13 cases-report.sh しか読まないスクリプトの補助の形は NG|a-cases.sh=report-only,helper
NG a-cases.sh:3|T14 cases-fixtures.sh を読む行がコメントなら、補助の形も NG|a-cases.sh=fixtures-comment,helper
NG a-cases.sh:3|T15 @trap@ -- で書いた補助の形は NG|a-cases.sh=fixtures,helper-dashdash
NG a-cases.sh:3|T16 cd の後に続けて書いた補助の形は NG|a-cases.sh=fixtures,helper-after-cd
NG a-test.sh:3|T17 テストのスクリプトの rm を直に呼ぶ @trap@ も NG|a-test.sh=fixtures,direct
NG a-cases.sh:3|T18 判定表・テストのスクリプトでない .sh は照らさない|a-cases.sh=fixtures,direct lib/detector.sh=direct
NG a-cases.sh:3 a-cases.sh:4|T19 1 本に照らす行が 2 行あれば、どちらも報告する|a-cases.sh=fixtures,direct,cd-root
NG|T20 判定表・テストのスクリプトが 1 本も無い根は NG|lib/detector.sh=direct
NG a-cases.sh:3|T21 単引用符で複数行に分けた @trap@ は、頭の行を報告する|a-cases.sh=fixtures,multiline-open,multiline-body,multiline-close
NG a-cases.sh:3|T22 小文字の exit を書いた補助の形は NG|a-cases.sh=fixtures,helper-lowercase
NG a-cases.sh:4|T23 字下げした補助の形は報告しない|a-cases.sh=fixtures,helper-indented,direct
NG a-cases.sh:3|T24 行末にコメントが付いた補助の形は NG|a-cases.sh=fixtures,helper-tail-comment
NG a-cases.sh:4|T25 ${名前} を渡す補助の形は報告しない|a-cases.sh=fixtures,helper-braced,direct
NG a-cases.sh:4|T26 ヒアドキュメントの中の rm を直に呼ぶ @trap@ も NG|a-cases.sh=fixtures,heredoc-open,direct,heredoc-close
NG a-cases.sh:3|T27 行末の \ で次の行の EXIT へ続けた @trap@ は NG|a-cases.sh=fixtures,continued-action,continued-signal
NG a-cases.sh:3|T28 @trap@ \ で次の行へ続けた @trap@ は NG|a-cases.sh=fixtures,continued-bare,continued-rest
NG a-cases.sh:3|T29 二重引用符で複数行に分けた @trap@ は NG|a-cases.sh=fixtures,double-quoted-open,double-quoted-body,double-quoted-close
NG a-cases.sh:3|T30 EXIT の代わりに 00 を書いた @trap@ は NG|a-cases.sh=fixtures,direct-zeros
NG a-cases.sh:3|T31 シグナルを変数で渡す @trap@ は NG|a-cases.sh=fixtures,direct-variable
NG a-cases.sh:3|T32 cases-fixtures.sh を source・. でなく写すだけの行の後の補助の形は NG|a-cases.sh=fixtures-copied,helper
ok|T33 字下げしたコメント行の @trap@ は報告しない|a-cases.sh=comment-indented
EXIT_TRAP_CASES
report_cases_ran EXIT_TRAP_CASES "$cases_before"

# 本物の根で集めた判定表・テストのスクリプトの一覧に、両方のパスが入っていれば `範囲にある`、片方でも無ければ `範囲に無い`、
# 一覧を出せない・件数を確かめられなければ `一覧を出せなかった` を出す。
#
# $1 根からのパス
# $2 根からのパス
real_root_range_of() {
  local scripts count
  scripts="$(exit_trap_scripts_of "$repo_root")" || {
    echo "一覧を出せなかった"
    return 0
  }
  count="$(selected_line_count_of -xF -e "$repo_root/$1" -e "$repo_root/$2" <<<"$scripts")" || {
    echo "一覧を出せなかった"
    return 0
  }
  [ "$count" = 2 ] || {
    echo "範囲に無い"
    return 0
  }
  echo "範囲にある"
}

report "範囲にある" "$(real_root_range_of .github/scripts/red-commits-cases.sh .claude/hooks/session-url-notice-test.sh)" \
  "S1 本物の根で集めた一覧に、判定表の red-commits-cases.sh とテストのスクリプトの session-url-notice-test.sh が入っている"

report_unguarded_exit_traps "$repo_root" R1

missing_status="0"
unguarded_exit_trap_lines_of "$work/missing-cases.sh" >/dev/null 2>&1 || missing_status="0 以外"
report "0 以外" "$missing_status" "D1 無いファイルを渡すと、照合の関数が 0 以外を返す"

exit "$cases_failed"
