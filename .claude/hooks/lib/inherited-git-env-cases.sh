#!/usr/bin/env bash
#
# 判定表・テストのスクリプト(`*-cases.sh` / `*-test.sh`)が受け継いだ git の環境の判定表。`cases-fixtures.sh` は読まれた時点で
# 外の git の環境から切り離す(切り離す理由は `isolate_git_env` の doc)ので、代表のスクリプトを `GIT_DIR` 付きで走らせて外の
# リポジトリが変わらないことを見て、判定表・テストのスクリプトが `cases-fixtures.sh` を最初の `mktemp` より前に読むことを字句で照らす。
#
# 使い方: bash .claude/hooks/lib/inherited-git-env-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# この判定表は、`cases-fixtures.sh` を読むと切り離されるのに、自分でも `isolate_git_env` を呼ぶ。読んだ時点の切り離しが消えたときに
# `GIT_DIR` を受け継いで走ると、外のリポジトリを置く git がこの判定表を起こした側のリポジトリを書き換えるうえ、`GIT_DIR` 無しの回も
# 受け継いで走る。壊れたことを、起こした側を壊さずに NG で出すための行なので、重複に見えても消さない。
#
# ケース
# - G1〜G3・C1: 使い捨ての外のリポジトリとその linked worktree を置き、worktree をカレントディレクトリにして、スクリプトを `GIT_DIR`
#   無し・有り(worktree の git dir)の順に 1 回ずつ走らせる(`inherited_git_dir_answer_of`)。答えは
#   `終了コード=<無し>/<有り> 外のリポジトリ=<変わらない/変わった>` で、変わったかは外のリポジトリの `.git` の下のすべてを、2 回走らせる
#   前と後で比べる。G1 は `cases-fixtures.sh` を読んで `git init` するだけのスクリプト、G2・G3 は本物の `session-url-notice-test.sh`・
#   `pre-push-check-test.sh`。C1 は G1 から `cases-fixtures.sh` を読む行を除いたスクリプトで、外のリポジトリが変わる(変わったことを
#   見分けられることの対照)
# - G3 は、`pre-push-check-test.sh` が jq を使うので、jq が無ければ飛ばす
# - G4: G1 のスクリプトに、`rev-parse --local-env-vars` のときだけ 1 で終わる偽の git を PATH の先頭へ置く行を足し、G1 と同じように
#   `GIT_DIR` 無し・有りで走らせて、同じ形の答えを見る
# - G5・G6: G1 のスクリプトを、外のリポジトリのパスを並べる `find` が落ちる PATH(G5)・中身を読む `cksum` が落ちる PATH(G6)で
#   走らせると、前後を比べずに、読めなかったことを答えにする
# - C2: `GIT_DIR` 有りの回に、その指すディレクトリの下に空のディレクトリを足すスクリプトは、外のリポジトリが変わる(ファイルの中身が
#   変わらなくても見分けられることの対照)
# - G1〜G3・C1・C2 で受け継がせるのは `GIT_DIR` だけで、`isolate_git_env` が消すほかの変数(`GIT_WORK_TREE` など)は見ない
# - 照合の表(`期待|ケース名|置くもの`): 一時ディレクトリにファイルを置いて `report_scripts_not_sourcing_fixtures_first` を呼ぶ。置くものは
#   `パス=行,行,…` の空白区切り(`-` なら何も置かない。行の綴りは `git_env_fixture_line_of` の case)で、ファイルの 1 行目は
#   `#!/usr/bin/env bash`、2 行目から書いた順に並ぶ。期待は `ok` か、`NG` に続けて報告してほしい行(`<根からのパス>:<行番号>`)を
#   空白区切りで並べたもの。
#   置くものに表に無い行の綴りがあるケース(L20)の期待は `表に知らない綴りがある`
# - D1: awk が読めないスクリプトは、読む行があっても NG にする
# - D2: find が一覧を出してから落ちたら、一覧に出たスクリプトが読む行を持っていても NG にする
# - D3: 並べた一覧がパイプの容量を超える根(`cases-fixtures.sh` の `place_tables_past_pipe_capacity`)で、here-string の一時ファイルを
#   書けなくして(`cases-fixtures.sh` の `with_unwritable_here_string`)`report_scripts_not_sourcing_fixtures_first` を呼ぶと、判定表・テストの
#   スクリプトの一覧を読めない行を出して NG になる。一覧を作る `scripts_required_to_source_fixtures_of` は、here-string で絞り込む手前の
#   `shell_scripts_of` に差し替えて呼ぶ(差し替えないと、一覧を作る側が先に落ちて、照らすループまで届かない)
# - D4: 読む行の無い判定表・照らす `awk` が落ちて読めない判定表・読む行のある判定表を並べた根と、`*.sh` の無い根で
#   `report_scripts_not_sourcing_fixtures_first` を呼んだ報告を、行を `/` でつないで全文で照らす
# - R1: 本物の根で `report_scripts_not_sourcing_fixtures_first` を呼ぶ(判定表・テストのスクリプトごとに 1 行)
#
# 字句で照らす規則は 1 つで、`cases-fixtures.sh` を行頭の `source` / `.` で読む行(パスは二重引用符で囲み、後ろは何も無いか
# ` || exit 1` だけ)が、コメントでない最初の `mktemp` の行より前にあること。一致しない形は報告する側へ倒す。
#
# 見分けない形
# - ヒアドキュメント・関数・`if` などのブロックの中に行頭から書いた読む行は、走らなくても読む行と数える
# - 読む行より前で `mktemp` を使わずに git を走らせる形は、報告しない
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd)" || exit 1

source "$here/cases-report.sh" || exit 1
source "$here/cases-fixtures.sh" || exit 1
isolate_git_env

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 空のコミットを 1 つ持つリポジトリを `<置き場>/outer` に、その linked worktree を `<置き場>/worktree` に置く。置けなければ 0 以外を返す。
#
# $1 置き場(無ければ作る)
place_outer_repo() {
  mkdir -p "$1" || return 1
  git init -q "$1/outer" || return 1
  git -C "$1/outer" commit -q --allow-empty -m base || return 1
  git -C "$1/outer" worktree add -q --detach "$1/worktree"
}

# コマンドをディレクトリの中で走らせ(標準入力は /dev/null、出力は捨てる)、終了コードを出す。
#
# $1   ディレクトリ
# $2.. 走らせるコマンド
status_in_directory_of() {
  local directory="$1"
  shift
  (cd -- "$directory" && "$@") </dev/null >/dev/null 2>&1
  echo "$?"
}

# 使い捨ての外のリポジトリの linked worktree をカレントディレクトリにして、スクリプトを `GIT_DIR` 無し・有り(worktree の git dir)の
# 順に `bash` で走らせ、`終了コード=<無し>/<有り> 外のリポジトリ=<変わらない/変わった>` を出す。外のリポジトリを置けない・読めなければ、
# そのことを出す。
#
# $1 スクリプト(絶対パス)
# $2 置き場(無いディレクトリ)
inherited_git_dir_answer_of() {
  local script="$1" place="$2" git_dir before after without_status with_status change=変わらない
  place_outer_repo "$place" >/dev/null 2>&1 || {
    echo "外のリポジトリを置けなかった"
    return 0
  }
  git_dir="$(git -C "$place/worktree" rev-parse --absolute-git-dir)" || {
    echo "worktree の git dir を読めなかった"
    return 0
  }
  before="$(tree_snapshot_of "$place/outer/.git")" || {
    echo "外のリポジトリを読めなかった"
    return 0
  }
  without_status="$(status_in_directory_of "$place/worktree" bash "$script")"
  with_status="$(status_in_directory_of "$place/worktree" env GIT_DIR="$git_dir" bash "$script")"
  after="$(tree_snapshot_of "$place/outer/.git")" || {
    echo "外のリポジトリを読めなかった"
    return 0
  }
  [ "$before" = "$after" ] || change=変わった
  echo "終了コード=$without_status/$with_status 外のリポジトリ=$change"
}

# `cases-fixtures.sh` を読ませるスクリプトとして、根の下の判定表・テストのスクリプト(名前が `*-cases.sh` / `*-test.sh` の `*.sh`。
# `shell_scripts_of` が見ない場所は見ない)を、1 行 1 本で並べて出す。`*.sh` を一覧にできなければ 0 以外を返す。
#
# $1 探す根
scripts_required_to_source_fixtures_of() {
  local root="$1" scripts script
  scripts="$(shell_scripts_of "$root")" || return 1
  while IFS= read -r script; do
    case "${script##*/}" in
      *-cases.sh | *-test.sh) printf '%s\n' "$script" ;;
    esac
  done <<<"$scripts"
}

# ファイルが `cases-fixtures.sh` を読む行(ファイルの冒頭の規則)を持たなければ、`<行番号>: <理由>` を出す。行番号は、読む行より前に
# ある最初の `mktemp` の行か、`mktemp` の行も無ければ最後の行。持てば何も出さない。
#
# $1 ファイルのパス
#
# ファイルを読めなければ 0 以外を返す。
late_or_missing_fixtures_sourcing_of() {
  LC_ALL=C awk '
    /^[[:space:]]*#/ { next }
    /^(source|\.) "[^"]*\/cases-fixtures\.sh"( \|\| exit 1)?$/ { decided = 1; exit }
    /mktemp/ {
      print FNR ": cases-fixtures.sh を読む行より前に mktemp がある: " $0
      decided = 1
      exit
    }
    END { if (!decided) print NR ": 最後の行までに cases-fixtures.sh を読む行が無い" }
  ' "$1"
}

# `<root>` の下の判定表・テストのスクリプトごとに、`cases-fixtures.sh` を最初の `mktemp` より前に読むかを 1 行で出す。読まなければ、
# NG の行に続けて `<根からのパス>:<行番号>: <理由>` を字下げして出し、`cases_failed` を立てる。読めないファイルは、その旨の NG の行を
# 出して `cases_failed` を立てる。一覧にできない・1 本も見つからないときも NG の行を出して `cases_failed` を立てる。
# 一覧を 1 行も読めないときも同じ。
#
# $1 探すルート
# $2 行の頭に出すケース名
report_scripts_not_sourcing_fixtures_first() {
  local root="$1" head="$2" scripts script label missing
  local scanned=0
  if ! scripts="$(scripts_required_to_source_fixtures_of "$root")"; then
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
    scanned=$((scanned + 1))
    label="${script#"$root"/}"
    if ! missing="$(late_or_missing_fixtures_sourcing_of "$script")"; then
      printf 'NG   %s %s を読めない\n' "$head" "$label"
      cases_failed=1
      continue
    fi
    if [ -z "$missing" ]; then
      printf 'ok   %s %s は、cases-fixtures.sh を mktemp より前に読む\n' "$head" "$label"
      continue
    fi
    printf 'NG   %s %s は、cases-fixtures.sh を mktemp より前に読まない\n' "$head" "$label"
    printf '       %s:%s\n' "$label" "$missing"
    cases_failed=1
  done <<<"$scripts"
  [ "$scanned" -gt 0 ] && return 0
  printf 'NG   %s %s の下の判定表・テストのスクリプトの一覧を読めない\n' "$head" "$root"
  cases_failed=1
}

g1_label='G1 cases-fixtures.sh を読んだだけのスクリプトが git init しても、受け継いだ GIT_DIR の指すリポジトリは変わらない'
g2_label='G2 session-url-notice-test.sh は、GIT_DIR を受け継いでも 0 で終わり、その指すリポジトリを変えない'
g3_label='G3 pre-push-check-test.sh は、GIT_DIR を受け継いでも 0 で終わり、その指すリポジトリを変えない'
g4_label='G4 消す変数の一覧を git から読めなければ、cases-fixtures.sh を読んだスクリプトは git init の前に 1 で終わり、受け継いだ GIT_DIR の指すリポジトリは変わらない'
g5_label='G5 外のリポジトリのパスを並べる find が落ちたら、変わらないと答えない'
g6_label='G6 外のリポジトリの中身を読む cksum が落ちたら、変わらないと答えない'
c2_label='C2 受け継いだ GIT_DIR の下に空のディレクトリを足すスクリプトは、その指すリポジトリを変える'
c1_label='C1 cases-fixtures.sh を読まずに git init するスクリプトは、受け継いだ GIT_DIR の指すリポジトリを変える'

answer='スクリプトを置けなかった'
if place_program "$work/g1/script.sh" <<SH; then
source $(printf '%q' "$here/cases-fixtures.sh") || exit 1
git init -q $(printf '%q' "$work/g1/repo")
SH
  answer="$(inherited_git_dir_answer_of "$work/g1/script.sh" "$work/g1/place")"
fi
report "終了コード=0/0 外のリポジトリ=変わらない" "$answer" "$g1_label"

report "終了コード=0/0 外のリポジトリ=変わらない" \
  "$(inherited_git_dir_answer_of "$repo_root/.claude/hooks/session-url-notice-test.sh" "$work/g2")" "$g2_label"

if command -v jq >/dev/null 2>&1; then
  report "終了コード=0/0 外のリポジトリ=変わらない" \
    "$(inherited_git_dir_answer_of "$repo_root/.claude/hooks/pre-push-check-test.sh" "$work/g3")" "$g3_label"
else
  report_skipped_cases 'pre-push-check-test.sh が使う jq が無い' "$g3_label"
fi

answer='スクリプトか、落ちる git を置けなかった'
if real_git="$(command -v git)" && place_program "$work/g4/bin/git" <<SH && place_program "$work/g4/script.sh" <<SCRIPT; then
[ "\$*" = 'rev-parse --local-env-vars' ] && exit 1
exec $(printf '%q' "$real_git") "\$@"
SH
PATH=$(printf '%q' "$work/g4/bin"):\$PATH
source $(printf '%q' "$here/cases-fixtures.sh") || exit 1
git init -q $(printf '%q' "$work/g4/repo")
SCRIPT
  answer="$(inherited_git_dir_answer_of "$work/g4/script.sh" "$work/g4/place")"
fi
report "終了コード=1/1 外のリポジトリ=変わらない" "$answer" "$g4_label"

answer='スクリプトを置けなかった'
if place_program "$work/c1/script.sh" <<<"git init -q $(printf '%q' "$work/c1/repo")"; then
  answer="$(inherited_git_dir_answer_of "$work/c1/script.sh" "$work/c1/place")"
fi
report "終了コード=0/0 外のリポジトリ=変わった" "$answer" "$c1_label"

answer='スクリプトを置けなかった'
if place_program "$work/c2/script.sh" <<<'[ -z "${GIT_DIR:-}" ] || mkdir "$GIT_DIR/empty-directory"'; then
  answer="$(inherited_git_dir_answer_of "$work/c2/script.sh" "$work/c2/place")"
fi
report "終了コード=0/0 外のリポジトリ=変わった" "$answer" "$c2_label"

answer='落ちる find を置けなかった'
if find_prefix="$(failing_program_path_prefix "$work" find '. -print')"; then
  answer="$(PATH="$find_prefix$PATH" inherited_git_dir_answer_of "$work/g1/script.sh" "$work/g5" 2>/dev/null)"
fi
report "外のリポジトリを読めなかった" "$answer" "$g5_label"

answer='落ちる cksum を置けなかった'
if cksum_prefix="$(failing_program_path_prefix "$work" cksum)"; then
  answer="$(PATH="$cksum_prefix$PATH" inherited_git_dir_answer_of "$work/g1/script.sh" "$work/g6" 2>/dev/null)"
fi
report "外のリポジトリを読めなかった" "$answer" "$g6_label"

# 照合の表に書いた行の綴りを、置くファイルの 1 行にする。表に知らない綴りなら 1 を返す。
#
# $1 行の綴り
git_env_fixture_line_of() {
  case "$1" in
    fixtures) printf '%s\n' 'source "$here/cases-fixtures.sh" || exit 1' ;;
    fixtures-dot) printf '%s\n' '. "$here/cases-fixtures.sh" || exit 1' ;;
    fixtures-bare) printf '%s\n' 'source "$here/cases-fixtures.sh"' ;;
    fixtures-comment) printf '%s\n' '# source "$here/cases-fixtures.sh" || exit 1' ;;
    fixtures-indented) printf '%s\n' '  source "$here/cases-fixtures.sh" || exit 1' ;;
    fixtures-or-true) printf '%s\n' 'source "$here/cases-fixtures.sh" || true' ;;
    fixtures-after-condition) printf '%s\n' '[ -n "$here" ] && source "$here/cases-fixtures.sh"' ;;
    fixtures-copied) printf '%s\n' 'cp "$here/cases-fixtures.sh" "$copy"' ;;
    report-only) printf '%s\n' 'source "$here/cases-report.sh" || exit 1' ;;
    fixtures-cases) printf '%s\n' 'source "$here/cases-fixtures-cases.sh" || exit 1' ;;
    fixtures-prefixed) printf '%s\n' 'source "$here/x-cases-fixtures.sh" || exit 1' ;;
    mktemp) printf '%s\n' 'work="$(mktemp -d)" || exit 1' ;;
    *) return 1 ;;
  esac
}

tree_count=0
cases_before=$cases_reported
while IFS='|' read -r expected label placements; do
  [ -n "$label" ] || continue
  tree_count=$((tree_count + 1))
  root="$work/tree-$tree_count"
  decision="表に知らない綴りがある"
  if place_scripts_from_line_names git_env_fixture_line_of "$placements" "$root"; then
    decision="$(reporting_verdict_of report_scripts_not_sourcing_fixtures_first "$root" L)"
  fi
  report "$expected" "$decision" "$label"
done <<'FIXTURES_SOURCING_CASES'
ok|L1 source で cases-fixtures.sh を読めば ok|a-cases.sh=fixtures,mktemp
ok|L2 . で cases-fixtures.sh を読めば ok|a-cases.sh=fixtures-dot,mktemp
ok|L3 または exit の無い source で cases-fixtures.sh を読んでも ok|a-cases.sh=fixtures-bare,mktemp
NG a-cases.sh:2|L4 cases-fixtures.sh を読まなければ NG|a-cases.sh=mktemp
NG a-cases.sh:3|L5 cases-fixtures.sh を読む行がコメントなら NG|a-cases.sh=fixtures-comment,mktemp
NG a-cases.sh:3|L6 cases-fixtures.sh を読む行が字下げしてあれば NG|a-cases.sh=fixtures-indented,mktemp
NG a-cases.sh:3|L7 cases-fixtures.sh を読む行が「または true」で終われば NG|a-cases.sh=fixtures-or-true,mktemp
NG a-cases.sh:3|L8 cases-fixtures.sh を条件の後ろで読めば NG|a-cases.sh=fixtures-after-condition,mktemp
NG a-cases.sh:3|L9 cases-fixtures.sh を写すだけなら NG|a-cases.sh=fixtures-copied,mktemp
NG a-cases.sh:3|L10 別の共有の lib しか読まなければ NG|a-cases.sh=report-only,mktemp
NG a-cases.sh:3|L11 cases-fixtures-cases.sh を読むだけなら NG|a-cases.sh=fixtures-cases,mktemp
表に知らない綴りがある|L20 表に無い行の綴りを置こうとすると、置けなかったことを答えにする|a-cases.sh=unlisted-spelling,fixtures b-cases.sh=fixtures
NG a-cases.sh:2|L12 cases-fixtures.sh を mktemp の後ろで読めば NG|a-cases.sh=mktemp,fixtures
NG a-cases.sh:2|L13 判定表・テストのスクリプトでない .sh は照らさない|a-cases.sh=mktemp lib/detector.sh=mktemp
NG .claude/skills/discord-notify/send-test.sh:2|L14 .claude/skills の下の send-test.sh も照らす|a-cases.sh=fixtures .claude/skills/discord-notify/send-test.sh=mktemp
NG|L16 判定表・テストのスクリプトが 1 本も無い根は NG|lib/detector.sh=mktemp
NG a-cases.sh:2|L17 mktemp も cases-fixtures.sh を読む行も無ければ、最後の行で NG|a-cases.sh=report-only
NG a-cases.sh:3|L18 名前が cases-fixtures.sh で終わる別の lib を読むだけなら NG|a-cases.sh=fixtures-prefixed,mktemp
FIXTURES_SOURCING_CASES
report_cases_ran FIXTURES_SOURCING_CASES "$cases_before"

decision='スクリプトか、落ちる awk を置けなかった'
if place_scripts_from_line_names git_env_fixture_line_of a-cases.sh=fixtures "$work/unreadable" &&
  awk_prefix="$(failing_program_path_prefix "$work" awk "$work/unreadable/a-cases.sh")"; then
  decision="$(PATH="$awk_prefix$PATH" reporting_verdict_of report_scripts_not_sourcing_fixtures_first "$work/unreadable" D 2>/dev/null)"
fi
report NG "$decision" "D1 読めないスクリプトは、cases-fixtures.sh を読む行があっても NG"

decision='スクリプトか、一覧を出してから落ちる find を置けなかった'
if place_scripts_from_line_names git_env_fixture_line_of a-cases.sh=fixtures "$work/half-listed" &&
  find_prefix="$(listed_then_failing_find_path_prefix_of "$work")"; then
  decision="$(PATH="$find_prefix$PATH" reporting_verdict_of report_scripts_not_sourcing_fixtures_first "$work/half-listed" D)"
fi
report NG "$decision" "D2 一覧を出してから find が落ちれば、一覧に出たスクリプトが cases-fixtures.sh を読んでいても NG"

past_root="$work/past-capacity"
decision='判定表を置けなかった'
if place_tables_past_pipe_capacity "$past_root"; then
  past_output="$(
    scripts_required_to_source_fixtures_of() { shell_scripts_of "$1"; }
    with_unwritable_here_string reporting_output_of report_scripts_not_sourcing_fixtures_first "$past_root" D3
  )"
  decision="$(verdict_requiring_line_of "$past_output" 'の下の判定表・テストのスクリプトの一覧を読めない')"
fi
report NG "$decision" "D3 判定表・テストのスクリプトの一覧を渡す here-string を読めず、1 本も照らせないと NG にする"

text_root="$work/text"
text_answer='スクリプトか、落ちる awk を置けなかった'
if mkdir "$work/empty" &&
  place_scripts_from_line_names git_env_fixture_line_of "a-cases.sh=report-only b-cases.sh=fixtures c-cases.sh=fixtures" "$text_root" &&
  awk_prefix="$(failing_program_path_prefix "$work" awk "$text_root/b-cases.sh")"; then
  text_answer="$(PATH="$awk_prefix$PATH" && { report_scripts_not_sourcing_fixtures_first "$text_root" D4 && report_scripts_not_sourcing_fixtures_first "$work/empty" D4; } 2>/dev/null | paste -sd '/' -)"
fi
text_expected="$(printf '%s\n' \
  'NG   D4 a-cases.sh は、cases-fixtures.sh を mktemp より前に読まない' \
  '       a-cases.sh:2: 最後の行までに cases-fixtures.sh を読む行が無い' \
  'NG   D4 b-cases.sh を読めない' 'ok   D4 c-cases.sh は、cases-fixtures.sh を mktemp より前に読む' \
  "NG   D4 $work/empty の下に判定表・テストのスクリプトが見つからない" | paste -sd '/' -)"
report "$text_expected" "$text_answer" "D4 読む行の無い・読めない・読む行のあるスクリプトと、スクリプトの無い根の報告を、字のまま出す"

report_scripts_not_sourcing_fixtures_first "$repo_root" R1

exit "$cases_failed"
