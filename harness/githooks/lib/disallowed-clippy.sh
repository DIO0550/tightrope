# shellcheck shell=bash
#
# `crates/domain` の clippy の設定(`clippy.toml` か `.clippy.toml`。両方あれば clippy は `.clippy.toml` を読む)の
# disallowed-macros / disallowed-methods / disallowed-types の一覧で clippy を走らせ、その一覧で報告された禁止のうち
# 呼び手が違反とするものを拾う検査が共有する関数 `disallowed_config_dir_of` / `run_disallowed_clippy` と、awk
# `disallowed_violations_awk`。
#
# 使う側(どれも source する)
# - io-outside-driver.sh: infrastructure を照らし、I/O を持ってよい場所の外を指す報告を違反とする
# - spawn-outside-thread-driver.sh: workspace のすべての crate を照らし、std のスレッドを起こしてよい場所の外を指す
#   std のスレッドを起こす項目の報告を違反とする
#
# 関数は、検査できないときに理由を `<検査の名前>: <理由>` で標準エラーへ出して 2 を返す。呼び手は `|| exit 2` で終える。
#
# `run_disallowed_clippy` は根をカレントディレクトリにして、次の形で clippy を走らせる。それぞれが、外から何を渡されても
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
# 見ない形: `isolated-clippy.sh` の見ない形。ただし設定ファイルの `[env]` で force していない `CLIPPY_CONF_DIR` は、
# `CLIPPY_CONF_DIR` を渡すので効かない。

disallowed_clippy_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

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
# $5.. 照らす crate の選び方(`-p infrastructure --no-deps` など。cargo clippy に渡す)
run_disallowed_clippy() {
  local check_name="$1" root="$2" config_dir="$3" log="$4" status=0
  shift 4
  (CDPATH= cd -- "$root" && env CLIPPY_CONF_DIR="$config_dir" \
    bash "$disallowed_clippy_dir/isolated-clippy.sh" --locked "$@" --all-targets --message-format=short --color never -- \
    --cap-lints warn -W warnings -W clippy::disallowed_macros -W clippy::disallowed_methods -W clippy::disallowed_types) \
    >"$log" 2>&1 || status=$?
  [ "$status" -eq 0 ] && return 0
  cat "$log" >&2
  printf '%s: clippy が終了コード %s で終わりました\n' "$check_name" "$status" >&2
  return 2
}

# clippy の出力から、一覧で禁止した項目の報告のうち違反とするものを `<ファイル>:<行>: <文>` で 1 件 1 行に出す awk。
# 違反とするかは、呼び手がこの awk の前に連結して渡す関数 `is_violation(path, item)`(path は根からのパス、item は
# 報告の文のバッククォートで囲まれた項目のパス)が決める。同じ行は呼び手が `sort -u` でまとめる。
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
