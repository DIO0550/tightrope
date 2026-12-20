#!/usr/bin/env bash
#
# 判定表・テストのスクリプト(`*-cases.sh` / `*-test.sh`)の EXIT の trap の判定表。片付けの途中に届いた SIGINT で一時ディレクトリが
# 残らないかを、代表の判定表を偽の `rm` の下で走らせて見て、すべての判定表・テストのスクリプトの EXIT の trap の行を字句で照らす。
# 4 本のスクリプト(`upsert-sticky-comment.sh`・`rust-checks.sh`・`check-red-commits.sh`・`disallowed-clippy.sh`)の EXIT の片付けも、
# 片付けの途中に届いた SIGINT と、片付けより前の SIGINT に続けて片付けの途中に届いた SIGINT で、一時ファイル・一時ディレクトリ・
# 作業ツリーが残らないかを偽の `rm` の下で走らせて見る。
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
# 走らせた答えは `cases-fixtures.sh` の `interrupted_cleanup_answer_of` で、片付けより前にも SIGINT を送った答えはこのファイルの
# `first_interrupt_answer_of` で出す。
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
#   期待は終了コードを偽の `rm` 無しの回から取り、残りを 0、片付けの rm を 1 とする。E の 4 本とそれが走らせる検出器と、K の
#   4 本とそれが走らせるもの(`red-commits.sh`・`isolated-clippy.sh` など)が、片付けとは別に TMPDIR の直下を `rm` で消さないことを
#   前提にする
# - K1〜K5: 4 本のスクリプトを E1〜E4 と同じく偽の `rm` の下と無しの 2 回走らせ、同じ形の答えを同じ期待と照らす。K1 は偽の
#   `gh`(0 で終わる)の下の `upsert-sticky-comment.sh`(`--if-missing skip`)、K2 は偽の `cargo`(1 で終わる)の下の
#   `rust-checks.sh fmt`、K3 は Red の印の無い範囲の `check-red-commits.sh`、K4 は `crates/domain/clippy.toml` だけを置いた根を
#   渡した `spawn-outside-thread-driver.sh` が読む `disallowed-clippy.sh` を、偽の `cargo-clippy`(1 で終わる。`CARGO_HOME` と
#   `HOME` を作業場の下にし、`$CARGO_HOME/bin` に置く)の下で走らせる。K5 は Red の印のコミットが先端の範囲の
#   `check-red-commits.sh` を、1 回目の `git worktree remove` を 1 で終わらせ、2 回目(片付け)は SIGINT を送ってから本物へ渡す偽の
#   `git` の下で走らせ(偽の `rm` 無しの回は、SIGINT を送らない偽の `git`)、答えに続けて
#   `作業ツリー=<git worktree list の行の数>` を出す。期待の作業ツリーは 1。偽の `git` が SIGINT を送る前に置く印が無ければ、
#   答えを `worktree remove に割り込めなかった(<答え>)` にする
# - K6〜K9: K1・K2・K4 の偽物を印を置いて SIGINT を待つものにした `upsert-sticky-comment.sh`・`rust-checks.sh`・
#   `spawn-outside-thread-driver.sh` と、Red の印のコミットに印を置いて SIGINT を待つ `harness/githooks/pre-push` を置いた範囲の
#   `check-red-commits.sh` を、偽の `rm` の下で別のプロセスグループに走らせ、印を見たらそのグループへ SIGINT を送る
#   (`first_interrupt_answer_of`)。片付けの rm に 2 回目の SIGINT が届く。答えは
#   `終了コード=<n> 残り=<n> 片付けの rm=<n> SIGINT の後も走った=<はい/いいえ>`(K8 は続けて作業ツリー)で、期待は 130・0・1・いいえ
#   (K8 の作業ツリーは 1)
# - K1〜K9 は、偽物・使い捨てのリポジトリを置けなければ、走らせずにそのことを答えにする
# - C1・C2・E1〜E4・K1〜K9 は、この判定表が SIGINT を無視したまま起こされた(`cases-fixtures.sh` の
#   `is_started_ignoring_interrupts`)なら、偽の `rm` とこの判定表が送る SIGINT が届かないので飛ばす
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

# 置き場の下の空の `tmp/` を TMPDIR にして、スクリプトに残りの引数を渡して `bash` で走らせ(標準入力は /dev/null、出力は捨てる)、
# 終了コードを出す。置き場を作れなければ `置き場を作れなかった` を出す。
#
# $1      スクリプト
# $2      置き場(無いディレクトリ)
# $3 $4.. スクリプトに渡す引数(無くてもよい)
cleanup_status_of() {
  local script="$1" place="$2"
  shift 2
  mkdir -p "$place/tmp" || {
    echo "置き場を作れなかった"
    return 0
  }
  TMPDIR="$place/tmp" bash "$script" "$@" </dev/null >/dev/null 2>&1
  echo "$?"
}

# 偽物が SIGINT を待つ回数の上限(0.1 秒ごとに見る)と、`first_interrupt_answer_of` が偽物の始まりを待つ回数の上限。
interrupt_wait_tries=100

# 置き場に `started` の印を置き、置き場の `interrupted` の印を 0.1 秒ごとに `interrupt_wait_tries` 回まで見て、見えるか回数が
# 尽きたら置き場に `after` の印を置いて 0 で終わるプログラムを置く(`first_interrupt_answer_of` が SIGINT を送る相手)。置き場の
# ディレクトリが無ければ作る。置けなければ 0 以外を返す。
#
# $1 置くパス
# $2 置き場(`first_interrupt_answer_of` に渡すもの)
place_interrupt_waiting_program() {
  mkdir -p "$2" || return 1
  place_program "$1" <<SH
: >$(printf '%q' "$2/started")
for ((tries = 0; tries < $interrupt_wait_tries; tries++)); do
  [ -e $(printf '%q' "$2/interrupted") ] && break
  sleep 0.1
done
: >$(printf '%q' "$2/after")
SH
}

# 置き場の下の空の `tmp/` を TMPDIR にし、その直下を消すときに SIGINT を送る偽の `rm`(`interrupting_rm_path_prefix_of`)を PATH の
# 先頭に足して、スクリプトに残りの引数を渡して `bash` で別のプロセスグループに走らせる(標準入力は /dev/null、出力は捨てる)。
# 置き場に `started` の印(`place_interrupt_waiting_program` が置いたプログラムが置くもの)が見えたら(0.1 秒ごとに
# `interrupt_wait_tries` 回まで見る)そのプロセスグループへ SIGINT を送ってから置き場に `interrupted` の印を置き、終わるのを待って
# `終了コード=<n> 残り=<tmp/ に残ったもの(`.` で始まる名前も)の数> 片付けの rm=<偽の rm が tmp/ の直下を消そうとした回数>
# SIGINT の後も走った=<置き場に after の印があれば はい、無ければ いいえ>` を出す。印が見えなければ SIGINT を送らずに終わるのを待って
# `SIGINT を待つ偽物が始まらなかった` を、置き場・偽の `rm` を置けなければそのことを出す。
#
# $1      スクリプト
# $2      置き場(無ければ作る)
# $3 $4.. スクリプトに渡す引数(無くてもよい)
first_interrupt_answer_of() {
  local script="$1" place="$2" prefix pid tries status hits remaining ran_after=いいえ
  shift 2
  mkdir -p "$place/tmp" || {
    echo "置き場を作れなかった"
    return 0
  }
  : >"$place/interrupted-rm.log" || {
    echo "置き場を作れなかった"
    return 0
  }
  prefix="$(interrupting_rm_path_prefix_of "$place" "$place/tmp" "$place/interrupted-rm.log")" || {
    echo "偽の rm を置けなかった"
    return 0
  }
  set -m
  PATH="$prefix$PATH" TMPDIR="$place/tmp" bash "$script" "$@" </dev/null >/dev/null 2>&1 &
  pid=$!
  set +m
  for ((tries = 0; tries < interrupt_wait_tries; tries++)); do
    [ -e "$place/started" ] && break
    sleep 0.1
  done
  if [ ! -e "$place/started" ]; then
    wait "$pid"
    echo "SIGINT を待つ偽物が始まらなかった"
    return 0
  fi
  kill -INT -- "-$pid"
  : >"$place/interrupted"
  wait "$pid"
  status=$?
  hits="$(wc -l <"$place/interrupted-rm.log")" || hits="数えられない"
  remaining="$(shopt -s nullglob dotglob && set -- "$place/tmp"/* && echo "$#")"
  [ -e "$place/after" ] && ran_after=はい
  echo "終了コード=$status 残り=$remaining 片付けの rm=${hits//[[:space:]]/} SIGINT の後も走った=$ran_after"
}

# `git worktree remove` の 1 回目だけを 1 で終わらせ、ほかは置いた時点の PATH で見つかる本物の `git` へ受け取った引数のまま渡す
# 偽の `git` を、`<置き場>/worktree-remove-failing-git-bin/` に置き、PATH の先頭に足す値を出す。2 回目からの
# `git worktree remove` は、`割り込む` を渡せば置き場に `worktree-remove-interrupted` の印を置き、置けたら
# `kill -INT "$PPID" "$$"` で自分を起こしたプロセスと自分へ SIGINT を送ってから本物へ渡す。1 回目かは置き場の
# `worktree-removed-once` の印で見る。置いた時点の PATH に `git` が無い・置けなければ 1 を返す。
#
# $1 置き場のディレクトリ
# $2 2 回目からの `git worktree remove` で SIGINT を送るなら `割り込む`、送らないなら `割り込まない`
worktree_remove_failing_git_path_prefix_of() {
  local directory="$1/worktree-remove-failing-git-bin" real_git interrupt=:
  real_git="$(command -v git)" || return 1
  [ "$2" = 割り込む ] && interrupt=": >$(printf '%q' "$1/worktree-remove-interrupted") && kill -INT \"\$PPID\" \"\$\$\""
  place_program "$directory/git" <<SH || return 1
case "\${1-} \${2-}" in
  "worktree remove") ;;
  *) exec $(printf '%q' "$real_git") "\$@" ;;
esac
if [ ! -e $(printf '%q' "$1/worktree-removed-once") ]; then
  : >$(printf '%q' "$1/worktree-removed-once")
  exit 1
fi
$interrupt
exec $(printf '%q' "$real_git") "\$@"
SH
  printf '%s:' "$directory"
}

# 外の git の環境から切り離したサブシェルで、ディレクトリに使い捨てのリポジトリを作り、空のコミット(範囲の基点)に続けて、
# その時点でディレクトリに置いたものすべてと渡したメッセージの段落を持つコミット(範囲の先端)を積む。git の出力は捨てる。
# 作れなければ 0 以外を返す。
#
# $1   リポジトリのディレクトリ(コミットに入れるものは先に置いてよい)
# $2.. 先端のコミットのメッセージの段落(1 つ以上)
place_commit_range_repo() (
  repo="$1"
  shift
  message_options=()
  for paragraph in "$@"; do
    message_options+=(-m "$paragraph")
  done
  isolate_git_env
  git init -q "$repo" || exit 1
  git -C "$repo" commit -q --allow-empty -m base || exit 1
  git -C "$repo" add -A || exit 1
  git -C "$repo" commit -q --allow-empty "${message_options[@]}"
) >/dev/null 2>&1

# 外の git の環境から切り離したサブシェルで、使い捨てのリポジトリへ入って(`enter_repo`。別のリポジトリを指していれば NG の行を
# 出して終わる)、渡したコマンドを走らせる。
#
# $1   リポジトリのディレクトリ
# $2.. 走らせるコマンド
in_commit_range_repo() (
  isolate_git_env
  enter_repo "$1"
  shift
  "$@"
)

# 渡したコマンドの出力に続けて、カレントのリポジトリの ` 作業ツリー=<git worktree list の行の数>` を出す。数えられなければ
# 数の代わりに `数えられない` を出す。
#
# $@ 走らせるコマンド
answer_with_worktree_count_of() {
  local answer worktrees
  answer="$("$@")"
  worktrees="$(git worktree list | wc -l)" || worktrees=数えられない
  echo "$answer 作業ツリー=${worktrees//[[:space:]]/}"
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

sticky_comment_script="$repo_root/.github/scripts/upsert-sticky-comment.sh"
rust_checks_script="$repo_root/harness/githooks/lib/rust-checks.sh"
red_commits_check_script="$repo_root/.github/scripts/check-red-commits.sh"
spawn_check_script="$repo_root/harness/githooks/lib/spawn-outside-thread-driver.sh"
sticky_comment_arguments=(--marker '<!-- exit-trap-cases -->' --body-file "$work/sticky-body.md" --if-missing skip)

k1_label='K1 片付けの rm に SIGINT が届いても、upsert-sticky-comment.sh は一時ファイルを残さず、終了コードは届かなかったときと同じ'
k2_label='K2 片付けの rm に SIGINT が届いても、rust-checks.sh は一時ファイルを残さず、終了コードは届かなかったときと同じ'
k3_label='K3 Red の印の無い範囲で片付けの rm に SIGINT が届いても、check-red-commits.sh は一時ディレクトリを残さず、終了コードは届かなかったときと同じ'
k4_label='K4 片付けの rm に SIGINT が届いても、disallowed-clippy.sh は clippy の出力の一時ファイルを残さず、spawn-outside-thread-driver.sh の終了コードは届かなかったときと同じ'
k5_label='K5 片付けの git worktree remove に SIGINT が届いても、check-red-commits.sh は作業ツリーを外して一時ディレクトリを消し、終了コードは届かなかったときと同じ'
k6_label='K6 gh の途中の SIGINT で中断した upsert-sticky-comment.sh は、片付けの rm に 2 回目が届いても一時ファイルを残さず 130 で終わり、gh は SIGINT の後へ進まない'
k7_label='K7 cargo の途中の SIGINT で中断した rust-checks.sh は、片付けの rm に 2 回目が届いても一時ファイルを残さず 130 で終わり、cargo は SIGINT の後へ進まない'
k8_label='K8 作業ツリーの中の pre-push の途中の SIGINT で中断した check-red-commits.sh は、片付けの rm に 2 回目が届いても作業ツリーを外して一時ディレクトリを残さず 130 で終わり、pre-push は SIGINT の後へ進まない'
k9_label='K9 cargo-clippy の途中の SIGINT で中断した spawn-outside-thread-driver.sh は、disallowed-clippy.sh の片付けの rm に 2 回目が届いても一時ファイルを残さず 130 で終わり、cargo-clippy は SIGINT の後へ進まない'

if is_started_ignoring_interrupts; then
  report_skipped_cases 'この判定表が SIGINT を無視したまま起こされ、偽の rm とこの判定表が送る SIGINT が届かない' "$c1_label" "$c2_label" \
    "${interrupted_labels[@]}" "$k1_label" "$k2_label" "$k3_label" "$k4_label" "$k5_label" "$k6_label" "$k7_label" "$k8_label" \
    "$k9_label"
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

  printf '%s\n' 'コメントの本文' >"$work/sticky-body.md"

  answer='偽の gh を置けなかった'
  if place_program "$work/k1/bin/gh" <<<'exit 0'; then
    control_status="$(GITHUB_REPOSITORY=o/r PR_NUMBER=1 PATH="$work/k1/bin:$PATH" \
      cleanup_status_of "$sticky_comment_script" "$work/k1/control" "${sticky_comment_arguments[@]}")"
    answer="$(GITHUB_REPOSITORY=o/r PR_NUMBER=1 PATH="$work/k1/bin:$PATH" \
      interrupted_cleanup_answer_of "$sticky_comment_script" "$work/k1/interrupted" "${sticky_comment_arguments[@]}")"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1" "$answer" "$k1_label"

  answer='偽の cargo を置けなかった'
  if place_program "$work/k2/bin/cargo" <<<'exit 1'; then
    control_status="$(PATH="$work/k2/bin:$PATH" cleanup_status_of "$rust_checks_script" "$work/k2/control" fmt)"
    answer="$(PATH="$work/k2/bin:$PATH" interrupted_cleanup_answer_of "$rust_checks_script" "$work/k2/interrupted" fmt)"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1" "$answer" "$k2_label"

  answer='使い捨てのリポジトリを作れなかった'
  if place_commit_range_repo "$work/k3/repo" green; then
    control_status="$(in_commit_range_repo "$work/k3/repo" \
      cleanup_status_of "$red_commits_check_script" "$work/k3/control" HEAD~1 HEAD)"
    answer="$(in_commit_range_repo "$work/k3/repo" \
      interrupted_cleanup_answer_of "$red_commits_check_script" "$work/k3/interrupted" HEAD~1 HEAD)"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1" "$answer" "$k3_label"

  mkdir -p "$work/k4/home" "$work/k4/root/crates/domain"
  : >"$work/k4/root/crates/domain/clippy.toml"
  answer='偽の cargo-clippy を置けなかった'
  if place_program "$work/k4/cargo-home/bin/cargo-clippy" <<<'exit 1'; then
    control_status="$(CARGO_HOME="$work/k4/cargo-home" HOME="$work/k4/home" \
      cleanup_status_of "$spawn_check_script" "$work/k4/control" "$work/k4/root")"
    answer="$(CARGO_HOME="$work/k4/cargo-home" HOME="$work/k4/home" \
      interrupted_cleanup_answer_of "$spawn_check_script" "$work/k4/interrupted" "$work/k4/root")"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1" "$answer" "$k4_label"

  control_status='対照の使い捨てのリポジトリを作れなかった'
  if place_commit_range_repo "$work/k5/control-repo" red 'TDD: red'; then
    control_status='偽の git を置けなかった'
    if control_git_prefix="$(worktree_remove_failing_git_path_prefix_of "$work/k5/control-git" 割り込まない)"; then
      control_status="$(PATH="$control_git_prefix$PATH" in_commit_range_repo "$work/k5/control-repo" \
        cleanup_status_of "$red_commits_check_script" "$work/k5/control" HEAD~1 HEAD)"
    fi
  fi
  answer='使い捨てのリポジトリを作れなかった'
  if place_commit_range_repo "$work/k5/interrupted-repo" red 'TDD: red'; then
    answer='偽の git を置けなかった'
    if interrupting_git_prefix="$(worktree_remove_failing_git_path_prefix_of "$work/k5/interrupting-git" 割り込む)"; then
      answer="$(PATH="$interrupting_git_prefix$PATH" in_commit_range_repo "$work/k5/interrupted-repo" \
        answer_with_worktree_count_of interrupted_cleanup_answer_of "$red_commits_check_script" "$work/k5/interrupted" HEAD~1 HEAD)"
    fi
  fi
  if [ ! -e "$work/k5/interrupting-git/worktree-remove-interrupted" ]; then
    answer="worktree remove に割り込めなかった($answer)"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1 作業ツリー=1" "$answer" "$k5_label"

  answer='SIGINT を待つ偽の gh を置けなかった'
  if place_interrupt_waiting_program "$work/k6/bin/gh" "$work/k6/interrupted"; then
    answer="$(GITHUB_REPOSITORY=o/r PR_NUMBER=1 PATH="$work/k6/bin:$PATH" \
      first_interrupt_answer_of "$sticky_comment_script" "$work/k6/interrupted" "${sticky_comment_arguments[@]}")"
  fi
  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" "$answer" "$k6_label"

  answer='SIGINT を待つ偽の cargo を置けなかった'
  if place_interrupt_waiting_program "$work/k7/bin/cargo" "$work/k7/interrupted"; then
    answer="$(PATH="$work/k7/bin:$PATH" first_interrupt_answer_of "$rust_checks_script" "$work/k7/interrupted" fmt)"
  fi
  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" "$answer" "$k7_label"

  answer='SIGINT を待つ偽の pre-push を置けなかった'
  if place_interrupt_waiting_program "$work/k8/repo/harness/githooks/pre-push" "$work/k8/interrupted"; then
    answer='使い捨てのリポジトリを作れなかった'
    if place_commit_range_repo "$work/k8/repo" red 'TDD: red'; then
      answer="$(in_commit_range_repo "$work/k8/repo" answer_with_worktree_count_of \
        first_interrupt_answer_of "$red_commits_check_script" "$work/k8/interrupted" HEAD~1 HEAD)"
    fi
  fi
  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ 作業ツリー=1" "$answer" "$k8_label"

  mkdir -p "$work/k9/home" "$work/k9/root/crates/domain"
  : >"$work/k9/root/crates/domain/clippy.toml"
  answer='SIGINT を待つ偽の cargo-clippy を置けなかった'
  if place_interrupt_waiting_program "$work/k9/cargo-home/bin/cargo-clippy" "$work/k9/interrupted"; then
    answer="$(CARGO_HOME="$work/k9/cargo-home" HOME="$work/k9/home" \
      first_interrupt_answer_of "$spawn_check_script" "$work/k9/interrupted" "$work/k9/root")"
  fi
  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" "$answer" "$k9_label"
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
