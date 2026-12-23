#!/usr/bin/env bash
#
# workspace を cargo metadata で読む検査が共有する、cargo metadata の出力の取り方と、そこから workspace のメンバーを jq で
# 読む手順。
#
# 使う側(どれも source し、`cargo_metadata_of` の出力を `workspace_member_lines_of` へ渡して、メンバーごとの行を受け取る)
# - crate-deps.sh: メンバーの行と、その後ろに続くメンバーの依存の行を受け取り、crate の依存の許可表と照らす
# - folder-deps.sh: メンバーごとに、crate のディレクトリ名か、crate 名と本体の場所をディレクトリ名から決められない理由の行を受け取る
# - lints-inheritance.sh: メンバーの名前と Cargo.toml のパスの行を受け取り、メンバーが workspace の lints を継承するかを照らす
#
# どちらの関数も、検査できなかったとき(理由は関数ごとの doc)は `<理由の頭>: <理由>` を標準エラーへ出し、
# 標準出力へは何も出さずに 2 を返す。呼ぶ検査は、これを受けて exit 2 で終える。
#
# 読み込むと、根の Cargo.toml を物理のパスで指すのに使う隣の `root-directory.sh` も読み込む。この lib の置き場への `cd` に失敗したら、
# 読み込まずに 1 を返す。読み込めなければ、そのパスを `<パス> を読み込めません` で標準エラーへ出して 1 を返す。この行は、
# 上の理由の行と違って `<理由の頭>: ` を持たない(頭の付いた理由の行は、1 を受けた読み込む側が続けて出す)。
#
# macOS の /bin/bash(3.2)でも走るよう、連想配列など bash 4 以降の機能は使わない。

cargo_metadata_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || return 1
. "$cargo_metadata_dir/root-directory.sh" ||
  { printf '%s を読み込めません\n' "$cargo_metadata_dir/root-directory.sh" >&2; return 1; }

# jq の定義 `workspace_member_packages`。cargo metadata の出力から、workspace のメンバーの package を配列で返す。
# `workspace_member_lines_of` が、渡されたフィルタの頭に付ける。
workspace_member_packages_def='def workspace_member_packages:
  .workspace_members as $ids
  | [.packages[] | select(.id as $id | any($ids[]; . == $id))];'

# カレントディレクトリの Cargo.toml のパス `$PWD/Cargo.toml` を標準出力へ出す。`with_root_as_cwd` は `cd -P` で移るので、
# その中で呼ぶと `$PWD` は根のリンクを解いた絶対パス。
cwd_manifest_path() {
  printf '%s/Cargo.toml\n' "$PWD"
}

# `<workspace の根>/Cargo.toml` を渡した `cargo metadata --no-deps` の出力を、標準出力へ出す。根の Cargo.toml は
# `root-directory.sh` の `with_root_as_cwd` で根へ移った中で `cwd_manifest_path` が出す物理のパスで渡し、cargo は
# カレントディレクトリのまま走らせる。
# cargo の標準エラーは、cargo が落ちたときだけ出す。一時ファイルを作らないので、途中で止められても残るものが無い。
# 検査できなかったとき: jq が無い / 根に移れない / cargo metadata が落ちた。
#
# $1 workspace の根
# $2 理由の頭(呼ぶ検査の名前)
cargo_metadata_of() {
  local root="$1" prefix="$2" manifest metadata
  if ! command -v jq >/dev/null 2>&1; then
    echo "$prefix: jq が無いので検査できません" >&2
    return 2
  fi

  manifest="$(with_root_as_cwd "$root" cwd_manifest_path 2>/dev/null)" || {
    printf '%s: 根 %s に移れません\n' "$prefix" "$root" >&2
    return 2
  }

  metadata="$(
    { cargo_errors="$(cargo metadata --no-deps --format-version 1 --locked --offline \
      --manifest-path "$manifest" 2>&1 >&3 3>&-)"; } 3>&1
    cargo_status=$?
    [ "$cargo_status" -ne 0 ] || exit 0
    printf '%s: %s/Cargo.toml の cargo metadata が落ちました(終了コード %s)\n' "$prefix" "$root" "$cargo_status" >&2
    [ -z "$cargo_errors" ] || printf '%s\n' "$cargo_errors" >&2
    exit 2
  )" || return 2
  printf '%s\n' "$metadata"
}

# 標準入力の cargo metadata の出力に、頭に `workspace_member_packages` の定義を付けたフィルタを `jq -r` で掛け、
# その出力を標準出力へ出す。出力が空ならメンバーが 0 件と読むので、フィルタはメンバーごとに 1 行以上出すものを渡す。
# 検査できなかったとき: jq が cargo metadata の出力を読めない / workspace のメンバーが 0 件(jq の出力が空)。
#
# $1 workspace の根(理由に出す)
# $2 理由の頭(呼ぶ検査の名前)
# $3 jq のフィルタ(`workspace_member_packages` を使ってよい)
workspace_member_lines_of() {
  local root="$1" prefix="$2" filter="$3" lines jq_status
  lines="$(jq -r "$workspace_member_packages_def$filter")"
  jq_status=$?
  if [ "$jq_status" -ne 0 ]; then
    printf '%s: jq が %s/Cargo.toml の cargo metadata の出力を読めません(終了コード %s)\n' "$prefix" "$root" "$jq_status" >&2
    return 2
  fi

  if [ -z "$lines" ]; then
    printf '%s: %s/Cargo.toml の workspace にメンバーが 1 つもありません\n' "$prefix" "$root" >&2
    return 2
  fi

  printf '%s\n' "$lines"
}
