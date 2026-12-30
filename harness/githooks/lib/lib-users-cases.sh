#!/usr/bin/env bash
#
# lib の使う側の一覧を、lib を読み込んで lib が定義する名前を読むファイルと照らす検査(`lib-users.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`。P13・P14・P17 だけは、組んだ木を `$work/review=tree` へ、P19 だけは
# `$work/-tree` へ、P22 だけは `$work/-` へ移したもの)、検査を走らせる。どのケースも `place_tree` が置く木に手を入れて組む。
# P21・P22 は、取り違えたときに照らす別の木(`$work/P21-decoy/tree`・`$work/P22-oldpwd`)も、対照を一覧に無い `rust-lexical.sh` の
# 使う側にした木として置く。
# その木には、検査の表にある lib と同じ根からのパスの偽の lib と、その一覧のとおりに lib を読み込んで名前を使う使う側を置く。
# - `harness/githooks/lib/`: 偽の lib `rust-lexical.sh`・`rust-tokens.sh`・`test-file-path.sh`・`io-places.sh`・`disallowed-clippy.sh`・
#   `crate-src-root.sh`・`pair-brackets-check.sh`・`cargo-metadata.sh`・`files-by-name.sh`・`root-directory.sh`・`listed-place.sh`・
#   `inherited-shell-state.sh` と、使う側 `alder.sh`・`birch.sh`・`cedar.sh`・`elm.sh`・`fir.sh`・`pine.sh`・`rowan.sh`・`aspen.sh`・
#   `beech.sh`・`linden.sh`・`holly.sh`・`poplar.sh`
# - `.github/scripts/lib/`: 偽の lib `usage.sh`・`commit-range.sh`。使う側は `.github/scripts/hazel.sh`
# - `harness/deps/lib/`: 偽の lib `publish-age.sh`。使う側は `harness/deps/yew.sh` と、`../../harness/deps/lib/publish-age.sh` で読み込む
#   `.github/scripts/willow.sh`
# - `harness/records/`: 空のディレクトリ(`lib-users.sh` の表が `inherited-shell-state.sh` の使う側を探すディレクトリ)
# 偽の lib が定義する名前は、本物の lib の名前と衝突しない偽の名前(`lexical_part`・`lexical_space`・`tokens_part`・`path_files_under`・
# `places_part`・`clippy_part`・`root_part`・`brackets_part`・`metadata_part`・`by_name_part`・`cwd_part`・`listed_part`・`shell_options_part`・`usage_part`・`range_part`・`age_part`・`deps_usage_part`)にする。偽の lib の行には `a` を
# 語として書かない(P18 が置く 1 字の名前の使う側 `a.sh` の語幹として、一覧の外の行に当たる)。
# このファイルは本物の lib と同じディレクトリに置き、偽の木へ置く `rust-lexical.sh`・`rust-tokens.sh`・`test-file-path.sh` を
# 読み込む行を持つので、その本物の名前を `#` で始まらない行に書くと、本物の木を照らす検査がこのファイルを使う側に数える。偽の lib は 1・2 行目を `# shellcheck shell=bash` と `#` にし、
# 見出しを 3 行目より後に置く(見出しの無い lib を報告する 1 行目と、見出しの行への報告を重ねない)。
# 1 ケースの判定の綴りと、それをどう照らすかは `cases-allowlist.sh` の `decision_of`。期待の違反の行は、このファイルに直に書く。
# 走らせ方は、ケースの `run_case` / `run_unavailable_case` の後ろに渡すコマンド(多くは根を引数に渡す `run_with_root`)。
# 例外は C33・C34・D1・P13・P14・P17・P19・P21・P22・U4・U5・U6・U8・U10・U12・U13・U14・U15 で、D1 は根をカレントにして引数なしで呼び(`run_in_root`)、P13・P14・P19 は根の
# 親をカレントにして相対の根(P13 は `=` を含む `review=tree`、P14 は `./review=tree`、P19 は `-` で始まる `-tree`)を渡し、標準入力を
# 空にして呼ぶ(`run_with_relative_root`)。P17 は `CDPATH=.` を入れて、根の親をカレントにして `./` の無い相対の根 `review=tree` を渡し、
# 標準入力を空にして呼ぶ。P21 は `$work/P21-anchor` を指すリンク `link` を置いた `$work/P21-decoy` をカレントにして相対の根 `link/../tree` を
# 渡し(`run_with_relative_root`)、P22 は根の親をカレントにして、`OLDPWD` を `$work/P22-oldpwd` にして根 `-` を渡し、標準入力を
# 空にして呼ぶ。
# U4・U8 は失敗する awk・sort を PATH の先頭に置いて、U5 は根を 2 つ渡して呼ぶ。U6 は照らす lib の表(`checked_libs`)を空にした、
# U10・U12・U13 はその表を照らすディレクトリを持たない 1 行だけ(U10 は `|` の無い行、U12 は `|` の後ろが空の行、U13 は `|` の
# 後ろが空白だけの行)にした、C33 はその表を先頭の重なる 2 つの照らすディレクトリ(`.github/scripts/lib`・`.github/scripts`)を
# 持つ `usage.sh` の 1 行だけにした、C34 はその表をファイル名が同じ 2 つの lib(`.github/scripts/lib/usage.sh`・
# `harness/deps/lib/usage.sh`)の 2 行だけにした、検査のスクリプトの写し(`script_copy_of`)を呼ぶ。
# U14 は `run_without_neighbor_case` で呼ぶ(除くのは `root-directory.sh`)。
# U15 は一時ファイルを書けなくして `BASH_COMPAT=50` を付けた bash(`cases-fixtures.sh` の `run_compat50_bash_with_unwritable_temp_files`)で
# 呼ぶ。U15 は、同じ bash で 1 行のヒアドキュメントが落ちることを先に確かめ(`heredoc_readable_in_compat50_without_temp_files`)、
# 成り立たなければ飛ばしたことを `skip` の行で出す。
# 検査は照らす lib の表を `checked_libs="$(cat <<'checked_libs'` で始まるヒアドキュメント(1 行 1 つの
# `<lib の根からのパス>|<照らすディレクトリ>…`)に持つ。
# 見出し「通す形」と「見ない形」の下のケースは、その形と同じ木に置いた対照の 1 行(`place_control` が置く `zz-control.sh` を
# `rust-tokens.sh` の一覧に無い使う側として報告する行)だけが出る `deny`(P1・M7・M8 だけは、違反の無い木で何も出さない `pass`)。
# 見出し「落とす側へ倒した代償」の下のケースは、検査が落とす側へ倒して出す `deny`(O7 は一覧の外の使う側の名前、それ以外は
# 一覧に無い使う側として出す)。
# 見出し「一覧の読み方」の下のケースは、一覧を終える行を今の読み方のとおりに固定する `deny`(一覧が終わった後ろの項を、一覧の
# 見出しの行の「一覧に無い使う側」と、その項の行の「一覧の外の使う側の名前」で出す)。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。
#
# 使い方: bash harness/githooks/lib/lib-users-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"
script="$here/lib-users.sh"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

tree="$work/tree"

# 検査が違反を報告するときの見出し。
heading='^lib の使う側の一覧'

# 木の lib のディレクトリ。
lib_dir="$tree/harness/githooks/lib"

# 違反の行に出る、偽の lib の根からのパス。
lexical='harness/githooks/lib/rust-lexical.sh'
tokens='harness/githooks/lib/rust-tokens.sh'
paths='harness/githooks/lib/test-file-path.sh'
places='harness/githooks/lib/io-places.sh'
clippy='harness/githooks/lib/disallowed-clippy.sh'
src_root='harness/githooks/lib/crate-src-root.sh'
brackets='harness/githooks/lib/pair-brackets-check.sh'
metadata='harness/githooks/lib/cargo-metadata.sh'
by_name='harness/githooks/lib/files-by-name.sh'
root_directory='harness/githooks/lib/root-directory.sh'
listed='harness/githooks/lib/listed-place.sh'
usage='.github/scripts/lib/usage.sh'
range='.github/scripts/lib/commit-range.sh'
age='harness/deps/lib/publish-age.sh'
deps_usage='harness/deps/lib/usage.sh'

# `place_control` が置く対照を報告する行(`place_tokens_lib` が置く `rust-tokens.sh` の見出しは 5 行目)。
control_line="$tokens:5: 一覧に無い使う側 zz-control.sh"

# 木の lib のディレクトリの下に、そこからのパスでファイルを置く。中身は標準入力から読んだもの。
#
# $1 lib のディレクトリからのパス
place_in_lib_dir() {
  place_file_under "$lib_dir" "$1"
}

# lib を読み込む行(`<コマンド> "$(dirname -- "$0")/<lib>"<後ろ>`)を出す。
#
# $1 読み込むコマンド(`.`・`source`・`if ! .`・`true && .`・`# .` など。行頭からそのまま書く)
# $2 `$(dirname -- "$0")` から見た、読み込む lib のパス
# $3 lib のパスの後ろに続ける字(省くと何も続けない)
sourcing_line_of() {
  printf '%s "$(dirname -- "$0")/%s"%s\n' "$1" "$2" "${3:-}"
}

# 1 行目を `#!/usr/bin/env bash`、2 行目を lib を `.` で読み込む行にし、3 行目から本文(標準入力から読んだもの)を続けたファイルを
# 置く。
#
# $1 置くディレクトリ
# $2 そのディレクトリからのパス
# $3 `$(dirname -- "$0")` から見た、読み込む lib のパス
place_sourcing_file_under() {
  { printf '#!/usr/bin/env bash\n' && sourcing_line_of . "$3" && cat; } | place_file_under "$1" "$2"
}

# 木の lib のディレクトリの下に、lib を読み込む行の後ろに本文(標準入力から読んだもの)を続けたファイルを置く(形は
# `place_sourcing_file_under`)。
#
# $1 lib のディレクトリからのパス
# $2 `$(dirname -- "$0")` から見た、読み込む lib のパス
place_sourcing_user() {
  place_sourcing_file_under "$lib_dir" "$1" "$2"
}

# 偽の `rust-lexical.sh` を置く。見出しは 5 行目、項は 6 行目(`alder.sh`。7 行目はその続きの行)と 8 行目(`birch.sh`)、
# Why の行は 10 行目。
#
# $1 10 行目の `# Why: ` に続ける文(省くと、使う側の名前を持たない文)
place_lexical_lib() {
  place_in_lib_dir rust-lexical.sh <<SH
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: \`lexical_part\` を連結する
#   連結の順は問わない
# - birch.sh: \`lexical_space\` だけ
#
# Why: ${1:-直す先は 1 つしかない。}
lexical_part='x'
lexical_space='y'
SH
}

# 偽の `rust-tokens.sh` を置く。見出しは 5 行目、項は 6 行目(`alder.sh`)。
place_tokens_lib() {
  place_in_lib_dir rust-tokens.sh <<'SH'
# shellcheck shell=bash
#
# 偽の字句の分け方。
#
# 使う側(source して連結する)
# - alder.sh: `tokens_part` を連結する
#
tokens_part='z'
SH
}

# 偽の `test-file-path.sh` を置く。見出しは 5 行目、項は 6 行目(`cedar.sh`)。
place_paths_lib() {
  place_in_lib_dir test-file-path.sh <<'SH'
# shellcheck shell=bash
#
# 偽のパスの決め方。
#
# 使う側(どれも source する)
# - cedar.sh: `path_files_under` で走らせる
#
path_files_under() {
  printf '%s\n' "$1"
}
SH
}

# 1 つの使う側だけを一覧に持つ偽の lib を置く。見出しは 5 行目、項は 6 行目。
#
# $1 lib のファイル名
# $2 項の使う側のファイル名
# $3 lib が行頭で定義する行
place_single_user_lib() {
  place_in_lib_dir "$1" <<SH
# shellcheck shell=bash
#
# 偽の lib。
#
# 使う側(どれも source する)
# - $2: 名前を読む
#
$3
SH
}

# 偽の `.github/scripts/lib/usage.sh` を置く。見出しは 5 行目、項は 6 行目(`.github/scripts/hazel.sh`)、Why の行は 8 行目。
#
# $1 8 行目の `# Why: ` に続ける文(省くと、使う側の名前を持たない文)
place_usage_lib() {
  place_file_under "$tree" .github/scripts/lib/usage.sh <<SH
# shellcheck shell=bash
#
# 偽の使い方。
#
# 使う側(どれも source する)
# - .github/scripts/hazel.sh: \`usage_part\` を呼ぶ
#
# Why: ${1:-直す先は 1 つしかない。}
usage_part() { :; }
SH
}

# `harness/githooks/lib` の外の偽の lib と、その一覧のとおりに lib を読み込んで名前を使う使う側を置く。`commit-range.sh` と
# `publish-age.sh` の見出しは 5 行目で、項は `commit-range.sh` が 6 行目(`.github/scripts/hazel.sh`)、`publish-age.sh` が
# 6 行目(`harness/deps/yew.sh`)と 7 行目(`.github/scripts/willow.sh`)。
place_outside_libs() {
  place_usage_lib || return 1
  place_file_under "$tree" .github/scripts/lib/commit-range.sh <<'SH' || return 1
# shellcheck shell=bash
#
# 偽の範囲。
#
# 使う側(どれも source する)
# - .github/scripts/hazel.sh: `range_part` を読む
#
range_part='span'
SH
  place_file_under "$tree" harness/deps/lib/publish-age.sh <<'SH' || return 1
# shellcheck shell=bash
#
# 偽の期間。
#
# 使う側(どれも source する)
# - harness/deps/yew.sh: `age_part` を読む
# - .github/scripts/willow.sh: `age_part` を読む
#
age_part='days'
SH
  place_file_under "$tree" .github/scripts/hazel.sh <<'SH' || return 1
#!/usr/bin/env bash
. "$(dirname -- "$0")/lib/usage.sh"
. "$(dirname -- "$0")/lib/commit-range.sh"
range="$range_part"
usage_part
SH
  place_sourcing_file_under "$tree/.github/scripts" willow.sh ../../harness/deps/lib/publish-age.sh <<<'age="$age_part"' ||
    return 1
  place_sourcing_file_under "$tree/harness/deps" yew.sh lib/publish-age.sh <<<'age="$age_part"'
}

# 前のケースの木を消し、`harness/githooks/lib` の 12 の偽の lib と、その一覧のとおりに lib を読み込んで名前を使う `alder.sh`・
# `birch.sh`・`cedar.sh`・`elm.sh`・`fir.sh`・`pine.sh`・`rowan.sh`・`aspen.sh`・`beech.sh`・`linden.sh`・`holly.sh`・`poplar.sh` を置き、`place_outside_libs` で
# 外の偽の lib と使う側を置き、空の `harness/records` を置く。
place_tree() {
  rm -rf "$tree" || return 1
  place_lexical_lib && place_tokens_lib && place_paths_lib || return 1
  place_single_user_lib io-places.sh elm.sh "places_part='p'" || return 1
  place_single_user_lib disallowed-clippy.sh fir.sh "clippy_part() { :; }" || return 1
  place_single_user_lib crate-src-root.sh pine.sh "root_part='r'" || return 1
  place_single_user_lib pair-brackets-check.sh rowan.sh "brackets_part() { :; }" || return 1
  place_sourcing_user elm.sh io-places.sh <<<'places="$places_part"' || return 1
  place_sourcing_user fir.sh disallowed-clippy.sh <<<'clippy_part' || return 1
  place_sourcing_user pine.sh crate-src-root.sh <<<'root="$root_part"' || return 1
  place_sourcing_user rowan.sh pair-brackets-check.sh <<<'brackets_part' || return 1
  place_single_user_lib cargo-metadata.sh aspen.sh "metadata_part='m'" || return 1
  place_single_user_lib files-by-name.sh beech.sh "by_name_part() { :; }" || return 1
  place_sourcing_user aspen.sh cargo-metadata.sh <<<'metadata="$metadata_part"' || return 1
  place_sourcing_user beech.sh files-by-name.sh <<<'by_name_part' || return 1
  place_single_user_lib root-directory.sh linden.sh "cwd_part() { :; }" || return 1
  place_sourcing_user linden.sh root-directory.sh <<<'cwd_part' || return 1
  place_single_user_lib listed-place.sh holly.sh "listed_part='l'" || return 1
  place_sourcing_user holly.sh listed-place.sh <<<'listed="$listed_part"' || return 1
  place_single_user_lib inherited-shell-state.sh poplar.sh "shell_options_part() { :; }" || return 1
  place_sourcing_user poplar.sh inherited-shell-state.sh <<<'shell_options_part' || return 1
  place_in_lib_dir alder.sh <<'SH' || return 1
#!/usr/bin/env bash
. "$(dirname -- "$0")/rust-lexical.sh"
. "$(dirname -- "$0")/rust-tokens.sh"
program="$lexical_part$tokens_part"
SH
  place_in_lib_dir birch.sh <<'SH' || return 1
#!/usr/bin/env bash
. "$(dirname -- "$0")/rust-lexical.sh"
pattern="$lexical_space"
SH
  place_in_lib_dir cedar.sh <<'SH' || return 1
#!/usr/bin/env bash
. "$(dirname -- "$0")/test-file-path.sh"
path_files_under crates
SH
  place_outside_libs || return 1
  mkdir -p "$tree/harness/records" || return 1
}

# `rust-tokens.sh` を読み込んでその名前を使い、その一覧に無い `zz-control.sh` を置く(報告は `control_line`)。
place_control() {
  place_sourcing_user zz-control.sh rust-tokens.sh <<<'control="$tokens_part"'
}

# 落とす形

place_tree || exit 1
place_sourcing_user larch.sh rust-lexical.sh <<'SH' || exit 1
first="$lexical_part"
second="$lexical_part"
SH
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'C1 一覧に無い使う側(名前を 2 行で読む larch.sh)を、その lib の見出しの行に 1 回だけ出す' run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh rust-tokens.sh <<<'braced="${tokens_part}"' || exit 1
run_case deny "$tokens:5: 一覧に無い使う側 larch.sh" \
  'C2 名前を ${…} で読むファイルも使う側に数え、一覧に無ければ見出しの行に出す' run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh test-file-path.sh <<<'path_files_under crates' || exit 1
run_case deny "$paths:5: 一覧に無い使う側 larch.sh" \
  'C3 lib が定義する関数を呼ぶファイルも使う側に数え、一覧に無ければ見出しの行に出す' run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
# - maple.sh: `lexical_part` を連結する
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$lexical:9: 使っていない項" \
  'C4 同じディレクトリに無いファイル(maple.sh)の項を 使っていない項 としてその行に出す' run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-tokens.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の分け方。
#
# 使う側(source して連結する)
# - alder.sh: `tokens_part` を連結する
# - birch.sh: `tokens_part` を連結する
#
tokens_part='z'
SH
place_in_lib_dir birch.sh <<'SH' || exit 1
#!/usr/bin/env bash
. "$(dirname -- "$0")/rust-lexical.sh"
. "$(dirname -- "$0")/rust-tokens.sh"
pattern="$lexical_space"
SH
run_case deny "$tokens:7: 使っていない項" \
  'C5 その lib を読み込んでも別の lib の名前だけを読むファイル(birch.sh)の項を、その lib の名前を読まないので 使っていない項 として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
# - alder.sh: もう一度書いた項
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$lexical:9: 2 回目の項" \
  'C6 同じ使う側の項が 2 回出れば、2 回目の行に 2 回目の項 を出す' run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir test-file-path.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽のパスの決め方。
#
path_files_under() {
  printf '%s\n' "$1"
}
SH
run_case deny "$paths:1: 見出し \`# 使う側\` が無い" \
  'C7 見出し # 使う側 が無い lib は、使う側(cedar.sh)がいても 1 行目に 見出し `# 使う側` が無い の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_lexical_lib 'alder.sh と同じ形で読む。' || exit 1
run_case deny "$lexical:10: 一覧の外の使う側の名前 alder.sh" \
  'C8 一覧の外の行(Why)に使う側の名前を .sh 付き(alder.sh)で書けば、その行に出す' run_with_root "$tree"

place_tree || exit 1
place_lexical_lib 'alder と同じ形で読む。' || exit 1
run_case deny "$lexical:10: 一覧の外の使う側の名前 alder.sh" \
  'C9 一覧の外の行(Why)に使う側の名前を語幹(alder)で書いても、その行に出す' run_with_root "$tree"

place_tree || exit 1
place_lexical_lib 'cedar.sh と同じく source する。' || exit 1
run_case deny "$lexical:10: 一覧の外の使う側の名前 cedar.sh" \
  'C10 別の lib の使う側(test-file-path.sh の一覧の cedar.sh)の名前を Why に書いても、その行に出す' run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
# birch.sh の読み方は rust-tokens.sh の冒頭。
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$lexical:9: 一覧の外の使う側の名前 birch.sh" \
  'C11 一覧のすぐ後ろの、字下げの無い # の行は続きの行と読まず、そこに書いた使う側の名前(birch.sh)を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir birch.sh <<'SH' || exit 1
#!/usr/bin/env bash
. "$(dirname -- "$0")/rust-lexical.sh"
# pattern="$lexical_space"
SH
run_case deny "$lexical:8: 使っていない項" \
  'C12 # で始まる行でだけ lib の名前を出すファイル(birch.sh)の項を 使っていない項 として出す' run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
# - maple.sh: `lexical_part` を連結する
#
# Why: maple.sh と同じ形で読む。
lexical_part='x'
lexical_space='y'
SH
run_case deny "$lexical:9: 使っていない項"$'\n'"$lexical:11: 一覧の外の使う側の名前 maple.sh" \
  'C13 一覧にあるが使っていない項の名前(maple.sh)を Why に書けば、項の 使っていない項 と Why の行の両方を出す' \
  run_with_root "$tree"

place_tree || exit 1
place_lexical_lib 'larch.sh と同じ形で読む。' || exit 1
place_sourcing_user larch.sh rust-lexical.sh <<<'unlisted="$lexical_part"' || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh"$'\n'"$lexical:10: 一覧の外の使う側の名前 larch.sh" \
  'C14 一覧に無い使う側の名前(larch.sh)を Why に書けば、見出しの行の 一覧に無い使う側 と Why の行の両方を出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
run_case deny "$control_line" 'D1 引数なしで呼ぶと、カレントディレクトリを根として検査する' run_in_root "$tree"

place_tree || exit 1
place_lexical_lib 'rust-tokens.sh の字句と同じ字を読む。' || exit 1
place_in_lib_dir rust-tokens.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の分け方。
#
# 使う側(source して連結する)
# - alder.sh: `tokens_part` を連結する
#
. "$(dirname -- "${BASH_SOURCE[0]}")/rust-lexical.sh"
tokens_part="z$lexical_part"
SH
place_in_lib_dir test-file-path.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽のパスの決め方。
#
# 使う側(どれも source する)
# - cedar.sh: `path_files_under` で走らせる
#
# Why: rust-tokens.sh の awk も同じパスを読む。
path_files_under() {
  printf '%s\n' "$1"
}
SH
run_case deny "$lexical:5: 一覧に無い使う側 rust-tokens.sh" \
  'C15 表の lib(rust-tokens.sh)がコードの行で別の表の lib を読み込んでその名前を読めば一覧に無い使う側として出し、lib の Why に書いたそのファイル名は出さない' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh rust-lexical.sh <<<'joined="$lexical_part_x$lexical_part"' || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'C16 1 行の中で、後ろに識別子の字が続く綴り(lexical_part_x)の後ろに lib の名前がそのまま出れば使う側に数えて出す' \
  run_with_root "$tree"

place_tree || exit 1
place_lexical_lib 'xalder.sh alder.sh の順に読む。' || exit 1
run_case deny "$lexical:10: 一覧の外の使う側の名前 alder.sh" \
  'C17 1 行の中で、前にファイル名の字が付く綴り(xalder.sh)の後ろに使う側の名前(alder.sh)がそのまま出れば、その行に出す' \
  run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する。alder.sh を先に読む)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$lexical:5: 一覧の外の使う側の名前 alder.sh" \
  'C18 一覧の見出しの注に使う側の名前(alder.sh)を書けば、見出しの行に出す' run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
lexical_origin='birch.sh'
SH
run_case deny "$lexical:12: 一覧の外の使う側の名前 birch.sh" \
  'C19 lib のコードの行に使う側の名前(birch.sh)を書けば、その行に出す' run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh rust-lexical.sh <<<'first="$lexical_part"' || exit 1
place_sourcing_user maple.sh rust-lexical.sh <<<'second="$lexical_part"' || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh"$'\n'"$lexical:5: 一覧に無い使う側 maple.sh" \
  'C20 1 つの lib に一覧に無い使う側が 2 つ(larch.sh・maple.sh)あれば、見出しの行に 1 つずつ出す' run_with_root "$tree"

place_tree || exit 1
place_lexical_lib 'alder.sh と birch.sh は同じ形で読む。' || exit 1
run_case deny "$lexical:10: 一覧の外の使う側の名前 alder.sh"$'\n'"$lexical:10: 一覧の外の使う側の名前 birch.sh" \
  'C21 一覧の外の 1 行に使う側の名前を 2 つ(alder.sh・birch.sh)書けば、その行に名前ごとに出す' run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir birch.sh <<<'pattern="$lexical_space"' || exit 1
run_case deny "$lexical:8: 使っていない項" \
  'C22 lib の名前を読むが lib を読み込まないファイル(birch.sh)の項を 使っていない項 として出す' run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh io-places.sh <<<'unlisted="$places_part"' || exit 1
run_case deny "$places:5: 一覧に無い使う側 larch.sh" \
  'T1 io-places.sh を読み込んで名前を読む一覧に無い使う側(larch.sh)を、その lib の見出しの行に出す' run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh disallowed-clippy.sh <<<'clippy_part' || exit 1
run_case deny "$clippy:5: 一覧に無い使う側 larch.sh" \
  'T2 disallowed-clippy.sh を読み込んで関数を呼ぶ一覧に無い使う側(larch.sh)を、その lib の見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh crate-src-root.sh <<<'unlisted="$root_part"' || exit 1
run_case deny "$src_root:5: 一覧に無い使う側 larch.sh" \
  'T3 crate-src-root.sh を読み込んで名前を読む一覧に無い使う側(larch.sh)を、その lib の見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh pair-brackets-check.sh <<<'brackets_part' || exit 1
run_case deny "$brackets:5: 一覧に無い使う側 larch.sh" \
  'T4 pair-brackets-check.sh を読み込んで関数を呼ぶ一覧に無い使う側(larch.sh)を、その lib の見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh cargo-metadata.sh <<<'unlisted="$metadata_part"' || exit 1
run_case deny "$metadata:5: 一覧に無い使う側 larch.sh" \
  'T5 cargo-metadata.sh を読み込んで名前を読む一覧に無い使う側(larch.sh)を、その lib の見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh files-by-name.sh <<<'by_name_part' || exit 1
run_case deny "$by_name:5: 一覧に無い使う側 larch.sh" \
  'T6 files-by-name.sh を読み込んで関数を呼ぶ一覧に無い使う側(larch.sh)を、その lib の見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh root-directory.sh <<<'cwd_part' || exit 1
run_case deny "$root_directory:5: 一覧に無い使う側 larch.sh" \
  'T7 root-directory.sh を読み込んで関数を呼ぶ一覧に無い使う側(larch.sh)を、その lib の見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh listed-place.sh <<<'unlisted="$listed_part"' || exit 1
run_case deny "$listed:5: 一覧に無い使う側 larch.sh" \
  'T8 listed-place.sh を読み込んで名前を読む一覧に無い使う側(larch.sh)を、その lib の見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of 'if ! .' rust-lexical.sh '; then exit 2; fi' && printf '%s\n' 'guarded="$lexical_part"'; } |
  place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'N4 if ! . で lib を読み込んで名前を読むファイル(larch.sh)も使う側に数え、一覧に無ければ見出しの行に出す' run_with_root "$tree"

place_tree || exit 1
{ printf '%s\n' 'early="$lexical_part"' && sourcing_line_of . rust-lexical.sh; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'N5 名前を読む行が lib を読み込む行より前にあるファイル(larch.sh)も使う側に数え、一覧に無ければ見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of source rust-lexical.sh && printf '%s\n' 'spelled="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'N7 source の綴りで lib を読み込んで名前を読むファイル(larch.sh)も使う側に数え、一覧に無ければ見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of 'true && .' rust-lexical.sh && printf '%s\n' 'chained="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'N8 && の後ろの . で lib を読み込んで名前を読むファイル(larch.sh)も使う側に数え、一覧に無ければ見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of 'true;.' rust-lexical.sh && printf '%s\n' 'chained="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'N9 空白を挟まない ; の直後の . で lib を読み込んで名前を読むファイル(larch.sh)も使う側に数え、一覧に無ければ見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of '(.' rust-lexical.sh ')' && printf '%s\n' 'grouped="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'N10 空白を挟まない ( の直後の . で lib を読み込んで名前を読むファイル(larch.sh)も使う側に数え、一覧に無ければ見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of 'true&&.' rust-lexical.sh && printf '%s\n' 'chained="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'N11 空白を挟まない && の直後の . で lib を読み込んで名前を読むファイル(larch.sh)も使う側に数え、一覧に無ければ見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of 'false||.' rust-lexical.sh && printf '%s\n' 'chained="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'N12 空白を挟まない || の直後の . で lib を読み込んで名前を読むファイル(larch.sh)も使う側に数え、一覧に無ければ見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of $'true &&\t.' rust-lexical.sh && printf '%s\n' 'chained="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'N13 タブの直後の . で lib を読み込んで名前を読むファイル(larch.sh)も使う側に数え、一覧に無ければ見出しの行に出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_file_under "$tree/.github/scripts" larch.sh lib/usage.sh <<<'usage_part' || exit 1
run_case deny "$usage:5: 一覧に無い使う側 .github/scripts/larch.sh" \
  'C23 照らすディレクトリが lib のディレクトリと違う lib(usage.sh)の一覧に無い使う側(.github/scripts/larch.sh)を、根からのパスで見出しの行に 1 回だけ出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_file_under "$tree/.github/scripts" larch.sh ../../harness/deps/lib/publish-age.sh <<<'first="$age_part"' || exit 1
place_sourcing_file_under "$tree/harness/deps" larch.sh lib/publish-age.sh <<<'second="$age_part"' || exit 1
run_case deny "$age:5: 一覧に無い使う側 .github/scripts/larch.sh"$'\n'"$age:5: 一覧に無い使う側 harness/deps/larch.sh" \
  'C24 照らすディレクトリを 2 つ持つ lib(publish-age.sh)は、両方のディレクトリの一覧に無い使う側(larch.sh)を根からのパスで 1 つずつ出す' \
  run_with_root "$tree"

place_tree || exit 1
place_file_under "$tree" .github/scripts/lib/usage.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の使い方。
#
# 使う側(どれも source する)
# - .github/scripts/hazel.sh: `usage_part` を呼ぶ
# - .github/scripts/maple.sh: `usage_part` を呼ぶ
#
usage_part() { :; }
SH
run_case deny "$usage:7: 使っていない項" \
  'C25 根からのパスで書いた項のファイル(.github/scripts/maple.sh)が無ければ、使っていない項 としてその行に出す' \
  run_with_root "$tree"

place_tree || exit 1
place_file_under "$tree" .github/scripts/lib/commit-range.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の範囲。
#
# 使う側(どれも source する)
# - hazel.sh: `range_part` を読む
#
range_part='span'
SH
run_case deny "$range:5: 一覧に無い使う側 .github/scripts/hazel.sh"$'\n'"$range:6: 使っていない項" \
  'C26 lib のディレクトリの外の使う側をファイル名だけ(hazel.sh)で書けば、その項を 使っていない項 とし、使う側を根からのパスで 一覧に無い使う側 として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_usage_lib '.github/scripts/hazel.sh と同じ形で読む。' || exit 1
run_case deny "$usage:8: 一覧の外の使う側の名前 .github/scripts/hazel.sh" \
  'C27 一覧の外の行(Why)に lib のディレクトリの外の使う側を根からのパス(.github/scripts/hazel.sh)で書けば、その行に根からのパスで出す' \
  run_with_root "$tree"

place_tree || exit 1
place_usage_lib 'hazel と同じ形で読む。' || exit 1
run_case deny "$usage:8: 一覧の外の使う側の名前 .github/scripts/hazel.sh" \
  'C28 一覧の外の行(Why)に lib のディレクトリの外の使う側を語幹(hazel)で書いても、その行に根からのパスで出す' \
  run_with_root "$tree"

place_tree || exit 1
place_lexical_lib 'willow.sh と同じく source する。' || exit 1
run_case deny "$lexical:10: 一覧の外の使う側の名前 .github/scripts/willow.sh" \
  'C29 harness/githooks/lib の lib の Why に、別のディレクトリの使う側(publish-age.sh の一覧の willow.sh)の名前を書けば、その行に根からのパスで出す' \
  run_with_root "$tree"

place_tree || exit 1
place_usage_lib 'alder.sh と同じく source する。' || exit 1
run_case deny "$usage:8: 一覧の外の使う側の名前 harness/githooks/lib/alder.sh" \
  'C30 harness/githooks/lib の外の lib(usage.sh)の Why に、harness/githooks/lib の使う側の名前(alder.sh)を書けば、その行に根からのパスで出す' \
  run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - harness/githooks/lib/alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$lexical:5: 一覧に無い使う側 alder.sh"$'\n'"$lexical:6: 使っていない項" \
  'C31 lib と同じディレクトリの使う側を根からのパス(harness/githooks/lib/alder.sh)で書けば、その項を 使っていない項 とし、使う側をファイル名で 一覧に無い使う側 として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_file_under "$tree" harness/deps/lib/publish-age.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の期間。
#
# 使う側(どれも source する)
# - harness/deps/yew.sh: `age_part` を読む
# - .github/scripts/willow.sh: `age_part` を読む
# - harness/githooks/lib/larch.sh: `age_part` を読む
#
age_part='days'
SH
place_sourcing_user larch.sh ../../deps/lib/publish-age.sh <<<'outside="$age_part"' || exit 1
run_case deny "$age:8: 使っていない項" \
  'C32 照らすディレクトリでない場所の、lib を読み込んで名前を読むファイル(harness/githooks/lib/larch.sh)の項は 使っていない項 として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_file_under "$tree/.github/scripts" larch.sh lib/usage.sh <<<'usage_part' || exit 1
overlapping_dirs_script="$(script_copy_of "$work/C33-script" checked_libs "$usage|.github/scripts/lib .github/scripts")" || exit 1
run_case deny "$usage:5: 一覧に無い使う側 .github/scripts/larch.sh" \
  'C33 先頭が重なる照らすディレクトリ(.github/scripts/lib の後ろの .github/scripts)も別のディレクトリとして照らし、一覧に無い使う側(.github/scripts/larch.sh)を出す' \
  bash "$overlapping_dirs_script" "$tree"

place_tree || exit 1
place_file_under "$tree" harness/deps/lib/usage.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の別の使い方。
#
# 使う側(どれも source する)
# - harness/deps/spruce.sh: `deps_usage_part` を呼ぶ
#
deps_usage_part() { :; }
SH
place_sourcing_file_under "$tree/harness/deps" spruce.sh lib/usage.sh <<<'deps_usage_part' || exit 1
place_sourcing_file_under "$tree/harness/deps" larch.sh lib/usage.sh <<<'deps_usage_part' || exit 1
same_name_libs_script="$(script_copy_of "$work/C34-script" checked_libs \
  "$usage|.github/scripts"$'\n'"$deps_usage|harness/deps")" || exit 1
run_case deny "$deps_usage:5: 一覧に無い使う側 harness/deps/larch.sh" \
  'C34 ファイル名が同じ表の lib(.github/scripts/lib/usage.sh・harness/deps/lib/usage.sh)をどちらも lib として読み、後ろの lib の一覧に無い使う側(harness/deps/larch.sh)を出す' \
  bash "$same_name_libs_script" "$tree"

place_tree || exit 1
place_file_under "$tree" harness/deps/lib/publish-age.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の期間。
#
# 使う側(どれも source する)
# - harness/deps/yew.sh: `age_part` を読む
# - .github/scripts/willow.sh: `age_part` を読む
# - harness/deps/usage.sh: `age_part` を読む
#
age_part='days'
SH
place_sourcing_file_under "$tree/harness/deps" usage.sh lib/publish-age.sh <<<'named="$age_part"' || exit 1
place_lexical_lib 'usage.sh と同じ形で読む。' || exit 1
run_case deny "$lexical:10: 一覧の外の使う側の名前 harness/deps/usage.sh" \
  'C35 表の lib(.github/scripts/lib/usage.sh)とファイル名が同じ使う側(harness/deps/usage.sh)の名前を Why に書けば、lib と読まずにその行に出す' \
  run_with_root "$tree"

# 通す形

place_tree || exit 1
run_case pass '' 'P1 偽の lib の一覧と使う側が合っている木なら exit 0 で何も出さない' run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_user larch.sh rust-lexical.sh <<<'# commented="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'P2 lib を読み込んでも # で始まる行でだけ lib の名前を出すファイル(larch.sh)は使う側に数えず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
lexical_joined="$lexical_part$lexical_space"
. "$(dirname -- "${BASH_SOURCE[0]}")/rust-lexical.sh"
SH
run_case deny "$control_line" \
  'P3 lib が自分を読み込む行と自分の名前を読む行(lexical_joined="$lexical_part…")を持っても lib 自身を使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   cedar.sh と同じ順で連結する
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$control_line" \
  'P4 項の続きの行(字下げした # の行)に書いた使う側の名前(cedar.sh)は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir test-file-path.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽のパスの決め方。
#
# 使う側
# - cedar.sh: `path_files_under` で走らせる
#
path_files_under() {
  printf '%s\n' "$1"
}
SH
run_case deny "$control_line" \
  'P5 注の (…) を持たない見出し # 使う側 も見出しと読み、その一覧と照らして対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir larch.sh <<'SH' || exit 1
#!/usr/bin/env bash
. "$(dirname -- "$0")/rust-lexical.sh"
SH
run_case deny "$control_line" \
  'P6 lib を source するだけで名前を使わないファイル(larch.sh)は使う側に数えず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_lexical_lib 'oak.sh と同じ形で読む。' || exit 1
run_case deny "$control_line" \
  'P7 使う側でも一覧の項でもないファイルの名前(oak.sh)を Why に書いても出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir rust-tokens.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の分け方。
#
# 使う側との約束
# - 先に別の awk を連結する
#
# 使う側(source して連結する)
# - alder.sh: `tokens_part` を連結する
#
tokens_part='z'
SH
run_case deny "$tokens:8: 一覧に無い使う側 zz-control.sh" \
  'P8 見出しの前の # 使う側との約束 を見出しと読まず、後ろの # 使う側(…) の一覧と照らして対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_user larch.sh test-file-path.sh <<<'path_files_under_x crates' || exit 1
run_case deny "$control_line" \
  'P9 lib の関数名の後ろに識別子の字が続く名前(path_files_under_x)を呼ぶファイルは使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_user larch.sh test-file-path.sh <<<'xpath_files_under crates' || exit 1
run_case deny "$control_line" \
  'P10 lib の関数名の前に識別子の字が付く名前(xpath_files_under)を呼ぶファイルは使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
# - rust-tokens.sh: `lexical_part` を値に含める
#
# Why: rust-tokens.sh の字句と同じ字を読む。
lexical_part='x'
lexical_space='y'
SH
place_in_lib_dir rust-tokens.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の分け方。
#
# 使う側(source して連結する)
# - alder.sh: `tokens_part` を連結する
#
. "$(dirname -- "${BASH_SOURCE[0]}")/rust-lexical.sh"
tokens_part="z$lexical_part"
SH
run_case deny "$control_line" \
  'P11 別の表の lib の名前を読む表の lib(rust-tokens.sh)を一覧に載せれば、Why に書いたそのファイル名も出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_lexical_lib 'alder-cases.sh と x-alder は別のファイル。' || exit 1
run_case deny "$control_line" \
  'P12 使う側の語幹の前後にファイル名の字が続く綴り(alder-cases.sh・x-alder)を Why に書いても出さず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control && mv "$tree" "$work/review=tree" || exit 1
run_case deny "$control_line" \
  'P13 = を含む相対の根(review=tree)を渡しても、その根の lib と使う側を照らして対照の 1 行だけを出す' \
  run_with_relative_root "$work" 'review=tree'

run_case deny "$control_line" \
  'P14 P13 と同じ木を ./ で始まる相対の根(./review=tree)で渡しても、対照の 1 行だけを出す' \
  run_with_relative_root "$work" './review=tree'

place_tree && place_control || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - sample helper.sh: `lexical_part` を連結する
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
SH
place_sourcing_user 'sample helper.sh' rust-lexical.sh <<<'helper="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'P15 空白を含む名前の使う側(sample helper.sh)の項を一覧の先頭に書けば項と読み、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
# - larch:x.sh: `lexical_part` を連結する
#
lexical_part='x'
lexical_space='y'
SH
place_sourcing_user 'larch:x.sh' rust-lexical.sh <<<'colon="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'P16 空白の続かない : を含む名前の使う側(larch:x.sh)の項も項と読み、対照の 1 行だけを出す' \
  run_with_root "$tree"

rm -rf "$work/review=tree" || exit 1
place_tree && place_control && mv "$tree" "$work/review=tree" || exit 1
run_case deny "$control_line" \
  'P17 CDPATH=. を入れて ./ の無い相対の根(review=tree)を渡しても、その根を照らして対照の 1 行だけを出す' \
  env CDPATH=. bash -c 'cd "$1" && bash "$2" review=tree </dev/null' _ "$work" "$script"

place_tree && place_control || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
# - a.sh: `lexical_part` を連結する
#
lexical_part='x'
lexical_space='y'
SH
place_sourcing_user a.sh rust-lexical.sh <<<'single="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'P18 1 字の名前の使う側(a.sh)の項も項と読み、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control && mv "$tree" "$work/-tree" || exit 1
run_case deny "$control_line" \
  'P19 - で始まる相対の根(-tree)を渡しても、その根の lib と使う側を照らして対照の 1 行だけを出す' \
  run_with_relative_root "$work" '-tree'

place_tree && place_control || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   # - x.sh: y
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$control_line" \
  'P20 項の後ろの、字下げした # - x.sh: y の行は続きの行のまま読んで項にせず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user zz-control.sh rust-lexical.sh <<<'control="$lexical_part"' || exit 1
mkdir "$work/P21-decoy" "$work/P21-anchor" && mv "$tree" "$work/P21-decoy/tree" || exit 1
ln -s "$work/P21-anchor" "$work/P21-decoy/link" || exit 1
place_tree && place_control || exit 1
run_case deny "$control_line" \
  'P21 リンクを通る相対の根(link/../tree)はリンク先の親の tree と読み、リンクの隣の tree(別の違反を持つ)を照らさずに対照の 1 行だけを出す' \
  run_with_relative_root "$work/P21-decoy" 'link/../tree'

place_tree || exit 1
place_sourcing_user zz-control.sh rust-lexical.sh <<<'control="$lexical_part"' || exit 1
mv "$tree" "$work/P22-oldpwd" || exit 1
place_tree && place_control && mv "$tree" "$work/-" || exit 1
run_case deny "$control_line" \
  'P22 根 - を渡せば、OLDPWD を別の違反を持つ木に向けて呼んでも - という名前のディレクトリを照らし、対照の 1 行だけを出す' \
  bash -c 'cd "$1" && OLDPWD="$2" bash "$3" - </dev/null' _ "$work" "$work/P22-oldpwd" "$script"

# 見ない形

place_tree && place_control || exit 1
place_in_lib_dir other-places.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 検査の表に無い lib。
#
# 使う側(どれも source する)
# - oak.sh: `other_part` を連結する
#
# Why: alder.sh と同じ形で読む。
other_part='w'
SH
run_case deny "$control_line" \
  'M1 検査の表に無い lib(other-places.sh)の、使っていない項と Why の使う側の名前は照らさず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_user sub/larch.sh rust-lexical.sh <<<'nested="$lexical_part"' || exit 1
place_sourcing_file_under "$tree/harness/githooks" larch.sh rust-lexical.sh <<<'parent="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'M2 lib と同じディレクトリの外(下の sub/larch.sh・上の harness/githooks/larch.sh)のファイルは使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_user larch.bash rust-lexical.sh <<<'other_suffix="$lexical_part"' || exit 1
place_sourcing_user README.md rust-lexical.sh <<<'`$lexical_part` を読む' || exit 1
run_case deny "$control_line" \
  'M3 lib と同じディレクトリの .sh 以外のファイル(larch.bash・README.md)は使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch.sh: `lexical_space` だけ
#
# 使う側(2 つ目の見出し)
# - oak.sh: `lexical_part` を連結する
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$control_line" \
  'M4 2 つ目の見出し # 使う側 の下の項(oak.sh)は一覧と読まず、使っていない項にせずに対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir test-file-path.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽のパスの決め方。
#
# 使う側(どれも source する)
# - cedar.sh: `path_files_under` で走らせる
#
path_files_under() {
  inner_root="$1"
  printf '%s\n' "$inner_root"
}
SH
place_sourcing_user larch.sh test-file-path.sh <<<'printf "%s\n" "$inner_root"' || exit 1
run_case deny "$control_line" \
  'M5 lib が字下げして定義する名前(関数の中の inner_root)を読むファイル(larch.sh)は使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_lexical_lib '連結して渡す検査はどれも同じ一覧を問う。' || exit 1
run_case deny "$control_line" \
  'M6 使う側を名前でなく役割で言い換えた Why(連結して渡す検査)は出さず、対照の 1 行だけを出す' run_with_root "$tree"

place_tree || exit 1
mkdir "$lib_dir/helpers.sh" || exit 1
run_case pass '' \
  'M7 lib と同じディレクトリの .sh で終わるディレクトリ(helpers.sh/)は使う側の候補にせず、違反の無い木なら exit 0 で何も出さない' \
  run_with_root "$tree"

place_tree || exit 1
ln -s /nonexistent "$lib_dir/broken.sh" || exit 1
run_case pass '' \
  'M8 lib と同じディレクトリの壊れたシンボリックリンク(broken.sh)は使う側の候補にせず、違反の無い木なら exit 0 で何も出さない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir larch.sh <<'SH' || exit 1
#!/usr/bin/env bash
own() {
  local lexical_part='own'
  printf '%s\n' "$lexical_part"
}
SH
run_case deny "$control_line" \
  'N1 lib を読み込まないファイル(larch.sh)の、lib の名前と同じ名前の自前の変数(local lexical_part)は使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_user larch.sh rust-tokens.sh <<<'other="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'N2 表の別の lib(rust-tokens.sh)だけを読み込んで rust-lexical.sh の名前を読むファイル(larch.sh)は使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_user larch.sh xrust-lexical.sh <<<'prefixed="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'N3 前に字の付くファイル名(xrust-lexical.sh)を読み込む行は lib を読み込む行と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
{ printf '#!/usr/bin/env bash\n' && sourcing_line_of '# .' rust-lexical.sh && printf '%s\n' 'commented="$lexical_part"'; } |
  place_in_lib_dir larch.sh || exit 1
run_case deny "$control_line" \
  'N6 # で始まる行で lib を読み込むファイル(larch.sh)は、名前を読んでも使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
printf '%s\n' 'bash ./rust-lexical.sh' 'run="$lexical_part"' | place_in_lib_dir larch.sh || exit 1
run_case deny "$control_line" \
  'N14 lib を ./ で実行する行(bash ./rust-lexical.sh)は lib を読み込む行と読まず、名前を読むファイル(larch.sh)も使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
{ sourcing_line_of 'echo resource' rust-lexical.sh && printf '%s\n' 'echoed="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$control_line" \
  'N15 語の途中の source(echo resource "…/rust-lexical.sh")は lib を読み込む行と読まず、名前を読むファイル(larch.sh)も使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_user larch.sh rust-lexical.sh-old <<<'suffixed="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'N16 後ろにファイル名の字が続くファイル名(rust-lexical.sh-old)を読み込む行は lib を読み込む行と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_user larch.sh x-rust-lexical.sh <<<'prefixed="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'N17 前に - で字の付くファイル名(x-rust-lexical.sh)を読み込む行は lib を読み込む行と読まず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_in_lib_dir rust-tokens.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の分け方。
#
# 使う側(source して連結する)
# - alder.sh: `tokens_part` を連結する
#
. "$(dirname -- "${BASH_SOURCE[0]}")/rust-lexical.sh"
tokens_part='z'
SH
place_sourcing_user larch.sh rust-tokens.sh <<<'through="$lexical_part"' || exit 1
run_case deny "$control_line" \
  'N18 rust-lexical.sh を読み込む lib(rust-tokens.sh)だけを読み込んで rust-lexical.sh の名前を読むファイル(larch.sh)は rust-lexical.sh の使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

place_tree && place_control || exit 1
place_sourcing_file_under "$tree/.github/scripts/lib" larch.sh usage.sh <<<'usage_part' || exit 1
place_sourcing_file_under "$tree/.github/scripts/sub" larch.sh ../lib/usage.sh <<<'usage_part' || exit 1
place_sourcing_file_under "$tree/.github" larch.sh scripts/lib/usage.sh <<<'usage_part' || exit 1
run_case deny "$control_line" \
  'M9 照らすディレクトリ(.github/scripts)でない場所(lib のディレクトリ .github/scripts/lib・下の .github/scripts/sub・上の .github)の、usage.sh を読み込んで名前を読むファイル(larch.sh)は使う側に数えず、対照の 1 行だけを出す' \
  run_with_root "$tree"

# 落とす側へ倒した代償

place_tree || exit 1
place_sourcing_user larch.sh rust-lexical.sh <<<'echo ready # $lexical_part' || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'O1 コードの行の後ろのコメントでだけ lib の名前を出すファイル(larch.sh)を使う側に数えて出す' run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh rust-lexical.sh <<'SH' || exit 1
own() {
  local lexical_part='own'
  printf '%s\n' "$lexical_part"
}
SH
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'O2 lib を読み込むファイル(larch.sh)の中では、lib の名前と同じ名前の自前の変数(local lexical_part)も使う側に数えて出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh rust-lexical.sh <<<'  # $lexical_part' || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'O3 字下げした # の行でだけ lib の名前を出すファイル(larch.sh)を使う側に数えて出す' run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of '  # .' rust-lexical.sh && printf '%s\n' 'indented="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'O4 字下げした # の行でだけ lib を読み込む行を書き、名前を読むファイル(larch.sh)を使う側に数えて出す' run_with_root "$tree"

place_tree || exit 1
{ sourcing_line_of 'echo ready # .' rust-lexical.sh && printf '%s\n' 'trailing="$lexical_part"'; } | place_in_lib_dir larch.sh || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'O5 コードの行の後ろのコメントでだけ lib を読み込む行を書き、名前を読むファイル(larch.sh)を使う側に数えて出す' \
  run_with_root "$tree"

place_tree || exit 1
place_sourcing_user larch.sh sub/rust-lexical.sh <<<'other="$lexical_part"' || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 larch.sh" \
  'O6 lib と同じファイル名の別のファイル(sub/rust-lexical.sh)を読み込んで lib の名前を読むファイル(larch.sh)を、lib のファイル名で当てて使う側に数えて出す' \
  run_with_root "$tree"

place_tree || exit 1
place_file_under "$tree" .github/scripts/lib/usage.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の使い方。
#
# 使う側(どれも source する)
# - .github/scripts/hazel.sh: `usage_part` を呼ぶ
# - .github/scripts/alder.sh: `usage_part` を呼ぶ
#
usage_part() { :; }
SH
place_sourcing_file_under "$tree/.github/scripts" alder.sh lib/usage.sh <<<'usage_part' || exit 1
place_lexical_lib 'alder.sh と同じ形で読む。' || exit 1
run_case deny "$lexical:10: 一覧の外の使う側の名前 alder.sh"$'\n'"$lexical:10: 一覧の外の使う側の名前 .github/scripts/alder.sh" \
  'O7 ファイル名が同じで別のディレクトリにある使う側(alder.sh・.github/scripts/alder.sh)は、一覧の外の行に書いたファイル名に両方を当てて出す' \
  run_with_root "$tree"

# 一覧の読み方

place_tree || exit 1
place_in_lib_dir test-file-path.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽のパスの決め方。
#
# 使う側(どれも source する)
#   どれも同じ順に走らせる
# - cedar.sh: `path_files_under` で走らせる
#
path_files_under() {
  printf '%s\n' "$1"
}
SH
run_case deny "$paths:5: 一覧に無い使う側 cedar.sh"$'\n'"$paths:7: 一覧の外の使う側の名前 cedar.sh" \
  'L1 項より前の、# の後に空白 3 つで始まる行は続きの行と読まずに一覧を終え、後ろの項(cedar.sh)を一覧の外の行として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#  連結の順は問わない
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$lexical:5: 一覧に無い使う側 birch.sh"$'\n'"$lexical:8: 一覧の外の使う側の名前 birch.sh" \
  'L2 項の後ろの、# の後に空白 2 つで始まる行は続きの行と読まずに一覧を終え、後ろの項(birch.sh)を一覧の外の行として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - birch: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$lexical:5: 一覧に無い使う側 birch.sh"$'\n'"$lexical:8: 一覧の外の使う側の名前 birch.sh" \
  'L3 名前が .sh で終わらない # - birch: の行は項と読まずに一覧を終え、その行を一覧の外の行として語幹で出す' \
  run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
# - larch: x.sh: `lexical_part` を連結する
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
SH
place_sourcing_user 'larch: x.sh' rust-lexical.sh <<<'spaced="$lexical_part"' || exit 1
run_case deny "$lexical:5: 一覧に無い使う側 birch.sh"$'\n'"$lexical:5: 一覧に無い使う側 larch: x.sh"$'\n'"$lexical:7: 一覧の外の使う側の名前 larch: x.sh"$'\n'"$lexical:8: 一覧の外の使う側の名前 birch.sh" \
  'L4 名前に : と空白(: )を含む # - larch: x.sh: の行は項と読まずに一覧を終え、その行と後ろの項(birch.sh)を一覧の外の行として出す' \
  run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir rust-lexical.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽の字句の定義。
#
# 使う側(どれも source する)
# - alder.sh: `lexical_part` を連結する
#   連結の順は問わない
# - .sh: `lexical_space` だけ
# - birch.sh: `lexical_space` だけ
#
lexical_part='x'
lexical_space='y'
SH
run_case deny "$lexical:5: 一覧に無い使う側 birch.sh"$'\n'"$lexical:9: 一覧の外の使う側の名前 birch.sh" \
  'L5 .sh の前に字の無い # - .sh: の行は項と読まずに一覧を終え、後ろの項(birch.sh)を一覧の外の行として出す' \
  run_with_root "$tree"

# 検査できない

place_tree || exit 1
rm -rf "$lib_dir" || exit 1
run_unavailable_case '^lib-users: .*harness/githooks/lib' 'U1 <根>/harness/githooks/lib が無ければ検査できない' \
  run_with_root "$tree"

place_tree || exit 1
rm -f "$lib_dir/rust-tokens.sh" || exit 1
run_unavailable_case '^lib-users: .*rust-tokens\.sh' 'U2 検査の表にある lib(rust-tokens.sh)が無ければ検査できない' \
  run_with_root "$tree"

place_tree || exit 1
place_in_lib_dir test-file-path.sh <<'SH' || exit 1
# shellcheck shell=bash
#
# 偽のパスの決め方。
#
# 使う側(どれも source する)
# - cedar.sh: `path_files_under` で走らせる
SH
run_unavailable_case '^lib-users: .*test-file-path\.sh.*名前' \
  'U3 行頭で定義する名前を 1 つも読めない lib(test-file-path.sh)があれば、そのことを出して検査できない' \
  run_with_root "$tree"

place_tree && place_control || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^lib-users: .*走査に失敗' \
  'U4 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
run_unavailable_case '^lib-users: .*根' 'U5 根を 2 つ渡せば検査できない' bash "$script" "$tree" "$tree"

place_tree || exit 1
no_libs_script="$(script_copy_of "$work/U6-script" checked_libs '')" || exit 1
run_unavailable_case '^lib-users: 照らす lib の表 checked_libs が空です$' 'U6 照らす lib の表が空なら検査できない' \
  bash "$no_libs_script" "$tree"

place_tree || exit 1
rm -rf "$lib_dir" || exit 1
run_unavailable_case '^lib-users: .*harness/githooks/lib がディレクトリではありません' \
  'U7 <根>/harness/githooks/lib が無ければ、それがディレクトリでないことを出して検査できない' run_with_root "$tree"

place_tree && place_control || exit 1
failing_sort_prefix="$(failing_program_path_prefix "$work" sort)" || exit 1
run_unavailable_case '^lib-users: .*並べ替え\(sort\)に失敗' \
  'U8 違反の行を並べ替える sort が落ちれば、並べ替えに失敗したことを出して検査できない' \
  env PATH="$failing_sort_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
rm -rf "$tree/harness/deps" || exit 1
run_unavailable_case '^lib-users: .*/harness/deps がディレクトリではありません' \
  'U9 表の照らすディレクトリ(harness/deps)が無ければ、それがディレクトリでないことを出して検査できない' run_with_root "$tree"

place_tree || exit 1
no_dirs_script="$(script_copy_of "$work/U10-script" checked_libs 'harness/githooks/lib/rust-lexical.sh')" || exit 1
run_unavailable_case '^lib-users: .*照らすディレクトリがありません' \
  'U10 照らすディレクトリを持たない表の行(harness/githooks/lib/rust-lexical.sh)があれば検査できない' \
  bash "$no_dirs_script" "$tree"

place_tree || exit 1
rm -f "$tree/.github/scripts/lib/usage.sh" || exit 1
run_unavailable_case '^lib-users: .*\.github/scripts/lib/usage\.sh' \
  'U11 harness/githooks/lib の外の表の lib(.github/scripts/lib/usage.sh)が無ければ検査できない' run_with_root "$tree"

place_tree || exit 1
empty_dirs_script="$(script_copy_of "$work/U12-script" checked_libs "$lexical|")" || exit 1
run_unavailable_case '^lib-users: .*照らすディレクトリがありません' \
  'U12 | の後ろが空の表の行(harness/githooks/lib/rust-lexical.sh|)があれば検査できない' \
  bash "$empty_dirs_script" "$tree"

place_tree || exit 1
blank_dirs_script="$(script_copy_of "$work/U13-script" checked_libs "$lexical|   ")" || exit 1
run_unavailable_case '^lib-users: .*照らすディレクトリがありません' \
  'U13 | の後ろが空白だけの表の行(harness/githooks/lib/rust-lexical.sh|   )があれば検査できない' \
  bash "$blank_dirs_script" "$tree"

place_tree || exit 1
run_without_neighbor_case root-directory.sh \
  'U14 隣の root-directory.sh を読み込めなければ、そのことを出して検査できない' "$tree" || exit 1

compat_label='U15 一時ファイルを書けなくして BASH_COMPAT=50 で走らせると、checked_libs を読めないことを出して検査できない'
if heredoc_readable_in_compat50_without_temp_files; then
  report_skipped_cases '一時ファイルを書けなくして BASH_COMPAT=50 を付けた bash で、1 行のヒアドキュメントが落ちる、が成り立たない' \
    "$compat_label"
else
  place_tree || exit 1
  run_unavailable_case '^lib-users: 照らす lib の表 checked_libs を読めません$' \
    "$compat_label" run_compat50_bash_with_unwritable_temp_files "$script" "$tree"
fi

exit "$cases_failed"
