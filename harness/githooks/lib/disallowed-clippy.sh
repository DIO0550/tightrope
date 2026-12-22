# shellcheck shell=bash
#
# `crates/domain` の clippy の設定(`clippy.toml` か `.clippy.toml`。両方あれば clippy は `.clippy.toml` を読む)の
# disallowed-macros / disallowed-methods / disallowed-types の一覧で clippy を走らせ、その一覧で報告された禁止のうち
# 呼び手が違反とするものを拾う検査が共有する関数 `disallowed_config_dir_of` / `disallowed_violations_of` と、awk
# `disallowed_violations_awk`。
#
# 使う側(どれも source する)
# - io-outside-driver.sh: infrastructure を照らし、I/O を持ってよい場所の外を指す報告を違反とする
# - spawn-outside-thread-driver.sh: workspace のすべての crate を照らし、std のスレッドを起こしてよい場所の外を指す
#   std のスレッドを起こす項目の報告を違反とする
#
# 読み込むと、根へ移るのに使う隣の `root-directory.sh` も読み込む。この lib の置き場への `cd` に失敗したら、読み込まずに 1 を返す。
# 読み込めなければ、そのパスを `<パス> を読み込めません` で標準エラーへ出して 1 を返す。この行は
# `<検査の名前>: ` の頭を持たない(頭の付いた理由の行は、1 を受けた読み込む側が続けて出す)。
#
# 関数は、検査できないときに理由を `<検査の名前>: <理由>` で標準エラーへ出して 2 を返す。呼び手は `|| exit 2` で終える。
# 理由は次のとおり。
#   `<根>/crates/domain` に clippy.toml も .clippy.toml も無い / 一時ファイルを作れない /
#   clippy が 0 以外で終わった(cargo の出力も標準エラーへ出す。Cargo.lock が無い・合わない、コンパイルエラーを含む) /
#   clippy の出力をふるい分ける awk か sort が 0 以外で終わった
#
# `disallowed_violations_of` は根をカレントディレクトリにして、次の形で clippy を走らせる。それぞれが、外から何を渡されても
# 報告が変わらないようにするもの。
# - `isolated-clippy.sh`: 外から渡された rustflags・rustc のラッパ・clippy の別名などがあっても報告する(塞ぐ入口・
#   塞がなくてよい入口・見ない形は `isolated-clippy.sh` が持つ)
# - `CLIPPY_CONF_DIR=<根>/crates/domain`: 外から渡された `CLIPPY_CONF_DIR` を上書きし、domain の一覧で照らす
# - `--locked`: Cargo.lock が無い・合わないときに、lock を作らず書き換えずに落ちる
# - `--all-targets`: 単体テストと結合テスト(crate の `tests/`)も照らす
# - `--message-format=short` と `--color never`: `CARGO_TERM_COLOR=always` でも報告の行を同じ綴りで読む
# - `--cap-lints warn`: Cargo.toml の `[lints]` で deny / forbid にした lint に当たっても、検査できないにならない
# - `-W warnings`: `[workspace.lints.rust]` の `warnings = "allow"` を継承しても報告する
# - `-W clippy::disallowed_macros` / `-W clippy::disallowed_methods` / `-W clippy::disallowed_types`: `[lints.clippy]` で
#   これらを allow にしても報告する
# どの crate を照らすか(`-p` / `--workspace` と `--no-deps`)は呼び手が渡す。
#
# 見ない形(clippy の一覧の報告をパスでふるい分けるやり方そのものが持つもの。呼び手に固有のものは、呼び手の冒頭)
# - マクロを通した使用(報告は一覧の項目のトークンを書いた行に付き、許す場所で書いて外で展開すると外れる。crate の src の
#   `macro_rules` は macro_rules の定義の検査が落とす)
# - doc の例(doc テスト)の中の使用(clippy は doc テストを照らさない)
# - `#[path]` で許す場所の下を経由したパス(`driver/../translation/x.rs` など)で読み込んだファイルの使用(フォルダの依存の
#   許可表の検査が `#[path]` を落とす)
# - `#[cfg]` で外れたコード
# - ソースの lint の水準の属性(lint の水準の属性の検査が落とす)
# - 外部 crate の関数を通した使用
# - `isolated-clippy.sh` の見ない形。ただし設定ファイルの `[env]` で force していない `CLIPPY_CONF_DIR` は、
#   `CLIPPY_CONF_DIR` を渡すので効かない

disallowed_clippy_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || return 1
. "$disallowed_clippy_dir/root-directory.sh" ||
  { printf '%s を読み込めません\n' "$disallowed_clippy_dir/root-directory.sh" >&2; return 1; }

# 一覧を持つディレクトリ(`<根>/crates/domain`)を標準出力へ出して 0 を返す。そこに `clippy.toml` も `.clippy.toml` も
# 無ければ、そのことを標準エラーへ出して 2 を返す。
#
# $1 検査の名前(標準エラーの行の接頭辞)
# $2 根(絶対パス)
disallowed_config_dir_of() {
  local config_dir="$2/crates/domain" has_config=no
  [ -f "$config_dir/clippy.toml" ] && has_config=yes
  [ -f "$config_dir/.clippy.toml" ] && has_config=yes
  if [ "$has_config" = no ]; then
    printf '%s: %s に clippy.toml も .clippy.toml もありません\n' "$1" "$config_dir" >&2
    return 2
  fi
  printf '%s' "$config_dir"
}

# 根で clippy を走らせ、標準出力と標準エラーを出力ファイルへ書いて 0 を返す。clippy が 0 以外で終わったら(Cargo.lock が
# 無い・合わない、コンパイルエラーを含む)、出力ファイルの中身と終了コードを標準エラーへ出して 2 を返す。
#
# $1   検査の名前(標準エラーの行の接頭辞)
# $2   根(絶対パス)
# $3   一覧を持つディレクトリ(`disallowed_config_dir_of` が出したもの)
# $4   clippy の出力を書くファイル
# $5.. 照らす crate の選び方(`disallowed_violations_of` の $5..)
run_disallowed_clippy() {
  local check_name="$1" root="$2" config_dir="$3" log="$4" status=0
  shift 4
  with_root_as_cwd "$root" env CLIPPY_CONF_DIR="$config_dir" \
    bash "$disallowed_clippy_dir/isolated-clippy.sh" --locked "$@" --all-targets --message-format=short --color never -- \
    --cap-lints warn -W warnings -W clippy::disallowed_macros -W clippy::disallowed_methods -W clippy::disallowed_types \
    >"$log" 2>&1 || status=$?
  [ "$status" -eq 0 ] && return 0
  cat "$log" >&2
  printf '%s: clippy が終了コード %s で終わりました\n' "$check_name" "$status" >&2
  return 2
}

# clippy の出力から、一覧で禁止した項目の報告のうち違反とするものを `<ファイル>:<行>: <文>` で 1 件 1 行に出す awk。
# 違反とするかは、呼び手がこの awk の前に連結して渡す関数 `is_violation(path, item)`(path は根からのパス、item は
# 報告の文のバッククォートで囲まれた項目のパス)が決める。同じ行は `disallowed_violations_of` が `sort -u` でまとめる。
disallowed_violations_awk='
BEGIN {
  report_prefix = "^[^:]+:[0-9]+:[0-9]+: warning: "
  disallowed_report = report_prefix "use of a disallowed "
}
$0 ~ disallowed_report {
  split($0, fields, ":")
  path = fields[1]
  text = $0
  sub(report_prefix, "", text)
  item = text
  sub(/^[^`]*`/, "", item)
  sub(/`.*$/, "", item)
  if (!is_violation(path, item)) next
  print path ":" fields[2] ": " text
}
'

# 根で clippy を走らせ、その出力から一覧で禁止した項目の報告のうち違反とするものを、`disallowed_violations_awk` の形で
# 1 件 1 行に、バイト順に並べ替えて同じ行を 1 行にまとめて標準出力へ出し、0 を返す。違反が無ければ何も出さない。
# 検査できないときは、理由を標準エラーへ出して 2 を返す(標準出力へ途中まで出ていることがあるので、呼び手は使わない)。
# サブシェルで走るので、呼び手の trap と pipefail を変えない。
#
# 違反とするかを決める awk の関数が読む環境変数は、呼び手がこの関数の呼び出しの前に付けて渡す
# (`LISTED_PLACES="$io_places" disallowed_violations_of …`)。
#
# $1   検査の名前(標準エラーの行の接頭辞)
# $2   根(絶対パス)
# $3   一覧を持つディレクトリ(`disallowed_config_dir_of` が出したもの)
# $4   関数 `is_violation(path, item)` を定義する awk のプログラム(`disallowed_violations_awk` の前に連結する)
# $5.. 照らす crate の選び方(`-p infrastructure --no-deps` など。cargo clippy に渡す)
disallowed_violations_of() (
  set -o pipefail
  check_name="$1" root="$2" config_dir="$3" is_violation_program="$4"
  shift 4
  clippy_log="$(mktemp)" || {
    printf '%s: 一時ファイルを作れません\n' "$check_name" >&2
    exit 2
  }
  trap 'trap "" INT; rm -f "$clippy_log"' EXIT
  run_disallowed_clippy "$check_name" "$root" "$config_dir" "$clippy_log" "$@" || exit 2
  awk "$is_violation_program$disallowed_violations_awk" "$clippy_log" | LC_ALL=C sort -u && exit 0
  printf '%s: clippy の出力を読めませんでした\n' "$check_name" >&2
  exit 2
)
