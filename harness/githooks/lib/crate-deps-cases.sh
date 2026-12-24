#!/usr/bin/env bash
#
# crate の依存の許可表の検査(`crate-deps.sh`)の判定表。
#
# ケースごとに使い捨ての workspace を組み直し(根は `$work/ws`)、根を引数に渡して、本物の cargo で検査を走らせる。
# P1・P2・D1〜D17・S1 は基準の workspace B(中身は `place_workspace_b`)に手を入れて組み、E1〜E3 は根の Cargo.toml
# だけを置く(E1 は置かない)。1 ケースの判定の綴りと、それをどう照らすかは `cases-allowlist.sh` の `decision_of`。
# 走らせ方の例外は 9 つ(D23・E9・E10・E11・D24 は下の段落)。D16 は根をカレントにして引数なしで呼ぶ。D17 は偽の cargo(`future_kind_cargo_path_prefix`)を
# PATH の先頭に置いて呼ぶ。D19 は根の親をカレントにして相対の根を渡す(`run_with_relative_root`)。E8 は D21 と同じ workspace
# を、一時ファイルを書けなくして(`cases-fixtures.sh` の `run_with_unwritable_temp_files`)呼ぶ。`cargo-metadata.sh` が cargo の
# 標準エラーを一時ファイルで受ける形に戻ると、cargo が警告を書けずに落ちて E8 が食い違う。食い違うのは、cargo が
# カレントディレクトリから読む `.cargo/config.toml` に警告を出すとき(このリポジトリの根では、stable の cargo が出す)だけ。
# 一時ファイルが残らないことは、`.claude/hooks/lib/exit-trap-cases.sh` の K10 が見る。
# R1・D18・D19 も基準の workspace B に手を入れて組み、D19 は根に壊れた `.cargo/config.toml` も置く。D20 は違反を足した
# workspace B を名前が改行で終わる根 `ws<改行>` へ移し、違反の無い workspace B を `ws` に置いて、`ws<改行>` を渡す。
# D21 と E8 は基準の workspace B に、名前が 2000 字で外部 crate への依存を 40 本持つメンバー(`place_long_member`)を足す。
# D22 は基準の workspace B を使わず、`[dependencies]` に何も並べないメンバー domain だけを members に並べた workspace を置く。
# E4〜E6 は E1〜E3 と同じ根を置き、E7 は存在しない根を渡す。E4〜E9 は、検査できなかった理由が標準エラーに出るかまで照らす
# (`cases-allowlist.sh` の `run_unavailable_case`)。E7b は E7 と同じ根を渡し、標準エラーが根に移れないことの 1 行だけかを照らす。
# E8 は、一時ファイルを書けなくした bash で、その workspace の cargo metadata の出力の here-string が通り、足したメンバーの名前を
# 40 行並べた here-string が落ちることを先に確かめ、成り立たなければ飛ばしたことを `skip` の行で出す。
# D23 は基準の workspace B を、許可表の中身を空にした検査の写し(`script_copy_with_allowed_rows_of`)で照らす。E9 は基準の
# workspace B を、許可表の中身をパイプの容量を超えるまで繰り返した検査の写し(`cases-fixtures.sh` の
# `rows_repeated_past_pipe_capacity_of`)で、一時ファイルを書けなくして呼ぶ(`cases-allowlist.sh` の
# `run_past_capacity_rows_case`。走らせる前に確かめる前提と `skip` の行はその doc に書く)。
# E10・E11 は基準の workspace B を、7 で終わる偽の cargo(`failing_cargo_path_prefix`)を PATH の先頭に置いて照らし、標準エラーの
# 全体を、末尾の空行の有無まで照らす(`stderr_in_one_line_of`)。偽の cargo は、E10 では標準エラーに 2 行書き、E11 では何も書かない。
# D24 は基準の workspace B の presentation に、workspace の外(`$work/outside`)に置いた crate `Clap` への path 依存を足し、
# 環境に `BASHOPTS=nocasematch` を付けて呼ぶ。D24 は、そうして起こした bash が nocasematch を立てて走ること
# (`cases-fixtures.sh` の `nocasematch_inherited_from_bashopts`)を先に確かめ、成り立たなければ飛ばしたことを `skip` の行で出す。
#
# 使い方: bash harness/githooks/lib/crate-deps-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
script="$here/crate-deps.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# CI は CARGO_TERM_COLOR=always を渡す。色が付くと cargo の標準エラーの行が `error:` で始まらず、照合が外れる。
export CARGO_TERM_COLOR=never

workspace="$work/ws"
outside="$work/outside"

# 検査が違反を報告するときの見出し。
heading='^crate の依存が許可表にありません'

# 前のケースの workspace と外の crate を消し、基準の workspace B を置く。
place_workspace_b() {
  rm -rf "$workspace" "$outside" || return 1
  mkdir -p "$workspace/crates" || return 1
  printf '[workspace]\nmembers = ["crates/*"]\nresolver = "3"\n' >"$workspace/Cargo.toml"
  place_member "$workspace/crates/domain" domain || return 1
  place_member "$workspace/crates/application" application \
    'domain = { path = "../domain" }' \
    'serde = "1"' || return 1
  place_member "$workspace/crates/infrastructure" infrastructure \
    'application = { path = "../application" }' \
    'toml = "1"' \
    'tree-sitter = "1"' \
    'tree-sitter-typescript = "1"' \
    'lsp-types = "1"' \
    'serde_json = "1"' || return 1
  place_member "$workspace/crates/presentation" presentation \
    'application = { path = "../application" }' \
    'clap = "1"' \
    'serde_json = "1"' || return 1
  place_member "$workspace/crates/tightrope" tightrope \
    'domain = { path = "../domain" }' \
    'application = { path = "../application" }' \
    'infrastructure = { path = "../infrastructure" }' \
    'presentation = { path = "../presentation" }' || return 1
}

# workspace の crate の Cargo.toml の末尾に行を足す。足した行は、その時点で最後にある節に入る。
#
# $1 crate の名前(`crates/` の下のディレクトリ名)
# $2 以降 足す行
append_to_member() {
  local name="$1"
  shift
  printf '%s\n' "$@" >>"$workspace/crates/$name/Cargo.toml"
}

# workspace の crate の Cargo.toml から、渡した綴りで始まる行を消す。
#
# $1 crate の名前
# $2 消す行の始まりの綴り
remove_from_member() {
  local manifest="$workspace/crates/$1/Cargo.toml"
  awk -v prefix="$2" 'index($0, prefix) != 1' "$manifest" >"$manifest.next"
  mv "$manifest.next" "$manifest"
}

# `place_long_member` が足すメンバーの名前(`a` を 2000 字)。
long_member_name="$(printf '%2000s' '')"
long_member_name="${long_member_name// /a}"

# `place_long_member` が足すメンバーに持たせる外部 crate への依存の数。
long_member_dependency_count=40

# 基準の workspace B に、名前が `long_member_name` のメンバーを `crates/long` に足す。メンバーは外部 crate
# (`external0` 〜 `external39`)への依存を `long_member_dependency_count` 本持つ。
place_long_member() {
  local dependencies=() n
  for ((n = 0; n < long_member_dependency_count; n++)); do
    dependencies+=("external$n = \"1\"")
  done
  place_member "$workspace/crates/long" "$long_member_name" "${dependencies[@]}"
}

# 検査(`script`)の許可表(`done <<'allowed_dependencies'` で始まる行の次の行から、`allowed_dependencies` だけの行の前まで)の中身を出す。
allowed_rows_of() {
  awk '
    $0 == "allowed_dependencies" { inside = 0 }
    inside
    index($0, "done <<\047allowed_dependencies\047") == 1 { inside = 1 }
  ' "$script"
}

# 検査(`script`)の写しを、隣の、実体が通常のファイルの `*.sh` ごと置き(`cases-allowlist.sh` の `script_copy_of`)、写しの許可表の
# 中身を置き換えて、写しのパスを出す。置けなければ 1 を返す。
#
# $1 写しを置くディレクトリ(既に写しがあれば置き換える)
# $2 置き換えた後の許可表の中身(1 行 1 件。空なら中身を空にする)
script_copy_with_allowed_rows_of() {
  local copy
  copy="$(script_copy_of "$1")" || return 1
  ALLOWED_ROWS="$2" awk '
    $0 == "allowed_dependencies" { inside = 0 }
    !inside
    index($0, "done <<\047allowed_dependencies\047") == 1 {
      if (ENVIRON["ALLOWED_ROWS"] != "") print ENVIRON["ALLOWED_ROWS"]
      inside = 1
    }
  ' "$script" >"$copy.next" || return 1
  mv "$copy.next" "$copy" || return 1
  echo "$copy"
}

# 本物の cargo(置いた時点の PATH で見つかるもの。同じ名前の関数・組み込みは見ない)の出力の `"kind":"build"` を `"kind":"future"` に
# 置き換える偽の cargo を置き、PATH の先頭に足す値を出す。終了コードは本物の cargo のもの(pipefail)。
#
# $1 置き場のディレクトリ(その下の `future-kind-bin/` に置く)
future_kind_cargo_path_prefix() {
  local dir="$1/future-kind-bin" real_cargo
  real_cargo="$(type -P cargo)" || return 1
  printf 'set -o pipefail\n%q "$@" | sed '\''s/"kind":"build"/"kind":"future"/g'\''\n' "$real_cargo" |
    place_program "$dir/cargo" || return 1
  printf '%s:' "$dir"
}

# 受け取った行を標準エラーへ出して 7 で終わる偽の cargo を置き、PATH の先頭に足す値を出す。
#
# $1 偽の cargo を置くディレクトリ
# $2 以降 標準エラーへ出す行(省くと何も出さない)
failing_cargo_path_prefix() {
  local dir="$1" line
  shift
  {
    for line in "$@"; do
      printf 'printf "%%s\\n" %q >&2\n' "$line"
    done
    echo 'exit 7'
  } | place_program "$dir/cargo" || return 1
  printf '%s:' "$dir"
}

# PATH の先頭に値を足して検査を走らせ、標準エラーの全体を、改行を `|` に置き換えて出す。コマンド置換で受けても、末尾の空行が
# `|` として残る。
#
# $1 PATH の先頭に足す値
# $2 workspace の根
stderr_in_one_line_of() {
  env PATH="$1$PATH" bash "$script" "$2" 2>&1 >/dev/null | tr '\n' '|'
}

place_workspace_b || exit 1
run_case pass '' 'P1 許可表どおりの依存だけを持つ workspace は通る' run_with_root "$workspace"

place_workspace_b || exit 1
rm -rf "$workspace/crates/application" || exit 1
for member in infrastructure presentation tightrope; do
  remove_from_member "$member" 'application = ' || exit 1
done
run_case pass '' 'P2 表にあって workspace に無い crate があっても通る' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member infrastructure 'domain = { path = "../domain" }' || exit 1
run_case deny 'infrastructure: [dependencies] の domain(workspace の crate)' \
  'D1 infrastructure に domain を足すと落ちる' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member domain 'serde = "1"' || exit 1
run_case deny 'domain: [dependencies] の serde(外部 crate)' \
  'D2 domain に serde を足すと落ちる' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member tightrope 'clap = "1"' || exit 1
run_case deny 'tightrope: [dependencies] の clap(外部 crate)' \
  'D3 tightrope に clap を足すと落ちる(* は workspace の列だけ)' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member presentation 'domain = { path = "../domain" }' || exit 1
run_case deny 'presentation: [dependencies] の domain(workspace の crate)' \
  'D4 presentation は domain に依存できない' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member presentation 'toml = "1"' || exit 1
run_case deny 'presentation: [dependencies] の toml(外部 crate)' \
  'D5 presentation の外部の列は他の crate と混ざらない' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member domain '' '[dev-dependencies]' 'infrastructure = { path = "../infrastructure" }' || exit 1
run_case deny 'domain: [dev-dependencies] の infrastructure(workspace の crate)' \
  'D6 dev-dependencies も検査する' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member domain '' '[build-dependencies]' 'cc = "1"' || exit 1
run_case deny 'domain: [build-dependencies] の cc(外部 crate)' \
  'D7 build-dependencies も検査する' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member domain '' "[target.'cfg(unix)'.dependencies]" 'libc = "1"' || exit 1
run_case deny "domain: [target.'cfg(unix)'.dependencies] の libc(外部 crate)" \
  'D8 target 付きの依存も検査する' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member infrastructure 'tree-sitter-rust = { package = "serde", version = "1" }' || exit 1
run_case deny 'infrastructure: [dependencies] の serde(外部 crate)' \
  'D9 許可された名前の別名でも抜けられない' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member infrastructure 'tree-sitterx = "1"' || exit 1
run_case deny 'infrastructure: [dependencies] の tree-sitterx(外部 crate)' \
  'D10 tree-sitter-* は tree-sitterx を通さない' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member infrastructure 'toml_edit = "1"' || exit 1
run_case deny 'infrastructure: [dependencies] の toml_edit(外部 crate)' \
  'D11 toml は完全一致でしか通さない' run_with_root "$workspace"

place_workspace_b || exit 1
remove_from_member presentation 'application = ' || exit 1
append_to_member presentation 'application = "1"' || exit 1
run_case deny 'presentation: [dependencies] の application(外部 crate)' \
  'D12 crates.io の同名の crate は workspace の crate に数えない' run_with_root "$workspace"

place_workspace_b || exit 1
place_member "$outside" outside || exit 1
append_to_member tightrope 'outside = { path = "../../../outside" }' || exit 1
run_case deny 'tightrope: [dependencies] の outside(外部 crate)' \
  'D13 workspace の外を指す path 依存は外部 crate' run_with_root "$workspace"

place_workspace_b || exit 1
place_member "$workspace/crates/extra" extra || exit 1
append_to_member tightrope 'extra = { path = "../extra" }' || exit 1
run_case deny 'extra: 許可表に行が無い crate' \
  'D14 表に行が無いメンバーを落とす(tightrope → extra は * で通る)' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member domain 'serde = "1"' || exit 1
append_to_member presentation 'toml = "1"' || exit 1
run_case deny 'domain: [dependencies] の serde(外部 crate)
presentation: [dependencies] の toml(外部 crate)' \
  'D15 違反が 2 crate にあれば両方出す' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member domain 'serde = "1"' || exit 1
run_case deny 'domain: [dependencies] の serde(外部 crate)' \
  'D16 引数なしで呼ぶとカレントディレクトリを根として検査する' run_in_root "$workspace"

place_workspace_b || exit 1
append_to_member domain '' '[build-dependencies]' 'cc = "1"' || exit 1
future_kind_path_prefix="$(future_kind_cargo_path_prefix "$work")" || exit 1
run_case deny 'domain: [future] の cc(外部 crate)' \
  'D17 知らない kind は綴りをそのまま節にして出す' env PATH="$future_kind_path_prefix$PATH" bash "$script" "$workspace"

place_workspace_b || exit 1
append_to_member presentation '' '[target."cfg(x = \"a\tclap\nb\")".dependencies]' 'evil = "1"' || exit 1
run_case deny "presentation: [target.'cfg(x = \"a\\tclap\\nb\")'.dependencies] の evil(外部 crate)" \
  'S1 cfg の文字列にタブ・改行があっても、その依存を違反として出す' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member domain 'application = { path = "../application" }' || exit 1
append_to_member application 'infrastructure = { path = "../infrastructure" }' \
  'presentation = { path = "../presentation" }' || exit 1
append_to_member infrastructure 'presentation = { path = "../presentation" }' || exit 1
append_to_member presentation 'infrastructure = { path = "../infrastructure" }' || exit 1
run_case deny 'domain: [dependencies] の application(workspace の crate)
application: [dependencies] の infrastructure(workspace の crate)
application: [dependencies] の presentation(workspace の crate)
infrastructure: [dependencies] の presentation(workspace の crate)
presentation: [dependencies] の infrastructure(workspace の crate)' \
  'R1 層を逆に向く・横に向く workspace の依存をすべて出す' run_with_root "$workspace"

place_workspace_b || exit 1
place_member "$workspace/crates/extra" extra 'serde = "1"' || exit 1
run_case deny 'extra: 許可表に行が無い crate' \
  'D18 表に行が無いメンバーの依存は照らさず、行が無いことの 1 行だけ出す' run_with_root "$workspace"

place_workspace_b || exit 1
append_to_member domain 'serde = "1"' || exit 1
mkdir -p "$workspace/.cargo" || exit 1
printf '[broken\n' >"$workspace/.cargo/config.toml"
run_case deny 'domain: [dependencies] の serde(外部 crate)' \
  'D19 根の外から根を渡すと、cargo は根の .cargo/config.toml を読まずに検査する' run_with_relative_root "$work" ws

newline_root="$workspace
"
place_workspace_b || exit 1
append_to_member domain 'serde = "1"' || exit 1
rm -rf "$newline_root" || exit 1
mv "$workspace" "$newline_root" || exit 1
place_workspace_b || exit 1
run_case deny 'domain: [dependencies] の serde(外部 crate)' \
  'D20 名前が改行で終わる根を渡すと、改行を除いた名前の workspace ではなく渡した根を検査する' run_with_root "$newline_root"
rm -rf "$newline_root" || exit 1

place_workspace_b && place_long_member || exit 1
run_case deny "$long_member_name: 許可表に行が無い crate" \
  'D21 名前が 2000 字のメンバーに外部依存を 40 本持たせ、メタデータから作る行がパイプの容量を超えても、許可表に行が無いことの 1 行を出す' \
  run_with_root "$workspace"

rm -rf "$workspace" "$outside" || exit 1
mkdir -p "$workspace/crates" || exit 1
printf '[workspace]\nmembers = ["crates/domain"]\nresolver = "3"\n' >"$workspace/Cargo.toml" || exit 1
place_member "$workspace/crates/domain" domain || exit 1
run_case pass '' 'D22 どのメンバーも依存を 1 本も持たない workspace は、検査できないとせずに通す' run_with_root "$workspace"

place_workspace_b || exit 1
empty_table_script="$(script_copy_with_allowed_rows_of "$work/empty-table-script" '')" || exit 1
run_case deny 'domain: 許可表に行が無い crate
application: 許可表に行が無い crate
infrastructure: 許可表に行が無い crate
presentation: 許可表に行が無い crate
tightrope: 許可表に行が無い crate' \
  'D23 許可表を空にした写しでは、検査できないとせず、どのメンバーも許可表に行が無い crate として出す' \
  bash "$empty_table_script" "$workspace"

nocasematch_label='D24 BASHOPTS で nocasematch を受け継いで呼んでも、presentation の workspace の外の path 依存 Clap を許可表の clap と読まずに落とす'
if nocasematch_inherited_from_bashopts; then
  place_workspace_b || exit 1
  place_member "$outside" Clap || exit 1
  append_to_member presentation 'Clap = { path = "../../../outside" }' || exit 1
  run_case deny 'presentation: [dependencies] の Clap(外部 crate)' "$nocasematch_label" \
    env BASHOPTS=nocasematch bash "$script" "$workspace"
else
  report_skipped_nocasematch_cases "$nocasematch_label"
fi

rm -rf "$workspace" "$outside" || exit 1
mkdir -p "$workspace" || exit 1
run_case unavailable '' 'E1 根に Cargo.toml が無ければ検査できない' run_with_root "$workspace"

printf '[workspace\n' >"$workspace/Cargo.toml"
run_case unavailable '' 'E2 根の Cargo.toml が TOML として壊れていれば検査できない' run_with_root "$workspace"

printf '[workspace]\nmembers = []\nresolver = "3"\n' >"$workspace/Cargo.toml"
run_case unavailable '' 'E3 メンバー 0 件なら検査できない' run_with_root "$workspace"

rm -f "$workspace/Cargo.toml" || exit 1
run_unavailable_case '^crate-deps: .*cargo metadata が落ちました
^error:' 'E4 根に Cargo.toml が無ければ、crate-deps: から始めて cargo metadata が落ちたことと、cargo の error: を標準エラーに出す' \
  run_with_root "$workspace"

printf '[workspace\n' >"$workspace/Cargo.toml"
run_unavailable_case 'cargo metadata が落ちました
^error:' 'E5 根の Cargo.toml が壊れていれば、cargo metadata が落ちたことと cargo の error: を標準エラーに出す' \
  run_with_root "$workspace"

printf '[workspace]\nmembers = []\nresolver = "3"\n' >"$workspace/Cargo.toml"
run_unavailable_case 'メンバーが 1 つもありません' \
  'E6 メンバー 0 件なら、メンバーが 1 つも無いことを標準エラーに出す' run_with_root "$workspace"

run_unavailable_case '^crate-deps: 根 .*/missing に移れません$' \
  'E7 存在しない根を渡すと、根に移れないことを出して検査できない' run_with_root "$work/missing"
report "crate-deps: 根 $work/missing に移れません" "$(run_with_root "$work/missing" 2>&1 >/dev/null)" \
  'E7b 存在しない根を渡すと、標準エラーには根に移れないことの 1 行だけを出す'

place_workspace_b && place_long_member || exit 1
long_member_label='E8 D21 の workspace を一時ファイルを書けなくして走らせると、許可表に行が無い crate を通さず、cargo metadata から作った行を 1 つも読めないことを出して検査できない'
long_member_metadata="$(cargo metadata --no-deps --format-version 1 --locked --offline \
  --manifest-path "$workspace/Cargo.toml" 2>/dev/null)"
long_member_premise=no
here_string_readable_without_temp_files "$long_member_metadata" &&
  ! here_string_readable_without_temp_files "$(repeated_lines_of "$long_member_dependency_count" "$long_member_name")" &&
  long_member_premise=yes
if [ "$long_member_premise" = no ]; then
  report_skipped_cases '一時ファイルを書けない bash で、その workspace の cargo metadata の出力の here-string が通り、足したメンバーの名前を 40 行並べた here-string が落ちる、が成り立たない' \
    "$long_member_label"
else
  run_unavailable_case "^$(literal_ere_of "crate-deps: $workspace/Cargo.toml の cargo metadata から作った行を 1 つも読めません")\$" \
    "$long_member_label" run_with_unwritable_temp_files bash "$script" "$workspace"
fi

place_workspace_b || exit 1
allowed_rows="$(allowed_rows_of)" || exit 1
[ -n "$allowed_rows" ] || exit 1
repeated_allowed_rows="$(rows_repeated_past_pipe_capacity_of "$allowed_rows")" || exit 1
repeated_table_script="$(script_copy_with_allowed_rows_of "$work/repeated-table-script" "$repeated_allowed_rows")" || exit 1
run_past_capacity_rows_case "$allowed_rows" "$repeated_allowed_rows" allowed_dependencies '許可表 allowed_dependencies を読めません' \
  'E9 許可表の中身をパイプの容量を超えるまで繰り返した写しを、一時ファイルを書けなくして走らせると、許可表に行が無い crate を出さず、許可表を読めないことを出して検査できない' \
  "$repeated_table_script" "$workspace" || exit 1

place_workspace_b || exit 1
failed_metadata_reason="crate-deps: $workspace/Cargo.toml の cargo metadata が落ちました(終了コード 7)"
failing_path_prefix="$(failing_cargo_path_prefix "$work/failing-bin" 'error: fake failure' 'caused by: fake cause')" || exit 1
report "$failed_metadata_reason|error: fake failure|caused by: fake cause|" \
  "$(stderr_in_one_line_of "$failing_path_prefix" "$workspace")" \
  'E10 cargo が標準エラーに 2 行書いて 7 で終わると、標準エラーには終了コード 7 の理由の行と、その後ろに続くその 2 行だけを出す'
silent_failing_path_prefix="$(failing_cargo_path_prefix "$work/silent-failing-bin")" || exit 1
report "$failed_metadata_reason|" "$(stderr_in_one_line_of "$silent_failing_path_prefix" "$workspace")" \
  'E11 cargo が標準エラーに何も書かずに 7 で終わると、標準エラーには終了コード 7 の理由の行 1 行だけを出す'

exit "$cases_failed"
