#!/usr/bin/env bash
#
# clippy を、外から渡された rustc のラッパ・cargo の別名・rustflags・`CARGO` からだけ切り離して走らせる(`[env]`・PATH・`$CARGO_HOME/bin` は切り離さない)。
# 検査の clippy(`rust-checks.sh` と `disallowed-clippy.sh`)が同じ切り離し方で走るよう、ここにだけ置く。
#
# 使い方: bash harness/githooks/lib/isolated-clippy.sh <cargo clippy に渡す引数…>
# カレントディレクトリで `<cargo-clippy の実行ファイル> clippy <引数…>` を走らせる。終了コードは cargo-clippy のもの。
# cargo-clippy の実行ファイルは、cargo が外部サブコマンドを探すのと同じ順で決める(`cargo_search_directories`)。
# どこにも無ければ、探した場所を標準エラーへ出して exit 127。PATH と、比べるための `$CARGO_HOME/bin` と PATH の要素を読めない
# (here-string の一時ファイルを書けない・受け継いだ `TMOUT` で読み終える前に時間切れになる)ときも、そのことを標準エラーへ出して
# exit 127。
# `CLIPPY_CONF_DIR` は触らない。どの clippy.toml で照らすかは呼ぶ側が決める。
#
# 塞ぐ入口と、塞ぎ方
# - rustflags: `CARGO_ENCODED_RUSTFLAGS` を空にする。stable の cargo はこの変数があると(空でも)ほかの rustflags の入口
#   (`RUSTFLAGS`・`CARGO_BUILD_RUSTFLAGS`・`CARGO_TARGET_<triple>_RUSTFLAGS`・設定ファイルの `build.rustflags` /
#   `target.*.rustflags`・`--config`)を読まないので、`-A` / `--cap-lints` で workspace の lints の deny が外れない。
#   手元の rustflags(リンカの指定など)も、検査の clippy の中では効かない
# - rustc のラッパ(`RUSTC_WRAPPER`・`CARGO_BUILD_RUSTC_WRAPPER`・設定ファイルの `build.rustc-wrapper`): `RUSTC_WRAPPER` を
#   空にする。cargo は `RUSTC_WRAPPER` をほかの 2 つより先に読み、空ならラッパを挟まない。sccache などの出力を変えない
#   ラッパも外れる
# - clippy の別名(設定ファイルの `[alias] clippy`・`CARGO_ALIAS_CLIPPY`): `cargo clippy` を通さず、`cargo-clippy` の実行ファイルを
#   直に起動する
# - `CARGO`: 外す。`cargo-clippy` は `CARGO` があればそれを cargo として起動し、無ければ PATH の `cargo` を起動する
#
# 塞がなくてよい入口
# - rustc の workspace のラッパ(`RUSTC_WORKSPACE_WRAPPER`・`CARGO_BUILD_RUSTC_WORKSPACE_WRAPPER`・設定ファイルの
#   `build.rustc-workspace-wrapper`): `cargo-clippy` が `RUSTC_WORKSPACE_WRAPPER` を clippy-driver で上書きする
# - 環境変数の `CLIPPY_ARGS`: `cargo-clippy` が上書きする
# - check の別名(設定ファイルの `[alias] check`・`CARGO_ALIAS_CHECK`): cargo は組み込みのコマンドと同じ名前の別名を無視する
# - rustc の差し替え(`RUSTC`・`CARGO_BUILD_RUSTC`・設定ファイルの `build.rustc`): clippy-driver は、名前が `rustc` なら
#   起動せずに捨て、別の名前なら入力のファイルと読んで落ちる
#
# 見ない形
# - 設定ファイルの `[env]` で force した `CLIPPY_ARGS` / `CLIPPY_CONF_DIR`(呼ぶ側と `cargo-clippy` が渡した値を上書きする)と、
#   force していない `CLIPPY_CONF_DIR`(呼ぶ側が `CLIPPY_CONF_DIR` を渡さないときに効く)。リポジトリの中の設定ファイルの
#   `[env]` は `cargo-config-keys.sh` が落とす
# - 同じ target に残った、ラッパを挟んで同じ引数で走らせた clippy の結果(cargo はラッパが変わっても照らし直さない)。
#   リポジトリの中の設定ファイルの `build.target-dir` で target を向け直す形は `cargo-config-keys.sh` が落とす
# - PATH と `$CARGO_HOME/bin` の差し替え(`cargo`・`cargo-clippy`・clippy-driver・rustc そのもの)
# - `CARGO_HOME` も `HOME` も無いか空のときの、cargo の既定の `$CARGO_HOME/bin`(このときは PATH だけを探す)
# - rustup が選ぶ toolchain(`RUSTUP_TOOLCHAIN`・`rustup override`)による道具の差し替え(rustup の `cargo-clippy` は、選んだ
#   toolchain の `cargo-clippy` を起動する)。toolchain ファイルによるものは `toolchain-files.sh` の冒頭

# cargo が PATH の要素と `$CARGO_HOME/bin` を比べるときに同じとみなす綴り(`//`・途中の `.`・末尾の `/`)を揃えたパスの綴りを、
# 名前を渡された変数へ入れる。パスを `/` で区切った成分のうち、空のものと先頭以外の `.` を除いてつなぎ直した 1 つの文字列で、
# 先頭の `/` か `./` は残す。成分は行で区切らずに読み、コマンド置換を通さないので、パスの中と末尾の改行も残す。
#
# 読めたとみなすのは、`read` が 1(区切りの字で終わらない入力を読み終えた)で終わり、成分が 1 つ以上あるとき(読めれば、末尾に
# 足した `/` の後ろの最後の成分が必ずある)だけ。それ以外(受け継いだ `TMOUT` で時間切れになる・here-string の一時ファイルを
# 書けずに成分が 0 個になる)は、変数を変えずに 1 を返す。
#
# $1 入れる変数の名前(`path`・`prefix`・`joined`・`component`・`components`・`read_status`・`components_read_to_end` 以外)
# $2 パス
assign_comparable_path() {
  local path="$2" prefix= joined= component read_status=0 components_read_to_end=no
  local -a components=()
  case "$path" in
    /*) prefix=/ ;;
    . | ./*) prefix=./ ;;
  esac
  IFS=/ read -r -d '' -a components <<<"$path/" || read_status=$?
  [ "$read_status" -eq 1 ] && [ "${#components[@]}" -ne 0 ] && components_read_to_end=yes
  [ "$components_read_to_end" = yes ] || return 1
  for component in "${components[@]:0:${#components[@]}-1}"; do
    case "$component" in
      '' | .) continue ;;
    esac
    joined="${joined:+$joined/}$component"
  done
  printf -v "$1" '%s%s' "$prefix" "$joined"
}

# `$CARGO_HOME/bin` か PATH の要素を比べるために読めないことを標準エラーへ出して exit 127。
exit_uncomparable() {
  echo 'isolated-clippy: $CARGO_HOME/bin と PATH の要素を比べるために読めないので、cargo-clippy の実行ファイルを探せません' >&2
  exit 127
}

# cargo が外部サブコマンドを探す場所を、探す順に並べたもの。PATH の要素を前から並べ、
# `$CARGO_HOME/bin`(`CARGO_HOME` が無いか空なら `$HOME/.cargo/bin`。相対ならカレントディレクトリから見たもの)が
# PATH の要素に無ければ、それを先頭に置く。空の PATH の要素はカレントディレクトリを指す。PATH は行で区切らずに読み
# (here-string が足す最後の改行は、`:` の後ろの最後の要素として捨てる)、要素の中の改行も残す。区切りの字で終わらない入力を
# 読む `read -d ''` は、読み終えると 1 で終わるので、1 で終わって要素が 1 つ以上あるときだけ読めたとみなす。
cargo_home="${CARGO_HOME:-}"
[ -n "$cargo_home" ] || cargo_home="${HOME:+$HOME/.cargo}"
case "$cargo_home" in
  '' | /*) ;;
  *)
    physical_cwd_then_marker="$(pwd -P && printf x)"
    cargo_home="${physical_cwd_then_marker%?x}/$cargo_home"
    ;;
esac
cargo_search_directories=()
if [ -n "${PATH+set}" ]; then
  path_read_status=0
  IFS=: read -r -d '' -a cargo_search_directories <<<"$PATH:" || path_read_status=$?
  path_read_to_end=no
  [ "$path_read_status" -eq 1 ] && [ "${#cargo_search_directories[@]}" -ne 0 ] && path_read_to_end=yes
  if [ "$path_read_to_end" = no ]; then
    echo 'isolated-clippy: PATH を読めないので、cargo-clippy の実行ファイルを探せません' >&2
    exit 127
  fi
  cargo_search_directories=("${cargo_search_directories[@]:0:${#cargo_search_directories[@]}-1}")
fi
if [ -n "$cargo_home" ]; then
  cargo_home_bin="$cargo_home/bin"
  assign_comparable_path comparable_cargo_home_bin "$cargo_home_bin" || exit_uncomparable
  cargo_home_bin_in_path=no
  for directory in "${cargo_search_directories[@]}"; do
    assign_comparable_path comparable_directory "$directory" || exit_uncomparable
    [ "$comparable_directory" = "$comparable_cargo_home_bin" ] && cargo_home_bin_in_path=yes
  done
  [ "$cargo_home_bin_in_path" = yes ] || cargo_search_directories=("$cargo_home_bin" "${cargo_search_directories[@]}")
fi

for directory in "${cargo_search_directories[@]}"; do
  candidate="${directory:-.}/cargo-clippy"
  executable=no
  [ -f "$candidate" ] && [ -x "$candidate" ] && executable=yes
  [ "$executable" = yes ] || continue
  exec env -u CARGO CARGO_ENCODED_RUSTFLAGS= RUSTC_WRAPPER= "$candidate" clippy "$@"
done

printf 'isolated-clippy: cargo-clippy の実行ファイルが見つかりません(探した場所: %s)\n' "${cargo_search_directories[*]}" >&2
exit 127
