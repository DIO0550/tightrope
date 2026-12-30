#!/usr/bin/env bash
#
# ジョブの上限(`timeout-minutes`)を、ci-trace.yml の冒頭の決め方と照らす。決め方で出した値が置いた値を上回るジョブ・上限で
# 切られたジョブ・照らせないジョブを行にして出し、run のコミットに結び付く PR へ sticky コメントで知らせる。
#
# 使い方:
#   bash .github/scripts/check-timeout-minutes.sh <jobs の JSON> <ワークフローのファイル>
#   bash .github/scripts/check-timeout-minutes.sh --to-output <run の id> <ワークフローのファイル>
#   bash .github/scripts/check-timeout-minutes.sh --comment <照合の出力>
#   bash .github/scripts/check-timeout-minutes.sh --recent-runs <ワークフローのファイル> <件数>
#   bash .github/scripts/check-timeout-minutes.sh --check-workflows [<根>]
#
# 形ごとの働き
# - 照合(引数が 2 つ): <jobs の JSON>(jobs の API が返すジョブの配列)のジョブを、<ワークフローのファイル>(根からのパス。根は
#   このスクリプトの置き場から見た `../..`)の値と照らし、行を標準出力へ出す。書き込みはしない
# - `--to-output`: <run の id> の jobs を引いて照合と同じく照らし、行を標準出力へ出し、GITHUB_OUTPUT に `rows=<行の base64>` と
#   `judged=true` を書き足す(行が無ければ `rows=` は空)。jobs を引けない・読めなければ、GITHUB_OUTPUT に何も書かずに 1
# - `--comment`: <照合の出力>(照合が標準出力へ出した行のファイル)を読み、run のコミットに結び付く PR へ知らせる(下の「知らせ方」)
# - `--recent-runs`: <ワークフローのファイル> の直近の終わった run を <件数>(正の整数)件引き、run ごとに jobs を引いて、その run の
#   conclusion で照合と同じく照らす。行の詳細の後ろに `(run: <run の URL>)` を付ける。書き込みはしない
# - `--check-workflows`: <根>(既定はこのスクリプトの置き場から見た根)のワークフローが照らせる形かを見る(下の「行が揃っているか」)。
#   `gh`・jq を呼ばない
#
# 環境変数
#   GITHUB_REPOSITORY           `owner/repo`(照合・`--to-output`・`--comment`・`--recent-runs` で必須)
#   RUN_CONCLUSION              照らす run の conclusion(照合・`--to-output`・`--comment` で必須)
#   RUN_URL                     照らす run の URL(任意。知らせる本文と Step Summary の見出しに出す)
#   GITHUB_OUTPUT               `--to-output` で必須。output を書き足すファイル
#   HEAD_SHA                    run のコミット(`--comment` で必須。40 桁の 16 進)
#   HEAD_REPOSITORY             run のコミットのリポジトリ(`--comment` で必須。`owner/repo` の形)
#   RUN_EVENT                   run を起こした event(`--comment` で必須)
#   WORKFLOW_ID                 照らす run のワークフローの id(`--comment` で必須。数字。sticky コメントの marker に入れる)
#   TIMEOUT_MINUTES_RETRY_WAIT  問い合わせの n 回目の失敗の後に n × この秒数だけ待つ(既定 2)
#   GITHUB_STEP_SUMMARY         あれば、知らせる行と、PR に知らせられなかった理由を書き足す
#   GH_TOKEN                    `gh` が使う。ここでは検査しない
#
# 終了コード:
#   0 = 知らせる行が無い / `--to-output` で output を書いた / `--comment` で結び付くすべての PR へ書いた・書くものが無かった /
#       `--check-workflows` で揃っている
#   1 = 知らせる行がある(照合・`--recent-runs`)/ jobs の JSON を配列として読めない / `--to-output` で jobs を 3 回とも引けない・
#       output を書けない / `--recent-runs` で run の一覧を 3 回とも引けない・読めない / `--comment` で照合の出力の行を読めない・
#       結び付く PR が無い(行があるとき)・PR を 3 回とも引けない・コメントが 3 回とも失敗した / `--check-workflows` で揃っていない
#   2 = 使い方・環境変数の誤り(`--comment` の照合の出力が読めるファイルでないときを含む)・既定のシェルオプションへ戻せない(どれも
#       `gh` を呼ぶ前)/ `--check-workflows` で <根> に ci-trace.yml が無い・`workflows:` の名前を読めない・ワークフローを読めない
#   127 = このスクリプトの置き場のディレクトリへ入れない・読み込む `harness/githooks/lib/inherited-shell-state.sh` か `lib/usage.sh` を
#         読み込めない(`gh` を呼ぶ前)
#   `--comment` で `upsert-sticky-comment.sh` が 2・3・127 で終わったときは、その値で終わる
#
# 照合の行は `<種類><TAB><ジョブ名><TAB><詳細>` で、ジョブの並び順に出す。ジョブ名は、タブ・改行・CR・`\` を jq の `@tsv` の形で
# エスケープしたもの。種類は次の 4 つ
# - 上回る: RUN_CONCLUSION が success の run の、conclusion が success のジョブで、所要(completed_at - started_at の秒。所要の
#   見積もりがあれば大きいほう)を d、設計上の待ちを W 秒、置いた値を L 分として、決め方の値 ceil((1.5 × d + W) / 300) × 5 分が
#   L を上回るもの(整数だけで 3 × d + 2 × W > 600 × floor(L / 5) と書ける)
# - 切られた: conclusion が cancelled のジョブ(run の conclusion を問わない)のうち、ワークフローのファイルにある名前のもので、注釈
#   (check-runs/<ジョブの id>/annotations。ページを送ってすべて読む)に `The job has exceeded the maximum execution time` で始まる
#   文があるもの。ファイルに無い名前の取り消されたジョブは、注釈を引かない。ある名前でも、引くのはファイルのその名前のジョブの数まで
#   (ジョブの並びの先から)で、超えた分はその名前の照らせないの行 1 つにまとめる(問い合わせの数と待ちを、main の yml のジョブの数で
#   抑える)
# - 注釈を読めない: 上の注釈の問い合わせが 3 回とも失敗したか、答えを読めないか、ジョブの id が数字でないもの
# - 照らせない: 上回るを照らすジョブで、ワークフローのファイルから値を読めないもの(詳細に理由)・上の注釈を引かなかった取り消された
#   ジョブの名前(詳細に数)。`--recent-runs` で jobs を 3 回とも引けない・読めない run は、ジョブ名を `-` にしたこの行 1 つ
# ほかの conclusion のジョブは照らさない。jobs の API は既定で最新の attempt のジョブだけを返し、再実行でその attempt に走り直さな
# かったジョブは、前の attempt と同じ時刻を持って並ぶ。started_at か completed_at の無いジョブは、その形の外に備えて照らさない
#
# ワークフローのファイルの読み方(awk で行として読む。YAML の読み手は使わない)
# - 照合・`--to-output`・`--recent-runs` では、パスが `.github/workflows/<英数字・.・_・->.yml`(`.yaml`)の形でない・シンボリック
#   リンクでない通常のファイルでなければ読まず、照らすジョブをすべて照らせないにする(`--recent-runs` では、パスがその形でなければ
#   使い方の誤り)
# - 列 0 の `jobs:` の下の 2 字下げの `<id>:` をジョブとし(列 0 のコメントでない行で `jobs:` を出る)、その中の 4 字下げの行のうち、
#   `name:`(引用符の無い値か、`'…'`・`"…"` で囲んだだけの値。無ければ id。引用符の無い値の ` #` から後ろは除く)・
#   `timeout-minutes:`(`^[0-9]+$` の値だけを整数と読む)・行全体が `# 設計上の待ち: <整数> 秒` の行・行全体が
#   `# 所要の見積もり: <整数> 秒` の行・`strategy:`・`uses:` を読む。ほかの行は見ない
#
# 漏れの倒れる向き
# - 読めない形は知らせる側に倒す。待ちの行が無いジョブを 0 と読まず、同じ名前のジョブと、2 行以上の待ち・見積もりも照らせないにする
# - 照合が見ない形(`--check-workflows` が照らせない書き方として落とす): `name:` の行末のコメント・`strategy:`(matrix でジョブ名が
#   変わる)・`uses:`(呼んだ先のジョブ名が付く)
# - どちらも見ない形: 同じジョブの 2 つ目の `timeout-minutes:`(最初の値を読む)・引用符の中のエスケープ・YAML の別名と併合・
#   式で決めるジョブの名前(式の綴りのまま比べる)
#
# 問い合わせ(GET だけ)は 3 回まで、n 回目の失敗の後に n × TIMEOUT_MINUTES_RETRY_WAIT 秒待ってやり直す。
#
# 知らせ方(`--comment`)
# - 照合の行があれば、`commits/<HEAD_SHA>/pulls` を引き、結び付く PR ごとに知らせる本文を `upsert-sticky-comment.sh` の
#   `--if-missing post` で貼る(marker は `<!-- sticky-comment: timeout-minutes <WORKFLOW_ID> -->`)。結び付く PR が無い・引けなければ、
#   Step Summary と `::error::` に書いて 1
# - 行が無く RUN_CONCLUSION が success なら、PR を引き、結び付く PR ごとに解消の文を `--if-missing skip` で渡す(marker のコメントが
#   あれば差し替え、無ければ貼らない)。結び付く PR が無ければ 0、引けなければ `::error::` に書いて 1
# - 行が無く RUN_CONCLUSION が success でなければ、PR を引かずに 0(成功しなかった run は所要で照らしていないので、前の上回るを
#   解消と言えない)
# - 結び付く PR: RUN_EVENT が pull_request なら `head.sha` が HEAD_SHA で `head.repo.full_name` が HEAD_REPOSITORY のもの、ほかの
#   event なら `merge_commit_sha` が HEAD_SHA のもの。PR の番号はこの答えからだけ取る
# - 本文と Step Summary のジョブ名は、エスケープを戻してから `` ` ``・`|`・制御文字を除いて 100 字に切り、コード表記で出す。
#   詳細からも制御文字を除き、Step Summary では `|` も除く。行は 20 件までにし、残りは件数だけを出す
# - 本文は `upsert-sticky-comment.sh` へプロセス置換で渡す(そちらが起動時に 1 度だけ読む)。このスクリプトは mktemp を使わない
#
# 行が揃っているか(`--check-workflows`)。違反を `<ファイル>: <ジョブの名前>: <理由>`・`<ファイル>: jobs: <理由>`・
# `ci-trace.yml: workflows: <名前>: <理由>`・`ci-trace.yml: jobs.<id>: <理由>`・`ci-trace.yml: <キー>: <理由>` の行で並べ替えて出す
# (<ファイル> は `.github/workflows` からのパス)
# - `.github/workflows/ci-trace.yml` の `on.workflow_run.workflows` の名前(`    workflows:` の下の `      - <名前>` の行。間の
#   コメント行と空行は読み飛ばす)ごとに、`.github/workflows` の直下の `*.yml`・`*.yaml` のうち列 0 の `name:` がその名前のファイルが
#   ちょうど 1 つあるか
# - そのファイルと ci-trace.yml が上の読み方でジョブを 1 つ以上持ち、すべてのジョブが整数の `timeout-minutes:`・ちょうど 1 行の
#   設計上の待ち・高々 1 行の所要の見積もりを持ち、照らせない書き方を持たず、ファイルの中でジョブの名前が重ならないか
# - ci-trace.yml について: 値の行末のコメント(空白の後の `#` から)を除いて比べる。ワークフローの `permissions:` が `{}` か。
#   ジョブの `permissions:` が `{}`・`read-all` かスコープごとの形で、スコープの値が `read`・`none` か jobs.notify の
#   `pull-requests` の `write` か。
#   `actions/checkout` のステップの `with:` に `ref:` が無いか。`RUN_CONCLUSION:`・`HEAD_REPOSITORY:` の値が workflow_run の
#   conclusion・head_repository.full_name か(jobs.notify に無ければそれも出す)。jobs.notify の `if:` が `--to-output` のジョブの
#   `outputs.judged == 'true'` を見るか。`--to-output` の行と、ci-trace.yml を照らす `--recent-runs` の行がちょうど 1 つずつあり、
#   そのジョブの設計上の待ちが、問い合わせ 1 回のやり直しの待ちの最大(既定の TIMEOUT_MINUTES_RETRY_WAIT で 2 + 4 秒)に
#   問い合わせの数の最大を掛けたもの以上か。問い合わせの数は、`--to-output` で jobs 1 回 + 照らすワークフローのジョブの数の最大、
#   `--recent-runs` で一覧 1 回 + 件数 ×(1 + ci-trace.yml のジョブの数)
# - 見ない形: ci-trace.yml の行を、行の形でだけ読む(引用符や式で組んだ値・複数行に続けた `run:` の中の照合の行の形は見ない)

scripts_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 127
command . "$scripts_dir/../../harness/githooks/lib/inherited-shell-state.sh" || exit 127
reset_inherited_shell_state check-timeout-minutes || exit 2
set -uo pipefail
. "$scripts_dir/lib/usage.sh" || exit 127

max_attempts=3
default_retry_wait=2
listed_rows_limit=20
shown_name_length=100
limit_note_prefix='The job has exceeded the maximum execution time'
workflow_path_pattern='^\.github/workflows/[A-Za-z0-9._-]+\.ya?ml$'
default_root="$scripts_dir/../.."

# ワークフローのファイルのジョブを、1 行 `<id><TAB><名前><TAB><timeout の状態><TAB><timeout の値><TAB><待ちの行の数><TAB><待ち>
# <TAB><見積もりの行の数><TAB><見積もり><TAB><照らせない書き方>` で出す awk のプログラム。timeout の状態は `missing` / `integer` /
# `other`。照らせない書き方は `;` でつないだもの(無ければ空)。
workflow_jobs_program='
  function flush() {
    if (job == "") return
    if (name == "") name = job
    printf "%s\t%s\t%s\t%s\t%d\t%s\t%d\t%s\t%s\n", job, name, timeout_state, timeout, waits, wait, estimates, estimate, forms
    job = ""
  }
  function add_form(form) { forms = forms (forms == "" ? "" : ";") form }
  function value_after(key_pattern,   value) {
    value = $0
    sub(key_pattern, "", value)
    sub(/[ ]+$/, "", value)
    return value
  }
  function read_name(value) {
    if (value ~ /^\047[^\047]*\047$/ || value ~ /^"[^"]*"$/) return substr(value, 2, length(value) - 2)
    if (value ~ /^[\047"]/) { add_form("name: の行末のコメント"); return value }
    if (value ~ /[ ]#/) { add_form("name: の行末のコメント"); sub(/[ ]+#.*$/, "", value) }
    return value
  }
  /^jobs:[ ]*$/ { flush(); in_jobs = 1; next }
  /^[^ #]/ { flush(); in_jobs = 0; next }
  !in_jobs { next }
  /^  [A-Za-z_][A-Za-z0-9_-]*:[ ]*$/ {
    flush()
    job = $0; sub(/^  /, "", job); sub(/:[ ]*$/, "", job)
    name = ""; timeout_state = "missing"; timeout = ""; waits = 0; wait = ""; estimates = 0; estimate = ""; forms = ""
    next
  }
  job == "" { next }
  /^    name:/ { name = read_name(value_after("^    name:[ ]*")); next }
  /^    strategy:/ { add_form("strategy:"); next }
  /^    uses:/ { add_form("uses:"); next }
  /^    timeout-minutes:/ {
    if (timeout_state != "missing") next
    timeout = value_after("^    timeout-minutes:[ ]*")
    timeout_state = "other"
    if (timeout ~ /^[0-9]+$/) timeout_state = "integer"
    next
  }
  /^    # 設計上の待ち: [0-9]+ 秒$/ { waits++; wait = value_after("^    # 設計上の待ち: "); sub(/ 秒$/, "", wait); next }
  /^    # 所要の見積もり: [0-9]+ 秒$/ { estimates++; estimate = value_after("^    # 所要の見積もり: "); sub(/ 秒$/, "", estimate); next }
  END { flush() }
'

# 照らす行の詳細の綴りと判定を持つ jq のプログラム(`-n` で走らせ、最初の入力を読む。入力が無ければ error)。入力は jobs の配列、
# `$yml` はワークフローのジョブの配列(読めなければ null)、`$conclusion` は run の conclusion、`$suffix` は詳細の後ろに付けるもの。
# 出すのは `@tsv` の行で、`R<TAB><種類><TAB><名前><TAB><詳細>`(行)か `A<TAB><ジョブの id><TAB><名前><TAB><所要>`(注釈を引くジョブ)。
judge_program='
  def declared($name): if $yml == null then [] else [$yml[] | select(.name == $name)] end;
  def problem_of($name):
    if $yml == null then "ワークフローのファイルを読めない"
    else declared($name) as $matched
    | if ($matched | length) == 0 then "main の yml に無い(この PR で足した・名前を変えたジョブなら、マージの後に照らされる)"
      elif ($matched | length) > 1 then "main の yml に同じ名前のジョブが 2 つ以上ある"
      elif $matched[0].timeout_state == "missing" then "timeout-minutes が無い"
      elif $matched[0].timeout_state != "integer" then "timeout-minutes が整数でない"
      elif $matched[0].waits == 0 then "設計上の待ちの行が無い"
      elif $matched[0].waits > 1 then "設計上の待ちの行が 2 つ以上ある"
      elif $matched[0].estimates > 1 then "所要の見積もりの行が 2 つ以上ある"
      else null
      end
    end;
  def above_row($job; $seconds):
    declared($job.name)[0] as $declared
    | ($declared.timeout | tonumber) as $limit
    | ($declared.wait | tonumber) as $wait
    | (if $declared.estimates == 1 then ($declared.estimate | tonumber) else null end) as $estimate
    | ([$seconds, ($estimate // 0)] | max) as $duration
    | (3 * $duration + 2 * $wait) as $weighted
    | select($weighted > 600 * (($limit / 5) | floor))
    | ((($weighted + 599) / 600 | floor) * 5) as $derived
    | ["R", "上回る", $job.name,
       "所要 \($seconds) 秒・" + (if $estimate == null then "" else "見積もり \($estimate) 秒・" end)
       + "待ち \($wait) 秒で決め方の値は \($derived) 分、置いた値は \($limit) 分" + $suffix];
  def cancelled_named($name): select(.conclusion == "cancelled") | select(.name == $name);
  def cancellation_item($job; $rank; $total; $seconds):
    (declared($job.name) | length) as $limit
    | if $limit == 0 then empty
      elif $rank < $limit then ["A", ($job.id | tostring), $job.name, ($seconds | tostring)]
      elif $rank == $limit then
        ["R", "照らせない", $job.name,
         "取り消されたジョブが main の yml の同じ名前のジョブの数(\($limit))より多い(残りの \($total - $limit) 件は注釈を引かない)"
         + $suffix]
      else empty
      end;
  input
  | if type != "array" then error("jobs の JSON が配列でない") else . end
  | [.[] | select(.started_at != null and .completed_at != null)] as $timed
  | range(0; $timed | length) as $index
  | $timed[$index]
  | . as $job
  | ((.completed_at | fromdateiso8601) - (.started_at | fromdateiso8601)) as $seconds
  | if .conclusion == "cancelled" then
      ([$timed[0:$index][] | cancelled_named($job.name)] | length) as $rank
      | ([$timed[] | cancelled_named($job.name)] | length) as $total
      | cancellation_item($job; $rank; $total; $seconds)
    elif .conclusion == "success" and $conclusion == "success" then
      problem_of(.name) as $problem
      | if $problem != null then ["R", "照らせない", .name, $problem + $suffix] else above_row($job; $seconds) end
    else empty
    end
  | @tsv
'

# 照合の行(`@tsv` の形の TSV)を読む jq の定義。`rows` は行を `[種類, 名前, 詳細]` の配列に直し、形の違う行があれば error にする。
# `shown_name` はエスケープを戻してから `` ` ``・`|`・制御文字を除いて切った名前、`shown_detail` は制御文字を除いた詳細。
rows_definitions='
  def rows:
    split("\n") | map(select(length > 0) | split("\t"))
    | if all(.[]; length == 3 and (.[0] | IN("上回る", "切られた", "注釈を読めない", "照らせない"))) then .
      else error("照合の行の形でない行がある") end;
  def unescaped:
    gsub("\\\\(?<c>[tnr\\\\])"; if .c == "t" then "\t" elif .c == "n" then "\n" elif .c == "r" then "\r" else "\\" end);
  def shown_name: unescaped | gsub("[`|[:cntrl:]]"; "") | .[0:$name_length];
  def shown_detail: gsub("[[:cntrl:]]"; "");
'

retry_wait="${TIMEOUT_MINUTES_RETRY_WAIT:-$default_retry_wait}"

mode=judge
case "${1:-}" in
  --to-output) mode=to_output ;;
  --comment) mode=comment ;;
  --recent-runs) mode=recent ;;
  --check-workflows) mode=check ;;
  -*) usage ;;
esac
[ "$mode" = judge ] || shift
case "$mode" in
  judge | to_output | recent) [ $# -eq 2 ] || usage ;;
  comment) [ $# -eq 1 ] || usage ;;
  check) [ $# -le 1 ] || usage ;;
esac
[[ "$retry_wait" =~ ^[0-9]+$ ]] || usage

# `gh api` を GET で 3 回まで呼び、通った答えを出す。n 回目の失敗の後に n × retry_wait 秒待つ。
# $@ `gh api` への引数
# 戻り値: 3 回とも失敗すれば、何も出さずに 1
gh_get() {
  local attempt response
  for attempt in $(seq 1 "$max_attempts"); do
    if response="$(gh api "$@")"; then
      printf '%s\n' "$response"
      return 0
    fi
    echo "check-timeout-minutes: 問い合わせに失敗した(${attempt} 回目): $1" >&2
    [ "$attempt" -lt "$max_attempts" ] && sleep $((attempt * retry_wait))
  done
  return 1
}

# run の jobs を、ジョブの配列の JSON で出す。
# $1 run の id(数字)
# 戻り値: 3 回とも引けない・答えを読めなければ 1
jobs_json_of_run() {
  local jobs
  jobs="$(gh_get "repos/${GITHUB_REPOSITORY}/actions/runs/$1/jobs?per_page=100" --paginate --jq '.jobs[]')" || return 1
  jq -s '.' <<<"$jobs"
}

# 根 $1 の下のパス $2 のワークフローのジョブを、`workflow_jobs_program` の行で出す。
# 戻り値: パスが受け付ける形でない・シンボリックリンクでない通常のファイルでない・awk が失敗すれば 1
workflow_job_lines_of() {
  local file="$1/$2" readable=false
  [[ "$2" =~ $workflow_path_pattern ]] && [ -f "$file" ] && [ ! -L "$file" ] && readable=true
  [ "$readable" = true ] || return 1
  awk "$workflow_jobs_program" "$file"
}

# 根からのパス $1 のワークフローのジョブを JSON の配列で出す。読めなければ null を出す。
workflow_jobs_json_of() {
  local lines
  if ! lines="$(workflow_job_lines_of "$default_root" "$1")"; then
    echo null
    return 0
  fi
  jq -R -s '
    split("\n") | map(select(length > 0) | split("\t")
      | {id: .[0], name: .[1], timeout_state: .[2], timeout: .[3], waits: (.[4] | tonumber), wait: .[5],
         estimates: (.[6] | tonumber), estimate: .[7]})' <<<"$lines"
}

# 取り消されたジョブの注釈を引き、上限で切られたかを `切られた` / `無し` / `注釈を読めない` で出す。
# $1 ジョブの id
cancellation_of() {
  local annotations limited
  if ! [[ "$1" =~ ^[0-9]+$ ]]; then
    echo 注釈を読めない
    return 0
  fi
  if ! annotations="$(gh_get "repos/${GITHUB_REPOSITORY}/check-runs/$1/annotations?per_page=100" --paginate --jq '.[]')"; then
    echo 注釈を読めない
    return 0
  fi
  if ! limited="$(jq -s --arg prefix "$limit_note_prefix" 'any(.[]; (.message // "") | startswith($prefix))' <<<"$annotations")"; then
    echo 注釈を読めない
    return 0
  fi
  if [ "$limited" = true ]; then
    echo 切られた
    return 0
  fi
  echo 無し
}

# jobs の JSON を照らし、照合の行を出す。
# $1 jobs の JSON(ジョブの配列)
# $2 ワークフローのジョブの JSON(`workflow_jobs_json_of`)
# $3 run の conclusion
# $4 詳細の後ろに付けるもの
# 戻り値: jobs の JSON を読めなければ、理由を標準エラーへ出して 1
rows_of_jobs() {
  local items line tag id name rest seconds cancellation
  if ! items="$(jq -n -r --argjson yml "$2" --arg conclusion "$3" --arg suffix "$4" "$judge_program" <<<"$1")"; then
    echo "check-timeout-minutes: jobs の JSON をジョブの配列として読めない" >&2
    return 1
  fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    tag="${line%%$'\t'*}"
    rest="${line#*$'\t'}"
    if [ "$tag" = R ]; then
      printf '%s\n' "$rest"
      continue
    fi
    id="${rest%%$'\t'*}"
    rest="${rest#*$'\t'}"
    name="${rest%%$'\t'*}"
    seconds="${rest#*$'\t'}"
    cancellation="$(cancellation_of "$id")"
    case "$cancellation" in
      切られた) printf '切られた\t%s\t所要 %s 秒で上限で切られた%s\n' "$name" "$seconds" "$4" ;;
      注釈を読めない) printf '注釈を読めない\t%s\t取り消されたジョブの注釈を読めない%s\n' "$name" "$4" ;;
    esac
  done <<<"$items"
}

# 照合の行を Step Summary に書き足す(GITHUB_STEP_SUMMARY が無ければ何もしない)。
# $1 見出しの後ろに続ける文
# $2 照合の行
append_summary() {
  [ -n "${GITHUB_STEP_SUMMARY:-}" ] || return 0
  jq -r -R -s --arg heading "$1" --arg url "${RUN_URL:-}" --argjson limit "$listed_rows_limit" \
    --argjson name_length "$shown_name_length" "$rows_definitions"'
    rows as $rows
    | "## ジョブの上限の照合" + (if $url == "" then "" else "(\($url))" end), "", $heading, "",
      "| 種類 | ジョブ | 詳細 |", "| --- | --- | --- |",
      ($rows[0:$limit][] | "| \(.[0]) | `\(.[1] | shown_name)` | \(.[2] | shown_detail | gsub("[|]"; "")) |"),
      (if ($rows | length) > $limit then "", "ほか \(($rows | length) - $limit) 件" else empty end), ""
  ' <<<"$2" >>"$GITHUB_STEP_SUMMARY" || echo "check-timeout-minutes: Step Summary に書けなかった" >&2
}

summary_heading='ci-trace.yml の冒頭の決め方と食い違うジョブがある。'

# 照合の行を標準出力へ出し、行があれば Step Summary に書き足して 1、無ければ 0 で終わる。
# $1 照合の行
finish_with_rows() {
  [ -n "$1" ] || exit 0
  printf '%s\n' "$1"
  append_summary "$summary_heading" "$1"
  exit 1
}

judge_mode() {
  local rows
  [ -n "${GITHUB_REPOSITORY:-}" ] || usage
  [ -n "${RUN_CONCLUSION:-}" ] || usage
  rows="$(rows_of_jobs "$(cat -- "$1" 2>/dev/null)" "$(workflow_jobs_json_of "$2")" "$RUN_CONCLUSION" "")" || exit 1
  finish_with_rows "$rows"
}

to_output_mode() {
  local run_id="$1" path="$2" jobs rows encoded
  [[ "$run_id" =~ ^[0-9]+$ ]] || usage
  [ -n "${GITHUB_REPOSITORY:-}" ] || usage
  [ -n "${RUN_CONCLUSION:-}" ] || usage
  [ -n "${GITHUB_OUTPUT:-}" ] || usage
  if ! jobs="$(jobs_json_of_run "$run_id")"; then
    echo "check-timeout-minutes: run ${run_id} の jobs を引けない・読めない。output は書かない" >&2
    exit 1
  fi
  rows="$(rows_of_jobs "$jobs" "$(workflow_jobs_json_of "$path")" "$RUN_CONCLUSION" "")" || exit 1
  encoded=""
  if [ -n "$rows" ]; then
    encoded="$(printf '%s\n' "$rows" | base64 | tr -d '\n')" || exit 1
  fi
  if ! printf 'rows=%s\njudged=true\n' "$encoded" >>"$GITHUB_OUTPUT"; then
    echo "check-timeout-minutes: GITHUB_OUTPUT に書けない" >&2
    exit 1
  fi
  [ -n "$rows" ] || exit 0
  printf '%s\n' "$rows"
  append_summary "$summary_heading" "$rows"
  exit 0
}

# run の jobs を引いて照らし、照合の行を出す。
# $1 run の id
# $2 ワークフローのジョブの JSON
# $3 run の conclusion
# $4 詳細の後ろに付けるもの
# 戻り値: id が数字でない・jobs を 3 回とも引けない・読めなければ 1
rows_of_run() {
  local jobs
  [[ "$1" =~ ^[0-9]+$ ]] || return 1
  jobs="$(jobs_json_of_run "$1")" || return 1
  rows_of_jobs "$jobs" "$2" "$3" "$4"
}

recent_mode() {
  local path="$1" count="$2" yml_jobs runs run_lines line id conclusion url run_rows rows=""
  [[ "$path" =~ $workflow_path_pattern ]] || usage
  [[ "$count" =~ ^[1-9][0-9]*$ ]] || usage
  [ -n "${GITHUB_REPOSITORY:-}" ] || usage
  yml_jobs="$(workflow_jobs_json_of "$path")"
  if ! runs="$(gh_get "repos/${GITHUB_REPOSITORY}/actions/workflows/${path##*/}/runs?status=completed&per_page=${count}")"; then
    echo "check-timeout-minutes: ${path##*/} の run の一覧を 3 回とも引けなかった" >&2
    exit 1
  fi
  if ! run_lines="$(jq -r --argjson count "$count" \
    '.workflow_runs[0:$count][] | [(.id | tostring), (.conclusion // ""), (.html_url // "")] | @tsv' <<<"$runs")"; then
    echo "check-timeout-minutes: ${path##*/} の run の一覧を読めなかった" >&2
    exit 1
  fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    id="${line%%$'\t'*}"
    url="${line##*$'\t'}"
    conclusion="${line#*$'\t'}"
    conclusion="${conclusion%%$'\t'*}"
    run_rows="$(rows_of_run "$id" "$yml_jobs" "$conclusion" "(run: ${url})")" ||
      run_rows="$(printf '照らせない\t-\tjobs を読めない(run: %s)' "$url")"
    [ -z "$run_rows" ] || rows+="$run_rows"$'\n'
  done <<<"$run_lines"
  finish_with_rows "${rows%$'\n'}"
}

# 結び付く PR の番号を 1 行に 1 つ出す。
# 戻り値: PR を 3 回とも引けない・答えを読めなければ 1
linked_pull_requests() {
  local pulls
  pulls="$(gh_get "repos/${GITHUB_REPOSITORY}/commits/${HEAD_SHA}/pulls?per_page=100")" || return 1
  jq -r --arg event "$RUN_EVENT" --arg sha "$HEAD_SHA" --arg head_repository "$HEAD_REPOSITORY" '
    .[]
    | select(if $event == "pull_request" then .head.sha == $sha and .head.repo.full_name == $head_repository
             else .merge_commit_sha == $sha end)
    | .number | select(type == "number") | tostring' <<<"$pulls"
}

# 照合の行から、PR に貼る知らせの本文を出す。
# $1 照合の行
notice_body_of() {
  jq -r -R -s --arg url "${RUN_URL:-}" --argjson limit "$listed_rows_limit" --argjson name_length "$shown_name_length" \
    "$rows_definitions"'
    rows as $rows
    | ($rows | map(.[0])) as $kinds
    | "CI の上限の照合" + (if $url == "" then "" else "(\($url))" end) + "で、ci-trace.yml の冒頭の決め方と食い違うジョブがある。",
      "",
      ($rows[0:$limit][] | "- \(.[0]) `\(.[1] | shown_name)`: \(.[2] | shown_detail)"),
      (if ($rows | length) > $limit then "- ほか \(($rows | length) - $limit) 件" else empty end),
      "",
      (if $kinds | index("上回る") then "ci-trace.yml の冒頭の決め方で上限を出し直す。置いた値は main の yml の値で、この PR で上限を直しているならマージの後は当たらない。" else empty end),
      (if $kinds | index("切られた") then "ci-trace.yml の冒頭「切られたら」の順で扱う。" else empty end),
      (if $kinds | index("照らせない") then "yml の書き方を ci-trace.yml の冒頭の決め方に合わせる。" else empty end),
      (if $kinds | index("注釈を読めない") then "ci-trace.yml の照合のジョブの権限(checks: read)を確かめる。" else empty end)
  ' <<<"$1"
}

# PR に知らせられなかったことを `::error::` と Step Summary に書き、1 で終わる。
# $1 理由
# $2 照合の行
exit_unnotified() {
  echo "::error::check-timeout-minutes: $1"
  [ -z "$2" ] || append_summary "$1。" "$2"
  exit 1
}

comment_mode() {
  local rows_file="$1" rows row_count numbers number body if_missing status failed=false nothing_to_resolve=false readable_rows=false
  [ -n "${GITHUB_REPOSITORY:-}" ] || usage
  [ -n "${RUN_CONCLUSION:-}" ] || usage
  [ -n "${RUN_EVENT:-}" ] || usage
  [[ "${HEAD_SHA:-}" =~ ^[0-9a-f]{40}$ ]] || usage
  [[ "${HEAD_REPOSITORY:-}" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || usage
  [[ "${WORKFLOW_ID:-}" =~ ^[0-9]+$ ]] || usage
  [ -f "$rows_file" ] && [ -r "$rows_file" ] && readable_rows=true
  [ "$readable_rows" = true ] || usage
  rows="$(cat -- "$rows_file")"
  if ! row_count="$(jq -R -s --argjson name_length "$shown_name_length" "$rows_definitions"'rows | length' <<<"$rows")"; then
    echo "check-timeout-minutes: $rows_file を照合の行として読めない" >&2
    exit 1
  fi
  [ "$row_count" -eq 0 ] && [ "$RUN_CONCLUSION" != success ] && nothing_to_resolve=true
  [ "$nothing_to_resolve" = false ] || exit 0

  numbers="$(linked_pull_requests)" || exit_unnotified "${HEAD_SHA} に結び付く PR を引けなかった" "$rows"
  if [ -z "$numbers" ]; then
    [ "$row_count" -eq 0 ] && exit 0
    exit_unnotified "${HEAD_SHA} に結び付く PR が無い" "$rows"
  fi

  if [ "$row_count" -eq 0 ]; then
    body="直近の run$([ -z "${RUN_URL:-}" ] || printf '(%s)' "$RUN_URL")では、上限と食い違うジョブは無い。"
    if_missing=skip
  else
    body="$(notice_body_of "$rows")"
    if_missing=post
  fi
  while IFS= read -r number; do
    status=0
    PR_NUMBER="$number" bash "$scripts_dir/upsert-sticky-comment.sh" \
      --marker "<!-- sticky-comment: timeout-minutes ${WORKFLOW_ID} -->" \
      --body-file <(printf '%s' "$body") --if-missing "$if_missing" </dev/null || status=$?
    case "$status" in
      0) ;;
      1) failed=true; echo "::error::check-timeout-minutes: #${number} にコメントできなかった(3 回とも失敗)" ;;
      *) exit "$status" ;;
    esac
  done <<<"$numbers"
  [ "$failed" = false ] || exit 1
  exit 0
}

# `--check-workflows` の違反の行を出す awk のプログラム。入力は `workflow_jobs_program` の行、`file` は報告に出すファイルの名前。
check_jobs_program='
  BEGIN { FS = "\t" }
  {
    seen[$2]++
    if ($3 == "missing") print file ": " $2 ": timeout-minutes が無い"
    else if ($3 != "integer") print file ": " $2 ": timeout-minutes が整数でない"
    if ($5 == 0) print file ": " $2 ": 設計上の待ちの行が無い"
    else if ($5 > 1) print file ": " $2 ": 設計上の待ちの行が 2 つ以上ある"
    if ($7 > 1) print file ": " $2 ": 所要の見積もりの行が 2 つ以上ある"
    count = split($9, forms, ";")
    for (i = 1; i <= count; i++) print file ": " $2 ": 照らせない書き方(" forms[i] ")"
  }
  END { for (name in seen) if (seen[name] > 1) print file ": " name ": 同じ名前のジョブが 2 つ以上ある" }
'

# ci-trace.yml の権限・checkout・env・notify の条件・照合の行と待ちを照らし、違反の行を出す awk のプログラム。`per_query` は
# 問い合わせ 1 回のやり直しの待ちの最大、`target_jobs` は照らすワークフローのジョブの数の最大、`trace_jobs` は ci-trace.yml の
# ジョブの数。
ci_trace_program='
  function label(id) { return "ci-trace.yml: jobs." id ": " }
  function value_after(key_pattern,   value) {
    value = $0
    sub(key_pattern, "", value)
    sub(/[ ]+#.*$/, "", value)
    sub(/[ ]+$/, "", value)
    return value
  }
  function check_inline_permissions(value,   read_only) {
    read_only = value == "" || value == "{}" || value == "read-all"
    if (read_only) return
    if (value ~ /write/) {
      print label(job) "permissions に write を渡している(書き込みは jobs.notify の pull-requests だけ)"
      return
    }
    print label(job) "permissions の値 " value " を照らせない({}・read-all かスコープごとに書く)"
  }
  function check_scope(scope, value,   read_or_none, allowed_write) {
    read_or_none = value == "read" || value == "none"
    if (read_or_none) return
    allowed_write = job == "notify" && scope == "pull-requests" && value == "write"
    if (allowed_write) return
    if (value == "write") {
      print label(job) scope " に write を渡している(書き込みは jobs.notify の pull-requests だけ)"
      return
    }
    print label(job) scope " の値 " value " を照らせない(read・none のほかは jobs.notify の pull-requests の write だけ)"
  }
  function close_step() {
    checkout_with_ref = step_is_checkout && step_has_ref
    if (checkout_with_ref) print label(job) "checkout に ref を渡している"
    step_is_checkout = 0; step_has_ref = 0
  }
  function check_wait(id, need, kind) {
    if (!(id in wait_of)) return
    if (wait_of[id] < need) print label(id) "設計上の待ち " wait_of[id] " 秒が、" kind "の問い合わせのやり直しの待ち " need " 秒より短い"
  }
  function check_env(key, expected,   value) {
    value = value_after("^[ ]+" key ":[ ]*")
    if (value != expected) print label(job) key " が " expected " でない"
    if (job == "notify") notify_has[key] = 1
  }
  /^permissions:/ {
    workflow_permissions = value_after("^permissions:[ ]*")
    if (workflow_permissions == "") workflow_permissions = "(ブロック)"
    next
  }
  /^jobs:[ ]*$/ { in_jobs = 1; next }
  /^[^ #]/ { in_jobs = 0; next }
  !in_jobs { next }
  /^  [A-Za-z_][A-Za-z0-9_-]*:[ ]*$/ {
    close_step()
    job = $0; sub(/^  /, "", job); sub(/:[ ]*$/, "", job)
    jobs_seen[job] = 1; in_permissions = 0
    next
  }
  job == "" { next }
  /^    # 設計上の待ち: [0-9]+ 秒$/ { value = value_after("^    # 設計上の待ち: "); sub(/ 秒$/, "", value); wait_of[job] = value + 0; next }
  /^[ ]*#/ { next }
  /^    [A-Za-z_-]+:/ {
    close_step()
    in_permissions = $0 ~ /^    permissions:/
    if (in_permissions) check_inline_permissions(value_after("^    permissions:[ ]*"))
    notify_condition = $0 ~ /^    if:/ && job == "notify"
    if (notify_condition) notify_if = $0
  }
  in_permissions && /^      [A-Za-z_-]+:/ {
    scope = $0; sub(/^      /, "", scope); sub(/:.*$/, "", scope)
    value = value_after("^      [A-Za-z_-]+:[ ]*")
    check_scope(scope, value)
    next
  }
  /^      - / { close_step() }
  /^      (- |  )uses:[ ]*actions\/checkout@/ { step_is_checkout = 1 }
  /^          ref:/ { step_has_ref = 1 }
  /^[ ]+RUN_CONCLUSION:/ { check_env("RUN_CONCLUSION", "${{ github.event.workflow_run.conclusion }}") }
  /^[ ]+HEAD_REPOSITORY:/ { check_env("HEAD_REPOSITORY", "${{ github.event.workflow_run.head_repository.full_name }}") }
  /check-timeout-minutes\.sh --to-output / { to_output_lines++; to_output_job = job }
  /check-timeout-minutes\.sh --recent-runs \.github\/workflows\/ci-trace\.yml [1-9][0-9]*[ ]*$/ {
    recent_lines++; recent_job = job
    recent_count = $0; sub(/^.*--recent-runs \.github\/workflows\/ci-trace\.yml /, "", recent_count); sub(/[ ]+$/, "", recent_count)
  }
  END {
    close_step()
    if (workflow_permissions != "{}") print "ci-trace.yml: permissions: ワークフローの permissions が {} でない"
    if (to_output_lines != 1) print "ci-trace.yml: --to-output: 照合の行がちょうど 1 つでない"
    else check_wait(to_output_job, per_query * (1 + target_jobs), "--to-output ")
    if (recent_lines != 1) print "ci-trace.yml: --recent-runs: ci-trace.yml を照らす行がちょうど 1 つでない"
    else check_wait(recent_job, per_query * (1 + recent_count * (1 + trace_jobs)), "--recent-runs ")
    if (!("notify" in jobs_seen)) { print "ci-trace.yml: jobs.notify: ジョブが無い"; exit }
    judged = "needs." to_output_job ".outputs.judged == \047true\047"
    unguarded = to_output_lines == 1 && index(notify_if, judged) == 0
    if (unguarded) print label("notify") "if が " judged " を見ない"
    if (!("RUN_CONCLUSION" in notify_has)) print label("notify") "env に RUN_CONCLUSION が無い"
    if (!("HEAD_REPOSITORY" in notify_has)) print label("notify") "env に HEAD_REPOSITORY が無い"
  }
'

# ワークフローのファイル $1 の列 0 の `name:` の値を出す(無ければ何も出さない)。
workflow_name_of() {
  awk '
    /^name:/ {
      value = $0; sub(/^name:[ ]*/, "", value); sub(/[ ]+$/, "", value)
      if (value ~ /^\047[^\047]*\047$/ || value ~ /^"[^"]*"$/) value = substr(value, 2, length(value) - 2)
      print value
      exit
    }' "$1"
}

# `--check-workflows` で検査できない理由を標準エラーへ出し、2 で終わる。
exit_unchecked() {
  echo "check-timeout-minutes: $1" >&2
  exit 2
}

check_mode() {
  local root="${1:-$default_root}" directory trace targets target file name matched checked=() violations="" lines
  local job_count target_jobs=0 trace_jobs=0 per_query
  directory="$root/.github/workflows"
  trace="$directory/ci-trace.yml"
  [ -f "$trace" ] || exit_unchecked "$trace が無い"
  targets="$(awk '
    /^    workflows:[ ]*$/ && !listed { in_list = 1; listed = 1; next }
    in_list && /^[ ]*(#.*)?$/ { next }
    in_list && /^      - / { value = $0; sub(/^      - /, "", value); sub(/[ ]+$/, "", value); print value; next }
    { in_list = 0 }' "$trace")" || exit_unchecked "$trace を読めない"
  [ -n "$targets" ] || exit_unchecked "$trace の workflows: の名前を読めない"
  while IFS= read -r target; do
    matched=()
    for file in "$directory"/*.yml "$directory"/*.yaml; do
      [ -f "$file" ] || continue
      name="$(workflow_name_of "$file")" || exit_unchecked "$file を読めない"
      [ "$name" = "$target" ] && matched+=("$file")
    done
    case "${#matched[@]}" in
      0) violations+="ci-trace.yml: workflows: ${target}: その名前のワークフローが無い"$'\n' ;;
      1) checked+=("${matched[0]}") ;;
      *) violations+="ci-trace.yml: workflows: ${target}: その名前のワークフローが 2 つ以上ある"$'\n' ;;
    esac
  done <<<"$targets"
  checked+=("$trace")
  while IFS= read -r file; do
    lines="$(awk "$workflow_jobs_program" "$file")" || exit_unchecked "$file を読めない"
    if [ -z "$lines" ]; then
      violations+="${file#"$directory"/}: jobs: ジョブを読めない"$'\n'
      continue
    fi
    job_count="$(printf '%s\n' "$lines" | awk 'END { print NR }')"
    if [ "$file" = "$trace" ]; then
      trace_jobs="$job_count"
    elif [ "$job_count" -gt "$target_jobs" ]; then
      target_jobs="$job_count"
    fi
    violations+="$(awk -v file="${file#"$directory"/}" "$check_jobs_program" <<<"$lines")" || exit_unchecked "$file を照らせない"
    violations+=$'\n'
  done < <(printf '%s\n' "${checked[@]}" | LC_ALL=C sort -u)
  per_query=$((default_retry_wait * (max_attempts - 1) * max_attempts / 2))
  violations+="$(awk -v per_query="$per_query" -v target_jobs="$target_jobs" -v trace_jobs="$trace_jobs" \
    "$ci_trace_program" "$trace")" || exit_unchecked "$trace を照らせない"
  violations="$(printf '%s\n' "$violations" | LC_ALL=C sort | awk 'NF')"
  [ -n "$violations" ] || exit 0
  printf '%s\n' "$violations"
  exit 1
}

case "$mode" in
  judge) judge_mode "$@" ;;
  to_output) to_output_mode "$@" ;;
  comment) comment_mode "$@" ;;
  recent) recent_mode "$@" ;;
  check) check_mode "$@" ;;
esac
