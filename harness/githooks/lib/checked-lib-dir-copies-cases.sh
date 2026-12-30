#!/usr/bin/env bash
#
# ディレクトリの `*.sh` を写す判定表のうち、次の 3 つを走らせる判定表。写すディレクトリの中身の形によらず、写せるものを写して進むかを
# 照らす。
# - `check-roots-cases.sh`・`root-spellings-cases.sh`: `lib-users.sh` の表の lib と使う側の候補のディレクトリ(`cases-fixtures.sh` の
#   `checked_lib_dirs_of`)と、自分の置き場 `harness/githooks/lib` の `*.sh` を写す
# - `test-placement-cases.sh`: 自分の置き場の `*.sh` だけを、`cases-fixtures.sh` の `place_script_copies` と `cases-allowlist.sh` の
#   `script_copy_of` で写す。`lib-users.sh` の表を読まないので、表の照らすディレクトリを変える missing の形では走らせない
#
# 作業ツリーの `.claude/hooks/lib`・`harness/githooks/lib`・表のディレクトリの直下の、実体が通常のファイルの `*.sh` と、
# `harness/githooks/pre-push`・`crates/*/Cargo.toml` を同じ根からのパスへ写した根を、形ごとに 1 つ置く。P・D・M のケースごとに
# その形の根をもう一度写し、写した根の判定表を `cases-fixtures.sh` の `run_in_parallel_per_tree` で同時に走らせる。形は次の 3 つ。
# - plain: 写したまま
# - sh-dir: `.github/scripts/` と `harness/githooks/lib/` のそれぞれの下に、名前が `.sh` で終わるディレクトリ(`fixture.sh` に、
#   写しに同じ名前がある限り前に `x` を足した名前)を置き、写しの表の最後の行の照らすディレクトリに、`*.sh` を 1 つも持たない空の
#   ディレクトリ `harness/no-scripts` を足して置く
# - missing: 写しの表の最後の行の照らすディレクトリに、置かないディレクトリ `harness/missing-dir` を足す
# P・D・M の答えは `終了コード <終了コード>・NG の行 <標準出力の NG で始まる行の数>`。missing の形には、無いディレクトリの名前
# (`harness/missing-dir`)が標準エラーに出たかを `・理由あり` / `・理由なし` で足す。
# P・D の答えには、判定表が `ok ` の行を 1 行も出さなければ印を足す(`answer_of`)。
#
# S のケースは写しを使わない。標準出力に 1 行、標準エラーに違う行を 2 行出して 3 で終わる手作りの判定表を根に置き、標準エラーを残す
# ファイル(`<根>.stderr`)と終了コードを残すファイル(`<根>.status`)に、後から書かれる中身の全体より長い行を先に残してから、P・D・M と
# 同じ `output_of_copied_table` で 1 回走らせ、走らせた後の 2 つのファイルの中身と、標準出力に出たものの、それぞれの全体を照らす。
# S4 だけは、行の途中に `ok ` を含む 1 行だけを出して 0 で終わる手作りの判定表を同じ関数で走らせ、P・D と同じ関数(`answer_of`)で読んだ答えを照らす。
#
# ケース
# - P1・P2・P3: plain の根で、check-roots-cases.sh・root-spellings-cases.sh・test-placement-cases.sh が 0 で終わり NG の行を
#   出さない(対照)
# - D1・D2・D3: sh-dir の根で、check-roots-cases.sh・root-spellings-cases.sh・test-placement-cases.sh が 0 で終わり NG の行を
#   出さない
# - M1・M2: missing の根で、check-roots-cases.sh・root-spellings-cases.sh が NG の行を出さずに 1 で終わり、無いディレクトリの名前を
#   標準エラーに出す
# - F1: 作業ツリーの表の照らすディレクトリに、sh-dir の `.sh` で終わるディレクトリを置く `.github/scripts` がある
# - F2: sh-dir の写しの表の照らすディレクトリに `harness/no-scripts` がある
# - S1: 標準エラーを残すファイルに前の行が残っていても、判定表を走らせた後に残るのは、その判定表が標準エラーに出した 2 行だけ
# - S2: 終了コードを残すファイルに前の行が残っていても、判定表を走らせた後に残るのは、その判定表の終了コードだけ
# - S3: 判定表を走らせて標準出力に出るのは、その判定表が標準出力に出した行だけ
# - S4: ケースを 1 件も走らせずに 0 で終わった判定表の答えは、P・D の期待と違う
#
# 使い方: bash harness/githooks/lib/checked-lib-dir-copies-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。cargo と jq を使う(`root-spellings-cases.sh` が使う)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(CDPATH= cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

checked_dirs="$(checked_lib_dirs_of "$here/lib-users.sh")" || exit 1

# 根の下に、作業ツリーの `.claude/hooks/lib`・`harness/githooks/lib`・表のディレクトリの直下の、実体が通常のファイルの `*.sh` と、
# `harness/githooks/pre-push`・`crates/*/Cargo.toml` を同じ根からのパスへ写す。写すディレクトリが作業ツリーに無いか、写せなければ
# 1 を返す。
#
# Why(`cases-fixtures.sh` の `place_script_dir_copies`・`place_checked_lib_dir_copies` で写さない): P・D は、その 2 つが使う
# `place_script_copies` の写し方が壊れたことを見る。走らせる判定表とその期待も同じ補助で写すと、写しの中身を書き換える壊れ方では、
# 両方が同じように壊れて一致し、見落とすことがある。
#
# $1 写しの根
place_copy() {
  local root="$1" dir script manifest crate_dir
  while IFS= read -r dir; do
    [ -n "$dir" ] || continue
    [ -d "$repo_root/$dir" ] || return 1
    mkdir -p "$root/$dir" || return 1
    for script in "$repo_root/$dir"/*.sh; do
      [ -f "$script" ] || continue
      cp "$script" "$root/$dir/" || return 1
    done
  done <<<"$(printf '%s\n' .claude/hooks/lib harness/githooks/lib "$checked_dirs")"
  cp "$repo_root/harness/githooks/pre-push" "$root/harness/githooks/pre-push" || return 1
  for manifest in "$repo_root"/crates/*/Cargo.toml; do
    [ -f "$manifest" ] || continue
    crate_dir="crates/$(basename -- "$(dirname -- "$manifest")")"
    mkdir -p "$root/$crate_dir" && cp "$manifest" "$root/$crate_dir/" || return 1
  done
}

# 写しの根の `lib-users.sh` の表の最後の行の後ろに、照らすディレクトリを 1 つ足す。
#
# $1 写しの根
# $2 足す照らすディレクトリ(根からのパス)
add_checked_dir_to_last_row() {
  local table
  table="$(heredoc_of "$here/lib-users.sh" checked_libs)" || return 1
  [ -n "$table" ] || return 1
  place_script_with_heredoc_body "$here/lib-users.sh" checked_libs "$table $2" "$1/harness/githooks/lib/lib-users.sh"
}

# 写しの根のディレクトリの下に無い名前で、`.sh` で終わる空のディレクトリを置く。名前は `fixture.sh` に、同じ名前がある限り前に
# `x` を足したもの。置けなければ 1 を返す。
#
# $1 写しの根
# $2 置くディレクトリ(根からのパス)
place_sh_named_dir() {
  local name=fixture.sh
  while [ -e "$1/$2/$name" ] || [ -L "$1/$2/$name" ]; do
    name="x$name"
  done
  mkdir -p "$1/$2/$name"
}

plain_root="$work/plain"
sh_dir_root="$work/sh-dir"
missing_root="$work/missing"

place_copy "$plain_root" || { echo 'NG   plain の根を写せなかった'; exit 1; }
place_copy "$sh_dir_root" || { echo 'NG   sh-dir の根を写せなかった'; exit 1; }
for sh_named_dir_parent in .github/scripts harness/githooks/lib; do
  place_sh_named_dir "$sh_dir_root" "$sh_named_dir_parent" ||
    { echo "NG   sh-dir の写しの $sh_named_dir_parent に .sh で終わるディレクトリを置けなかった"; exit 1; }
done
mkdir -p "$sh_dir_root/harness/no-scripts" || exit 1
add_checked_dir_to_last_row "$sh_dir_root" harness/no-scripts || { echo 'NG   sh-dir の写しの表に行を足せなかった'; exit 1; }
place_copy "$missing_root" || { echo 'NG   missing の根を写せなかった'; exit 1; }
add_checked_dir_to_last_row "$missing_root" harness/missing-dir || { echo 'NG   missing の写しの表に行を足せなかった'; exit 1; }


# 前提

has_scripts_dir=no
grep -qxF -- .github/scripts <<<"$checked_dirs" && has_scripts_dir=yes
report yes "$has_scripts_dir" "F1 作業ツリーの表の照らすディレクトリに、.sh で終わるディレクトリを置く .github/scripts がある"

sh_dir_checked_dirs="$(checked_lib_dirs_of "$sh_dir_root/harness/githooks/lib/lib-users.sh")"
has_no_scripts_dir=no
grep -qxF -- harness/no-scripts <<<"$sh_dir_checked_dirs" && has_no_scripts_dir=yes
report yes "$has_no_scripts_dir" "F2 sh-dir の写しの表の照らすディレクトリに harness/no-scripts がある"


# 照らす

# 写しの根の判定表を走らせ、標準出力を出す。標準エラーを `<根>.stderr` に、終了コードを `<根>.status` に書く。
#
# $1 写しの根
# $2 判定表の名前(`harness/githooks/lib/<名前>.sh`)
output_of_copied_table() {
  bash "$1/harness/githooks/lib/$2.sh" </dev/null 2>"$1.stderr"
  echo "$?" >"$1.status"
}

# 判定表の標準出力を書いた `<根>.out` と終了コードを書いた `<根>.status` を読み、その判定表の答えを出す。無いディレクトリの名前を
# 渡せば、標準エラーを書いた `<根>.stderr` も読む。答えは `終了コード <終了コード>・NG の行 <件数>` で、無いディレクトリの名前を
# 渡せば、その名前が標準エラーに出たかを `・理由あり` / `・理由なし` で足す。NG の行を数えられなければ、件数を `数えられない` に
# する。`<根>.status` が無ければ終了コードが空になる。
# 無いディレクトリの名前を渡さなければ、標準出力に `ok ` で始まる行が 1 行も無いときだけ `・ok の行なし` を足す。
#
# $1 根
# $2 標準エラーに出るはずの、無いディレクトリの名前(省くと照らさない)
answer_of() {
  local ng_lines answer
  ng_lines="$(selected_line_count_of '^NG' <"$1.out")" || ng_lines=数えられない
  answer="終了コード $(<"$1.status")・NG の行 $ng_lines"
  if [ "$#" -lt 2 ]; then
    grep -q '^ok ' "$1.out" || answer+='・ok の行なし'
    echo "$answer"
    return 0
  fi
  if grep -qF -- "$2" "$1.stderr"; then
    echo "$answer・理由あり"
    return 0
  fi
  echo "$answer・理由なし"
}

# 1 行 `<ケース>|<形>|<判定表>|<無いディレクトリ>|<期待>|<仕様の文>`。<無いディレクトリ> は missing の形にだけ書く。
copy_cases="$(cat <<'copy_cases'
P1|plain|check-roots-cases||終了コード 0・NG の行 0|写したままの根では、検査に渡す根の判定表が 0 で終わり NG の行を出さない
P2|plain|root-spellings-cases||終了コード 0・NG の行 0|写したままの根では、根の綴りの判定表が 0 で終わり NG の行を出さない
P3|plain|test-placement-cases||終了コード 0・NG の行 0|写したままの根では、テストの置き場所の判定表が 0 で終わり NG の行を出さない
D1|sh-dir|check-roots-cases||終了コード 0・NG の行 0|.sh で終わるディレクトリと .sh の無い照らすディレクトリがあっても、検査に渡す根の判定表は 0 で終わり NG の行を出さない
D2|sh-dir|root-spellings-cases||終了コード 0・NG の行 0|.sh で終わるディレクトリと .sh の無い照らすディレクトリがあっても、根の綴りの判定表は 0 で終わり NG の行を出さない
D3|sh-dir|test-placement-cases||終了コード 0・NG の行 0|harness/githooks/lib に .sh で終わるディレクトリがあっても、テストの置き場所の判定表は 0 で終わり NG の行を出さない
M1|missing|check-roots-cases|harness/missing-dir|終了コード 1・NG の行 0・理由あり|表に無いディレクトリがあると、検査に渡す根の判定表は NG の行を出さずに 1 で終わり、そのディレクトリの名前を標準エラーに出す
M2|missing|root-spellings-cases|harness/missing-dir|終了コード 1・NG の行 0・理由あり|表に無いディレクトリがあると、根の綴りの判定表は NG の行を出さずに 1 で終わり、そのディレクトリの名前を標準エラーに出す
copy_cases
)"

copied_tables=()
while IFS='|' read -r case_id form table missing_dir expected statement; do
  [ ! -e "$work/$case_id" ] || { echo "NG   $case_id の根が既にある(ケースの番号が、ほかの番号か形の名前と重なっている)"; exit 1; }
  cp -R "$work/$form" "$work/$case_id" || { echo "NG   $case_id の根を $form の根から写せなかった"; exit 1; }
  copied_tables+=("$work/$case_id" "$table")
done <<<"$copy_cases"
run_in_parallel_per_tree output_of_copied_table "${copied_tables[@]}" || exit 1

cases_before=$cases_reported
while IFS='|' read -r case_id form table missing_dir expected statement; do
  report "$expected" "$(answer_of "$work/$case_id" ${missing_dir:+"$missing_dir"})" "$case_id $statement"
done <<<"$copy_cases"
report_cases_ran copy_cases "$cases_before"


# 標準出力に出すものと、標準エラー・終了コードを残すファイルと、ケースを走らせずに終わった判定表の答え

leftover_root="$work/leftover"
own_stdout_line='走らせた判定表が標準出力に出した行'
own_stderr_lines=('走らせた判定表が標準エラーに出した 1 行目' '走らせた判定表が標準エラーに出した 2 行目')
place_program "$leftover_root/harness/githooks/lib/three-lines-cases.sh" <<SH || exit 1
printf '%s\n' $(printf '%q' "$own_stdout_line")
printf '%s\n' $(printf '%q ' "${own_stderr_lines[@]}") >&2
exit 3
SH
printf '%s\n' "前に走らせた判定表が残した、走らせた判定表が出す行の全体より長い行: ${own_stderr_lines[*]}" |
  tee "$leftover_root.stderr" >"$leftover_root.status" || exit 1
own_stdout="$(output_of_copied_table "$leftover_root" three-lines-cases | paste -sd '|' -)"
report "$(printf '%s\n' "${own_stderr_lines[@]}" | paste -sd '|' -)" "$(paste -sd '|' - <"$leftover_root.stderr")" "S1 標準エラーを残すファイルに前の行が残っていても、判定表を走らせた後に残るのは、その判定表が標準エラーに出した 2 行だけ"
report 3 "$(paste -sd '|' - <"$leftover_root.status")" "S2 終了コードを残すファイルに前の行が残っていても、判定表を走らせた後に残るのは、その判定表の終了コードだけ"
report "$own_stdout_line" "$own_stdout" "S3 判定表を走らせて標準出力に出るのは、その判定表が標準出力に出した行だけ"

no_cases_root="$work/no-cases"
place_program "$no_cases_root/harness/githooks/lib/no-cases-cases.sh" <<<"echo 'ケースを走らせず、ok の行を出さずに終わる'" || exit 1
output_of_copied_table "$no_cases_root" no-cases-cases >"$no_cases_root.out"
report '終了コード 0・NG の行 0・ok の行なし' "$(answer_of "$no_cases_root")" "S4 ケースを 1 件も走らせずに 0 で終わった判定表の答えは、P・D の期待と違う"

exit "$cases_failed"
