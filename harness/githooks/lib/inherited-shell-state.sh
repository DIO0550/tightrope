# shellcheck shell=bash
#
# 受け継いだシェルの状態を消して戻す関数 `reset_inherited_shell_state`。消すもの・戻すものは次のとおり。
# - 関数: 呼んだ時点で定義されているものを、readonly を付けたものを除いてすべて消す(export されて受け継いだものと、呼ぶ側の bash が
#   1 行目より前に読んだ `BASH_ENV` が定義したもの)。`reset_inherited_shell_state` 自身も消えるので、1 つのシェルで 2 回は呼べない
# - `FUNCNEST`・`TMOUT` と、後で起こす子の bash が読む `BASH_ENV`: readonly を付けたものを除いて消す
# - 受け継いだ `set -o` のオプション(`SHELLOPTS`・`POSIXLY_CORRECT` と、`bash -x` などのコマンドラインのオプション)とシェルオプション
#   (`BASHOPTS` と `bash -O`): 走っている bash の既定へ戻す
#
# 既定は、環境を空にして起こした bash 自身(`$BASH`)が答える `set +o` と `shopt -p`。互換の水準(`compat<数字>` の行。`BASH_COMPAT` で
# 決まる)は戻さずに、受け継いだまま残す。`set -o` は既定と違うものをすべて戻すので、`bash -x`・`-v`・`-e`・`-E`・`-T` で起こしても、
# xtrace・verbose・errexit・errtrace・functrace は戻す行で下りる。posix を下ろすと `POSIXLY_CORRECT` も消える(bash 5.2 で
# 確かめた)。戻した後は `SHELLOPTS` の export を外すので、後で起こす子の bash は `set -o` を受け継がずに自分の既定で走る。戻した後の
# シェルオプションは、`BASHOPTS` が export されていれば後で起こす子の bash へ渡り、export されていなければ渡らずに子の bash は自分の
# 既定で走る(`harness/githooks/pre-push` は読み込む前に `BASHOPTS` の export を外す)。
#
# 関数を消すまでは、組み込みを、同じ名前の関数に乗っ取られないよう `command` を付けて呼ぶ。
#
# 呼ぶ側との約束
# - 自分の置き場を決める行の次の行で、lib を `command .` で読む(読めなければ、posix を受け継いでいてもシェルを終えずに 0 でない値を
#   返す。bash 5.2 で確かめた)。`harness/githooks/pre-push` は、最初の文で posix を下ろした後に読むので `.` で読む
# - その次の行で、理由の頭を渡して呼ぶ(間に別の行を挟まない。コメントと空行は挟んでよい)。戻せなければ、関数が理由の行を出して 1 を
#   返すので、呼ぶ側は理由を出さずに確かめられないとして終える。`harness/githooks/pre-push` は、読み込めない・戻せなければ exit 1
# - 置き場を決める行より前は、コメントと空行のほかは字下げしない代入の行だけにする(`check-shell-options-cases.sh` の G1 が照らす。
#   `harness/githooks/pre-push` は、最初の文で消して戻した後に読むので当たらない)。関数は戻す行の後ろで定義する(前で定義した関数は、
#   戻す行が消す)。読む行で読めなかったときは、関数を呼ばずにその行の中で理由の行を出して 2 で終わる(`.github/scripts` の使う側は、
#   理由の行を出さずに 127 で終わる。`inherited-shell-state-cases.sh` の表 `reasonless_users`)。置き場を決める行で置き場への
#   `cd` に失敗したときも、その行の中で同じ終わり方をする(`self-location-cd-cases.sh` の R5 が照らす)
# - 自分の `set`・`shopt` の行は、戻す行の後ろに置く(前に置いたものは、戻す行が既定へ戻す)
#
# 防げないもの(戻す行より前に効くものと、戻す行が消せないもの)
# - 受け継いだ noexec・onecmd(戻す行まで走らない)
# - 呼ぶ側の bash が 1 行目より前に読む `BASH_ENV` が、呼ぶ側を終えることと、戻す行が戻さないもの(`IFS` など)を変えること
# - readonly を付けた関数・`FUNCNEST`・`TMOUT`・`BASH_ENV`(`BASH_ENV` の中で付けたもの)。戻す行が消せずに残る(消せない名前ごとに
#   `unset` が標準エラーへ行を出し、ほかのものは消して戻す)。readonly を付けた `IFS` は、戻す行の `local` が標準エラーへ行を出し、
#   既定でない値なら関数が消えずに残る
# - 戻す行より前の行が、受け継いだもので走った痕。受け継いだ xtrace(と `PS4`)の下で戻す行までの行が標準エラーへ出した痕跡と、
#   受け継いだ allexport の下で代入した変数(戻した後も export されたまま残る)
# - 受け継いだ export された関数のうち、置き場の行・読む行・戻す行が関数を消す前に呼ぶもの(`cd`・`dirname`・`pwd`・`command`・
#   `reset_inherited_shell_state`)。lib を読まない `command` と 0 を返す `reset_inherited_shell_state` を共に受け継ぐと、lib を読まず
#   戻さないまま進む。素通しする関数 `command` を `FUNCNEST=1` と共に受け継ぐと、関数を消す前の `command` がその深さを超えて戻す行
#   ごと飛ばされ、受け継いだ `set -o`・シェルオプション・`FUNCNEST`・関数を持ったまま次の行へ進む(戻り値も当てにならず、理由の行は
#   出ない)
# - `POSIXLY_CORRECT` で受け継いだ posix の下で、識別子でない名前の export された関数(環境の `BASH_FUNC_my-f%%` など)。取り込まれず
#   `declare -F` に出ないので、戻す行が消せずに環境に残り、後で起こす子の bash が取り込む
#
# この lib がしないこと
# - `BASHOPTS` の export を外すこと
#
# 使う側(どれも `command .` で読み、置き場を決めた直後に `reset_inherited_shell_state` を呼ぶ)
# - cargo-config-keys.sh: cargo の設定ファイルの行と、許したキーと値の表の照合を、受け継いだシェルオプションによらず走らせる
# - chained-conditions.sh: 論理演算子でつないだ条件の照合を、受け継いだシェルオプションによらず走らせる
# - comment-style.sh: Rust のコメントの形の照合を、受け継いだシェルオプションによらず走らせる
# - crate-deps.sh: crate の依存と許可表の照合を、受け継いだシェルオプションによらず走らせる
# - driver-public-api.sh: driver の公開 API に出す型と許可表の照合を、受け継いだシェルオプションによらず走らせる
# - folder-deps.sh: フォルダ間の参照と許可表の照合を、受け継いだシェルオプションによらず走らせる
# - io-outside-driver.sh: I/O を持ってよい場所の外の I/O の照合を、受け継いだシェルオプションによらず走らせる
# - lib-users.sh: lib の使う側の一覧の照合を、受け継いだシェルオプションによらず走らせる
# - lint-level-attributes.sh: lint の水準の属性の照合を、受け継いだシェルオプションによらず走らせる
# - lints-inheritance.sh: メンバーの `[lints]` の見出しとキーの照合を、受け継いだシェルオプションによらず走らせる
# - macro-rules.sh: `macro_rules` の照合を、受け継いだシェルオプションによらず走らせる
# - nested-value-if.sh: 値として使う if の入れ子の照合を、受け継いだシェルオプションによらず走らせる
# - rust-checks.sh: cargo の検査の名前の照合と cargo の出力の読み方を、受け継いだシェルオプションによらず走らせる
# - rustfmt-config-files.sh: rustfmt の設定ファイルの名前の照合を、受け継いだシェルオプションによらず走らせる
# - spawn-outside-thread-driver.sh: スレッドを起こす項目の照合を、受け継いだシェルオプションによらず走らせる
# - test-file-length.sh: テストのファイルの照合を、受け継いだシェルオプションによらず走らせる
# - test-placement.sh: テストの置き場所の照合を、受け継いだシェルオプションによらず走らせる
# - toolchain-check-order.sh: ワークフローの検査の並びの照合を、受け継いだシェルオプションによらず走らせる
# - toolchain-files.sh: rustup の toolchain ファイルの名前の照合を、受け継いだシェルオプションによらず走らせる
# - workspace-lint-levels.sh: workspace の lint の水準の照合を、受け継いだシェルオプションによらず走らせる
# - harness/deps/resolve.sh: リポジトリの根の求め方・公開からの期間の設定の確かめ・cargo の起こし方を、受け継いだ関数によらず走らせる
# - harness/deps/tool-cooldown.sh: 公開からの期間の設定と sparse index の照合を、受け継いだシェルオプションによらず走らせる
# - harness/records/count.sh: 記録の集計と行数の予算の突き合わせを、受け継いだシェルオプション・関数・`FUNCNEST` によらず走らせる
# - .github/scripts/check-duplicate-issue-pr.sh: 引数のコメントの指定の照合を、受け継いだシェルオプションによらず走らせる
# - .github/scripts/check-pr-closing-issue.sh: gh へ渡す問い合わせの引数と、問い合わせ結果を読む jq の呼び方・読めないときの理由の行を、
#   受け継いだ関数・`FUNCNEST`・シェルオプションによらず走らせる
# - .github/scripts/check-red-commits.sh: Red のコミットと pre-push の結果の照合と git の呼び方を、受け継いだシェルオプション・関数・
#   `FUNCNEST` によらず走らせる
# - .github/scripts/check-timeout-minutes.sh: 引数の照合と、所要と上限の照らし方を、受け継いだシェルオプションによらず走らせる
# - .github/scripts/lock-publish-age.sh: Cargo.lock・公開からの期間の設定・sparse index の照合を、受け継いだシェルオプションによらず
#   走らせる
# - .github/scripts/red-commits.sh: コミットの範囲と TDD のトレーラを読む git の呼び方と、`lib/usage.sh`・`lib/commit-range.sh` を
#   読み込めないときの終わり方を、受け継いだ関数・シェルオプションによらず走らせる
# - .github/scripts/upsert-sticky-comment.sh: 引数の名前と無いときの扱いの値の照合を、受け継いだシェルオプションによらず走らせる

# 受け継いだ関数・`FUNCNEST`・`TMOUT`・`BASH_ENV` を消し、受け継いだ `set -o` のオプションとシェルオプションを、走っている bash の既定へ
# 戻し、`SHELLOPTS` の export を外す。
#
# $1 理由の頭(戻せないときの理由の行の `<頭>: `)
#
# 戻り値: 環境を空にして起こした bash が起きない・失敗した・答えが空なら、理由の行 `<頭>: 環境を空にして起こした bash から既定の
# シェルオプションを読めません` を標準エラーへ出して 1(関数と変数はもう消していて、`set -o` のオプションとシェルオプションは noglob を
# 立てたほかは変えない)。そうでなければ 0
reset_inherited_shell_state() {
  command local IFS=$'\n' function_line default_shell_options
  command set -f
  for function_line in $(command declare -F); do
    command unset -f -- "${function_line##* }"
  done
  command unset FUNCNEST TMOUT BASH_ENV
  default_shell_options="$(
    exec -c "$BASH" -c 'set +o; shopt -p | while read -r builtin_name flag name; do
      case "$name" in
        compat[0-9]*) ;;
        *) printf "%s %s %s\n" "$builtin_name" "$flag" "$name" ;;
      esac
    done'
  )" || default_shell_options=''
  if [ -z "$default_shell_options" ]; then
    printf '%s: 環境を空にして起こした bash から既定のシェルオプションを読めません\n' "$1" >&2
    return 1
  fi
  eval "$default_shell_options"
  export -n SHELLOPTS
  return 0
}
