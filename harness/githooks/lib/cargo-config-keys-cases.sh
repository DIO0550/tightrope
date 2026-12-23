#!/usr/bin/env bash
#
# cargo の設定のキーの検査(`cargo-config-keys.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`。M1 はその下の `inner/`、E1 はファイル。C68・C71・C72 は組み直さず
# C67 の木のまま。cargo は走らせない)、検査(C72 は偽の検査)を走らせる。
# どのケースも `place_tree` が置く根(空の `.cargo/` だけを持つ)に、決まったパス(多くは `.cargo/config.toml`)へ
# 中身を直に書くか、このリポジトリの `.cargo/config.toml` を写して組む。
# 1 ケースの判定の綴りと、それをどう照らすかは `cases-allowlist.sh` の `decision_of`。期待の違反の行は、
# このファイルに直に書く。例外は C68・C71・C72 で、判定の綴りの代わりに `<終了コード> <行の数>` を `report` で照らす。
# 走らせ方は、ケースの `run_case` / `run_unavailable_case` の後ろに渡すコマンド(多くは根を引数に渡す
# `run_with_root`)。例外は 11 個(D1・E2・E3・E4・E5・C54・C66・C68・C70・C71・C72)で、D1 は根をカレントにして引数なしで呼び(`run_in_root`)、
# E2 は失敗する awk を PATH の先頭に置いて呼び、E3・E4 は `run_without_neighbor_case` で呼ぶ(除くのは E3 が `test-file-path.sh`、
# E4 が `root-directory.sh`)。
# E5 は一時ファイルを書けなくして `BASH_COMPAT=50` を付けた bash(`cases-fixtures.sh` の
# `run_compat50_bash_with_unwritable_temp_files`)で呼ぶ。E5 は、同じ bash で 1 行のヒアドキュメントが落ちることを先に確かめ
# (`heredoc_readable_in_compat50_without_temp_files`)、成り立たなければ飛ばしたことを `skip` の行で出す。
# C54 は検査のスクリプトを隣の `*.sh` ごと別のディレクトリへ写し(`cases-fixtures.sh` の `place_script_copies`)、写しの
# 許したキーの一覧(`allowed_keys`)の中身を空にして(`place_script_with_heredoc_body`)呼ぶ。
# C66 は `allowed_keys` の `unstable.min-publish-age` の行の 2 列目を消した検査のスクリプトを、C54 と同じく写して呼ぶ。
# C70 は検査のスクリプトを隣の `*.sh` ごと別のディレクトリへ写し(`cases-allowlist.sh` の `script_copy_of`)、写しの
# `test-file-path.sh` の末尾に、`test_file_path_awk` の頭へ `{}` を含む awk のコメント行を足す代入を書き足して呼ぶ。
# C68・C71・C72 は `run_case` を通さずに `run_with_root` で走らせ、標準出力と標準エラーを両方とも数える
# (`status_with_mention_count_of`)。C71 は、その関数が書き出す 3 つのファイルに、同じ木で検査が出す行と、その後ろに数える字の
# 行を先に置いて呼ぶ(後から書くものより長いので、切り詰めずに頭から上書きしても数える字の行が残る)。C72 は、検査の
# スクリプト(`script`)の代わりに、数える字を標準出力に 1 行、標準エラーに 2 行出して 1 で終わる偽の検査を渡して呼ぶ。
# E6 は、E2 が置く失敗する awk を PATH の先頭に足した環境で、`run_with_root` で呼ぶ。
# 見出し「落とす形: 出す理由と、行の中身」の下の C67・C68・C69 は、拾った行を報告するときの出力の形(`cargo-config-keys.sh` の冒頭)を見る。
# 同じ見出しの下の C71・C72 が見るのは出力の形ではなく、`status_with_mention_count_of` の数え方。C71 は前のケースの残した中身を
# 数に入れないこと、C72 は標準出力と標準エラーのどちらの行も数に入れること(期待の行の数が 0 の C68・C71 の対照)を見る。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。見出し「見ない形」の下のケースは検査が見ない形で、期待は `miss`。
# C56 と P5 は、期間の下限を検査のスクリプトの `allowed_keys` から読んで(`heredoc_of`)値を組む。
# C64 と P7 は、日数の桁数の上限を検査のスクリプトの `max_days_digits` から読んで値を組む。
#
# 使い方: bash harness/githooks/lib/cargo-config-keys-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
script="$here/cargo-config-keys.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

tree="$work/tree"

# 検査が違反を報告するときの見出し。
heading='^cargo の設定に、'

# 多くのケースが中身を書くファイル。
config_toml="$tree/.cargo/config.toml"

# 期間の下限。検査の `allowed_keys` の `registry.global-min-publish-age` の行の 2 列目(`"<日数> days"`)の日数で、読めなければ空。
lower_bound_days="$(heredoc_of "$script" allowed_keys 2>/dev/null |
  sed -n 's/^registry\.global-min-publish-age "\([1-9][0-9]*\) days"$/\1/p')"
[ -n "$lower_bound_days" ] || { printf '%s\n' 'cargo-config-keys-cases: allowed_keys から下限を読めない' >&2; exit 1; }

# 日数の桁数の上限。検査の `max_days_digits` の値。
max_days_digits="$(sed -n 's/^max_days_digits=\([1-9][0-9]*\)$/\1/p' "$script" 2>/dev/null)"
[ -n "$max_days_digits" ] || { printf '%s\n' 'cargo-config-keys-cases: max_days_digits から上限を読めない' >&2; exit 1; }

# 前のケースの木を消し、空の `.cargo/` だけを持つ根を置く。
place_tree() {
  rm -rf "$work/outer" "$tree" || return 1
  mkdir -p "$tree/.cargo" || return 1
}

# 根を引数に渡して検査を走らせ(`run_with_root`)、`<終了コード> <行の数>` を出す。行の数は、標準出力と標準エラーで $2 を
# 含む行の数。標準出力と標準エラーを読めない・grep が数えられない(終了コードが 0 と 1 のどちらでもない)・数が空なら、
# 行の数の代わりに `読めない` / `grep が終了コード <終了コード> で失敗` / `数が空` を出す。標準出力と標準エラーを書き出す
# ファイルへのリダイレクトに失敗したら、検査を走らせず、`<リダイレクトの終了コード> 書けない` を出す。
#
# $1 workspace の根
# $2 数える字(固定の文字列)
status_with_mention_count_of() {
  local status=0 grep_status=0 mention_count
  { run_with_root "$1" || status=$?; } >"$work/stdout" 2>"$work/stderr" || { printf '%s %s' "$?" '書けない'; return 0; }
  cat -- "$work/stdout" "$work/stderr" >"$work/output" || { printf '%s %s' "$status" '読めない'; return 0; }
  mention_count="$(grep -cF -- "$2" "$work/output")" || grep_status=$?
  [ "$grep_status" -le 1 ] || { printf '%s grep が終了コード %s で失敗' "$status" "$grep_status"; return 0; }
  [ -n "$mention_count" ] || { printf '%s %s' "$status" '数が空'; return 0; }
  printf '%s %s' "$status" "$mention_count"
}

# 落とす形: 許したキーの一覧に無いキー

place_tree || exit 1
printf '[env]\nCLIPPY_CONF_DIR = { value = "lint", force = true }\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C1 [env] の表を落とし、見出しとキーの行の場所を出す' run_with_root "$tree"

place_tree || exit 1
printf 'env.CLIPPY_ARGS = { value = "-Aclippy::all", force = true }\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない' \
  'C2 点つきキー env.<名前> を落とす' run_with_root "$tree"

place_tree || exit 1
printf 'env = { CLIPPY_CONF_DIR = { value = "lint", force = true } }\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない' \
  'C3 インラインの表の env を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[env.CLIPPY_CONF_DIR]\nvalue = "lint"\nforce = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない
.cargo/config.toml:3: 許した見出しとキーの行のどれでもない' \
  'C4 [env.<名前>] の表を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nclippy = "check"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C5 [alias] を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustc-wrapper = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C6 build.rustc-wrapper を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustc-workspace-wrapper = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C7 build.rustc-workspace-wrapper を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustdoc = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C8 build.rustdoc を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustdocflags = ["-A", "warnings"]\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C9 build.rustdocflags を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustc = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C10 build.rustc を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[target.x86_64-unknown-linux-gnu]\nrunner = "/usr/bin/true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C11 [target.<triple>] の runner を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\ntarget-dir = "crates/a/target"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C12 build.target-dir を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustflags = ["-A", "warnings"]\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C13 build.rustflags を落とす' run_with_root "$tree"

place_tree || exit 1
printf 'include = ["../extra.toml"]\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない' \
  'C14 include を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[future-table]\nenabled = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C15 cargo の知らない表も落とす' run_with_root "$tree"

place_tree || exit 1
place_script_copies "$here" "$work/script-no-keys" || exit 1
no_keys_script="$work/script-no-keys/$(basename -- "$script")"
place_script_with_heredoc_body "$script" allowed_keys '' "$no_keys_script" || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
printf '  \n\t\n\t# x\n' >>"$config_toml" || exit 1
run_case deny '.cargo/config.toml:11: 許した見出しとキーの行のどれでもない
.cargo/config.toml:12: 許した見出しとキーの行のどれでもない
.cargo/config.toml:14: 許した見出しとキーの行のどれでもない
.cargo/config.toml:17: 許した見出しとキーの行のどれでもない
.cargo/config.toml:19: 許した見出しとキーの行のどれでもない
.cargo/config.toml:22: 許した見出しとキーの行のどれでもない' \
  'C54 許したキーの一覧を空にすると、空行とコメント行のほかはすべて落とす' \
  bash "$no_keys_script" "$tree"

# 落とす形: 表とキーの組

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true\n[build]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:3: 許した見出しとキーの行のどれでもない
.cargo/config.toml:4: 許した見出しとキーの行のどれでもない' \
  'C16 許した表の後の許していない見出しの下では、許したキーの名前でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C17 許したキーを、許した別の表の下に置くと落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nbuild-std = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C18 許した表の、許していないキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true\n[unstable.gitoxide]\nfetch = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:3: 許した見出しとキーの行のどれでもない
.cargo/config.toml:4: 許した見出しとキーの行のどれでもない' \
  'C19 許した表の下の表を落とす' run_with_root "$tree"

place_tree || exit 1
printf 'min-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない' \
  'C20 見出しより前に置いた許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf 'min-publish-age = true\n[unstable]\n' >"$config_toml" || exit 1
mkdir -p "$tree/crates/a/.cargo" || exit 1
printf 'min-publish-age = true\n[unstable]\n' >"$tree/crates/a/.cargo/config.toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
crates/a/.cargo/config.toml:1: 許した見出しとキーの行のどれでもない' \
  'C21 前のファイルの最後の表を、次のファイルの見出しより前へ持ち越さない' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true\n  [build]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:3: 許した見出しとキーの行のどれでもない
.cargo/config.toml:4: 許した見出しとキーの行のどれでもない' \
  'C50 字下げした見出しも表を切り替え、その下の許したキーの名前を落とす' run_with_root "$tree"

# 落とす形: 許したキーの、同じ意味の別の書き方

place_tree || exit 1
printf 'unstable.min-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない' \
  'C22 根の点つきキーで書いた許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\n"min-publish-age" = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C23 引用符つきキーで書いた許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[ unstable ]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C24 空白を入れた見出しと、その下の許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true # cooldown\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: unstable.min-publish-age の値が許す値に当たらない' \
  'C25 行末にコメントを置いた許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable] # cooldown\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C26 行末にコメントを置いた見出しと、その下の許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf "[registry]\nglobal-min-publish-age = '14 days'\n" >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C27 リテラル文字列の値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "14\\u0020days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C28 エスケープを含む文字列の値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\n"min-publish-\\u0061ge" = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C29 エスケープで綴った許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = 14\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C30 true でも文字列でもない値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = false\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: unstable.min-publish-age の値が許す値に当たらない' \
  'C31 値の false を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = """\n14 days"""\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない
.cargo/config.toml:3: 許した見出しとキーの行のどれでもない' \
  'C32 複数行の文字列の値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age=true\n[resolver]\nincompatible-publish-age =  "deny"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: 許した見出しとキーの行のどれでもない
.cargo/config.toml:4: resolver.incompatible-publish-age の値が許す値に当たらない' \
  'C33 = の前後の空白が 1 つずつでない許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '  [unstable]\n  min-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C34 字下げした見出しと許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[[unstable]]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C35 表の配列の見出しと、その下の許したキーを落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\r\nmin-publish-age = true\r\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C49 行末が CRLF なら、行末の CR まで比べて落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = 1 # x = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: unstable.min-publish-age の値が許す値に当たらない' \
  'C51 行末の一部が許したキーの行の形でも、行の頭から形が違えば落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable}\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C52 閉じ括弧の違う見出しと、その下の許したキーを落とす' run_with_root "$tree"

# 落とす形: 許したキーの、cooldown を切る・弱める値

place_tree || exit 1
printf '[unstable]\nmin-publish-age = true\n[registry]\nglobal-min-publish-age = "0 days"\n[resolver]\nincompatible-publish-age = "allow"\n' \
  >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:4: registry.global-min-publish-age の値が許す値に当たらない
.cargo/config.toml:6: resolver.incompatible-publish-age の値が許す値に当たらない' \
  'C55 cooldown を 0 日にする値と、期間内の版を許す値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "%s days"\n' "$((lower_bound_days - 1))" >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C56 下限より 1 日短い期間を落とす' run_with_root "$tree"

# C57 と P6 の値は、下限が 2 桁のあいだ、日数を文字列として比べる誤りをどちらかが落とす。

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "9 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C57 下限より桁の少ない短い期間を、日数を数として比べて落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "336 hours"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C58 days 以外の単位で書いた期間は、下限以上でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "014 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C59 0 で始まる日数は、下限以上でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\nmin-publish-age = "true"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: unstable.min-publish-age の値が許す値に当たらない' \
  'C60 min-publish-age の文字列の値を落とす' run_with_root "$tree"

place_tree || exit 1
printf '[resolver]\nincompatible-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: resolver.incompatible-publish-age の値が許す値に当たらない' \
  'C61 別の許したキーに許した値(true)でも、そのキーに許していなければ落とす' run_with_root "$tree"

place_tree || exit 1
printf '[resolver]\nincompatible-publish-age = "30 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: resolver.incompatible-publish-age の値が許す値に当たらない' \
  'C62 期間の下限の比べ方を、global-min-publish-age のほかのキーに当てない' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "144115188075855872 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C63 桁数の上限を超える日数は、下限以上でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "213503982334602 days"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C65 桁数の上限を超える 15 桁の日数は、下限以上でも落とす' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "%s days"\n' "$((10 ** max_days_digits))" >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: registry.global-min-publish-age の値が許す値に当たらない' \
  'C64 桁数が上限より 1 桁多い最小の日数を落とす' run_with_root "$tree"

place_tree || exit 1
no_value_keys="$(heredoc_of "$script" allowed_keys 2>/dev/null | sed 's/^unstable\.min-publish-age .*$/unstable.min-publish-age/')" || exit 1
place_script_copies "$here" "$work/script-no-value" || exit 1
no_value_script="$work/script-no-value/$(basename -- "$script")"
place_script_with_heredoc_body "$script" allowed_keys "$no_value_keys" "$no_value_script" || exit 1
printf '[unstable]\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: unstable.min-publish-age の値が許す値に当たらない' \
  'C66 許したキーの一覧で許す値を欠いたキーは、どの値も落とす' \
  bash "$no_value_script" "$tree"

# 落とす形: 出す理由と、行の中身

# C67・C68・C71・C72 は同じ木で走らせる(C72 の偽の検査は木を読まない)。拾った行(1 行目と 8 行目の許した見出しのほか)の
# どれにも、資格情報に見立てた dummy-credential を置く。
place_tree || exit 1
dummy_credential='dummy-credential'
printf '[unstable]\n%s = true\n[registries.%s]\ntoken = "%s"\n%s = """\n[%s]\n%s"""\n[registry]\nglobal-min-publish-age = "%s"\n' \
  "$dummy_credential" "$dummy_credential" "$dummy_credential" "$dummy_credential" "$dummy_credential" "$dummy_credential" \
  "$dummy_credential" >"$config_toml" || exit 1
printf 'token = "%s"\n' "$dummy_credential" >"$tree/linked.toml" || exit 1
mkdir -p "$tree/crates/a/.cargo" || exit 1
ln -s ../../../linked.toml "$tree/crates/a/.cargo/config.toml" || exit 1
run_case deny '.cargo/config.toml:2: 許した見出しとキーの行のどれでもない
.cargo/config.toml:3: 許した見出しとキーの行のどれでもない
.cargo/config.toml:4: 許した見出しとキーの行のどれでもない
.cargo/config.toml:5: 許した見出しとキーの行のどれでもない
.cargo/config.toml:6: 許した見出しとキーの行のどれでもない
.cargo/config.toml:7: 許した見出しとキーの行のどれでもない
.cargo/config.toml:9: registry.global-min-publish-age の値が許す値に当たらない
crates/a/.cargo/config.toml: シンボリックリンク' \
  'C67 資格情報に見える字を、許した見出しの下のキーの名前・見出し・値・複数行の値の開き・途中・閉じ・許したキーの値・リンク先のどこに置いても、場所と理由だけを出す' \
  run_with_root "$tree"
report '1 0' "$(status_with_mention_count_of "$tree" "$dummy_credential")" \
  'C68 C67 の木で、資格情報に見える字を標準出力にも標準エラーにも出さない(終了コード 1 と、字を含む行の数 0)'

{ run_with_root "$tree" 2>&1; printf '%s\n' "$dummy_credential"; } | tee "$work/stdout" "$work/stderr" >"$work/output" || exit 1
report '1 0' "$(status_with_mention_count_of "$tree" "$dummy_credential")" \
  'C71 前のケースが資格情報に見える字を標準出力・標準エラー・その 2 つをつないだファイルに残していても、C67 の木で走らせた数に入れない'

credential_printing_script="$work/credential-printing-script.sh"
printf 'echo %s\necho %s >&2\necho %s >&2\nexit 1\n' "$dummy_credential" "$dummy_credential" "$dummy_credential" \
  >"$credential_printing_script" || exit 1
report '1 3' "$(script="$credential_printing_script" status_with_mention_count_of "$tree" "$dummy_credential")" \
  'C72 資格情報に見える字を標準出力に 1 行、標準エラーに 2 行出して 1 で終わる偽の検査なら、その 3 行を数える(終了コード 1 と、字を含む行の数 3)'

place_tree || exit 1
printf '[unstable]\n  min-publish-age = true\nmin-publish-age  = true\nmin-publish-age\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:2: 許した見出しとキーの行のどれでもない
.cargo/config.toml:3: 許した見出しとキーの行のどれでもない
.cargo/config.toml:4: 許した見出しとキーの行のどれでもない' \
  'C69 許した表の下でも、行の頭から ` = ` までが許したキーの名前でない行(字下げ・= の前の空白・= の無い行)は、値の理由で出さない' \
  run_with_root "$tree"

# 落とす形: コメントと複数行

place_tree || exit 1
printf '# rustflags = ["-A", "warnings"]\n  # "rust\\u0066lags" = []\n[build]\nrustflags = ["-A", "warnings"]\n' \
  >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:3: 許した見出しとキーの行のどれでもない
.cargo/config.toml:4: 許した見出しとキーの行のどれでもない' \
  'C36 コメント行(字下げしたものも)の場所は出さない' run_with_root "$tree"

place_tree || exit 1
printf 'build = { target-dir = """\n# """, rustflags = ["-A", "warnings"] }\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない' \
  'C37 複数行の文字列を開いた行の場所を出し、その途中の # で始まる行の場所は出さない' run_with_root "$tree"

place_tree || exit 1
printf '[build]\nrustflags = [\n  "-A",\n  "warnings",\n]\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない
.cargo/config.toml:3: 許した見出しとキーの行のどれでもない
.cargo/config.toml:4: 許した見出しとキーの行のどれでもない
.cargo/config.toml:5: 許した見出しとキーの行のどれでもない' \
  'C38 複数行の配列は、すべての行の場所を出す' run_with_root "$tree"

# 落とす形: 場所

place_tree || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$tree/.cargo/config" || exit 1
run_case deny '.cargo/config:1: 許した見出しとキーの行のどれでもない
.cargo/config:2: 許した見出しとキーの行のどれでもない' \
  'C39 旧名の .cargo/config も見る' run_with_root "$tree"

place_tree || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
mkdir -p "$tree/crates/a/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$tree/crates/a/.cargo/config.toml" || exit 1
run_case deny 'crates/a/.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
crates/a/.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C40 crates/a/.cargo/config.toml も見る' run_with_root "$tree"

place_tree || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$config_toml" || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$tree/config.toml" || exit 1
mkdir -p "$tree/crates/a" || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$tree/crates/a/config.toml" || exit 1
printf 'additional_cargo_args = ["--config", "build.rustflags=[]"]\n' >"$tree/.cargo/mutants.toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C41 .cargo の外の config.toml と、.cargo/mutants.toml は見ない' run_with_root "$tree"

place_tree || exit 1
printf '[env]\nCLIPPY_CONF_DIR = "lint"\n' >"$config_toml" || exit 1
mkdir -p "$tree/target/cases.x/.cargo" "$tree/.git/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$tree/target/cases.x/.cargo/config.toml" || exit 1
printf '[alias]\nb = "build"\n' >"$tree/.git/.cargo/config.toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C42 根の target/ と .git/ の下は見ない' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$tree/linked.toml" || exit 1
ln -s ../linked.toml "$config_toml" || exit 1
run_case deny '.cargo/config.toml: シンボリックリンク' \
  'C43 .cargo/config.toml がファイルへのリンクなら、リンク先を読まずにその場所を出す' run_with_root "$tree"

place_tree || exit 1
rm -r "$tree/.cargo" || exit 1
mkdir -p "$work/outer/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$work/outer/.cargo/config.toml" || exit 1
ln -s ../outer/.cargo "$tree/.cargo" || exit 1
run_case deny '.cargo: シンボリックリンク' \
  'C44 .cargo がディレクトリへのリンクなら、リンク先を読まずにその場所を出す' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$config_toml" || exit 1
mkdir -p "$tree/crates/a" || exit 1
ln -s ../../missing "$tree/crates/a/.cargo" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない
crates/a/.cargo: シンボリックリンク' \
  'C45 crate の下の .cargo がリンク切れのリンクでも、その場所を出す' run_with_root "$tree"

place_tree || exit 1
rm -r "$tree/.cargo" || exit 1
mkdir -p "$work/outer" || exit 1
printf '[alias]\nb = "build"\n' >"$work/outer/cargo-file" || exit 1
ln -s ../outer/cargo-file "$tree/.cargo" || exit 1
run_case deny '.cargo: シンボリックリンク' \
  'C46 .cargo がファイルへのリンクでも、リンク先を読まずにその場所を出す' run_with_root "$tree"

place_tree || exit 1
ln -s ../missing.toml "$config_toml" || exit 1
run_case deny '.cargo/config.toml: シンボリックリンク' \
  'C47 .cargo/config.toml がリンク切れのリンクでも、その場所を出す' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$tree/linked.toml" || exit 1
ln -s ../linked.toml "$tree/.cargo/config" || exit 1
run_case deny '.cargo/config: シンボリックリンク' \
  'C48 旧名の .cargo/config がファイルへのリンクでも、リンク先を読まずにその場所を出す' run_with_root "$tree"

place_tree || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
mkdir -p "$tree/crates/a/target/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$tree/crates/a/target/.cargo/config.toml" || exit 1
run_case deny 'crates/a/target/.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
crates/a/target/.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'C53 根の直下でない target/ の下は見る' run_with_root "$tree"

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$config_toml" || exit 1
run_case deny '.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
.cargo/config.toml:2: 許した見出しとキーの行のどれでもない' \
  'D1 引数なしで呼ぶと、カレントディレクトリを根として検査する' run_in_root "$tree"

place_tree || exit 1
empty_braces_script="$(script_copy_of "$work/script-empty-braces")" || exit 1
printf '%s\n' "test_file_path_awk='# {}" "'\"\$test_file_path_awk\"" >>"$work/script-empty-braces/test-file-path.sh" || exit 1
mkdir -p "$tree/crates/a b/.cargo" "$tree/crates/c d" "$tree/crates/e" || exit 1
printf '[alias]\n' >"$tree/crates/a b/.cargo/config.toml" || exit 1
ln -s ../../missing "$tree/crates/c d/.cargo" || exit 1
ln -s ../../missing "$tree/crates/e/.cargo" || exit 1
run_case deny 'crates/a b/.cargo/config.toml:1: 許した見出しとキーの行のどれでもない
crates/c d/.cargo: シンボリックリンク
crates/e/.cargo: シンボリックリンク' \
  'C70 awk のプログラムが {} を含んでも、空白を含むパスの設定ファイルの行と、2 本のリンク(1 本は空白を含むパス)の場所を出す' \
  bash "$empty_braces_script" "$tree"

# 拾わない形

place_tree || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
run_case pass '' 'P1 このリポジトリの .cargo/config.toml の写しなら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
rm -r "$tree/.cargo" || exit 1
printf '[package]\nname = "a"\n' >"$tree/Cargo.toml" || exit 1
run_case pass '' 'P2 設定ファイルが無い根なら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
: >"$config_toml" || exit 1
run_case pass '' 'P3 空の .cargo/config.toml なら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
printf '[unstable]\n   \n\t\n\t# cooldown\nmin-publish-age = true\n' >"$config_toml" || exit 1
run_case pass '' 'P4 空白だけ・タブだけの行と、タブで字下げしたコメント行なら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "%s days"\n' "$lower_bound_days" >"$config_toml" || exit 1
run_case pass '' 'P5 下限ちょうどの期間なら exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "100 days"\n' >"$config_toml" || exit 1
run_case pass '' 'P6 下限より桁の多い長い期間なら、日数を数として比べて exit 0 で何も出さない' run_with_root "$tree"

place_tree || exit 1
printf '[registry]\nglobal-min-publish-age = "%s days"\n' "$((10 ** max_days_digits - 1))" >"$config_toml" || exit 1
run_case pass '' 'P7 桁数が上限ちょうどの最大の日数なら exit 0 で何も出さない' run_with_root "$tree"

# 見ない形

place_tree || exit 1
printf '[alias]\nb = "build"\n' >"$config_toml" || exit 1
mkdir -p "$tree/inner" || exit 1
run_case miss '' 'M1 根より上の階層の .cargo/config.toml は見ない' run_with_root "$tree/inner"

place_tree || exit 1
mkdir -p "$work/outer/.cargo" || exit 1
printf '[alias]\nb = "build"\n' >"$work/outer/.cargo/config.toml" || exit 1
ln -s ../outer "$tree/linked" || exit 1
run_case miss '' 'M2 .cargo 以外の名前のディレクトリへのリンクは辿らない' run_with_root "$tree"

place_tree || exit 1
mkdir "$config_toml" || exit 1
run_case miss '' 'M3 .cargo/config.toml がディレクトリなら見ない' run_with_root "$tree"

# 検査できない

place_tree || exit 1
printf 'x\n' >"$work/not-a-directory" || exit 1
run_unavailable_case '^cargo-config-keys: .*はディレクトリではありません' \
  'E1 根がディレクトリでなければ検査できない' run_with_root "$work/not-a-directory"

place_tree || exit 1
cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^cargo-config-keys: .*走査に失敗' \
  'E2 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
rm -r "$tree/.cargo" || exit 1
ln -s ../missing "$tree/.cargo" || exit 1
PATH="$failing_awk_prefix$PATH" run_unavailable_case '^cargo-config-keys: .*走査に失敗' \
  'E6 設定ファイルが無く .cargo のリンクだけがある木でも、awk が落ちれば、走査に失敗したことを出して検査できない' run_with_root "$tree"

place_tree || exit 1
run_without_neighbor_case test-file-path.sh \
  'E3 隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

place_tree || exit 1
run_without_neighbor_case root-directory.sh \
  'E4 隣の root-directory.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

compat_label='E5 このリポジトリの .cargo/config.toml を置いた木を、一時ファイルを書けなくして BASH_COMPAT=50 で走らせると、許したキーの行を違反として出さず、allowed_keys を読めないことを出して検査できない'
if heredoc_readable_in_compat50_without_temp_files; then
  report_skipped_cases '一時ファイルを書けなくして BASH_COMPAT=50 を付けた bash で、1 行のヒアドキュメントが落ちる、が成り立たない' \
    "$compat_label"
else
  place_tree || exit 1
  cp "$here/../../../.cargo/config.toml" "$config_toml" || exit 1
  run_unavailable_case '^cargo-config-keys: 許したキーと値の表 allowed_keys を読めません$' \
    "$compat_label" run_compat50_bash_with_unwritable_temp_files "$script" "$tree"
fi

exit "$cases_failed"
