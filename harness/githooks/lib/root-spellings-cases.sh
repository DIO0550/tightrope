#!/usr/bin/env bash
#
# 根の綴りの判定表。根(とディレクトリ)を引数に受け取る検査が、`<識別子>=<名前>` の形の相対の根と `-`・`<リンク>/..` を含む
# 根を、`./` を付けた同じ木の根と同じに読むかを照らす。これらの形の根を読み違える仕組みと避け方は `root-directory.sh` の冒頭。
#
# 照らす検査は数えて決める。`harness/githooks/lib/*.sh`(`*-cases.sh` を除く)のうち、次のどちらかに当たるものをすべて数える。
# - 使い方の行(`# 使い方: bash harness/githooks/lib/<名前>.sh …`)が `<…>` の引数を取る
# - pre-push の `run_check` の行が `bash harness/githooks/lib/<名前>.sh` で走らせる
# 数えた検査ごとに、下の表 `root_taking_checks`(照らす)か `excluded_checks`(理由を付けて外す)のどちらか 1 つにだけ行を
# 求める。どちらにも行が無い検査・両方に行がある検査・表にあるのに数えなかった検査・理由の無い外す行は NG。2 つの数え方の
# どちらかで数えた検査が 0 件でも NG。
#
# 漏れの倒れる向き: 使い方の行に `<…>` の引数を書いた検査と、pre-push が走らせる検査は、どちらかの表に行を足すまで落ちる
# (使い方の行を `[DIR]` などで書いても、pre-push が走らせれば数える)。数えないのは、pre-push の `run_check` の行に
# `bash harness/githooks/lib/<名前>.sh` の字面が無く、使い方の行も `<…>` で引数を書かない検査だけ。pre-push(CI の harness
# ジョブもこれを走らせる)がその字面で走らせない検査なので、pre-push の外(ワークフローが直に走らせるものなど)で根を
# 受け取っても照らさない。
#
# 照らし方: `root_taking_checks` の検査ごとに、違反を置いた使い捨ての木の根を `wf=x` の名前で置き、その親をカレントにして
# 標準入力を空にして、`./wf=x` を渡した基準の結果と `wf=x` を渡した結果が、終了コード・標準出力・標準エラーとも一致するかを
# 見る。期待(表の 5 列目)は `一致` か `食い違う` で、`食い違う` は読み違える形が残っている検査に、`wf=x` を渡した結果
# (6〜8 列目)と理由(9 列目)を付けて書く。`wf=x` を渡した結果は、終了コード・標準出力・標準エラーで、出力の列は 0 バイト
# なら `空`(改行・NUL だけでも `空` にしない。理由は `cases-allowlist.sh` の `decision_of`)、そうでなければ末尾の改行を除いた
# 出力そのもの(根は揃えない。1 行に書けるものだけ。改行・NUL だけの出力は空の列と一致する(`空` とは一致しない))。
# `食い違う` の行は、基準と食い違うことに加えて、`wf=x` を渡した結果がこの 3 列と一致しなければ NG(読み違えた先で別の
# 理由で失敗しても通らないように)。直って一致すると NG になるので、そのときは 5 列目を `一致` にして 6 列目から後ろを消す。
# 根を出力に出す検査(表の 4 列目が yes)は、比べる前に両方の出力の行頭の `<根>/` と `(<根> の下)` だけを、正規表現ではなく
# 字句で `<根>/` と `(<根> の下)` に揃える。基準が表の 3 列目の終了コードで終わり、標準出力か標準エラーに何かを出すこと(空どうしの一致で通らないこと)も、
# 検査ごとに対照として照らす。
#
# `-` と `<リンク>/..` の照らし方: 根の種類(表の 2 列目)ごとに、違反を置いた本物の木 `$work/<根の種類>/-` と、同じ木に本物に
# 無い違反を足した取り違え用の木 `$work/<根の種類>-link/-` を置き、取り違え用の木の隣に、本物の木の隣の空のディレクトリ
# `$work/<根の種類>/sub` を指すシンボリックリンク `link` を置く。`root_taking_checks` の検査ごとに次の 4 つを照らす。比べ方
# (終了コード・標準出力・標準エラーと、4 列目が yes の検査の根の揃え方)は上の `wf=x` と同じで、基準は P の結果。期待は表に
# 列を持たず、K は `食い違う`、D・L は `一致` に決まっている(D・L で読み違える形が残る検査を表に書くときは、期待の列を足す)。
# - P: 基準。本物の木の親をカレントにして `./-` を渡すと、表の 3 列目の終了コードで、標準出力か標準エラーに何かを出す
# - K: 対照。取り違え用の木の親をカレントにして `./-` を渡すと、基準と食い違う(2 つの木の違いが結果に出る)
# - D: 本物の木の親をカレントにして、OLDPWD を取り違え用の木にして `-` を渡すと、基準と一致する
# - L: 取り違え用の木の親をカレントにして `link/../-` を渡すと、リンク先の親(本物の木の親)の `-` を読み、基準と一致する
#
# 根の種類は 3 つ(表の 2 列目)。どの照らし方も、種類ごとに同じ中身の木を置く。
# - workspace: workspace の根を受け取る検査の木。clippy を走らせない検査には、どれにも違反を 1 つ以上置く。clippy は
#   重いので走らせない。`crates/infrastructure/Cargo.toml` と `crates/domain` の clippy の設定を置かず、clippy を走らせる
#   2 つの検査(`io-outside-driver`・`spawn-outside-thread-driver`)は clippy の前で検査できないとして止まる(基準の終了コードは 2)
# - src: crate の src のディレクトリを受け取る検査の木。実装のファイルの `#[test]` と、上限の行数を超える `tests.rs` を置く
# - workflows: ワークフローのディレクトリを受け取る検査の木。toolchain ファイルの検査より前に cargo を起動するジョブを置く
#
# 使い方: bash harness/githooks/lib/root-spellings-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。cargo と jq を使う(`crate-deps`・`lints-inheritance` が
# cargo metadata を jq で読む)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 照らす検査。1 行 `<検査>|<根の木>|<基準の終了コード>|<根を揃えるか>|<期待>|<wf=x の終了コード>|<wf=x の標準出力>|
# <wf=x の標準エラー>|<理由>`。<検査> は `harness/githooks/lib/<検査>.sh`。<根の木> は workspace / src / workflows。
# <根を揃えるか> は yes / no。<期待> は 一致 / 食い違う。<wf=x の…> と <理由> は、期待が 食い違う の行にだけ書く。
root_taking_checks="$(cat <<'root_taking_checks'
cargo-config-keys|workspace|1|no|一致
chained-conditions|workspace|1|no|一致
comment-style|workspace|1|yes|食い違う|0|空|空|根から組んだパスを awk へそのまま渡す形が残っていて、= を含む相対の根を awk が変数の代入と読み、空の標準入力を読んで違反を出さない
crate-deps|workspace|1|no|一致
driver-public-api|workspace|1|no|一致
folder-deps|workspace|1|no|一致
io-outside-driver|workspace|2|no|一致
lib-users|workspace|1|no|一致
lint-level-attributes|workspace|1|no|一致
lints-inheritance|workspace|1|no|一致
macro-rules|workspace|1|no|一致
nested-value-if|workspace|1|no|一致
rustfmt-config-files|workspace|1|no|一致
spawn-outside-thread-driver|workspace|2|no|一致
test-file-length|src|1|yes|一致
test-placement|src|1|yes|一致
toolchain-check-order|workflows|1|no|一致
toolchain-files|workspace|1|no|一致
workspace-lint-levels|workspace|1|no|一致
root_taking_checks
)"

# 照らさない検査。1 行 `<検査>|<理由>`。
excluded_checks="$(cat <<'excluded_checks'
isolated-clippy|引数に根を取らない。引数は cargo clippy へそのまま渡す引数
rust-checks|引数に根を取らない。引数は走らせる cargo の検査の名前(fmt / clippy / doc / test)
excluded_checks
)"


# 照らす検査を数える

# `$here` の検査(`*-cases.sh` を除く `*.sh`)のうち、使い方の行が `<…>` の引数を取るものの名前(`.sh` を除いたもの)を
# 1 行 1 つで出す。検査を読めなければ、そのパスを標準エラーへ出して 1 を返す。
checks_with_usage_args_of() {
  local file status
  for file in "$here"/*.sh; do
    case "$file" in
      *-cases.sh) continue ;;
    esac
    grep -qE '^# 使い方: bash harness/githooks/lib/[^ ]+\.sh .*<[^>]+>' "$file"
    status=$?
    [ "$status" -le 1 ] || { printf '%s を読めません\n' "$file" >&2; return 1; }
    [ "$status" -eq 0 ] && basename -- "$file" .sh
  done
  return 0
}

# pre-push の `run_check` の行が `bash harness/githooks/lib/<名前>.sh` で走らせる検査(`*-cases.sh` を除く)の名前(`.sh` を
# 除いたもの)を、1 行 1 つで出す。pre-push を読めなければ、そのパスを標準エラーへ出して 1 を返す。
checks_run_by_pre_push_of() {
  local pre_push="$here/../pre-push" names name
  names="$(sed -nE 's|^[[:space:]]*run_check .* bash harness/githooks/lib/([^ /"]+)\.sh([ "].*)?$|\1|p' "$pre_push")" ||
    { printf '%s を読めません\n' "$pre_push" >&2; return 1; }
  while IFS= read -r name; do
    case "$name" in
      '' | *-cases) continue ;;
    esac
    printf '%s\n' "$name"
  done <<<"$names"
}

# 表の行のうち、1 列目が検査の名前と一致する行の数を出す。
#
# $1 表
# $2 検査の名前
row_count_of() {
  local name count=0
  while IFS='|' read -r name _; do
    [ "$name" = "$2" ] && count=$((count + 1))
  done <<<"$1"
  echo "$count"
}

counted=""
if ! with_usage_args="$(checks_with_usage_args_of)"; then
  echo 'NG   使い方の行で <…> の引数を取る検査を数えられなかった'
  cases_failed=1
elif [ -z "$with_usage_args" ]; then
  echo 'NG   使い方の行で <…> の引数を取る検査を 1 つも数えなかった'
  cases_failed=1
fi
if ! run_by_pre_push="$(checks_run_by_pre_push_of)"; then
  echo 'NG   pre-push が走らせる検査を数えられなかった'
  cases_failed=1
elif [ -z "$run_by_pre_push" ]; then
  echo 'NG   pre-push が走らせる検査を 1 つも数えなかった'
  cases_failed=1
fi
counted="$(printf '%s\n%s\n' "$with_usage_args" "$run_by_pre_push" | grep -v '^$' | LC_ALL=C sort -u)"

cases_before=$cases_reported
while IFS= read -r check; do
  [ -n "$check" ] || continue
  rows="$(($(row_count_of "$root_taking_checks" "$check") + $(row_count_of "$excluded_checks" "$check")))"
  report 1 "$rows" "C:$check 数えた検査は、照らす表か外す表のどちらか 1 つにだけ行がある"
done <<<"$counted"
report_cases_ran counted "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r check _; do
  listed=no
  grep -qxF -- "$check" <<<"$counted" && listed=yes
  report yes "$listed" "T:$check 表の検査は、数えた検査"
done <<<"$(printf '%s\n%s\n' "$root_taking_checks" "$excluded_checks")"
report_cases_ran 'root_taking_checks と excluded_checks' "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r check reason; do
  has_reason=no
  [ -n "$reason" ] && has_reason=yes
  report yes "$has_reason" "X:$check 外す行は理由を持つ"
done <<<"$excluded_checks"
report_cases_ran excluded_checks "$cases_before"


# 木を置く

# workspace の木を、渡した根に置く。違反は検査ごとに次のとおり。
# - crate-deps: 許可表に行が無い crate `zz` / lints-inheritance: `[lints]` を持たない domain と zz
# - workspace-lint-levels: 根の Cargo.toml の `allow`
# - chained-conditions・comment-style・lint-level-attributes・macro-rules・nested-value-if: domain の lib.rs
# - driver-public-api: driver.rs が公開 API に出す `std::fs::ReadDir`
# - folder-deps: Cargo.toml を置かない `crates/infrastructure` の `src`(許可表に行が無い場所)
# - cargo-config-keys・toolchain-files・rustfmt-config-files: `nested/` の下の設定ファイル。cargo と rustup はカレント
#   ディレクトリから上の設定ファイルを読むので、根へ移って clippy を走らせる検査が木の手直しで clippy まで進んでも読まないよう、
#   根の直下には置かない
# - lib-users: `rust-lexical.sh` の使う側の一覧に無い `zz-user.sh`。検査の表の lib と使う側の候補のディレクトリは、このリポジトリの
#   その実体が通常のファイルの `*.sh` を同じ根からのパスへ写す(`cases-fixtures.sh` の `place_checked_lib_dir_copies`)
# - io-outside-driver・spawn-outside-thread-driver: 違反の代わりに、`crates/infrastructure/Cargo.toml` と `crates/domain` の
#   clippy の設定を置かず、clippy の前で検査できないとして止める(冒頭)
#
# $1 根
place_workspace_tree() {
  mkdir -p "$1" || return 1
  printf '[workspace]\nmembers = ["crates/domain", "crates/zz"]\nresolver = "3"\n\n[workspace.lints.clippy]\nunwrap_used = "allow"\n' \
    >"$1/Cargo.toml" || return 1
  place_member "$1/crates/domain" domain || return 1
  place_member "$1/crates/zz" zz || return 1
  place_file_under "$1" crates/domain/src/lib.rs <<'RS' || return 1
#[allow(dead_code)]
macro_rules! m {}
fn f() -> bool { a && b && c }
fn g() -> u8 { let x = if a { 1 } else if b { 2 } else { 3 }; x }
// x
RS
  place_file_under "$1" crates/infrastructure/src/driver.rs <<<'pub fn list() -> std::fs::ReadDir { loop {} }' || return 1
  mkdir -p "$1/crates/infrastructure/src/driver" "$1/crates/infrastructure/tests" || return 1
  place_file_under "$1" nested/.cargo/config.toml <<<'x = 1' || return 1
  : >"$1/nested/rust-toolchain.toml" || return 1
  : >"$1/nested/rustfmt.toml" || return 1
  place_script_copies "$here" "$1/harness/githooks/lib" || return 1
  place_checked_lib_dir_copies "$here/lib-users.sh" "$here/../../.." "$1" || return 1
  printf '. "$(dirname -- "$0")/%s"\nx="$%s_awk"\n' rust-lexical.sh rust_lexical >"$1/harness/githooks/lib/zz-user.sh"
}

# src の木を、渡した根に置く。違反は、実装のファイル(lib.rs)の `#[test]`(test-placement)と、上限の行数を超える `m/tests.rs`
# (test-file-length)。
#
# $1 根
place_src_tree() {
  local test_number
  place_file_under "$1" lib.rs <<<$'#[test]\nfn t() {}' || return 1
  for test_number in $(seq 1 120); do
    printf '#[test] fn t%s() {}\n' "$test_number"
  done | place_file_under "$1" m/tests.rs
}

# workflows の木を、渡した根に置く。違反は、toolchain ファイルの検査より前に cargo を起動するジョブ。
#
# $1 根
place_workflows_tree() {
  place_file_under "$1" ci.yml <<'YML'
jobs:
  late:
    steps:
      - run: cargo build
      - run: bash harness/githooks/lib/toolchain-files.sh
YML
}

# 取り違え用の木に、同じ根の種類の本物の木に無い違反を足す。違反は根の種類ごとに次のとおり。
# - workspace
#   - chained-conditions・comment-style・lint-level-attributes・macro-rules・nested-value-if: domain の `decoy.rs`
#   - driver-public-api: driver.rs が公開 API に出す `std::fs::File`
#   - cargo-config-keys・toolchain-files・rustfmt-config-files: `decoy/` の下の設定ファイル(`nested/` と同じく根の直下には置かない)
#   - crate-deps・lints-inheritance: 許可表に行が無く `[lints]` を持たない crate `zy` / workspace-lint-levels: 根の Cargo.toml の
#     `expect_used = "allow"`
#   - folder-deps: 許可表に行が無い場所 `domain/src/decoy` になる domain の `decoy.rs` と、domain の src のシンボリックリンク
#     `decoy-link.rs`
#   - lib-users: `rust-lexical.sh` の使う側の一覧に無い `zy-user.sh`。本物の木にもある `zz-user.sh` は、`rust-lexical.sh` の
#     代わりに `rust-tokens.sh` を読み込む中身に変える(どちらの木のファイルを読んだかが、両方の木にあるファイルでも結果に出る)
#   - io-outside-driver・spawn-outside-thread-driver: 足さない。検査できない理由に根の物理のパスが出るので、木の場所が結果に出る
# - src: 実装のファイル `decoy.rs` の `#[test]` と、上限の行数を超える `n/tests.rs`
# - workflows: toolchain ファイルの検査より前に cargo を起動するジョブを持つ `decoy.yml`
#
# $1 根の種類(workspace / src / workflows)
# $2 取り違え用の木の根
place_decoy_violations() {
  local test_number
  case "$1" in
    workspace)
      place_file_under "$2" crates/domain/src/decoy.rs <<'RS' || return 1
#[allow(unused)]
macro_rules! n {}
fn h() -> bool { d && e && f }
fn i() -> u8 { let y = if d { 1 } else if e { 2 } else { 3 }; y }
// y
RS
      printf 'pub fn other() -> std::fs::File { loop {} }\n' >>"$2/crates/infrastructure/src/driver.rs" || return 1
      place_file_under "$2" decoy/.cargo/config.toml <<<'y = 1' || return 1
      : >"$2/decoy/rust-toolchain" || return 1
      : >"$2/decoy/.rustfmt.toml" || return 1
      printf '[workspace]\nmembers = ["crates/domain", "crates/zz", "crates/zy"]\nresolver = "3"\n\n[workspace.lints.clippy]\nunwrap_used = "allow"\nexpect_used = "allow"\n' \
        >"$2/Cargo.toml" || return 1
      place_member "$2/crates/zy" zy || return 1
      ln -s lib.rs "$2/crates/domain/src/decoy-link.rs" || return 1
      printf '. "$(dirname -- "$0")/%s"\nx="$%s_awk"\n' rust-lexical.sh rust_lexical >"$2/harness/githooks/lib/zy-user.sh" || return 1
      printf '. "$(dirname -- "$0")/%s"\nx="$%s_awk"\n' rust-tokens.sh rust_tokens >"$2/harness/githooks/lib/zz-user.sh"
      ;;
    src)
      place_file_under "$2" decoy.rs <<<$'#[test]\nfn u() {}' || return 1
      for test_number in $(seq 1 130); do
        printf '#[test] fn v%s() {}\n' "$test_number"
      done | place_file_under "$2" n/tests.rs
      ;;
    workflows)
      place_file_under "$2" decoy.yml <<'YML'
jobs:
  later:
    steps:
      - run: cargo test
      - run: bash harness/githooks/lib/toolchain-files.sh
YML
      ;;
    *)
      printf '根の種類 %s の取り違え用の木はありません\n' "$1" >&2
      return 1
      ;;
  esac
}

# 根の種類ごとに、`wf=x` の木と、`-` と `<リンク>/..` を照らす木(冒頭)を置く。
for kind in workspace src workflows; do
  place_"$kind"_tree "$work/$kind/wf=x" || exit 1
  place_"$kind"_tree "$work/$kind/-" || exit 1
  mkdir -p "$work/$kind/sub" || exit 1
  place_"$kind"_tree "$work/$kind-link/-" || exit 1
  place_decoy_violations "$kind" "$work/$kind-link/-" || exit 1
  ln -s "$work/$kind/sub" "$work/$kind-link/link" || exit 1
done


# 照らす

# 根の親をカレントにして、標準入力を空にして根を渡して検査を走らせ、標準出力・標準エラー・終了コードをファイルへ書く。
# OLDPWD を渡せば、検査をその OLDPWD で走らせる。
#
# $1 検査の名前
# $2 根の親
# $3 根の綴り
# $4 書くファイルの頭(`<頭>.stdout`・`<頭>.stderr`・`<頭>.status` に書く)
# $5 検査に渡す OLDPWD(省くと、根の親へ移った後の OLDPWD のまま)
run_check_with_relative_root() {
  local status=0
  (
    cd "$2" || exit
    [ "$#" -lt 5 ] || export OLDPWD="$5"
    bash "$here/$1.sh" "$3" </dev/null
  ) >"$4.stdout" 2>"$4.stderr" || status=$?
  echo "$status" >"$4.status"
}

# 基準の結果の判定を出す。`終了コード <終了コード>` で、標準出力と標準エラーがどちらも空か、改行・NUL だけなら後ろに
# `(何も出さない)` を付ける(比べる `match_decision_of` が末尾の改行を見ないので、改行だけの基準は空どうしの一致と見分けられない)。
#
# $1 結果のファイルの頭
base_decision_of() {
  local decision
  decision="終了コード $(cat "$1.status")"
  [ -n "$(cat "$1.stdout" "$1.stderr")" ] || decision="$decision(何も出さない)"
  echo "$decision"
}

# ファイルの行を出す。根を揃えるなら、行頭の `<根>/` と、行の中の `(<根> の下)` を、字句で `<根>/` と `(<根> の下)` に置き換える。
#
# $1 ファイル
# $2 根の綴り
# $3 根を揃えるか(yes / no)
aligned_lines_of() {
  local line
  if [ "$3" != yes ]; then
    cat "$1"
    return 0
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      "$2/"*) line="<根>/${line#"$2/"}" ;;
    esac
    printf '%s\n' "${line//"($2 の下)"/"(<根> の下)"}"
  done <"$1"
}

# 2 つの結果を照らした判定を出す。すべて一致すれば `一致`、食い違えば、食い違った欄を `・` でつないだ
# `<欄>が食い違う`。
#
# $1 基準の結果のファイルの頭
# $2 照らす結果のファイルの頭
# $3 基準の根の綴り
# $4 照らす根の綴り
# $5 根を揃えるか
match_decision_of() {
  local fields=() stream field joined
  [ "$(cat "$1.status")" = "$(cat "$2.status")" ] || fields+=(終了コード)
  for stream in stdout stderr; do
    [ "$(aligned_lines_of "$1.$stream" "$3" "$5")" = "$(aligned_lines_of "$2.$stream" "$4" "$5")" ] && continue
    case "$stream" in
      stdout) fields+=(標準出力) ;;
      stderr) fields+=(標準エラー) ;;
    esac
  done
  if [ "${#fields[@]}" -eq 0 ]; then
    echo 一致
    return 0
  fi
  joined="${fields[0]}"
  for field in "${fields[@]:1}"; do
    joined="$joined・$field"
  done
  echo "${joined}が食い違う"
}

# 結果を字下げして出す(食い違ったケースの手がかり)。
#
# $1 見出し
# $2 結果のファイルの頭
show_result() {
  printf '       %s: 終了コード %s\n' "$1" "$(cat "$2.status")"
  sed 's/^/         標準出力: /' "$2.stdout" | head -n 5
  sed 's/^/         標準エラー: /' "$2.stderr" | head -n 5
}

# 結果の判定を出す。`終了コード <終了コード>・標準出力 <出力>・標準エラー <出力>` で、出力は 0 バイトなら `空`(改行・NUL
# だけでも `空` にしない。理由は `cases-allowlist.sh` の `decision_of`)、そうでなければ末尾の改行を除いた出力そのもの。
#
# $1 結果のファイルの頭
result_decision_of() {
  local stdout=空 stderr=空
  [ -s "$1.stdout" ] && stdout="$(cat "$1.stdout")"
  [ -s "$1.stderr" ] && stderr="$(cat "$1.stderr")"
  printf '終了コード %s・標準出力 %s・標準エラー %s\n' "$(cat "$1.status")" "$stdout" "$stderr"
}

cases_before=$cases_reported
while IFS='|' read -r check tree base_status align expected target_status target_stdout target_stderr reason; do
  case "$tree" in
    workspace | src | workflows) parent="$work/$tree" ;;
    *)
      report "workspace / src / workflows" "$tree" "R:$check 根の木の綴り"
      continue
      ;;
  esac
  case "$expected" in
    一致) ;;
    食い違う)
      has_reason=no
      [ -n "$reason" ] && has_reason=yes
      report yes "$has_reason" "E:$check 食い違うを期待する行は理由を持つ"
      ;;
    *)
      report "一致 / 食い違う" "$expected" "R:$check 期待の綴り"
      continue
      ;;
  esac
  run_check_with_relative_root "$check" "$parent" ./wf=x "$work/base"
  run_check_with_relative_root "$check" "$parent" wf=x "$work/target"

  base_decision="$(base_decision_of "$work/base")"
  report "終了コード $base_status" "$base_decision" "B:$check 基準(./wf=x)は違反を置いた木で、決まった終了コードで何かを出す"
  [ "$base_decision" = "終了コード $base_status" ] || show_result 基準 "$work/base"

  decision="$(match_decision_of "$work/base" "$work/target" ./wf=x wf=x "$align")"
  outcome=一致
  [ "$decision" = 一致 ] || outcome=食い違う
  report "$expected" "$outcome" "R:$check wf=x を渡した結果を、./wf=x を渡した結果と照らす"
  if [ "$outcome" != "$expected" ]; then
    printf '       %s\n' "$decision"
    show_result '基準(./wf=x)' "$work/base"
    show_result 'wf=x' "$work/target"
  fi
  [ "$expected" = 食い違う ] || continue
  report "終了コード $target_status・標準出力 $target_stdout・標準エラー $target_stderr" "$(result_decision_of "$work/target")" \
    "W:$check 食い違うを期待する行は、wf=x を渡した結果が表の終了コード・標準出力・標準エラーと一致する"
done <<<"$root_taking_checks"
report_cases_ran root_taking_checks "$cases_before"

# 照らす結果を `-` と `<リンク>/..` の基準(`$work/dash-base`。根の綴りは `./-`)と照らし、一致したかを期待と照らして報告する。
# 期待と違えば、食い違った欄と 2 つの結果を出す。
#
# $1 期待(一致 / 食い違う)
# $2 照らす結果のファイルの頭
# $3 照らす根の綴り
# $4 根を揃えるか
# $5 ケース名
report_against_dash_base() {
  local decision outcome=一致
  decision="$(match_decision_of "$work/dash-base" "$2" ./- "$3" "$4")"
  [ "$decision" = 一致 ] || outcome=食い違う
  report "$1" "$outcome" "$5"
  [ "$outcome" = "$1" ] && return 0
  printf '       %s\n' "$decision"
  show_result '基準(./-)' "$work/dash-base"
  show_result "$3" "$2"
}

cases_before=$cases_reported
while IFS='|' read -r check tree base_status align _; do
  case "$tree" in
    workspace | src | workflows) ;;
    *) continue ;;
  esac
  real_parent="$work/$tree"
  decoy_parent="$work/$tree-link"

  run_check_with_relative_root "$check" "$real_parent" ./- "$work/dash-base"
  base_decision="$(base_decision_of "$work/dash-base")"
  report "終了コード $base_status" "$base_decision" "P:$check 基準(./-)は違反を置いた木で、決まった終了コードで何かを出す"
  [ "$base_decision" = "終了コード $base_status" ] || show_result 基準 "$work/dash-base"

  run_check_with_relative_root "$check" "$decoy_parent" ./- "$work/decoy"
  report_against_dash_base 食い違う "$work/decoy" ./- "$align" \
    "K:$check 対照: 取り違え用の木を ./- で渡した結果は、基準と食い違う"

  run_check_with_relative_root "$check" "$real_parent" - "$work/dash" "$decoy_parent/-"
  report_against_dash_base 一致 "$work/dash" - "$align" \
    "D:$check OLDPWD が取り違え用の木を指していても、- を渡した結果は ./- を渡した結果と一致する"

  run_check_with_relative_root "$check" "$decoy_parent" link/../- "$work/link"
  report_against_dash_base 一致 "$work/link" link/../- "$align" \
    "L:$check link/../- を渡した結果は、リンク先の親の - を読み、./- を渡した結果と一致する"
done <<<"$root_taking_checks"
report_cases_ran 'root_taking_checks(- と <リンク>/..)' "$cases_before"

exit "$cases_failed"
