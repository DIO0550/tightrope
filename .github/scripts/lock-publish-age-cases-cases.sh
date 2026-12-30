#!/usr/bin/env bash
#
# lock の公開からの期間の判定表(`lock-publish-age-cases.sh`)の判定表。検出器(`lock-publish-age.sh`)が経っていたかを
# 決められないときの約束(exit 2 で、ケースごとの理由の行を標準エラーに出し、標準出力に最後の件数の行も形の崩れた版の行も出さない)を
# 崩した写しで、判定表の決められない側のケースが ok にならず、崩した形のとおりの判定で落ちるかを確かめる。
# あわせて、検出器の呼び出しを同じ意味の別の綴りに直した写しで、その呼び出しを偽物で落とすケースが ok のままかと、
# git が自分の一時ファイルを書く環境でも、書けるファイルの大きさを限って走らせるケースが ok のままかを確かめる。
#
# 使い方: bash .github/scripts/lock-publish-age-cases-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 一時ディレクトリに `.github/scripts`・`.github/scripts/lib`・`harness/deps/lib`・`.claude/hooks/lib`・`harness/githooks/lib` の
# `*.sh`(`cases-fixtures.sh` の `place_script_dir_copies`)と `.cargo/config.toml`・`.github/workflows/lock-publish-age.yml` を元と
# 同じ相対パスで写し、写しの `lock-publish-age-cases.sh` を走らせる。写しの組み方は 10 個で、組み方ごとの写しは
# `cases-fixtures.sh` の `run_in_parallel_per_tree` で同時に走らせる。
# - 壊さない: 写したまま
# - 理由を差し替える: 写しの `lock-publish-age.sh` を同じ名前のまま `.github/wrapped/lock-publish-age.sh` へ移し
#   (`.github/wrapped/lib` にも `.github/scripts/lib` の `*.sh` を写す。`cases-fixtures.sh` の `place_moved_wrappers`)、
#   `lock-publish-age.sh` の位置に、`.github/wrapped/lock-publish-age.sh` を受け取った引数のまま走らせる包みを置く。
#   包みは標準出力と終了コードを変えず、終了コードが 2 のときだけ標準エラーを `lock-publish-age: 決められない` の 1 行に
#   差し替える
# - 自分の理由の行だけを落とす: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と終了コードを変えず、
#   終了コードが 2 のときだけ標準エラーから `lock-publish-age: ` で始まる行を落とす(curl・bash が出した行は残る)
# - 理由の行の前後に文字を付ける: 理由を差し替える写しと同じく移して包みを置く。包みは標準出力と終了コードを変えず、
#   終了コードが 2 のときだけ標準エラーの各行を、前に `! ` を付けた行と後ろに ` !` を付けた行の 2 行にする(どちらの行も
#   全体は理由の行と一致しないが、行頭だけ・行末だけで照らせば片方が当たる)
# - 標準エラーをそのまま流す: 理由を差し替える写しと同じ形で包みを置く。包みは標準出力・標準エラー・終了コードを変えない
# - 検出器が無い: 写しの `lock-publish-age.sh` を消す(判定表が走らせる bash が 127 で終わる)
# - 件数の行を足す: 理由を差し替える写しと同じ形で包みを置く。包みは標準エラーと終了コードを変えず、終了コードが 2 のときだけ
#   標準出力の後ろに `added_count_line` の 1 行を足す
# - 崩れた版の行を足す: 件数の行を足す写しと同じ形で包みを置く。足すのは `malformed_denied_line` の 1 行
# - 呼び出しの綴りを変える: 写しの `lock-publish-age.sh` の呼び出しの綴りを、`detector_call_spelling_pairs` の組のもう片方へ直す
#   (`respell_detector_calls`)
#   コメントの行(`comment_line_pattern`)の綴りは直さず、元のまま残す
# - git に一時ファイルを書かせる: 写したまま、写しの判定表を、`git_temp_file_bytes` バイトのファイルを書いてから本物へ渡し、書けなければ
#   128 で終わる偽の `git` を PATH の先頭に置いて走らせる(`temp_file_writing_git_path_prefix_in`)
#
# 改名せずに同じ名前で移すのは、`lib/commit-range.sh` が出す理由の行の頭がファイル名から作られ(`lib/commit-range.sh` の冒頭)、
# 改名すると理由の行の綴りが変わるため。検出器が自分のディレクトリから `../../` で読む `harness/deps/lib/publish-age.sh` と
# `.cargo/config.toml` が移した先でも同じファイルになることは、`cases-fixtures.sh` の `place_moved_wrappers` の doc が持つ。
#
# 表 UNDECIDABLE(`番号|対象のケース名`)は、対象のケースごとに、写しの出力から `cases-fixtures.sh` の `verdict_of_case` で
# 読んだ判定を 5 つ照らす。X は理由を差し替える写し、P は理由の行の前後に文字を付ける写し、M は検出器が無い写しで、
# どれも `ok` にならない(`NG`)こと。U は壊さない写しで、I は標準エラーをそのまま流す写しで `ok` になること。P の前提の
# 対照は I と表の外の V1・V4 の組で、I は包むだけでは理由の行の綴りが変わらないことを、V1・V4 は P の包みが理由の行の前後に
# 文字を付けていることを確かめる(I と V1・V4 で、P が落ちるのは前後の文字のためであることになる)。
# 表 NOISY(`番号|対象のケース名`)は、標準エラーに自分の理由の行のほかの行(curl・bash・jq・git の行や、判定表が置く偽物の行)も出る
# ケースが、自分の理由の行だけを落とす写しで `ok` にならないこと(N)。N の包みが自分の理由の行だけを落としてほかの行を残し 2 で
# 終わることは、表の外の V3 が curl・bash の行で見る。
# X・P・M・N が見るのは `ok` にならないことだけで、どの判定で `ok` にならなかったかは見ない。それを見るのが、UNDECIDABLE・NOISY の
# 行を `cases-fixtures.sh` の `loop_heredoc_of` で読み直して回す XS・PS・MS・OS と NS で、対象のケースごとに、写しの出力から
# `cases-fixtures.sh` の `reported_decision_of_case` で読んだ照らした判定(`NG` の行の `got=` の値)が、XS(理由を差し替える写し)・
# PS(理由の行の前後に文字を付ける写し)・NS(自分の理由の行だけを落とす写し)では `broken reason=no`(2 で終わり、理由の行が無い)、
# MS(検出器が無い写し)では `exit127`、OS(件数の行を足す写し)では `broken(標準出力に余計な行)`(2 で終わり、標準出力に
# 件数の行がある)になること。期待を定数で書くのは、UNDECIDABLE・NOISY の対象のケースの期待がどれも
# `broken reason=yes` だから(K1 も、その期待が `broken` で始まることを前提に数える)。XS・PS・MS・OS・NS の対照は U・I で、
# 壊さない写しと標準エラーをそのまま流す写しで対象のケースが `ok` になる(`broken reason=yes` と照らされる)ことを見る。
# 表 DECIDABLE(`番号|対象のケース名`)は、決められる側の対象のケースが、理由を差し替える写し(C)でも、自分の理由の行だけを
# 落とす写し(D)でも、理由の行の前後に文字を付ける写し(F)でも、標準エラーをそのまま流す写し(T)でも、件数の行を足す写し(O)でも、
# 呼び出しの綴りを変えた写し(W)でも `ok` になること(写しが走り、包みと綴りの書き直しが決められる側を壊していないことの
# 対照)。写しのほかのケースと写しの判定表の終了コードは見ない。
# 表 FAKED_CALLS(`番号|呼び出し|対象のケース名`)は、綴りを直した呼び出しを偽物で落とすケースが、呼び出しの綴りを変えた写しでも
# `ok` になること(WF)。W が落ちずに WF が落ちれば、偽物が呼び出しを検出器の綴りで選んでいる。呼び出しは
# `detector_call_spelling_pairs` の呼び出しの名前で書く。
#
# WS は、`detector_call_spelling_pairs` の組ごとに、組の 2 つの綴りのどちらが在るかを元の検出器と呼び出しの綴りを変えた写しの
# 検出器で照らし(`spellings_present_in`)、元に在った綴りが写しに無く、もう片方が在ること。WS が落ちれば、W・WF の `ok` は綴りを
# 変えていない写しの答えでありうる。どちらの綴りも元に無い組の WS は走らせず、飛ばしたことを出す。
# 綴りが在るかは、WS でも下の W・WF でも、コメントの行を除いて見る(`non_comment_lines_of`)。
#
# 組のどちらの綴りも検出器に無い呼び出し(`lacks_listed_spelling`)の WF の行と、どの呼び出しもそうであるときの W の行は走らせず、
# 飛ばしたことを `cases-fixtures.sh` の `report_skipped_cases` で出す。
#
# 壊さない写しが表 `labels_skippable_in_copies` のケース(G18・R26。前提を確かめて飛ばしうるもの)を飛ばした(そのケースの
# 飛ばしの行を出した。`cases-fixtures.sh` の `is_skipped_case_in_output`)ときは、そのケースを対象にする
# X・P・M・U・I・N・XS・PS・MS・OS・NS の行を走らせず、飛ばしたことを `cases-fixtures.sh` の `report_skipped_cases` で出す。
#
# 表の外のうち K1 は、壊さない写しの出力のうち `ok broken` で始まる行の数が、UNDECIDABLE の行の数(G18・R26 を飛ばしたときは
# それを除いた数)とちょうど同じであることを照らす。決められない側のケースを UNDECIDABLE に載せずに足すと落ちる。
#
# 表の外の E1 は、git に一時ファイルを書かせる写しで G18 が `ok` になること。落ちれば、G18 が検出器の書けるファイルの大きさを、git の
# 一時ファイルまで書けないほど限っていて、狙いの here-string より手前の `git` で止まった形でありうる。対照は U21。その写しの判定表が G18 を
# 飛ばしたときは走らせず、飛ばしたことを出す。E2 は E1 の対照で、その写しを走らせた後に、偽の `git` が書いたファイル
# (`git_temp_file_path_of`)が `git_temp_file_bytes` バイトであること。E2 が落ちれば、写しの判定表が偽の `git` を通らずに走っていて、E1 の
# `ok` は `git` が一時ファイルを書かない環境の答えでありうる。E3 も E1 の対照で、その写しに置いた偽の `git` を、一時ファイルを書けなくして
# (`cases-fixtures.sh` の `run_with_unwritable_temp_files`)直に走らせると、128 で終わること。E3 が落ちれば、偽の `git` は書けなくても
# 止まらず、G18 が `git` の一時ファイルまで書けないほど限っていても E1 が `ok` でありうる。E3 は偽の `git` が書いたファイルを空に切り詰める
# ので、E2 の後に走らせる。
#
# 表の外の B1 は、崩れた版の行を足す写しの G36 が `broken(標準出力に余計な行)` になること。G36 を選ぶのは、検出器が期間を経ていない
# 版の行も出して 2 で終わるケースだから。対照は U・I で、G36 が `ok` になることを見る。
#
# 表の外の L1〜L3 は、検出器の代わりの短いファイルで、コメントの行の綴りを呼び出しの綴りと数えないことを照らす。L1 は WS が使う
# `spellings_present_in`、L2 は W・WF を飛ばすかを決める `lacks_listed_spelling`、L3 は写しを直す `respell_detector_calls` を見る。
# L3 は、行の途中から始まるコメントを持つ呼び出しの行も直すことと、コメントの行が元のまま残ることも見る(検出器が出す使い方は、
# 検出器の冒頭のコメントの行から読む。`.github/scripts/lib/usage.sh`)。
#
# 表の外の V1〜V6 は、写しの包み(`.github/scripts/lock-publish-age.sh`)を写しの判定表を通さずに直に走らせて照らす。そう照らす
# 理由は `cases-fixtures.sh` の `stream_lines_summary_of` の doc が持つ。
# - V1・V2 は、写しの包みと、同じ写しの移した先の検出器(`.github/wrapped/lock-publish-age.sh`)を照らす。V1 は理由の行の前後に
#   文字を付ける写しを `cases-fixtures.sh` の `framed_stderr_summary_of` で照らして `exit=2 framed=yes` になること、V2 は自分の理由の
#   行だけを落とす写しを `cases-fixtures.sh` の `rewritten_stderr_summary_of`(書き換えるコマンドは `line_unless_starting_with` で、
#   頭は `lock-publish-age: `)で照らして `exit=2 dropped=yes` になること。V1・V2 が走らせるのは包みと検出器を引数無しで呼ぶ経路
#   (使い方を出す経路)だけで、その経路の標準エラー(3 行)には自分の理由の行も curl・bash の行も無い。V3〜V6 も包みを引数無しで
#   呼ぶ。引数のある経路は VA が見る
# - V3〜V6 は、写しの包みを別のツリーへ写し、移した先の位置に偽の検出器を置いて(`cases-fixtures.sh` の
#   `place_wrapper_copy_over_fake_detector`)照らす。
#   偽の検出器は、自分の理由の行(`lock-publish-age: ` で始まる行)と残す行(curl の行・bash の行)を交互に並べ、その後ろに
#   頭と惜しく外れる残す行(頭の `:` の後に空白が無い行・頭を行の途中に含む curl の行・字下げの後に頭が続く行)を並べた
#   `fake_detector_lines` を標準エラーへ出し、決まった終了コードで終わる。bash の行は、bash が出す形のとおり検出器のパス
#   (`lock-publish-age.sh` で終わる)で始まる
# - V3 は、自分の理由の行だけを落とす写しの包みを、偽の検出器が 2 で終わるとき V2 と同じく照らし、`exit=2 dropped=yes` になること。
#   自分の理由の行を落とし損ねること・その頭だけを外して行を残すこと・curl・bash の行まで落とすことと、頭を行頭に固定せずに
#   当てること・頭の `:` の後の空白を当てずに `lock-publish-age` や `lock-publish-age:` までで当てること・行頭の字下げを
#   読み飛ばして当てることを見分ける
# - V4 は、理由の行の前後に文字を付ける写しの包みを、偽の検出器が 2 で終わるとき V1 と同じく照らし、`exit=2 framed=yes` に
#   なること。自分の理由の行も前後に文字を付けることを見分ける
# - V5・V6 は、自分の理由の行だけを落とす写しの包みを、偽の検出器が 1・127 で終わるとき、答えの名前 `passed_through` と
#   書き換えるコマンド `printf '%s\n'` を渡した `rewritten_stderr_summary_of` で照らし、`exit=1 passed_through=yes`・
#   `exit=127 passed_through=yes` になること。終了コードが 2 でなければ標準エラーを素通しし、その終了コードで終わることを
#   見る(`printf '%s\n'` で素通しを照らせることは `rewritten_stderr_summary_of` の doc が持つ)
#
# 表の外の V7〜V15・V20 は、X・I・OS・P・N・B1 の写しの包みを、V3〜V6 と同じく偽の検出器(ここでは 2 で終わる)の上で直に走らせ、`cases-fixtures.sh` の
# `stream_lines_summary_of` で照らす(照らす理由と見分けない壊し方はその doc)。
# - V7 は、理由を差し替える写しの包みが、標準エラーを `lock-publish-age: 決められない` の 1 行だけにして 2 で終わること
#   (`exit=2 same=yes`)
# - V8 は、標準エラーをそのまま流す写しの包みが、標準エラーをそのまま流して 2 で終わること(`exit=2 same=yes`)
# - V9・V10 は、V7・V8 と同じ包みが、同じ偽の検出器の上で、標準出力へ何も出さずに 2 で終わること(`exit=2 same=yes`)
# - V11・V12 は、件数の行を足す写しの包みが、標準エラーをそのまま流し(V11)、標準出力へ `added_count_line` の 1 行だけを
#   出して(V12)、2 で終わること(`exit=2 same=yes`)
# - V13・V14 は、理由の行の前後に文字を付ける写し(V13)・自分の理由の行だけを落とす写し(V14)の包みが、V4・V3 と同じ偽の検出器(2 で
#   終わる)の上で、標準出力へ何も出さずに 2 で終わること(`exit=2 same=yes`)
# - V15・V20 は、崩れた版の行を足す写しの包みが、標準出力へ `malformed_denied_line` の 1 行だけを出し(V15)、標準エラーを
#   そのまま流して(V20)、2 で終わること(`exit=2 same=yes`)
#
# 表 WRAPPERS_WITH_ARGUMENTS(`番号|写しのディレクトリ|偽の検出器の終了コード|包みの終了コード|標準エラーをどうするか|写しの組み方`)の
# VA は、X・N・P・I の写しの包みを、`cases-fixtures.sh` の `wrapper_with_arguments_summary_of` で引数付きで走らせて照らす(仕組みと、
# そこで見分けない壊し方はその doc)。偽の検出器は `argued_fake_lines` を標準エラーへ出し、2 か 4 で終わる。標準エラーの期待は、
# 2 で終わるときは写しの組み方のとおりに書き換えたもの、4 で終わるときは `argued_fake_lines` のまま。標準出力の期待には、引数の行の
# 後に続く行は無い。
#
# 表の外の V16〜V19 は、件数の行を足す写しの包み(V16・V17)と崩れた版の行を足す写しの包み(V18・V19)を、VA と同じ補助と偽の検出器で
# 引数付きで走らせて照らす。標準出力の期待で引数の行の後に続くのは、偽の検出器が 2 で終わる V16 の `added_count_line` と V18 の
# `malformed_denied_line` の 1 行だけで、4 で終わる V17・V19 では何も続かない。標準エラーの期待はどれも `argued_fake_lines` のまま。
#
# 引数付きのケースをすべて走らせた後に、表 `copies_without_wrapper` を渡した `cases-fixtures.sh` の `report_argued_wrapper_cases` で
# 照らす(何を照らすかと表の書式はその doc)。
#
# V と VA は、ほかに、偽の検出器が 2 以外で終わり引数が無い経路でだけ壊した包み(そのうち N の標準エラーと終了コードは、1 と 127 で
# 終わる経路を V5・V6 が見る)と、偽の検出器が 2 と 4 以外で終わり引数がある経路でだけ壊した包みも見分けない。
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$repo_root/.claude/hooks/lib/cases-report.sh" || exit 1
source "$repo_root/.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "${work:?}"' EXIT

# 写しの組み方が `理由を差し替える` / `自分の理由の行だけを落とす` / `理由の行の前後に文字を付ける` /
# `標準エラーをそのまま流す` / `件数の行を足す` / `崩れた版の行を足す` の包みに共通の前半。
# 包んだ検出器の標準出力はそのまま流し、標準エラーを `errors` に、終了コードを `status` に受け
# (`cases-fixtures.sh` の `stderr_capturing_head_lines_of`)、終了コードが 2 でなければ標準エラーをそのまま出して
# その終了コードで終わる。
wrapper_capture_lines=(
  "$(stderr_capturing_head_lines_of ../wrapped/lock-publish-age.sh)"
  '[ "$status" -eq 2 ] || { printf '"'"'%s'"'"' "$errors" >&2; exit "$status"; }'
)

# 包みの後半のうち、`wrapper_capture_lines` が `errors` に受けた標準エラーをそのまま流す行。写しの組み方が `標準エラーをそのまま流す` /
# `件数の行を足す` / `崩れた版の行を足す` の包みが使う。
errors_passing_line='printf '"'"'%s'"'"' "$errors" >&2'

# 偽の検出器(V3〜V15・V20)が標準エラーへ出す行。自分の理由の行と、自分の理由の行だけを落とす包みが残す curl の行・bash の行を
# 交互に並べ、その後ろに、その包みが残す、頭と惜しく外れる行(頭の `:` の後に空白が無い・頭を行の途中に含む・字下げの後に
# 頭が続く)を並べる。
fake_detector_lines=(
  'lock-publish-age: 版の一覧を index から読めない'
  "curl: (37) Couldn't open file /index/3/o/old"
  'lock-publish-age: 足した版を確かめられないので決められない'
  '/repo/.github/scripts/../wrapped/lock-publish-age.sh: line 1: cannot create temp file for here-document: File too large'
  'lock-publish-age:x'
  'curl: (6) Could not resolve host: lock-publish-age: x'
  '  lock-publish-age: 字下げ'
)

# 偽の検出器(VA・V16〜V19)が標準エラーへ出す行と、それを 1 行ずつ改行で終えて並べたもの。
argued_fake_lines=("$printf_format_line" "${fake_detector_lines[@]}")
printf -v argued_fake_text '%s\n' "${argued_fake_lines[@]}"

# 件数の行を足す写しの包みが標準出力へ足す行。検出器の最後の行の形をしている。
added_count_line='lock-publish-age: 000000000000..111111111111 の 0 コミットを見て、足した版 0 件を確かめた'

# 崩れた版の行を足す写しの包みが標準出力へ足す行。期間を経ていない版の行と同じ頭と末尾で、間に公開の時刻も足したコミットも無い。
malformed_denied_line='lock-publish-age: missing 1.0.0 は 不明 日経っていない'

# 検出器のパス。
detector="$here/lock-publish-age.sh"

# 検出器の呼び出しの綴りの組。`呼び出しの名前`・`綴り`・`同じ意味の別の綴り` の 3 つずつを並べる。検出器が書いているのは、組の
# どちらの綴りでもよい。1 つの呼び出しに変える綴りが 2 つあれば、同じ名前で 2 組並べる。どちらの綴りも字として探すので、検出器の
# ほかの呼び出しに当たらない範囲で、変えたい部分だけを書く。
detector_call_spelling_pairs=(
  'committer の時刻を読む git' '--format=%ct' '--pretty=format:%ct'
  '足した時刻の順に並べる sort' 'sort -t "$sep"' 'sort --field-separator="$sep"'
  '足した時刻の順に並べる sort' '-k4,4n' '-k 4,4n'
  '確かめる版を絞る awk' 'NR == FNR' 'NR==FNR'
)

# コメントの行(字下げを除いた行頭が `#` の行)に当たる拡張正規表現。行の途中から始まるコメントを持つ行には当たらない。複数行の文字列の
# 中の、`#` で始まる行にも当たる。
comment_line_pattern='^[[:space:]]*#'

# 渡した中身から、コメントの行(`comment_line_pattern`)を除いた行を順に出す。
#
# $1 スクリプトの中身
non_comment_lines_of() {
  local rest="$1"$'\n' line
  while [ -n "$rest" ]; do
    line="${rest%%$'\n'*}"
    rest="${rest#*$'\n'}"
    [[ "$line" =~ $comment_line_pattern ]] || printf '%s\n' "$line"
  done
}

# 渡した中身の、コメントの行(`comment_line_pattern`)でない行を、上から順に、渡した行で置き換えて出す。コメントの行はそのまま出す。
#
# $1 スクリプトの中身
# $2 置き換える行。`non_comment_lines_of` が $1 から出した行と、数と順が同じもの
lines_with_non_comment_lines_replaced_of() {
  local rest="$1"$'\n' replacements="$2"$'\n' line
  while [ -n "$rest" ]; do
    line="${rest%%$'\n'*}"
    rest="${rest#*$'\n'}"
    if [[ ! "$line" =~ $comment_line_pattern ]]; then
      line="${replacements%%$'\n'*}"
      replacements="${replacements#*$'\n'}"
    fi
    printf '%s\n' "$line"
  done
}

# 検出器の呼び出しの綴りを、`detector_call_spelling_pairs` の組ごとに、検出器にあるほうからもう片方へ直す。両方あれば 1 つ目を
# 2 つ目へ直し、どちらも無い組は飛ばす。検出器を読めない・書けなければ 1 を返す。
# コメントの行(`comment_line_pattern`)は、綴りが在るかを見るときに数えず、直さずに元のまま残す。
#
# $1 検出器のパス
respell_detector_calls() {
  local detector="$1" text present other
  text="$(<"$detector")" || return 1
  local original="$text"
  text="$(non_comment_lines_of "$original")"
  set -- "${detector_call_spelling_pairs[@]}"
  while [ "$#" -ge 3 ]; do
    present="$2" other="$3"
    [[ "$text" == *"$present"* ]] || present="$3" other="$2"
    shift 3
    text=${text//"$present"/"$other"}
  done
  text="$(lines_with_non_comment_lines_replaced_of "$original" "$text")"
  printf '%s\n' "$text" >"$detector"
}

# 渡した呼び出しの綴り(`detector_call_spelling_pairs` の組の 2 つ)が検出器に 1 つも無ければ 0 を、1 つでもあれば 1 を返す。
# 検出器を読めないときも 1 を返す(綴りが無いことにしない)。
# コメントの行(`comment_line_pattern`)にある綴りは、在ると数えない。
#
# $1 検出器のパス
# $2 呼び出しの名前(省くと、どの呼び出しの綴りも見る)
lacks_listed_spelling() {
  local call="${2:-}" text
  text="$(<"$1")" || return 1
  text="$(non_comment_lines_of "$text")"
  set -- "${detector_call_spelling_pairs[@]}"
  while [ "$#" -ge 3 ]; do
    case "$call" in
      "" | "$1")
        [[ "$text" != *"$2"* ]] || return 1
        [[ "$text" != *"$3"* ]] || return 1
        ;;
    esac
    shift 3
  done
  return 0
}

# 組の 2 つの綴りがそれぞれファイルに在るかを、`first=<yes|no> second=<yes|no>` で出す。ファイルを読めなければ `unreadable` を出す。
# コメントの行(`comment_line_pattern`)にある綴りは、在ると数えない。
#
# $1 ファイルのパス
# $2 組の 1 つ目の綴り
# $3 組の 2 つ目の綴り
spellings_present_in() {
  local text first=no second=no
  text="$(<"$1")" || {
    printf unreadable
    return 0
  }
  text="$(non_comment_lines_of "$text")"
  [[ "$text" != *"$2"* ]] || first=yes
  [[ "$text" != *"$3"* ]] || second=yes
  printf 'first=%s second=%s' "$first" "$second"
}

# 偽の `git` が書くファイルの大きさ(バイト)。G18 が検出器に掛ける、書けるファイルの大きさの上限との関係は、上限を決める側に書く。
git_temp_file_bytes=4096

# 偽の `git`(`temp_file_writing_git_path_prefix_in`)が書くファイルのパスを出す。
#
# $1 偽の `git` を置くディレクトリ
git_temp_file_path_of() {
  printf '%s/temp-file' "$1"
}

# `git_temp_file_bytes` バイトのファイル(`git_temp_file_path_of`)を書いてから、置いた時点の PATH で見つかる本物の `git` へ受け取った
# 引数のまま渡し、書けなければ 128 で終わる偽の `git` を渡したディレクトリに置き、PATH の先頭に足す値を出す。置けなければ 1 を返す。
#
# $1 置くディレクトリ
temp_file_writing_git_path_prefix_in() {
  intercepting_program_path_prefix_in "$1" git <<SH
printf '%${git_temp_file_bytes}s' '' >$(printf '%q' "$(git_temp_file_path_of "$1")") || exit 128
SH
}

# `<ツリー>` に、判定表と検出器と、それらが読み込む lib と `.cargo/config.toml`・ワークフローを元と同じ相対パスで写し、
# 組み方が決める形に壊す。写せない・壊せなければ 1 を返す。包みを置く組み方どうしで違うのは、包んだ検出器が 2 で終わったときに走らせる行
# (`wrapper_undecidable_lines`)だけ。
#
# $1 写す先のツリー
# $2 写しの組み方(`壊さない` / `理由を差し替える` / `自分の理由の行だけを落とす` / `理由の行の前後に文字を付ける` /
#    `標準エラーをそのまま流す` / `検出器が無い` / `件数の行を足す` / `崩れた版の行を足す` /
#    `呼び出しの綴りを変える` / `git に一時ファイルを書かせる`。それ以外なら 1 を返す)
place_copy() {
  local tree="$1" kind="$2" wrapper_undecidable_lines
  place_script_dir_copies "$repo_root" "$tree" .github/scripts .github/scripts/lib harness/deps/lib .claude/hooks/lib harness/githooks/lib || return 1
  place_cargo_config "$tree" <"$repo_root/.cargo/config.toml" || return 1
  place_file_under "$tree" .github/workflows/lock-publish-age.yml <"$repo_root/.github/workflows/lock-publish-age.yml" ||
    return 1
  case "$kind" in
    壊さない | 'git に一時ファイルを書かせる') return 0 ;;
    検出器が無い)
      rm -- "$tree/.github/scripts/lock-publish-age.sh"
      return
      ;;
    呼び出しの綴りを変える)
      respell_detector_calls "$tree/.github/scripts/lock-publish-age.sh"
      return
      ;;
    理由を差し替える) wrapper_undecidable_lines=("echo 'lock-publish-age: 決められない' >&2") ;;
    自分の理由の行だけを落とす)
      wrapper_undecidable_lines=('printf '"'"'%s'"'"' "$errors" | grep -v -- '"'"'^lock-publish-age: '"'"' >&2')
      ;;
    理由の行の前後に文字を付ける)
      wrapper_undecidable_lines=('printf '"'"'%s'"'"' "$errors" | awk '"'"'{ print "! " $0; print $0 " !" }'"'"' >&2')
      ;;
    標準エラーをそのまま流す) wrapper_undecidable_lines=("$errors_passing_line") ;;
    件数の行を足す)
      wrapper_undecidable_lines=("$errors_passing_line" "printf '%s\\n' $(printf '%q' "$added_count_line")")
      ;;
    崩れた版の行を足す)
      wrapper_undecidable_lines=("$errors_passing_line" "printf '%s\\n' $(printf '%q' "$malformed_denied_line")")
      ;;
    *) return 1 ;;
  esac
  printf '%s\n' "${wrapper_capture_lines[@]}" "${wrapper_undecidable_lines[@]}" 'exit 2' |
    place_moved_wrappers "$tree" .github/scripts/lock-publish-age.sh
}

# 組み方を決めた写しを置き(`place_copy`)、写しの `lock-publish-age-cases.sh` を走らせて標準出力を返す(標準エラーは捨てる)。
# 組み方が `git に一時ファイルを書かせる` なら、写しのツリーの `git-bin/` に置いた偽の `git` を PATH の先頭に足して走らせる。
# 写しか偽の `git` を置けなければ標準出力へ何も出さない(置くときの標準エラーは捨てない)。
#
# $1 写す先のツリー
# $2 写しの組み方(`place_copy` の $2)
output_of_copy() {
  local path_prefix=""
  place_copy "$1" "$2" || return 0
  if [ "$2" = 'git に一時ファイルを書かせる' ]; then
    path_prefix="$(temp_file_writing_git_path_prefix_in "$1/git-bin")" || return 0
  fi
  PATH="$path_prefix$PATH" bash "$1/.github/scripts/lock-publish-age-cases.sh" 2>/dev/null
}

intact_tree="$work/intact"
replaced_reason_tree="$work/replaced-reason"
dropped_reason_tree="$work/dropped-reason"
framed_reason_tree="$work/framed-reason"
passed_through_tree="$work/passed-through"
no_detector_tree="$work/no-detector"
count_line_tree="$work/count-line"
malformed_line_tree="$work/malformed-line"
respelled_tree="$work/respelled"
temp_file_writing_git_tree="$work/temp-file-writing-git"
run_in_parallel_per_tree output_of_copy \
  "$intact_tree" 壊さない \
  "$replaced_reason_tree" 理由を差し替える \
  "$dropped_reason_tree" 自分の理由の行だけを落とす \
  "$framed_reason_tree" 理由の行の前後に文字を付ける \
  "$passed_through_tree" 標準エラーをそのまま流す \
  "$no_detector_tree" 検出器が無い \
  "$count_line_tree" 件数の行を足す \
  "$malformed_line_tree" 崩れた版の行を足す \
  "$respelled_tree" 呼び出しの綴りを変える \
  "$temp_file_writing_git_tree" 'git に一時ファイルを書かせる' || exit 1
intact_output="$(<"$intact_tree.out")"
replaced_reason_output="$(<"$replaced_reason_tree.out")"
dropped_reason_output="$(<"$dropped_reason_tree.out")"
framed_reason_output="$(<"$framed_reason_tree.out")"
passed_through_output="$(<"$passed_through_tree.out")"
no_detector_output="$(<"$no_detector_tree.out")"
count_line_output="$(<"$count_line_tree.out")"
malformed_line_output="$(<"$malformed_line_tree.out")"
respelled_output="$(<"$respelled_tree.out")"
temp_file_writing_git_output="$(<"$temp_file_writing_git_tree.out")"

# 壊さない写しと git に一時ファイルを書かせる写しの判定表が、前提を確かめて飛ばしうるケース。1 行 1 つのケース名。
labels_skippable_in_copies="$(cat <<'labels_skippable_in_copies'
G18 G17 のリポジトリを一時ファイルを書けなくして走らせると、足した版 0 件として通さず、確かめる版の一覧を 1 行も読めないことを出して決められないとする
R26 BASHOPTS で nocasematch を受け継いで呼んでも、大文字の 3 DAYS を日数として読まず exit 2
labels_skippable_in_copies
)"
reason_skipped_in_intact_copy='壊さない写しの判定表がこのケースを飛ばした'

# 対象のケースが、`labels_skippable_in_copies` にあり、壊さない写しの判定表が飛ばした(飛ばしの行を出した)ケースなら 0 を、そうでなければ
# 1 を返す(`cases-fixtures.sh` の `is_skipped_case_in_output`)。
#
# $1 対象のケース名
is_skipped_case() {
  is_skipped_case_in_output "$intact_output" "$labels_skippable_in_copies" "$1"
}

reason_without_listed_spelling='検出器に組のどちらの綴りも無く、呼び出しの綴りを変えられない'

undecidable_rows=0
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  if is_skipped_case "$target"; then
    report_skipped_cases "$reason_skipped_in_intact_copy" \
      "X$number 理由を差し替える写しでは、「$target」は ok にならない" \
      "P$number 理由の行の前後に文字を付ける写しでは、「$target」は ok にならない" \
      "M$number 検出器が無く 127 で終わる写しでは、「$target」は ok にならない" \
      "U$number 壊さない写しでは、「$target」は ok" \
      "I$number 標準エラーをそのまま流す写しでも、「$target」は ok"
    continue
  fi
  undecidable_rows=$((undecidable_rows + 1))
  report NG "$(verdict_of_case "$replaced_reason_output" "$target")" \
    "X$number 理由を差し替える写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$framed_reason_output" "$target")" \
    "P$number 理由の行の前後に文字を付ける写しでは、「$target」は ok にならない"
  report NG "$(verdict_of_case "$no_detector_output" "$target")" \
    "M$number 検出器が無く 127 で終わる写しでは、「$target」は ok にならない"
  report ok "$(verdict_of_case "$intact_output" "$target")" \
    "U$number 壊さない写しでは、「$target」は ok"
  report ok "$(verdict_of_case "$passed_through_output" "$target")" \
    "I$number 標準エラーをそのまま流す写しでも、「$target」は ok"
done <<'UNDECIDABLE'
1|R11 R10 と同じ読めない index で lock を変えれば exit 2(R10 の対照)
2|R14 crates.io 以外の registry は exit 2
3|R17 設定に期間が無ければ exit 2
4|R18 index に無い版は exit 2
5|R19 pubtime の無い版は exit 2
6|R20 index に crate のファイルが無ければ exit 2
7|R21 引数が 2 つでなければ使い方を出して exit 2
8|R22 解決できない rev は exit 2
9|R23 浅いクローンは exit 2
10|R24 version の無い [[package]] は exit 2
11|R25 ルート以外の Cargo.lock を変えたら exit 2
12|G6 非 ASCII のディレクトリの Cargo.lock を変えたら exit 2
13|G7 crates.io の文字種でない crate 名は index を引かずに exit 2(glob が指す abcde は期間を経ている)
14|G8 マージコミットだけがルート以外の Cargo.lock を足しても exit 2
15|G9 範囲の途中のコミットの Cargo.lock を読めなければ、先端で直っていても exit 2(先端で足した old は期間を経ている)
16|G10 version の無い path の [[package]] は、確かめない source でも exit 2
17|G11 [[package]] と読めない package の見出しは exit 2(old は期間を経ている)
18|G12 name の無い crates.io の [[package]] は exit 2
19|G13 [[package]] の中の "source" のような引用符付きのキーは、source の無い path と読まずに exit 2
20|G14 [[package]] の中の 'source' のような引用符付きのキーも exit 2
21|G18 G17 のリポジトリを一時ファイルを書けなくして走らせると、足した版 0 件として通さず、確かめる版の一覧を 1 行も読めないことを出して決められないとする
22|R26 BASHOPTS で nocasematch を受け継いで呼んでも、大文字の 3 DAYS を日数として読まず exit 2
23|G22 浅いクローンかを git から読めなければ、そのことを出して exit 2
24|G23 解決できない base の rev は exit 2
25|G24 設定ファイルを読めなければ exit 2
26|G25 範囲のコミットを git から辿れなければ exit 2
27|G26 コミットで変えたファイルを git から読めなければ exit 2
28|G27 範囲の外にある base でない親の Cargo.lock を読めなければ exit 2
29|G28 コミットの committer の時刻を git から読めなければ exit 2
30|G29 コミットで足した [[package]] を比べられなければ exit 2
31|G30 足した版を足した時刻の順に並べられなければ exit 2
32|G31 head の Cargo.lock が範囲の外から受け継いだまま読めなければ exit 2
33|G32 base の Cargo.lock を読めなければ exit 2
34|G33 base と head の [[package]] を比べられなければ exit 2
35|G34 確かめる版を絞れなければ exit 2
36|G35 index の版の一覧を JSON として読めなければ exit 2
37|G36 期間を経ていない版と index にファイルの無い crate の版を足せば、落とさずに exit 2 で、最後の件数の行を出さない
38|G56 package の a を Unicode の escape で書いた見出しに書いた crates.io の版は、数えないまま通さずに exit 2
39|G57 [root] の見出しに書いた crates.io の版は、数えないまま通さずに exit 2
40|G58 [[package]] をインラインの配列 package = [{ ... }] で書いた crates.io の版は、数えないまま通さずに exit 2
41|G59 BOM のすぐ後の [[package]] に書いた crates.io の版は、数えないまま通さずに exit 2
42|G60 [[package]] の複数行の文字列の中に git の source の行があっても、crates.io の版を git の版と読んで通さずに exit 2
43|G61 Cargo.lock を # で始まる名前の lock へのシンボリックリンクにすれば、リンク先の版を数えないまま通さずに exit 2
44|G63 範囲の途中のコミットが Cargo.lock を同じ blob のままシンボリックリンクに変えれば、変わっていないと読んで通さずに exit 2
45|G64 base から Cargo.lock がシンボリックリンクなら、リンク先だけに足した版を数えないまま通さずに exit 2
46|G65 Cargo.lock の blob が git のオブジェクトの置き場に無ければ、Cargo.lock が無いと読んで通さずに exit 2
47|G66 コミットの木の Cargo.lock の行を git から読めなければ、Cargo.lock が無いと読んで通さずに exit 2
48|G68 name を Unicode の escape で書いて足し、期間を経た後のコミットで直した版は、後のコミットで足したと読んで通さずに exit 2
49|G69 Cargo が書き出す形でない行が 2 行ある Cargo.lock は、最初の行の番号を出して exit 2
50|G70 Cargo.lock がシンボリックリンクなら、通常のファイルでないことを出して exit 2
51|G71 [[package]] の後ろのコメントに [[patch.unused]] と書いた見出しに書いた crates.io の版は、数えないまま通さずに exit 2
52|G72 複数行の文字列を開く行と閉じる行が「checksum = "x"」で終わり、間に git の source の行があっても、crates.io の版を git の版と読んで通さずに exit 2
53|G73 複数行の文字列を開く行と閉じる行が「 "x",」で終わり、間に git の source の行があっても、crates.io の版を git の版と読んで通さずに exit 2
54|G74 複数行の文字列を開く行と閉じる行が「version = 4」で終わり、間に git の source の行があっても、crates.io の版を git の版と読んで通さずに exit 2
55|G75 複数行の文字列を開く行と閉じる行が「#」で終わり、間に git の source の行があっても、crates.io の版を git の版と読んで通さずに exit 2
56|G76 version を Unicode の escape で書いて足し、期間を経た後のコミットで直した版は、後のコミットで足したと読んで通さずに exit 2
57|G77 source を Unicode の escape で書いて足し、期間を経た後のコミットで直した版は、後のコミットで足したと読んで通さずに exit 2
58|G79 version の無い [[package]] の後ろに別の [[package]] が続く Cargo.lock は、version の無いほうの見出しの行の番号を出して exit 2
59|G83 source のホスト名を大文字で書いて足し、期間を経た後のコミットで直した版は、後のコミットで足したと読んで通さずに exit 2
UNDECIDABLE
report_cases_ran UNDECIDABLE "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  if is_skipped_case "$target"; then
    report_skipped_cases "$reason_skipped_in_intact_copy" "N$number 自分の理由の行だけを落とす写しでは、「$target」は ok にならない"
    continue
  fi
  report NG "$(verdict_of_case "$dropped_reason_output" "$target")" \
    "N$number 自分の理由の行だけを落とす写しでは、「$target」は ok にならない"
done <<'NOISY'
1|R11 R10 と同じ読めない index で lock を変えれば exit 2(R10 の対照)
2|R20 index に crate のファイルが無ければ exit 2
3|G18 G17 のリポジトリを一時ファイルを書けなくして走らせると、足した版 0 件として通さず、確かめる版の一覧を 1 行も読めないことを出して決められないとする
4|G22 浅いクローンかを git から読めなければ、そのことを出して exit 2
5|G25 範囲のコミットを git から辿れなければ exit 2
6|G26 コミットで変えたファイルを git から読めなければ exit 2
7|G28 コミットの committer の時刻を git から読めなければ exit 2
8|G29 コミットで足した [[package]] を比べられなければ exit 2
9|G30 足した版を足した時刻の順に並べられなければ exit 2
10|G34 確かめる版を絞れなければ exit 2
11|G35 index の版の一覧を JSON として読めなければ exit 2
12|G36 期間を経ていない版と index にファイルの無い crate の版を足せば、落とさずに exit 2 で、最後の件数の行を出さない
13|G65 Cargo.lock の blob が git のオブジェクトの置き場に無ければ、Cargo.lock が無いと読んで通さずに exit 2
14|G66 コミットの木の Cargo.lock の行を git から読めなければ、Cargo.lock が無いと読んで通さずに exit 2
NOISY
report_cases_ran NOISY "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  report ok "$(verdict_of_case "$replaced_reason_output" "$target")" \
    "C$number 理由を差し替える写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$dropped_reason_output" "$target")" \
    "D$number 自分の理由の行だけを落とす写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$framed_reason_output" "$target")" \
    "F$number 理由の行の前後に文字を付ける写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$passed_through_output" "$target")" \
    "T$number 標準エラーをそのまま流す写しでも、「$target」は ok"
  report ok "$(verdict_of_case "$count_line_output" "$target")" \
    "O$number 件数の行を足す写しでも、「$target」は ok"
  if lacks_listed_spelling "$detector"; then
    report_skipped_cases "$reason_without_listed_spelling" "W$number 呼び出しの綴りを変えた写しでも、「$target」は ok"
    continue
  fi
  report ok "$(verdict_of_case "$respelled_output" "$target")" \
    "W$number 呼び出しの綴りを変えた写しでも、「$target」は ok"
done <<'DECIDABLE'
1|R1 期間を経てから足した版は通す。最後の行に件数
2|R2 足した時点で経ていなければ今でも落とす。同時に足した古い版は報告しない
3|R10 lock を変えるコミットが無ければ index を読めなくても通す
DECIDABLE
report_cases_ran DECIDABLE "$cases_before"

cases_before=$cases_reported
while IFS='|' read -r number call target; do
  [ -n "$target" ] || continue
  if lacks_listed_spelling "$detector" "$call"; then
    report_skipped_cases "$reason_without_listed_spelling" "WF$number 呼び出しの綴りを変えた写しでも、「$target」は ok"
    continue
  fi
  report ok "$(verdict_of_case "$respelled_output" "$target")" \
    "WF$number 呼び出しの綴りを変えた写しでも、「$target」は ok"
done <<'FAKED_CALLS'
1|committer の時刻を読む git|G28 コミットの committer の時刻を git から読めなければ exit 2
2|足した時刻の順に並べる sort|G30 足した版を足した時刻の順に並べられなければ exit 2
3|確かめる版を絞る awk|G34 確かめる版を絞れなければ exit 2
FAKED_CALLS
# Why(どの呼び出しの綴りも無いときに見ない): 表の行をすべて飛ばすので、走ったケースが 0 件になる。
lacks_listed_spelling "$detector" || report_cases_ran FAKED_CALLS "$cases_before"

cases_before=$cases_reported
for ((pair = 0; pair * 3 < ${#detector_call_spelling_pairs[@]}; pair++)); do
  first_spelling="${detector_call_spelling_pairs[pair * 3 + 1]}"
  second_spelling="${detector_call_spelling_pairs[pair * 3 + 2]}"
  label="WS$((pair + 1)) 呼び出しの綴りを変えた写しの検出器では、${detector_call_spelling_pairs[pair * 3]} の綴り「$first_spelling」と「$second_spelling」のうち、元の検出器に在ったほうが無く、もう片方が在る"
  case "$(spellings_present_in "$detector" "$first_spelling" "$second_spelling")" in
    'first=no second=no')
      report_skipped_cases "$reason_without_listed_spelling" "$label"
      continue
      ;;
    'first=no second=yes') expected='first=yes second=no' ;;
    *) expected='first=no second=yes' ;;
  esac
  report "$expected" \
    "$(spellings_present_in "$respelled_tree/.github/scripts/lock-publish-age.sh" "$first_spelling" "$second_spelling")" "$label"
done
lacks_listed_spelling "$detector" || report_cases_ran detector_call_spelling_pairs "$cases_before"

self="$here/$(basename -- "${BASH_SOURCE[0]}")"

undecidable_table="$(loop_heredoc_of "$self" UNDECIDABLE)"
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  if is_skipped_case "$target"; then
    report_skipped_cases "$reason_skipped_in_intact_copy" \
      "XS$number 理由を差し替える写しでは、「$target」は 2 で終わって理由の行が無い(broken reason=no)と照らされる" \
      "PS$number 理由の行の前後に文字を付ける写しでは、「$target」は 2 で終わって理由の行が無い(broken reason=no)と照らされる" \
      "MS$number 検出器が無く 127 で終わる写しでは、「$target」は 127 で終わった(exit127)と照らされる" \
      "OS$number 件数の行を足す写しでは、「$target」は 2 で終わって標準出力に余計な行がある(broken(標準出力に余計な行))と照らされる"
    continue
  fi
  report 'broken reason=no' "$(reported_decision_of_case "$replaced_reason_output" "$target")" \
    "XS$number 理由を差し替える写しでは、「$target」は 2 で終わって理由の行が無い(broken reason=no)と照らされる"
  report 'broken reason=no' "$(reported_decision_of_case "$framed_reason_output" "$target")" \
    "PS$number 理由の行の前後に文字を付ける写しでは、「$target」は 2 で終わって理由の行が無い(broken reason=no)と照らされる"
  report exit127 "$(reported_decision_of_case "$no_detector_output" "$target")" \
    "MS$number 検出器が無く 127 で終わる写しでは、「$target」は 127 で終わった(exit127)と照らされる"
  report 'broken(標準出力に余計な行)' "$(reported_decision_of_case "$count_line_output" "$target")" \
    "OS$number 件数の行を足す写しでは、「$target」は 2 で終わって標準出力に余計な行がある(broken(標準出力に余計な行))と照らされる"
done <<<"$undecidable_table"
report_cases_ran undecidable_table "$cases_before"

noisy_table="$(loop_heredoc_of "$self" NOISY)"
cases_before=$cases_reported
while IFS='|' read -r number target; do
  [ -n "$target" ] || continue
  if is_skipped_case "$target"; then
    report_skipped_cases "$reason_skipped_in_intact_copy" \
      "NS$number 自分の理由の行だけを落とす写しでは、「$target」は 2 で終わって理由の行が無い(broken reason=no)と照らされる"
    continue
  fi
  report 'broken reason=no' "$(reported_decision_of_case "$dropped_reason_output" "$target")" \
    "NS$number 自分の理由の行だけを落とす写しでは、「$target」は 2 で終わって理由の行が無い(broken reason=no)と照らされる"
done <<<"$noisy_table"
report_cases_ran noisy_table "$cases_before"

ok_broken_lines="$(selected_line_count_of -E '^ok +broken' <<<"$intact_output")" || ok_broken_lines=数えられない
report "$undecidable_rows" "$ok_broken_lines" \
  "K1 壊さない写しの出力では、ok broken で始まる行がちょうど $undecidable_rows 行(UNDECIDABLE の行のうち飛ばさなかったものの数)"

size_limited_target='G18 G17 のリポジトリを一時ファイルを書けなくして走らせると、足した版 0 件として通さず、確かめる版の一覧を 1 行も読めないことを出して決められないとする'
size_limited_label="E1 git に一時ファイルを書かせる写しでも、「$size_limited_target」は ok"
if is_skipped_case_in_output "$temp_file_writing_git_output" "$labels_skippable_in_copies" "$size_limited_target"; then
  report_skipped_cases 'git に一時ファイルを書かせる写しの判定表がこのケースを飛ばした' "$size_limited_label"
else
  report ok "$(verdict_of_case "$temp_file_writing_git_output" "$size_limited_target")" "$size_limited_label"
fi
written_git_temp_file_bytes="$(wc -c <"$(git_temp_file_path_of "$temp_file_writing_git_tree/git-bin")")" || written_git_temp_file_bytes=読めない
report "$git_temp_file_bytes" "${written_git_temp_file_bytes//[[:space:]]/}" \
  "E2 git に一時ファイルを書かせる写しを走らせた後、偽の git が書いたファイルは $git_temp_file_bytes バイト"
run_with_unwritable_temp_files "$temp_file_writing_git_tree/git-bin/git" --version >/dev/null 2>&1
report 128 "$?" "E3 git に一時ファイルを書かせる写しの偽の git は、一時ファイルを書けなければ 128 で終わる"

report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/framed-reason/.github/scripts/lock-publish-age.sh" "$work/framed-reason/.github/wrapped/lock-publish-age.sh")" \
  "V1 理由の行の前後に文字を付ける写しの包みは、移した先の検出器の標準エラーの各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"
report 'exit=2 dropped=yes' \
  "$(rewritten_stderr_summary_of dropped "$work/dropped-reason/.github/scripts/lock-publish-age.sh" "$work/dropped-reason/.github/wrapped/lock-publish-age.sh" line_unless_starting_with 'lock-publish-age: ')" \
  "V2 自分の理由の行だけを落とす写しの包みは、移した先の検出器の使い方の経路の標準エラーを書き換えずに出し、2 で終わる"

place_wrapper_copy_over_fake_detector moved_wrap_target_of "$work/dropped-reason" "$work/fake-under-dropped-exit-2" .github/scripts/lock-publish-age.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$work/framed-reason" "$work/fake-under-framed-exit-2" .github/scripts/lock-publish-age.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$work/dropped-reason" "$work/fake-under-dropped-exit-1" .github/scripts/lock-publish-age.sh 1 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$work/dropped-reason" "$work/fake-under-dropped-exit-127" .github/scripts/lock-publish-age.sh 127 \
  "${fake_detector_lines[@]}" || exit 1

report 'exit=2 dropped=yes' \
  "$(rewritten_stderr_summary_of dropped "$work/fake-under-dropped-exit-2/.github/scripts/lock-publish-age.sh" "$work/fake-under-dropped-exit-2/.github/wrapped/lock-publish-age.sh" line_unless_starting_with 'lock-publish-age: ')" \
  "V3 自分の理由の行だけを落とす写しの包みは、偽の検出器が 2 で終わるとき、lock-publish-age: で始まる行だけを落として curl の行と bash の行と頭と惜しく外れる行を残し、2 で終わる"
report 'exit=2 framed=yes' \
  "$(framed_stderr_summary_of "$work/fake-under-framed-exit-2/.github/scripts/lock-publish-age.sh" "$work/fake-under-framed-exit-2/.github/wrapped/lock-publish-age.sh")" \
  "V4 理由の行の前後に文字を付ける写しの包みは、偽の検出器が 2 で終わるとき、lock-publish-age: で始まる行も含めて各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる"
report 'exit=1 passed_through=yes' \
  "$(rewritten_stderr_summary_of passed_through "$work/fake-under-dropped-exit-1/.github/scripts/lock-publish-age.sh" "$work/fake-under-dropped-exit-1/.github/wrapped/lock-publish-age.sh" printf '%s\n')" \
  "V5 自分の理由の行だけを落とす写しの包みは、偽の検出器が 1 で終わるとき、標準エラーをそのまま流して 1 で終わる"
report 'exit=127 passed_through=yes' \
  "$(rewritten_stderr_summary_of passed_through "$work/fake-under-dropped-exit-127/.github/scripts/lock-publish-age.sh" "$work/fake-under-dropped-exit-127/.github/wrapped/lock-publish-age.sh" printf '%s\n')" \
  "V6 自分の理由の行だけを落とす写しの包みは、偽の検出器が 127 で終わるとき、標準エラーをそのまま流して 127 で終わる"

place_wrapper_copy_over_fake_detector moved_wrap_target_of "$replaced_reason_tree" "$work/fake-under-replaced-exit-2" .github/scripts/lock-publish-age.sh 2 \
  "${fake_detector_lines[@]}" || exit 1
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$passed_through_tree" "$work/fake-under-passed-through-exit-2" .github/scripts/lock-publish-age.sh 2 \
  "${fake_detector_lines[@]}" || exit 1

report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-under-replaced-exit-2/.github/scripts/lock-publish-age.sh" 'lock-publish-age: 決められない')" \
  "V7 理由を差し替える写しの包みは、偽の検出器が 2 で終わるとき、標準エラーを lock-publish-age: 決められない の 1 行だけにして 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-under-passed-through-exit-2/.github/scripts/lock-publish-age.sh" "${fake_detector_lines[@]}")" \
  "V8 標準エラーをそのまま流す写しの包みは、偽の検出器が 2 で終わるとき、標準エラーをそのまま流して 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-replaced-exit-2/.github/scripts/lock-publish-age.sh")" \
  "V9 理由を差し替える写しの包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-passed-through-exit-2/.github/scripts/lock-publish-age.sh")" \
  "V10 標準エラーをそのまま流す写しの包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-framed-exit-2/.github/scripts/lock-publish-age.sh")" \
  "V13 理由の行の前後に文字を付ける写しの包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-dropped-exit-2/.github/scripts/lock-publish-age.sh")" \
  "V14 自分の理由の行だけを落とす写しの包みは、偽の検出器が 2 で終わるとき、標準出力へ何も出さずに 2 で終わる"

cases_before=$cases_reported
while IFS='|' read -r number copy fake_status expected_status stderr_change kind; do
  [ -n "$kind" ] || continue
  case "$stderr_change" in
    そのまま流し) expected_stderr="$argued_fake_text" ;;
    'lock-publish-age: 決められない の 1 行に差し替え') expected_stderr=$'lock-publish-age: 決められない\n' ;;
    'lock-publish-age: で始まる行だけを落として出し')
      expected_stderr="$(rewritten_lines_of "$argued_fake_text" line_unless_starting_with 'lock-publish-age: ')"$'\n'
      ;;
    各行の前後に文字を付けて出し) expected_stderr="$(rewritten_lines_of "$argued_fake_text" framed_pair_of)"$'\n' ;;
    *) expected_stderr="「$stderr_change」の期待が無い"$'\n' ;;
  esac
  report "標準出力 exit=$expected_status same=yes・標準エラー exit=$expected_status same=yes" \
    "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$work/$copy" "$work/argued-$copy-exit-$fake_status" .github/scripts/lock-publish-age.sh "$fake_status" \
      '' "$expected_stderr" "${argued_fake_lines[@]}")" \
    "VA$number ${kind}写しの包みは、引数があり偽の検出器が $fake_status で終わるとき、引数と偽の検出器の標準出力をそのまま渡し、標準エラーを$stderr_change、$expected_status で終わる"
done <<'WRAPPERS_WITH_ARGUMENTS'
1|replaced-reason|2|2|lock-publish-age: 決められない の 1 行に差し替え|理由を差し替える
2|replaced-reason|4|4|そのまま流し|理由を差し替える
3|dropped-reason|2|2|lock-publish-age: で始まる行だけを落として出し|自分の理由の行だけを落とす
4|dropped-reason|4|4|そのまま流し|自分の理由の行だけを落とす
5|framed-reason|2|2|各行の前後に文字を付けて出し|理由の行の前後に文字を付ける
6|framed-reason|4|4|そのまま流し|理由の行の前後に文字を付ける
7|passed-through|2|2|そのまま流し|標準エラーをそのまま流す
8|passed-through|4|4|そのまま流し|標準エラーをそのまま流す
WRAPPERS_WITH_ARGUMENTS
report_cases_ran WRAPPERS_WITH_ARGUMENTS "$cases_before"

place_wrapper_copy_over_fake_detector moved_wrap_target_of "$count_line_tree" "$work/fake-under-count-line-exit-2" .github/scripts/lock-publish-age.sh 2 \
  "${fake_detector_lines[@]}" || exit 1

report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-under-count-line-exit-2/.github/scripts/lock-publish-age.sh" "${fake_detector_lines[@]}")" \
  "V11 件数の行を足す写しの包みは、偽の検出器が 2 で終わるとき、標準エラーをそのまま流して 2 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-count-line-exit-2/.github/scripts/lock-publish-age.sh" "$added_count_line")" \
  "V12 件数の行を足す写しの包みは、偽の検出器が 2 で終わるとき、標準出力へ件数の行の 1 行だけを出して 2 で終わる"
report '標準出力 exit=2 same=yes・標準エラー exit=2 same=yes' \
  "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$count_line_tree" "$work/argued-count-line-exit-2" .github/scripts/lock-publish-age.sh 2 \
    "$added_count_line"$'\n' "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "V16 件数の行を足す写しの包みは、引数があり偽の検出器が 2 で終わるとき、引数と偽の検出器の標準出力をそのまま渡し、標準出力の後ろに件数の行の 1 行だけを足し、標準エラーをそのまま流し、2 で終わる"
report '標準出力 exit=4 same=yes・標準エラー exit=4 same=yes' \
  "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$count_line_tree" "$work/argued-count-line-exit-4" .github/scripts/lock-publish-age.sh 4 \
    '' "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "V17 件数の行を足す写しの包みは、引数があり偽の検出器が 4 で終わるとき、引数と偽の検出器の標準出力をそのまま渡し、標準出力に件数の行を足さず、標準エラーをそのまま流し、4 で終わる"

malformed_line_target='G36 期間を経ていない版と index にファイルの無い crate の版を足せば、落とさずに exit 2 で、最後の件数の行を出さない'
report 'broken(標準出力に余計な行)' "$(reported_decision_of_case "$malformed_line_output" "$malformed_line_target")" \
  "B1 崩れた版の行を足す写しでは、「$malformed_line_target」は 2 で終わって標準出力に余計な行がある(broken(標準出力に余計な行))と照らされる"

place_wrapper_copy_over_fake_detector moved_wrap_target_of "$malformed_line_tree" "$work/fake-under-malformed-line-exit-2" .github/scripts/lock-publish-age.sh 2 \
  "${fake_detector_lines[@]}" || exit 1

report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stdout "$work/fake-under-malformed-line-exit-2/.github/scripts/lock-publish-age.sh" "$malformed_denied_line")" \
  "V15 崩れた版の行を足す写しの包みは、偽の検出器が 2 で終わるとき、標準出力へ崩れた版の行の 1 行だけを出して 2 で終わる"
report '標準出力 exit=2 same=yes・標準エラー exit=2 same=yes' \
  "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$malformed_line_tree" "$work/argued-malformed-line-exit-2" .github/scripts/lock-publish-age.sh 2 \
    "$malformed_denied_line"$'\n' "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "V18 崩れた版の行を足す写しの包みは、引数があり偽の検出器が 2 で終わるとき、引数と偽の検出器の標準出力をそのまま渡し、標準出力の後ろに崩れた版の行の 1 行だけを足し、標準エラーをそのまま流し、2 で終わる"
report '標準出力 exit=4 same=yes・標準エラー exit=4 same=yes' \
  "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$malformed_line_tree" "$work/argued-malformed-line-exit-4" .github/scripts/lock-publish-age.sh 4 \
    '' "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "V19 崩れた版の行を足す写しの包みは、引数があり偽の検出器が 4 で終わるとき、引数と偽の検出器の標準出力をそのまま渡し、標準出力に崩れた版の行を足さず、標準エラーをそのまま流し、4 で終わる"
report 'exit=2 same=yes' \
  "$(stream_lines_summary_of stderr "$work/fake-under-malformed-line-exit-2/.github/scripts/lock-publish-age.sh" "${fake_detector_lines[@]}")" \
  "V20 崩れた版の行を足す写しの包みは、偽の検出器が 2 で終わるとき、標準エラーをそのまま流して 2 で終わる"

# 組の綴りがコメントの行にだけ在り、呼び出しは組に無い綴りのファイル。
spelling_only_in_comments="$work/spelling-only-in-comments.sh"
printf '%s\n' '# 時刻は --format=%ct で読む' '  # 字下げした --format=%ct' 'git show -s --format=%ci' \
  >"$spelling_only_in_comments" || exit 1
report 'first=no second=no' "$(spellings_present_in "$spelling_only_in_comments" '--format=%ct' '--pretty=format:%ct')" \
  "L1 組の綴りがコメントの行(字下げしたものを含む)にだけ在るファイルでは、組のどちらの綴りも無いと答える"
lacks_call_spelling=no
lacks_listed_spelling "$spelling_only_in_comments" 'committer の時刻を読む git' && lacks_call_spelling=yes
report yes "$lacks_call_spelling" \
  "L2 組の綴りがコメントの行(字下げしたものを含む)にだけ在るファイルでは、その呼び出しの綴りが無いと答える"

# 組の 1 つ目の綴りがコメントの行に、2 つ目の綴りが呼び出しとコメントの行に在るファイル。呼び出しの行は、行の途中から始まる
# コメントを持つ。
spellings_around_call="$work/spellings-around-call.sh"
printf '%s\n' '# 時刻は --format=%ct で読む' 'git show -s --pretty=format:%ct # 秒' '  # 字下げした --pretty=format:%ct' \
  >"$spellings_around_call" || exit 1
respell_detector_calls "$spellings_around_call" || exit 1
report '# 時刻は --format=%ct で読む|git show -s --format=%ct # 秒|  # 字下げした --pretty=format:%ct' \
  "$(paste -sd '|' - <"$spellings_around_call")" \
  "L3 コメントの行に組の 1 つ目の綴り、呼び出しに 2 つ目の綴りが在るファイルでは、呼び出しだけを 1 つ目の綴りへ直し、コメントの行は元のまま残す"

# 包みを置かない写しと、置かない理由(1 行 `<写しのディレクトリの名前>|<理由>`)。
copies_without_wrapper="$(cat <<'copies_without_wrapper'
intact|写したまま走らせる
no-detector|検出器を消すだけで、包む相手が無い
respelled|検出器の呼び出しの綴りを直すだけで、検出器を包まない
temp-file-writing-git|PATH の git を差し替えるだけで、検出器を包まない
copies_without_wrapper
)"
report_argued_wrapper_cases "$work" "$copies_without_wrapper" || exit 1

exit "$cases_failed"
