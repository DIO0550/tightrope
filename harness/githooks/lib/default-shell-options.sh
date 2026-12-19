# shellcheck shell=bash
#
# 受け継いだシェルオプション(`BASHOPTS` と `bash -O`)を、走っている bash の既定へ戻す関数 `restore_default_shell_options`。
# 既定は、環境を空にして起こした bash 自身(`$BASH`)が答える `shopt -p`。互換の水準(`compat<数字>` の行。`BASH_COMPAT` で
# 決まる)は戻さずに、受け継いだまま残す。`set -o` のオプション(`pipefail` など)は `shopt -p` に出ないので変えない。既定の
# `shopt -u extdebug` を当てると bash が下ろす errtrace・functrace(`set -E`・`set -T`)は、当てる前に立っていたものだけを、
# それぞれ立て直す。戻した後に起こす子の bash は、`BASHOPTS` が export されていれば、戻したシェルオプションを `BASHOPTS` で受け継ぐ。
# export されていなければ受け継がず、自分の既定で走る(`harness/githooks/pre-push` は読み込む前に `BASHOPTS` の export を外す)。
#
# 呼ぶ側は、自分の置き場を決める行の次の行で source し、その次の行で理由の頭を渡して呼ぶ(間に別の行を挟まない。コメントと空行は
# 挟んでよい)。戻せなければ、関数が理由の行を出して 1 を返すので、呼ぶ側は理由を出さずに確かめられないとして終える。
# `harness/githooks/pre-push` も、根へ移った直後に読み込んで呼び、読み込めない・戻せなければ exit 1。
#
# 使う側(どれも source して、置き場を決めた直後に `restore_default_shell_options` を呼ぶ)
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

# 受け継いだシェルオプションを、走っている bash の既定へ戻す。
#
# $1 理由の頭(戻せないときの理由の行の `<頭>: `)
#
# 戻り値: 環境を空にして起こした bash が起きない・失敗した・答えが空なら、理由の行 `<頭>: 環境を空にして起こした bash から既定の
# シェルオプションを読めません` を標準エラーへ出して 1(シェルオプションは変えない)。そうでなければ 0
restore_default_shell_options() {
  local default_shell_options set_options_before="$-"
  default_shell_options="$(
    exec -c "$BASH" -c 'shopt -p | while read -r builtin_name flag name; do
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
  if [[ "$set_options_before" == *E* ]]; then
    set -E
  fi
  if [[ "$set_options_before" == *T* ]]; then
    set -T
  fi
  return 0
}
