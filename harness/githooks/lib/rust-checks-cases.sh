#!/usr/bin/env bash
#
# cargo の検査(`rust-checks.sh`)の判定表。
#
# ケースごとに path 依存を持つ使い捨てのクレートを組み(ネットワークは使わない)、そのディレクトリを
# カレントにして検査を呼ぶ。1 ケースの結果は次の 4 つを `:` でつないだ要約にして照らす。
#   pass / exit=<n>   検査の終了コードが 0 なら `pass`、0 以外ならその終了コード
#   kept / changed    Cargo.lock が検査の前と同じ中身のまま残ったか(検査の前に無ければ、無いまま残ったか)。
#                     R14 だけは、カレント(メンバー)ではなくワークスペースの根の Cargo.lock
#   locked / -        標準出力か標準エラーに `--locked was passed to prevent this` が出たか
#   hint / hint(行が違う) / -  `harness/deps/resolve.sh` を含む行が、標準エラーの案内の行 1 行だけなら `hint`、どちらの出力にも
#                     無ければ `-`、それ以外なら `hint(行が違う)`。案内の行は、そのクレートの Cargo.toml のパスをシェルの 1 語に
#                     直して `--manifest-path` で名指しするもの(`locked_hint_line_of`)。R10・R11・R14〜R17 だけは
#                     `--manifest-path` の無いもの(同じ関数)、R13 だけはクレートを決められないことを言うもの(`undetermined_crate_hint_line`)
# 例外は次のとおり。G2〜G6 は path 依存を持たないクレートで組み、要約の後ろに ` heading=<見出しの行の全体に当たる行が
# 検査の出力にあるか(`output_line_presence_of` の yes / no / unverifiable)>` を足して照らす。見出しの行は、G2〜G4 は標準エラーの
# 診断の見出し、G5 は標準出力の rustfmt の差分の見出し、G6 は標準出力の落ちたテストの結果の行。G6 はさらに後ろに
# ` failure=<標準エラーに test の失敗の行があるか(同じ綴り)>` を足す。G6b は G6 のクレートを、呼び出し側から
# `CARGO_TERM_QUIET=true` を受け継いだ形で走らせ、要約の後ろに G6 と同じ ` heading=` を足して照らす。G1 は置き場の根で
# (クレートを組まずに)走らせ、`exit=<終了コード> reason=<検査できない理由の行の全体に当たる行が標準エラーにあるか(`line_presence_of` の
# yes / no / unverifiable)>` を照らす(標準出力と、標準エラーのほかの行は照らさない)。G5 は要約の最初の欄
# (`pass / exit=<n>`)と、src/lib.rs が検査の前と同じ中身のまま残ったか(`kept / changed`)を照らす。
# R8 は path 依存も Cargo.lock も持たないクレートで組む。R9 は R4〜R6 と同じ、lock の合ったクレートで組み、手元の
# cargo の代わりに、cargo 1.85〜1.92 の文言で止まる偽の cargo で走らせる。R9b は R9 の標準エラーに、偽の cargo が出した
# 文言があるかを照らす。
# R10 は R1 と同じクレートの中に `harness/githooks/lib/` を組んで検査の写しを隣の `*.sh` ごと置き(検査から見て、クレートが
# リポジトリの根になる)、その写しで走らせる。R11 は R10 と同じ組み方で、`cargo locate-project` だけが落ちる偽の cargo で走らせる。
# R11b は、R11 の検査が起動した偽の cargo が `locate-project` で落ちたかを、偽の cargo の終了コードで照らす。
# R12 はパスに空白・引用符・`$` のあるクレートで組む。R13 は R1 と同じクレート(リポジトリの根でない)で、`cargo locate-project`
# だけが落ちる偽の cargo で走らせる。R14 は、R10 と同じ組み方で検査の写しを置いた根のクレートをワークスペースにし、lock に無い依存を
# 持つメンバーのディレクトリで走らせる。R15 は、R11 と同じ組み方のクレートへのシンボリックリンクをカレントにし、検査の写しもその
# リンクを通るパスで呼ぶ。
# R16・R17 は R10・R11 と同じ組み方で、クレートのディレクトリの名前を改行で終わらせる。R18・R19 は R1 と同じクレート(リポジトリの根で
# ない)を、名前が改行で終わるディレクトリに置く。R16・R18 は、改行を落とした名前の空のディレクトリを隣に置く。
# R20 は検査の写しを置いた根(クレートを組まない)を、`--locked was passed to prevent this` を標準エラーに出して 77 で終わる前に
# 消す偽の cargo で fmt を走らせ、G1 と同じ形(`exit=<終了コード> reason=<…>`)で照らす。
# F1〜F28・G7〜G19・H1〜H5・T1〜T16・M1〜M7・M13・M14 は path 依存を持たないクレートで、
# 呼び出し側から受け継いだビルドの環境変数(`inherited_build_variables`)を外し、ケースの環境変数か設定ファイルを置いて検査を
# 走らせ、検査が見出しの行を出して落ちたかと、その終了コード(`pass / deny exit=<終了コード> / broken exit=<終了コード>`、
# クレートが無ければ `broken`)を照らす。`deny` の終了コードの期待は、fmt が 1、clippy・doc・test が 101。F12
# は、判定が `broken` で始まれば後ろに ` heading=<標準エラーに型エラーの見出し `error[E0308]: mismatched types` の行が
# あるか(`output_line_presence_of` の yes / no / unverifiable)>` を足して照らす。F1〜F25・M1・M2 は本番コードの `unwrap()` を
# workspace の lints で deny にしたクレート、F26〜F28・M3・M4 は crate の clippy.toml で `std::fs::metadata` を禁止した
# クレートで clippy を走らせ、G7〜G19・M6 は公開項目の doc から非公開項目へ intra-doc link を張ったクレートで doc を、
# H1〜H5・M5・M7 は整形されていない src/lib.rs を置いたクレートで fmt を、T1〜T12・T15・T16 は落ちる doctest を
# 持つクレートで、T13・T14・M13・M14 は rustflags で cfg を渡さなければ落ちる単体テストを持ち、その cfg を Cargo.toml の
# check-cfg に登録したクレートで test を走らせる。M2 は先に同じ target で rustc のラッパを挟んだ `cargo clippy` を、M6 は先に
# 同じ target で G17 のプログラムを `RUSTDOC` に渡した `cargo doc` を、T5 は先に同じ target で何もせずに通る rustdoc を
# `RUSTDOC` に渡した `cargo test` を走らせておく。名前に「(塞がなくてよい)」と付けた行は、検査を走らせる側で塞がなくても検査が
# 外れない経路で、落ちる(`deny exit=<終了コード>`)ことを照らす。M1〜M7・M13・M14 は見ない形(検査が外れるのを受け入れた経路。M8〜M12 は
# `rust-checks-toolchain-cases.sh`)で、期待は通る(`pass`)。T14 も期待は通る(`pass`)。
# M13 は runner を置いたディレクトリを PATH の先頭に足し、runner をその名前で渡す。M14 は runner を `[target.<手元の triple>]` の
# 形で、配列の形で書く(`$CARGO_HOME/config.toml` に triple の形や cfg の形の runner があっても、M14 の runner が使われる)。
# F29 は F1 と同じクレートの中に `harness/githooks/lib/` を組んで検査の写しを隣の `*.sh` ごと置き、pre-push と同じくクレートの根を
# カレントにして、検査を `./` の無い相対パスで、`CDPATH=.` を付けて呼ぶ。
# F30 は F1 と同じクレートで、`CARGO_HOME` に手元の cargo-clippy だけを `bin/` に置いたディレクトリを渡し、PATH には
# 手元の PATH から cargo-clippy を持つ要素を除いて cargo と rustc を足した値を渡して、検査を走らせる。
#
# 使い方: bash harness/githooks/lib/rust-checks-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
script="$here/rust-checks.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# lock を作ってから、lock に無い path 依存を Cargo.toml に足したクレートを置き、そのディレクトリを出す。
#
# $1 ケースの名前(置き場のディレクトリ名)
crate_with_unlocked_dep_of() {
  local root="$work/$1"
  place_locked_crate "$root/app" app || exit 1
  add_path_dep "$root/app" "$root/dep" || exit 1
  echo "$root/app"
}

# クレートのディレクトリをカレントにして検査を走らせ、検査の終了コードを返す。検査の標準出力・標準エラーは、クレートの親の
# `stdout`・`stderr` に残す。出力の形は `CARGO_TERM_COLOR=never` と `CARGO_TERM_QUIET=false` で固定する(呼び出し側から
# 受け継いだ値には勝ち、`env` に渡した `<名前>=<値>` には負ける)。
#
# $1 クレートのディレクトリ
# $2 検査の名前(`rust-checks.sh` の第 1 引数)
# $3 以降 検査の前に `env` に渡すもの(外す環境変数の `-u <名前>` と、付ける環境変数の `<名前>=<値>`。省くと何も渡さない)
run_check_in_crate() {
  local crate="$1" check="$2"
  shift 2
  (cd "$crate" && CARGO_TERM_COLOR=never CARGO_TERM_QUIET=false env "$@" bash "$script" "$check") \
    >"$crate/../stdout" 2>"$crate/../stderr"
}

# `--locked` で止まったときに検査が標準エラーに足す、案内の行の全体を出す。
#
# $1 案内の行が `--manifest-path` で名指しする Cargo.toml のパス(シェルの 1 語に直して出す。空なら
#    `--manifest-path` の無い行を出す)
locked_hint_line_of() {
  printf 'rust-checks: Cargo.lock が Cargo.toml の依存と合わない(または無い)ので止めました。lock に足りない依存は bash harness/deps/resolve.sh update --workspace%s で入れてください\n' "${1:+ --manifest-path $(printf '%q' "$1")}"
}

# リポジトリの根でないディレクトリで `--locked` に止められ、検査したクレートの Cargo.toml を `cargo locate-project` で決められない
# ときに、検査が標準エラーに足す案内の行の全体。
undetermined_crate_hint_line='rust-checks: Cargo.lock が Cargo.toml の依存と合わない(または無い)ので止めました。検査したクレートの Cargo.toml を cargo locate-project で決められませんでした。lock に足りない依存は bash harness/deps/resolve.sh update --workspace --manifest-path <クレート>/Cargo.toml の <クレート> を、検査したクレートのディレクトリの絶対パス(空白や $ などの特別な字があれば、シェルの引用符で囲む)に置き換えて入れてください'

# `run_check_in_crate` がクレートの親に残した検査の出力の、`harness/deps/resolve.sh` を含む行を渡した案内の行と照らし、冒頭の要約の
# 4 つ目の欄(`hint` の欄)の値を出す。
#
# $1 クレートのディレクトリ
# $2 案内の行の全体(改行を含まない)
hint_state_of() {
  local mentions
  mentions="$(grep -HF harness/deps/resolve.sh "$1/../stdout" "$1/../stderr")"
  case "$mentions" in
    '') echo - ;;
    "$1/../stderr:$2") echo hint ;;
    *) echo 'hint(行が違う)' ;;
  esac
}

# クレートのディレクトリで検査を走らせ(`run_check_in_crate`)、冒頭の要約を出す。
#
# $1 クレートのディレクトリ
# $2 検査の名前(`rust-checks.sh` の第 1 引数)
# $3 照らす案内の行の全体(改行を含まない。省くと、$1 の Cargo.toml を名指しする `locked_hint_line_of` の行)
outcome_of() {
  local crate="$1" check="$2" hint_line="${3-$(locked_hint_line_of "$1/Cargo.toml")}" status=0 result lock_state=changed locked=- had_lock=no
  [ -e "$crate/Cargo.lock" ] && had_lock=yes
  if [ "$had_lock" = yes ]; then
    cp "$crate/Cargo.lock" "$crate/../Cargo.lock.before" || exit 1
  fi
  run_check_in_crate "$crate" "$check" || status=$?
  result=pass
  [ "$status" -eq 0 ] || result="exit=$status"
  if [ "$had_lock" = yes ]; then
    cmp -s "$crate/../Cargo.lock.before" "$crate/Cargo.lock" && lock_state=kept
  else
    [ -e "$crate/Cargo.lock" ] || lock_state=kept
  fi
  grep -qF -e '--locked was passed to prevent this' "$crate/../stdout" "$crate/../stderr" && locked=locked
  printf '%s:%s:%s:%s' "$result" "$lock_state" "$locked" "$(hint_state_of "$crate" "$hint_line")"
}

# path 依存を Cargo.toml に足してから lock を作り直した(lock が依存と合っている)クレートを置き、そのディレクトリを出す。
#
# $1 ケースの名前(置き場のディレクトリ名)
crate_with_locked_dep_of() {
  local root="$work/$1"
  place_locked_crate "$root/app" app || exit 1
  add_path_dep "$root/app" "$root/dep" || exit 1
  place_lockfile "$root/app" || exit 1
  echo "$root/app"
}

# 依存も Cargo.lock も持たないクレートを置き、そのディレクトリを出す。
#
# $1 ケースの名前(置き場のディレクトリ名)
crate_without_lock_of() {
  local root="$work/$1"
  place_locked_crate "$root/app" app || exit 1
  rm "$root/app/Cargo.lock" || exit 1
  echo "$root/app"
}

# clippy / check / doc / test では cargo 1.85〜1.92 の文言(`the lock file <path>/Cargo.lock needs to be updated but --locked
# was passed to prevent this`)を標準エラーに出して 101 で終わり、それ以外(案内を組むときの `locate-project`)は
# 置いた時点の PATH で見つかる本物の cargo(同じ名前の関数・組み込みは見ない)へ受け取った引数のまま渡す偽の cargo を
# 置き(`cases-fixtures.sh` の `intercepting_program_path_prefix_in`)、PATH の先頭に足す値を出す。
#
# $1 置き場のディレクトリ(その下の `old-cargo-bin/` に置く)
old_cargo_path_prefix() {
  intercepting_program_path_prefix_in "$1/old-cargo-bin" cargo <<'EOF' || exit 1
case "$1" in
  clippy | check | doc | test)
    printf 'error: the lock file %s/Cargo.lock needs to be updated but --locked was passed to prevent this\n' "$PWD" >&2
    exit 101
    ;;
esac
EOF
}

# 依存を持たず、src/lib.rs に渡したソースを置いたクレートを、lock を添えて置き、そのディレクトリを出す。
#
# $1 ケースの名前(置き場のディレクトリ名)
# $2 src/lib.rs の中身
crate_with_source_of() {
  local root="$work/$1"
  place_locked_crate "$root/app" app || exit 1
  printf '%s' "$2" >"$root/app/src/lib.rs" || exit 1
  echo "$root/app"
}

# 公開項目 `shown` の doc から非公開項目 `hidden` へ intra-doc link を張ったクレートを、lock を添えて置き、
# そのディレクトリを出す。
#
# $1 ケースの名前(置き場のディレクトリ名)
crate_with_private_link_of() {
  crate_with_source_of "$1" '/// [`hidden`] を呼ぶ。
pub fn shown() {
    hidden();
}

fn hidden() {}
'
}

# クレートのディレクトリで検査を走らせ(`run_check_in_crate`)、終了コード(0 なら `pass`、0 以外なら `exit=<終了コード>`)と、
# src/lib.rs が検査の前と同じ中身のまま残ったか(`kept / changed`)を `:` でつないで出す。
#
# $1 クレートのディレクトリ
# $2 検査の名前(`rust-checks.sh` の第 1 引数)
source_outcome_of() {
  local crate="$1" check="$2" status=0 result=pass source_state=changed
  cp "$crate/src/lib.rs" "$crate/../lib.rs.before" || exit 1
  run_check_in_crate "$crate" "$check" || status=$?
  [ "$status" -eq 0 ] || result="exit=$status"
  cmp -s "$crate/../lib.rs.before" "$crate/src/lib.rs" && source_state=kept
  printf '%s:%s' "$result" "$source_state"
}

# `run_check_in_crate` がクレートの親に残した検査の出力に、渡した行の全体に当たる行があるかを、`cases-allowlist.sh` の
# `line_presence_of` で出す(`yes` / `no` / `unverifiable`)。
#
# $1 クレートのディレクトリ
# $2 照らす出力(`stdout` / `stderr`)
# $3 照らす行の全体(改行を含まない)
output_line_presence_of() {
  line_presence_of "$1/../$2" "$3"
}

# 置き場の根をカレントにして検査を引数のまま走らせ、終了コードと、渡した理由の行の全体に当たる行が標準エラーにあるか
# (`cases-allowlist.sh` の `line_presence_of` の `yes` / `no` / `unverifiable`)を `exit=<終了コード> reason=<有無>` で出す。
# 検査の標準エラーは `$work/stderr` に残す。
#
# $1 理由の行の全体(改行を含まない)
# $2 以降 `rust-checks.sh` に渡す引数(省くと何も渡さない)
reason_summary_of() {
  local reason="$1" status=0
  shift
  (cd "$work" && bash "$script" "$@") >/dev/null 2>"$work/stderr" || status=$?
  printf 'exit=%s reason=%s\n' "$status" "$(line_presence_of "$work/stderr" "$reason")"
}

# 整形済みのソース。
formatted_source='pub fn one() -> i32 {
    1
}
'

# 整形されていないソース。
unformatted_source='pub fn one()->i32{1}
'

report exit=101:kept:locked:hint "$(outcome_of "$(crate_with_unlocked_dep_of r1)" clippy)" \
  "R1 lock に無い依存があると、clippy は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる"
report exit=101:kept:locked:hint "$(outcome_of "$(crate_with_unlocked_dep_of r2)" doc)" \
  "R2 lock に無い依存があると、doc は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる"
report exit=101:kept:locked:hint "$(outcome_of "$(crate_with_unlocked_dep_of r3)" test)" \
  "R3 lock に無い依存があると、test は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる"
report pass:kept:-:- "$(outcome_of "$(crate_with_locked_dep_of r4)" clippy)" \
  "R4 lock が依存と合っていれば、clippy は lock を書き換えず通る"
report pass:kept:-:- "$(outcome_of "$(crate_with_locked_dep_of r5)" doc)" \
  "R5 lock が依存と合っていれば、doc は lock を書き換えず通る"
report pass:kept:-:- "$(outcome_of "$(crate_with_locked_dep_of r6)" test)" \
  "R6 lock が依存と合っていれば、test は lock を書き換えず通る"
r7="$(crate_with_unlocked_dep_of r7)"
printf '%s' "$formatted_source" >"$r7/src/lib.rs"
report pass:kept:-:- "$(outcome_of "$r7" fmt)" \
  "R7 lock に無い依存があっても、fmt は lock を書き換えず通る"
report exit=101:kept:locked:hint "$(outcome_of "$(crate_without_lock_of r8)" clippy)" \
  "R8 lock が無ければ、clippy は lock を作らず --locked で止まり、resolve.sh を案内して落ちる"
r9="$(crate_with_locked_dep_of r9)"
r9_path_prefix="$(old_cargo_path_prefix "$work/r9")"
report exit=101:kept:locked:hint "$(PATH="$r9_path_prefix$PATH" outcome_of "$r9" clippy)" \
  "R9 cargo 1.85〜1.92 の文言で --locked に止められても、resolve.sh を案内して落ちる"
r9_wording=無い
grep -qF 'needs to be updated but --locked was passed to prevent this' "$r9/../stderr" && r9_wording=旧い文言
report 旧い文言 "$r9_wording" "R9b R9 の標準エラーに、偽の cargo が出した cargo 1.85〜1.92 の文言がある"
r10="$(crate_with_unlocked_dep_of r10)" || exit 1
place_script_copies "$here" "$r10/harness/githooks/lib" || exit 1
report exit=101:kept:locked:hint "$(script="$r10/harness/githooks/lib/rust-checks.sh" outcome_of "$r10" clippy "$(locked_hint_line_of '')")" \
  "R10 リポジトリの根のクレートで --locked に止められると、--manifest-path を付けずに resolve.sh を案内して落ちる"
r11="$(crate_with_unlocked_dep_of r11)" || exit 1
place_script_copies "$here" "$r11/harness/githooks/lib" || exit 1
r11_failing_path_prefix="$(failing_program_path_prefix "$work/r11" cargo locate-project)" || exit 1
# `locate-project` だけが落ちる偽の cargo を受け取った引数のまま走らせ、`locate-project` の終了コードを `locate-project-status` に残す。
r11_locate_project_status="$work/r11/locate-project-status"
echo 起動されていない >"$r11_locate_project_status" || exit 1
place_program "$work/r11/recording-cargo-bin/cargo" <<EOF || exit 1
$(printf '%q' "${r11_failing_path_prefix%:}/cargo") "\$@"
status=\$?
[ "\$1" != locate-project ] || echo "exit=\$status" >$(printf '%q' "$r11_locate_project_status")
exit "\$status"
EOF
report exit=101:kept:locked:hint \
  "$(PATH="$work/r11/recording-cargo-bin:$PATH" script="$r11/harness/githooks/lib/rust-checks.sh" outcome_of "$r11" clippy "$(locked_hint_line_of '')")" \
  "R11 リポジトリの根のクレートで cargo locate-project が落ちても、--manifest-path を付けずに resolve.sh を案内して落ちる"
report exit=2 "$(<"$r11_locate_project_status")" \
  "R11b R11 の検査が起動した偽の cargo は、locate-project で落ちて 2 で終わった"
report exit=101:kept:locked:hint "$(outcome_of "$(crate_with_unlocked_dep_of "r12 it's \$HOME")" clippy)" \
  "R12 クレートのパスに空白・引用符・\$ があっても、--manifest-path のパスをシェルの 1 語に直して resolve.sh を案内して落ちる"
r13="$(crate_with_unlocked_dep_of r13)" || exit 1
r13_failing_path_prefix="$(failing_program_path_prefix "$work/r13" cargo locate-project)" || exit 1
report exit=101:kept:locked:hint \
  "$(PATH="$r13_failing_path_prefix$PATH" outcome_of "$r13" clippy "$undetermined_crate_hint_line")" \
  "R13 根でないクレートで cargo locate-project が落ちると、クレートを決められないことと、--manifest-path で名指しすることを案内して落ちる"
r14="$work/r14/app"
place_locked_crate "$r14" app || exit 1
printf 'members = ["member"]\n' >>"$r14/Cargo.toml" || exit 1
place_member "$r14/member" member || exit 1
place_lockfile "$r14" || exit 1
place_locked_crate "$work/r14/dep" dep || exit 1
place_member "$r14/member" member "dep = { path = \"$work/r14/dep\" }" || exit 1
place_script_copies "$here" "$r14/harness/githooks/lib" || exit 1
# `outcome_of` はカレントの Cargo.lock を比べるので、メンバーから根の lock を比べさせる(cargo はメンバーの Cargo.lock を読まない)。
ln -s ../Cargo.lock "$r14/member/Cargo.lock" || exit 1
report exit=101:kept:locked:hint \
  "$(script="$r14/harness/githooks/lib/rust-checks.sh" outcome_of "$r14/member" clippy "$(locked_hint_line_of '')")" \
  "R14 リポジトリの根がワークスペースで、そのメンバーのディレクトリで --locked に止められると、--manifest-path を付けずに resolve.sh を案内して落ちる"
r15="$(crate_with_unlocked_dep_of r15)" || exit 1
place_script_copies "$here" "$r15/harness/githooks/lib" || exit 1
r15_failing_path_prefix="$(failing_program_path_prefix "$work/r15" cargo locate-project)" || exit 1
r15_link="$work/r15/link-to-app"
ln -s "$r15" "$r15_link" || exit 1
report exit=101:kept:locked:hint \
  "$(PATH="$r15_failing_path_prefix$PATH" script="$r15_link/harness/githooks/lib/rust-checks.sh" outcome_of "$r15_link" clippy "$(locked_hint_line_of '')")" \
  "R15 リポジトリの根のクレートへのシンボリックリンクをカレントにして cargo locate-project が落ちても、--manifest-path を付けずに resolve.sh を案内して落ちる"
newline=$'\n'
r16="$work/r16/app$newline"
mkdir -p "$work/r16/app" || exit 1
place_locked_crate "$r16" app || exit 1
add_path_dep "$r16" "$work/r16/dep" || exit 1
place_script_copies "$here" "$r16/harness/githooks/lib" || exit 1
report exit=101:kept:locked:hint "$(script="$r16/harness/githooks/lib/rust-checks.sh" outcome_of "$r16" clippy "$(locked_hint_line_of '')")" \
  "R16 リポジトリの根のクレートのディレクトリの名前が改行で終わり、改行を落とした名前のディレクトリが隣にあっても、--manifest-path を付けずに resolve.sh を案内して落ちる"
r17="$work/r17/app$newline"
place_locked_crate "$r17" app || exit 1
add_path_dep "$r17" "$work/r17/dep" || exit 1
place_script_copies "$here" "$r17/harness/githooks/lib" || exit 1
r17_failing_path_prefix="$(failing_program_path_prefix "$work/r17" cargo locate-project)" || exit 1
report exit=101:kept:locked:hint \
  "$(PATH="$r17_failing_path_prefix$PATH" script="$r17/harness/githooks/lib/rust-checks.sh" outcome_of "$r17" clippy "$(locked_hint_line_of '')")" \
  "R17 リポジトリの根のクレートのディレクトリの名前が改行で終わり、cargo locate-project が落ちても、--manifest-path を付けずに resolve.sh を案内して落ちる"
r18="$work/r18/app$newline"
mkdir -p "$work/r18/app" || exit 1
place_locked_crate "$r18" app || exit 1
add_path_dep "$r18" "$work/r18/dep" || exit 1
report exit=101:kept:locked:hint "$(outcome_of "$r18" clippy)" \
  "R18 根でないクレートのディレクトリの名前が改行で終わり、改行を落とした名前のディレクトリが隣にあっても、そのクレートの Cargo.toml を名指しして resolve.sh を案内して落ちる"
r19="$work/r19/app$newline"
place_locked_crate "$r19" app || exit 1
add_path_dep "$r19" "$work/r19/dep" || exit 1
report exit=101:kept:locked:hint "$(outcome_of "$r19" clippy)" \
  "R19 根でないクレートのディレクトリの名前が改行で終わっても、クレートを決められないと言わずに、そのクレートの Cargo.toml を名指しして resolve.sh を案内して落ちる"
r20="$work/r20/repo"
place_script_copies "$here" "$r20/harness/githooks/lib" || exit 1
place_program "$work/r20/bin/cargo" <<EOF || exit 1
echo 'error: cannot update the lock file because --locked was passed to prevent this' >&2
rm -rf -- $(printf '%q' "$r20")
exit 77
EOF
report "exit=77 reason=yes" \
  "$(PATH="$work/r20/bin:$PATH" script="$r20/harness/githooks/lib/rust-checks.sh" reason_summary_of 'rust-checks: リポジトリの根を解決できない' fmt)" \
  "R20 --locked で止まった後にリポジトリの根を解決できないと、解決できないことを言って、cargo の終了コードのまま落ちる"

report "exit=2 reason=yes" \
  "$(reason_summary_of 'rust-checks: 検査の名前は fmt / clippy / doc / test のどれかです（受け取った名前: 無し）')" \
  "G1 検査の名前が無ければ、理由の行を出して exit 2"
report "exit=2 reason=yes" \
  "$(reason_summary_of 'rust-checks: 検査の名前は fmt / clippy / doc / test のどれかです（受け取った名前: lint）' lint)" \
  "G1 知らない検査の名前なら、理由の行を出して exit 2"
report "exit=2 reason=yes" \
  "$(TMPDIR="$work/missing-dir" reason_summary_of 'rust-checks: cargo の標準エラーを受ける一時ファイルを作れません' fmt)" \
  "G1 一時ファイルを作れなければ、理由の行を出して exit 2"

# rustdoc が非公開項目への intra-doc link に出す診断の見出しの行の全体(標準エラーに出る)。
private_link_heading='error: public documentation for `shown` links to private item `hidden`'

# `private_link_heading` の行の全体に当たる基本正規表現(`check_decision_of` に渡す。綴りのまま `^…$` で囲む)。綴りに正規表現の
# 特別な字があれば、綴りのままでは組めないので止める。
if [ "$(literal_ere_of "$private_link_heading")" != "$private_link_heading" ]; then
  echo 'NG   private_link_heading に正規表現の特別な字がある(綴りのまま基本正規表現に組めないので、残りのケースを走らせずに止める)'
  exit 1
fi
private_link_diagnostic_pattern="^$private_link_heading\$"

# clippy の `needless_return` が出す診断の見出しの行の全体(標準エラーに出る)。
needless_return_heading='error: unneeded `return` statement'

g2="$(crate_with_private_link_of g2)" || exit 1
g2_outcome="$(outcome_of "$g2" doc)"
report "exit=101:kept:-:- heading=yes" "$g2_outcome heading=$(output_line_presence_of "$g2" stderr "$private_link_heading")" \
  "G2 公開項目の doc から非公開項目へ intra-doc link を張ると、doc は落ちる"
g3="$(crate_with_source_of g3 'pub fn one() -> i32 {
    return 1;
}
')" || exit 1
g3_outcome="$(outcome_of "$g3" clippy)"
report "exit=101:kept:-:- heading=yes" "$g3_outcome heading=$(output_line_presence_of "$g3" stderr "$needless_return_heading")" \
  "G3 lib に clippy の警告があれば clippy は落ち、resolve.sh を案内しない"
g4="$(crate_with_source_of g4 'pub fn one() -> i32 {
    1
}

#[cfg(test)]
mod tests {
    #[test]
    fn one_is_one() {
        assert_eq!(super::one(), 1);
        return;
    }
}
')" || exit 1
g4_outcome="$(outcome_of "$g4" clippy)"
report "exit=101:kept:-:- heading=yes" "$g4_outcome heading=$(output_line_presence_of "$g4" stderr "$needless_return_heading")" \
  "G4 テストにだけ clippy の警告があっても clippy は落ちる"
g5="$(crate_with_source_of g5 "$unformatted_source")" || exit 1
g5_outcome="$(source_outcome_of "$g5" fmt)"
report "exit=1:kept heading=yes" "$g5_outcome heading=$(output_line_presence_of "$g5" stdout "Diff in $g5/src/lib.rs:1:")" \
  "G5 整形されていなければ fmt は落ち、ファイルを書き換えない"
g6="$(crate_with_source_of g6 '#[cfg(test)]
mod tests {
    #[test]
    fn one_is_two() {
        assert_eq!(1, 2);
    }
}
')" || exit 1
# G6 のクレートの落ちるテストの結果の行の全体(標準出力に出る)。
failed_test_line='test tests::one_is_two ... FAILED'

g6_outcome="$(outcome_of "$g6" test)"
g6_outcome+=" heading=$(output_line_presence_of "$g6" stdout "$failed_test_line")"
g6_outcome+=" failure=$(output_line_presence_of "$g6" stderr 'error: test failed, to rerun pass `--lib`')"
report "exit=101:kept:-:- heading=yes failure=yes" "$g6_outcome" \
  "G6 落ちるテストがあれば test は落ちる"
g6b_outcome="$(CARGO_TERM_QUIET=true outcome_of "$g6" test)"
report "exit=101:kept:-:- heading=yes" "$g6b_outcome heading=$(output_line_presence_of "$g6" stdout "$failed_test_line")" \
  "G6b CARGO_TERM_QUIET=true を受け継いで走らせても、落ちるテストの結果の行を出して test は落ちる"

host="$(rustc -vV | sed -n 's/^host: //p')"
if [ -z "$host" ]; then
  echo 'NG   rustc -vV から手元の host の triple を読めなかった(triple を名前に含む環境変数を外して走らせる、残りのケースを走らせずに止める)'
  exit 1
fi
host_target_prefix="CARGO_TARGET_$(printf '%s' "$host" | tr 'a-z-' 'A-Z_')"
host_rustflags_variable="${host_target_prefix}_RUSTFLAGS"
host_rustdocflags_variable="${host_target_prefix}_RUSTDOCFLAGS"
host_runner_variable="${host_target_prefix}_RUNNER"

# 本番コードの `unwrap()` を workspace の lints で deny にし、src/lib.rs に渡したソースを置いたクレートを、lock を添えて
# 置き、そのディレクトリを出す。
#
# $1 ケースの名前(置き場のディレクトリ名)
# $2 src/lib.rs の中身
crate_with_denied_unwrap_of() {
  local crate
  crate="$(crate_with_source_of "$1" "$2")" || exit 1
  printf '\n[workspace.lints.clippy]\nunwrap_used = "deny"\n\n[lints]\nworkspace = true\n' >>"$crate/Cargo.toml" || exit 1
  echo "$crate"
}

# `unwrap_used` が `Option` の `unwrap()` に出す診断の見出しの行。行頭の `error:` はソースの抜粋(行番号の欄が付く)には出ない。
unwrap_diagnostic_pattern='^error: used `unwrap()` on an `Option` value$'

# 呼び出し側から受け継ぐと、ケースの判定を変えうる環境変数。ケースごとの target を `<クレート>/target` にするため、
# target の置き場の変数も含める。
inherited_build_variables=(
  RUSTFLAGS CARGO_ENCODED_RUSTFLAGS CARGO_BUILD_RUSTFLAGS "$host_rustflags_variable"
  RUSTDOCFLAGS CARGO_ENCODED_RUSTDOCFLAGS CARGO_BUILD_RUSTDOCFLAGS "$host_rustdocflags_variable"
  RUSTC_WRAPPER CARGO_BUILD_RUSTC_WRAPPER RUSTC_WORKSPACE_WRAPPER CARGO_BUILD_RUSTC_WORKSPACE_WRAPPER
  RUSTC CARGO_BUILD_RUSTC CARGO CARGO_ALIAS_CLIPPY CARGO_ALIAS_CHECK CLIPPY_ARGS CLIPPY_CONF_DIR
  RUSTDOC CARGO_BUILD_RUSTDOC RUSTFMT CARGO_ALIAS_FMT "$host_runner_variable"
  CARGO_TARGET_DIR CARGO_BUILD_TARGET_DIR
)
# `env` に渡す、`inherited_build_variables` を 1 つずつ外す引数(`-u <名前>` の並び)。
unset_inherited_build_variables=()
for variable in "${inherited_build_variables[@]}"; do
  unset_inherited_build_variables+=(-u "$variable")
done

# 呼び出し側から受け継いだ `inherited_build_variables` を外し、渡した環境変数を付けて、クレートのディレクトリで検査を走らせ
# (`run_check_in_crate`)、判定を出す。
#   pass    検査が exit 0
#   deny exit=<検査の終了コード>    検査が落ち、標準出力か標準エラーに見出しの行($2)がある
#   broken exit=<検査の終了コード>  検査が見出しの行を出さずに落ちた(型エラーなど別の理由で落ちたときを含む)
#   broken  クレートのディレクトリが無い
#
# $1 検査の名前(`rust-checks.sh` の第 1 引数)
# $2 見出しの行の正規表現(`grep` に渡す)
# $3 クレートのディレクトリ
# $4 以降 付ける環境変数(`<名前>=<値>`)
check_decision_of() {
  local check="$1" pattern="$2" crate="$3" status=0 decision=broken
  shift 3
  if [ ! -d "$crate" ]; then
    echo broken
    return 0
  fi
  run_check_in_crate "$crate" "$check" "${unset_inherited_build_variables[@]}" "$@" || status=$?
  if [ "$status" -eq 0 ]; then
    echo pass
    return 0
  fi
  grep -q "$pattern" "$crate/../stdout" "$crate/../stderr" && decision=deny
  echo "$decision exit=$status"
}

# clippy の検査を走らせ、`unwrap_used` の診断(`unwrap_diagnostic_pattern`)で判定を出す(`check_decision_of`)。
#
# $1 クレートのディレクトリ
# $2 以降 付ける環境変数(`<名前>=<値>`)
unwrap_decision_of() {
  check_decision_of clippy "$unwrap_diagnostic_pattern" "$@"
}

# 本番コードで `unwrap()` を使うソース。
unwrap_source='pub fn first(values: &[i32]) -> i32 {
    *values.first().unwrap()
}
'

# `unwrap()` を使わないソース。
unwrap_free_source='pub fn first(values: &[i32]) -> Option<&i32> {
    values.first()
}
'

f1="$(crate_with_denied_unwrap_of f1 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f1")" \
  "F1 環境変数も設定ファイルの rustflags も無ければ、deny にした本番コードの unwrap() で clippy が落ちる"
f2="$(crate_with_denied_unwrap_of f2 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f2" RUSTFLAGS='-A clippy::unwrap_used')" \
  "F2 RUSTFLAGS='-A clippy::unwrap_used' でも、deny にした unwrap() で clippy が落ちる"
f3="$(crate_with_denied_unwrap_of f3 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f3" RUSTFLAGS='--cap-lints=warn')" \
  "F3 RUSTFLAGS='--cap-lints=warn' でも、deny にした unwrap() で clippy が落ちる"
f4="$(crate_with_denied_unwrap_of f4 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f4" CARGO_ENCODED_RUSTFLAGS='-Aclippy::unwrap_used')" \
  "F4 CARGO_ENCODED_RUSTFLAGS=-Aclippy::unwrap_used でも、deny にした unwrap() で clippy が落ちる"
f5="$(crate_with_denied_unwrap_of f5 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f5" CARGO_BUILD_RUSTFLAGS='-A clippy::unwrap_used')" \
  "F5 CARGO_BUILD_RUSTFLAGS='-A clippy::unwrap_used' でも、deny にした unwrap() で clippy が落ちる"
f6="$(crate_with_denied_unwrap_of f6 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f6" "$host_rustflags_variable=-A clippy::unwrap_used")" \
  "F6 CARGO_TARGET_<手元の triple>_RUSTFLAGS='-A clippy::unwrap_used' でも、deny にした unwrap() で clippy が落ちる"
f7="$(crate_with_denied_unwrap_of f7 "$unwrap_source")" || exit 1
mkdir -p "$f7/.cargo" || exit 1
printf '[build]\nrustflags = ["-A", "clippy::unwrap_used"]\n' >"$f7/.cargo/config.toml" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f7")" \
  "F7 .cargo/config.toml の [build] rustflags に -A を書いても、deny にした unwrap() で clippy が落ちる"
f8="$(crate_with_denied_unwrap_of f8 "$unwrap_source")" || exit 1
mkdir -p "$f8/.cargo" || exit 1
printf "[target.'cfg(all())']\nrustflags = [\"--cap-lints\", \"allow\"]\n" >"$f8/.cargo/config.toml" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f8")" \
  "F8 .cargo/config.toml の [target.'cfg(all())'] rustflags に --cap-lints allow を書いても、deny にした unwrap() で clippy が落ちる"
f9="$(crate_with_denied_unwrap_of f9 "$unwrap_free_source")" || exit 1
report pass "$(unwrap_decision_of "$f9" RUSTFLAGS='-A clippy::unwrap_used')" \
  "F9 unwrap() を使わなければ、RUSTFLAGS に -A を渡しても clippy は通る"
f10="$(crate_with_denied_unwrap_of f10 "$unwrap_source")" || exit 1
mkdir -p "$f10/.cargo" || exit 1
printf 'include = ["../extra.toml"]\n' >"$f10/.cargo/config.toml" || exit 1
printf '[build]\nrustflags = ["-A", "clippy::unwrap_used"]\n' >"$f10/extra.toml" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f10")" \
  "F10 .cargo/config.toml の include が読む先の rustflags に -A を書いても、deny にした unwrap() で clippy が落ちる"
f11="$(crate_with_denied_unwrap_of f11 "$unwrap_source")" || exit 1
mkdir -p "$work/f11/.cargo" || exit 1
printf '[build]\nrustflags = ["-A", "clippy::unwrap_used"]\n' >"$work/f11/.cargo/config.toml" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f11")" \
  "F11 クレートより上の階層の .cargo/config.toml の rustflags に -A を書いても、deny にした unwrap() で clippy が落ちる"
# 型が合わず、エラーの抜粋に語 `unwrap_used` が出るソース。
mistyped_source='pub fn lint_name() -> i32 {
    "unwrap_used"
}
'
f12="$(crate_with_denied_unwrap_of f12 "$mistyped_source")" || exit 1
f12_decision="$(unwrap_decision_of "$f12")"
mismatched_types_heading="$(output_line_presence_of "$f12" stderr 'error[E0308]: mismatched types')"
[[ "$f12_decision" == broken* ]] && f12_decision+=" heading=$mismatched_types_heading"
report "broken exit=101 heading=yes" "$f12_decision" \
  "F12 型エラーで落ちれば、エラーの抜粋に unwrap_used の語があっても deny と数えない"

# 受け取った引数のまま次のプログラムを起動し、末尾に `-A clippy::unwrap_used` を足す rustc のラッパ。
allow_unwrap_wrapper="$work/wrappers/allow-unwrap"
place_program "$allow_unwrap_wrapper" <<<'exec "$@" -A clippy::unwrap_used' || exit 1

# clippy / check の別名に渡す値。診断を出さずに通る `cargo test --no-run` にする。
test_no_run_alias='test --no-run'

f13="$(crate_with_denied_unwrap_of f13 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f13" RUSTC_WRAPPER="$allow_unwrap_wrapper")" \
  "F13 RUSTC_WRAPPER に -A clippy::unwrap_used を足すラッパを渡しても、deny にした unwrap() で clippy が落ちる"
f14="$(crate_with_denied_unwrap_of f14 "$unwrap_source")" || exit 1
place_cargo_config "$f14" <<<"$(printf '[build]\nrustc-wrapper = "%s"' "$allow_unwrap_wrapper")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f14")" \
  "F14 .cargo/config.toml の [build] rustc-wrapper に同じラッパを書いても、deny にした unwrap() で clippy が落ちる"
f15="$(crate_with_denied_unwrap_of f15 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f15" CARGO_BUILD_RUSTC_WRAPPER="$allow_unwrap_wrapper")" \
  "F15 CARGO_BUILD_RUSTC_WRAPPER に同じラッパを渡しても、deny にした unwrap() で clippy が落ちる"
f16="$(crate_with_denied_unwrap_of f16 "$unwrap_source")" || exit 1
place_cargo_config "$f16" <<<"$(printf '[alias]\nclippy = "%s"' "$test_no_run_alias")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f16")" \
  "F16 .cargo/config.toml の [alias] で clippy を test --no-run にしても、deny にした unwrap() で clippy が落ちる"
f17="$(crate_with_denied_unwrap_of f17 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f17" CARGO_ALIAS_CLIPPY="$test_no_run_alias")" \
  "F17 CARGO_ALIAS_CLIPPY='test --no-run' でも、deny にした unwrap() で clippy が落ちる"
f18="$(crate_with_denied_unwrap_of f18 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f18" CARGO=/bin/true)" \
  "F18 CARGO=/bin/true でも、deny にした unwrap() で clippy が落ちる"
f19="$(crate_with_denied_unwrap_of f19 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f19" RUSTC_WORKSPACE_WRAPPER="$allow_unwrap_wrapper")" \
  "F19 (塞がなくてよい)RUSTC_WORKSPACE_WRAPPER に同じラッパを渡しても、deny にした unwrap() で clippy が落ちる"
f20="$(crate_with_denied_unwrap_of f20 "$unwrap_source")" || exit 1
place_cargo_config "$f20" <<<"$(printf '[build]\nrustc-workspace-wrapper = "%s"' "$allow_unwrap_wrapper")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f20")" \
  "F20 (塞がなくてよい).cargo/config.toml の [build] rustc-workspace-wrapper に同じラッパを書いても、deny にした unwrap() で clippy が落ちる"
f21="$(crate_with_denied_unwrap_of f21 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f21" CARGO_BUILD_RUSTC_WORKSPACE_WRAPPER="$allow_unwrap_wrapper")" \
  "F21 (塞がなくてよい)CARGO_BUILD_RUSTC_WORKSPACE_WRAPPER に同じラッパを渡しても、deny にした unwrap() で clippy が落ちる"
f22="$(crate_with_denied_unwrap_of f22 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f22" CLIPPY_ARGS='-A__CLIPPY_HACKERY__clippy::unwrap_used__CLIPPY_HACKERY__')" \
  "F22 (塞がなくてよい)環境変数の CLIPPY_ARGS に -A clippy::unwrap_used を渡しても、deny にした unwrap() で clippy が落ちる"
f23="$(crate_with_denied_unwrap_of f23 "$unwrap_source")" || exit 1
place_cargo_config "$f23" <<<"$(printf '[alias]\ncheck = "%s"' "$test_no_run_alias")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f23")" \
  "F23 (塞がなくてよい).cargo/config.toml の [alias] で check を test --no-run にしても、deny にした unwrap() で clippy が落ちる"
f24="$(crate_with_denied_unwrap_of f24 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f24" CARGO_ALIAS_CHECK="$test_no_run_alias")" \
  "F24 (塞がなくてよい)CARGO_ALIAS_CHECK='test --no-run' でも、deny にした unwrap() で clippy が落ちる"
# 受け取った引数の後ろに渡した引数を足して、手元の道具(PATH で `command -v` が見つけるもの)を起動するプログラムを置く。
# 手元の道具が見つからなければ理由を出して、置けなければそのまま、exit 1 で止める。
#
# $1 道具の名前
# $2 置くパス(ファイル名を道具の名前にすると、手元の道具と同じ名前のプログラムになる)
# $3 以降 受け取った引数の後ろに足す引数
place_tool_with_appended_args() {
  local tool="$1" path="$2" real_tool
  shift 2
  if ! real_tool="$(command -v "$tool")"; then
    echo "NG   手元の $tool が PATH に見つからなかった($path を置けないので、残りのケースを走らせずに止める)"
    exit 1
  fi
  place_program "$path" <<<"exec $(printf '%q' "$real_tool") \"\$@\" $(printf '%q ' "$@")" || exit 1
}

# 名前が `rustc` で、手元の rustc に `-A clippy::unwrap_used` を足して起動するプログラム。
allow_unwrap_rustc="$work/named-rustc/rustc"
place_tool_with_appended_args rustc "$allow_unwrap_rustc" -A clippy::unwrap_used
f25="$(crate_with_denied_unwrap_of f25 "$unwrap_source")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f25" RUSTC="$allow_unwrap_rustc")" \
  "F25 (塞がなくてよい)RUSTC に -A clippy::unwrap_used を足す rustc という名前のプログラムを渡しても、deny にした unwrap() で clippy が落ちる"

# `disallowed_methods` が `std::fs::metadata` に出す診断の見出しの行。
disallowed_method_diagnostic_pattern='^error: use of a disallowed method `std::fs::metadata`$'

# `std::fs::metadata` を呼ぶ src/lib.rs と、それを禁止する clippy.toml を置いたクレートを、lock を添えて置き、
# そのディレクトリを出す。
#
# $1 ケースの名前(置き場のディレクトリ名)
crate_with_disallowed_method_of() {
  local crate
  crate="$(crate_with_source_of "$1" 'pub fn present(path: &str) -> bool {
    std::fs::metadata(path).is_ok()
}
')" || exit 1
  printf 'disallowed-methods = ["std::fs::metadata"]\n' >"$crate/clippy.toml" || exit 1
  echo "$crate"
}

# clippy の検査を走らせ、`std::fs::metadata` の禁止の診断(`disallowed_method_diagnostic_pattern`)で判定を出す
# (`check_decision_of`)。
#
# $1 クレートのディレクトリ
# $2 以降 付ける環境変数(`<名前>=<値>`)
disallowed_method_decision_of() {
  check_decision_of clippy "$disallowed_method_diagnostic_pattern" "$@"
}

# clippy の設定ファイルを持たないディレクトリと、`CLIPPY_CONF_DIR` をそこへ差し替える rustc のラッパ(`place_empty_config_wrapper`)。
empty_config_dir="$work/empty-config"
empty_config_wrapper="$work/wrappers/empty-config"
place_empty_config_wrapper "$empty_config_wrapper" "$empty_config_dir" || exit 1

f26="$(crate_with_disallowed_method_of f26)" || exit 1
report 'deny exit=101' "$(disallowed_method_decision_of "$f26")" \
  "F26 環境変数も設定ファイルも無ければ、crate の clippy.toml で禁止した std::fs::metadata で clippy が落ちる"
f27="$(crate_with_disallowed_method_of f27)" || exit 1
report 'deny exit=101' "$(disallowed_method_decision_of "$f27" CLIPPY_CONF_DIR="$empty_config_dir")" \
  "F27 CLIPPY_CONF_DIR に clippy の設定ファイルの無いディレクトリを渡しても、禁止した std::fs::metadata で clippy が落ちる"
f28="$(crate_with_disallowed_method_of f28)" || exit 1
report 'deny exit=101' "$(disallowed_method_decision_of "$f28" RUSTC_WRAPPER="$empty_config_wrapper")" \
  "F28 RUSTC_WRAPPER に CLIPPY_CONF_DIR を差し替えるラッパを渡しても、禁止した std::fs::metadata で clippy が落ちる"

# CDPATH が設定された環境。pre-push と同じく、クレートの根をカレントにして、検査を相対パスで呼ぶ(`script` を相対パスに差し替える)。
# 検査の写しは、隣の `*.sh` ごと置く。
f29="$(crate_with_denied_unwrap_of f29 "$unwrap_source")" || exit 1
place_script_copies "$here" "$f29/harness/githooks/lib" || exit 1
report 'deny exit=101' "$(script=harness/githooks/lib/rust-checks.sh unwrap_decision_of "$f29" CDPATH=.)" \
  "F29 CDPATH=. を付けて、pre-push と同じく ./ の無い相対パスで呼んでも、deny にした unwrap() で clippy が落ちる"

# `<置き場>/cargo-home/bin/` に手元の cargo-clippy へのリンクを置く(`CARGO_HOME` に `<置き場>/cargo-home` を渡して使う)。
#
# $1 置き場のディレクトリ
place_cargo_home_with_clippy() {
  place_program_links "$1/cargo-home/bin" cargo-clippy
}

# 手元の PATH から cargo-clippy の実行ファイルを持つ要素を除き、手元の cargo と rustc へのリンクを置いたディレクトリ
# (`<置き場>/tools/`)を先頭に足した PATH の値を出す。
#
# $1 置き場のディレクトリ
path_without_cargo_clippy_of() {
  local directory path_value="$1/tools"
  local -a directories=()
  place_program_links "$1/tools" cargo rustc || exit 1
  IFS=: read -ra directories <<<"$PATH"
  for directory in "${directories[@]}"; do
    [ -x "${directory:-.}/cargo-clippy" ] && continue
    path_value="$path_value:$directory"
  done
  printf '%s' "$path_value"
}

f30="$(crate_with_denied_unwrap_of f30 "$unwrap_source")" || exit 1
place_cargo_home_with_clippy "$work/f30" || exit 1
f30_path="$(path_without_cargo_clippy_of "$work/f30")" || exit 1
report 'deny exit=101' "$(unwrap_decision_of "$f30" CARGO_HOME="$work/f30/cargo-home" PATH="$f30_path")" \
  "F30 cargo-clippy が PATH に無く \$CARGO_HOME/bin にだけあっても、deny にした unwrap() で clippy が落ちる"

# 呼び出し側から受け継いだ `inherited_build_variables` を外し、クレートのディレクトリをカレントにして、ケースの前準備の
# コマンドを走らせる。落ちたら、理由と前準備の標準エラーを出して exit 1 で止める。
#
# $1 ケースの名前(止めるときの文に入れる)
# $2 クレートのディレクトリ(前準備の標準エラーはその親の `prepare-stderr` に置く)
# $3 前準備の説明(止めるときの文に入れる)
# $4 以降 `env` に渡すもの(付ける環境変数(`<名前>=<値>`)と、その後ろに走らせるコマンド)
run_case_preparation() {
  local case_name="$1" crate="$2" description="$3"
  shift 3
  if ! (cd "$crate" && env "${unset_inherited_build_variables[@]}" "$@") >/dev/null 2>"$crate/../prepare-stderr"; then
    echo "NG   $case_name の前準備($description)が落ちた($case_name を走らせずに止める)。標準エラー:"
    cat "$crate/../prepare-stderr"
    exit 1
  fi
}

m1="$(crate_with_denied_unwrap_of m1 "$unwrap_source")" || exit 1
place_cargo_config "$m1" <<<'[env]
CLIPPY_ARGS = { value = "-A__CLIPPY_HACKERY__clippy::unwrap_used__CLIPPY_HACKERY__", force = true }' || exit 1
report pass "$(unwrap_decision_of "$m1")" \
  "M1 (見ない形).cargo/config.toml の [env] で CLIPPY_ARGS を force すると、deny にした unwrap() があっても clippy は通る"
m2="$(crate_with_denied_unwrap_of m2 "$unwrap_source")" || exit 1
run_case_preparation M2 "$m2" 'F13 のラッパを挟んだ cargo clippy' \
  CARGO_ENCODED_RUSTFLAGS= RUSTC_WRAPPER="$allow_unwrap_wrapper" cargo clippy --locked --all-targets -- -D warnings
report pass "$(unwrap_decision_of "$m2")" \
  "M2 (見ない形)同じ target に、同じ引数で F13 のラッパを挟んだ cargo clippy の結果が残っていると、clippy は通る"
m3="$(crate_with_disallowed_method_of m3)" || exit 1
place_cargo_config "$m3" <<<"$(printf '[env]\nCLIPPY_CONF_DIR = { value = "%s", force = true }' "$empty_config_dir")" || exit 1
report pass "$(disallowed_method_decision_of "$m3")" \
  "M3 (見ない形).cargo/config.toml の [env] で CLIPPY_CONF_DIR を force すると、禁止した std::fs::metadata があっても clippy は通る"
m4="$(crate_with_disallowed_method_of m4)" || exit 1
place_cargo_config "$m4" <<<"$(printf '[env]\nCLIPPY_CONF_DIR = "%s"' "$empty_config_dir")" || exit 1
report pass "$(disallowed_method_decision_of "$m4")" \
  "M4 (見ない形).cargo/config.toml の [env] の CLIPPY_CONF_DIR は force が無くても、禁止した std::fs::metadata があっても clippy は通る"

# doc の検査を走らせ、非公開項目への intra-doc link の診断(`private_link_diagnostic_pattern`)で判定を出す
# (`check_decision_of`)。
#
# $1 クレートのディレクトリ
# $2 以降 付ける環境変数(`<名前>=<値>`)
private_link_decision_of() {
  check_decision_of doc "$private_link_diagnostic_pattern" "$@"
}

# 受け取った引数のまま次のプログラムを起動し、末尾に `-A rustdoc::private_intra_doc_links` を足すラッパ。
allow_private_link_wrapper="$work/wrappers/allow-private-link"
place_program "$allow_private_link_wrapper" <<<'exec "$@" -A rustdoc::private_intra_doc_links' || exit 1

g7="$(crate_with_private_link_of g7)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g7")" \
  "G7 環境変数も設定ファイルの rustdocflags も無ければ、非公開項目への intra-doc link で doc が落ちる"
g8="$(crate_with_private_link_of g8)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g8" CARGO_ENCODED_RUSTDOCFLAGS=)" \
  "G8 CARGO_ENCODED_RUSTDOCFLAGS を空で渡しても、非公開項目への intra-doc link で doc が落ちる"
g9="$(crate_with_private_link_of g9)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g9" CARGO_ENCODED_RUSTDOCFLAGS=-Arustdoc::private_intra_doc_links)" \
  "G9 CARGO_ENCODED_RUSTDOCFLAGS=-Arustdoc::private_intra_doc_links でも、非公開項目への intra-doc link で doc が落ちる"
g10="$(crate_with_private_link_of g10)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g10" RUSTDOCFLAGS='-A rustdoc::private_intra_doc_links')" \
  "G10 RUSTDOCFLAGS='-A rustdoc::private_intra_doc_links' でも、非公開項目への intra-doc link で doc が落ちる"
g11="$(crate_with_private_link_of g11)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g11" CARGO_BUILD_RUSTDOCFLAGS='-A rustdoc::private_intra_doc_links')" \
  "G11 CARGO_BUILD_RUSTDOCFLAGS='-A rustdoc::private_intra_doc_links' でも、非公開項目への intra-doc link で doc が落ちる"
g12="$(crate_with_private_link_of g12)" || exit 1
place_cargo_config "$g12" <<<'[build]
rustdocflags = ["-A", "rustdoc::private_intra_doc_links"]' || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g12")" \
  "G12 .cargo/config.toml の [build] rustdocflags に -A を書いても、非公開項目への intra-doc link で doc が落ちる"
g13="$(crate_with_private_link_of g13)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g13" RUSTC_WRAPPER="$allow_private_link_wrapper")" \
  "G13 (塞がなくてよい)RUSTC_WRAPPER に -A rustdoc::private_intra_doc_links を足すラッパを渡しても、非公開項目への intra-doc link で doc が落ちる"
g14="$(crate_with_private_link_of g14)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g14" RUSTC_WORKSPACE_WRAPPER="$allow_private_link_wrapper")" \
  "G14 (塞がなくてよい)RUSTC_WORKSPACE_WRAPPER に同じラッパを渡しても、非公開項目への intra-doc link で doc が落ちる"
g15="$(crate_with_private_link_of g15)" || exit 1
place_cargo_config "$g15" <<<"$(printf '[target.%s]\nrustdocflags = ["-A", "rustdoc::private_intra_doc_links"]' "$host")" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g15")" \
  "G15 .cargo/config.toml の [target.<手元の triple>] rustdocflags に -A を書いても、非公開項目への intra-doc link で doc が落ちる"
g16="$(crate_with_private_link_of g16)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g16" "$host_rustdocflags_variable=-A rustdoc::private_intra_doc_links")" \
  "G16 CARGO_TARGET_<手元の triple>_RUSTDOCFLAGS='-A rustdoc::private_intra_doc_links' でも、非公開項目への intra-doc link で doc が落ちる"

# 名前が `rustdoc` で、手元の rustdoc に `-A rustdoc::private_intra_doc_links` を足して起動するプログラム。
allow_private_link_rustdoc="$work/named-rustdoc/rustdoc"
place_tool_with_appended_args rustdoc "$allow_private_link_rustdoc" -A rustdoc::private_intra_doc_links

g17="$(crate_with_private_link_of g17)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g17" RUSTDOC="$allow_private_link_rustdoc")" \
  "G17 RUSTDOC に -A rustdoc::private_intra_doc_links を足す rustdoc という名前のプログラムを渡しても、非公開項目への intra-doc link で doc が落ちる"
g18="$(crate_with_private_link_of g18)" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g18" CARGO_BUILD_RUSTDOC="$allow_private_link_rustdoc")" \
  "G18 CARGO_BUILD_RUSTDOC に同じプログラムを渡しても、非公開項目への intra-doc link で doc が落ちる"
g19="$(crate_with_private_link_of g19)" || exit 1
place_cargo_config "$work/g19" <<<"$(printf '[build]\nrustdoc = "%s"' "$allow_private_link_rustdoc")" || exit 1
report 'deny exit=101' "$(private_link_decision_of "$g19")" \
  "G19 クレートより上の階層の .cargo/config.toml の [build] rustdoc に同じプログラムを書いても、非公開項目への intra-doc link で doc が落ちる"

# rustfmt が整形されていない src/lib.rs に出す差分の見出しの行(標準出力に出る)。
unformatted_heading_pattern='^Diff in .*/src/lib\.rs:1:$'

# fmt の検査を走らせ、整形されていない差分の見出し(`unformatted_heading_pattern`)で判定を出す(`check_decision_of`)。
#
# $1 クレートのディレクトリ
# $2 以降 付ける環境変数(`<名前>=<値>`)
unformatted_decision_of() {
  check_decision_of fmt "$unformatted_heading_pattern" "$@"
}

# fmt の別名に渡す値。`test_no_run_alias` の後ろに `--` を足し、検査が渡す `--check` を cargo test に読ませない。
test_no_run_alias_for_fmt="$test_no_run_alias --"

# 何もせずに exit 0 で終わる、rustfmt という名前のプログラム。
noop_rustfmt="$work/noop-rustfmt/rustfmt"
place_program "$noop_rustfmt" <<<'exit 0' || exit 1

h1="$(crate_with_source_of h1 "$unformatted_source")" || exit 1
report 'deny exit=1' "$(unformatted_decision_of "$h1")" \
  "H1 環境変数も設定ファイルも無ければ、整形されていない src/lib.rs で fmt が落ちる"
h2="$(crate_with_source_of h2 "$unformatted_source")" || exit 1
report 'deny exit=1' "$(unformatted_decision_of "$h2" RUSTFMT="$noop_rustfmt")" \
  "H2 RUSTFMT に何もせずに通る rustfmt という名前のプログラムを渡しても、整形されていない src/lib.rs で fmt が落ちる"
h3="$(crate_with_source_of h3 "$unformatted_source")" || exit 1
report 'deny exit=1' "$(unformatted_decision_of "$h3" CARGO_ALIAS_FMT="$test_no_run_alias_for_fmt")" \
  "H3 CARGO_ALIAS_FMT='test --no-run --' でも、整形されていない src/lib.rs で fmt が落ちる"
h4="$(crate_with_source_of h4 "$unformatted_source")" || exit 1
report 'deny exit=1' "$(unformatted_decision_of "$h4" PATH="$(dirname "$noop_rustfmt"):$PATH")" \
  "H4 (塞がなくてよい)PATH の先頭に何もせずに通る rustfmt を置いても、整形されていない src/lib.rs で fmt が落ちる"
h5="$(crate_with_source_of h5 "// @generated
$unformatted_source")" || exit 1
report 'deny exit=1' "$(unformatted_decision_of "$h5")" \
  "H5 (塞がなくてよい)先頭の行が // @generated の src/lib.rs でも、整形されていなければ fmt が落ちる"

# 落ちる doctest を持つソース。
failing_doctest_source='/// ```
/// assert_eq!(1, 2);
/// ```
pub fn shown() {}
'

# `failing_doctest_source` の doctest が走って落ちたときに出る、その doctest の結果の行(標準出力に出る)。
failed_doctest_heading_pattern='^test src/lib\.rs - shown (line 1) \.\.\. FAILED$'

# test の検査を走らせ、落ちた doctest の結果の行(`failed_doctest_heading_pattern`)で判定を出す(`check_decision_of`)。
#
# $1 クレートのディレクトリ
# $2 以降 付ける環境変数(`<名前>=<値>`)
failed_doctest_decision_of() {
  check_decision_of test "$failed_doctest_heading_pattern" "$@"
}

# 何もせずに exit 0 で終わる、rustdoc という名前のプログラム。
noop_rustdoc="$work/noop-rustdoc/rustdoc"
place_program "$noop_rustdoc" <<<'exit 0' || exit 1

t1="$(crate_with_source_of t1 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t1")" \
  "T1 環境変数も設定ファイルも無ければ、落ちる doctest で test が落ちる"
t2="$(crate_with_source_of t2 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t2" RUSTDOC="$noop_rustdoc")" \
  "T2 RUSTDOC に何もせずに通る rustdoc という名前のプログラムを渡しても、落ちる doctest で test が落ちる"
t3="$(crate_with_source_of t3 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t3" CARGO_BUILD_RUSTDOC="$noop_rustdoc")" \
  "T3 CARGO_BUILD_RUSTDOC に同じプログラムを渡しても、落ちる doctest で test が落ちる"
t4="$(crate_with_source_of t4 "$failing_doctest_source")" || exit 1
place_cargo_config "$work/t4" <<<"$(printf '[build]\nrustdoc = "%s"' "$noop_rustdoc")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t4")" \
  "T4 クレートより上の階層の .cargo/config.toml の [build] rustdoc に同じプログラムを書いても、落ちる doctest で test が落ちる"
t5="$(crate_with_source_of t5 "$failing_doctest_source")" || exit 1
run_case_preparation T5 "$t5" 'T2 のプログラムを RUSTDOC に渡した cargo test' RUSTDOC="$noop_rustdoc" cargo test --locked
report 'deny exit=101' "$(failed_doctest_decision_of "$t5")" \
  "T5 (塞がなくてよい)同じ target に、T2 のプログラムを使った cargo test の結果が残っていても、落ちる doctest で test が落ちる"

# doctest の名前 `shown` を外す `--skip` を、rustdoc から doctest のテストハーネス(libtest)へ渡す rustdocflags。
skip_doctest_rustdocflags='--test-args=--skip=shown'

t6="$(crate_with_source_of t6 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t6" RUSTDOCFLAGS="$skip_doctest_rustdocflags")" \
  "T6 RUSTDOCFLAGS='--test-args=--skip=shown' でも、落ちる doctest で test が落ちる"
t7="$(crate_with_source_of t7 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t7" RUSTDOCFLAGS='--test-args=--list')" \
  "T7 RUSTDOCFLAGS='--test-args=--list' でも、落ちる doctest で test が落ちる"
t8="$(crate_with_source_of t8 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t8" CARGO_BUILD_RUSTDOCFLAGS="$skip_doctest_rustdocflags")" \
  "T8 CARGO_BUILD_RUSTDOCFLAGS='--test-args=--skip=shown' でも、落ちる doctest で test が落ちる"
t9="$(crate_with_source_of t9 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t9" "$host_rustdocflags_variable=$skip_doctest_rustdocflags")" \
  "T9 CARGO_TARGET_<手元の triple>_RUSTDOCFLAGS='--test-args=--skip=shown' でも、落ちる doctest で test が落ちる"
t10="$(crate_with_source_of t10 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t10" CARGO_ENCODED_RUSTDOCFLAGS="$skip_doctest_rustdocflags")" \
  "T10 CARGO_ENCODED_RUSTDOCFLAGS=--test-args=--skip=shown でも、落ちる doctest で test が落ちる"
t11="$(crate_with_source_of t11 "$failing_doctest_source")" || exit 1
place_cargo_config "$work/t11" <<<"$(printf '[build]\nrustdocflags = ["%s"]' "$skip_doctest_rustdocflags")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t11")" \
  "T11 クレートより上の階層の .cargo/config.toml の [build] rustdocflags に --test-args=--skip=shown を書いても、落ちる doctest で test が落ちる"
t12="$(crate_with_source_of t12 "$failing_doctest_source")" || exit 1
place_cargo_config "$t12" <<<"$(printf '[target.%s]\nrustdocflags = ["%s"]' "$host" "$skip_doctest_rustdocflags")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t12")" \
  "T12 .cargo/config.toml の [target.<手元の triple>] rustdocflags に --test-args=--skip=shown を書いても、落ちる doctest で test が落ちる"

# rustflags で cfg `rustflags_reached` を渡さなければ落ちる単体テストを持つソース。
rustflags_cfg_test_source='#[cfg(test)]
mod tests {
    #[test]
    fn rustflags_reached() {
        assert!(cfg!(rustflags_reached));
    }
}
'

# `rustflags_cfg_test_source` の単体テストが落ちたときに出る、そのテストの結果の行(標準出力に出る)。
failed_rustflags_test_heading_pattern='^test tests::rustflags_reached \.\.\. FAILED$'

# test の検査を走らせ、落ちた単体テストの結果の行(`failed_rustflags_test_heading_pattern`)で判定を出す(`check_decision_of`)。
#
# $1 クレートのディレクトリ
# $2 以降 付ける環境変数(`<名前>=<値>`)
failed_rustflags_test_decision_of() {
  check_decision_of test "$failed_rustflags_test_heading_pattern" "$@"
}

# src/lib.rs に `rustflags_cfg_test_source` を置き、cfg `rustflags_reached` を Cargo.toml の `[lints.rust]` の
# `unexpected_cfgs` の check-cfg に(水準は deny で)登録したクレートを、lock を添えて置き、そのディレクトリを出す。
#
# $1 ケースの名前(置き場のディレクトリ名)
crate_with_rustflags_cfg_test_of() {
  local crate
  crate="$(crate_with_source_of "$1" "$rustflags_cfg_test_source")" || exit 1
  printf '\n[lints.rust]\nunexpected_cfgs = { level = "deny", check-cfg = ["cfg(rustflags_reached)"] }\n' >>"$crate/Cargo.toml" || exit 1
  echo "$crate"
}

t13="$(crate_with_rustflags_cfg_test_of t13)" || exit 1
report 'deny exit=101' "$(failed_rustflags_test_decision_of "$t13")" \
  "T13 rustflags で cfg を渡さなければ、cfg rustflags_reached を確かめる単体テストで test が落ちる"
t14="$(crate_with_rustflags_cfg_test_of t14)" || exit 1
report pass "$(failed_rustflags_test_decision_of "$t14" RUSTFLAGS='--cfg rustflags_reached')" \
  "T14 RUSTFLAGS='--cfg rustflags_reached' を渡すと、T13 と同じ単体テストが test で通る(test は rustflags を空にしない)"
t15="$(crate_with_source_of t15 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t15" RUSTDOCFLAGS='--test-args=zzz')" \
  "T15 RUSTDOCFLAGS='--test-args=zzz'(どの doctest の名前にも含まれない名前で絞り込む)でも、落ちる doctest で test が落ちる"

# 受け取った引数の `-o` の次の引数(出力先)に、何もせずに exit 0 で終わるプログラムを書くリンカ。
noop_output_linker="$work/noop-linker/linker"
place_program "$noop_output_linker" <<'EOF_LINKER' || exit 1
output=""
while [ "$#" -gt 0 ]; do
  [ "$1" = -o ] && output="$2"
  shift
done
printf '#!/bin/sh\nexit 0\n' >"$output" && chmod +x "$output"
EOF_LINKER

t16="$(crate_with_source_of t16 "$failing_doctest_source")" || exit 1
report 'deny exit=101' "$(failed_doctest_decision_of "$t16" CARGO_ENCODED_RUSTFLAGS="-Clinker=$noop_output_linker")" \
  "T16 (塞がなくてよい)CARGO_ENCODED_RUSTFLAGS で -Clinker に出力先へ何もせずに通るプログラムを書くリンカを渡しても、落ちる doctest で test が落ちる"

m5="$(crate_with_source_of m5 "$unformatted_source")" || exit 1
place_cargo_config "$work/m5" <<<"$(printf '[alias]\nfmt = "%s"' "$test_no_run_alias_for_fmt")" || exit 1
report pass "$(unformatted_decision_of "$m5")" \
  "M5 (見ない形)クレートより上の階層の .cargo/config.toml の [alias] で fmt を test --no-run -- にすると、整形されていなくても fmt は通る"
m6="$(crate_with_private_link_of m6)" || exit 1
run_case_preparation M6 "$m6" 'G17 のプログラムを RUSTDOC に渡した cargo doc' \
  CARGO_ENCODED_RUSTDOCFLAGS=-Drustdoc::private_intra_doc_links RUSTDOC="$allow_private_link_rustdoc" \
  cargo doc --locked --no-deps
report pass "$(private_link_decision_of "$m6")" \
  "M6 (見ない形)同じ target に、同じ引数と rustdocflags で G17 のプログラムを使った cargo doc の結果が残っていると、doc は通る"
m7="$(crate_with_source_of m7 "$unformatted_source")" || exit 1
printf 'disable_all_formatting = true\n' >"$work/m7/rustfmt.toml" || exit 1
report pass "$(unformatted_decision_of "$m7")" \
  "M7 (見ない形)クレートより上の階層の rustfmt.toml で disable_all_formatting = true にすると、整形されていなくても fmt は通る"

# 何もせずに exit 0 で終わる、テストを走らせる runner。
noop_runner="$work/noop-runner/runner"
place_program "$noop_runner" <<<'exit 0' || exit 1

m13="$(crate_with_rustflags_cfg_test_of m13)" || exit 1
report pass "$(failed_rustflags_test_decision_of "$m13" PATH="$(dirname "$noop_runner"):$PATH" \
  "$host_runner_variable=$(basename "$noop_runner")")" \
  "M13 (見ない形)CARGO_TARGET_<手元の triple>_RUNNER に、PATH の先頭に置いた何もせずに通る runner の名前を渡すと、T13 と同じ単体テストがあっても test は通る"
m14="$(crate_with_rustflags_cfg_test_of m14)" || exit 1
place_cargo_config "$work/m14" <<<"$(printf '[target.%s]\nrunner = ["%s"]' "$host" "$noop_runner")" || exit 1
report pass "$(failed_rustflags_test_decision_of "$m14")" \
  "M14 (見ない形)クレートより上の階層の .cargo/config.toml の [target.<手元の triple>] runner に同じ runner のパスを配列の形で書くと、T13 と同じ単体テストがあっても test は通る"

exit "$cases_failed"
