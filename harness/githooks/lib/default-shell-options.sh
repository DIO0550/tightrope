# shellcheck shell=bash
#
# 受け継いだ `set -o` のオプション(`SHELLOPTS`・`POSIXLY_CORRECT` と、`bash -x` などのコマンドラインのオプション)とシェルオプション
# (`BASHOPTS` と `bash -O`)を、走っている bash の既定へ戻す関数 `restore_default_shell_options`。
# 既定は、環境を空にして起こした bash 自身(`$BASH`)が答える `set +o` と `shopt -p`。互換の水準(`compat<数字>` の行。`BASH_COMPAT` で
# 決まる)は戻さずに、受け継いだまま残す。`set -o` は既定と違うものをすべて戻すので、`bash -x`・`-v`・`-e`・`-E`・`-T` で起こしても、
# xtrace・verbose・errexit・errtrace・functrace は戻す行で下りる。posix を下ろすと `POSIXLY_CORRECT` も消える(bash 5.2 で
# 確かめた)。戻した後は `SHELLOPTS` の export を外すので、後で起こす子の bash は `set -o` を受け継がずに自分の既定で走る。戻した後の
# シェルオプションは、`BASHOPTS` が export されていれば後で起こす子の bash へ渡り、export されていなければ渡らずに子の bash は自分の
# 既定で走る(`harness/githooks/pre-push` は読み込む前に `BASHOPTS` の export を外す)。
#
# 呼ぶ側との約束
# - 自分の置き場を決める行の次の行で、lib を `command .` で読む(読めなければ、posix を受け継いでいてもシェルを終えずに 0 でない値を
#   返す。bash 5.2 で確かめた)。`harness/githooks/pre-push` は、最初の文で posix を下ろした後に読むので `.` で読む
# - その次の行で、理由の頭を渡して呼ぶ(間に別の行を挟まない。コメントと空行は挟んでよい)。戻せなければ、関数が理由の行を出して 1 を
#   返すので、呼ぶ側は理由を出さずに確かめられないとして終える。`harness/githooks/pre-push` は、読み込めない・戻せなければ exit 1
# - 自分の `set`・`shopt` の行は、戻す行の後ろに置く(前に置いたものは、戻す行が既定へ戻す)
#
# 防げないもの(戻す行より前に効くもの)
# - 受け継いだ noexec・onecmd(戻す行まで走らない)
# - 呼ぶ側の bash が 1 行目より前に読む `BASH_ENV`
# - 戻す行より前の行が、受け継いだもので走った痕。受け継いだ xtrace(と `PS4`)の下で戻す行までの行が標準エラーへ出した痕跡と、
#   受け継いだ allexport の下で代入した変数・定義した関数(戻した後も export されたまま残る)
# - 受け継いだ export された関数(`command`・`restore_default_shell_options` など)。読む行・戻す行がそれを呼ぶので、lib を読まない
#   `command` と 0 を返す `restore_default_shell_options` を共に受け継ぐと、lib を読まず戻さないまま進む
#
# この lib がしないこと
# - `FUNCNEST`・`TMOUT` と、子の bash が読む `BASH_ENV` を消すこと。受け継いだ関数を消すこと
# - `BASHOPTS` の export を外すこと
#
# 使う側(どれも `command .` で読み、置き場を決めた直後に `restore_default_shell_options` を呼ぶ)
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
# - harness/deps/tool-cooldown.sh: 公開からの期間の設定と sparse index の照合を、受け継いだシェルオプションによらず走らせる
# - .github/scripts/check-duplicate-issue-pr.sh: 引数のコメントの指定の照合を、受け継いだシェルオプションによらず走らせる
# - .github/scripts/lock-publish-age.sh: Cargo.lock・公開からの期間の設定・sparse index の照合を、受け継いだシェルオプションによらず
#   走らせる
# - .github/scripts/upsert-sticky-comment.sh: 引数の名前と無いときの扱いの値の照合を、受け継いだシェルオプションによらず走らせる

# 受け継いだ `set -o` のオプションとシェルオプションを、走っている bash の既定へ戻し、`SHELLOPTS` の export を外す。
#
# $1 理由の頭(戻せないときの理由の行の `<頭>: `)
#
# 戻り値: 環境を空にして起こした bash が起きない・失敗した・答えが空なら、理由の行 `<頭>: 環境を空にして起こした bash から既定の
# シェルオプションを読めません` を標準エラーへ出して 1(`set -o` のオプションもシェルオプションも変えない)。そうでなければ 0
restore_default_shell_options() {
  local default_shell_options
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
