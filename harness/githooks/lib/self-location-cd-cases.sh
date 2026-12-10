#!/usr/bin/env bash
#
# 自分の置き場を素の `cd` で解決する行の判定表。根の下の `*.sh`(`.git`・`target`・`node_modules` の下は見ない)から、
# `cd` / `pushd` と同じ行に `$0`・`${0…}`・`BASH_SOURCE` を書いた行で、`CDPATH= cd`(値を空にした `CDPATH` を付けた
# `cd`。`MYCDPATH= cd` のように `CDPATH` の前に名前の字が続くものは含まない)の出現を除いても `cd` / `pushd` が残るものを
# 照らす。コメント行(字下げしたものも)は照らさない。UTF-8 でないバイトを含む行も、ロケールによらず照らす。照らすのは字句で、
# 行継続で分けた `cd` と、`dirname` を変数に入れてから渡す `cd` と、引用した `'cd'` は照らさない。
#
# 使い方: bash harness/githooks/lib/self-location-cd-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
#
# このファイルで `$0`・`${0…}`・`BASH_SOURCE` と同じ行に素の `cd` / `pushd` を書くとき(フィクスチャ・ケース名)は
# `@cd@` / `@pushd@` と書き、置くときと出すときに戻す(`spelled_out`)。
#
# ケース
# - R1: 本物の根で `report_bare_cd_self_location` を呼ぶ
# - R2: 本物の根で集めた `*.sh` の一覧に、`range_samples` に並べたパス(`harness`・`.claude` の `hooks` と `skills`・
#   `.github/scripts` の下のスクリプトと、この判定表)がすべて入っている
# - R3: 作業ツリーの `harness` と `.claude` を写した根をカレントにして、写しの
#   `harness/githooks/lib/comment-style-cases.sh` を `CDPATH=.` を付けて `./` の無い相対パスで走らせ、0 で終わる
# - R4: R3 の写しの `comment-style-cases.sh` の置き場の行を素の `cd` に書き戻し、R3 と同じ走らせ方で 0 以外で終わる
# - P1・P2: `CDPATH=.` を付けて `./` の無い相対パスで呼んだスクリプトが、素の `cd` で解決した置き場は 2 行、
#   `CDPATH= cd --` で解決した置き場は 1 行になる
# - 照合の表(`期待|ケース名|置くもの`): 一時ディレクトリにファイルを置いて `report_bare_cd_self_location` を呼ぶ。
#   置くものは `パス=行,行,…` の空白区切り(`-` なら何も置かない。行の綴りは `self_location_line_of` の case)で、
#   ファイルの 1 行目は `#!/usr/bin/env bash`、2 行目から書いた順に並ぶ。期待は `ok` か、`NG` に続けて報告してほしい行
#   (`<根からのパス>:<行番号>`)を空白区切りで並べたもの
# - E2: 照合の grep が 1 本のファイルを読めずに 2 で終わると、NG にする
# - E3: `find` が一覧を出してから 0 以外で終わると、一覧を出せないとして NG にする
# - E4: `*.sh` の一覧を渡す here-string を書けず、1 本も照らせないと NG にする
# - D1: 照合の関数に無いファイルを渡すと 2 を返す
# - L1: `LC_ALL` を `C.UTF-8`(`C.utf8`)にして呼んでも、UTF-8 でないバイトを含む行を拾う。`locale -a` にどちらの綴りも
#   無ければ、飛ばしたことを `skip` の行で出す
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd)" || exit 1

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT

# 渡した文の `@cd@` / `@pushd@` を `cd` / `pushd` に戻して出す。
#
# $1 戻す文
spelled_out() {
  local text="${1//@cd@/cd}"
  printf '%s\n' "${text//@pushd@/pushd}"
}

# `<root>` の下の `*.sh` を、1 行 1 本で並べて出す。`.git`・`target`・`node_modules` の下は見ない。
#
# $1 探すルート
#
# 一覧を出せなければ 0 以外を返す。
shell_scripts_of() {
  find "$1" \( -name .git -o -name target -o -name node_modules \) -prune -o -type f -name '*.sh' -print | LC_ALL=C sort
}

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

# `<root>` の下の `*.sh` に、自分の置き場を素の `cd` で解決する行が無ければ `ok   <ケース名>` を 1 行出す。あれば NG の行に
# 続けて `<根からのパス>:<行番号>: <行>` を字下げして並べ、`cases_failed` を立てる。読めないファイルは字下げした
# `<根からのパス> を読めない` の行で、拾った行を 1 行ずつに分けられなかったファイルは `<根からのパス> の照らした行を
# 並べられない` の行で並べ、`cases_failed` を立てる。`*.sh` を一覧にできない・1 本も見つからない・一覧を読めないときも
# NG の行を出して `cases_failed` を立てる。
#
# $1 探すルート
# $2 報告に出すケース名
report_bare_cd_self_location() {
  local root="$1" label="$2" scripts script relative lines line details="" scanned=0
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
    if ! lines="$(bare_cd_self_location_lines_of "$script")"; then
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

report_bare_cd_self_location "$repo_root" "R1 本物の根の .sh に、自分の置き場を素の cd で解決する行が無い"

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

# 写しの根をカレントにして、写しの `harness/githooks/lib/comment-style-cases.sh` を `CDPATH=.` を付けて `./` の無い
# 相対パスで走らせ、終了コードを出す。
#
# $1 写しの根
relative_comment_style_status_of() {
  (cd "$1" && CDPATH=. bash harness/githooks/lib/comment-style-cases.sh >/dev/null 2>&1)
  echo "$?"
}

# 写しの `comment-style-cases.sh` の置き場の行の `CDPATH= cd --` を素の `cd --` に書き戻す(素の `cd` ならそのまま)。
# 書き戻した後の写しに素の `cd` で置き場を解決する行が無い・読み書きできなければ 1 を返す。
#
# $1 写しの根
rewrite_comment_style_self_location_to_bare_cd() {
  local copy="$1/harness/githooks/lib/comment-style-cases.sh" rewritten bare_lines
  rewritten="$(LC_ALL=C sed "$(spelled_out 's/^here="$(CDPATH= cd -- /here="$(@cd@ -- /')" "$copy")" || return 1
  printf '%s\n' "$rewritten" >"$copy" || return 1
  bare_lines="$(bare_cd_self_location_lines_of "$copy")" || return 1
  [ -n "$bare_lines" ]
}

real_tree="$work/real"
real_copied=no
if mkdir -p "$real_tree" && cp -R "$repo_root/harness" "$repo_root/.claude" "$real_tree/"; then
  real_copied=yes
fi
real_decision="写しを置けなかった"
[ "$real_copied" = yes ] && real_decision="$(relative_comment_style_status_of "$real_tree")"
report 0 "$real_decision" "R3 harness と .claude を写した根で、comment-style-cases.sh を CDPATH=. を付けて ./ の無い相対パスで走らせると 0 で終わる"

bare_decision="写しを置けなかった"
if [ "$real_copied" = yes ]; then
  bare_decision="置き場の行を素の cd に書き戻せなかった"
  if rewrite_comment_style_self_location_to_bare_cd "$real_tree"; then
    bare_decision="0 以外で終わる"
    [ "$(relative_comment_style_status_of "$real_tree")" = 0 ] && bare_decision="0 で終わる"
  fi
fi
report "0 以外で終わる" "$bare_decision" \
  "R4 R3 の写しの comment-style-cases.sh の置き場の行を素の cd に書き戻すと、R3 と同じ走らせ方で 0 以外で終わる"

# 置き場を出すスクリプトを `<root>/d/s.sh` に置き、`<root>` をカレントにして `CDPATH=.` を付けて `./` の無い相対パスで
# 走らせ、出た行の数を出す。数えられなければ `数えられない` を出す。
#
# $1 置くルート
# $2 置き場を解決する行(`@cd@` の綴りのまま)
self_location_line_count_of() {
  local root="$1" resolving="$2" output
  {
    spelled_out "$resolving"
    printf '%s\n' 'printf "%s\n" "$here"'
  } | place_program "$root/d/s.sh" || {
    echo "数えられない"
    return 0
  }
  output="$(cd "$root" && CDPATH=. bash d/s.sh)"
  selected_line_count_of '' <<<"$output" || echo "数えられない"
}

report 2 "$(self_location_line_count_of "$work/p1" 'here="$(@cd@ "$(dirname "${BASH_SOURCE[0]}")" && pwd)"')" \
  "P1 CDPATH=. を付けて ./ の無い相対パスで呼ぶと、素の cd で解決した置き場は 2 行になる"
report 1 "$(self_location_line_count_of "$work/p2" 'here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"')" \
  "P2 CDPATH=. を付けて ./ の無い相対パスで呼んでも、CDPATH= cd -- で解決した置き場は 1 行になる"

# 照合の表に書いた行の綴りを、置くファイルの 1 行にする。表に知らない綴りなら 1 を返す。
#
# $1 行の綴り
self_location_line_of() {
  case "$1" in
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
cases_before=$cases_reported
while IFS='|' read -r expected label placements; do
  [ -n "$label" ] || continue
  tree_count=$((tree_count + 1))
  root="$work/tree-$tree_count"
  decision="表に知らない綴りがある"
  if place_self_location_scripts "$placements" "$root"; then
    decision="$(reporting_verdict_of report_bare_cd_self_location "$root" "$label")"
  fi
  report "$expected" "$decision" "$(spelled_out "$label")"
done <<'SELF_LOCATION_CASES'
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

# 渡した引数のまま本物の `find` を走らせて一覧を出してから 2 で終わる偽の `find` を、`<置き場>/listed-then-failing-find-bin/`
# に置き、PATH の先頭に足す値を出す。置けなければ 1 を返す。
#
# $1 置き場のディレクトリ
listed_then_failing_find_path_prefix_of() {
  local directory="$1/listed-then-failing-find-bin" real_find
  real_find="$(command -v find)" || return 1
  printf '%q "$@"\nexit 2\n' "$real_find" | place_program "$directory/find" || return 1
  printf '%s:' "$directory"
}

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

bare_cd_self_location_lines_of "$work/missing.sh" >/dev/null 2>&1
missing_status="$?"
report 2 "$missing_status" "D1 無いファイルを渡すと、照合の関数が 2 を返す"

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
  printf 'skip %s(locale -a に C.UTF-8 も C.utf8 も無いので飛ばした)\n' "$locale_label"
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
