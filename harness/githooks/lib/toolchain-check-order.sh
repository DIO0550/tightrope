#!/usr/bin/env bash
#
# CI のワークフローの各ジョブで、`cargo` の綴りを含む行が rustup の toolchain ファイルの検査より前に無いかの検査。
# toolchain ファイルの検査を cargo より前に置く理由は `toolchain-files.sh` の冒頭「置き場所」。
#
# 使い方: bash harness/githooks/lib/toolchain-check-order.sh [<ディレクトリ>]   (<ディレクトリ> の既定は .github/workflows)
# 違反が無ければ何も出さずに exit 0。
# 違反があれば、見出しの下に `<ファイル>:<行>: <理由>` と `<ファイル>: <理由>` を並べ替えて出し、exit 1。<ファイル> は
# <ディレクトリ> からのパス。
# 検査できないときは、理由を `toolchain-check-order: <理由>` で標準エラーへ出して exit 2。理由は隣の `root-directory.sh` を
# 読み込めない / <ディレクトリ> がディレクトリでない / 下にワークフローのファイル(大文字小文字を問わず `*.yml` / `*.yaml`。
# サブディレクトリの下も含む)が無い / 走査(find か awk)に失敗した /
# 既定のシェルオプションへ戻せない(隣の `inherited-shell-state.sh` を読み込めないときを含む)、のどれか。
#
# 守る範囲
# - ワークフローを正直に書き換えたときに並びが崩れる退行(toolchain の検査のステップの足し忘れ・cargo の行を前へ足す・
#   検査のステップに条件や `|| true` を足す)を止める。PR はワークフローとこの検査・`toolchain-files.sh`・pre-push を
#   同時に書き換えられるので、書き換えて外す形は守らない
# - YAML を行で読む。書き方の形で読み違える穴を分岐で塞ぐのはここまでにする。さらに要るなら、YAML の読み手で構造を
#   取る方式へ移る
#
# 拾う行
# - ジョブの中で、toolchain の検査のステップより前にある、`cargo` の綴りを含む行(コメント行は除く)。ジョブごとに最初の 1 行
# - toolchain の検査のステップは、`steps:` の下の 1 つのステップで、`run:` の値がちょうど
#   `bash harness/githooks/lib/toolchain-files.sh` か `bash harness/githooks/pre-push`(最初の検査が toolchain-files.sh)で、
#   キーが `name` / `run` / `env` だけのもの。キーは `- <キー>:` と 8 字下げの `<キー>:` の形で読み、ほかの行は 10 字下げの
#   `PRE_PUSH_REQUIRE_ALL:` と `PRE_PUSH_REQUIRE_ALL_CASES:`(`env:` の下の名前)だけを許す。それ以外の行(キーの形に見えない
#   行・別の字下げの行・複数行に続けた値・ほかの名前の環境変数)を持つステップと、値を同じ行に書いた `env:` を持つステップは
#   数えない
# - 読めない形の行: 列 0 のブロックの形の `jobs:` が無いファイル・`jobs:` の後ろの列 0 の行(タブで始まる行を含む。
#   `jobs:` はワークフローの最後のキーにする)・2 字下げのブロックの形のジョブの名前より前にある行・2 字下げでジョブの
#   名前の形でない行・ジョブの中で 4 字下げでキーの形でない行と、ブロックの形でない `steps:`・同じジョブの 2 つ目の
#   `steps:`・YAML の別名(`*<名前>`)と併合(`<<:`)
#
# 漏れの倒れる向き
# - cargo を起動しないジョブは、名前の一覧ではなく `cargo` の綴りが無いことで通す。cargo を足したジョブは名前を足さなくても落ちる
# - toolchain の検査のステップを、決まった形 1 つだけで数える。キーと `env:` の名前は許可リストで見るので、一覧に無い
#   キー・名前も、読めない書き方も、検査を外さない側ではなく数えない側へ倒れ、その後の cargo の行で落ちる
# - 読めない形は落とす。字下げ・書き方の違いで、ジョブやステップを見落として通る側へ倒れない
#
# 落とす側へ倒した代償と、避け方
# - cargo の綴りを含むだけで起動しない行(`.cargo/config.toml` を読む行・名前に cargo を含む道具) → toolchain の検査の後ろへ置く
# - 読めない形 → 2 字下げのブロックの形で書き、`jobs:` を最後に置き、別名と併合を使わない
#
# 見ない形
# - 行に `cargo` の綴りが出ないで cargo を起動するステップ(スクリプト・アクション・式の中で起動するもの)。pre-push が
#   走らせる cargo は、pre-push の最初の検査が先に落とす。`.github/scripts/check-red-commits.sh` は PR の先端の pre-push を
#   先に走らせるが、Red の側は Red が変えた検査だけなので、Red の木にだけある toolchain ファイルは先に落とさない
# - 複数行に続けた引用符つきの値の中の行(値の中の `- run:` の行を、ステップと読む)
# - rustup の行(toolchain の検査は bash・find・sed・sort だけで走り、rustup が選ぶ toolchain を通らない)
# - `run:` の値の走り方を変える形: ワークフローとジョブの `env:`(`BASH_ENV` など)と `defaults:`(`run.shell`・
#   `run.working-directory`)。ステップの `shell:` / `working-directory:` は許可しないキーなので、そのステップを検査と数えない
# - ジョブの `if:` / `continue-on-error:` とワークフローの `on:`(toolchain の検査に限らず、すべての検査を外す形)

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || { echo "toolchain-check-order: 自分の置き場を解決できない" >&2; exit 2; }
command . "$here/inherited-shell-state.sh" || { printf 'toolchain-check-order: %s を読み込めません\n' "$here/inherited-shell-state.sh" >&2; exit 2; }
reset_inherited_shell_state toolchain-check-order || exit 2
set -uo pipefail

# 検査できなかった理由を標準エラーへ出し、exit 2 で終える。
#
# $1 理由
exit_unavailable() {
  printf 'toolchain-check-order: %s\n' "$1" >&2
  exit 2
}

. "$here/root-directory.sh" || exit_unavailable "$here/root-directory.sh を読み込めません"

# 標準入力に 1 行 1 つで受けた、カレントディレクトリからの `./` で始まるワークフローのパスを並びのまま読み、違反の行を出す。
# awk が 0 以外で終わったら、残りを読まずに 1 を返す。
workflow_violations_of() {
  local file
  while IFS= read -r file; do
    awk -v name="${file#./}" '
      function report(message) { printf "%s:%d: %s\n", name, FNR, message }
      function indent_of(line) { match(line, /^ */); return RLENGTH }
      function close_step(   counts_as_check) {
        counts_as_check = run_is_check_command && !step_disqualified
        if (counts_as_check) job_has_check = 1
        run_is_check_command = 0; step_disqualified = 0
      }
      function leave_step_list() { close_step(); in_step_list = 0 }
      function start_step(text) {
        close_step()
        read_step_key(text)
      }
      function read_step_key(text,   key, value, is_allowed_key, has_inline_env) {
        if (!match(text, /^[A-Za-z_-]+:/)) { step_disqualified = 1; return }
        key = substr(text, 1, RLENGTH - 1)
        value = substr(text, RLENGTH + 1); sub(/^[ ]+/, "", value); sub(/[ ]+$/, "", value)
        is_allowed_key = key == "name" || key == "run" || key == "env"
        if (!is_allowed_key) step_disqualified = 1
        has_inline_env = key == "env" && value != ""
        if (has_inline_env) step_disqualified = 1
        if (key == "run") run_is_check_command = value == "bash harness/githooks/lib/toolchain-files.sh" || value == "bash harness/githooks/pre-push"
      }
      function read_step_line(depth) {
        if (depth == 8) { read_step_key(substr($0, 9)); return }
        if ($0 !~ /^          PRE_PUSH_REQUIRE_ALL(_CASES)?:([ ]|$)/) step_disqualified = 1
      }
      function start_job(depth,   is_job_name) {
        leave_step_list()
        job = ""
        is_job_name = depth == 2 && $0 ~ /^  [A-Za-z_][A-Za-z0-9_-]*:[ ]*$/
        if (!is_job_name) { report("読めない形(2 字下げのブロックの形のジョブの名前でない)"); return }
        job = $0; sub(/^  /, "", job); sub(/:[ ]*$/, "", job)
        job_has_check = 0; job_cargo_reported = 0; job_has_steps = 0
      }
      function read_top_level_line() {
        if (in_jobs) { report("読めない形(jobs: の後ろの列 0 の行)"); return }
        if ($0 ~ /^jobs:[ ]*$/) { in_jobs = 1; has_jobs = 1 }
      }
      function read_job_key() {
        leave_step_list()
        if ($0 !~ /^    [A-Za-z_][A-Za-z0-9_-]*:/) { report("読めない形(4 字下げでキーの形でない)"); return 1 }
        if ($0 !~ /^    steps:/) return 0
        if ($0 !~ /^    steps:[ ]*$/) { report("読めない形(ブロックの形でない steps:)"); return 1 }
        if (job_has_steps) { report("読めない形(同じジョブの 2 つ目の steps:)"); return 1 }
        job_has_steps = 1; in_step_list = 1
        return 1
      }
      /^[ ]*(#|$)/ { next }
      /^[^ ]/ { read_top_level_line(); next }
      !in_jobs { next }
      /^[ ]*(- )?([A-Za-z_-]+:[ ]+)?\*[A-Za-z0-9_-]+[ ]*$|<<:/ { report("読めない形(YAML の別名か併合)"); next }
      { depth = indent_of($0) }
      depth <= 2 { start_job(depth); next }
      job == "" { report("読めない形(ジョブの名前より前の行)"); next }
      depth == 4 { if (read_job_key()) next }
      {
        starts_step = in_step_list && depth == 6 && $0 ~ /^      - /
        if (starts_step) start_step(substr($0, 9))
        else read_step_line(depth)
        cargo_before_check = $0 ~ /cargo/ && !job_has_check && !job_cargo_reported
        if (cargo_before_check) { report(job ": toolchain ファイルの検査より前に cargo を起動する行"); job_cargo_reported = 1 }
      }
      END {
        if (!has_jobs) printf "%s: 読めない形(列 0 のブロックの形の jobs: が無い)\n", name
      }
    ' "$file" || return 1
  done
}

directory="${1:-.github/workflows}"
[ -d "$directory" ] || exit_unavailable "$directory はディレクトリではありません"

files="$(with_root_as_cwd "$directory" env LC_ALL=C find . -mindepth 1 ! -type d \( -iname '*.yml' -o -iname '*.yaml' \) -print)" ||
  exit_unavailable "$directory の走査に失敗しました"
[ -n "$files" ] || exit_unavailable "$directory の下にワークフローのファイル(*.yml / *.yaml)がありません"

found="$(printf '%s\n' "$files" | LC_ALL=C sort | with_root_as_cwd "$directory" workflow_violations_of)"
scan_status=$?
[ "$scan_status" -eq 0 ] || exit_unavailable "$directory の走査に失敗しました(終了コード $scan_status)"
[ -n "$found" ] || exit 0

echo 'CI のジョブに、rustup の toolchain ファイルの検査より前に cargo を起動する行か、読めない形の行があります:'
printf '%s\n' "$found" | LC_ALL=C sort
exit 1
