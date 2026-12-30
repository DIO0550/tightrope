# shellcheck shell=bash
#
# 受け取った根をカレントディレクトリにして、渡されたコマンドを走らせる関数 `with_root_as_cwd` と、それで根をリンクを解いた
# 絶対パスに直して変数へ入れる関数 `assign_physical_root`。検査が自分の中で、根の下を根からのパスで読むときと、根をリンクを
# 解いた絶対パスに直すときに使う。判定表が根をカレントにして引数なしで検査そのものを走らせる `cases-allowlist.sh` の
# `run_in_root` とは別のもの。
#
# 使う側(どれも source して `with_root_as_cwd` か `assign_physical_root` を呼ぶ)
# - cargo-config-keys.sh: 根へ移って、根の下の cargo の設定ファイルを find で探して awk で読む
# - cargo-metadata.sh: `cargo_metadata_of` で根へ移って、根の Cargo.toml をリンクを解いた絶対パスで出し、cargo metadata の
#   `--manifest-path` に渡す
# - disallowed-clippy.sh: `run_disallowed_clippy` で根へ移って clippy を走らせる
# - driver-public-api.sh: `assign_physical_root` で根をリンクを解いた絶対パスに直す
# - files-by-name.sh: `show_files_by_name` で根へ移って、名前で find する
# - folder-deps.sh: 根へ移って、`crates` の下のシンボリックリンクを find で探す
# - io-outside-driver.sh: `assign_physical_root` で根をリンクを解いた絶対パスに直す
# - lib-users.sh: 根へ移って、表の lib と使う側の候補を根からのパスで awk へ渡す
# - root-directory-cases.sh: `with_root_as_cwd` と `assign_physical_root` の判定表
# - spawn-outside-thread-driver.sh: `assign_physical_root` で根をリンクを解いた絶対パスに直す
# - test-file-path.sh: `awk_rs_files_under` で根へ移って、`*.rs` を find で探して awk へ渡す
# - toolchain-check-order.sh: ワークフローのディレクトリへ移って、ワークフローのファイルを find で探して読む
#
# 使い方の約束: 根の下のファイルを awk へ渡す検査は、この関数で根へ移ってから、`.` で始まるパス(`find . …` が出す
# `./<名前>`)を渡す。根から組んだパス(`<根>/<名前>`)を渡すと、根が `<識別子>=` で始まる相対パス(`wf=workflows`)のとき、
# awk はその引数をファイルでなく変数の代入と読む(ファイルの引数が 1 つも残らなければ、標準入力を読む)。`.` で始まる引数は
# 代入と読まれない。
#
# 根へ移るときの形
# - 相対の根(`/` で始まらないもの)には `./` を付けて cd に渡す。cd は `-` を OLDPWD と読み、最初の要素が `.` か `..` でない
#   相対パス(`.hidden` も含む)には CDPATH を引く(引いて移ると、移った先を標準出力へ書き、コマンドの出力に混ざる)。`./` で
#   始まるパスはどちらにも当たらないので、`CDPATH=` は付けない
# - `-P` で移る。根のパスの `<リンク>/..` を、`[ -d ]` などのファイルシステムへの問い合わせと同じくリンク先の親と読む
#   (`-P` が無いと、cd は `<リンク>/..` を字句で縮めてリンクの親と読む)
# - 移る前に、PATH の相対の要素(`bin` など)を呼んだ側のカレントディレクトリからの絶対パスに、空の要素(先頭・末尾の `:` と
#   `::`)を呼んだ側のカレントディレクトリに書き換える。bash はコマンドを探すたびに、PATH の相対の要素と空の要素をその時の
#   カレントディレクトリから読むので、書き換えずに移ると、コマンド(awk・find など)を探す基準が呼んだ側のカレントディレクトリ
#   から根に変わる。呼んだ側が使えたコマンドが見つからなくなり、根の下に同じ名前の実行ファイルがあればそれを走らせる。
#   書き換えはサブシェルの中なので、呼んだ側の PATH は変えない。bash は PATH への代入で、覚えていたコマンドの場所を捨てる
# - 呼んだ側のカレントディレクトリのパスが `:` を含むと、書き換えた要素が PATH の上で割れる(PATH は `:` を書き表せない)

# PATH の相対の要素を、カレントディレクトリからの絶対パスに、空の要素をカレントディレクトリに書き換える。絶対の要素は
# そのまま。PATH が無ければ、空の PATH と同じに読む(bash はどちらもカレントディレクトリだけを探す)。呼んだシェルの PATH を
# 書き換えるので、サブシェルの中で呼ぶ。
anchor_path_to_cwd() {
  local rest="${PATH-}" element anchored="" separator=""
  while :; do
    element="${rest%%:*}"
    case "$element" in
      /*) ;;
      '') element="$PWD" ;;
      *) element="$PWD/$element" ;;
    esac
    anchored="$anchored$separator$element"
    separator=:
    case "$rest" in
      *:*) rest="${rest#*:}" ;;
      *) break ;;
    esac
  done
  PATH="$anchored"
}

# サブシェルで根へ移り、渡されたコマンドを走らせる。呼んだ側のカレントディレクトリと PATH は変えない。コマンドは、呼んだ側の
# カレントディレクトリで探したときと同じものを探す(冒頭「根へ移るときの形」)。
#
# 戻り値: 根へ移れなければ cd の終了コード(cd の理由は標準エラーへ出る)、移れたらコマンドの終了コード。
#
# $1   根
# $2.. 走らせるコマンドと引数(シェルの関数でもよい)
with_root_as_cwd() (
  root_to_enter="$1"
  shift
  case "$root_to_enter" in
    /*) ;;
    *) root_to_enter="./$root_to_enter" ;;
  esac
  anchor_path_to_cwd
  cd -P -- "$root_to_enter" || exit
  "$@"
)

# 根をリンクを解いた絶対パスに直し、名前を渡された変数へ入れる。根の名前の末尾の改行も落とさない(コマンド置換は出力の末尾の
# 改行をすべて落とすので、`with_root_as_cwd` で移った中の `pwd -P` の後ろに 1 字足して受け取り、その字と `pwd -P` の改行を除く)。
#
# 戻り値: 根へ移れなければ cd の終了コード(cd の理由は標準エラーへ出る。変数は変えない)、移れたら 0。
#
# $1 入れる変数の名前(`physical_root_then_marker` 以外)
# $2 根
assign_physical_root() {
  local physical_root_then_marker
  physical_root_then_marker="$(with_root_as_cwd "$2" pwd -P && printf x)" || return
  printf -v "$1" '%s' "${physical_root_then_marker%?x}"
}
