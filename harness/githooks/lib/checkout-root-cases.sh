#!/usr/bin/env bash
#
# チェックアウトの根を求める行の判定表。根の下の `*.sh`(`.git`・`target`・`node_modules` の下は見ない)と `harness/githooks/` の
# `pre-push`・`pre-commit` の、コメントでない行を 2 つの網で読む。
#
# - 拾う行(`picked_lines_of`): 行頭(字下げは除く)が `<名前>="$(` で、同じ行に `cd`・`/.."`(か `/..)"`)・`&& pwd` を書いた行と、
#   `$(git rev-parse --show-toplevel` を書いた行。V・S で 1 行ずつ照らす
# - 候補(`candidate_lines_of`): 行頭(字下げは除く)が `(` で `pwd` を書いた行と、`$(` か `` ` `` を持つ行のうち、
#   `rev-parse … --show-toplevel` を書いた行・`pwd`・`dirname`・`cd`・`realpath`・`readlink` のどれかと、後ろに `/`・引用符・空白・
#   `)`・`;`・`` ` ``・行末が続く `..` を書いた行・`$(dirname` の中に `$(dirname` を書いた行・`$(pwd`(`` `pwd ``)を書いた行と、
#   コマンド置換で値を受ける代入か、引数の頭がコマンド置換の `cd` / `pushd` の文を書いた行のうち、次の 2 つの綴りを消しても
#   `pwd`・`dirname`・`realpath`・`readlink` のどれかが残る行。代入は `<名前>=`(`<名前>[…]=`・`<名前>+=` も)の後ろに、配列の
#   `(…`(閉じ括弧の前まで)と、空白・`\` でない字を挟んで `$(` か `` ` `` が続くもの(値の途中・`${…:-` の中・配列の 2 つ目
#   以降の要素も入る)で、名前の前が行頭・空白・`;`・`&`・`|`・`(`・`)` のもの。`cd` / `pushd` の文は、行頭(字下げは除く)・`;`・`&`・
#   `|`・`{`・`!`・`)` の後ろか、行頭・空白・`;` の後ろの `then`・`do`・`else`・`if`・`elif`・`while`・`until` の後ろで始まり、前に
#   `<名前>=<値>` と `command` / `builtin` を置いてよく、`cd` / `pushd` の後ろに `-` で始まる引数を挟んでよい。この入口(代入と
#   `cd` / `pushd` の文)は許可リストで、並べていない位置のコマンド置換は候補にならずに通る(その位置は下の見ない形に並べる)。
#   次の消す綴りは、漏れると行が候補に残り、C が落ちる側に倒れる
#   1. 根の直下でないファイルの、自分の置き場の綴り: `$(dirname -- "<置き場>")` と、それを渡す
#      `$(CDPATH= cd -- "$(dirname -- "<置き場>")" && pwd)`(`pwd -P` も)。`<置き場>` は `$0` か `${BASH_SOURCE[0]}` で、`--` は
#      `dirname` のものだけ省ける
#   2. 中にコマンド置換・括弧・`|` を持たず、`&& printf x)` で閉じるコマンド置換(印の形)
#   根の直下の `*.sh` は、置き場を `dir="$(dirname -- "$0" && printf x)"`・`here="$(CDPATH= cd -- "${dir%?x}" && pwd && printf x)"`・
#   `here="${here%?x}"` の印を付けた 2 段で求める(1 の綴りは消さないので、C で落ちる)。一時ディレクトリなどの根でない
#   ディレクトリを受ける行も、2 の印の形で書けば候補にならない。
#   拾う行はどれも候補に入る。C で、拾う行でも除く行でもない候補を落とす
#   (網を広く取り、拾い方から漏れた形を通す側に倒さない)
#
# V・S は、拾った行を骨組みに置いて走らせた答えを照らす。骨組みは `<作業ディレクトリ>/co<改行>`・`<作業ディレクトリ>/plain`(どちらも
# `git init` しただけで、ファイルを写さない)の、元と同じ根からのパスに、次の行を並べたスクリプトを置いたもの。作業ディレクトリは
# シンボリックリンクを解いたパスに直してから使う(`pwd -P` と git はリンクを解いたパスを答える)。
#
# 1. 元のファイルの、拾った行より前の、字下げの無い `set -…` / `set +…` の行(書いた順にすべて)
# 2. 拾った行が `"$<名前>/..` で参照する置き場の変数を、拾った行より前で最後に代入した行(参照しなければ空行)
# 3. 拾った行(`|| return 1` は `|| exit 1` に置き換える)
# 4. 拾った行の次の行が `<代入した名前>="${<代入した名前>%?x}` で始まれば、その行(印を外す行)
# 5. 代入した名前の値(代入でなく `cd` の文なら `$PWD`)を出す行
#
# ケース
# - V(本物の根): 拾った行ごとに、`co<改行>` で走らせた答えが、`plain` で走らせた答えの頭の `plain` の根を `co<改行>` の根に置き換えた
#   ものと同じなら ok(`根を読む`)。`co<改行>` の隣には、改行を落とした名前の空のディレクトリ `co` を置く。`plain` の答えが `plain` の
#   根の下に無ければ `plain の答えが根の下に無い`
# - S(本物の根): 拾った行ごとに、根を読めないときに 0 以外で終わり、標準エラーへ何か出せば ok(`止まる`)。置き場の変数を使う行は、
#   2 の行の後で骨組みを消してから、`git rev-parse` の行は `git init` していない骨組みで、外のリポジトリを探させずに
#   (`GIT_CEILING_DIRECTORIES`)走らせる
# - C(本物の根): 候補のうち、拾う行でも、除く行の表で C を外す行でもないものが無い
#   V・S・C は 1 行ごとに ok / NG の行を出し(C は根ごとに 1 行)、NG なら続けて `<根からのパス>:<行番号>: <答え>` を字下げして出す
# - 除く行の表 `excluded_line_rows`(`<根からのパス>|<行が含む綴り(`@<英字>@` は戻して読む)>|<照らさないケース(V・S・C を , でつなぐ)>|<理由>`)
#   の行は、そのケースを照らさない。X: 表の行ごとに綴りと理由を持ち、照らさないケースごとの行の数が `excluded_kind_counts` と同じ。
#   E(本物の根): 表の行ごとに、そのパスのファイルの、綴りを含む候補の行がちょうど 1 行ある(無くなったら表から消し、増えたら表の
#   綴りを狭める)。E のケースは表の行の数だけ走る
# - N1(本物の根): 拾った行が 1 行以上ある
# - L1〜L3: `cases-fixtures.sh` の写しを、`co` の下の `.claude`・`.claude/hooks`・`.claude/hooks/lib` をシンボリックリンクにしたパスに置いて
#   読み、`make_crate_workdir` が `co/target` の下に作れば ok(`co の target の下に作る`)
# - 照合の表(`期待|ケース名|置くもの`。MV・MX1・MX3 は V、MT は一時ディレクトリをシンボリックリンクにした V、MS・MX2 は S、MC・MX4 は
#   C、ME は E、MN は N1 の照らし方を呼ぶ): 一時ディレクトリに `sub/x.sh` などを置いて照らす。置くものは `パス=行,行,…` の空白区切り
#   (行の綴りは `checkout_root_fixture_line_of` の case)。期待は `ok` か、`NG` に続けて報告してほしい行(`<根からのパス>:<行番号>`)を
#   空白区切りで並べたもの。照合の表は、除く行の表の代わりに `fixture_excluded_line_rows`(`ex/x.sh` の行だけを持つ)を読む。
#   表ごとに、走ったケースの数が表に書いた数と同じかも照らす。MS3 は、空の引数の `cd` が 0 で終わるかが走らせる bash で変わる(手元の 5.2.21 は 0 で終わる)ので、
#   骨組みを走らせるのと同じ `bash` で先に確かめ(`empty_cd_answer_of`)、その答えで期待とケース名を選んだ 1 行の表にする
#   (`empty_cd_stop_row_of`)
#
# 骨組みのスクリプトは 1 本ごとに CPU 時間の上限(`probe_cpu_seconds`)を掛け、標準入力を `/dev/null` にして走らせる。
#
# 見ない形: 拾った行の後ろで値を使う行(`cd -- "$repository_root"` など)・関数の中で字下げして書いた `set -…`(骨組みに入らないので、
# S は止まらない側に答える)・拾った行より前の、通らない枝やヒアドキュメントの中の、字下げの無い `set -…`(骨組みに入るので、S は
# 止まる側に答えうる)・呼び出し側が戻り値を見ない関数の中の `|| return 1`(S は `|| exit 1` に置き換え、関数の中の行も骨組みの
# トップレベルで 1 の `set` の行の下で走らせたと見なすので、止まる側に答える)・`pwd` の代わりに `$PWD` を出す行・行継続で分けた行・
# 候補の入口(代入と `cd` / `pushd` の文)に並べていない位置のコマンド置換: 引用符の直後で始まる代入と `cd` / `pushd` の文
# (`bash -c 'cd -- "$(…)"'` など)・`(` の直後の `cd` / `pushd` の文(`( cd -- "$(…)" )`)・値の途中の空白より後ろのコマンド置換
# (`root="a $(…)"`)・コマンドの引数(`printf '%s\n' "$(…)"`・`mkdir -p "$(dirname …)"`)・`case` / `for` の語・`<<<` の後ろ・
# プロセス置換(`IFS= read -r root < <(…)`)・`\$(` と書いたコマンド置換。`$0` が置き場を指さないとき(読み込まれたファイルの
# `$0` は読み込んだ側のパス、`bash -c '…' <値>` では渡した値。シンボリックリンクを通して呼ぶと、`${BASH_SOURCE[0]}` でもリンクを
# 置いたディレクトリを答える)の置き場の綴り。
#
# 拾う形・候補の形の行をこのファイルに書くとき(照合の表の綴り)は `@cd@`・`@pwd@`・`@git@`・`@dirname@`・`@realpath@`・`@readlink@`・
# `--show-@toplevel@` と書き、置くときに戻す(`cases-fixtures.sh` の `spelled_out`)。
#
# 使い方: bash harness/githooks/lib/checkout-root-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

probe_cpu_seconds=5
newline=$'\n'

# 除く行の表(冒頭の「除く行の表」)の本文を出す。
excluded_line_rows() {
  cat <<'excluded_lines'
.claude/hooks/lib/cases-fixtures.sh|top="$(@git@ rev-parse --show-@toplevel@)"|V,S|判定表が自分で作る使い捨てのリポジトリの根(enter_repo)
.claude/hooks/lib/cases-fixtures.sh|real="$(@pwd@ -P)"|C|判定表が自分で作る使い捨てのリポジトリの根(enter_repo)
.claude/hooks/lib/cases-fixtures.sh|"$(@dirname@ -- "$(@dirname@ -- "$1")")"|C|根からのパスを縮めるだけで、チェックアウトの名前を含まない(moved_wrap_target_of)
.claude/hooks/block-parent-session-edit.sh|repo_root="$(CDPATH= @cd@ -- "$hook_dir/../.."|S|根を読めないフックは、何もせずに 0 で終える(冒頭の「共有部品を読めなければ通す」)
harness/githooks/lib/isolated-clippy.sh|physical_cwd_then_marker="$(@pwd@ -P && printf x)"|C|印の形で受け、次の行で外す
harness/githooks/lib/rust-checks.sh|(CDPATH= @cd@ -- "${manifest_dir_then_marker%?x}"|C|関数の出力として印の付いた値を返し、受ける側が外す(rust-checks-cases.sh の R16・R18・R19)
harness/githooks/lib/rust-checks.sh|physical_cwd_then_marker="$(@pwd@ -P && printf x)"|C|印の形で受け、次の行の比べる式で外す(rust-checks-cases.sh の R17)
harness/githooks/lib/self-location-cd-cases.sh|guarded-suffixed) printf|C|照合の表の行の綴り(置いて字句で照らすだけで、走らせない)
harness/githooks/lib/self-location-cd-cases.sh|parent) spelled_out|C|照合の表の行の綴り(置いて字句で照らすだけで、走らせない)
harness/githooks/lib/self-location-cd-cases.sh|twice-guarded) spelled_out|C|照合の表の行の綴り(置いて字句で照らすだけで、走らせない)
.claude/hooks/lib/cases-report-cases-cases.sh|root="$(@cd@ "$tree" && @pwd@)"|C|判定表が作る一時ディレクトリの下の写しの根を受ける(place_copy)
.claude/hooks/lib/cases-report-cases-cases.sh|failing_grep_root="$(@cd@ "$work/failing-grep" && @pwd@)"|C|判定表が作る一時ディレクトリの下の、名前を決めたディレクトリを受ける
.claude/hooks/lib/hook-inherited-shell-settings-cases.sh|cases_root="$(CDPATH= @cd@ -- "$work" && @pwd@ -P)"|C|判定表が作る一時ディレクトリを受ける
.claude/hooks/lib/hook-unchanged-answers-cases.sh|cd_dirname_pwd_return_1=(|C|関数の名前を引数に渡すだけで、パスを受けない
.claude/hooks/lib/table-sourcing-cases-cases.sh|root="$(@cd@ "$tree" && @pwd@)"|C|判定表が作る一時ディレクトリの下の写しの根を受ける(place_copy)
.claude/hooks/post-edit-rust-test.sh|unrooted_physical="$(@cd@ -- "$unrooted_dir" && @pwd@ -P)"|C|テストが作る一時ディレクトリを受ける
.claude/hooks/post-edit-rust.sh|rust_checks="$(CDPATH= @cd@ -- "$hook_dir/../../harness/githooks/lib" && @pwd@)/rust-checks.sh"|C|根の下の、名前を決めたディレクトリ(harness/githooks/lib)を受ける
harness/githooks/lib/cases-allowlist.sh|copy_dir="$(CDPATH= @cd@ -- "$work/without-$stem" && @pwd@)"|C|判定表が作る一時ディレクトリの下の、名前を決めたディレクトリを受ける
harness/githooks/lib/cases-allowlist.sh|original="$(@dirname@ -- "$script")/$neighbor"|C|照らすスクリプトの置き場(根の下の、名前を決めたディレクトリ)を受ける
harness/githooks/lib/cases-pair-brackets-check.sh|CDPATH= @cd@ -- "$(@dirname@ -- "$script")"|C|照らすスクリプトの置き場(根の下の、名前を決めたディレクトリ)へ移る
harness/githooks/lib/checked-lib-dir-copies-cases.sh|crate_dir="crates/$(basename -- "$(@dirname@ -- "$manifest")")"|C|crates の下のクレートのディレクトリの名前を受ける
harness/githooks/lib/clippy-config-cases-cases.sh|crate="$(basename "$(@dirname@ "$manifest")")"|C|crates の下のクレートのディレクトリの名前を受ける
harness/githooks/lib/clippy-config-cases-cases.sh|runs_root="$(CDPATH= @cd@ -- "$work/runs" && @pwd@ -P)"|C|判定表が作る一時ディレクトリの下の、名前を決めたディレクトリを受ける
harness/githooks/lib/clippy-config-cases.sh|crate_names+=("$(basename "$(@dirname@ "$manifest")")")|C|crates の下のクレートのディレクトリの名前を受ける
harness/githooks/lib/root-directory-cases.sh|physical_work="$(@cd@ -P -- "$work" && @pwd@ -P)"|C|判定表が作る一時ディレクトリを受ける
harness/githooks/lib/root-directory-cases.sh|cwd_after="$(@cd@ "$work/here" && with_root_as_cwd r true && @pwd@ -P)"|C|判定表が作る一時ディレクトリの下の、名前を決めたディレクトリを受ける
harness/githooks/lib/root-directory-cases.sh|output="$(@cd@ "$work/here" && CDPATH="$work/cdpath" && with_root_as_cwd r @pwd@ -P)"|C|判定表が作る一時ディレクトリの下の、名前を決めたディレクトリを受ける
harness/githooks/lib/rust-checks-cases.sh|PATH="$(@dirname@ "$noop_rustfmt"):$PATH"|C|判定表が作る一時ディレクトリの下の、名前を決めたディレクトリを PATH に足す
harness/githooks/lib/rust-checks-cases.sh|PATH="$(@dirname@ "$noop_runner"):$PATH"|C|判定表が作る一時ディレクトリの下の、名前を決めたディレクトリを PATH に足す
harness/githooks/lib/test-placement-cases.sh|lib_copy_dir="$(CDPATH= @cd@ -- "$work/without-lib-root-directory" && @pwd@)"|C|判定表が作る一時ディレクトリの下の、名前を決めたディレクトリを受ける
excluded_lines
}

# 照合の表が除く行の表の代わりに読む表(形は除く行の表と同じ)の本文を出す。
fixture_excluded_line_rows() {
  cat <<'fixture_excluded_lines'
ex/x.sh|root="$(@cd@ "$here/.." && @pwd@ && printf x)"|V|照合の表の行(V だけを照らさない)
ex/x.sh|root="$(@pwd@ -P && printf x)"|C|照合の表の行(C だけを照らさない)
fixture_excluded_lines
}

excluded_lines="$(spelled_out "$(excluded_line_rows)")" || exit 1
fixture_excluded_lines="$(spelled_out "$(fixture_excluded_line_rows)")" || exit 1

# 除く行の表の、照らさないケースごとの行の数(`excluded_kind_counts_of` の形)。表の行を足す・消す・照らさないケースを変えるときは、
# ここも同じ差分で直す。
excluded_kind_counts='V=1 S=2 C=28'

# 根の下の照らすファイルを、根からのパスで 1 行 1 本出す。一覧を作れなければ 0 以外を返す。
#
# $1 根
checked_files_of() {
  local scripts hook
  scripts="$(cd "$1" && shell_scripts_of .)" || return 1
  printf '%s\n' "$scripts" | sed 's#^\./##'
  for hook in harness/githooks/pre-push harness/githooks/pre-commit; do
    [ -f "$1/$hook" ] && printf '%s\n' "$hook"
  done
  return 0
}

# 根の下のファイルごとに awk のプログラムを走らせ、出した `<根からのパス>:<行番号>` を並べる。読めないファイルがあれば 0 以外を返す。
#
# $1 根
# $2 awk のプログラム(`f` にファイルの根からのパス、`quote` に `'` を渡す)
lines_by_program_of() {
  local files file status=0
  files="$(checked_files_of "$1")" || return 1
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    LC_ALL=C awk -v f="$file" -v quote="'" "$2" "$1/$file" || status=1
  done <<<"$files"
  return "$status"
}

# 根の下の、拾う行を `<根からのパス>:<行番号>` で出す。読めないファイルがあれば 0 以外を返す。
#
# $1 根
picked_lines_of() {
  lines_by_program_of "$1" '
    /^[ \t]*#/ { next }
    {
      cd_assignment = /^[ \t]*[A-Za-z_][A-Za-z0-9_]*="\$\(/ && /[^A-Za-z0-9_]cd[ \t]/
      climbing_pwd = /\/\.\.("|\)")/ && /&& pwd/
    }
    cd_assignment && climbing_pwd { print f ":" NR; next }
    /\$\(git rev-parse --show-toplevel/ { print f ":" NR; next }
  '
}

# 根の下の、候補の行(冒頭の「候補」)を `<根からのパス>:<行番号>` で出す。読めないファイルがあれば 0 以外を返す。
#
# $1 根
candidate_lines_of() {
  lines_by_program_of "$1" '
    BEGIN { climb = "(^|[^.])[.][.][/]?([\"" quote "` \t);]|$)" }
    /^[ \t]*#/ { next }
    {
      subshell_pwd = /^[ \t]*\(/ && /(^|[^A-Za-z0-9_@])pwd([^A-Za-z0-9_@]|$)/
      substituting = index($0, "$(") > 0 || index($0, "`") > 0
    }
    subshell_pwd { print f ":" NR; next }
    !substituting { next }
    /rev-parse[ \t]+(-[^ \t]+[ \t]+)*--show-toplevel/ { print f ":" NR; next }
    { climbing_command = $0 ~ climb && /(^|[^A-Za-z0-9_@])(pwd|dirname|realpath|readlink|cd)([^A-Za-z0-9_@]|$)/ }
    climbing_command { print f ":" NR; next }
    /\$\([ \t]*dirname[^)]*\$\([ \t]*dirname/ { print f ":" NR; next }
    /(\$\(|`)[ \t]*((command|builtin)[ \t]+)?pwd/ { print f ":" NR; next }
    {
      assigning = /(^|[ \t;&|()])[A-Za-z_][A-Za-z0-9_]*(\[[^ \t=]*\])?[+]?=([(][^)]*)?[^ \t\\]*(\$\(|`)/
      moving = /(^|[;&|{!)]|(^|[ \t;])(then|do|else|if|elif|while|until))[ \t]*([A-Za-z_][A-Za-z0-9_]*=[^ \t]*[ \t]+)*((command|builtin)[ \t]+)?(cd|pushd)[ \t]+(-[^ \t]*[ \t]+)*"?(\$\(|`)/
      taking = assigning || moving
    }
    !taking { next }
    {
      rest = $0
      if (index(f, "/") > 0) {
        gsub(/\$\(dirname (-- )?"(\$0|\$[{]BASH_SOURCE\[0\][}])"\)/, "@self_dir@", rest)
        gsub(/\$\(CDPATH= cd -- "@self_dir@" && pwd( -P)?\)/, "@self_dir@", rest)
      }
      gsub(/\$\([^()`|]*&& printf x\)/, "@marked@", rest)
    }
    rest ~ /(^|[^A-Za-z0-9_@])(pwd|dirname|realpath|readlink)([^A-Za-z0-9_@]|$)/ { print f ":" NR; next }
  '
}

# 行が代入した名前を出す(`cd` の文なら何も出さない)。
#
# $1 行
assigned_name_of() {
  [[ "$1" =~ ^[[:blank:]]*([A-Za-z_][A-Za-z0-9_]*)= ]] && printf '%s\n' "${BASH_REMATCH[1]}"
  return 0
}

# 拾った行を骨組みのスクリプトに組んで、置く先へ書く。
#
# $1 根
# $2 根からのパス
# $3 行番号
# $4 置く先
# $5 2 の行の後ろに足す行(空なら足さない)
place_probe() {
  local root="$1" file="$2" number="$3" target="$4" removal="$5" line next name place definition='' strip='' settings show
  local next_unmarks=no target_dir
  line="$(sed -n "${number}p" "$root/$file")"
  next="$(sed -n "$((number + 1))p" "$root/$file")"
  settings="$(head -n "$((number - 1))" "$root/$file" | LC_ALL=C grep -E '^set [-+]')"
  name="$(assigned_name_of "$line")"
  if [[ "$line" =~ \"\$([A-Za-z_][A-Za-z0-9_]*)/\.\. ]]; then
    place="${BASH_REMATCH[1]}"
    definition="$(head -n "$((number - 1))" "$root/$file" | LC_ALL=C grep -E "^[[:blank:]]*$place=" | tail -n 1)"
  fi
  [ -n "$name" ] && [[ "$next" =~ ^[[:blank:]]*$name=\"\$\{$name%\?x\} ]] && next_unmarks=yes
  [ "$next_unmarks" = no ] || strip="$next"
  show='printf %s "$PWD"'
  [ -z "$name" ] || show="printf %s \"\$$name\""
  target_dir="$(dirname -- "$target" && printf x)" || return 1
  mkdir -p -- "${target_dir%?x}" || return 1
  printf '%s\n' '#!/usr/bin/env bash' "$settings" "$definition" "$removal" "${line/|| return 1/|| exit 1}" "$strip" "$show" >"$target"
}

# 骨組みのスクリプトを走らせ、標準出力をそのまま(末尾の改行も落とさずに)出す。終了コードと標準エラーは渡したファイルへ書く。
# 外の git の環境は、読み込んだ `cases-fixtures.sh` が切り離している。スクリプトを置いたディレクトリに入れなければ、何も出さずに
# 0 以外を返す。
#
# $1 スクリプト
# $2 終了コードを書くファイル
# $3 標準エラーを書くファイル
# $4.. `env` に渡す `<名前>=<値>`
run_probe() {
  local script="$1" status_file="$2" stderr_file="$3" output script_dir
  shift 3
  script_dir="$(dirname -- "$script" && printf x)" || return 1
  script_dir="${script_dir%?x}"
  output="$(
    cd -- "$script_dir" || exit 1
    ulimit -t "$probe_cpu_seconds" || exit 1
    env "$@" bash "$script" </dev/null 2>"$stderr_file"
    echo "$?" >"$status_file"
    printf x
  )"
  printf '%s' "${output%x}"
}

# 作業ディレクトリの下に、ケースのディレクトリを作り、シンボリックリンクを解いたパスで出す。
case_dir_of() {
  local case_dir
  case_dir="$(mktemp -d "$work/case.XXXXXX")" || return 1
  case_dir="$(cd -P -- "$case_dir" && pwd -P && printf x)" || return 1
  printf '%s\n' "${case_dir%?x}"
}

# V の答え(`根を読む` / 読み違えた値)を出す。
#
# $1 根
# $2 根からのパス
# $3 行番号
root_answer_of() {
  local root="$1" file="$2" number="$3" case_dir got plain_value skel plain
  case_dir="$(case_dir_of)" || return 1
  skel="$case_dir/co$newline"
  plain="$case_dir/plain"
  git init -q "$skel" && git init -q "$plain" && mkdir "$case_dir/co" || return 1
  place_probe "$root" "$file" "$number" "$skel/$file" '' || return 1
  place_probe "$root" "$file" "$number" "$plain/$file" '' || return 1
  got="$(run_probe "$skel/$file" "$case_dir/status" "$case_dir/stderr"; printf x)"
  got="${got%x}"
  plain_value="$(run_probe "$plain/$file" "$case_dir/status" "$case_dir/stderr"; printf x)"
  plain_value="${plain_value%x}"
  case "$plain_value" in
    "$plain" | "$plain"/*) ;;
    *)
      echo 'plain の答えが根の下に無い'
      return 0
      ;;
  esac
  if [ "$got" = "$skel${plain_value#"$plain"}" ]; then
    echo 根を読む
    return 0
  fi
  printf '読み違える(%s)\n' "$(printf '%q' "${got/#"$case_dir"/%work%}")"
}

# S の答え(`止まる` / 止まらなかったときの終了コードと標準エラーの有無)を出す。
#
# $1 根
# $2 根からのパス
# $3 行番号
stop_answer_of() {
  local root="$1" file="$2" number="$3" case_dir gone removal='rm -rf -- "$PROBE_REMOVED_ROOT"' status stderr_state=空
  local exited_nonzero=no
  case_dir="$(case_dir_of)" || return 1
  gone="$case_dir/gone"
  mkdir -p "$gone" || return 1
  [[ "$(sed -n "${number}p" "$root/$file")" == *'git rev-parse'* ]] && removal=''
  place_probe "$root" "$file" "$number" "$gone/$file" "$removal" || return 1
  run_probe "$gone/$file" "$case_dir/status" "$case_dir/stderr" PROBE_REMOVED_ROOT="$gone" GIT_CEILING_DIRECTORIES="$case_dir" >/dev/null
  status="$(cat "$case_dir/status" 2>/dev/null)"
  [ -s "$case_dir/stderr" ] && stderr_state=有り
  [ -n "$status" ] && [ "$status" != 0 ] && exited_nonzero=yes
  if [ "$exited_nonzero" = yes ] && [ "$stderr_state" = 有り ]; then
    echo 止まる
    return 0
  fi
  echo "止まらない(終了コード ${status:-不明}・標準エラー $stderr_state)"
}

# 照らさないケースの並びが、そのケースを含むか。
#
# $1 照らさないケース(V・S・C を , でつないだもの)
# $2 ケース(V / S / C)
lists_kind() {
  [[ ",$1," == *",$2,"* ]]
}

# 除く行の表で、そのケースを照らさない行か。
#
# $1 根からのパス
# $2 行
# $3 ケース(V / S / C)
is_excluded() {
  local path spelling skipped reason same_line
  while IFS='|' read -r path spelling skipped reason; do
    same_line=no
    [ "$path" = "$1" ] && [[ "$2" == *"$spelling"* ]] && same_line=yes
    [ "$same_line" = yes ] && lists_kind "$skipped" "$3" && return 0
  done <<<"$excluded_lines"
  return 1
}

# 除く行の表の、照らさないケースごとの行の数を `V=<数> S=<数> C=<数>` で出す。
#
# $1 除く行の表
excluded_kind_counts_of() {
  local kind count counts='' path spelling skipped reason
  for kind in V S C; do
    count=0
    while IFS='|' read -r path spelling skipped reason; do
      lists_kind "$skipped" "$kind" && count=$((count + 1))
    done <<<"$1"
    counts+="${counts:+ }$kind=$count"
  done
  printf '%s\n' "$counts"
}

# 根の拾った行ごとに、照らす答えが期待どおりなら ok の行を、違えば NG の行に続けて `<根からのパス>:<行番号>: <答え>` を字下げして
# 出す(NG なら `cases_failed` を立てる)。拾えなければ、その NG の行を出す。
#
# $1 根
# $2 ケース(V / S)
report_checkout_root_lines() {
  local root="$1" kind="$2" picked file number line subject answer expected previous='' order=0
  if ! picked="$(picked_lines_of "$root")"; then
    printf 'NG   %s %s の下の根を求める行を拾えない\n' "$kind" "$root"
    cases_failed=1
    return 0
  fi
  while IFS=: read -r file number; do
    [ -n "$file" ] || continue
    line="$(sed -n "${number}p" "$root/$file")"
    [ "$file" = "$previous" ] && order=$((order + 1)) || order=1
    previous="$file"
    is_excluded "$file" "$line" "$kind" && continue
    subject="$file の根を求める行"
    [ "$order" -eq 1 ] || subject+="(${order} 本目)"
    case "$kind" in
      V)
        expected=根を読む
        answer="$(root_answer_of "$root" "$file" "$number")"
        subject+="は、チェックアウトの名前が改行で終わっても、改行を落とさずにその根を読む"
        ;;
      S)
        expected=止まる
        answer="$(stop_answer_of "$root" "$file" "$number")"
        subject+="は、根を読めないと 0 以外で終わって理由を出す"
        ;;
    esac
    if [ "$answer" = "$expected" ]; then
      printf 'ok   %s %s\n' "$kind" "$subject"
      continue
    fi
    printf 'NG   %s %s\n       %s:%s: %s\n' "$kind" "$subject" "$file" "$number" "$answer"
    cases_failed=1
  done <<<"$picked"
}

# 根の候補のうち、拾う行でも、除く行の表で C を外す行でもないものが無ければ ok の行を、あれば NG の行に続けて
# `<根からのパス>:<行番号>: <行>` を字下げして出す(NG なら `cases_failed` を立てる)。候補か拾う行を出せなければ、その NG の行を出す。
#
# $1 根
report_unchecked_root_candidates() {
  local root="$1" candidates picked file number line unchecked='' listed=yes
  candidates="$(candidate_lines_of "$root")" || listed=no
  picked="$(picked_lines_of "$root")" || listed=no
  if [ "$listed" = no ]; then
    printf 'NG   C %s の下の根を求める候補を出せない\n' "$root"
    cases_failed=1
    return 0
  fi
  while IFS=: read -r file number; do
    [ -n "$file" ] || continue
    [[ "$newline$picked$newline" == *"$newline$file:$number$newline"* ]] && continue
    line="$(sed -n "${number}p" "$root/$file")"
    is_excluded "$file" "$line" C && continue
    unchecked+="       $file:$number: $line$newline"
  done <<<"$candidates"
  if [ -z "$unchecked" ]; then
    echo 'ok   C 根を求める候補は、どれも拾って照らすか、除く行の表に理由を付けて載る'
    return 0
  fi
  printf 'NG   C 根を求める候補に、拾わず、除く行の表にも無いものがある\n%s' "$unchecked"
  cases_failed=1
}

# 除く行の表の行ごとに、根の候補のうち、その行のパスのファイルの、綴りを含む行の数が 1 かを `report` する(E)。候補を出せなければ、
# どの行も 0 行と数える。
#
# $1 根
report_excluded_rows_counted() {
  local root="$1" candidates path spelling skipped reason file number count
  candidates="$(candidate_lines_of "$root")" || candidates=''
  while IFS='|' read -r path spelling skipped reason; do
    count=0
    while IFS=: read -r file number; do
      [ "$file" = "$path" ] || continue
      [[ "$(sed -n "${number}p" "$root/$file")" == *"$spelling"* ]] && count=$((count + 1))
    done <<<"$candidates"
    report 1 "$count" "E 除く行の表の $path の「$spelling」を、根で候補にちょうど 1 行数える"
  done <<<"$excluded_lines"
}

# 根で拾った行が 1 行以上あるかを `report` する(N1)。拾えなければ、無いと答える。
#
# $1 根
report_picked_lines_found() {
  local picked found=無い
  picked="$(picked_lines_of "$1")" || picked=''
  [ -n "$picked" ] && found=有る
  report 有る "$found" "N1 根で、根を求める行を 1 行以上拾う"
}

# 表のケースが、渡した数だけ走ったかを `report` する。
#
# $1 表の名前
# $2 走るはずのケースの数
# $3 表を回す前の `cases_reported`
report_table_case_count() {
  report "$2" "$((cases_reported - $3))" "$1 のケースが表の行の数だけ走った"
}

# `make_crate_workdir` の答え(`co の target の下に作る` / 作った場所)を出す。ケースのディレクトリの `co` の下の、渡した要素を
# `shared` の下の同じパスへのシンボリックリンクにし、`shared/.claude/hooks/lib` に `cases-fixtures.sh` を写して、リンクを通るパスで
# 読む。
#
# $1 リンクにする要素の、`co` からのパス
crate_workdir_answer_of() {
  local linked="$1" case_dir made
  case_dir="$(case_dir_of)" || return 1
  mkdir -p "$case_dir/shared/.claude/hooks/lib" "$case_dir/co/$linked" || return 1
  rmdir "$case_dir/co/$linked" || return 1
  ln -s "$case_dir/shared/$linked" "$case_dir/co/$linked" || return 1
  cp "$repo_root/.claude/hooks/lib/cases-fixtures.sh" "$case_dir/shared/.claude/hooks/lib/" || return 1
  made="$(bash -c 'source "$1" || exit 1; make_crate_workdir' _ "$case_dir/co/.claude/hooks/lib/cases-fixtures.sh" 2>/dev/null)"
  case "$made" in
    "$case_dir/co/target/cases."*) echo 'co の target の下に作る' ;;
    *) printf '読み違える(%s)\n' "${made/#"$case_dir"/%work%}" ;;
  esac
}

# 照合の表の行の綴りを出す。`@<英字>@` は置くときに戻す(この判定表の行が拾う側・候補に掛からないように)。
#
# $1 綴りの名前
checkout_root_fixture_line_of() {
  case "$1" in
    here) printf '%s\n' 'here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)" || exit 1' ;;
    here-root) printf '%s\n' 'here=/' ;;
    marked) spelled_out 'root="$(CDPATH= @cd@ -- "$here/.." && @pwd@ && printf x)" || exit 1' ;;
    marked-physical) spelled_out 'root="$(CDPATH= @cd@ -- "$here/.." && @pwd@ -P && printf x)" || exit 1' ;;
    quiet-marked) spelled_out 'root="$(CDPATH= @cd@ -- "$here/.." 2>/dev/null && @pwd@ && printf x)" || exit 1' ;;
    unmark) printf '%s\n' 'root="${root%?x}"' ;;
    guard) printf '%s\n' '[ -n "$root" ] || exit 1' ;;
    bare) spelled_out 'root="$(@cd@ "$here/.." && @pwd@)" || exit 1' ;;
    unended) spelled_out 'root="$(@cd@ "$here/.." && @pwd@ && printf x)"' ;;
    git-cd) spelled_out '@cd@ "$(@git@ rev-parse --show-@toplevel@)" || exit 1' ;;
    git-marked) spelled_out 'root="$(@git@ rev-parse --show-@toplevel@ && printf x)" || exit 1' ;;
    git-quiet) spelled_out 'root="$(@git@ rev-parse --show-@toplevel@ 2>/dev/null)" || exit 1' ;;
    git-elsewhere) spelled_out 'root="$(@git@ -C "$here" rev-parse --show-@toplevel@ && printf x)" || exit 1' ;;
    git-option) spelled_out 'root="$(@git@ rev-parse --path-format=absolute --show-@toplevel@ && printf x)" || exit 1' ;;
    local) spelled_out '  local root="$(@cd@ "$here/.." && @pwd@ && printf x)" || exit 1' ;;
    exported) spelled_out 'export root="$(@cd@ "$here/.." && @pwd@ && printf x)" || exit 1' ;;
    slashed) spelled_out 'root="$(@cd@ "$here/../" && @pwd@ && printf x)" || exit 1' ;;
    unquoted-climb) spelled_out 'root="$(@cd@ $here/.. && @pwd@ && printf x)" || exit 1' ;;
    unquoted) spelled_out 'root=$(@cd@ "$here/.." && @pwd@ && printf x) || exit 1' ;;
    semicolon) spelled_out 'root="$(@cd@ "$here/.." || exit 1; @pwd@; printf x)"' ;;
    tight) spelled_out 'root="$(@cd@ "$here/.." &&@pwd@ && printf x)" || exit 1' ;;
    nested-dirname) spelled_out 'root="$(@dirname@ -- "$(@dirname@ -- "$here")")" || exit 1' ;;
    backquoted) spelled_out 'root=`@cd@ "$here/.." && @pwd@ && printf x` || exit 1' ;;
    cwd) spelled_out 'root="$(@pwd@ -P && printf x)" || exit 1' ;;
    backquoted-cwd) spelled_out 'root="`@pwd@`" || exit 1' ;;
    command-cwd) spelled_out 'root="$(command @pwd@ -P)" || exit 1' ;;
    builtin-cwd) spelled_out 'root="$(builtin @pwd@)" || exit 1' ;;
    subshell) spelled_out '  (CDPATH= @cd@ -- "$here/.." && @pwd@ && printf x)' ;;
    real-path) spelled_out 'root="$(@realpath@ -- "$here/..")" || exit 1' ;;
    read-link) spelled_out 'root="$(@readlink@ -f -- "$here/..")" || exit 1' ;;
    climb-dir-name) spelled_out 'root="$(@dirname@ -- "$here/..")" || exit 1' ;;
    climb-cwd) spelled_out 'root="$(env @pwd@)/.." || exit 1' ;;
    climb-paren) spelled_out 'root="$(@cd@ $here/..)" || exit 1' ;;
    climb-semicolon) spelled_out 'root="$(@cd@ $here/..; @pwd@)" || exit 1' ;;
    climb-single-quote) spelled_out "root=\"\$(@cd@ \"\$here\"'/..' && @pwd@)\" || exit 1" ;;
    climb-backquote) spelled_out 'root=`@cd@ $here/..` || exit 1' ;;
    climb-tab) spelled_out $'root="$(@cd@ $here/..\t&& @pwd@)" || exit 1' ;;
    climb-end) spelled_out 'root="$(@cd@ $here/..' ;;
    climb-at-start) spelled_out '.."$(@cd@ -- "$here")"' ;;
    climb-paren-picked) spelled_out 'root="$(@cd@ -- "$here" && @pwd@ -P && test -d $here/..)"' ;;
    wrapped) printf '%s\n' 'wrapped="$(dirname -- "$0")/../wrapped/a.sh"' ;;
    here-source) printf '%s\n' 'here="$(CDPATH= cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)" || exit 1' ;;
    here-file) printf '%s\n' 'lib="$(dirname -- "$0")/lib.sh"' ;;
    marked-cwd) spelled_out 'root="$(@cd@ -- "$here" && @pwd@ && printf x)" || exit 1' ;;
    parent-cwd) spelled_out 'root="$(@cd@ -- "$(@dirname@ -- "$here")" && @pwd@)" || exit 1' ;;
    trimmed-cwd) spelled_out 'root="$(@cd@ -- "${here%/*}" && @pwd@)" || exit 1' ;;
    cwd-parent) spelled_out 'root="$(@dirname@ -- "$(@cd@ -- "$here" && @pwd@)")"' ;;
    bare-here) spelled_out 'here="$(@cd@ -- "$(@dirname@ -- "$0")" && @pwd@)" || exit 1' ;;
    dashless-here) spelled_out 'here="$(CDPATH= @cd@ "$(@dirname@ -- "$0")" && @pwd@)" || exit 1' ;;
    marked-cwd-parent) spelled_out 'root="$(@dirname@ -- "$(@cd@ -- "$here" && @pwd@)" && printf x)" || exit 1' ;;
    cwd-then-name) spelled_out 'lib="$(@cd@ -- "$here" && @pwd@)/lib" || exit 1' ;;
    chained-cwd) spelled_out '[ -n "$here" ] && root="$(@cd@ -- "$here" && @pwd@)"' ;;
    cd-parent) spelled_out 'CDPATH= @cd@ -- "$(@dirname@ -- "$here")" || exit 1' ;;
    real-cwd) spelled_out 'root="$(@realpath@ -- "$here")" || exit 1' ;;
    read-cwd) spelled_out 'root="$(@readlink@ -f -- "$here")" || exit 1' ;;
    pushd-parent) spelled_out '@pushd@ "$(@dirname@ -- "$here")" >/dev/null || exit 1' ;;
    backquoted-cd) spelled_out 'root=`@cd@ -- "$here" && @pwd@` || exit 1' ;;
    appended-cwd) spelled_out 'roots+=("$(@cd@ -- "$here" && @pwd@)")' ;;
    then-cd) spelled_out 'if [ -n "$here" ]; then @cd@ -- "$(@dirname@ -- "$here")" || exit 1; fi' ;;
    braced-cd) spelled_out '{ @cd@ -- "$(@dirname@ -- "$here")" || exit 1; }' ;;
    negated-cd) spelled_out 'if ! @cd@ -- "$(@dirname@ -- "$here")"; then exit 1; fi' ;;
    defaulted-cwd) spelled_out 'root="${override:-$(@cd@ -- "$here" && @pwd@)}"' ;;
    spaced-array-cwd) spelled_out 'roots=( "$(@cd@ -- "$here" && @pwd@)" )' ;;
    second-element-cwd) spelled_out 'roots=("$here" "$(@cd@ -- "$here" && @pwd@)")' ;;
    appended-path-parent) spelled_out 'PATH="$PATH:$(@dirname@ -- "$here")"' ;;
    command-cd) spelled_out 'command @cd@ -- "$(@dirname@ -- "$here")" || exit 1' ;;
    builtin-cd) spelled_out 'builtin @cd@ -- "$(@dirname@ -- "$here")" || exit 1' ;;
    tight-then-cd) spelled_out 'if [ -n "$here" ];then @cd@ -- "$(@dirname@ -- "$here")" || exit 1; fi' ;;
    piped-marked-cwd) spelled_out 'root="$(@cd@ -- "$here" && @pwd@ | head -n 1 && printf x)" || exit 1' ;;
    semicolon-assigned-cwd) spelled_out ': ;root="$(@cd@ -- "$here" && @pwd@)"' ;;
    ampersand-assigned-cwd) spelled_out 'true &&root="$(@cd@ -- "$here" && @pwd@)"' ;;
    bar-assigned-cwd) spelled_out 'false ||root="$(@cd@ -- "$here" && @pwd@)"' ;;
    paren-assigned-cwd) spelled_out ': && (root="$(@cd@ -- "$here" && @pwd@)")' ;;
    indexed-cwd) spelled_out 'roots[0]="$(@cd@ -- "$here" && @pwd@)"' ;;
    semicolon-cd) spelled_out ': ; @cd@ -- "$(@dirname@ -- "$here")" || exit 1' ;;
    ampersand-cd) spelled_out 'true && @cd@ -- "$(@dirname@ -- "$here")" || exit 1' ;;
    bar-cd) spelled_out 'false || @cd@ -- "$(@dirname@ -- "$here")" || exit 1' ;;
    do-cd) spelled_out 'for d in a; do @cd@ -- "$(@dirname@ -- "$here")" || exit 1; done' ;;
    else-cd) spelled_out 'if false; then :; else @cd@ -- "$(@dirname@ -- "$here")" || exit 1; fi' ;;
    if-cd) spelled_out 'if @cd@ -- "$(@dirname@ -- "$here")"; then :; fi' ;;
    elif-cd) spelled_out 'if false; then :; elif @cd@ -- "$(@dirname@ -- "$here")"; then :; fi' ;;
    while-cd) spelled_out 'while @cd@ -- "$(@dirname@ -- "$here")"; do break; done' ;;
    until-cd) spelled_out 'until @cd@ -- "$(@dirname@ -- "$here")"; do break; done' ;;
    backquoted-cd-parent) spelled_out '@cd@ -- "`@dirname@ -- "$here"`" || exit 1' ;;
    physical-cd-parent) spelled_out '@cd@ -P "$(@dirname@ -- "$here")" || exit 1' ;;
    backquoted-marked-cwd) spelled_out 'root="$(@cd@ -- "`echo "$here"`" && @pwd@ && printf x)" || exit 1' ;;
    mkdir-parent) spelled_out 'mkdir -p "$(@dirname@ -- "$here")" || exit 1' ;;
    dir-marked) spelled_out 'dir="$(@dirname@ -- "$0" && printf x)" || exit 1' ;;
    here-two-step) spelled_out 'here="$(CDPATH= @cd@ -- "${dir%?x}" && @pwd@ && printf x)" || exit 1' ;;
    unmark-here) printf '%s\n' 'here="${here%?x}"' ;;
    cd-arg-parent) spelled_out '@cd@ -- "$(@dirname@ -- "$1")" || exit 1' ;;
    cd-caller-parent) spelled_out '@cd@ -- "$(@dirname@ -- "${BASH_SOURCE[1]}")" || exit 1' ;;
    piped-here) spelled_out 'here="$(CDPATH= @cd@ -- "$(@dirname@ -- "$0")" && @pwd@ | head -n 1)" || exit 1' ;;
    piped-here-file) spelled_out 'lib="$(@dirname@ -- "$0" | head -n 1)/lib.sh"' ;;
    marked-around-cwd) spelled_out "root=\"\$(printf '%s' \"\$(@cd@ -- \"\$here\" && @pwd@)\" && printf x)\" || exit 1" ;;
    empty-printf-cwd) spelled_out "root=\"\$(@cd@ -- \"\$here\" && @pwd@ && printf '')\" || exit 1" ;;
    redirected-marked-cwd) spelled_out 'root="$(@cd@ -- "$here" && @pwd@ && printf x >/dev/null)" || exit 1' ;;
    other-letter-cwd) spelled_out 'root="$(@cd@ -- "$here" && @pwd@ && printf y)" || exit 1' ;;
    physical-dashed-cd-parent) spelled_out '@cd@ -P -- "$(@dirname@ -- "$here")" || exit 1' ;;
    valued-prefix-cd) spelled_out 'CDPATH=/ @cd@ -- "$(@dirname@ -- "$here")" || exit 1' ;;
    two-prefix-cd) spelled_out 'A= CDPATH= @cd@ -- "$(@dirname@ -- "$here")" || exit 1' ;;
    tab-indented-cwd) spelled_out $'\troot="$(@cd@ -- "$here" && @pwd@)"' ;;
    tab-cd-parent) spelled_out $'@cd@\t"$(@dirname@ -- "$here")" || exit 1' ;;
    cwd-at-end) spelled_out '@cd@ -- "$(echo "$here")" && @pwd@' ;;
    case-cd) spelled_out 'case a in a) @cd@ -- "$(@dirname@ -- "$here")" || exit 1 ;; esac' ;;
    case-assigned-cwd) spelled_out 'case a in a)root="$(@cd@ -- "$(@dirname@ -- "$here")" && @pwd@)";; esac' ;;
    unquoted-cd-parent) spelled_out '@cd@ $(@dirname@ -- "$here") || exit 1' ;;
    *) return 1 ;;
  esac
}

# 空の引数の `cd` を書いた骨組みを `run_probe` で走らせ、0 で終われば `通る`、0 以外で終われば `落ちる` を出す。走らせられなければ
# (終了コードを読めなければ)何も出さずに 1 を返す。
empty_cd_answer_of() {
  local case_dir status
  case_dir="$(case_dir_of)" || return 1
  printf '%s\n' '#!/usr/bin/env bash' 'cd ""' >"$case_dir/empty-cd.sh" || return 1
  run_probe "$case_dir/empty-cd.sh" "$case_dir/status" "$case_dir/stderr" >/dev/null
  status="$(cat "$case_dir/status" 2>/dev/null)"
  case "$status" in
    0) echo 通る ;;
    '') return 1 ;;
    *) echo 落ちる ;;
  esac
}

# MS3 の照合の表の行(`期待|ケース名|置くもの`)を出す。空の引数の `cd` の答えが `通る` / `落ちる` のどちらでもなければ、どの判定とも
# 同じにならない期待の行を出す。
#
# $1 空の引数の `cd` の答え(`empty_cd_answer_of` の出力)
empty_cd_stop_row_of() {
  case "$1" in
    通る) printf '%s\n' 'NG sub/x.sh:2|MS3 空の引数の @cd@ が 0 で終わる bash では、@cd@ "$(@git@ …)" の文は、git が落ちても @cd@ "" で 0 で終わる|sub/x.sh=git-cd' ;;
    落ちる) printf '%s\n' 'ok|MS3 空の引数の @cd@ が 0 以外で終わる bash では、@cd@ "$(@git@ …)" の文は、git が落ちると @cd@ "" で止まる|sub/x.sh=git-cd' ;;
    *) printf '%s\n' '確かめられない|MS3 空の引数の @cd@ が 0 で終わるかを確かめられない|sub/x.sh=git-cd' ;;
  esac
}

# 照合の表から呼ぶ。除く行の表の代わりに照合の表の除く行の表を読んで、V を照らす。
#
# $1 根
report_misread_checkout_roots() {
  local excluded_lines="$fixture_excluded_lines"
  report_checkout_root_lines "$1" V
}

# 照合の表から呼ぶ。作業ディレクトリをシンボリックリンクを通るパスに置き換えて、`report_misread_checkout_roots` で V を照らす。
#
# $1 根
report_misread_checkout_roots_in_linked_work() {
  mkdir -p "$work/linked-real" || return 1
  [ -L "$work/linked" ] || ln -s linked-real "$work/linked" || return 1
  local work="$work/linked"
  report_misread_checkout_roots "$1"
}

# 照合の表から呼ぶ。除く行の表の代わりに照合の表の除く行の表を読んで、S を照らす。
#
# $1 根
report_unstopped_checkout_roots() {
  local excluded_lines="$fixture_excluded_lines"
  report_checkout_root_lines "$1" S
}

# 照合の表から呼ぶ。除く行の表の代わりに照合の表の除く行の表を読んで、C を照らす。
#
# $1 根
report_unchecked_fixture_root_candidates() {
  local excluded_lines="$fixture_excluded_lines"
  report_unchecked_root_candidates "$1"
}

# 照合の表から呼ぶ。照合の表の除く行の表の行を、E で照らす。
#
# $1 根
report_fixture_excluded_rows_counted() {
  local excluded_lines="$fixture_excluded_lines"
  report_excluded_rows_counted "$1"
}

report_checkout_root_lines "$repo_root" V
report_checkout_root_lines "$repo_root" S
report_unchecked_root_candidates "$repo_root"

report_reasoned_rows_cases "$(cut -d'|' -f1,4 <<<"$excluded_lines")" excluded_lines
while IFS='|' read -r path spelling skipped reason; do
  has_spelling=no
  [ -n "$spelling" ] && has_spelling=yes
  report yes "$has_spelling" "X:$path 除く行は綴りを持つ"
done <<<"$excluded_lines"
report "$excluded_kind_counts" "$(excluded_kind_counts_of "$excluded_lines")" "X 除く行の表の、照らさないケースごとの行の数は、決めた数と同じ"

table_before=$cases_reported
report_excluded_rows_counted "$repo_root"
report_table_case_count "除く行の表の E" "$(grep -c '' <<<"$excluded_lines")" "$table_before"

report_picked_lines_found "$repo_root"

report 'co の target の下に作る' "$(crate_workdir_answer_of .claude)" \
  "L1 .claude がシンボリックリンクでも、make_crate_workdir はリンクを置いたチェックアウトの target の下に作る"
report 'co の target の下に作る' "$(crate_workdir_answer_of .claude/hooks)" \
  "L2 .claude/hooks がシンボリックリンクでも、make_crate_workdir はリンクを置いたチェックアウトの target の下に作る"
report 'co の target の下に作る' "$(crate_workdir_answer_of .claude/hooks/lib)" \
  "L3 .claude/hooks/lib がシンボリックリンクでも、make_crate_workdir はリンクを置いたチェックアウトの target の下に作る"

cases_before=$cases_reported
table_before=$cases_reported
report_placed_script_cases report_misread_checkout_roots checkout_root_fixture_line_of "$work/misread" <<'MISREAD_CASES'
ok|MV1 印を付けて外す行は、根を読む|sub/x.sh=here,marked,unmark
NG sub/x.sh:3|MV2 印の無い行は、改行を落とした名前を読む|sub/x.sh=here,bare
NG sub/x.sh:3|MV3 印を付けて外す行の無い行は、印の付いた値を読む|sub/x.sh=here,marked
NG sub/x.sh:2|MV4 @cd@ "$(@git@ …)" の文は、改行を落とした名前へ移る|sub/x.sh=git-cd
ok|MV5 git の答えに印を付けて外す行は、根を読む|sub/x.sh=git-marked,unmark
NG sub/x.sh:3 sub/y.sh:3|MV6 印の無い行を 2 本のファイルに置くと、両方を出す|sub/x.sh=here,bare sub/y.sh=here,bare
NG sub/x.sh:2|MV7 git の標準エラーを捨てる行も拾い、印が無ければ改行を落とした名前を読む|sub/x.sh=git-quiet
ok|MV8 根の直下に置いたファイルでも、git の答えに印を付けて外す行は、根を読む|x.sh=git-marked,unmark
ok|MV9 置き場の変数を 2 回代入したファイルでは、拾った行より前の最後の代入を置いて、根を読む|sub/x.sh=here-root,here,marked,unmark
NG ex/y.sh:3|MX1 除く行の表で V を照らさない行と同じ綴りでも、別のファイルの行は照らす|ex/x.sh=here,unended ex/y.sh=here,unended
NG ex/x.sh:4|MX3 除く行の表で V を照らさない行と同じファイルでも、綴りの違う行は照らす|ex/x.sh=here,unended,bare
MISREAD_CASES
report_table_case_count MISREAD_CASES 11 "$table_before"
table_before=$cases_reported
report_placed_script_cases report_misread_checkout_roots_in_linked_work checkout_root_fixture_line_of "$work/misread-linked" <<'LINKED_CASES'
ok|MT1 一時ディレクトリがシンボリックリンクを通っても、@pwd@ -P で印を付けて外す行は根を読む|sub/x.sh=here,marked-physical,unmark
ok|MT2 一時ディレクトリがシンボリックリンクを通っても、git の答えに印を付けて外す行は根を読む|sub/x.sh=git-marked,unmark
NG sub/x.sh:3|MT3 一時ディレクトリがシンボリックリンクを通っても、印の無い行は改行を落とした名前を読む|sub/x.sh=here,bare
LINKED_CASES
report_table_case_count LINKED_CASES 3 "$table_before"
table_before=$cases_reported
report_placed_script_cases report_unstopped_checkout_roots checkout_root_fixture_line_of "$work/unstopped" <<'UNSTOPPED_CASES'
ok|MS1 終わり方のある行は、読めないと止まる|sub/x.sh=here,marked,unmark
NG sub/x.sh:3|MS2 終わり方の無い行は、読めなくても 0 で終わる|sub/x.sh=here,unended,unmark
ok|MS4 git の答えに印を付けて外す行は、git が落ちると止まる|sub/x.sh=git-marked,unmark
NG sub/x.sh:3|MS5 標準エラーへ何も出さずに 0 以外で終わる行は、止まると答えない|sub/x.sh=here,quiet-marked,unmark
NG sub/x.sh:3|MS6 印を外す行でない次の行は骨組みに置かないので、次の行で止める行は、止まると答えない|sub/x.sh=here,unended,guard
NG ex/x.sh:3 ex/y.sh:3|MX2 除く行の表で V だけを照らさない行も、S では照らす|ex/x.sh=here,unended ex/y.sh=here,unended
UNSTOPPED_CASES
report_table_case_count UNSTOPPED_CASES 6 "$table_before"
table_before=$cases_reported
report_placed_script_cases report_unstopped_checkout_roots checkout_root_fixture_line_of "$work/unstopped-empty-cd" \
  <<<"$(empty_cd_stop_row_of "$(empty_cd_answer_of)")"
report_table_case_count 'MS3 の行' 1 "$table_before"
table_before=$cases_reported
report_placed_script_cases report_unchecked_fixture_root_candidates checkout_root_fixture_line_of "$work/unchecked" <<'UNCHECKED_CASES'
ok|MC1 拾う行と、根を求めない置き場の行・`/../<名前>` の行だけなら、拾わない候補は無い|sub/x.sh=here,marked,unmark,wrapped
NG sub/x.sh:3|MC2 @git@ -C で別の場所の根を求める行は、拾わない候補になる|sub/x.sh=here,git-elsewhere
NG sub/x.sh:3|MC3 local の代入は、拾わない候補になる|sub/x.sh=here,local
NG sub/x.sh:3|MC4 export の代入は、拾わない候補になる|sub/x.sh=here,exported
NG sub/x.sh:3|MC5 末尾に / の付いた .. は、拾わない候補になる|sub/x.sh=here,slashed
NG sub/x.sh:3|MC6 引用符の外の .. は、拾わない候補になる|sub/x.sh=here,unquoted-climb
NG sub/x.sh:3|MC7 引用符で囲まないコマンド置換は、拾わない候補になる|sub/x.sh=here,unquoted
NG sub/x.sh:3|MC8 ; で区切った @pwd@ は、拾わない候補になる|sub/x.sh=here,semicolon
NG sub/x.sh:3|MC9 && と @pwd@ の間に空白の無い行は、拾わない候補になる|sub/x.sh=here,tight
NG sub/x.sh:3|MC10 @dirname@ を重ねた行は、拾わない候補になる|sub/x.sh=here,nested-dirname
NG sub/x.sh:3|MC11 バッククォートのコマンド置換は、拾わない候補になる|sub/x.sh=here,backquoted
NG sub/x.sh:3|MC12 @pwd@ でカレントを受ける行は、拾わない候補になる|sub/x.sh=here,cwd
ok|MC13 git の標準エラーを捨てる行は拾うので、拾わない候補にならない|sub/x.sh=git-quiet
NG sub/x.sh:3|MC14 サブシェルで @pwd@ を出す行は、コマンド置換の外でも、拾わない候補になる|sub/x.sh=here,subshell
NG sub/x.sh:3|MC15 rev-parse と --show-@toplevel@ の間にオプションを挟んだ行は、拾わない候補になる|sub/x.sh=here,git-option
NG sub/x.sh:3|MC16 @realpath@ に .. を渡す行は、拾わない候補になる|sub/x.sh=here,real-path
NG sub/x.sh:3|MC17 @readlink@ に .. を渡す行は、拾わない候補になる|sub/x.sh=here,read-link
NG sub/x.sh:3|MC18 @dirname@ に .. を渡す行は、拾わない候補になる|sub/x.sh=here,climb-dir-name
NG sub/x.sh:3|MC19 @pwd@ の答えに .. を足す行は、拾わない候補になる|sub/x.sh=here,climb-cwd
NG sub/x.sh:3|MC20 バッククォートで @pwd@ を受ける行は、拾わない候補になる|sub/x.sh=here,backquoted-cwd
NG sub/x.sh:3|MC21 command を挟んで @pwd@ を受ける行は、拾わない候補になる|sub/x.sh=here,command-cwd
NG sub/x.sh:3|MC22 builtin を挟んで @pwd@ を受ける行は、拾わない候補になる|sub/x.sh=here,builtin-cwd
NG sub/x.sh:3|MC23 .. の後ろに閉じ括弧が続く行は、拾わない候補になる|sub/x.sh=here,climb-paren
NG sub/x.sh:3|MC24 .. の後ろに ; が続く行は、拾わない候補になる|sub/x.sh=here,climb-semicolon
NG sub/x.sh:3|MC25 .. の後ろに単引用符が続く行は、拾わない候補になる|sub/x.sh=here,climb-single-quote
NG sub/x.sh:3|MC26 .. の後ろにバッククォートが続く行は、拾わない候補になる|sub/x.sh=here,climb-backquote
NG sub/x.sh:3|MC27 .. の後ろにタブが続く行は、拾わない候補になる|sub/x.sh=here,climb-tab
NG sub/x.sh:3|MC28 .. で終わる行は、拾わない候補になる|sub/x.sh=here,climb-end
NG sub/x.sh:3|MC29 行頭の .. は、拾わない候補になる|sub/x.sh=here,climb-at-start
ok|MC30 /.. の後ろに閉じ括弧と引用符が続く行は拾うので、拾わない候補にならない|sub/x.sh=here,climb-paren-picked
NG ex/y.sh:3|MX4 除く行の表で C を照らさない行と同じ綴りでも、別のファイルの行は照らす|ex/x.sh=here,cwd ex/y.sh=here,cwd
NG sub/x.sh:3|MC31 @dirname@ に置き場でない変数を渡して @cd@ する行は、拾わない候補になる|sub/x.sh=here,parent-cwd
NG sub/x.sh:3|MC32 @cd@ の引数がパスの展開の行は、拾わない候補になる|sub/x.sh=here,trimmed-cwd
NG sub/x.sh:3|MC33 @cd@ の後ろの @pwd@ を @dirname@ に渡す行は、拾わない候補になる|sub/x.sh=here,cwd-parent
NG x.sh:2|MC34 根の直下のファイルでは、自分の置き場の行も、拾わない候補になる|x.sh=here
ok|MC35 根の直下でないファイルの、BASH_SOURCE と @pwd@ -P の置き場の行・置き場からのパスの行・印を付けて外す行だけなら、拾わない候補は無い|sub/x.sh=here,here-source,here-file,marked-cwd,unmark
NG sub/x.sh:2|MC36 CDPATH= の無い @cd@ で置き場を解決する行は、置き場の綴りとして消さず、拾わない候補になる|sub/x.sh=bare-here
NG sub/x.sh:3|MC37 印を付けたコマンド置換の中の、印の無いコマンド置換は、拾わない候補になる|sub/x.sh=here,marked-cwd-parent
NG sub/x.sh:3|MC38 コマンド置換の後ろに固定の名前を続ける行も、拾わない候補になる|sub/x.sh=here,cwd-then-name
NG sub/x.sh:3|MC39 && の後ろの代入も、拾わない候補になる|sub/x.sh=here,chained-cwd
NG sub/x.sh:3|MC40 CDPATH= を前に置いた、引数の頭が @dirname@ のコマンド置換の @cd@ の文は、拾わない候補になる|sub/x.sh=here,cd-parent
NG sub/x.sh:3|MC41 .. を渡さない @realpath@ で受ける行も、拾わない候補になる|sub/x.sh=here,real-cwd
NG sub/x.sh:3|MC42 .. を渡さない @readlink@ で受ける行も、拾わない候補になる|sub/x.sh=here,read-cwd
NG sub/x.sh:3|MC43 引数の頭が @dirname@ のコマンド置換の @pushd@ の文は、拾わない候補になる|sub/x.sh=here,pushd-parent
NG sub/x.sh:3|MC44 バッククォートで @cd@ と @pwd@ を受ける代入は、.. が無くても、拾わない候補になる|sub/x.sh=here,backquoted-cd
NG sub/x.sh:3|MC45 配列へ足す代入も、拾わない候補になる|sub/x.sh=here,appended-cwd
NG sub/x.sh:3|MC46 then の後ろの、引数の頭が @dirname@ のコマンド置換の @cd@ の文も、拾わない候補になる|sub/x.sh=here,then-cd
NG sub/x.sh:3|MC47 { の後ろの、引数の頭が @dirname@ のコマンド置換の @cd@ の文も、拾わない候補になる|sub/x.sh=here,braced-cd
NG sub/x.sh:3|MC48 ! の後ろの、引数の頭が @dirname@ のコマンド置換の @cd@ の文も、拾わない候補になる|sub/x.sh=here,negated-cd
NG sub/x.sh:3|MC49 ${…:- の中のコマンド置換で受ける代入も、拾わない候補になる|sub/x.sh=here,defaulted-cwd
NG sub/x.sh:3|MC50 ( の後ろに空白を置いた配列の代入も、拾わない候補になる|sub/x.sh=here,spaced-array-cwd
NG sub/x.sh:3|MC51 配列の 2 つ目の要素のコマンド置換も、拾わない候補になる|sub/x.sh=here,second-element-cwd
NG sub/x.sh:3|MC52 値の途中のコマンド置換で受ける代入も、拾わない候補になる|sub/x.sh=here,appended-path-parent
NG sub/x.sh:3|MC53 command を前に置いた @cd@ の文も、拾わない候補になる|sub/x.sh=here,command-cd
NG sub/x.sh:3|MC54 builtin を前に置いた @cd@ の文も、拾わない候補になる|sub/x.sh=here,builtin-cd
NG sub/x.sh:3|MC55 ; の直後の then の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,tight-then-cd
NG sub/x.sh:3|MC56 印を付けても、中でパイプを通すコマンド置換は、拾わない候補になる|sub/x.sh=here,piped-marked-cwd
NG sub/x.sh:3|MC57 ; の直後の代入も、拾わない候補になる|sub/x.sh=here,semicolon-assigned-cwd
NG sub/x.sh:3|MC58 && の直後の代入も、拾わない候補になる|sub/x.sh=here,ampersand-assigned-cwd
NG sub/x.sh:3|MC59 論理和の直後の代入も、拾わない候補になる|sub/x.sh=here,bar-assigned-cwd
NG sub/x.sh:3|MC60 ( の直後の代入も、拾わない候補になる|sub/x.sh=here,paren-assigned-cwd
NG sub/x.sh:3|MC61 添字を付けた配列の要素への代入も、拾わない候補になる|sub/x.sh=here,indexed-cwd
NG sub/x.sh:3|MC62 ; の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,semicolon-cd
NG sub/x.sh:3|MC63 && の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,ampersand-cd
NG sub/x.sh:3|MC64 論理和の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,bar-cd
NG sub/x.sh:3|MC65 do の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,do-cd
NG sub/x.sh:3|MC66 else の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,else-cd
NG sub/x.sh:3|MC67 if の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,if-cd
NG sub/x.sh:3|MC68 elif の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,elif-cd
NG sub/x.sh:3|MC69 while の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,while-cd
NG sub/x.sh:3|MC70 until の後ろの @cd@ の文も、拾わない候補になる|sub/x.sh=here,until-cd
NG sub/x.sh:3|MC71 引数の頭がバッククォートのコマンド置換の @cd@ の文も、拾わない候補になる|sub/x.sh=here,backquoted-cd-parent
NG sub/x.sh:3|MC72 -P を挟んだ @cd@ の文も、拾わない候補になる|sub/x.sh=here,physical-cd-parent
NG sub/x.sh:3|MC73 印を付けても、中にバッククォートのコマンド置換を持つコマンド置換は、拾わない候補になる|sub/x.sh=here,backquoted-marked-cwd
ok|MC74 代入でも @cd@ の文でもない行(コマンドの引数)のコマンド置換は、候補にしない|sub/x.sh=here,mkdir-parent
NG sub/x.sh:4|MC75 コマンドの引数の行と根を求める行を並べると、根を求める行だけを、拾わない候補にする|sub/x.sh=here,mkdir-parent,parent-cwd
ok|MC76 根の直下のファイルでも、印を付けた 2 段で置き場を求める行は、拾わない候補にならない|x.sh=dir-marked,here-two-step,unmark-here
NG sub/x.sh:2|MC77 @cd@ に -- の無い置き場の行は、CDPATH= があっても、置き場の綴りとして消さず、拾わない候補になる|sub/x.sh=dashless-here
NG x.sh:2|MC78 根の直下のファイルでは、置き場からのパスの行も、拾わない候補になる|x.sh=here-file
NG sub/x.sh:2|MC79 @dirname@ に $0 でない位置引数を渡す @cd@ の文は、置き場の綴りとして消さず、拾わない候補になる|sub/x.sh=cd-arg-parent
NG sub/x.sh:2|MC80 @dirname@ に 0 でない添字の BASH_SOURCE を渡す @cd@ の文は、置き場の綴りとして消さず、拾わない候補になる|sub/x.sh=cd-caller-parent
NG sub/x.sh:2|MC81 置き場の行の @pwd@ の後ろにパイプを続けると、置き場の綴りとして消さず、拾わない候補になる|sub/x.sh=piped-here
NG sub/x.sh:2|MC82 置き場の @dirname@ の後ろにパイプを続けると、置き場の綴りとして消さず、拾わない候補になる|sub/x.sh=piped-here-file
NG sub/x.sh:3|MC83 印のコマンド置換の中で閉じたコマンド置換は、印の形として消さず、拾わない候補になる|sub/x.sh=here,marked-around-cwd
NG sub/x.sh:3|MC84 printf の引数が x でないコマンド置換は、印の形として消さず、拾わない候補になる|sub/x.sh=here,empty-printf-cwd
NG sub/x.sh:3|MC85 printf x の後ろに字を続けるコマンド置換は、印の形として消さず、拾わない候補になる|sub/x.sh=here,redirected-marked-cwd
NG sub/x.sh:3|MC86 printf の引数が x でない 1 字のコマンド置換は、印の形として消さず、拾わない候補になる|sub/x.sh=here,other-letter-cwd
NG sub/x.sh:3|MC87 - で始まる引数を 2 つ挟んだ @cd@ の文も、拾わない候補になる|sub/x.sh=here,physical-dashed-cd-parent
NG sub/x.sh:3|MC88 値を持つ代入を前に置いた @cd@ の文も、拾わない候補になる|sub/x.sh=here,valued-prefix-cd
NG sub/x.sh:3|MC89 代入を 2 つ前に置いた @cd@ の文も、拾わない候補になる|sub/x.sh=here,two-prefix-cd
NG sub/x.sh:3|MC90 タブで字下げした代入も、拾わない候補になる|sub/x.sh=here,tab-indented-cwd
NG sub/x.sh:3|MC91 @cd@ の後ろをタブで区切った文も、拾わない候補になる|sub/x.sh=here,tab-cd-parent
NG sub/x.sh:3|MC92 @pwd@ で終わる行も、拾わない候補になる|sub/x.sh=here,cwd-at-end
NG sub/x.sh:3|MC93 case の枝の ) の直後の @cd@ の文も、拾わない候補になる|sub/x.sh=here,case-cd
NG sub/x.sh:3|MC94 case の枝の ) の直後の代入も、拾わない候補になる|sub/x.sh=here,case-assigned-cwd
NG sub/x.sh:3|MC95 引数のコマンド置換を引用符で囲まない @cd@ の文も、拾わない候補になる|sub/x.sh=here,unquoted-cd-parent
UNCHECKED_CASES
report_table_case_count UNCHECKED_CASES 96 "$table_before"
table_before=$cases_reported
report_placed_script_cases report_fixture_excluded_rows_counted checkout_root_fixture_line_of "$work/counted" <<'COUNTED_CASES'
ok|ME1 除く行の表の綴りの行が、そのファイルの候補にちょうど 1 行ずつあれば、数える|ex/x.sh=here,unended,cwd
NG|ME2 除く行の表の綴りの行が、そのファイルの候補に無ければ、数えない|ex/x.sh=here,unended
NG|ME3 除く行の表の綴りの行が、そのファイルの候補に 2 行あれば、ちょうど 1 行とは数えない|ex/x.sh=here,unended,cwd,cwd
COUNTED_CASES
report_table_case_count COUNTED_CASES 3 "$table_before"
table_before=$cases_reported
report_placed_script_cases report_picked_lines_found checkout_root_fixture_line_of "$work/picked" <<'PICKED_CASES'
ok|MN1 根を求める行が 1 行あれば、拾ったと言う|sub/x.sh=here,marked,unmark
NG|MN2 根を求める行が 1 行も無ければ、拾ったと言わない|sub/x.sh=here,cwd
PICKED_CASES
report_table_case_count PICKED_CASES 2 "$table_before"
report_cases_ran 照合の表 "$cases_before"

exit "$cases_failed"
