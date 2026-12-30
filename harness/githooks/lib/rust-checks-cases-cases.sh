#!/usr/bin/env bash
#
# cargo の検査の判定表(`rust-checks-cases.sh`)の判定表。検査(`rust-checks.sh`)の約束(cargo の終了コードと出力をそのまま返し、
# `--locked` で止まったときは lock の直し方を案内する 1 行(案内の行)を標準エラーに足し、`rust-checks.sh` の冒頭の「使い方」が
# 並べる形のときは理由の行を標準エラーへ出して 2 で終わる)を崩した写しで、写しの判定表のケースが ok にならず、崩した形の
# とおりの判定で落ちるかを確かめる。検査を崩さない写しは Q1・L1・B1 で、Q1 は手元の cargo を、パスに空白・引用符・`$` のある
# ディレクトリから走らせても、L1 は `command` で素通しする関数 `cargo` を export して写しの判定表を走らせても、写しの判定表の R9 の
# 判定が変わらないかを確かめる。L1 では、写しの判定表が置いた偽の cargo が自分を起こし続けないか(LS1)と、写しの判定表が起こした
# bash に関数 `cargo` が見えるか(LS2)も確かめる。B1 は検査の代わりに写しの判定表の偽の旧い cargo を崩し(R9 で置く
# `old_cargo_path_prefix` の偽の cargo から `exit 101` の行を消し、clippy でも旧い文言を出してから本物の cargo へ抜けさせる)、
# 写しの判定表の R9 の判定が、偽の cargo が止めなければ変わるかを確かめる。
#
# 「使い方」が並べる形のうち、`rust-checks-cases.sh` とこの表が照らすのは、検査の名前と一時ファイルの 2 つ。シェルオプションへ戻せない形は
# `check-shell-options-cases.sh` の `U:` が、そのうち `inherited-shell-state.sh` を読み込めないときは
# `inherited-shell-state-cases.sh` の `N:` が照らす。
#
# 使い方: bash harness/githooks/lib/rust-checks-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# `cases-fixtures.sh` の `make_crate_workdir` で作った置き場(このリポジトリの `target/` の下)に、`harness/githooks/lib` と
# `.claude/hooks/lib` の `*.sh`(`cases-fixtures.sh` の `place_script_dir_copies`)を元と同じ相対パスで写し、写しの
# `rust-checks-cases.sh` を走らせる。写しの判定表が組むクレートも写しの下(`make_crate_workdir` の Why のとおり、上の階層を
# このリポジトリにする)に置かれ、cargo が上へ探す `.cargo/config.toml` と toolchain はこのリポジトリのものになる。
# 写しは `place_copy` が組み方ごとに組み、何を崩すかは表の写しの説明が持つ。
#
# 表 BROKEN_COPIES(`写しの番号(F12 を照らすケースの番号を兼ねる)|対照のケースの番号|写しの組み方|F12 を照らすケース名に出す
# 写しの説明|CHECKED_DECISIONS のケース名に出す写しの説明`)は、写しの出力から `cases-fixtures.sh` の `verdict_of_case` で読んだ
# 判定を 2 つ照らす。F12 を照らすケース(I1・E1・W1)は、F12 が `ok` にならない(`NG`)こと。対照のケース(C1〜C3)は、H1(検査の
# 判定を F12 と同じ `check_decision_of` で出す)と R6 が、どちらも `ok` になること(写しが走り、fmt の見出しの判定と、検査が通る
# ケースが残ることの対照。ほかのケースが `ok` のままかは示さない。H1 が W1 でも `ok` なのは fmt の終了コードが 1 だからで、
# `deny exit=101` を期待するケースは W1 で `NG` になる)。写しの判定表の終了コードは見ない。
# 表 DECISION_ONLY_COPIES(`写しの番号|写しの組み方|写しの説明`)は写しを置くだけで、ケースを報告しない。
# IS1・ES1・WS1(写しの番号の英字の後ろに `S` を付けたもの)は、BROKEN_COPIES の行を `cases-fixtures.sh` の `loop_heredoc_of` で
# 読み直して回し、I1・E1・W1 が見ない、F12 がどの判定で `ok` にならなかったかを見る。F12 の照らした判定が、写しの番号ごとに
# 定数で書いた期待になること(期待を書いていない番号の行は `NG`)。
# 表 CHECKED_DECISIONS(`ケースの番号|写しの番号|照らすケース名|期待`)は F12 を照らさない。両方の表の写しの判定表の F1・G1〜G7・
# H1・R1〜R3・R6・R8〜R11・T1 の照らした判定が、写しが崩す欄(`exit=`(`deny` の後ろのものを含む)・`heading=`・`failure=`・
# `reason=`・R の要約の最後の `hint`)を崩したとおりに定数で書いた期待になること。写しで崩さない R6 の行(OG3・DG2)は、期待が
# 写しの判定表のそのケースの期待と同じで、写しが走ることの対照。検査を崩さない Q1・L1 の行(QG1・LG1)も、期待が写しの判定表の
# そのケースの期待と同じ。B1 の行(BG1)の期待は、写しの判定表の R9 の期待の最初の欄を `pass` にしたもの(偽の cargo が旧い文言を
# 出してから本物の cargo へ抜け、R9 のクレートは lock が依存と合っているので通る)。最後の欄が `hint` のままなのは、検査が案内の行を
# 足すかを cargo の終了コードでなく標準エラーの文言(`--locked was passed to prevent this`)だけで決め、0 で終わるときも足すため。
# 表の後の LS1 は、L1 の写しに置いた、自分を起こし続けるスクリプトを止める印(`cases-fixtures.sh` の `place_self_call_stopper`)の
# 記録を、`cases-fixtures.sh` の `self_called_programs_of` で読んで `無し` と照らす。LS2 は、L1 の写しの判定表が起こした bash が
# `declare -F cargo` で出したものを `cargo` と照らす(LG1・LS1 が関数を export した下で走ったことの対照)。BS1 は、元の判定表と
# B1 の写しの判定表の違いを `function_line_differences_of` で読み、元の判定表から `old_cargo_path_prefix` の中の `    exit 101` の
# 1 行だけを消した違いと照らす(BG1 が、その形に崩した写しの判定表の上で走ったことの対照)。
# 両方の表の写しの判定表は、`cases-fixtures.sh` の `run_in_parallel_per_tree` の 1 回の呼び出しで同時に 1 回ずつ走らせ、どの表の
# ケースもその出力を読む。IS1・ES1・WS1 と CHECKED_DECISIONS は、`cases-fixtures.sh` の `reported_decision_of_case` で照らした
# 判定(`NG` の行の `got=` の値。`ok` の行なら期待)を読む。
#
# 表の外の V1〜V15 は、包み(V10・V15 は `rust-checks-cases.sh`、ほかは `rust-checks.sh`)を、写しの判定表を通さずに直に走らせて
# 照らす(理由は `cases-fixtures.sh` の `stream_lines_summary_of` の doc)。どの包みを何の上で走らせ、何を照らすかはケース名が持つ。
# - V1・V2 は E1 の包みを `cases-fixtures.sh` の `rewritten_stderr_summary_of`(書き換えるコマンドは `printf '! %s\n'`)で照らす。
#   V1 は同じ写しの改名した検査(`wrapped-rust-checks.sh`)の上で走らせる。その経路の標準エラーは 1 行で検査は 2 で終わるので、
#   各行に付けること・終了コードをそのまま返すことは見分けられない。それを見分けるのが V2
# - V2〜V9 は検査の包みを別のツリーへ写し、写す先の `wrapped-rust-checks.sh` の位置に偽の検査を置いて照らす。偽の検査は、型エラーの
#   抜粋と末尾の空行(`mistyped_stderr_lines`)か、`--locked` で止まったときの標準エラーの抜粋と末尾の空行
#   (`locked_stderr_lines`)を標準エラーへ出して 101 で終わるもの(`cases-fixtures.sh` の
#   `place_wrapper_copy_over_fake_detector`)か、rustfmt の差分の抜粋と末尾の空行(`unformatted_stdout_lines`)を標準出力へ出して
#   1 で終わるもの(`place_wrapper_copy_over_stdout_fake_detector`)。V3〜V9 は `cases-fixtures.sh` の
#   `stream_lines_summary_of` で照らす
# - V10 は Q1 の包みを別のツリーへ写し、写す先の `wrapped-rust-checks-cases.sh` の位置に、`command -v cargo` の答えを標準出力へ
#   出す偽の判定表を置いて、`stream_lines_summary_of` で照らす。期待のパスは、ディレクトリの名前を包みを置く補助と共有せずに
#   直に書く(共有すると、名前を特別な字の無いものに変えても通る)
# - V11〜V14 は、標準出力を書き換える O1・OE1 の包みを、`cases-fixtures.sh` の `wrapper_with_whole_stdout_summary_of` で引数付きで
#   走らせ、標準出力と標準エラーを照らす。偽の検査は、受け取った引数の数と引数を標準出力へ、`argued_fake_lines` を標準エラーへ出し、
#   2 か 101 で終わる。VA の補助を使わないのは、その補助が、偽の検査の標準出力を包みがそのまま渡す期待しか組めないため
# - V15 は、V10 と同じ包みと偽の判定表を、`cases-fixtures.sh` の `place_program_running` で同じ引数(`wrapper_arguments`)付きで
#   走らせて、V10 と同じく照らす
#
# 表 WRAPPERS_WITH_ARGUMENTS(`番号|写しの番号|包みのファイル名|偽物の終了コード|包みの終了コード|標準エラーをどうするか|写しの組み方`)の
# VA は、残りの包み(E1・W1・D1・EO1・P1・U1 の `rust-checks.sh` と Q1 の `rust-checks-cases.sh`)を、`cases-fixtures.sh` の
# `wrapper_with_arguments_summary_of` で引数付きで走らせて照らす(仕組みと、そこで見分けない壊し方はその doc)。偽物は V11〜V14 と
# 同じ行を出し、2 か 101 で終わる。
#
# 引数付きのケースをすべて走らせた後に、表 `copies_without_wrapper` を渡した `cases-fixtures.sh` の `report_argued_wrapper_cases` で
# 照らす(何を照らすかと表の書式はその doc)。
#
# V と VA は、ほかに次の壊し方も見分けない。
# - 引数が無い経路でだけ壊した包み。W1 には引数無しで包みを走らせる V が無い(写しの判定表を通した WG1 が、2 で終わる経路の
#   終了コードと理由の行の有無だけを見る)。残りの包みで見ているのは、次の終了コードで偽物(V1 は改名した検査)が終わるときの、
#   次の出力と包みの終了コードだけ
#   - 標準エラー: E1 は 2(V1)と 101(V2)、O1(V3)・D1(V4)・P1(V8)・U1(V9)は 101、OE1(V6)は 1
#   - 標準出力: O1(V5)は 1、EO1(V7)は 101、Q1(V10)は 0
# - 引数がある経路で、偽物が 2 と 101 以外で終わるときにだけ壊した包み(Q1 の標準出力と終了コードは、0 で終わる経路も V15 が見る)
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(make_crate_workdir)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

mistyped_label='F12 型エラーで落ちれば、エラーの抜粋に unwrap_used の語があっても deny と数えない'
formatting_label='H1 環境変数も設定ファイルも無ければ、整形されていない src/lib.rs で fmt が落ちる'
locked_test_label='R6 lock が依存と合っていれば、test は lock を書き換えず通る'

# 包む検査の根からのパス。包みを置く・偽の検査を置く呼び出しが使う(包みの中身と report の行は、パスを直に書いたまま)。
rust_checks_path=harness/githooks/lib/rust-checks.sh

# 包む判定表の根からのパス。Q1 の包みを置く・V10 の偽の判定表を置く・V10 と V15 の包みを走らせる呼び出しが使う。
rust_checks_cases_path=harness/githooks/lib/rust-checks-cases.sh

# 偽の検査(V2〜V4・V7・V9)が標準エラーへ出す、型エラーの抜粋と末尾の空行(`argued_fake_lines` にも並べる)。
mistyped_stderr_lines=(
  'error[E0308]: mismatched types'
  ' --> src/lib.rs:1:21'
  '  |'
  '1 | pub fn f() -> u32 { "x" }'
  ''
)

# `--manifest-path` の無い案内の行の、`update --workspace` まで(V8・V11〜V14・VA の、偽の検査の出す行と期待の行を組む)。
locked_hint_head='rust-checks: Cargo.lock が Cargo.toml の依存と合わない(または無い)ので止めました。lock に足りない依存は bash harness/deps/resolve.sh update --workspace'

# 偽の検査(V8)が標準エラーへ出す、`--locked` で止まったときの cargo のエラーの行・`--manifest-path` の無い案内の行・ある案内の
# 行と、末尾の空行(`argued_fake_lines` にも並べる)。
locked_stderr_lines=(
  'error: cannot update the lock file /work/r1/app/Cargo.lock because --locked was passed to prevent this'
  "$locked_hint_head で入れてください"
  "$locked_hint_head --manifest-path /work/r1/app/Cargo.toml で入れてください"
  ''
)

# P1 の包みが案内の行の `--manifest-path` を差し替える先。写しの判定表のクレートは `$work` の下にあるので、どのケースの案内の行が
# 名指しする Cargo.toml とも一致しない。包みの中の sed の置換に逃がさずに埋めるので、`\`・`&`・`#` とシェルで特別な字を含めない。
# クレートを決められないときの案内の行は、P1 の包みは書き換えない(名指しする Cargo.toml のパスが無い)。
unrelated_manifest=/elsewhere/app/Cargo.toml

# 偽の検査(V5・V6)が標準出力へ出す、rustfmt の差分の抜粋と末尾の空行。
unformatted_stdout_lines=(
  'Diff in /work/g5/src/lib.rs:1:'
  '-pub fn one()->i32{1}'
  '+pub fn one() -> i32 {'
  '+    1'
  '+}'
  ''
)

# 偽の検査(V11〜V14・VA)が標準エラーへ出す行と、それを 1 行ずつ改行で終えて並べたもの。末尾は空行。
argued_fake_lines=("$printf_format_line" "${mistyped_stderr_lines[@]}" "${locked_stderr_lines[@]}")
printf -v argued_fake_text '%s\n' "${argued_fake_lines[@]}"

# `cases-fixtures.sh` の `wrapper_argument_text` の各行の前に `! ` を付けたもの(V11・V12 の期待の標準出力)。
printf -v prefixed_argument_text '! %s\n' "${#wrapper_arguments[@]}" "${wrapper_arguments[@]}"

# 写したツリーの検査を `cases-fixtures.sh` の `place_renamed_wrapper` で改名し、元の位置に、改名した検査を受け取った引数のまま
# 走らせ、標準エラーだけをフィルタに通して標準エラーへ出す包みを置く。標準出力と終了コードは検査のもののまま。置けなければ 1 を
# 返す。
#
# $1 写したツリー
# $2 フィルタ(標準入力を読んで標準出力へ出す 1 つのコマンド。包みの中のシェルの綴りで書き、包みを走らせるときに展開される)
place_stderr_filtering_wrapper() {
  printf '%s\n' 'exec 3>&1' \
    'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" 2>&1 >&3 3>&- | '"$2"' >&2 3>&-' \
    'exit "${PIPESTATUS[0]}"' |
    place_renamed_wrapper "$1" "$rust_checks_path"
}

# 写したツリーの `cargo o'f $HOME/`(名前に空白・閉じない単一引用符と、展開される綴りの `$HOME` を文字どおり含むディレクトリ)に
# 手元の cargo へのリンクを置き、判定表を `cases-fixtures.sh` の `place_renamed_wrapper` で改名し、元の位置に、PATH の先頭に
# そのディレクトリを足してから、改名した判定表を受け取った引数のまま走らせる包みを置く。手元の cargo が PATH に無い・置けなければ
# 1 を返す。
#
# $1 写したツリー(PATH に足すので絶対パス)
place_special_cargo_path_wrapper() {
  local cargo_dir="$1/cargo o'f \$HOME"
  place_program_links "$cargo_dir" cargo || return 1
  printf '%s\n' "export PATH=$(printf '%q' "$cargo_dir"):\"\$PATH\"" \
    'exec bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks-cases.sh" "$@"' |
    place_renamed_wrapper "$1" "$rust_checks_cases_path"
}

# `<ツリー>` に、判定表と検査と、それらが読み込む lib を元と同じ相対パスで写し、組み方が決める形にする。`clippy の起動が無い`
# なら写しの `isolated-clippy.sh` を消し、`手元の cargo を特別な字のあるパスに置く` なら検査を変えずに
# `place_special_cargo_path_wrapper` で判定表を包み、`cargo の関数を export して走らせる` なら検査も判定表も包まずに、
# `<ツリー>/self-call-stopper` に `cases-fixtures.sh` の `place_self_call_stopper` で印を置き(記録は `<ツリー>/self-called-programs`)、
# 写しの判定表のシェバンの次に、`command` で素通しする関数 `cargo` を定義して export する行と、印を `BASH_ENV` に export する行
# (`cases-fixtures.sh` の `self_call_stopper_export_line_of`)と、起こした bash が `declare -F cargo` で出したものを
# `<ツリー>/functions-seen-by-child` に書く行を
# `cases-fixtures.sh` の `add_lines_after_shebang` で足す。`偽の旧い cargo を本物へ抜けさせる` なら検査も判定表も包まずに、
# 写しの判定表を、元の判定表から `old_cargo_path_prefix` の定義の中の `    exit 101` の行を消したものにし、偽の cargo に
# 旧い文言を出してから本物の cargo へ抜けさせる(その行が無ければ sed は何も消さずに 0 で終わり、写しの判定表は元と同じに
# なる。それは BS1 が落とす)。ほかは `cases-fixtures.sh` の `place_renamed_wrapper` で、改名した検査を受け取った引数のまま
# 走らせる包みを置く。写せない・その形にできなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`clippy の起動が無い` / `標準エラーの行の前に文字を付ける` / `終了コードを 1 にまとめる` /
#    `標準出力の行の前に文字を付ける` / `終了コードを 2 にまとめる` / `標準出力を標準エラーへ回す` /
#    `標準エラーを標準出力へ回す` / `案内の --manifest-path を差し替えるか付ける` / `標準エラーの各行を 2 回出す` /
#    `手元の cargo を特別な字のあるパスに置く` / `cargo の関数を export して走らせる` / `偽の旧い cargo を本物へ抜けさせる`。
#    それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2"
  place_script_dir_copies "$repo_root" "$tree" harness/githooks/lib .claude/hooks/lib || return 1
  case "$kind" in
    'clippy の起動が無い') rm -- "$tree/harness/githooks/lib/isolated-clippy.sh" ;;
    標準エラーの行の前に文字を付ける) place_stderr_filtering_wrapper "$tree" "sed 's/^/! /'" ;;
    '終了コードを 1 にまとめる')
      printf '%s\n' 'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" && exit 0' 'exit 1' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    標準出力の行の前に文字を付ける)
      printf '%s\n' 'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" | sed '"'"'s/^/! /'"'"'' \
        'exit "${PIPESTATUS[0]}"' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    '終了コードを 2 にまとめる')
      printf '%s\n' 'bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" && exit 0' 'exit 2' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    標準出力を標準エラーへ回す)
      printf '%s\n' 'exec bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" 1>&2' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    標準エラーを標準出力へ回す)
      printf '%s\n' 'exec bash "$(dirname -- "${BASH_SOURCE[0]}")/wrapped-rust-checks.sh" "$@" 2>&1' |
        place_renamed_wrapper "$tree" "$rust_checks_path"
      ;;
    '案内の --manifest-path を差し替えるか付ける')
      # 付けるパスは sed の置換に埋めるので、置換で特別な字(`\`・`&`)と区切りの `#` を逃がす。
      place_stderr_filtering_wrapper "$tree" 'sed -E -e "s#(update --workspace) --manifest-path .* で入れて#\1 --manifest-path '"$unrelated_manifest"' で入れて#" -e t \
  -e "s#(update --workspace) で入れて#\1 --manifest-path $(printf %s "$PWD/Cargo.toml" | sed '"'"'s/[\&#]/\\&/g'"'"') で入れて#"'
      ;;
    '標準エラーの各行を 2 回出す') place_stderr_filtering_wrapper "$tree" 'sed p' ;;
    '手元の cargo を特別な字のあるパスに置く') place_special_cargo_path_wrapper "$tree" ;;
    'cargo の関数を export して走らせる')
      place_self_call_stopper "$tree/self-call-stopper" "$tree/self-called-programs" &&
        printf '%s\n' 'cargo() { command cargo "$@"; }' 'export -f cargo' "$(self_call_stopper_export_line_of "$tree/self-call-stopper")" \
          "bash -c 'declare -F cargo' >$(printf '%q' "$tree/functions-seen-by-child") 2>/dev/null" |
        add_lines_after_shebang "$tree/$rust_checks_cases_path"
      ;;
    '偽の旧い cargo を本物へ抜けさせる')
      LC_ALL=C sed '/^old_cargo_path_prefix() {$/,/^}$/{/^    exit 101$/d;}' "$repo_root/$rust_checks_cases_path" \
        >"$tree/$rust_checks_cases_path" || return 1
      ;;
    *) return 1 ;;
  esac
}

# `cases-fixtures.sh` の `place_wrapper_copy_over_fake_detector_with_added_lines` で包みを写す先のツリーへ写し、写す先のツリーの
# `harness/githooks/lib/wrapped-rust-checks.sh` を、渡した行を 1 行ずつ(最後の行も改行で終えて)標準出力へ出し、標準エラーへは
# 何も出さずに渡した終了コードで終わる偽の検査にする。行を渡さなければ標準出力へ何も出さない。写せない・置けない・
# 行を足せなければ 1 を返す。
#
# $1   包みを置いたツリー
# $2   写す先のツリー
# $3   偽の検査の終了コード
# $4.. 偽の検査が標準出力へ出す行
place_wrapper_copy_over_stdout_fake_detector() {
  local from="$1" to="$2" status="$3" text=""
  shift 3
  [ "$#" -eq 0 ] || text="$(printf '%s\n' "$@"; printf x)"
  printf 'printf %%s %q\n' "${text%x}" |
    place_wrapper_copy_over_fake_detector_with_added_lines renamed_wrap_target_of "$from" "$to" "$rust_checks_path" "$status"
}

# 表 BROKEN_COPIES・DECISION_ONLY_COPIES のループが置いた写しの `rust-checks-cases.sh` を、標準入力を空にし、標準エラーを捨てて走らせ、
# 標準出力を出す(`run_in_parallel_per_tree` が渡す組み方は読まない)。
#
# $1 写したツリー
output_of_placed_copy() {
  bash "$1/harness/githooks/lib/rust-checks-cases.sh" </dev/null 2>/dev/null
}

# 表の行(1 列目が写しの番号、最後の列が CHECKED_DECISIONS のケース名に出す写しの説明)の並びから、写しの番号の行の写しの
# 説明を出す。その行が無ければ `<写しの番号> の説明が無い` を出す。
#
# $1 写しの番号
# $2 表の行の並び(BROKEN_COPIES・DECISION_ONLY_COPIES の行)
copy_description_of() {
  local rest
  rest="$(row_rest_of "$1" <<<"$2")" || {
    printf '%s の説明が無い\n' "$1"
    return 0
  }
  printf '%s\n' "${rest##*|}"
}

# 2 つのファイルの違いを `diff -U0` で読み、違いのまとまりごとに、その前で最も近い関数の定義の行(`<名前>() {`。無ければ出さない)と、
# 消えた行(先頭に `-`)・足された行(先頭に `+`)を、`,` でつないだ 1 行を出す。違いが無ければ `無し`、比べられなければ `比べられない`。
#
# $1 元のファイル
# $2 照らすファイル
function_line_differences_of() {
  local differences
  differences="$(LC_ALL=C diff -U0 -F '^[a-z_]*() {$' -- "$1" "$2" 2>/dev/null)"
  case "$?" in
    0) echo 無し; return 0 ;;
    1) ;;
    *) echo 比べられない; return 0 ;;
  esac
  LC_ALL=C sed -n -e '1,2d' -e '/^@@ /s/^@@ [^@]* @@ //p' -e '/^[-+]/p' <<<"$differences" | paste -sd ',' -
}

broken_copies_table="$(loop_heredoc_of "$here/$(basename -- "${BASH_SOURCE[0]}")" BROKEN_COPIES)"
decision_only_copies_table="$(loop_heredoc_of "$here/$(basename -- "${BASH_SOURCE[0]}")" DECISION_ONLY_COPIES)"
placed_copies=()
while IFS='|' read -r copy control_case kind description checked_description; do
  [ -n "$description" ] || continue
  place_copy "$work/$copy" "$kind" || { echo "NG   $copy の写しを置けなかった"; exit 1; }
  placed_copies+=("$work/$copy" "$kind")
done <<<"$broken_copies_table"
while IFS='|' read -r copy kind description; do
  [ -n "$description" ] || continue
  place_copy "$work/$copy" "$kind" || { echo "NG   $copy の写しを置けなかった"; exit 1; }
  placed_copies+=("$work/$copy" "$kind")
done <<'DECISION_ONLY_COPIES'
O1|標準出力の行の前に文字を付ける|標準出力の各行の前に文字を付け、終了コードはそのまま返して fmt の差分の見出しと test の結果の行を崩す
D1|終了コードを 2 にまとめる|標準出力と標準エラーは変えずに、0 以外の終了コードを 2 にまとめる
OE1|標準出力を標準エラーへ回す|標準出力を標準エラーへ回し、標準出力に出る見出しの行を崩す
EO1|標準エラーを標準出力へ回す|標準エラーを標準出力へ回し、標準エラーに出る見出しの行・test の失敗の行・理由の行・案内の行を崩す
P1|案内の --manifest-path を差し替えるか付ける|案内の行の --manifest-path を、あれば名指しする先を無関係な Cargo.toml に差し替え、無ければカレントの Cargo.toml を名指しして付ける
U1|標準エラーの各行を 2 回出す|標準エラーの各行を 2 回出し、1 行だけ足すはずの案内の行を 2 行にする
Q1|手元の cargo を特別な字のあるパスに置く|手元の cargo を、パスに空白・引用符・$ のあるディレクトリから走らせる
L1|cargo の関数を export して走らせる|command で素通しする関数 cargo を export して走らせる
B1|偽の旧い cargo を本物へ抜けさせる|写しの判定表の偽の旧い cargo から exit 101 を消し、clippy でも旧い文言を出してから本物の cargo へ抜けさせる
DECISION_ONLY_COPIES
run_in_parallel_per_tree output_of_placed_copy "${placed_copies[@]}" || exit 1

cases_before=$cases_reported
while IFS='|' read -r copy control_case kind description checked_description; do
  [ -n "$description" ] || continue
  copy_output="$(<"$work/$copy.out")"
  report NG "$(verdict_of_case "$copy_output" "$mistyped_label")" \
    "$copy $description写しでは、「$mistyped_label」は ok にならない"
  report "ok ok" "$(verdict_of_case "$copy_output" "$formatting_label") $(verdict_of_case "$copy_output" "$locked_test_label")" \
    "$control_case $description写しでも、「$formatting_label」と「$locked_test_label」は ok"
done <<'BROKEN_COPIES'
I1|C1|clippy の起動が無い|clippy の起動が無く、clippy の検査が型エラーの見出しを出さずに 127 で終わる|clippy の検査の終了コードを 127 にし、見出しの行を消す
E1|C2|標準エラーの行の前に文字を付ける|標準エラーの各行の前に文字を付け、終了コードは 101 のまま型エラーの見出しの行を崩す|標準エラーに出る見出しの行・test の失敗の行・理由の行・案内の行を崩す
W1|C3|終了コードを 1 にまとめる|型エラーの見出しは出し、0 以外の終了コードを 1 にまとめる|0 以外の終了コードを 1 にまとめる
BROKEN_COPIES
report_cases_ran BROKEN_COPIES "$cases_before"

report 'exit=2 prefixed=yes' \
  "$(rewritten_stderr_summary_of prefixed "$work/E1/harness/githooks/lib/rust-checks.sh" "$work/E1/harness/githooks/lib/wrapped-rust-checks.sh" printf '! %s\n')" \
  "V1 標準エラーの行の前に文字を付ける写しの包みは、改名した検査の使い方の経路の標準エラーの行の前に ! を付けて出し、2 で終わる"

place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/E1" "$work/fake-checks-exit-101" "$rust_checks_path" 101 \
  "${mistyped_stderr_lines[@]}" || exit 1
report 'exit=101 prefixed=yes' \
  "$(rewritten_stderr_summary_of prefixed "$work/fake-checks-exit-101/harness/githooks/lib/rust-checks.sh" "$work/fake-checks-exit-101/harness/githooks/lib/wrapped-rust-checks.sh" printf '! %s\n')" \
  "V2 標準エラーの行の前に文字を付ける写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を出して 101 で終わるとき、空行を含む各行の前に ! を付けて出し、101 で終わる"

place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/O1" "$work/fake-checks-under-O1-exit-101" "$rust_checks_path" 101 \
  "${mistyped_stderr_lines[@]}" || exit 1
report 'exit=101 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-checks-under-O1-exit-101/harness/githooks/lib/rust-checks.sh" "${mistyped_stderr_lines[@]}")" \
  "V3 標準出力の行の前に文字を付ける写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を標準エラーへ出して 101 で終わるとき、標準エラーを書き換えずに出し、101 で終わる"
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/D1" "$work/fake-checks-under-D1-exit-101" "$rust_checks_path" 101 \
  "${mistyped_stderr_lines[@]}" || exit 1
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-checks-under-D1-exit-101/harness/githooks/lib/rust-checks.sh" "${mistyped_stderr_lines[@]}")" \
  "V4 終了コードを 2 にまとめる写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を標準エラーへ出して 101 で終わるとき、標準エラーを書き換えずに出し、2 で終わる"
place_wrapper_copy_over_stdout_fake_detector "$work/O1" "$work/stdout-fake-checks-under-O1-exit-1" 1 "${unformatted_stdout_lines[@]}" || exit 1
prefixed_unformatted_stdout_lines=("${unformatted_stdout_lines[@]/#/! }")
report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stdout "$work/stdout-fake-checks-under-O1-exit-1/harness/githooks/lib/rust-checks.sh" "${prefixed_unformatted_stdout_lines[@]}")" \
  "V5 標準出力の行の前に文字を付ける写しの包みは、偽の検査が rustfmt の差分の抜粋と末尾の空行を標準出力へ出して 1 で終わるとき、空行を含む各行の前に ! を付けて出し、1 で終わる"
place_wrapper_copy_over_stdout_fake_detector "$work/OE1" "$work/stdout-fake-checks-under-OE1-exit-1" 1 "${unformatted_stdout_lines[@]}" || exit 1
report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stderr "$work/stdout-fake-checks-under-OE1-exit-1/harness/githooks/lib/rust-checks.sh" "${unformatted_stdout_lines[@]}")" \
  "V6 標準出力を標準エラーへ回す写しの包みは、偽の検査が rustfmt の差分の抜粋と末尾の空行を標準出力へ出して 1 で終わるとき、空行を含む各行を書き換えずに標準エラーへ出し、1 で終わる"
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/EO1" "$work/fake-checks-under-EO1-exit-101" "$rust_checks_path" 101 \
  "${mistyped_stderr_lines[@]}" || exit 1
report 'exit=101 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-checks-under-EO1-exit-101/harness/githooks/lib/rust-checks.sh" "${mistyped_stderr_lines[@]}")" \
  "V7 標準エラーを標準出力へ回す写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を標準エラーへ出して 101 で終わるとき、空行を含む各行を書き換えずに標準出力へ出し、101 で終わる"
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/P1" "$work/fake-checks-under-P1-exit-101" "$rust_checks_path" 101 \
  "${locked_stderr_lines[@]}" || exit 1
misdirected_locked_stderr_lines=(
  "${locked_stderr_lines[0]}"
  "$locked_hint_head --manifest-path $PWD/Cargo.toml で入れてください"
  "$locked_hint_head --manifest-path $unrelated_manifest で入れてください"
  ''
)
report 'exit=101 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-checks-under-P1-exit-101/harness/githooks/lib/rust-checks.sh" "${misdirected_locked_stderr_lines[@]}")" \
  "V8 案内の --manifest-path を差し替えるか付ける写しの包みは、偽の検査が cargo のエラーの行・案内の行の 2 つの形・末尾の空行を標準エラーへ出して 101 で終わるとき、案内の行の --manifest-path を、無ければカレントの Cargo.toml を名指しして付け、あれば名指しする先を無関係な Cargo.toml に差し替え、ほかの行を書き換えずに出し、101 で終わる"
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/U1" "$work/fake-checks-under-U1-exit-101" "$rust_checks_path" 101 \
  "${mistyped_stderr_lines[@]}" || exit 1
doubled_mistyped_stderr_lines=()
for line in "${mistyped_stderr_lines[@]}"; do
  doubled_mistyped_stderr_lines+=("$line" "$line")
done
report 'exit=101 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-checks-under-U1-exit-101/harness/githooks/lib/rust-checks.sh" "${doubled_mistyped_stderr_lines[@]}")" \
  "V9 標準エラーの各行を 2 回出す写しの包みは、偽の検査が型エラーの抜粋と末尾の空行を標準エラーへ出して 101 で終わるとき、空行を含む各行を続けて 2 回ずつ標準エラーへ出し、101 で終わる"
place_wrapper_copy_over_fake_detector renamed_wrap_target_of "$work/Q1" "$work/fake-cases-under-Q1" "$rust_checks_cases_path" 0 || exit 1
add_lines_after_shebang "$work/fake-cases-under-Q1/$(renamed_wrap_target_of "$rust_checks_cases_path")" <<<'command -v cargo' || exit 1
report 'exit=0 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-cases-under-Q1/$rust_checks_cases_path" "$work/Q1/cargo o'f \$HOME/cargo")" \
  "V10 手元の cargo を特別な字のあるパスに置く写しの包みは、改名した判定表に、そのパスの cargo を見つけさせる"

report '標準出力 exit=2 same=yes・標準エラー exit=2 same=yes' \
  "$(wrapper_with_whole_stdout_summary_of renamed_wrap_target_of "$work/O1" "$work/argued-O1-exit-2" "$rust_checks_path" 2 \
    "$prefixed_argument_text" "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "V11 標準出力の行の前に文字を付ける写しの包みは、引数があり偽の検査が 2 で終わるとき、引数をそのまま渡し、偽の検査の標準出力の各行の前に ! を付けて出し、標準エラーをそのまま流し、2 で終わる"
report '標準出力 exit=101 same=yes・標準エラー exit=101 same=yes' \
  "$(wrapper_with_whole_stdout_summary_of renamed_wrap_target_of "$work/O1" "$work/argued-O1-exit-101" "$rust_checks_path" 101 \
    "$prefixed_argument_text" "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "V12 標準出力の行の前に文字を付ける写しの包みは、引数があり偽の検査が 101 で終わるとき、引数をそのまま渡し、偽の検査の標準出力の各行の前に ! を付けて出し、標準エラーをそのまま流し、101 で終わる"
report '標準出力 exit=2 same=yes・標準エラー exit=2 same=yes' \
  "$(wrapper_with_whole_stdout_summary_of renamed_wrap_target_of "$work/OE1" "$work/argued-OE1-exit-2" "$rust_checks_path" 2 \
    '' "$wrapper_argument_text$argued_fake_text" "${argued_fake_lines[@]}")" \
  "V13 標準出力を標準エラーへ回す写しの包みは、引数があり偽の検査が 2 で終わるとき、引数をそのまま渡し、偽の検査の標準出力と標準エラーを出た順に標準エラーへ出し、標準出力へ何も出さずに 2 で終わる"
report '標準出力 exit=101 same=yes・標準エラー exit=101 same=yes' \
  "$(wrapper_with_whole_stdout_summary_of renamed_wrap_target_of "$work/OE1" "$work/argued-OE1-exit-101" "$rust_checks_path" 101 \
    '' "$wrapper_argument_text$argued_fake_text" "${argued_fake_lines[@]}")" \
  "V14 標準出力を標準エラーへ回す写しの包みは、引数があり偽の検査が 101 で終わるとき、引数をそのまま渡し、偽の検査の標準出力と標準エラーを出た順に標準エラーへ出し、標準出力へ何も出さずに 101 で終わる"
place_program_running "$work/fake-cases-under-Q1/run.sh" "$work/fake-cases-under-Q1/$rust_checks_cases_path" "${wrapper_arguments[@]}" || exit 1
report 'exit=0 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-cases-under-Q1/run.sh" "$work/Q1/cargo o'f \$HOME/cargo")" \
  "V15 手元の cargo を特別な字のあるパスに置く写しの包みは、引数があっても、改名した判定表に、そのパスの cargo を見つけさせる"

printf -v prefixed_argued_fake_text '! %s\n' "${argued_fake_lines[@]}"
printf -v misdirected_argued_fake_text '%s\n' "$printf_format_line" "${mistyped_stderr_lines[@]}" "${misdirected_locked_stderr_lines[@]}"
doubled_argued_fake_text=""
for line in "${argued_fake_lines[@]}"; do
  doubled_argued_fake_text+="$line"$'\n'"$line"$'\n'
done
cases_before=$cases_reported
while IFS='|' read -r number copy wrapper fake_status expected_status stderr_change kind; do
  [ -n "$kind" ] || continue
  following_stdout=""
  case "$stderr_change" in
    そのまま流し) expected_stderr="$argued_fake_text" ;;
    '各行の前に ! を付けて出し') expected_stderr="$prefixed_argued_fake_text" ;;
    標準出力へ回し) following_stdout="$argued_fake_text" expected_stderr="" ;;
    '案内の行の --manifest-path だけを差し替えるか付けて出し') expected_stderr="$misdirected_argued_fake_text" ;;
    '各行を続けて 2 回ずつ出し') expected_stderr="$doubled_argued_fake_text" ;;
    *) expected_stderr="「$stderr_change」の期待が無い"$'\n' ;;
  esac
  report "標準出力 exit=$expected_status same=yes・標準エラー exit=$expected_status same=yes" \
    "$(wrapper_with_arguments_summary_of renamed_wrap_target_of "$work/$copy" "$work/argued-$copy-exit-$fake_status" "harness/githooks/lib/$wrapper" "$fake_status" \
      "$following_stdout" "$expected_stderr" "${argued_fake_lines[@]}")" \
    "VA$number ${kind}写しの $wrapper の包みは、引数があり包む先の偽物が $fake_status で終わるとき、引数と偽物の標準出力をそのまま渡し、標準エラーを$stderr_change、$expected_status で終わる"
done <<'WRAPPERS_WITH_ARGUMENTS'
1|E1|rust-checks.sh|2|2|各行の前に ! を付けて出し|標準エラーの行の前に文字を付ける
2|E1|rust-checks.sh|101|101|各行の前に ! を付けて出し|標準エラーの行の前に文字を付ける
3|W1|rust-checks.sh|2|1|そのまま流し|終了コードを 1 にまとめる
4|W1|rust-checks.sh|101|1|そのまま流し|終了コードを 1 にまとめる
5|D1|rust-checks.sh|2|2|そのまま流し|終了コードを 2 にまとめる
6|D1|rust-checks.sh|101|2|そのまま流し|終了コードを 2 にまとめる
7|EO1|rust-checks.sh|2|2|標準出力へ回し|標準エラーを標準出力へ回す
8|EO1|rust-checks.sh|101|101|標準出力へ回し|標準エラーを標準出力へ回す
9|P1|rust-checks.sh|2|2|案内の行の --manifest-path だけを差し替えるか付けて出し|案内の --manifest-path を差し替えるか付ける
10|P1|rust-checks.sh|101|101|案内の行の --manifest-path だけを差し替えるか付けて出し|案内の --manifest-path を差し替えるか付ける
11|U1|rust-checks.sh|2|2|各行を続けて 2 回ずつ出し|標準エラーの各行を 2 回出す
12|U1|rust-checks.sh|101|101|各行を続けて 2 回ずつ出し|標準エラーの各行を 2 回出す
13|Q1|rust-checks-cases.sh|2|2|そのまま流し|手元の cargo を特別な字のあるパスに置く
14|Q1|rust-checks-cases.sh|101|101|そのまま流し|手元の cargo を特別な字のあるパスに置く
WRAPPERS_WITH_ARGUMENTS
report_cases_ran WRAPPERS_WITH_ARGUMENTS "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r copy control_case kind description checked_description; do
  [ -n "$description" ] || continue
  mistyped_copy_output="$(<"$work/$copy.out")"
  case "$copy" in
    I1) expected_decision='broken exit=127 heading=no' ;;
    E1) expected_decision='broken exit=101 heading=no' ;;
    W1) expected_decision='broken exit=1 heading=yes' ;;
    *) expected_decision="$copy の照らした判定の期待が無い" ;;
  esac
  case_letter="${copy%%[0-9]*}"
  report "$expected_decision" "$(reported_decision_of_case "$mistyped_copy_output" "$mistyped_label")" \
    "${case_letter}S${copy#"$case_letter"} $description写しでは、「$mistyped_label」は $expected_decision と照らされる"
done <<<"$broken_copies_table"
report_cases_ran broken_copies_table "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r checked_case copy checked_label expected_decision; do
  [ -n "$expected_decision" ] || continue
  copy_output="$(<"$work/$copy.out")"
  report "$expected_decision" "$(reported_decision_of_case "$copy_output" "$checked_label")" \
    "$checked_case $(copy_description_of "$copy" "$broken_copies_table"$'\n'"$decision_only_copies_table")写しでは、「$checked_label」は $expected_decision と照らされる"
done <<'CHECKED_DECISIONS'
IG1|I1|G3 lib に clippy の警告があれば clippy は落ち、resolve.sh を案内しない|exit=127:kept:-:- heading=no
IG2|I1|G4 テストにだけ clippy の警告があっても clippy は落ちる|exit=127:kept:-:- heading=no
EG1|E1|G1 検査の名前が無ければ、理由の行を出して exit 2|exit=2 reason=no
EG2|E1|G1 知らない検査の名前なら、理由の行を出して exit 2|exit=2 reason=no
EG3|E1|G2 公開項目の doc から非公開項目へ intra-doc link を張ると、doc は落ちる|exit=101:kept:-:- heading=no
EG4|E1|G3 lib に clippy の警告があれば clippy は落ち、resolve.sh を案内しない|exit=101:kept:-:- heading=no
EG5|E1|G4 テストにだけ clippy の警告があっても clippy は落ちる|exit=101:kept:-:- heading=no
EG6|E1|G6 落ちるテストがあれば test は落ちる|exit=101:kept:-:- heading=yes failure=no
EG7|E1|G1 一時ファイルを作れなければ、理由の行を出して exit 2|exit=2 reason=no
EG8|E1|R1 lock に無い依存があると、clippy は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=101:kept:locked:hint(行が違う)
WG1|W1|G1 検査の名前が無ければ、理由の行を出して exit 2|exit=1 reason=yes
WG2|W1|G1 知らない検査の名前なら、理由の行を出して exit 2|exit=1 reason=yes
WG3|W1|G2 公開項目の doc から非公開項目へ intra-doc link を張ると、doc は落ちる|exit=1:kept:-:- heading=yes
WG4|W1|G3 lib に clippy の警告があれば clippy は落ち、resolve.sh を案内しない|exit=1:kept:-:- heading=yes
WG5|W1|G4 テストにだけ clippy の警告があっても clippy は落ちる|exit=1:kept:-:- heading=yes
WG6|W1|G6 落ちるテストがあれば test は落ちる|exit=1:kept:-:- heading=yes failure=yes
WG7|W1|R1 lock に無い依存があると、clippy は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG8|W1|R2 lock に無い依存があると、doc は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG9|W1|R3 lock に無い依存があると、test は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG10|W1|R8 lock が無ければ、clippy は lock を作らず --locked で止まり、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG11|W1|R9 cargo 1.85〜1.92 の文言で --locked に止められても、resolve.sh を案内して落ちる|exit=1:kept:locked:hint
WG12|W1|G1 一時ファイルを作れなければ、理由の行を出して exit 2|exit=1 reason=yes
WG13|W1|F1 環境変数も設定ファイルの rustflags も無ければ、deny にした本番コードの unwrap() で clippy が落ちる|deny exit=1
WG14|W1|G7 環境変数も設定ファイルの rustdocflags も無ければ、非公開項目への intra-doc link で doc が落ちる|deny exit=1
WG15|W1|T1 環境変数も設定ファイルも無ければ、落ちる doctest で test が落ちる|deny exit=1
OG1|O1|G5 整形されていなければ fmt は落ち、ファイルを書き換えない|exit=1:kept heading=no
OG2|O1|G6 落ちるテストがあれば test は落ちる|exit=101:kept:-:- heading=no failure=yes
OG3|O1|R6 lock が依存と合っていれば、test は lock を書き換えず通る|pass:kept:-:-
DG1|D1|G5 整形されていなければ fmt は落ち、ファイルを書き換えない|exit=2:kept heading=yes
DG2|D1|R6 lock が依存と合っていれば、test は lock を書き換えず通る|pass:kept:-:-
DG3|D1|H1 環境変数も設定ファイルも無ければ、整形されていない src/lib.rs で fmt が落ちる|deny exit=2
OEG1|OE1|G5 整形されていなければ fmt は落ち、ファイルを書き換えない|exit=1:kept heading=no
OEG2|OE1|G6 落ちるテストがあれば test は落ちる|exit=101:kept:-:- heading=no failure=yes
EOG1|EO1|G2 公開項目の doc から非公開項目へ intra-doc link を張ると、doc は落ちる|exit=101:kept:-:- heading=no
EOG2|EO1|G3 lib に clippy の警告があれば clippy は落ち、resolve.sh を案内しない|exit=101:kept:-:- heading=no
EOG3|EO1|G4 テストにだけ clippy の警告があっても clippy は落ちる|exit=101:kept:-:- heading=no
EOG4|EO1|G6 落ちるテストがあれば test は落ちる|exit=101:kept:-:- heading=yes failure=no
EOG5|EO1|G1 検査の名前が無ければ、理由の行を出して exit 2|exit=2 reason=no
EOG6|EO1|G1 知らない検査の名前なら、理由の行を出して exit 2|exit=2 reason=no
EOG7|EO1|G1 一時ファイルを作れなければ、理由の行を出して exit 2|exit=2 reason=no
EOG8|EO1|R1 lock に無い依存があると、clippy は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=101:kept:locked:hint(行が違う)
PG1|P1|R1 lock に無い依存があると、clippy は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=101:kept:locked:hint(行が違う)
PG2|P1|R10 リポジトリの根のクレートで --locked に止められると、--manifest-path を付けずに resolve.sh を案内して落ちる|exit=101:kept:locked:hint(行が違う)
PG3|P1|R11 リポジトリの根のクレートで cargo locate-project が落ちても、--manifest-path を付けずに resolve.sh を案内して落ちる|exit=101:kept:locked:hint(行が違う)
UG1|U1|R1 lock に無い依存があると、clippy は lock を書き換えず --locked で止まり、resolve.sh を案内して落ちる|exit=101:kept:locked:hint(行が違う)
QG1|Q1|R9 cargo 1.85〜1.92 の文言で --locked に止められても、resolve.sh を案内して落ちる|exit=101:kept:locked:hint
LG1|L1|R9 cargo 1.85〜1.92 の文言で --locked に止められても、resolve.sh を案内して落ちる|exit=101:kept:locked:hint
BG1|B1|R9 cargo 1.85〜1.92 の文言で --locked に止められても、resolve.sh を案内して落ちる|pass:kept:locked:hint
CHECKED_DECISIONS
report_cases_ran CHECKED_DECISIONS "$cases_before"

report 無し "$(self_called_programs_of "$work/L1/self-called-programs")" \
  "LS1 $(copy_description_of L1 "$decision_only_copies_table")写しでは、写しの判定表が置いた偽の cargo が自分を起こし続けない"
report cargo "$(cat -- "$work/L1/functions-seen-by-child" 2>/dev/null)" \
  "LS2 $(copy_description_of L1 "$decision_only_copies_table")写しでは、写しの判定表が起こした bash に関数 cargo が見える"
report 'old_cargo_path_prefix() {,-    exit 101' \
  "$(function_line_differences_of "$repo_root/$rust_checks_cases_path" "$work/B1/$rust_checks_cases_path")" \
  "BS1 $(copy_description_of B1 "$decision_only_copies_table")写しでは、写しの判定表が元の判定表から old_cargo_path_prefix の中の exit 101 の行だけを消したもの"

# 包みを置かない写しと、置かない理由(1 行 `<写しのディレクトリの名前>|<理由>`)。
copies_without_wrapper="$(cat <<'copies_without_wrapper'
I1|写しの isolated-clippy.sh を消すだけで、検査も判定表も包まない
L1|写しの判定表のシェバンの次に行を足すだけで、検査も判定表も包まない
B1|写しの判定表の偽の旧い cargo から行を消すだけで、検査も判定表も包まない
copies_without_wrapper
)"
report_argued_wrapper_cases "$work" "$copies_without_wrapper" || exit 1

exit "$cases_failed"
