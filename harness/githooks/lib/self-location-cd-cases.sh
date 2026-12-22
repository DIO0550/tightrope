#!/usr/bin/env bash
#
# 自分の置き場を解決する行の判定表。根の下の `*.sh`(`.git`・`target`・`node_modules` の下は見ない)から、次の 2 つを照らす。
#
# 1. 置き場を素の `cd` で解決する行。`cd` / `pushd` と同じ行に `$0`・`${0…}`・`BASH_SOURCE` を書いた行で、
#    `CDPATH= cd`(値を空にした `CDPATH` を付けた `cd`。`MYCDPATH= cd` のように `CDPATH` の前に名前の字が続くものは含まない)の
#    出現を除いても `cd` / `pushd` が残るものを拾う。UTF-8 でないバイトを含む行も、ロケールによらず照らす
# 2. 置き場の行の、`cd` に失敗したときの終わり方。ファイルごとに、`CDPATH= cd` の後ろに `$0`・`${0…}`・`BASH_SOURCE` を
#    書いた最初の行だけを照らし、2 行目以降は見ない。通すのは、行が次のどちらかの形で、その後ろの行末までが種類ごとの
#    終わり方と完全に一致するときだけで、知らない形は落とす。`<置き場>` は `$0` か `${BASH_SOURCE[0]}`、`--` は `dirname` の
#    ものだけ省け、行は字下げしてよい
#    - `<名前>="$(CDPATH= cd -- "$(dirname -- "<置き場>")" && pwd)"`。`dirname` の `)` の後ろの `/..` の繰り返し・
#      `pwd -P`・閉じの `"` の前の固定のパスは付けてよい
#    - `CDPATH= cd -- "$(dirname -- "<置き場>")"`。`dirname` の `)` の後ろの `/..` の繰り返しは付けてよい
#
# 種類ごとの終わり方(根からのパスで、上から順に最初に当たった種類。綴りは `self_location_ending_of`)
# - 判定表・テスト(`*-cases.sh` / `*-test.sh`): `|| exit 1`
# - 層 3 のフック(`.claude/hooks/` の直下): `|| exit 0`
# - CI のスクリプト(`.github/scripts/` の直下): `|| exit 127`
# - 読み込まれる lib(`sourced_libs` に並べたパス): `|| return 1`
# - それ以外(直接走らせる検査・ツール): `<ファイル名の頭>: 自分の置き場を解決できない` を標準エラーへ出して `exit 2`。
#   `sourced_libs` に無い lib もここに入る
#
# どちらもコメント行(字下げしたものも)は照らさない。照らすのは字句で、行継続で分けた `cd` と、`dirname` を変数に入れてから
# 渡す `cd` と、引用した `'cd'` は照らさない。`dirname` が空を返す形は、`cd -- ""` がカレントディレクトリの
# まま成功して(bash 5.2 で確かめた)、2 の終わり方を持つ行でも止まらないが、照らさない。
#
# 使い方: bash harness/githooks/lib/self-location-cd-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# このファイルで `$0`・`${0…}`・`BASH_SOURCE` と同じ行に素の `cd` / `pushd` を書くとき(フィクスチャ・ケース名)は
# `@cd@` / `@pushd@` と書き、置くときと出すときに戻す(`cases-fixtures.sh` の `spelled_out`)。`*.sh` の一覧は
# `cases-fixtures.sh` の `shell_scripts_of` で作り、E3 の偽の `find` は `cases-fixtures.sh` の
# `listed_then_failing_find_path_prefix_of` で置く。
#
# ケース
# - R1: 本物の根で `report_bare_cd_self_location` を呼ぶ
# - R2: 本物の根で集めた `*.sh` の一覧に、`range_samples` に並べたパス(`harness`・`.claude` の `hooks` と `skills`・
#   `.github/scripts` の下のスクリプトと、この判定表)がすべて入っている
# - R3・R4: `comment-style-cases.sh` の置き場の行(`here=` で始まる行)だけを取り出し、P1・P2 と同じ呼び方で解決した置き場が、
#   そのままなら 1 行(R3)、`CDPATH= cd` を素の `cd` に書き戻すと 2 行(R4)になる。`comment-style-cases.sh` のケースは
#   走らせないので、その成否には左右されない。置き場の行が無ければ 0 行になり、どちらも NG になる
# - R5: 本物の根で `report_misended_self_location` を呼ぶ
# - 読み込まれる lib の表(`sourced_libs`): 並べたパスごとに、置き場の行を持ち、それを読み込む行が
#   `harness`・`.claude`・`.github` の下のどれかの `*.sh` にある
# - T1・T2: 読み込まれる lib の表の照合に、直接走らせる検査を渡すと読み込む行が無いと答え、置き場の行の無い lib を渡すと
#   置き場の行が無いと答える
# - F の表(`期待|ケース名|走らせ方|根からのパス`): 作業ツリーの `harness` と `.claude` の写しのスクリプトを、無いパスを出す
#   偽の `dirname` の下で走らせ、終了コードと、`cd` の失敗の行を除いた出力を照らす。走らせ方が `source` のケースは、
#   読み込んだ側へ戻ったことを示す行も照らすので、`return` の代わりに `exit` で終わる lib は同じ終了コードでも落ちる
# - P1・P2: `CDPATH=.` を付けて `./` の無い相対パスで呼んだスクリプトが、素の `cd` で解決した置き場は 2 行、
#   `CDPATH= cd --` で解決した置き場は 1 行になる
# - 照合の表(`期待|ケース名|置くもの`): 一時ディレクトリにファイルを置いて、M・E1 は `report_bare_cd_self_location`、V は
#   `report_misended_self_location` を呼ぶ。置くものは `パス=行,行,…` の空白区切り(`-` なら何も置かない。行の綴りは `self_location_line_of` の case)で、
#   ファイルの 1 行目は `#!/usr/bin/env bash`、2 行目から書いた順に並ぶ。期待は `ok` か、`NG` に続けて報告してほしい行
#   (`<根からのパス>:<行番号>`)を空白区切りで並べたもの
# - E2: 照合の grep が 1 本のファイルを読めずに 2 で終わると、NG にする
# - E3: `find` が一覧を出してから 0 以外で終わると、一覧を出せないとして NG にする
# - E4: `*.sh` の一覧を渡す here-string を書けず、1 本も照らせないと NG にする
# - E5: 終わり方の照合の sed が 2 で終わると、NG にする
# - D1・D2: 2 つの照合の関数に無いファイルを渡すと、どちらも 2 を返す
# - L1: `LC_ALL` を `C.UTF-8`(`C.utf8`)にして呼んでも、UTF-8 でないバイトを含む行を拾う。`locale -a` にどちらの綴りも
#   無ければ、飛ばしたことを `skip` の行で出す
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# ファイルのうち、自分の置き場を素の `cd` で解決する行(ファイルの冒頭を参照)を `<行番号>: <行>` で出す。
#
# $1 ファイルのパス
#
# ファイルを読めない・照らせなければ何も出さずに 2 を返し、それ以外は 0 を返す。
bare_cd_self_location_lines_of() {
  local candidates status
  candidates="$(LC_ALL=C grep -nE '\$0|\$[{]0|BASH_SOURCE' "$1")"
  status=$?
  [ "$status" -ge 2 ] && return 2
  [ -n "$candidates" ] || return 0
  printf '%s\n' "$candidates" | LC_ALL=C sed -nE '
h
s/^[0-9]+://
/^[[:space:]]*#/d
s/(^|[^A-Za-z0-9_])CDPATH=[[:space:]]+cd[[:space:]]/\1CDPATH=_/g
/(^|[^A-Za-z0-9_])(cd|pushd)([[:space:]]|$)/ { g; s/^([0-9]+):/\1: /; p; }
' || return 2
  return 0
}

# 読み込まれる lib の、根からのパス。直接は走らせないものだけを並べる。
sourced_libs=(
  .claude/hooks/lib/cases-fixtures.sh
  harness/githooks/lib/cargo-metadata.sh
  harness/githooks/lib/disallowed-clippy.sh
  harness/githooks/lib/files-by-name.sh
  harness/githooks/lib/pair-brackets-check.sh
  harness/githooks/lib/test-file-path.sh
)

# 置き場の行の後ろに続くはずの、種類ごとの終わり方を出す(種類はファイルの冒頭を参照)。
#
# $1 スクリプトの、根からのパス
self_location_ending_of() {
  local relative="$1" name="${1##*/}" lib
  case "$name" in
    *-cases.sh | *-test.sh)
      printf '%s\n' ' || exit 1'
      return 0
      ;;
  esac
  case "${relative%/*}" in
    .claude/hooks)
      printf '%s\n' ' || exit 0'
      return 0
      ;;
    .github/scripts)
      printf '%s\n' ' || exit 127'
      return 0
      ;;
  esac
  for lib in "${sourced_libs[@]}"; do
    [ "$relative" = "$lib" ] || continue
    printf '%s\n' ' || return 1'
    return 0
  done
  printf ' || { echo "%s: 自分の置き場を解決できない" >&2; exit 2; }\n' "${name%.sh}"
}

# ファイルのうち、`CDPATH= cd` で自分の置き場を解決する最初の行(コメント行は除く)を `<行番号>: <行>` で出す。
#
# $1 ファイルのパス
#
# 行が無ければ何も出さずに 0 を返す。ファイルを読めなければ 2 を返す。
first_self_location_line_of() {
  LC_ALL=C awk '
    /^[ \t]*#/ { next }
    /(^|[^A-Za-z0-9_])CDPATH=[ \t]+cd[ \t].*([$]0|[$][{]0|BASH_SOURCE)/ { print NR ": " $0; exit }
  ' "$1" || return 2
}

# 置き場を解決する式の、終わり方の前までの形(`sed -E` に渡す。ファイルの冒頭を参照)。
self_location_dirname_form='"[$][(]dirname (-- )?"([$]0|[$][{]BASH_SOURCE\[0\][}])"[)](/[.][.])*"'
self_location_assignment_form='^[[:blank:]]*[A-Za-z_][A-Za-z0-9_]*="[$][(]CDPATH= cd -- '"$self_location_dirname_form"' && pwd( -P)?[)](/[A-Za-z0-9._/-]+)?"'
self_location_statement_form='^[[:blank:]]*CDPATH= cd -- '"$self_location_dirname_form"

# ファイルの置き場の最初の行が、種類ごとの終わり方を持たなければ `<行番号>: <行>(求める終わり方: <終わり方>)` で出す。
#
# $1 ファイルのパス
# $2 種類を決める、根からのパス
#
# ファイルを読めない・照らせなければ何も出さずに 2 を返し、それ以外は 0 を返す。
misended_self_location_lines_of() {
  local first ending wanted
  first="$(first_self_location_line_of "$1")" || return 2
  [ -n "$first" ] || return 0
  ending="$(printf '%s\n' "${first#*: }" |
    LC_ALL=C sed -E -e "s,$self_location_assignment_form,," -e t -e "s,$self_location_statement_form,,")" || return 2
  wanted="$(self_location_ending_of "$2")"
  [ "$ending" = "$wanted" ] || printf '%s(求める終わり方:%s)\n' "$first" "$wanted"
  return 0
}

# `<root>` の下の `*.sh` のどれからも、照合の関数が行を出さなければ `ok   <ケース名>` を 1 行出す。出せば NG の行に
# 続けて `<根からのパス>:<照合の関数が出した行>` を字下げして並べ、`cases_failed` を立てる。読めないファイルは字下げした
# `<根からのパス> を読めない` の行で、拾った行を 1 行ずつに分けられなかったファイルは `<根からのパス> の照らした行を
# 並べられない` の行で並べ、`cases_failed` を立てる。`*.sh` を一覧にできない・1 本も見つからない・一覧を読めないときも
# NG の行を出して `cases_failed` を立てる。
#
# $1 照合の関数(ファイルのパスと根からのパスを渡して呼び、拾った行を `<行番号>: ` で始めて出す。照らせなければ 0 以外)
# $2 探すルート
# $3 報告に出すケース名
report_no_picked_lines() {
  local lines_of="$1" root="$2" label="$3" scripts script relative lines line details="" scanned=0
  if ! scripts="$(shell_scripts_of "$root")"; then
    printf 'NG   %s(%s の下の .sh を一覧にできない)\n' "$label" "$root"
    cases_failed=1
    return 0
  fi
  if [ -z "$scripts" ]; then
    printf 'NG   %s(%s の下に .sh が見つからない)\n' "$label" "$root"
    cases_failed=1
    return 0
  fi
  while IFS= read -r script; do
    scanned=$((scanned + 1))
    relative="${script#"$root"/}"
    if ! lines="$("$lines_of" "$script" "$relative")"; then
      details+="       $relative を読めない"$'\n'
      continue
    fi
    [ -n "$lines" ] || continue
    while LC_ALL=C IFS= read -r line; do
      details+="       $relative:$line"$'\n'
    done <<<"$lines" || details+="       $relative の照らした行を並べられない"$'\n'
  done <<<"$scripts"
  if [ "$scanned" -eq 0 ]; then
    printf 'NG   %s(%s の下の .sh の一覧を読めない)\n' "$label" "$root"
    cases_failed=1
    return 0
  fi
  if [ -z "$details" ]; then
    printf 'ok   %s\n' "$label"
    return 0
  fi
  printf 'NG   %s\n%s' "$label" "$details"
  cases_failed=1
}

# `<root>` の下の `*.sh` に、自分の置き場を素の `cd` で解決する行が無いかを報告する(`report_no_picked_lines`)。
#
# $1 探すルート
# $2 報告に出すケース名
report_bare_cd_self_location() {
  report_no_picked_lines bare_cd_self_location_lines_of "$1" "$2"
}

# `<root>` の下の `*.sh` の置き場の最初の行が、種類ごとの終わり方を持つかを報告する(`report_no_picked_lines`)。
#
# $1 探すルート
# $2 報告に出すケース名
report_misended_self_location() {
  report_no_picked_lines misended_self_location_lines_of "$1" "$2"
}

report_bare_cd_self_location "$repo_root" "R1 本物の根の .sh に、自分の置き場を素の cd で解決する行が無い"
report_misended_self_location "$repo_root" "R5 本物の根の .sh の置き場の行は、種類ごとの終わり方を持つ"

# 読み込まれる lib が、置き場の行を持つかと、それを読み込む行(コメント行は除く)が `harness`・`.claude`・`.github` の下のどれかの
# `*.sh` にあるかを `<置き場の行の有無>・<読み込む行の有無>` で出す。
#
# $1 lib の、根からのパス
sourced_lib_state_of() {
  local name="${1##*/}" first location="置き場の行が無い" loading="読み込む行が無い" loading_form
  first="$(first_self_location_line_of "$repo_root/$1" 2>/dev/null)" && [ -n "$first" ] && location="置き場の行がある"
  loading_form='^([^#]*[^A-Za-z0-9_#])?([.]|source)[[:blank:]]+"[^"]*/'"${name%.sh}"'[.]sh"'
  LC_ALL=C grep -rqE --include='*.sh' "$loading_form" "$repo_root/harness" "$repo_root/.claude" "$repo_root/.github" &&
    loading="読み込む行がある"
  echo "$location・$loading"
}

cases_before=$cases_reported
for sourced_lib in "${sourced_libs[@]}"; do
  report "置き場の行がある・読み込む行がある" "$(sourced_lib_state_of "$sourced_lib")" \
    "T 読み込まれる lib の一覧の $sourced_lib は、置き場の行を持ち、読み込まれている"
done
report_cases_ran "読み込まれる lib の表(sourced_libs)" "$cases_before"

report "置き場の行がある・読み込む行が無い" "$(sourced_lib_state_of harness/githooks/lib/toolchain-files.sh)" \
  "T1 直接走らせる検査(toolchain-files.sh)を渡すと、読み込む行が無いと答える"
report "置き場の行が無い・読み込む行がある" "$(sourced_lib_state_of harness/githooks/lib/root-directory.sh)" \
  "T2 置き場の行の無い lib(root-directory.sh)を渡すと、置き場の行が無いと答える"

# 本物の根で集めた `*.sh` の一覧に入っているはずのスクリプトの、根からのパス。
range_samples=(
  harness/githooks/lib/clippy-config-cases.sh
  harness/githooks/lib/self-location-cd-cases.sh
  .claude/hooks/lib/cases-fixtures.sh
  .claude/skills/discord-notify/send-test.sh
  .github/scripts/red-commits.sh
)

# 本物の根で集めた `*.sh` の一覧に、`range_samples` のパスがすべて入っていれば `範囲にある`、1 つでも無ければ `範囲に無い`、
# 一覧を出せない・件数を確かめられなければ `一覧を出せなかった` を出す。
real_root_range_of() {
  local scripts count sample patterns=()
  scripts="$(shell_scripts_of "$repo_root")" || {
    echo "一覧を出せなかった"
    return 0
  }
  for sample in "${range_samples[@]}"; do
    patterns+=(-e "$repo_root/$sample")
  done
  count="$(selected_line_count_of -xF "${patterns[@]}" <<<"$scripts")" || {
    echo "一覧を出せなかった"
    return 0
  }
  [ "$count" = "${#range_samples[@]}" ] || {
    echo "範囲に無い"
    return 0
  }
  echo "範囲にある"
}

report "範囲にある" "$(real_root_range_of)" \
  "R2 本物の根で集めた .sh に、harness・.claude の hooks と skills・.github/scripts の下のスクリプトとこの判定表が入っている"

# 写しのスクリプトを、無いパスを出す偽の `dirname` を PATH の先頭に置いて走らせ、`<終了コード>・<出力>` を出す。出力は標準出力と
# 標準エラーの行を `|` でつないだもので、`cd` がその無いパスに失敗した行を除き、残らなければ `無し`。
#
# $1 走らせ方(`run` は bash で走らせ、`source` は bash に読み込ませる。`source` では、読み込みから戻ったら
#    `読み込んだ側へ戻った` の行を出し、読み込みの終了コードで終わる)
# $2 写しのスクリプトのパス
unresolved_self_location_outcome_of() {
  local way="$1" script="$2" output status remaining command
  case "$way" in
    run) command=(bash "$script") ;;
    source) command=(bash -c '. "$1"; status=$?; echo 読み込んだ側へ戻った; exit "$status"' bash "$script") ;;
    *)
      echo "表に知らない走らせ方がある"
      return 0
      ;;
  esac
  output="$(PATH="$unresolving_bin:$PATH" LC_ALL=C "${command[@]}" </dev/null 2>&1)"
  status=$?
  remaining="$(printf '%s\n' "$output" | LC_ALL=C grep -vF ": cd: $unresolved_dir: " | paste -sd '|' -)"
  echo "$status・${remaining:-無し}"
}

real_tree="$work/real"
real_copied=no
if mkdir -p "$real_tree" && cp -R "$repo_root/harness" "$repo_root/.claude" "$real_tree/"; then
  real_copied=yes
fi
unresolved_dir="$work/unresolved"
unresolving_bin="$work/unresolving-dirname-bin"
unresolving_placed=no
printf 'printf "%%s\\n" %q\n' "$unresolved_dir" | place_program "$unresolving_bin/dirname" && unresolving_placed=yes
cases_before=$cases_reported
while IFS='|' read -r expected label way copied_script; do
  [ -n "$label" ] || continue
  decision="写しか偽の dirname を置けなかった"
  if [ "$real_copied$unresolving_placed" = yesyes ]; then
    decision="$(unresolved_self_location_outcome_of "$way" "$real_tree/$copied_script")"
  fi
  report "$expected" "$decision" "$label"
done <<'UNRESOLVED_SELF_LOCATION_CASES'
1・無し|F1 置き場への cd に失敗した判定表は、何も読み込まずに 1 で終わる|run|harness/githooks/lib/io-outside-driver-cases.sh
2・toolchain-files: 自分の置き場を解決できない|F2 置き場への cd に失敗した検査は、何も読み込まずに理由の行を出して 2 で終わる|run|harness/githooks/lib/toolchain-files.sh
1・読み込んだ側へ戻った|F3 置き場への cd に失敗した lib は、何も読み込まずに 1 を返す|source|harness/githooks/lib/files-by-name.sh
0・無し|F4 置き場への cd に失敗したフックは、何も読み込まずに 0 で終わる|run|.claude/hooks/post-merge-review.sh
1・無し|F5 置き場への cd に失敗した set -e のテストは、何も読み込まずに 1 で終わる|run|.claude/hooks/hook-canary-test.sh
UNRESOLVED_SELF_LOCATION_CASES
report_cases_ran UNRESOLVED_SELF_LOCATION_CASES "$cases_before"

# 置き場を出すスクリプトを `<root>/d/s.sh` に置き、`<root>` をカレントにして `CDPATH=.` を付けて `./` の無い相対パスで
# 走らせ、出た行のうち空でないものの数を出す(置き場が空なら 0)。環境の `here` は引き継がない。数えられなければ `数えられない` を出す。
#
# $1 置くルート
# $2 置き場を解決する行(`@cd@` の綴りのままか、スクリプトから取り出した実物の行)
self_location_line_count_of() {
  local root="$1" resolving="$2" output
  {
    spelled_out "$resolving"
    printf '%s\n' 'printf "%s\n" "$here"'
  } | place_program "$root/d/s.sh" || {
    echo "数えられない"
    return 0
  }
  output="$(cd "$root" && CDPATH=. here= bash d/s.sh)"
  selected_line_count_of . <<<"$output" || echo "数えられない"
}

# `comment-style-cases.sh` の置き場の行。無ければ空。
comment_style_self_location_line="$(grep '^here=' "$here/comment-style-cases.sh")"
report 1 "$(self_location_line_count_of "$work/r3" "$comment_style_self_location_line")" \
  "R3 CDPATH=. を付けて ./ の無い相対パスで呼んでも、comment-style-cases.sh の置き場の行で解決した置き場は 1 行になる"
report 2 "$(self_location_line_count_of "$work/r4" "${comment_style_self_location_line/CDPATH= cd/cd}")" \
  "R4 comment-style-cases.sh の置き場の行を素の cd に書き戻すと、R3 と同じ呼び方で 2 行になる"
report 2 "$(self_location_line_count_of "$work/p1" 'here="$(@cd@ "$(dirname "${BASH_SOURCE[0]}")" && pwd)"')" \
  "P1 CDPATH=. を付けて ./ の無い相対パスで呼ぶと、素の cd で解決した置き場は 2 行になる"
report 1 "$(self_location_line_count_of "$work/p2" 'here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"')" \
  "P2 CDPATH=. を付けて ./ の無い相対パスで呼んでも、CDPATH= cd -- で解決した置き場は 1 行になる"

# 照合の表の `<行の綴り>+<終わり方の綴り>` の、終わり方の綴りを行の後ろに続く字にする。表に知らない綴りなら 1 を返す。
#
# $1 終わり方の綴り
placed_ending_of() {
  case "$1" in
    exit-0) printf '%s\n' ' || exit 0' ;;
    exit-1) printf '%s\n' ' || exit 1' ;;
    exit-127) printf '%s\n' ' || exit 127' ;;
    return-1) printf '%s\n' ' || return 1' ;;
    true) printf '%s\n' ' || true' ;;
    tool-exit-2) printf '%s\n' ' || { echo "tool: 自分の置き場を解決できない" >&2; exit 2; }' ;;
    *) return 1 ;;
  esac
}

# 照合の表に書いた行の綴り(`<行の綴り>+<終わり方の綴り>` なら、行に終わり方を続ける)を、置くファイルの 1 行にする。
# 表に知らない綴りなら 1 を返す。
#
# $1 行の綴り
self_location_line_of() {
  local line ending
  case "$1" in
    *+*)
      line="$(self_location_line_of "${1%%+*}")" || return 1
      ending="$(placed_ending_of "${1#*+}")" || return 1
      printf '%s\n' "$line$ending"
      ;;
    guarded-statement) printf '%s\n' 'CDPATH= cd -- "$(dirname -- "$0")"' ;;
    guarded-indented-statement) printf '%s\n' '  CDPATH= cd -- "$(dirname -- "$0")"' ;;
    guarded-suffixed) printf '%s\n' '  target="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)/target"' ;;
    guarded-plain-dirname) printf '%s\n' 'here="$(CDPATH= cd -- "$(dirname "$0")" && pwd)"' ;;
    guarded-indented) printf '%s\n' '  here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"' ;;
    guarded-local) printf '%s\n' '  local here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"' ;;
    guarded-readonly) printf '%s\n' 'readonly here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"' ;;
    guarded-semicolon) printf '%s\n' 'here="$(CDPATH= cd -- "$(dirname -- "$0")"; pwd)"' ;;
    guarded-or-pwd) printf '%s\n' 'here="$(CDPATH= cd -- "$(dirname -- "$0")" || pwd)"' ;;
    guarded-pwd-or-true) printf '%s\n' 'here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd || true)"' ;;
    guarded-then-basename) printf '%s\n' 'script="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/$(basename "$0")"' ;;
    guarded-trimmed-zero) printf '%s\n' 'here="$(CDPATH= cd -- "${0%/*}" && pwd)"' ;;
    guarded-braced-zero) printf '%s\n' 'here="$(CDPATH= cd -- "$(dirname -- "${0}")" && pwd)"' ;;
    guarded-without-dashes) printf '%s\n' 'here="$(CDPATH= cd "$(dirname -- "$0")" && pwd)"' ;;
    guarded-comment) printf '%s\n' '# here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"' ;;
    subst) spelled_out 'here="$(@cd@ "$(dirname "${BASH_SOURCE[0]}")" && pwd)"' ;;
    statement) spelled_out '@cd@ "$(dirname "$0")"' ;;
    parent) spelled_out 'root="$(@cd@ "$(dirname "$0")/../.." && pwd)"' ;;
    valued-cdpath) spelled_out 'here="$(CDPATH=. @cd@ -- "$(dirname -- "$0")" && pwd)"' ;;
    physical) spelled_out 'here="$(@cd@ -P "$(dirname "$0")" && pwd)"' ;;
    braced-zero) spelled_out 'here="$(@cd@ "$(dirname "${0}")" && pwd)"' ;;
    pushd) spelled_out '@pushd@ "$(dirname "$0")" >/dev/null' ;;
    guarded-then-bare) spelled_out 'a="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"; @cd@ "$(dirname "$0")"' ;;
    trimmed-source) spelled_out 'here="$(@cd@ "${BASH_SOURCE[0]%/*}" && pwd)"' ;;
    guarded) spelled_out 'here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"' ;;
    comment) spelled_out '# @cd@ "$(dirname "$0")"' ;;
    dirname-only) spelled_out 'here="$(dirname "$0")"' ;;
    other-cd) spelled_out '@cd@ "$work"' ;;
    indented-comment) spelled_out '  # @cd@ "$(dirname "$0")"' ;;
    twice-guarded) spelled_out 'a="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"; b="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"' ;;
    prefixed-cdpath) spelled_out 'here="$(MYCDPATH= @cd@ -- "$(dirname -- "$0")" && pwd)"' ;;
    non-utf8-tail) printf '%s # caf\351\n' "$(spelled_out '@cd@ "$(dirname "$0")"')" ;;
    *) return 1 ;;
  esac
}

# 表に書いた置くもの(`パス=行,行,…` の空白区切り。`-` なら何も置かない)を `<root>` の下へ置く。行に表の知らない
# 綴りがあれば 1 を返す。
#
# $1 表に書いた置くもの
# $2 置くルート
place_self_location_scripts() {
  local placements="$1" root="$2" placement lines line
  mkdir -p "$root" || return 1
  [ "$placements" = "-" ] && return 0
  for placement in $placements; do
    lines="${placement#*=}"
    {
      for line in ${lines//,/ }; do
        self_location_line_of "$line" || return 1
      done
    } | place_program "$root/${placement%%=*}" || return 1
  done
}

tree_count=0

# 標準入力の照合の表(形はファイルの冒頭を参照)のケースごとに、置くものを新しいルートへ置いて報告の関数を呼び、その判定を
# 期待と照らして報告する。
#
# $1 報告の関数(探すルートと報告に出すケース名を渡して呼ぶ)
report_placed_script_cases() {
  local reporting="$1" expected label placements root decision
  while IFS='|' read -r expected label placements; do
    [ -n "$label" ] || continue
    tree_count=$((tree_count + 1))
    root="$work/tree-$tree_count"
    decision="表に知らない綴りがある"
    if place_self_location_scripts "$placements" "$root"; then
      decision="$(reporting_verdict_of "$reporting" "$root" "$label")"
    fi
    report "$expected" "$decision" "$(spelled_out "$label")"
  done
}

cases_before=$cases_reported
report_placed_script_cases report_bare_cd_self_location <<'SELF_LOCATION_CASES'
NG a.sh:2|M1 $(@cd@ "$(dirname …)" && pwd) で置き場を解決する行を拾う|a.sh=subst
NG a.sh:2|M2 文の @cd@ で置き場へ移る行を拾う|a.sh=statement
NG a.sh:2|M3 dirname の後ろにパスが続く行を拾う|a.sh=parent
NG a.sh:2|M4 値を空にしない CDPATH を付けた @cd@ の行を拾う|a.sh=valued-cdpath
NG a.sh:2|M5 @cd@ -P の行を拾う|a.sh=physical
NG a.sh:2|M6 ${0} を渡す行を拾う|a.sh=braced-zero
NG a.sh:2 lib/b.sh:3|M7 2 つのディレクトリに置いた行を、どちらも報告する|a.sh=subst lib/b.sh=guarded,statement
NG a.sh:3|M8 CDPATH= cd -- の行は拾わない|a.sh=guarded,subst
NG a.sh:3|M9 コメント行は拾わない|a.sh=comment,subst
NG a.sh:3|M10 dirname を @cd@ に渡さない行は拾わない|a.sh=dirname-only,subst
NG a.sh:3|M11 自分の置き場でない @cd@ の行は拾わない|a.sh=other-cd,subst
NG a.sh:2|M12 .git の下の .sh は見ない|a.sh=subst .git/hooks/b.sh=subst
NG a.sh:2|M13 target の下の .sh は見ない|a.sh=subst target/debug/b.sh=subst
NG a.sh:2|M14 node_modules の下の .sh は見ない|a.sh=subst node_modules/pkg/b.sh=subst
NG a.sh:2|M15 @pushd@ で置き場へ移る行を拾う|a.sh=pushd
NG a.sh:2|M16 CDPATH= cd -- の後ろに素の @cd@ が続く行を拾う|a.sh=guarded-then-bare
NG a.sh:2|M17 dirname を通さず BASH_SOURCE を削って渡す行を拾う|a.sh=trimmed-source
NG .claude/hooks/a.sh:2 .github/scripts/b.sh:2|M18 名前が . で始まるディレクトリ(.claude・.github)の下の .sh も見る|.claude/hooks/a.sh=subst .github/scripts/b.sh=subst
NG a.sh:2 a.sh:3|M19 1 つのファイルに 2 行あれば、どちらの行も報告する|a.sh=subst,statement
NG a.sh:3|M20 字下げしたコメント行は拾わない|a.sh=indented-comment,subst
NG a.sh:3|M21 CDPATH= cd -- が 2 つ並ぶ行は拾わない|a.sh=twice-guarded,subst
NG a.sh:2|M22 MYCDPATH= のように CDPATH の前に名前の字が続く変数を付けた @cd@ の行を拾う|a.sh=prefixed-cdpath
NG|E1 .sh が 1 本も無い根は NG|-
SELF_LOCATION_CASES
report_cases_ran SELF_LOCATION_CASES "$cases_before"

cases_before=$cases_reported
report_placed_script_cases report_misended_self_location <<'SELF_LOCATION_ENDING_CASES'
ok|V1 判定表は exit 1 で終わる行を通す|a-cases.sh=guarded+exit-1
ok|V2 テストは exit 1 で終わる行を通す|a-test.sh=guarded+exit-1
ok|V3 .claude/hooks の直下のフックは exit 0 で終わる行を通す|.claude/hooks/a.sh=guarded+exit-0
ok|V4 .github/scripts の直下のスクリプトは exit 127 で終わる行を通す|.github/scripts/a.sh=guarded+exit-127
ok|V5 一覧にある lib は return 1 で返る行を通す|harness/githooks/lib/files-by-name.sh=guarded+return-1
ok|V6 直接走らせる検査は、ファイル名の頭を付けた理由の行を出して exit 2 で終わる行を通す|harness/githooks/lib/tool.sh=guarded+tool-exit-2
ok|V7 .claude/hooks・.github/scripts の直下でも、判定表・テストは exit 1 で終わる行を通す|.claude/hooks/a-test.sh=guarded+exit-1 .github/scripts/a-cases.sh=guarded+exit-1
ok|V8 置き場へ移る文に終わり方を続けた行を通す|a-test.sh=guarded-statement+exit-1
ok|V9 字下げ・dirname の後ろの /..・pwd -P・固定のパスの続く行を通す|a-cases.sh=guarded-suffixed+exit-1
ok|V10 -- の無い dirname に $0 を渡す行を通す|a-cases.sh=guarded-plain-dirname+exit-1
NG .claude/hooks/a.sh:2 .github/scripts/a.sh:2 a-cases.sh:2 harness/githooks/lib/files-by-name.sh:2 harness/githooks/lib/tool.sh:2|V11 どの種類も、終わり方の無い行は NG|a-cases.sh=guarded .claude/hooks/a.sh=guarded .github/scripts/a.sh=guarded harness/githooks/lib/files-by-name.sh=guarded harness/githooks/lib/tool.sh=guarded
NG .claude/hooks/a.sh:2 .claude/hooks/lib/a.sh:2 .github/scripts/a.sh:2 a-cases.sh:2 harness/githooks/lib/files-by-name.sh:2 harness/githooks/lib/tool.sh:2|V12 別の種類の終わり方は NG|a-cases.sh=guarded+exit-0 .claude/hooks/a.sh=guarded+exit-1 .claude/hooks/lib/a.sh=guarded+exit-0 .github/scripts/a.sh=guarded+exit-1 harness/githooks/lib/files-by-name.sh=guarded+exit-1 harness/githooks/lib/tool.sh=guarded+exit-1
NG harness/githooks/lib/other.sh:2|V13 理由の行の頭が別のファイルの名前なら NG|harness/githooks/lib/other.sh=guarded+tool-exit-2
NG harness/githooks/lib/files-by-name.sh:2|V14 local を付けた代入は NG|harness/githooks/lib/files-by-name.sh=guarded-local+return-1
NG a-cases.sh:2|V15 readonly を付けた代入は NG|a-cases.sh=guarded-readonly+exit-1
NG a-cases.sh:2|V16 cd と pwd を ; でつないだ行は NG|a-cases.sh=guarded-semicolon+exit-1
NG a-cases.sh:2|V17 true で続ける行は NG|a-cases.sh=guarded+true
NG harness/githooks/lib/unlisted.sh:2|V18 一覧に無い lib が return 1 で返る行は NG|harness/githooks/lib/unlisted.sh=guarded+return-1
NG harness/githooks/lib/tool.sh:2|V19 検査の字下げした行が return 1 で返るなら NG|harness/githooks/lib/tool.sh=guarded-indented+return-1
NG a-cases.sh:3|V20 コメント行を飛ばして、その後の最初の行を照らす|a-cases.sh=guarded-comment,guarded
NG b-cases.sh:2|V21 2 行目以降の置き場の行は照らさない|a-cases.sh=guarded+exit-1,guarded b-cases.sh=guarded,guarded+exit-1
NG a-cases.sh:2|V22 $( ) の中で、cd に失敗したら pwd へ進む行は NG|a-cases.sh=guarded-or-pwd+exit-1
NG a-cases.sh:2|V23 $( ) の中で、pwd の後ろに true で続ける行は NG|a-cases.sh=guarded-pwd-or-true+exit-1
NG a-cases.sh:2|V24 $( ) の後ろに、固定のパスでなく $(basename "$0") が続く行は NG|a-cases.sh=guarded-then-basename+exit-1
NG a-cases.sh:2|V25 dirname を通さず ${0%/*} を渡す行も照らし、終わり方が無ければ NG|a-cases.sh=guarded-trimmed-zero
NG a-cases.sh:2|V26 dirname に ${0} を渡す行は、exit 1 で終わっても NG|a-cases.sh=guarded-braced-zero+exit-1
NG .github/scripts/lib/a.sh:2|V27 .github/scripts の直下でないスクリプトが exit 127 で終わる行は NG|.github/scripts/lib/a.sh=guarded+exit-127
NG other/files-by-name.sh:2|V28 一覧の lib とファイル名だけが同じスクリプトが return 1 で返る行は NG|other/files-by-name.sh=guarded+return-1
NG a-cases.sh:2|V29 CDPATH= cd の後ろに -- の無い行は、exit 1 で終わっても NG|a-cases.sh=guarded-without-dashes+exit-1
ok|V30 字下げした置き場へ移る文に、終わり方を続けた行を通す|a-test.sh=guarded-indented-statement+exit-1
SELF_LOCATION_ENDING_CASES
report_cases_ran SELF_LOCATION_ENDING_CASES "$cases_before"

unreadable_root="$work/unreadable"
unreadable_decision="表に知らない綴りがある"
if place_self_location_scripts "a.sh=guarded b.sh=subst" "$unreadable_root"; then
  unreadable_decision="偽の grep を置けなかった"
  if unreadable_prefix="$(failing_program_path_prefix "$work" grep "$unreadable_root/b.sh")"; then
    unreadable_decision="$(PATH="$unreadable_prefix$PATH" reporting_verdict_of report_bare_cd_self_location \
      "$unreadable_root" "E2 照合の grep が読めないファイル" 2>/dev/null)"
  fi
fi
report NG "$unreadable_decision" "E2 照合の grep が 1 本のファイルを読めずに 2 で終わると、NG にする"

listed_root="$work/listed-then-failing"
listed_decision="表に知らない綴りがある"
if place_self_location_scripts "a.sh=guarded" "$listed_root"; then
  listed_decision="偽の find を置けなかった"
  if listed_prefix="$(listed_then_failing_find_path_prefix_of "$work")"; then
    listed_decision="$(PATH="$listed_prefix$PATH" reporting_verdict_of report_bare_cd_self_location \
      "$listed_root" "E3 一覧を出してから落ちる find")"
  fi
fi
report NG "$listed_decision" "E3 find が一覧を出してから 0 以外で終わると、一覧を出せないとして NG にする"

# 渡したコマンドを走らせた後に、`failed=<cases_failed の値>` の行を出す。
#
# $@ 走らせるコマンドと引数
with_failed_line() {
  "$@"
  printf 'failed=%s\n' "$cases_failed"
}

# here-string の一時ファイルを書けなくして(`with_unwritable_here_string`)`report_bare_cd_self_location` を呼び、その
# 出力を出す。呼んだ先が `cases_failed` を立てていれば、こちらの `cases_failed` も立てる。
#
# $1 探すルート
# $2 報告に出すケース名
report_bare_cd_self_location_with_unwritable_here_string() {
  local output
  output="$(with_unwritable_here_string with_failed_line report_bare_cd_self_location "$1" "$2")"
  [ "${output##*failed=}" = 1 ] && cases_failed=1
  printf '%s' "${output%failed=*}"
}

past_root="$work/past-capacity"
past_decision="判定表を置けなかった"
if place_tables_past_pipe_capacity "$past_root"; then
  past_decision="$(reporting_verdict_of report_bare_cd_self_location_with_unwritable_here_string \
    "$past_root" "E4 書けない here-string")"
fi
report NG "$past_decision" "E4 .sh の一覧を渡す here-string を書けず、1 本も照らせないと NG にする"

unmatched_root="$work/unmatched"
unmatched_decision="表に知らない綴りがある"
if place_self_location_scripts "a-cases.sh=guarded+exit-1" "$unmatched_root"; then
  unmatched_decision="偽の sed を置けなかった"
  if unmatched_prefix="$(failing_program_path_prefix "$work" sed "-E -e")"; then
    unmatched_decision="$(PATH="$unmatched_prefix$PATH" reporting_verdict_of report_misended_self_location \
      "$unmatched_root" "E5 終わり方の照合の sed が落ちるファイル" 2>/dev/null)"
  fi
fi
report NG "$unmatched_decision" "E5 終わり方の照合の sed が 2 で終わると、NG にする"

bare_cd_self_location_lines_of "$work/missing.sh" >/dev/null 2>&1
missing_status="$?"
report 2 "$missing_status" "D1 無いファイルを渡すと、素の cd の照合の関数が 2 を返す"
misended_self_location_lines_of "$work/missing.sh" missing.sh >/dev/null 2>&1
missing_status="$?"
report 2 "$missing_status" "D2 無いファイルを渡すと、終わり方の照合の関数が 2 を返す"

# `locale -a` が並べるロケールのうち、綴りが `C.UTF-8` か `C.utf8` のものを 1 つ出す。無ければ何も出さない。
utf8_c_locale_of() {
  local name
  while IFS= read -r name; do
    case "$name" in
      C.UTF-8 | C.utf8)
        printf '%s\n' "$name"
        return 0
        ;;
    esac
  done <<<"$(locale -a 2>/dev/null)"
}

# `LC_ALL` を渡したロケールにして、コマンドを走らせる。
#
# $1   ロケール
# $2.. 走らせるコマンドと引数
in_locale() {
  local name="$1"
  shift
  LC_ALL="$name" "$@"
}

locale_label="L1 LC_ALL を C.UTF-8 にして呼んでも、UTF-8 でないバイトを含む行を拾う"
utf8_locale="$(utf8_c_locale_of)"
if [ -z "$utf8_locale" ]; then
  report_skipped_cases 'locale -a に C.UTF-8 も C.utf8 も無い' "$locale_label"
else
  locale_root="$work/non-utf8"
  locale_decision="表に知らない綴りがある"
  if place_self_location_scripts "a.sh=non-utf8-tail" "$locale_root"; then
    locale_decision="$(LC_ALL=C reporting_verdict_of in_locale "$utf8_locale" report_bare_cd_self_location \
      "$locale_root" "$locale_label")"
  fi
  report "NG a.sh:2" "$locale_decision" "$locale_label"
fi

exit "$cases_failed"
