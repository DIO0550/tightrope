#!/usr/bin/env bash
#
# Red のコミットの検査の判定表(`red-commits-cases.sh`)の判定表。拾い方(`red-commits.sh`)と確かめ方(`check-red-commits.sh`)が
# 決められないときの約束(exit 2 で、ケースごとの理由の行を標準エラーに出す)を崩した写しで、判定表の決められない側のケースが
# ok にならず、崩した形のとおりの判定で落ちるかを確かめる。あわせて、判定表が標準エラーを書くファイルを通して、後に走るケースが
# 前に走ったケースの行を読まないかと、判定表が `*.sh` を写す元に名前が `.sh` で終わるディレクトリがあっても、写すところで
# 止まらずに後のケースまで走るかを確かめる。
#
# 使い方: bash .github/scripts/red-commits-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `.github/scripts`・`.github/scripts/lib`・`.claude/hooks/lib`・`harness/githooks/lib` の `*.sh`
# (`cases-fixtures.sh` の `place_script_dir_copies`)を元と同じ相対パスで写し、写しの `red-commits-cases.sh` を走らせる(拾い方と
# 確かめ方のケースをどちらも走らせる)。写しの組み方は 9 つで、`cases-fixtures.sh` の `run_in_parallel_per_tree` で同時に走らせる。
# - 壊さない: 写したまま
# - 理由を差し替える: 写しの `red-commits.sh` と `check-red-commits.sh` を同じ名前のまま `.github/wrapped/` へ移し
#   (`.github/wrapped/lib` にも `.github/scripts/lib` の `*.sh` を写す。`cases-fixtures.sh` の `place_moved_wrappers`)、
#   移す前のどちらの位置にも同じ包みを置く。包みは、`.github/wrapped/` の下の自分と同じファイル名のスクリプトを受け取った
#   引数のまま走らせる。包みは標準出力と終了コードを変えず、終了コードが 2 のときだけ標準エラーを
#   `<包みのファイル名から .sh を除いたもの>: 決められない`
#   (`red-commits: 決められない` / `check-red-commits: 決められない`)の 1 行に差し替える
# - 理由の行の前後に文字を付ける: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と終了コードを変えず、
#   終了コードが 2 のときだけ標準エラーの各行を、前に `! ` を付けた行と後ろに ` !` を付けた行の 2 行にする(どちらの行も
#   全体は理由の行と一致しないが、行頭だけ・行末だけで照らせば片方が当たる)
# - 標準エラーをそのまま流す: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力・標準エラー・終了コードを変えない
# - 決められないとき 1 で終わる: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と標準エラーを変えず、終了コードが
#   2 のときだけ 1 で終わる(標準エラーをそのまま流す写しとは、最後に返す終了コードだけが違う)
# - 決められないとき 127 で終わる: 決められないとき 1 で終わる写しと同じで、終了コードが 2 のときだけ 127 で終わる(拾い方と
#   確かめ方の約束の終了コードのうち、2 のほかの失敗の 127)
# - 引数が 3 つのとき黙って 2 で終わる: 理由を差し替える写しと同じく移して包みを置く。包みは、受け取った引数が 3 つなら移した先の
#   スクリプトを走らせずに、標準出力にも標準エラーにも何も出さずに 2 で終わり、ほかの数なら移した先のスクリプトを走らせる
# - 確かめ方が黙って 127 で終わる: 写しの `check-red-commits.sh` を、標準出力にも標準エラーにも何も出さずに 127 で終わる
#   スクリプトに差し替える。拾い方は写したまま
# - 名前が .sh で終わるディレクトリを足す: 写しの `.github/scripts` と `.github/scripts/lib` のそれぞれに、名前が `.sh` で終わる
#   ディレクトリ `fixture.sh/` を置く。検出器は写したまま
#
# 改名せずに同じ名前で移すのは、包みが自分のファイル名で包む先を選ぶ(同じ包みを 2 つの位置に置ける)から。拾い方の理由の行の
# 頭も、走っているスクリプトのファイル名から `.sh` を除いたもの(`lib/commit-range.sh` が `$0` から作る)なので、改名すると
# 理由の行の綴りが変わる。拾い方と確かめ方が自分のディレクトリから `../../` で読む `harness/githooks/lib/inherited-shell-state.sh`
# が移した先でも同じファイルになることは、`cases-fixtures.sh` の `place_moved_wrappers` の doc が持つ。移した先の確かめ方は
# 隣の `red-commits.sh`(移した拾い方)を走らせるので、確かめ方のケースに拾い方の包みは挟まらない。
#
# 表 UNDECIDABLE(`番号|対象のケース名`)は、対象のケースごとに、写しの出力から `cases-fixtures.sh` の `verdict_of_case` で
# 読んだ判定を 6 つ照らす。X は理由を差し替える写し、P は理由の行の前後に文字を付ける写し、E は決められないとき 1 で終わる
# 写し、Q は決められないとき 127 で終わる写しで、どれも `ok` にならない(`NG`)こと。U は壊さない写しで、I は標準エラーを
# そのまま流す写しで `ok` になること。P の前提の対照は I と表の外の V1〜V4 の組で、I は包むだけでは理由の行の綴りが変わらない
# ことを、V1〜V4 は P の包みが理由の行の前後に文字を付けていることを確かめる(I と V1〜V4 で、P が落ちるのは前後の文字のためで
# あることになる)。
# X・P・E・Q が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、UNDECIDABLE の行を
# `cases-fixtures.sh` の `loop_heredoc_of` で読み直して回す XS・PS・ES・QS で、対象のケースごとに、写しの出力から
# `cases-fixtures.sh` の `reported_decision_of_case` で読んだ照らした判定(`NG` の行の `got=` の値)を、I の写しの出力から同じく
# 読んだ判定(`ok` の行の期待)を組み替えたものと照らす。XS(理由を差し替える写し)・PS(理由の行の前後に文字を付ける写し)では、
# I の判定の `_on_stderr=yes` をすべて `_on_stderr=no` にしたもの(2 で終わり、標準エラーに理由の行・使い方が無い)、
# ES(決められないとき 1 で終わる写し)・QS(決められないとき 127 で終わる写し)では、I の判定の頭の `exit=2 ` を `exit=1 `・
# `exit=127 ` にしたもの(標準エラーは I と同じ)になること。E・Q の包みは返す終了コードのほかは I と同じなので、ES・QS で、
# E・Q が落ちるのは終了コードのためであることを確かめる。
# XS・PS・ES・QS と S1・S2 の対照は I で、期待を I の判定から組むので、I の写しが壊れると期待も一緒にずれる(たとえば I の包みが
# 標準エラーを捨てると、XS・PS は通ったまま、壊していない E・Q の写しの ES・QS が落ちる)。そのときは I の行も落ちるので、先に
# そちらを見る。M1 は期待を U(壊さない写し)の判定から組む。M1 が見る C19 は UNDECIDABLE に無いので、U の写しの C19 の判定が
# 崩れても U の行は落ちない。
# 表 DECIDABLE(`番号|対象のケース名`)は、決められる側の対象のケースが、理由を差し替える写し(R)でも、理由の行の前後に文字を
# 付ける写し(F)でも、標準エラーをそのまま流す写し(T)でも `ok` になること(写しが走り、包みが決められる側を壊していないことの
# 対照)。写しのほかのケースと写しの判定表の終了コードは見ない。
#
# 表の外のうち K1〜K3 の 3 件は、壊さない写しの出力の行の数を、UNDECIDABLE の行のうち対象のケース名が `L<番号> ` で始まる
# もの(拾い方の行)・`C<番号> ` で始まるもの(確かめ方の行)の数と照らす。表の行を数えるときも、出力の行がどちらのケースを
# 報告したかを見るときも、ケース名の頭の綴りは同じ変数(`pick_case_name` / `check_case_name`)から組む。
# - K1: `ok exit=2` で始まり拾い方のケースを報告した行の数が、拾い方の行の数とちょうど同じ。決められない側の拾い方のケースを
#   UNDECIDABLE に載せずに足すと落ちる
# - K2: `ok exit=2` で始まり、ケース名より前のどこかに `<名前>_on_stderr=yes` を持つ確かめ方のケースを報告した行の数が、
#   確かめ方の行の数とちょうど同じ。標準エラーの行を照らす決められない側の確かめ方のケースを、見出しも照らすかどうかを問わず
#   UNDECIDABLE に載せずに足すと落ち、UNDECIDABLE に載せた確かめ方のケースが標準エラーの行を照らしていなくても落ちる
# - K3: `ok exit=2` で始まり、`exit=2` に続くのが ` heading=` でない確かめ方のケースを報告した行の数が、確かめ方の行の数と
#   ちょうど同じ。終了コードだけを照らす(見出しも標準エラーの行も照らさない)決められない側の確かめ方のケースを UNDECIDABLE に
#   載せずに足すと落ちる。見出しを照らす確かめ方のケースは、標準エラーの行も照らすものを含めて数えない(見出しと標準エラーの
#   行をどちらも照らすものは K2 が数える)。`exit=2` で始まる行の数と ` heading=` が続く行の数のどちらかを数えられなければ、
#   引かずに `数えられない` と照らす
#
# 表の外の V1〜V6 は、理由の行の前後に文字を付ける写しの包みを、写しの判定表を通さずに直に走らせて照らす。そう照らす理由は
# `cases-fixtures.sh` の `stream_lines_summary_of` の doc が持つ。
# - V1・V2 は、包みと、同じ写しの移した先の検出器(`.github/wrapped/` の下の同じ名前)を `cases-fixtures.sh` の `framed_stderr_summary_of` で
#   照らし、`exit=2 framed=yes` になること(V1 は `red-commits.sh`、V2 は `check-red-commits.sh`)。V1・V2 が走らせるのは包みと
#   検出器を引数無しで呼ぶ経路(使い方を出す経路)だけで、その経路の標準エラーには理由の行も git の行も無い。V3〜V6 も包みを
#   引数無しで呼ぶ。引数のある経路は VA が見る
# - V3〜V6 は、包みを別のツリーへ写し、写す先のツリーの `.github/wrapped/` の下の同じ名前に偽の検出器を置いて
#   (`cases-fixtures.sh` の `place_wrapper_copy_over_fake_detector`)照らす。偽の検出器は、`check-red-commits: ` で始まる
#   理由の行と、ほかの行(`red-commits: ` で始まる理由の行・git の `fatal: ` の行)を交互に並べた `fake_detector_lines` を
#   標準エラーへ出し、決まった終了コードで終わる
# - V3(`red-commits.sh`)・V4(`check-red-commits.sh`)は、偽の検出器が 2 で終わるとき `framed_stderr_summary_of` で照らし、
#   `exit=2 framed=yes` になること。包みのファイル名から `.sh` を除いた頭で始まる理由の行も前後に文字を付けることを見分ける
# - V5・V6 は、`red-commits.sh` の包みを、偽の検出器が 1・127 で終わるとき、答えの名前 `passed_through` と書き換えるコマンド
#   `printf '%s\n'` を渡した `cases-fixtures.sh` の `rewritten_stderr_summary_of` で照らし、`exit=1 passed_through=yes`・
#   `exit=127 passed_through=yes` になること。終了コードが 2 でなければ標準エラーを素通しし、その終了コードで終わることを
#   見る(`printf '%s\n'` で素通しを照らせることは `rewritten_stderr_summary_of` の doc が持つ)
#
# 表の外の V7〜V19 は、X・E・Q・I・P の写しと引数が 3 つのとき黙って 2 で終わる写しの包みを、V3〜V6 と同じく偽の検出器(ここでは
# 2 で終わる)の上で直に走らせ、`cases-fixtures.sh` の `stream_lines_summary_of` で照らす(照らす理由と見分けない壊し方はその doc)。
# - V7(`red-commits.sh`)・V8(`check-red-commits.sh`)は、理由を差し替える写しの包みが、標準エラーを
#   `<包みのファイル名から .sh を除いたもの>: 決められない` の 1 行だけにして 2 で終わること(`exit=2 same=yes`)
# - V9・V10 は、決められないとき 1 で終わる写し・127 で終わる写しの `red-commits.sh` の包みが、標準エラーをそのまま流して 1・127 で
#   終わること(`exit=1 same=yes`・`exit=127 same=yes`)
# - V11 は、標準エラーをそのまま流す写しの `red-commits.sh` の包みが、標準エラーをそのまま流して 2 で終わること(`exit=2 same=yes`)
# - V12 は、引数が 3 つのとき黙って 2 で終わる写しの `red-commits.sh` の包みが、引数が 3 つでないとき、標準エラーをそのまま流して
#   2 で終わること(`exit=2 same=yes`)。引数が 3 つのときの経路は SV1 が見る
# - V13〜V18 は、V7〜V12 と同じ包みが、同じ偽の検出器の上で、標準出力へ何も出さずに V7〜V12 と同じ終了コードで終わること
#   (`exit=<同じ> same=yes`)。V16(決められないとき 127 で終わる写し)は偽の検出器が置かれずに包みが 127 で終わったときも同じ答えに
#   なるが、そのときは同じ包みの標準エラーを照らす V10 が落ちる
# - V19 は、理由の行の前後に文字を付ける写しの `red-commits.sh` の包みが、V3 と同じ偽の検出器(2 で終わる)の上で、標準出力へ何も
#   出さずに 2 で終わること(`exit=2 same=yes`)
#
# 表 WRAPPERS_WITH_ARGUMENTS(`番号|写しのディレクトリ|偽の検出器の終了コード|包みの終了コード|標準エラーをどうするか|写しの組み方`)の
# VA は、X・P・I・E・Q の写しと引数が 3 つのとき黙って 2 で終わる写しの包みを、`cases-fixtures.sh` の
# `wrapper_with_arguments_summary_of` で引数付きで走らせて照らす(仕組みと、そこで見分けない壊し方はその doc)。1 行ごとに、
# `red-commits.sh` の位置の包み(`VA<番号>`)と `check-red-commits.sh` の位置の包み(`VA<番号>-check`)を 1 件ずつ照らす。偽の検出器は
# `argued_fake_lines` を標準エラーへ出し、2 か 4 で終わる。標準エラーの期待は、2 で終わるときは写しの組み方のとおりに書き換えた
# もの、4 で終わるときは `argued_fake_lines` のまま。標準出力の期待には、引数の行の後に続く行は無い。
#
# 引数付きのケースをすべて走らせた後に、表 `copies_without_wrapper` を渡した `cases-fixtures.sh` の `report_argued_wrapper_cases` で
# 照らす(何を照らすかと表の書式はその doc)。
#
# V と VA は、ほかに次の壊し方も見分けない。
# - 偽の検出器が 2 以外で終わり引数が無い経路でだけ壊した包み(P の標準エラーと終了コードは V5・V6 が見る)
# - `check-red-commits.sh` の位置で、引数が無い経路でだけ壊した包み(この位置の引数が無い経路で見ているのは、2 で終わる経路の、X の
#   標準エラー(V8)と標準出力(V14)・P の標準エラー(V2・V4)だけ)
#
# 写しの判定表の拾い方・確かめ方・使い方の欠けの要約(`pick_summary_of`・`check_summary_of`・`usage_missing_summary_of`)は、
# 標準エラーをそれぞれ決まった 1 つのファイルに書き、ケースはそのファイルの行で標準エラーを照らす。後に走るケースの経路だけを
# 黙らせ、先に走って同じ理由・使い方の行を照らすケースはそのまま通す写しで、後のケースが前のケースの行を読まないことを照らす。
# - 表 SAME_REASON(`番号|後に走るケース名|先に走って同じ理由の行を照らすケース名`)は、行ごとに、引数が 3 つのとき黙って 2 で
#   終わる写しの出力から `reported_decision_of_case` で読んだ後のケースの判定が、標準エラーをそのまま流す写しの出力から同じく
#   読んだ判定の `_on_stderr=yes` をすべて `_on_stderr=no` にしたものになること(S)、同じ写しで先のケースが `ok` になること(SC)、
#   壊さない写しの出力で先のケースの行が後のケースの行より前にあること(O)を照らす
# - SV1 は、引数が 3 つのとき黙って 2 で終わる写しの `red-commits.sh` の包みを引数 3 つで直に走らせると、標準出力にも標準エラーにも
#   何も出さずに 2 で終わること
# - M1 は、確かめ方が黙って 127 で終わる写しの出力から読んだ C19 の判定が、壊さない写しの出力から読んだ判定の `usage_missing=yes` を
#   すべて `usage_missing=no` にしたものになること。MC1 は、同じ写しで L19 が `ok` になること。
#   MV1・MV2 は、同じ写しの `check-red-commits.sh` を直に走らせると、標準エラー(MV1)にも標準出力(MV2)にも何も出さずに 127 で
#   終わること。O3 は、壊さない写しの出力で L19 の行が C19 の行より前にあること
# - D1 は、名前が .sh で終わるディレクトリを足した写しで、写しの判定表が `.github/scripts` と `.github/scripts/lib` の `*.sh` を写した
#   後に走る C19 が `ok` になること(写すところで止まれば `該当 0 行`)
# - D2 は、D1 の写しの `.github/scripts` と `.github/scripts/lib` のそれぞれに、`fixture.sh/` がディレクトリとしてあること(D1 の前提)
# - OV の行は、O と O3 が使う `reported_before_of` を、写しの判定表を通さずに手で作った出力で照らす。先のケースの行が後のケースの
#   行より前にあれば `yes`(OV1)、後ろにあれば `no`(OV2)、先のケースの行が無ければ `<先のケース名>: 該当 0 行`(OV3)、後のケースの
#   行が 2 行あれば `<後のケース名>: 該当 2 行`(OV4)になること。
#   OV5 は、先のケースの行と後のケースの行を 1 行ずつ含み、パイプの容量を超える出力を、here-string の一時ファイルを書けない状態
#   (`cases-fixtures.sh` の `with_unwritable_here_string`)で渡すと、`<先のケース名>: 出力を読めない` になること
#   OV6 は、空の出力を渡すと、`出力を読めない` ではなく `<先のケース名>: 該当 0 行` になること
#   OV7 は、先のケースの行の綴りで始まる長い行・後のケースの行・先のケースの行の順に並ぶ出力で、`no` になること
#   OV8 は、後のケースの行・先のケースの行・後のケースの行の綴りで始まる長い行の順に並ぶ出力で、`no` になること
#   OV9 は、先のケース名が `先の*ケース` で、`先の別のケース` の行・後のケースの行・`先の*ケース` の行の順に並ぶ出力で、`no` に
#   なること
#   OV10 は、後のケース名が `後の*ケース` で、`後の*ケース` の行・先のケースの行・`後の別のケース` の行の順に並ぶ出力で、`no` に
#   なること
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# 写しの組み方が `理由を差し替える` / `理由の行の前後に文字を付ける` / `標準エラーをそのまま流す` /
# `決められないとき 1 で終わる` / `決められないとき 127 で終わる` の包みに共通の前半。
# 包んだスクリプト(拾い方か確かめ方)の標準出力はそのまま流し、標準エラーを `errors` に、終了コードを `status` に受け
# (`cases-fixtures.sh` の `stderr_capturing_head_lines_of`)、終了コードが 2 でなければ標準エラーをそのまま出して
# その終了コードで終わる。
wrapper_capture_lines=(
  "$(stderr_capturing_head_lines_of '../wrapped/$(basename -- "${BASH_SOURCE[0]}")')"
  '[ "$status" -eq 2 ] || { printf '"'"'%s'"'"' "$errors" >&2; exit "$status"; }'
)

# 偽の検出器(V3〜V19)が標準エラーへ出す行。`check-red-commits: ` で始まる理由の行と、ほかの行を交互に並べる。
fake_detector_lines=(
  'check-red-commits: 拾い方が決められずに止まった'
  "red-commits: head の 'nowhere' をコミットへ解決できない"
  'check-red-commits: Red のコミットを確かめられない'
  "fatal: bad revision 'nowhere'"
)

# 偽の検出器(VA)が標準エラーへ出す行と、それを 1 行ずつ改行で終えて並べたもの。
argued_fake_lines=("$printf_format_line" "${fake_detector_lines[@]}")
printf -v argued_fake_text '%s\n' "${argued_fake_lines[@]}"

# `<ツリー>` に、判定表と拾い方と確かめ方と、それらが読み込む lib を元と同じ相対パスで写し、組み方が決める形に壊す。写せない・
# 壊せなければ 1 を返す。
#
# $1 写す先のツリー
# $2 写しの組み方(`壊さない` / `理由を差し替える` / `理由の行の前後に文字を付ける` / `標準エラーをそのまま流す` /
#    `決められないとき 1 で終わる` / `決められないとき 127 で終わる` / `引数が 3 つのとき黙って 2 で終わる` /
#    `確かめ方が黙って 127 で終わる` / `名前が .sh で終わるディレクトリを足す`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2"
  place_script_dir_copies "$repo_root" "$tree" .github/scripts .github/scripts/lib .claude/hooks/lib harness/githooks/lib || return 1
  case "$kind" in
    壊さない) return 0 ;;
    理由を差し替える)
      printf '%s\n' "${wrapper_capture_lines[@]}" \
        'echo "$(basename -- "${BASH_SOURCE[0]}" .sh): 決められない" >&2' 'exit 2' |
        place_moved_wrappers "$tree" .github/scripts/red-commits.sh .github/scripts/check-red-commits.sh
      ;;
    理由の行の前後に文字を付ける)
      printf '%s\n' "${wrapper_capture_lines[@]}" \
        'printf '"'"'%s'"'"' "$errors" | awk '"'"'{ print "! " $0; print $0 " !" }'"'"' >&2' 'exit 2' |
        place_moved_wrappers "$tree" .github/scripts/red-commits.sh .github/scripts/check-red-commits.sh
      ;;
    標準エラーをそのまま流す)
      printf '%s\n' "${wrapper_capture_lines[@]}" 'printf '"'"'%s'"'"' "$errors" >&2' 'exit 2' |
        place_moved_wrappers "$tree" .github/scripts/red-commits.sh .github/scripts/check-red-commits.sh
      ;;
    '決められないとき 1 で終わる')
      printf '%s\n' "${wrapper_capture_lines[@]}" 'printf '"'"'%s'"'"' "$errors" >&2' 'exit 1' |
        place_moved_wrappers "$tree" .github/scripts/red-commits.sh .github/scripts/check-red-commits.sh
      ;;
    '決められないとき 127 で終わる')
      printf '%s\n' "${wrapper_capture_lines[@]}" 'printf '"'"'%s'"'"' "$errors" >&2' 'exit 127' |
        place_moved_wrappers "$tree" .github/scripts/red-commits.sh .github/scripts/check-red-commits.sh
      ;;
    '引数が 3 つのとき黙って 2 で終わる')
      printf '%s\n' '[ "$#" -ne 3 ] || exit 2' \
        'exec bash "$(dirname -- "${BASH_SOURCE[0]}")/../wrapped/$(basename -- "${BASH_SOURCE[0]}")" "$@"' |
        place_moved_wrappers "$tree" .github/scripts/red-commits.sh .github/scripts/check-red-commits.sh
      ;;
    '名前が .sh で終わるディレクトリを足す')
      mkdir -p "$tree/.github/scripts/fixture.sh" "$tree/.github/scripts/lib/fixture.sh"
      ;;
    '確かめ方が黙って 127 で終わる')
      place_program "$tree/.github/scripts/check-red-commits.sh" <<<'exit 127'
      ;;
    *) return 1 ;;
  esac
}

# 組み方を決めた写しを置き(`place_copy`)、写しの `red-commits-cases.sh` を走らせて標準出力を返す(標準エラーは捨てる)。
# 写しを置けなければ何も出さない。
#
# $1 写す先のツリー
# $2 写しの組み方(`place_copy` の $2)
output_of_copy() {
  place_copy "$1" "$2" || return 0
  bash "$1/.github/scripts/red-commits-cases.sh" 2>/dev/null
}

# 写しの判定表の出力で、先のケースを報告した行が後のケースを報告した行より前にあれば `yes`、後ろにあれば `no` を出す。
# ケースを報告した行は `cases-fixtures.sh` の `case_line_of`(当てる関数は `is_report_line_of_case`)で選び、選べなければ
# `<ケース名>: <case_line_of の出力>` を出す(先のケースから見る)。
#
# $1 写しの判定表の出力
# $2 先のケース名
# $3 後のケース名
reported_before_of() {
  local output="$1" earlier="$2" later="$3" earlier_line later_line terminated_output lines_after_earlier
  if ! earlier_line="$(case_line_of "$output" "$earlier" is_report_line_of_case)"; then
    printf '%s: %s\n' "$earlier" "$earlier_line"
    return 0
  fi
  if ! later_line="$(case_line_of "$output" "$later" is_report_line_of_case)"; then
    printf '%s: %s\n' "$later" "$later_line"
    return 0
  fi
  terminated_output="$output"$'\n'
  lines_after_earlier="${terminated_output#*"$earlier_line"$'\n'}"
  [[ "$lines_after_earlier" == *"$later_line"$'\n'* ]] || { echo no; return 0; }
  echo yes
}

intact_tree="$work/intact"
replaced_reason_tree="$work/replaced-reason"
framed_reason_tree="$work/framed-reason"
passed_through_tree="$work/passed-through"
exit_one_tree="$work/exit-one"
exit_127_tree="$work/exit-127"
silent_on_three_args_tree="$work/silent-on-three-args"
silent_check_tree="$work/silent-check"
sh_named_dirs_tree="$work/sh-named-dirs"
run_in_parallel_per_tree output_of_copy \
  "$intact_tree" 壊さない \
  "$silent_on_three_args_tree" '引数が 3 つのとき黙って 2 で終わる' \
  "$silent_check_tree" '確かめ方が黙って 127 で終わる' \
  "$sh_named_dirs_tree" '名前が .sh で終わるディレクトリを足す' \
  "$replaced_reason_tree" 理由を差し替える \
  "$framed_reason_tree" 理由の行の前後に文字を付ける \
  "$passed_through_tree" 標準エラーをそのまま流す \
  "$exit_one_tree" '決められないとき 1 で終わる' \
  "$exit_127_tree" '決められないとき 127 で終わる' || exit 1
intact_output="$(<"$intact_tree.out")"
replaced_reason_output="$(<"$replaced_reason_tree.out")"
framed_reason_output="$(<"$framed_reason_tree.out")"
passed_through_output="$(<"$passed_through_tree.out")"
exit_one_output="$(<"$exit_one_tree.out")"
exit_127_output="$(<"$exit_127_tree.out")"
silent_on_three_args_output="$(<"$silent_on_three_args_tree.out")"
silent_check_output="$(<"$silent_check_tree.out")"
sh_named_dirs_output="$(<"$sh_named_dirs_tree.out")"

pick_case_name='L[0-9]+ '
check_case_name='C[0-9]+ '
pick_rows=0
check_rows=0
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  [[ "$target" =~ ^$pick_case_name ]] && pick_rows=$((pick_rows + 1))
  [[ "$target" =~ ^$check_case_name ]] && check_rows=$((check_rows + 1))
  report NG "$(verdict_of_case "$replaced_reason_output" "$target")" \
    "X$number 理由を差し替える写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$framed_reason_output" "$target")" \
    "P$number 理由の行の前後に文字を付ける写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$exit_one_output" "$target")" \
    "E$number 決められないとき 1 で終わる写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$exit_127_output" "$target")" \
    "Q$number 決められないとき 127 で終わる写しでは、「$target」は ok にならない"
  report ok "$(verdict_of_case "$intact_output" "$target")" \
    "U$number 壊さない写しでは、「$target」は ok"
  report ok "$(verdict_of_case "$passed_through_output" "$target")" \
    "I$number 標準エラーをそのまま流す写しでも、「$target」は ok"
done <<'UNDECIDABLE'
1|L9 引数が 2 つでなければ使い方を出す
2|L10 範囲を解決できない(存在しない revision)なら止まる
3|L11 浅いクローン(git clone --depth 2 file://…)なら、標準エラーに理由を出して止まる
4|L15 引数が 3 つなら、標準エラーに使い方を出して止まる
5|L17 head が空なら、HEAD と読まずに標準エラーに理由を出して止まる
6|L18 存在しない revision は、作業ツリーに同じ名前のパスがあっても、標準エラーに理由を出して止まる
7|C10 引数が 2 つでなければ使い方を出す
8|C16 引数が 3 つなら、標準エラーに使い方を出して、pre-push を走らせずに止まる
9|L21 範囲のコミットを git log で辿れなければ、標準エラーに理由を出して止まる
10|L22 浅いクローンかの git の答えが true でも false でもなければ、浅いクローンと読まずに、標準エラーに読めない理由を出して止まる
11|L23 浅いクローンかを尋ねた git が落ちたら、false を出していても浅くないと読まずに、標準エラーに読めない理由を出して止まる
12|L24 Red の印のコミットを選ぶ awk が途中まで出して 1 で落ちたら、拾い終えたとせずに、標準エラーに理由を出して 2 で止まる
13|L25 標準出力へ書けなければ、標準エラーに理由を出して止まる
UNDECIDABLE
report_cases_ran UNDECIDABLE "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  report ok "$(verdict_of_case "$replaced_reason_output" "$target")" \
    "R$number 理由を差し替える写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$framed_reason_output" "$target")" \
    "F$number 理由の行の前後に文字を付ける写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$passed_through_output" "$target")" \
    "T$number 標準エラーをそのまま流す写しでも、「$target」は ok"
done <<'DECIDABLE'
1|L1 Co-Authored-By と同じ最後の段落に TDD: red を持つコミットを拾い、印の無いコミットは拾わない
2|C1 Red で落ち、先端で通れば通す
DECIDABLE
report_cases_ran DECIDABLE "$cases_before"

undecidable_table="$(loop_heredoc_of "$here/$(basename -- "${BASH_SOURCE[0]}")" UNDECIDABLE)"
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  passed_through_decision="$(reported_decision_of_case "$passed_through_output" "$target")"
  unreasoned_decision="${passed_through_decision//_on_stderr=yes/_on_stderr=no}"
  report "$unreasoned_decision" "$(reported_decision_of_case "$replaced_reason_output" "$target")" \
    "XS$number 理由を差し替える写しでは、「$target」は、標準エラーをそのまま流す写しでの判定の _on_stderr=yes を _on_stderr=no にしたものと照らされる"
  report "$unreasoned_decision" "$(reported_decision_of_case "$framed_reason_output" "$target")" \
    "PS$number 理由の行の前後に文字を付ける写しでは、「$target」は、標準エラーをそのまま流す写しでの判定の _on_stderr=yes を _on_stderr=no にしたものと照らされる"
  report "exit=1 ${passed_through_decision#exit=2 }" "$(reported_decision_of_case "$exit_one_output" "$target")" \
    "ES$number 決められないとき 1 で終わる写しでは、「$target」は、標準エラーをそのまま流す写しでの判定の exit=2 を exit=1 にしたものと照らされる"
  report "exit=127 ${passed_through_decision#exit=2 }" "$(reported_decision_of_case "$exit_127_output" "$target")" \
    "QS$number 決められないとき 127 で終わる写しでは、「$target」は、標準エラーをそのまま流す写しでの判定の exit=2 を exit=127 にしたものと照らされる"
done <<<"$undecidable_table"
report_cases_ran undecidable_table "$cases_before"

ok_exit2_lines="$(selected_line_count_of -E "^ok +exit=2( .*)? $pick_case_name" <<<"$intact_output")" ||
  ok_exit2_lines=数えられない
report "$pick_rows" "$ok_exit2_lines" \
  "K1 壊さない写しの出力では、ok exit=2 で始まる拾い方のケースの行がちょうど $pick_rows 行(UNDECIDABLE の拾い方の行の数)"

check_stderr_lines="$(selected_line_count_of -E "^ok +exit=2 .*_on_stderr=yes( .*)? $check_case_name" <<<"$intact_output")" ||
  check_stderr_lines=数えられない
report "$check_rows" "$check_stderr_lines" \
  "K2 壊さない写しの出力では、ok exit=2 で始まり <名前>_on_stderr=yes を持つ確かめ方のケースの行がちょうど $check_rows 行(UNDECIDABLE の確かめ方の行の数)"

check_exit2_lines="$(selected_line_count_of -E "^ok +exit=2( .*)? $check_case_name" <<<"$intact_output")" ||
  check_exit2_lines=数えられない
headed_check_exit2_lines="$(selected_line_count_of -E "^ok +exit=2 heading=.* $check_case_name" <<<"$intact_output")" ||
  headed_check_exit2_lines=数えられない
both_counted=no
[[ "$check_exit2_lines" =~ ^[0-9]+$ ]] && [[ "$headed_check_exit2_lines" =~ ^[0-9]+$ ]] && both_counted=yes
unheaded_check_exit2_lines=数えられない
[ "$both_counted" = "yes" ] && unheaded_check_exit2_lines=$((check_exit2_lines - headed_check_exit2_lines))
report "$check_rows" "$unheaded_check_exit2_lines" \
  "K3 壊さない写しの出力では、ok exit=2 で始まり heading= が続かない確かめ方のケースの行がちょうど $check_rows 行(UNDECIDABLE の確かめ方の行の数)"

report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/framed-reason/.github/scripts/red-commits.sh" "$work/framed-reason/.github/wrapped/red-commits.sh")" \
  "V1 理由の行の前後に文字を付ける写しの red-commits.sh の包みは、移した先の拾い方の標準エラーの各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"
report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/framed-reason/.github/scripts/check-red-commits.sh" "$work/framed-reason/.github/wrapped/check-red-commits.sh")" \
  "V2 理由の行の前後に文字を付ける写しの check-red-commits.sh の包みは、移した先の確かめ方の標準エラーの各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"

place_wrapper_copy_over_fake_detector moved_wrap_target_of "$work/framed-reason" "$work/fake-pick-exit-2" .github/scripts/red-commits.sh 2 "${fake_detector_lines[@]}" ||
  exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$work/framed-reason" "$work/fake-check-exit-2" .github/scripts/check-red-commits.sh 2 "${fake_detector_lines[@]}" ||
  exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$work/framed-reason" "$work/fake-pick-exit-1" .github/scripts/red-commits.sh 1 "${fake_detector_lines[@]}" ||
  exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$work/framed-reason" "$work/fake-pick-exit-127" .github/scripts/red-commits.sh 127 "${fake_detector_lines[@]}" ||
  exit 1

report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/fake-pick-exit-2/.github/scripts/red-commits.sh" "$work/fake-pick-exit-2/.github/wrapped/red-commits.sh")" \
  "V3 理由の行の前後に文字を付ける写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、red-commits: で始まる行も含めて各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"
report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/fake-check-exit-2/.github/scripts/check-red-commits.sh" "$work/fake-check-exit-2/.github/wrapped/check-red-commits.sh")" \
  "V4 理由の行の前後に文字を付ける写しの check-red-commits.sh の包みは、偽の検出器が 2 で終わるとき、check-red-commits: で始まる行も含めて各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"
report 'exit=1 passed_through=yes' \
  "$(rewritten_stderr_summary_of passed_through "$work/fake-pick-exit-1/.github/scripts/red-commits.sh" "$work/fake-pick-exit-1/.github/wrapped/red-commits.sh" printf '%s\n')" \
  "V5 理由の行の前後に文字を付ける写しの red-commits.sh の包みは、偽の検出器が 1 で終わるとき、標準エラーをそのまま流して 1 で終わる"
report 'exit=127 passed_through=yes' \
  "$(rewritten_stderr_summary_of passed_through "$work/fake-pick-exit-127/.github/scripts/red-commits.sh" "$work/fake-pick-exit-127/.github/wrapped/red-commits.sh" printf '%s\n')" \
  "V6 理由の行の前後に文字を付ける写しの red-commits.sh の包みは、偽の検出器が 127 で終わるとき、標準エラーをそのまま流して 127 で終わる"

place_wrapper_copy_over_fake_detector moved_wrap_target_of "$replaced_reason_tree" "$work/fake-pick-under-replaced-exit-2" .github/scripts/red-commits.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$replaced_reason_tree" "$work/fake-check-under-replaced-exit-2" .github/scripts/check-red-commits.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$exit_one_tree" "$work/fake-pick-under-exit-one-exit-2" .github/scripts/red-commits.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$exit_127_tree" "$work/fake-pick-under-exit-127-exit-2" .github/scripts/red-commits.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$passed_through_tree" "$work/fake-pick-under-passed-through-exit-2" .github/scripts/red-commits.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$silent_on_three_args_tree" "$work/fake-pick-under-silent-on-three-args-exit-2" .github/scripts/red-commits.sh 2 \
  "${fake_detector_lines[@]}" || exit 1

report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-pick-under-replaced-exit-2/.github/scripts/red-commits.sh" 'red-commits: 決められない')" \
  "V7 理由を差し替える写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準エラーを red-commits: 決められない の 1 行だけにして 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-check-under-replaced-exit-2/.github/scripts/check-red-commits.sh" 'check-red-commits: 決められない')" \
  "V8 理由を差し替える写しの check-red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準エラーを check-red-commits: 決められない の 1 行だけにして 2 で終わる"
report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-pick-under-exit-one-exit-2/.github/scripts/red-commits.sh" "${fake_detector_lines[@]}")" \
  "V9 決められないとき 1 で終わる写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準エラーをそのまま流して 1 で終わる"
report 'exit=127 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-pick-under-exit-127-exit-2/.github/scripts/red-commits.sh" "${fake_detector_lines[@]}")" \
  "V10 決められないとき 127 で終わる写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準エラーをそのまま流して 127 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-pick-under-passed-through-exit-2/.github/scripts/red-commits.sh" "${fake_detector_lines[@]}")" \
  "V11 標準エラーをそのまま流す写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準エラーをそのまま流して 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-pick-under-silent-on-three-args-exit-2/.github/scripts/red-commits.sh" "${fake_detector_lines[@]}")" \
  "V12 引数が 3 つのとき黙って 2 で終わる写しの red-commits.sh の包みは、引数が 3 つでなく偽の検出器が 2 で終わるとき、標準エラーをそのまま流して 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-pick-under-replaced-exit-2/.github/scripts/red-commits.sh")" \
  "V13 理由を差し替える写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-check-under-replaced-exit-2/.github/scripts/check-red-commits.sh")" \
  "V14 理由を差し替える写しの check-red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 2 で終わる"
report 'exit=1 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-pick-under-exit-one-exit-2/.github/scripts/red-commits.sh")" \
  "V15 決められないとき 1 で終わる写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 1 で終わる"
report 'exit=127 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-pick-under-exit-127-exit-2/.github/scripts/red-commits.sh")" \
  "V16 決められないとき 127 で終わる写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 127 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-pick-under-passed-through-exit-2/.github/scripts/red-commits.sh")" \
  "V17 標準エラーをそのまま流す写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-pick-under-silent-on-three-args-exit-2/.github/scripts/red-commits.sh")" \
  "V18 引数が 3 つのとき黙って 2 で終わる写しの red-commits.sh の包みは、引数が 3 つでなく偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-pick-exit-2/.github/scripts/red-commits.sh")" \
  "V19 理由の行の前後に文字を付ける写しの red-commits.sh の包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 2 で終わる"

# VA が照らす標準エラーの期待を出す。どの行も改行で終える。期待を知らない書き方なら、そのことを 1 行出す。
#
# $1 標準エラーをどうするか(表 WRAPPERS_WITH_ARGUMENTS の列の `<包みの名前>` を、包みの名前に置き換えたもの)
# $2 包みの名前(包みのファイル名から .sh を除いたもの)
expected_argued_stderr_of() {
  case "$1" in
    そのまま流し) printf '%s' "$argued_fake_text" ;;
    "$2: 決められない の 1 行に差し替え") printf '%s: 決められない\n' "$2" ;;
    各行の前後に文字を付けて出し) rewritten_lines_of "$argued_fake_text" framed_pair_of ;;
    *) printf '「%s」の期待が無い\n' "$1" ;;
  esac
}

cases_before=$cases_reported
while IFS='|' read -r number copy fake_status expected_status stderr_change kind; do
  [ -n "$kind" ] || continue
  for wrapper_name in red-commits check-red-commits; do
    case_number="$number"
    [ "$wrapper_name" = red-commits ] || case_number="$number-check"
    wrapper_stderr_change="${stderr_change//<包みの名前>/$wrapper_name}"
    expected_stderr="$(expected_argued_stderr_of "$wrapper_stderr_change" "$wrapper_name")"$'\n'
    report "標準出力 exit=$expected_status same=yes・標準エラー exit=$expected_status same=yes" \
      "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$work/$copy" "$work/argued-$copy-$wrapper_name-exit-$fake_status" ".github/scripts/$wrapper_name.sh" "$fake_status" \
        '' "$expected_stderr" "${argued_fake_lines[@]}")" \
      "VA$case_number ${kind}写しの $wrapper_name.sh の包みは、引数があり偽の検出器が $fake_status で終わるとき、引数と偽の検出器の標準出力をそのまま渡し、標準エラーを$wrapper_stderr_change、$expected_status で終わる"
  done
done <<'WRAPPERS_WITH_ARGUMENTS'
1|replaced-reason|2|2|<包みの名前>: 決められない の 1 行に差し替え|理由を差し替える
2|replaced-reason|4|4|そのまま流し|理由を差し替える
3|framed-reason|2|2|各行の前後に文字を付けて出し|理由の行の前後に文字を付ける
4|framed-reason|4|4|そのまま流し|理由の行の前後に文字を付ける
5|passed-through|2|2|そのまま流し|標準エラーをそのまま流す
6|passed-through|4|4|そのまま流し|標準エラーをそのまま流す
7|exit-one|2|1|そのまま流し|決められないとき 1 で終わる
8|exit-one|4|4|そのまま流し|決められないとき 1 で終わる
9|exit-127|2|127|そのまま流し|決められないとき 127 で終わる
10|exit-127|4|4|そのまま流し|決められないとき 127 で終わる
11|silent-on-three-args|2|2|そのまま流し|引数が 3 つのとき黙って 2 で終わる
12|silent-on-three-args|4|4|そのまま流し|引数が 3 つのとき黙って 2 で終わる
WRAPPERS_WITH_ARGUMENTS
report_cases_ran WRAPPERS_WITH_ARGUMENTS "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number target preceding_target; do
  [ -n "$preceding_target" ] || continue
  passed_through_decision="$(reported_decision_of_case "$passed_through_output" "$target")"
  report "${passed_through_decision//_on_stderr=yes/_on_stderr=no}" \
    "$(reported_decision_of_case "$silent_on_three_args_output" "$target")" \
    "S$number 引数が 3 つのとき黙って 2 で終わる写しでは、「$target」は、標準エラーをそのまま流す写しでの判定の _on_stderr=yes を _on_stderr=no にしたものと照らされる"
  report ok "$(verdict_of_case "$silent_on_three_args_output" "$preceding_target")" \
    "SC$number 引数が 3 つのとき黙って 2 で終わる写しでも、「$preceding_target」は ok"
  report yes "$(reported_before_of "$intact_output" "$preceding_target" "$target")" \
    "O$number 壊さない写しの出力では、「$preceding_target」の行が「$target」の行より前にある"
done <<'SAME_REASON'
1|L15 引数が 3 つなら、標準エラーに使い方を出して止まる|L9 引数が 2 つでなければ使い方を出す
2|C16 引数が 3 つなら、標準エラーに使い方を出して、pre-push を走らせずに止まる|C10 引数が 2 つでなければ使い方を出す
SAME_REASON
report_cases_ran SAME_REASON "$cases_before"

silent_wrapper_status=0
silent_wrapper_output="$(bash "$silent_on_three_args_tree/.github/scripts/red-commits.sh" main pr extra </dev/null 2>&1)" ||
  silent_wrapper_status=$?
report 'exit=2 output=' "exit=$silent_wrapper_status output=$silent_wrapper_output" \
  "SV1 引数が 3 つのとき黙って 2 で終わる写しの red-commits.sh の包みは、引数 3 つで走らせると標準出力にも標準エラーにも何も出さずに 2 で終わる"

pick_without_usage_case='L19 SHELLOPTS=posix を受け継いでも、lib/usage.sh を読み込めない拾い方は受け継がないときと同じ 127 で終わる'
check_without_usage_case='C19 SHELLOPTS=posix を受け継いでも、lib/usage.sh を読み込めない確かめ方は受け継がないときと同じ 127 で終わる'
intact_without_usage_decision="$(reported_decision_of_case "$intact_output" "$check_without_usage_case")"
report "${intact_without_usage_decision//usage_missing=yes/usage_missing=no}" \
  "$(reported_decision_of_case "$silent_check_output" "$check_without_usage_case")" \
  "M1 確かめ方が黙って 127 で終わる写しでは、「$check_without_usage_case」は、壊さない写しでの判定の usage_missing=yes を usage_missing=no にしたものと照らされる"
report ok "$(verdict_of_case "$silent_check_output" "$pick_without_usage_case")" \
  "MC1 確かめ方が黙って 127 で終わる写しでも、「$pick_without_usage_case」は ok"
report ok "$(verdict_of_case "$sh_named_dirs_output" "$check_without_usage_case")" \
  "D1 .github/scripts と .github/scripts/lib に名前が .sh で終わるディレクトリを足した写しでも、「$check_without_usage_case」は ok"
sh_named_dirs="$(for dir in .github/scripts .github/scripts/lib; do [ ! -d "$sh_named_dirs_tree/$dir/fixture.sh" ] || echo "$dir/fixture.sh"; done)"
report .github/scripts/fixture.sh,.github/scripts/lib/fixture.sh "${sh_named_dirs//$'\n'/,}" \
  "D2 名前が .sh で終わるディレクトリを足した写しの .github/scripts と .github/scripts/lib には、どちらにもディレクトリ fixture.sh がある(, 区切り)"
silent_check_status=0
silent_check_stderr="$(bash "$silent_check_tree/.github/scripts/check-red-commits.sh" main pr </dev/null 2>&1 >/dev/null)" ||
  silent_check_status=$?
report 'exit=127 stderr=' "exit=$silent_check_status stderr=$silent_check_stderr" \
  "MV1 確かめ方が黙って 127 で終わる写しの check-red-commits.sh は、標準エラーに何も出さずに 127 で終わる"
report 'exit=127 same=yes' "$(stream_lines_summary_of stdout "$silent_check_tree/.github/scripts/check-red-commits.sh")" \
  "MV2 確かめ方が黙って 127 で終わる写しの check-red-commits.sh は、標準出力に何も出さずに 127 で終わる"
report yes "$(reported_before_of "$intact_output" "$pick_without_usage_case" "$check_without_usage_case")" \
  "O3 壊さない写しの出力では、「$pick_without_usage_case」の行が「$check_without_usage_case」の行より前にある"

earlier_report_line='ok   yes  先のケース'
later_report_line='ok   yes  後のケース'
report yes "$(reported_before_of "$earlier_report_line"$'\n'"$later_report_line" 先のケース 後のケース)" \
  "OV1 reported_before_of は、先のケースの行が後のケースの行より前にある出力では yes を出す"
report no "$(reported_before_of "$later_report_line"$'\n'"$earlier_report_line" 先のケース 後のケース)" \
  "OV2 reported_before_of は、先のケースの行が後のケースの行より後ろにある出力では no を出す"
report '先のケース: 該当 0 行' "$(reported_before_of "$later_report_line" 先のケース 後のケース)" \
  "OV3 reported_before_of は、先のケースの行が無い出力では、先のケースの該当が 0 行だと出す"
report '後のケース: 該当 2 行' \
  "$(reported_before_of "$earlier_report_line"$'\n'"$later_report_line"$'\n'"$later_report_line" 先のケース 後のケース)" \
  "OV4 reported_before_of は、後のケースの行が 2 行ある出力では、後のケースの該当が 2 行だと出す"
unreadable_output="$(printf '%s\n' "$earlier_report_line" "$later_report_line"; lines_past_pipe_capacity '埋め草の行')"
report '先のケース: 出力を読めない' "$(with_unwritable_here_string reported_before_of "$unreadable_output" 先のケース 後のケース)" \
  "OV5 reported_before_of は、here-string の一時ファイルを書けず出力を読めなければ、該当の行数を答えずに 出力を読めない を出す"
report '先のケース: 該当 0 行' "$(reported_before_of '' 先のケース 後のケース)" \
  "OV6 reported_before_of は、空の出力では、出力を読めない とせずに、先のケースの該当が 0 行だと出す"
report no \
  "$(reported_before_of "$earlier_report_line の続き"$'\n'"$later_report_line"$'\n'"$earlier_report_line" 先のケース 後のケース)" \
  "OV7 reported_before_of は、先のケースの行の綴りで始まる長い行が後のケースの行より前にあっても、先のケースの行が後ろにあれば no を出す"
report no \
  "$(reported_before_of "$later_report_line"$'\n'"$earlier_report_line"$'\n'"$later_report_line の続き" 先のケース 後のケース)" \
  "OV8 reported_before_of は、後のケースの行の綴りで始まる長い行が先のケースの行より後ろにあっても、後のケースの行が前にあれば no を出す"
report no \
  "$(reported_before_of 'ok   yes  先の別のケース'$'\n'"$later_report_line"$'\n''ok   yes  先の*ケース' '先の*ケース' 後のケース)" \
  "OV9 reported_before_of は、先のケース名の * を字として読み、* に別の字が入る行が後のケースの行より前にあっても、先のケースの行が後ろにあれば no を出す"
report no \
  "$(reported_before_of 'ok   yes  後の*ケース'$'\n'"$earlier_report_line"$'\n''ok   yes  後の別のケース' 先のケース '後の*ケース')" \
  "OV10 reported_before_of は、後のケース名の * を字として読み、* に別の字が入る行が先のケースの行より後ろにあっても、後のケースの行が前にあれば no を出す"

# 包みを置かない写しと、置かない理由(1 行 `<写しのディレクトリの名前>|<理由>`)。
copies_without_wrapper="$(cat <<'copies_without_wrapper'
intact|写したまま走らせる
silent-check|確かめ方を、包む先を走らせないスクリプトに差し替える
sh-named-dirs|ディレクトリを足すだけで、検出器を包まない
copies_without_wrapper
)"
report_argued_wrapper_cases "$work" "$copies_without_wrapper" || exit 1

exit "$cases_failed"
