#!/usr/bin/env bash
#
# EXIT の trap の判定表。判定表・テストのスクリプト(`*-cases.sh` / `*-test.sh`)の片付けの途中に届いた SIGINT で一時ディレクトリが
# 残らないかを、代表の判定表を偽の `rm` の下で走らせて見て、根の下のすべての `*.sh` の EXIT の trap の行を字句で照らす。
# 4 本のスクリプト(`upsert-sticky-comment.sh`・`rust-checks.sh`・`check-red-commits.sh`・`disallowed-clippy.sh`)の EXIT の片付けも、
# 片付けの途中に届いた SIGINT と、片付けより前の SIGINT に続けて片付けの途中に届いた SIGINT で、一時ファイル・一時ディレクトリ・
# 作業ツリーが残らないかを偽の `rm` の下で走らせて見る。`crate-deps.sh` を cargo の途中の SIGINT で止め、`cargo-metadata.sh` が
# 一時ファイルを残さないかも見る。判定表 2 本(`check-pr-closing-issue-cases.sh`・`check-duplicate-issue-pr-cases.sh`)も、jq の途中の
# SIGINT に続けて片付けの途中に届いた SIGINT で、一時ファイルが残らないかを見る。後のほうは、関数の呼び出しだけに TMPDIR を
# 差し替えている途中の SIGINT でも見る。`verification-agent-cases.sh` も、同じく差し替えている途中の SIGINT に続けて片付けの途中に
# 届いた SIGINT で、一時ディレクトリが残らないかを見る。`harness/mutants/README.md` の「走らせる」のブロックも、取り出して偽の `rm` の
# 下で走らせ、4 本と同じ 2 通りの SIGINT で作業用の一時ディレクトリが残らないかを見る。`implementation-flow` の SKILL.md の、
# main で通るテストの名前と比べるブロックも、取り出して偽の `rm` の下で走らせ、基準のテストの途中の SIGINT に続けて片付けの途中に
# 届いた SIGINT で一時ディレクトリが残らないかを見る。同じブロックの、SIGINT を送らないときの答え(通らなくなったテストの名前だけを出し、
# 一時ディレクトリを残さないか・`mktemp` が失敗したら残りを走らせずに止まり、貼ったシェルは閉じないか・基準のテストが走らなければ
# 比べられないと出すか)も見る。これは EXIT の trap だけのケースではないが、囲みを取り出して走らせる補助がここにあるので、ここに置く。
#
# 使い方: bash .claude/hooks/lib/exit-trap-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。
#
# 字句で照らす行は、`#` で始まらない(字下げしたものも)行のうち、語 `trap` の後に空白が続く行。判定表・テストのスクリプトは規則 1〜3 で、
# それ以外の `*.sh`(この表では「ほかのスクリプト」と呼ぶ)は規則 3〜5 で照らす。判定表・テストのスクリプトは、規則 1 に一致する行が規則 2 を
# 満たさなければ報告し、一致しない行は、その行の語 `trap` の後に空白が続くところのどれかが規則 3 を満たさなければ報告する。
# ほかのスクリプトは、規則 4 に一致しない行を、同じく規則 3 で照らして報告する。ヒアドキュメントの中も行として読む。照らすのは
# 字句で、一致しない形(複数行に分けた trap・EXIT や 0 や変数を渡す trap を含む)は報告する側へ倒す。
# ほかのスクリプトでは、規則 5 に一致する行も報告しない(判定表・テストのスクリプトには規則 5 を当てない)。
#
# - 規則 1: 行の全体が、字下げに続く `trap 'remove_ignoring_interrupts "$<名前>"' EXIT`(`${<名前>}`・`${<名前>:?}` も可)。
#   行末のコメント・後ろの空白も許さない
# - 規則 2: その行より前に、`cases-fixtures.sh` を `source` / `.` で読む行(コメント行は数えない)がある
# - 規則 3: `trap` と空白の後が、`-p` / `-l` / `--` の 0 個以上、その行で閉じた単引用符・二重引用符の文字列か `-` の 0 か 1 個、
#   シグナルの名前(`HUP`・`INT`・`QUIT`・`TERM`・`XFSZ`。`SIG` を前に付けたものも)の 1 個以上を空白で区切って並べたもので、
#   最後の名前の後が、行末・空白に続く行末か `;` `&` `|` `)`、または間を空けずに続く引用符か `` ` `` で終わる(EXIT・0・数字・
#   変数・大小の違う名前は名前に数えない)
# - 規則 4: 行の全体が、字下げに続く `trap 'trap "" INT;…' EXIT`。`…` に、単引用符も、後に空白が続く語 `trap` も無い
# - 規則 5: 行の全体が、字下げの無い `trap 'export BASH_ENV' DEBUG`。行末のコメント・後ろの空白も許さない
#
# SIGINT で片付けが止まる心配の無い形でも、規則に一致しなければ許さない(報告する)。ほかのスクリプトでは、最初で SIGINT を無視する
# 関数の名前を渡す trap、`trap - EXIT`、文字列の中の `trap `(後が規則 3 を満たさないもの)など。
#
# 次の形は、片付けが SIGINT で止まりうるものでも報告しない。
# - 規則 4 の `…` から呼んだ関数の中で、SIGINT の無視を戻すもの
# - `.sh` で終わらない名前のファイルの trap
# - `trap\` で改行する trap、語 `trap` を引用符で囲む trap、名前の直後に引用符を続ける `trap '…' INT"" EXIT`
#
# このファイルで照らす綴りを書くとき(フィクスチャ・ケース名)は `@trap@` と書き、置くときと出すときに戻す(`cases-fixtures.sh` の
# `spelled_out`)。`*.sh` の一覧は `cases-fixtures.sh` の `shell_scripts_of` で作り、偽の `rm` の下で走らせた答えは
# `cases-fixtures.sh` の `interrupted_cleanup_answer_of` で、片付けより前にも SIGINT を送った答えはこのファイルの
# `first_interrupt_answer_of` で出す。
#
# ケース
# - C1: 偽の `rm` の下で、`rm` を直に呼ぶ EXIT の trap を持つスクリプトを走らせると、一時ディレクトリを残して 130 で終わる
#   (偽の `rm` が SIGINT を届けていることの対照)
# - C2: 偽の `rm` の下で、一時ディレクトリの中のディレクトリを `rm` で消す EXIT の trap を持つスクリプトを走らせると、偽の `rm` は
#   SIGINT を送らず、0 で終わって一時ディレクトリが 1 つ残り、片付けの rm に数えない(片付けの rm の数え方の対照)
# - C3: SIGINT を待つ偽物(`place_interrupt_waiting_program`)を、呼んだプロセスへ SIGINT を送って `interrupted` の印を置いてから
#   0 で終わる偽の `sleep` の下で直に走らせる(`sleep_overlapping_interrupt_answer_of`)。答えは
#   `終了コード=<n> SIGINT の後も走った=<はい/いいえ>` で、期待は 130・いいえ(K6〜K10・K12〜K17 の偽物が、SIGINT が sleep の正常終了と
#   重なっても続きを走らないことの対照)
# - E1〜E4:本物の `comment-style-cases.sh`(`set -uo pipefail` で、検出器を子のプロセスで走らせる判定表)・
#   `check-roots-cases.sh`(作業ディレクトリが `$work` の中にあるまま終わる判定表)・`session-url-notice-test.sh`
#   (`set -euo pipefail` のフックのテスト)・`root-directory-cases.sh`(`set -uo pipefail` で、照らす関数を読み込んで直に呼ぶ
#   判定表)を、空の TMPDIR で偽の `rm` の下と無しの 2 回走らせる(TMPDIR は回ごとに別のディレクトリ、偽の `rm` は判定表を
#   起こすコマンドの PATH にだけ足す)。答えは `終了コード=<n> 残り=<TMPDIR に残ったものの数> 片付けの rm=<偽の rm が TMPDIR の直下を消そうとした回数>` で、
#   期待は終了コードを偽の `rm` 無しの回から取り、残りを 0、片付けの rm を 1 とする。E の判定表・テストのスクリプトとそれが走らせるものと、
#   K1〜K9 の 4 本とそれが走らせるもの(`red-commits.sh`・`isolated-clippy.sh` など)と、K11・K12・K17 のブロックと、K13・K14 の 2 本が
#   最初の `jq` で止まるまでと、K16 の判定表が SIGINT を待つ `jq` で止まるまでに、片付けとは別に TMPDIR の直下を
#   `rm` で消さないことを前提にする
# - E5: 本物の `check-pr-closing-issue-cases.sh` を、E1〜E4 と同じく走らせて同じ期待と照らす(途中で止める K13 と違い、最後まで走った
#   後の片付けを見る)
# - K1〜K5: 4 本のスクリプトを E1〜E4 と同じく偽の `rm` の下と無しの 2 回走らせ、同じ形の答えを同じ期待と照らす。K1 は偽の
#   `gh`(0 で終わる)の下の `upsert-sticky-comment.sh`(`--if-missing skip`)、K2 は偽の `cargo`(1 で終わる)の下の
#   `rust-checks.sh fmt`、K3 は Red の印の無い範囲の `check-red-commits.sh`、K4 は `crates/domain/clippy.toml` だけを置いた根を
#   渡した `spawn-outside-thread-driver.sh` が読む `disallowed-clippy.sh` を、偽の `cargo-clippy`(1 で終わる。`CARGO_HOME` と
#   `HOME` を作業場の下にし、`$CARGO_HOME/bin` に置く)の下で走らせる。K5 は `place_red_check_repo` の範囲の
#   `check-red-commits.sh` を、1 回目の `git worktree remove` を 1 で終わらせ、2 回目(片付け)は SIGINT を送ってから本物へ渡す偽の
#   `git` の下で走らせ(偽の `rm` 無しの回は、SIGINT を送らない偽の `git`)、答えに続けて
#   `作業ツリー=<git worktree list の行の数>` を出す。期待の作業ツリーは 1。偽の `git` が SIGINT を送る前に置く印が無ければ、
#   答えを `worktree remove に割り込めなかった(<答え>)` にする
# - K6〜K9: K1・K2・K4 の偽物を印を置いて SIGINT を待つものにした `upsert-sticky-comment.sh`・`rust-checks.sh`・
#   `spawn-outside-thread-driver.sh` と、印を置いて SIGINT を待つ検査を置いた `place_red_check_repo` の範囲の
#   `check-red-commits.sh` を、偽の `rm` の下で別のプロセスグループに走らせ、印を見たらそのグループへ SIGINT を送る
#   (`first_interrupt_answer_of`)。片付けの rm に 2 回目の SIGINT が届く。答えは
#   `終了コード=<n> 残り=<n> 片付けの rm=<n> SIGINT の後も走った=<はい/いいえ>`(K8 は続けて作業ツリー)で、期待は 130・0・1・いいえ
#   (K8 の作業ツリーは 1)
# - K10: 空の根を渡した `crate-deps.sh` を、印を置いて SIGINT を待つ偽の `cargo` と、1 で終わる偽の `jq`(`jq` の無い環境でも
#   cargo まで進めるため)の下で、K6〜K9 と同じく走らせて途中で SIGINT を送る。答えの形は K6 と同じで、期待は 130・0・0・いいえ。
#   片付けの rm が 0 なのは、`cargo-metadata.sh` が消す一時ファイルを作らないため(一時ファイルを作って trap で消す形に変えるなら、
#   この期待を直す)
# - K11・K12: `harness/mutants/README.md` の bash の囲みのうち `cargo mutants --in-diff` を含むもの(ちょうど 1 つ)を取り出し、
#   `origin/main` を先端の 1 つ前に置いた使い捨てのリポジトリで走らせる。K11 は偽の `cargo`(0 で終わる)の下で、片付けの rm に
#   SIGINT を届ける。K12 は印を置いて SIGINT を待つ偽の `cargo` の下で、K6〜K9 と同じく途中でも SIGINT を送る。答えは K1・K6 の形に
#   続けて `差分の残り=<TMPDIR の直下のディレクトリに残った diff の数>`。期待は、K11 が 0・1・1 と差分の残り 0、K12 が
#   130・1・1・いいえと差分の残り 0。残りが 1 なのは、ブロックが結果を読むために `-o` のディレクトリを残すためで、残ったのが
#   作業用の一時ディレクトリかは、その中の差分ファイル `diff` で見分ける
# - K13・K14: `check-pr-closing-issue-cases.sh`(K13)・`check-duplicate-issue-pr-cases.sh`(K14)を、印を置いて SIGINT を待つ偽の `jq` の
#   下で、K6〜K9 と同じく走らせて途中で SIGINT を送る。どちらも最初のケースの `mktemp` の直後に最初の `jq` を呼ぶので、
#   一時ファイルがある時点で止まる。答えの形は K6 と同じで、期待は 130・0・1・いいえ
# - K15: `check-duplicate-issue-pr-cases.sh` を、K14 と同じく走らせて、関数の呼び出しだけに TMPDIR を無いディレクトリへ差し替えた
#   ケースの途中で SIGINT を送る。偽の `jq` は、TMPDIR がディレクトリを指していれば何も出さずに 0 で終わり、指していなければ印を
#   置いて SIGINT を待つ。偽の `rm` は判定表に渡さない(ケースごとの一時ファイルを TMPDIR の直下から消す判定表だと、待つところまで
#   進まない)。答えの形は K6 と同じで、期待は 130・0・0・いいえ
# - K16: `verification-agent-cases.sh` を、K14 と同じく走らせて、関数の呼び出しだけに TMPDIR を専用の一時ディレクトリの中の
#   ディレクトリへ差し替えたケースの途中で SIGINT を送る。偽の `jq` は、TMPDIR が `tmp/` の 2 段以上下を指していれば印を置いて
#   SIGINT を待ち、それ以外なら何も出さずに 0 で終わる。答えの形は K6 と同じで、期待は 130・0・1・いいえ
# - K17: `.claude/skills/implementation-flow/SKILL.md` の bash の囲みのうち `ok_tests_of()` を含むもの(ちょうど 1 つ)を取り出し、
#   印を置いて SIGINT を待つ偽の `rust-checks.sh` を `origin/main` のコミットに入れた使い捨てのリポジトリで、K6〜K9 と同じく走らせて、
#   基準のテストの途中で SIGINT を送る。作業ツリーの `rust-checks.sh` はすぐ 0 で終わる偽物に置き換えるので、基準のテストが走らなければ
#   `SIGINT を待つ偽物が始まらなかった` になる。答えの形は K6 と同じで、期待は 130・0・1・いいえ
# - C3・K1〜K17・B1〜B3 は、偽物・使い捨てのリポジトリ・取り出したブロックを置けなければ、走らせずにそのことを答えにする(C3 は、本物の
#   `sleep` が無いときも)
# - C・E・K のケースは、この判定表が SIGINT を無視したまま起こされた(`cases-fixtures.sh` の
#   `is_started_ignoring_interrupts`)なら、偽の `rm` とこの判定表が送る SIGINT が届かないので飛ばす
# - B1〜B3: K17 と同じブロックを、偽の `rust-checks.sh` を置いた使い捨てのリポジトリで、後ろに `貼ったシェルは続いた 終了コード=<$?>`
#   を出す行を足して走らせる(`test_name_comparison_answer_of`)。SIGINT は送らないので、この判定表が SIGINT を無視したまま
#   起こされても走らせる
#   - B1: `kept` と `gone` が通る `origin/main` より先のコミットで `gone` が消え、`new` が増えた形。期待は `gone` の行だけで、
#     終了コード 0・残り 0
#   - B2: `mktemp` が失敗する形。期待は比べられないことを出す行だけで、終了コード 1・残り 0。答えに続けて
#     `mktemp が出したディレクトリは空のまま=<はい/いいえ>` を出す。偽の `mktemp` は、空のディレクトリのパスを出してから 2 で終わる
#     (何も出さないと、止まらないブロックが `/before`・`/after` へ書く)
#   - B3: `origin/main` のコミットに `rust-checks.sh` が無く、基準のテストが走らない形。期待は比べられないことを出す行だけで、
#     終了コード 0・残り 0
# - 照合の表(`期待|ケース名|置くもの`): 一時ディレクトリにファイルを置いて `report_unguarded_exit_traps` を呼ぶ。置くものは
#   `パス=行,行,…` の空白区切り(`-` なら何も置かない。行の綴りは `exit_trap_fixture_line_of` の case)で、ファイルの 1 行目は
#   `#!/usr/bin/env bash`、2 行目から書いた順に並ぶ。期待は `ok` か、`NG` に続けて報告してほしい行(`<根からのパス>:<行番号>`)を
#   空白区切りで並べたもの。
#   置くものに表に無い行の綴りがあるケース(T56)の期待は `表に知らない綴りがある`
# - S1: 本物の根で集めた `*.sh` の一覧に、判定表の `.github/scripts/red-commits-cases.sh` とテストのスクリプトの
#   `.claude/hooks/session-url-notice-test.sh` が入っている
# - S2: 同じ一覧に、ほかのスクリプトの `.github/scripts/check-red-commits.sh` と `harness/deps/resolve.sh` が入っている
# - S3・S4: 同じ一覧に無いパスを混ぜると `範囲に無い`、一覧を出せない根なら `一覧を出せなかった` と答える(S1・S2 の対照)
# - A1: `first_interrupt_answer_of` は、置き場の親が通常のファイルなら、走らせずに `置き場を作れなかった` と答える。SIGINT は送らない
# - R1: 本物の根で `report_unguarded_exit_traps` を呼ぶ(`*.sh` ごとに 1 行)
# - D1: 判定表・テストのスクリプトを照らす関数に無いファイルを渡すと 0 以外を返す
# - D2: ほかのスクリプトを照らす関数に無いファイルを渡すと 0 以外を返す
# - D3: 名前で振り分ける関数に、判定表の名前の無いファイルを渡すと 0 以外を返す
# - D4: 名前で振り分ける関数に、ほかのスクリプトの名前の無いファイルを渡すと 0 以外を返す
# - D5: 無いファイルのパスだけを出して 0 で終わる偽の `find` の下で `report_unguarded_exit_traps` を呼ぶと NG になる
# - D6: 許す形の判定表だけを置いた根で、一覧を出してから 2 で終わる偽の `find`(`cases-fixtures.sh` の
#   `listed_then_failing_find_path_prefix_of`)の下で `report_unguarded_exit_traps` を呼ぶと NG になる
# - D7: 並べた一覧がパイプの容量を超える根(`cases-fixtures.sh` の `place_tables_past_pipe_capacity`)で、here-string の一時ファイルを
#   書けなくして(`cases-fixtures.sh` の `with_unwritable_here_string`)`report_unguarded_exit_traps` を呼ぶと、`*.sh` の
#   一覧を読めない行を出して NG になる
# - D8: 許す形でない行のある判定表・照らす `awk` が落ちて読めない判定表・許す形でない行の無い `*.sh` を並べた根と、`*.sh` の無い根で
#   `report_unguarded_exit_traps` を呼んだ報告を、行を `/` でつないで全文で照らす
# - D9: 許す形の判定表と許す形でない行のある判定表を並べた根で、D6 と同じ `find` の下で `report_unguarded_exit_traps` を呼んだ報告を、
#   一覧にできない行だけを出すかを、行を `/` でつないで全文で照らす
set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
repo_root="$(cd -- "$here/../../.." && pwd && printf x)" || exit 1
repo_root="${repo_root%?x}"

source "$here/cases-report.sh" || exit 1
source "$here/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# 語 `trap` を字句で見る awk の関数。照らす awk のプログラムの前に連結する。
# - `has_trap_word(line)`: 行に、後に空白が続く語 `trap` があれば 1
# - `is_closed_non_exit_trap(rest)`: 語 `trap` と空白の後の文字列が規則 3(ファイルの冒頭)を満たせば 1
# - `has_only_non_exit_traps(rest)`: 行の、語 `trap` の後に空白が続くところがどれも規則 3 を満たせば 1(1 つも無くても 1)
non_exit_trap_awk='
  function has_trap_word(line) {
    return line ~ /(^|[^A-Za-z0-9_])trap[[:space:]]/
  }
  function is_closed_non_exit_trap(rest) {
    while (match(rest, /^(-p|-l|--)[[:space:]]+/)) rest = substr(rest, RLENGTH + 1)
    if (match(rest, /^(\047[^\047]*\047|"[^"]*"|-)[[:space:]]+/)) rest = substr(rest, RLENGTH + 1)
    while (match(rest, /^(SIG)?(HUP|INT|QUIT|TERM|XFSZ)/)) {
      rest = substr(rest, RLENGTH + 1)
      if (rest == "" || rest ~ /^[\047"`;&|)]/) return 1
      if (!match(rest, /^[[:space:]]+/)) return 0
      rest = substr(rest, RLENGTH + 1)
      if (rest == "" || rest ~ /^[;&|)]/) return 1
    }
    return 0
  }
  function has_only_non_exit_traps(rest) {
    while (match(rest, /(^|[^A-Za-z0-9_])trap[[:space:]]+/)) {
      rest = substr(rest, RSTART + RLENGTH)
      if (!is_closed_non_exit_trap(rest)) return 0
    }
    return 1
  }
'

# 判定表・テストのスクリプトのうち、語 `trap` の後に空白が続く行で、規則 1 に一致して規則 2 を満たさない行と、規則 1 に一致せず規則 3 を
# 満たさない行(ファイルの冒頭)を `<行番号>: <理由>: <行>` で出す。
#
# $1 ファイルのパス
#
# ファイルを読めなければ 0 以外を返す。
unguarded_table_exit_trap_lines_of() {
  LC_ALL=C awk "$non_exit_trap_awk"'
    /^[[:space:]]*#/ { next }
    /^[[:space:]]*(source|\.)[[:space:]][^#]*\/cases-fixtures\.sh/ { fixtures_read = 1 }
    !has_trap_word($0) { next }
    /^[[:space:]]*trap[ ]\047remove_ignoring_interrupts "\$([A-Za-z_][A-Za-z0-9_]*|[{][A-Za-z_][A-Za-z0-9_]*(:[?])?[}])"\047 EXIT$/ {
      if (!fixtures_read) print FNR ": cases-fixtures.sh を読む行より前で片付ける: " $0
      next
    }
    has_only_non_exit_traps($0) { next }
    { print FNR ": 補助の形でも、EXIT 以外のシグナルの名前だけを 1 行で指定する形でもない: " $0 }
  ' "$1"
}

# ほかのスクリプト(ファイルの冒頭)のうち、語 `trap` の後に空白が続く行で、規則 3 も規則 4 も満たさず、規則 5 に一致しない行を
# `<行番号>: <理由>: <行>` で出す。
#
# $1 ファイルのパス
#
# ファイルを読めなければ 0 以外を返す。
unguarded_other_script_exit_trap_lines_of() {
  local guarded_form
  guarded_form="$(spelled_out '@trap@ '\''@trap@ "" INT;…'\'' EXIT')"
  LC_ALL=C awk -v guarded_form="$guarded_form" "$non_exit_trap_awk"'
    /^[[:space:]]*#/ { next }
    !has_trap_word($0) { next }
    /^[[:space:]]*trap[ ]\047trap "" INT;[^\047]*\047 EXIT$/ {
      after_ignoring = $0
      sub(/^[^;]*;/, "", after_ignoring)
      if (!has_trap_word(after_ignoring)) next
    }
    /^trap[ ]\047export BASH_ENV\047 DEBUG$/ { next }
    has_only_non_exit_traps($0) { next }
    { print FNR ": 片付けの最初で SIGINT を無視する形(" guarded_form ")でも、EXIT 以外のシグナルの名前だけを 1 行で指定する形でもない: " $0 }
  ' "$1"
}

# ファイルを、名前が `*-cases.sh` / `*-test.sh` なら判定表・テストのスクリプトとして `unguarded_table_exit_trap_lines_of` で、それ以外なら
# ほかのスクリプトとして `unguarded_other_script_exit_trap_lines_of` で照らし、その出力と終了コードをそのまま返す。
#
# $1 ファイルのパス
exit_trap_violations_of() {
  case "${1##*/}" in
    *-cases.sh | *-test.sh) unguarded_table_exit_trap_lines_of "$1" ;;
    *) unguarded_other_script_exit_trap_lines_of "$1" ;;
  esac
}

# `<root>` の下の `*.sh`(`shell_scripts_of` が見ない場所は見ない)ごとに、語 `trap` の行がどれも許す形(ファイルの冒頭の規則)かを
# `report_no_picked_lines_per_file` で報告する。一覧にできないときも、NG の行を出して `cases_failed` を立てる。
#
# $1 探すルート
# $2 行の頭に出すケース名
report_unguarded_exit_traps() {
  local root="$1" head="$2" scripts
  if ! scripts="$(shell_scripts_of "$root")"; then
    printf 'NG   %s %s の下の *.sh を一覧にできない\n' "$head" "$root"
    cases_failed=1
    return 0
  fi
  report_no_picked_lines_per_file exit_trap_violations_of "$scripts" ' *.sh ' "$root" "$head " \
    ' に、EXIT の片付けを許す形で書いていない行は無い' ' に、EXIT の片付けを許す形で書いていない行がある'
}

# 置き場の下の空の `tmp/` を TMPDIR にして、スクリプトに残りの引数を渡して `bash` で走らせ(標準入力は /dev/null、出力は捨てる)、
# 終了コードを出す。置き場を作れなければ `置き場を作れなかった` を出す。
#
# $1      スクリプト
# $2      置き場(無いディレクトリ)
# $3 $4.. スクリプトに渡す引数(無くてもよい)
cleanup_status_of() {
  local script="$1" place="$2"
  shift 2
  mkdir -p "$place/tmp" || {
    echo "置き場を作れなかった"
    return 0
  }
  TMPDIR="$place/tmp" bash "$script" "$@" </dev/null >/dev/null 2>&1
  echo "$?"
}

# 偽物が SIGINT を待つ回数の上限(0.1 秒ごとに見る)と、`first_interrupt_answer_of` が偽物の始まりを待つ回数の上限。
interrupt_wait_tries=100

# 置き場に `started` の印を置き、置き場の `interrupted` の印を 0.1 秒ごとに `interrupt_wait_tries` 回まで見て、見えるか回数が
# 尽きたら置き場に `after` の印を置いて 0 で終わるプログラムを置く。置いたプログラムを走らせて SIGINT を送るのは次の 2 つ。
# - `first_interrupt_answer_of`: `started` の印を見てから、プロセスグループへ送る
# - `sleep_overlapping_interrupt_answer_of`(C3): プログラムが呼ぶ偽の `sleep` が、自分を起こしたプログラムへ送る
# 置き場のディレクトリが無ければ作る。置けなければ 0 以外を返す。
# 置いたプログラムは、待つ間に SIGINT を受ければ、走っている `sleep` が 0 で終わっても、続きを走らずに SIGINT で止まる。
#
# $1 置くパス
# $2 置き場(印を置く・見るディレクトリ。`first_interrupt_answer_of` で走らせるなら、それに渡すもの)
place_interrupt_waiting_program() {
  mkdir -p "$2" || return 1
  place_program "$1" <<SH
trap 'trap - INT; kill -INT "\$\$"' INT
: >$(printf '%q' "$2/started")
for ((tries = 0; tries < $interrupt_wait_tries; tries++)); do
  [ -e $(printf '%q' "$2/interrupted") ] && break
  sleep 0.1
done
: >$(printf '%q' "$2/after")
SH
}

# SIGINT を待つ偽物(`place_interrupt_waiting_program`)と、置いた時点の PATH で見つかる本物の `sleep`(同じ名前の関数・組み込みは
# 見ない)で 0.3 秒待ち、自分を起こしたプロセスへ SIGINT を送り、置き場に `interrupted` の印を置いてから 0 で終わる偽の `sleep` を置き、
# 偽の `sleep` を PATH の先頭に足して偽物を直に走らせ、`終了コード=<n> SIGINT の後も走った=<置き場に after の印があれば はい、
# 無ければ いいえ>` を出す。SIGINT を送るのは偽の `sleep` だけで、この関数は送らない。偽物か偽の `sleep` を置けなければそのことを、
# 置いた時点の PATH に `sleep` が無ければ `本物の sleep が無い` を、走らせずに出す。
#
# $1 置き場(無ければ作る)
sleep_overlapping_interrupt_answer_of() {
  local place="$1" real_sleep status=0 ran_after=いいえ
  place_interrupt_waiting_program "$place/waiting" "$place" || {
    echo "SIGINT を待つ偽物を置けなかった"
    return 0
  }
  real_sleep="$(type -P sleep)" || {
    echo "本物の sleep が無い"
    return 0
  }
  place_program "$place/bin/sleep" <<SH || {
$(printf '%q' "$real_sleep") 0.3
kill -INT "\$PPID"
: >$(printf '%q' "$place/interrupted")
exit 0
SH
    echo "偽の sleep を置けなかった"
    return 0
  }
  PATH="$place/bin:$PATH" "$place/waiting" </dev/null >/dev/null 2>&1 || status=$?
  [ -e "$place/after" ] && ran_after=はい
  echo "終了コード=$status SIGINT の後も走った=$ran_after"
}

# `cases-fixtures.sh` の `interrupted_cleanup_path_prefix_of` の置き場で、`tmp/` を TMPDIR にし、偽の `rm` を PATH の先頭に足して、
# スクリプトに残りの引数を渡して `bash` で別のプロセスグループに走らせる(標準入力は /dev/null、出力は捨てる)。
# 置き場に `started` の印(`place_interrupt_waiting_program` が置いたプログラムが置くもの)が見えたら(0.1 秒ごとに
# `interrupt_wait_tries` 回まで見る)そのプロセスグループへ SIGINT を送ってから置き場に `interrupted` の印を置き、終わるのを待って
# `cases-fixtures.sh` の `finished_cleanup_answer_of` の答えに続けて ` SIGINT の後も走った=<置き場に after の印があれば はい、無ければ
# いいえ>` を出す。`started` の印が見えなければ SIGINT を送らずに終わるのを待って
# `SIGINT を待つ偽物が始まらなかった` を、置き場・偽の `rm` を置けなければそのことを出す。
#
# $1      スクリプト
# $2      置き場(無ければ作る)
# $3 $4.. スクリプトに渡す引数(無くてもよい)
first_interrupt_answer_of() {
  local script="$1" place="$2" prefix_or_failure pid tries status ran_after=いいえ
  shift 2
  prefix_or_failure="$(interrupted_cleanup_path_prefix_of "$place")" || {
    echo "$prefix_or_failure"
    return 0
  }
  set -m
  PATH="$prefix_or_failure$PATH" TMPDIR="$place/tmp" bash "$script" "$@" </dev/null >/dev/null 2>&1 &
  pid=$!
  set +m
  for ((tries = 0; tries < interrupt_wait_tries; tries++)); do
    [ -e "$place/started" ] && break
    sleep 0.1
  done
  if [ ! -e "$place/started" ]; then
    wait "$pid"
    echo "SIGINT を待つ偽物が始まらなかった"
    return 0
  fi
  kill -INT -- "-$pid"
  : >"$place/interrupted"
  wait "$pid"
  status=$?
  [ -e "$place/after" ] && ran_after=はい
  echo "$(finished_cleanup_answer_of "$place" "$status") SIGINT の後も走った=$ran_after"
}

# SIGINT を待つ偽物(`place_interrupt_waiting_program`)を `<置き場>/bin/` に渡した名前で置き、それを PATH の先頭に足して、
# `<置き場>/interrupted` を置き場に `first_interrupt_answer_of` でスクリプトを走らせた答えを出す。偽物を置けなければ、
# 走らせずに `SIGINT を待つ偽の <名前> を置けなかった` を出す。
#
# $1      偽物の名前
# $2      スクリプト
# $3      置き場(無ければ作る)
# $4 $5.. スクリプトに渡す引数(無くてもよい)
first_interrupt_answer_with_waiting_program_of() {
  local name="$1" script="$2" place="$3"
  shift 3
  place_interrupt_waiting_program "$place/bin/$name" "$place/interrupted" || {
    echo "SIGINT を待つ偽の $name を置けなかった"
    return 0
  }
  PATH="$place/bin:$PATH" first_interrupt_answer_of "$script" "$place/interrupted" "$@"
}

# `git worktree remove` の 1 回目だけを 1 で終わらせ、ほかは置いた時点の PATH で見つかる本物の `git`(同じ名前の関数・組み込みは
# 見ない)へ受け取った引数のまま渡す偽の `git` を、`<置き場>/worktree-remove-failing-git-bin/` に置き、PATH の先頭に足す値を出す。
# 2 回目からの `git worktree remove` は、`割り込む` を渡せば置き場に `worktree-remove-interrupted` の印を置き、置けたら
# `kill -INT "$PPID" "$$"` で自分を起こしたプロセスと自分へ SIGINT を送ってから本物へ渡す。1 回目かは置き場の
# `worktree-removed-once` の印で見る。置いた時点の PATH に `git` が無い・置けなければ 1 を返す。
#
# $1 置き場のディレクトリ
# $2 2 回目からの `git worktree remove` で SIGINT を送るなら `割り込む`、送らないなら `割り込まない`
worktree_remove_failing_git_path_prefix_of() {
  local directory="$1/worktree-remove-failing-git-bin" real_git interrupt=:
  real_git="$(type -P git)" || return 1
  [ "$2" = 割り込む ] && interrupt=": >$(printf '%q' "$1/worktree-remove-interrupted") && kill -INT \"\$PPID\" \"\$\$\""
  place_program "$directory/git" <<SH || return 1
case "\${1-} \${2-}" in
  "worktree remove") ;;
  *) exec $(printf '%q' "$real_git") "\$@" ;;
esac
if [ ! -e $(printf '%q' "$1/worktree-removed-once") ]; then
  : >$(printf '%q' "$1/worktree-removed-once")
  exit 1
fi
$interrupt
exec $(printf '%q' "$real_git") "\$@"
SH
  printf '%s:' "$directory"
}

# サブシェルで、ディレクトリに使い捨てのリポジトリを作り、空のコミット(範囲の基点)に続けて、その時点でディレクトリに置いたもの
# すべてと渡したメッセージの段落を持つコミット(範囲の先端)を積む。git の出力は捨てる。作れなければ 0 以外を返す。
#
# $1   リポジトリのディレクトリ(コミットに入れるものは先に置いてよい)
# $2.. 先端のコミットのメッセージの段落(1 つ以上)
place_commit_range_repo() (
  repo="$1"
  shift
  message_options=()
  for paragraph in "$@"; do
    message_options+=(-m "$paragraph")
  done
  git init -q "$repo" || exit 1
  git -C "$repo" commit -q --allow-empty -m base || exit 1
  git -C "$repo" add -A || exit 1
  git -C "$repo" commit -q --allow-empty "${message_options[@]}"
) >/dev/null 2>&1

# ディレクトリに置いた `harness/red-check.sh` を走らせる `run_check` の行を 1 つ持つ `harness/githooks/pre-push` を置き、
# 使い捨てのリポジトリ(`place_commit_range_repo`)にして、Red の印のコミットを先端に積む。pre-push は結果の行を出さない。置けない・
# 作れなければ 0 以外を返す。
#
# $1 リポジトリのディレクトリ(`harness/red-check.sh` は先に置く)
place_red_check_repo() {
  place_program "$1/harness/githooks/pre-push" <<'SH' || return 1
run_check() { shift; "$@"; }
run_check "Red が変えた検査" bash harness/red-check.sh
SH
  place_commit_range_repo "$1" red 'TDD: red'
}

# サブシェルで、使い捨てのリポジトリへ入って(`enter_repo`。別のリポジトリを指していれば NG の行を出して終わる)、渡したコマンドを
# 走らせる。
#
# $1   リポジトリのディレクトリ
# $2.. 走らせるコマンド
in_commit_range_repo() (
  enter_repo "$1"
  shift
  "$@"
)

# 渡したコマンドの出力に続けて、カレントのリポジトリの ` 作業ツリー=<git worktree list の行の数>` を出す。数えられなければ
# 数の代わりに `数えられない` を出す。
#
# $@ 走らせるコマンド
answer_with_worktree_count_of() {
  local answer worktrees
  answer="$("$@")"
  worktrees="$(git worktree list | wc -l)" || worktrees=数えられない
  echo "$answer 作業ツリー=${worktrees//[[:space:]]/}"
}

# Markdown のファイルの、字下げの空白を除いた全体が ` ```bash ` の行から、同じく ` ``` ` の行までの囲みのうち、文字列を含むものの中身を、
# 字下げのまま出す。そうした囲みがちょうど 1 つでない・ファイルを読めなければ、何も出さずに 0 以外を返す。
#
# $1 Markdown のファイルのパス
# $2 中身に含む文字列(改行を含まないもの)
bash_block_containing_of() {
  BLOCK_TEXT="$2" awk '
    !inside && /^ *```bash$/ { inside = 1; block = ""; next }
    inside && /^ *```$/ {
      inside = 0
      if (index(block, ENVIRON["BLOCK_TEXT"]) > 0) { matched_count++; matched = block }
      next
    }
    inside { block = block $0 "\n" }
    END {
      if (matched_count != 1) exit 1
      printf "%s", matched
    }
  ' "$1" 2>/dev/null
}

# Markdown のファイルの、文字列を含む bash の囲み(`bash_block_containing_of`)を `<置き場>/block.sh` に置き、それを走らせる使い捨ての
# リポジトリを `<置き場>/repo` に作って(`place_commit_range_repo`。リポジトリに入れるものは先に置いてよい)、
# `refs/remotes/origin/main` を渡したコミットに置く。どれかに失敗したら、その理由を標準出力へ出して 1 を返す。
#
# $1 置き場
# $2 Markdown のファイルの、根からのパス
# $3 囲みの中身に含む文字列
# $4 origin/main を置くコミット
place_markdown_block() {
  local place="$1" document="$2" text="$3" origin_main="$4" block
  block="$(bash_block_containing_of "$repo_root/$document" "$text")" || {
    echo "$document から $text を含む bash の囲みを 1 つに決められなかった"
    return 1
  }
  place_program "$place/block.sh" <<<"$block" || {
    echo '取り出したブロックを置けなかった'
    return 1
  }
  place_commit_range_repo "$place/repo" green || {
    echo '使い捨てのリポジトリを作れなかった'
    return 1
  }
  in_commit_range_repo "$place/repo" git update-ref refs/remotes/origin/main "$origin_main" >/dev/null 2>&1 || {
    echo '使い捨てのリポジトリに origin/main を置けなかった'
    return 1
  }
}

# `implementation-flow` の SKILL.md の、main で通るテストの名前と比べるブロックを、`kept` と `gone` が通るコミットに、`kept` と `new` が
# 通るコミットを積んだ使い捨てのリポジトリの先端で、置き場の下の空の `tmp/` を TMPDIR にして走らせる。ブロックの標準出力の行に、
# ブロックの後の行まで進んだときの `貼ったシェルは続いた 終了コード=<ブロックの終了コード>` を続けて ` / ` でつなぎ、
# ` 残り=<tmp/ に残ったもの(`.` で始まる名前も)の数>` を足して出す。走らせた後に tmp/ を読めなければ `残り=数えられない` にする。
# 置けなければ、走らせずにその理由を出す。
#
# $1 置き場
# $2 origin/main を置くコミット(`kept` と `gone` が通るコミットが先端のときに解決する)
test_name_comparison_answer_of() {
  local place="$1" origin_main="$2" checks="$1/repo/harness/githooks/lib/rust-checks.sh" output remaining
  place_program "$checks" <<<"printf 'test %s ... ok\n' kept gone" || {
    echo '先に積むコミットの偽の rust-checks.sh を置けなかった'
    return 0
  }
  place_markdown_block "$place" .claude/skills/implementation-flow/SKILL.md 'ok_tests_of()' "$origin_main" || return 0
  place_program "$checks" <<<"printf 'test %s ... ok\n' kept new" &&
    in_commit_range_repo "$place/repo" git commit -q -a -m new >/dev/null 2>&1 || {
    echo '先端のコミットの偽の rust-checks.sh を積めなかった'
    return 0
  }
  mkdir "$place/tmp" && echo 'echo "貼ったシェルは続いた 終了コード=$?"' >>"$place/block.sh" || {
    echo '空の tmp/ を作れないか、ブロックの後の行を足せなかった'
    return 0
  }
  output="$(TMPDIR="$place/tmp" in_commit_range_repo "$place/repo" bash "$place/block.sh" 2>/dev/null)"
  remaining="$(entry_count_at_depth_of "$place/tmp" 1)" || remaining="数えられない"
  echo "${output//$'\n'/ / } 残り=$remaining"
}

# 渡したコマンドの出力に続けて、` 差分の残り=<置き場の tmp/ の直下のディレクトリに残った diff の数>` を出す。コマンドの後に tmp/ か
# その直下のディレクトリを 1 つでも読めなければ(tmp/ が無い・ディレクトリでないときも)` 差分の残り=数えられない` にする。
#
# $1   置き場(コマンドが `tmp/` を作るもの)
# $2.. 走らせるコマンド
answer_with_diff_count_of() {
  local place="$1" answer diffs
  shift
  answer="$("$@")"
  diffs="$(entry_count_at_depth_of "$place/tmp" 2 -name diff)" || diffs="数えられない"
  echo "$answer 差分の残り=$diffs"
}

# 片付けの途中の SIGINT で見る本物の判定表・テストのスクリプトの、根からのパス(並びが E のケースの番号)。
interrupted_tables=(
  harness/githooks/lib/comment-style-cases.sh
  harness/githooks/lib/check-roots-cases.sh
  .claude/hooks/session-url-notice-test.sh
  harness/githooks/lib/root-directory-cases.sh
  .github/scripts/check-pr-closing-issue-cases.sh
)

c1_label="$(spelled_out 'C1 rm を直に呼ぶ EXIT の @trap@ を持つスクリプトは、偽の rm の下で一時ディレクトリを残して 130 で終わる')"
c2_label="$(spelled_out 'C2 一時ディレクトリの中のディレクトリを rm で消す EXIT の @trap@ を持つスクリプトは、偽の rm の下でも 0 で終わり、片付けの rm に数えない')"
c3_label='C3 SIGINT が sleep の正常終了と重なっても、SIGINT を待つ偽物は続きを走らずに 130 で終わる'
interrupted_labels=()
for ((n = 0; n < ${#interrupted_tables[@]}; n++)); do
  interrupted_labels+=("E$((n + 1)) 片付けの rm に SIGINT が届いても、${interrupted_tables[n]##*/} は一時ディレクトリを残さず、終了コードは届かなかったときと同じ")
done

sticky_comment_script="$repo_root/.github/scripts/upsert-sticky-comment.sh"
rust_checks_script="$repo_root/harness/githooks/lib/rust-checks.sh"
red_commits_check_script="$repo_root/.github/scripts/check-red-commits.sh"
spawn_check_script="$repo_root/harness/githooks/lib/spawn-outside-thread-driver.sh"
crate_deps_script="$repo_root/harness/githooks/lib/crate-deps.sh"
closing_issue_table="$repo_root/.github/scripts/check-pr-closing-issue-cases.sh"
duplicate_issue_table="$repo_root/.github/scripts/check-duplicate-issue-pr-cases.sh"
verification_agent_table="$here/verification-agent-cases.sh"
sticky_comment_arguments=(--marker '<!-- exit-trap-cases -->' --body-file "$work/sticky-body.md" --if-missing skip)

k1_label='K1 片付けの rm に SIGINT が届いても、upsert-sticky-comment.sh は一時ファイルを残さず、終了コードは届かなかったときと同じ'
k2_label='K2 片付けの rm に SIGINT が届いても、rust-checks.sh は一時ファイルを残さず、終了コードは届かなかったときと同じ'
k3_label='K3 Red の印の無い範囲で片付けの rm に SIGINT が届いても、check-red-commits.sh は一時ディレクトリを残さず、終了コードは届かなかったときと同じ'
k4_label='K4 片付けの rm に SIGINT が届いても、disallowed-clippy.sh は clippy の出力の一時ファイルを残さず、spawn-outside-thread-driver.sh の終了コードは届かなかったときと同じ'
k5_label='K5 片付けの git worktree remove に SIGINT が届いても、check-red-commits.sh は作業ツリーを外して一時ディレクトリを消し、終了コードは届かなかったときと同じ'
k6_label='K6 gh の途中の SIGINT で中断した upsert-sticky-comment.sh は、片付けの rm に 2 回目が届いても一時ファイルを残さず 130 で終わり、gh は SIGINT の後へ進まない'
k7_label='K7 cargo の途中の SIGINT で中断した rust-checks.sh は、片付けの rm に 2 回目が届いても一時ファイルを残さず 130 で終わり、cargo は SIGINT の後へ進まない'
k8_label='K8 作業ツリーの中の pre-push が走らせる検査の途中の SIGINT で中断した check-red-commits.sh は、片付けの rm に 2 回目が届いても作業ツリーを外して一時ディレクトリを残さず 130 で終わり、検査は SIGINT の後へ進まない'
k9_label='K9 cargo-clippy の途中の SIGINT で中断した spawn-outside-thread-driver.sh は、disallowed-clippy.sh の片付けの rm に 2 回目が届いても一時ファイルを残さず 130 で終わり、cargo-clippy は SIGINT の後へ進まない'
k10_label='K10 cargo の途中の SIGINT で中断した crate-deps.sh は、片付ける一時ファイルを作っていないので何も残さず 130 で終わり、cargo は SIGINT の後へ進まない'
k11_label='K11 片付けの rm に SIGINT が届いても、mutants の README のブロックは作業用の一時ディレクトリを残さず 0 で終わる'
k12_label='K12 cargo mutants の途中の SIGINT で中断した mutants の README のブロックは、片付けの rm に 2 回目が届いても作業用の一時ディレクトリを残さず 130 で終わり、cargo は SIGINT の後へ進まない'
k13_label='K13 jq の途中の SIGINT で中断した check-pr-closing-issue-cases.sh は、片付けの rm に 2 回目が届いても一時ファイルを残さず 130 で終わり、jq は SIGINT の後へ進まない'
k14_label='K14 jq の途中の SIGINT で中断した check-duplicate-issue-pr-cases.sh は、片付けの rm に 2 回目が届いても一時ファイルを残さず 130 で終わり、jq は SIGINT の後へ進まない'
k15_label='K15 関数の呼び出しだけに TMPDIR を差し替えている途中の SIGINT で中断した check-duplicate-issue-pr-cases.sh は、何も残さず 130 で終わり、jq は SIGINT の後へ進まない'
k16_label='K16 関数の呼び出しだけに TMPDIR を差し替えている途中の SIGINT で中断した verification-agent-cases.sh は、片付けの rm に 2 回目が届いても何も残さず 130 で終わり、jq は SIGINT の後へ進まない'
k17_label='K17 基準のテストの途中の SIGINT で中断した、main で通るテストの名前と比べる SKILL.md のブロックは、片付けの rm に 2 回目が届いても一時ディレクトリを残さず 130 で終わり、テストは SIGINT の後へ進まない'

if is_started_ignoring_interrupts; then
  report_skipped_cases 'この判定表が SIGINT を無視したまま起こされ、偽の rm とこの判定表が送る SIGINT が届かない' "$c1_label" "$c2_label" "$c3_label" \
    "${interrupted_labels[@]}" "$k1_label" "$k2_label" "$k3_label" "$k4_label" "$k5_label" "$k6_label" "$k7_label" "$k8_label" \
    "$k9_label" "$k10_label" "$k11_label" "$k12_label" "$k13_label" "$k14_label" "$k15_label" "$k16_label" \
    "$k17_label"
else
  spelled_out '@trap@ '\''rm -rf "$work"'\'' EXIT' |
    { printf '%s\n' 'work="$(mktemp -d)" || exit 1' && cat; } |
    place_program "$work/direct-rm/script.sh"
  report "終了コード=130 残り=1 片付けの rm=1" \
    "$(interrupted_cleanup_answer_of "$work/direct-rm/script.sh" "$work/direct-rm/interrupted")" "$c1_label"

  spelled_out '@trap@ '\''rm -rf "$work/sub"'\'' EXIT' |
    { printf '%s\n' 'work="$(mktemp -d)" || exit 1' 'mkdir "$work/sub" || exit 1' && cat; } |
    place_program "$work/nested-rm/script.sh"
  report "終了コード=0 残り=1 片付けの rm=0" \
    "$(interrupted_cleanup_answer_of "$work/nested-rm/script.sh" "$work/nested-rm/interrupted")" "$c2_label"

  report "終了コード=130 SIGINT の後も走った=いいえ" "$(sleep_overlapping_interrupt_answer_of "$work/c3")" "$c3_label"

  for ((n = 0; n < ${#interrupted_tables[@]}; n++)); do
    table="$repo_root/${interrupted_tables[n]}"
    control_status="$(cleanup_status_of "$table" "$work/e$((n + 1))/control")"
    report "終了コード=$control_status 残り=0 片付けの rm=1" \
      "$(interrupted_cleanup_answer_of "$table" "$work/e$((n + 1))/interrupted")" "${interrupted_labels[n]}"
  done

  printf '%s\n' 'コメントの本文' >"$work/sticky-body.md"

  answer='偽の gh を置けなかった'
  if place_program "$work/k1/bin/gh" <<<'exit 0'; then
    control_status="$(GITHUB_REPOSITORY=o/r PR_NUMBER=1 PATH="$work/k1/bin:$PATH" \
      cleanup_status_of "$sticky_comment_script" "$work/k1/control" "${sticky_comment_arguments[@]}")"
    answer="$(GITHUB_REPOSITORY=o/r PR_NUMBER=1 PATH="$work/k1/bin:$PATH" \
      interrupted_cleanup_answer_of "$sticky_comment_script" "$work/k1/interrupted" "${sticky_comment_arguments[@]}")"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1" "$answer" "$k1_label"

  answer='偽の cargo を置けなかった'
  if place_program "$work/k2/bin/cargo" <<<'exit 1'; then
    control_status="$(PATH="$work/k2/bin:$PATH" cleanup_status_of "$rust_checks_script" "$work/k2/control" fmt)"
    answer="$(PATH="$work/k2/bin:$PATH" interrupted_cleanup_answer_of "$rust_checks_script" "$work/k2/interrupted" fmt)"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1" "$answer" "$k2_label"

  answer='使い捨てのリポジトリを作れなかった'
  if place_commit_range_repo "$work/k3/repo" green; then
    control_status="$(in_commit_range_repo "$work/k3/repo" \
      cleanup_status_of "$red_commits_check_script" "$work/k3/control" HEAD~1 HEAD)"
    answer="$(in_commit_range_repo "$work/k3/repo" \
      interrupted_cleanup_answer_of "$red_commits_check_script" "$work/k3/interrupted" HEAD~1 HEAD)"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1" "$answer" "$k3_label"

  mkdir -p "$work/k4/home" "$work/k4/root/crates/domain"
  : >"$work/k4/root/crates/domain/clippy.toml"
  answer='偽の cargo-clippy を置けなかった'
  if place_program "$work/k4/cargo-home/bin/cargo-clippy" <<<'exit 1'; then
    control_status="$(CARGO_HOME="$work/k4/cargo-home" HOME="$work/k4/home" \
      cleanup_status_of "$spawn_check_script" "$work/k4/control" "$work/k4/root")"
    answer="$(CARGO_HOME="$work/k4/cargo-home" HOME="$work/k4/home" \
      interrupted_cleanup_answer_of "$spawn_check_script" "$work/k4/interrupted" "$work/k4/root")"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1" "$answer" "$k4_label"

  control_status='対照の使い捨てのリポジトリを作れなかった'
  if place_program "$work/k5/control-repo/harness/red-check.sh" <<<'exit 0' && place_red_check_repo "$work/k5/control-repo"; then
    control_status='偽の git を置けなかった'
    if control_git_prefix="$(worktree_remove_failing_git_path_prefix_of "$work/k5/control-git" 割り込まない)"; then
      control_status="$(PATH="$control_git_prefix$PATH" in_commit_range_repo "$work/k5/control-repo" \
        cleanup_status_of "$red_commits_check_script" "$work/k5/control" HEAD~1 HEAD)"
    fi
  fi
  answer='使い捨てのリポジトリを作れなかった'
  if place_program "$work/k5/interrupted-repo/harness/red-check.sh" <<<'exit 0' && place_red_check_repo "$work/k5/interrupted-repo"; then
    answer='偽の git を置けなかった'
    if interrupting_git_prefix="$(worktree_remove_failing_git_path_prefix_of "$work/k5/interrupting-git" 割り込む)"; then
      answer="$(PATH="$interrupting_git_prefix$PATH" in_commit_range_repo "$work/k5/interrupted-repo" \
        answer_with_worktree_count_of interrupted_cleanup_answer_of "$red_commits_check_script" "$work/k5/interrupted" HEAD~1 HEAD)"
    fi
  fi
  if [ ! -e "$work/k5/interrupting-git/worktree-remove-interrupted" ]; then
    answer="worktree remove に割り込めなかった($answer)"
  fi
  report "終了コード=$control_status 残り=0 片付けの rm=1 作業ツリー=1" "$answer" "$k5_label"

  answer='SIGINT を待つ偽の gh を置けなかった'
  if place_interrupt_waiting_program "$work/k6/bin/gh" "$work/k6/interrupted"; then
    answer="$(GITHUB_REPOSITORY=o/r PR_NUMBER=1 PATH="$work/k6/bin:$PATH" \
      first_interrupt_answer_of "$sticky_comment_script" "$work/k6/interrupted" "${sticky_comment_arguments[@]}")"
  fi
  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" "$answer" "$k6_label"

  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" \
    "$(first_interrupt_answer_with_waiting_program_of cargo "$rust_checks_script" "$work/k7" fmt)" "$k7_label"

  answer='SIGINT を待つ偽の検査を置けなかった'
  if place_interrupt_waiting_program "$work/k8/repo/harness/red-check.sh" "$work/k8/interrupted"; then
    answer='使い捨てのリポジトリを作れなかった'
    if place_red_check_repo "$work/k8/repo"; then
      answer="$(in_commit_range_repo "$work/k8/repo" answer_with_worktree_count_of \
        first_interrupt_answer_of "$red_commits_check_script" "$work/k8/interrupted" HEAD~1 HEAD)"
    fi
  fi
  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ 作業ツリー=1" "$answer" "$k8_label"

  mkdir -p "$work/k9/home" "$work/k9/root/crates/domain"
  : >"$work/k9/root/crates/domain/clippy.toml"
  answer='SIGINT を待つ偽の cargo-clippy を置けなかった'
  if place_interrupt_waiting_program "$work/k9/cargo-home/bin/cargo-clippy" "$work/k9/interrupted"; then
    answer="$(CARGO_HOME="$work/k9/cargo-home" HOME="$work/k9/home" \
      first_interrupt_answer_of "$spawn_check_script" "$work/k9/interrupted" "$work/k9/root")"
  fi
  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" "$answer" "$k9_label"

  answer='SIGINT を待つ偽の cargo・偽の jq・空の根を置けなかった'
  if place_interrupt_waiting_program "$work/k10/bin/cargo" "$work/k10/interrupted" &&
    place_program "$work/k10/bin/jq" <<<'exit 1' && mkdir -p "$work/k10/root"; then
    answer="$(PATH="$work/k10/bin:$PATH" \
      first_interrupt_answer_of "$crate_deps_script" "$work/k10/interrupted" "$work/k10/root")"
  fi
  report "終了コード=130 残り=0 片付けの rm=0 SIGINT の後も走った=いいえ" "$answer" "$k10_label"

  if answer="$(place_markdown_block "$work/k11" harness/mutants/README.md 'cargo mutants --in-diff' HEAD~1)"; then
    answer='偽の cargo を置けなかった'
    if place_program "$work/k11/bin/cargo" <<<'exit 0'; then
      answer="$(PATH="$work/k11/bin:$PATH" in_commit_range_repo "$work/k11/repo" \
        answer_with_diff_count_of "$work/k11/interrupted" \
        interrupted_cleanup_answer_of "$work/k11/block.sh" "$work/k11/interrupted")"
    fi
  fi
  report "終了コード=0 残り=1 片付けの rm=1 差分の残り=0" "$answer" "$k11_label"

  if answer="$(place_markdown_block "$work/k12" harness/mutants/README.md 'cargo mutants --in-diff' HEAD~1)"; then
    answer='SIGINT を待つ偽の cargo を置けなかった'
    if place_interrupt_waiting_program "$work/k12/bin/cargo" "$work/k12/interrupted"; then
      answer="$(PATH="$work/k12/bin:$PATH" in_commit_range_repo "$work/k12/repo" \
        answer_with_diff_count_of "$work/k12/interrupted" \
        first_interrupt_answer_of "$work/k12/block.sh" "$work/k12/interrupted")"
    fi
  fi
  report "終了コード=130 残り=1 片付けの rm=1 SIGINT の後も走った=いいえ 差分の残り=0" "$answer" "$k12_label"

  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" \
    "$(first_interrupt_answer_with_waiting_program_of jq "$closing_issue_table" "$work/k13")" "$k13_label"

  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" \
    "$(first_interrupt_answer_with_waiting_program_of jq "$duplicate_issue_table" "$work/k14")" "$k14_label"

  answer='SIGINT を待つ偽の jq・偽の rm を外して走らせるスクリプトを置けなかった'
  if place_interrupt_waiting_program "$work/k15/waiting" "$work/k15/interrupted" &&
    place_program "$work/k15/bin/jq" <<SH && place_program "$work/k15/script.sh" <<SH; then
[ -d "\$TMPDIR" ] && exit 0
exec $(printf '%q' "$work/k15/waiting")
SH
PATH=$(printf '%q' "$work/k15/bin:$PATH") exec bash $(printf '%q' "$duplicate_issue_table")
SH
    answer="$(first_interrupt_answer_of "$work/k15/script.sh" "$work/k15/interrupted")"
  fi
  report "終了コード=130 残り=0 片付けの rm=0 SIGINT の後も走った=いいえ" "$answer" "$k15_label"

  answer='SIGINT を待つ偽の jq を置けなかった'
  if place_interrupt_waiting_program "$work/k16/waiting" "$work/k16/interrupted" &&
    place_program "$work/k16/bin/jq" <<SH; then
case "\$TMPDIR" in
  $(printf '%q' "$work/k16/interrupted/tmp")/*/*) exec $(printf '%q' "$work/k16/waiting") ;;
esac
SH
    answer="$(PATH="$work/k16/bin:$PATH" first_interrupt_answer_of "$verification_agent_table" "$work/k16/interrupted")"
  fi
  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" "$answer" "$k16_label"

  answer='SIGINT を待つ偽の rust-checks.sh を置けなかった'
  if place_interrupt_waiting_program "$work/k17/repo/harness/githooks/lib/rust-checks.sh" "$work/k17/interrupted" &&
    answer="$(place_markdown_block "$work/k17" .claude/skills/implementation-flow/SKILL.md 'ok_tests_of()' HEAD)"; then
    answer='作業ツリーの偽の rust-checks.sh を置けなかった'
    if place_program "$work/k17/repo/harness/githooks/lib/rust-checks.sh" <<<'exit 0'; then
      answer="$(in_commit_range_repo "$work/k17/repo" first_interrupt_answer_of "$work/k17/block.sh" "$work/k17/interrupted")"
    fi
  fi
  report "終了コード=130 残り=0 片付けの rm=1 SIGINT の後も走った=いいえ" "$answer" "$k17_label"
fi

report 'test gone ... ok / 貼ったシェルは続いた 終了コード=0 残り=0' "$(test_name_comparison_answer_of "$work/b1" HEAD)" \
  'B1 main で通るテストの名前と比べる SKILL.md のブロックは、作業ツリーで通らなくなったテストの名前だけを出し、一時ディレクトリを残さない'

answer='失敗する偽の mktemp を置けなかった'
path_from_failed_mktemp="$work/b2/path-from-failed-mktemp"
if mkdir -p "$path_from_failed_mktemp" &&
  failing_mktemp_prefix="$(
    failing_program_path_prefix_in "$work/b2/bin" "$path_from_failed_mktemp" mktemp
  )"; then
  answer="$(PATH="$failing_mktemp_prefix$PATH" test_name_comparison_answer_of "$work/b2" HEAD)"
fi
still_empty=いいえ
[ -d "$path_from_failed_mktemp" ] && [ -z "$(ls -A "$path_from_failed_mktemp")" ] && still_empty=はい
report '一時ディレクトリを作れないので比べられない / 貼ったシェルは続いた 終了コード=1 残り=0 mktemp が出したディレクトリは空のまま=はい' \
  "$answer mktemp が出したディレクトリは空のまま=$still_empty" \
  'B2 main で通るテストの名前と比べる SKILL.md のブロックは、mktemp が失敗したら、比べられないと出し、残りを走らせずに止まり、貼ったシェルは閉じない'

report '基準のテストが通らないか、成功の行が無いので比べられない / 貼ったシェルは続いた 終了コード=0 残り=0' \
  "$(test_name_comparison_answer_of "$work/b3" HEAD~1)" \
  'B3 main で通るテストの名前と比べる SKILL.md のブロックは、基準のテストが走らなければ、比べられないと出す'

# 照合の表に書いた行の綴りを、置くファイルの 1 行にする。表に知らない綴りなら 1 を返す。
#
# $1 行の綴り
exit_trap_fixture_line_of() {
  case "$1" in
    fixtures) printf '%s\n' 'source "$here/cases-fixtures.sh" || exit 1' ;;
    fixtures-dot) printf '%s\n' '. "$here/cases-fixtures.sh" || exit 1' ;;
    fixtures-bare) printf '%s\n' 'source "$here/cases-fixtures.sh"' ;;
    fixtures-comment) printf '%s\n' '# source "$here/cases-fixtures.sh" || exit 1' ;;
    report-only) printf '%s\n' 'source "$here/cases-report.sh" || exit 1' ;;
    helper) spelled_out '@trap@ '\''remove_ignoring_interrupts "$work"'\'' EXIT' ;;
    helper-checked) spelled_out '@trap@ '\''remove_ignoring_interrupts "${work:?}"'\'' EXIT' ;;
    helper-braced) spelled_out '@trap@ '\''remove_ignoring_interrupts "${work}"'\'' EXIT' ;;
    helper-indented) spelled_out '  @trap@ '\''remove_ignoring_interrupts "$work"'\'' EXIT' ;;
    helper-tail-comment) spelled_out '@trap@ '\''remove_ignoring_interrupts "$work"'\'' EXIT  # 片付ける' ;;
    helper-lowercase) spelled_out '@trap@ '\''remove_ignoring_interrupts "$work"'\'' exit' ;;
    helper-zero) spelled_out '@trap@ '\''remove_ignoring_interrupts "$work"'\'' 0' ;;
    helper-dashdash) spelled_out '@trap@ -- '\''remove_ignoring_interrupts "$work"'\'' EXIT' ;;
    helper-after-cd) spelled_out 'cd "$work" && @trap@ '\''remove_ignoring_interrupts "$work"'\'' EXIT' ;;
    comment) spelled_out '# @trap@ '\''rm -rf "$work"'\'' EXIT' ;;
    ignore-int) spelled_out '@trap@ '\'''\'' INT' ;;
    direct) spelled_out '@trap@ '\''rm -rf "$work"'\'' EXIT' ;;
    cd-root) spelled_out '@trap@ '\''cd / && rm -rf "$work"'\'' EXIT' ;;
    inline-ignore) spelled_out '@trap@ '\''@trap@ "" INT; rm -rf "$work"'\'' EXIT' ;;
    function) spelled_out '@trap@ remove_work EXIT' ;;
    multiline-open) spelled_out '@trap@ '\''' ;;
    multiline-body) printf '%s\n' '  rm -rf "$work"' ;;
    multiline-close) printf '%s\n' "' EXIT" ;;
    heredoc-open) printf '%s\n' 'cat >"$work/s.sh" <<SCRIPT' ;;
    heredoc-close) printf '%s\n' 'SCRIPT' ;;
    fixtures-copied) printf '%s\n' 'cp "$here/cases-fixtures.sh" "$work/fixtures.sh"' ;;
    comment-indented) spelled_out '  # @trap@ '\''rm -rf "$work"'\'' EXIT' ;;
    continued-action) spelled_out '@trap@ '\''rm -rf "$work"'\'' \' ;;
    continued-signal) printf '%s\n' '  EXIT' ;;
    continued-bare) spelled_out '@trap@ \' ;;
    continued-rest) printf '%s\n' '  '\''rm -rf "$work"'\'' EXIT' ;;
    double-quoted-open) spelled_out '@trap@ "' ;;
    double-quoted-body) printf '%s\n' '  rm -rf -- \$work' ;;
    double-quoted-close) printf '%s\n' '" EXIT' ;;
    direct-zeros) spelled_out '@trap@ '\''rm -rf "$work"'\'' 00' ;;
    direct-variable) spelled_out '@trap@ '\''rm -rf "$work"'\'' "$sig"' ;;
    inline-ignore-indented) spelled_out '  @trap@ '\''@trap@ "" INT; rm -rf "$work"'\'' EXIT' ;;
    inline-ignore-late) spelled_out '@trap@ '\''rm -rf "$work"; @trap@ "" INT'\'' EXIT' ;;
    inline-ignore-restored) spelled_out '@trap@ '\''@trap@ "" INT; @trap@ - INT; rm -rf "$work"'\'' EXIT' ;;
    inline-ignore-other-word) spelled_out '@trap@ '\''@trap@ "" INT; remove_@trap@ "$work"'\'' EXIT' ;;
    inline-ignore-zero) spelled_out '@trap@ '\''@trap@ "" INT; rm -rf "$work"'\'' 0' ;;
    inline-ignore-tail-comment) spelled_out '@trap@ '\''@trap@ "" INT; rm -rf "$work"'\'' EXIT  # 片付ける' ;;
    function-open) printf '%s\n' 'remove_work() {' ;;
    function-close) printf '%s\n' '}' ;;
    body-ignore) spelled_out '  @trap@ '\'''\'' INT' ;;
    body-rm) printf '%s\n' '  rm -rf "$work"' ;;
    cd-root-then-rm) spelled_out '@trap@ '\''cd /; rm -rf "$work"'\'' EXIT' ;;
    inline-ignore-after-cd) spelled_out 'cd "$work" && @trap@ '\''@trap@ "" INT; rm -rf "$work"'\'' EXIT' ;;
    inline-default-int) spelled_out '@trap@ '\''@trap@ - INT; rm -rf "$work"'\'' EXIT' ;;
    inline-ignore-term) spelled_out '@trap@ '\''@trap@ "" TERM; rm -rf "$work"'\'' EXIT' ;;
    inline-ignore-background) spelled_out '@trap@ '\''@trap@ "" INT & rm -rf "$work"; :'\'' EXIT' ;;
    inline-ignore-quoted-restore) spelled_out '@trap@ '\''@trap@ "" INT; '\''\'\'''\''@trap@'\''\'\'''\'' - INT; rm -rf "$work"'\'' EXIT' ;;
    term-then-direct) spelled_out '@trap@ '\'':'\'' TERM; @trap@ '\''rm -rf "$work"'\'' EXIT' ;;
    direct-tab) spelled_out '@trap@'$'\t'\''rm -rf "$work"'\'' EXIT' ;;
    debug-reexport) spelled_out '@trap@ '\''export BASH_ENV'\'' DEBUG' ;;
    debug-reexport-indented) spelled_out '  @trap@ '\''export BASH_ENV'\'' DEBUG' ;;
    debug-reexport-tail-comment) spelled_out '@trap@ '\''export BASH_ENV'\'' DEBUG  # 印' ;;
    debug-reexport-exit) spelled_out '@trap@ '\''export BASH_ENV'\'' DEBUG EXIT' ;;
    debug-int-restore) spelled_out '@trap@ '\''@trap@ - INT'\'' DEBUG' ;;
    debug-reexport-split) spelled_out '@trap@ '\''export BASH_ENV'\''; @trap@ '\''rm -rf "$work"'\'' EXIT; @trap@ : DEBUG' ;;
    debug-reexport-trailing-space) spelled_out '@trap@ '\''export BASH_ENV'\'' DEBUG ' ;;
    debug-reexport-double-quoted) spelled_out '@trap@ "export BASH_ENV" DEBUG' ;;
    *) return 1 ;;
  esac
}

cases_before=$cases_reported
report_placed_script_cases report_unguarded_exit_traps exit_trap_fixture_line_of "$work/placed" <<'EXIT_TRAP_CASES'
ok|T1 補助の形の @trap@ を cases-fixtures.sh を読む行より後に置けば ok|a-cases.sh=fixtures,helper
NG a-cases.sh:4|T2 ${名前:?} を渡す補助の形は報告しない|a-cases.sh=fixtures,helper-checked,direct
NG a-cases.sh:4|T3 . で cases-fixtures.sh を読んだ後の補助の形は報告しない|a-cases.sh=fixtures-dot,helper,direct
NG a-cases.sh:4|T4 または exit の無い source で cases-fixtures.sh を読んだ後の補助の形は報告しない|a-cases.sh=fixtures-bare,helper,direct
NG a-cases.sh:4|T5 コメント行の @trap@ は報告しない|a-cases.sh=fixtures,comment,direct
NG a-cases.sh:4|T6 EXIT を含まない @trap@ '' INT は報告しない|a-cases.sh=fixtures,ignore-int,direct
NG a-cases.sh:3|T7 rm を直に呼ぶ @trap@ は NG|a-cases.sh=fixtures,direct
NG a-cases.sh:3|T8 cd / の後に rm を呼ぶ @trap@ は NG|a-cases.sh=fixtures,cd-root
NG a-cases.sh:3|T9 @trap@ "" INT を書き込んでから rm を呼ぶ @trap@ は NG|a-cases.sh=fixtures,inline-ignore
NG a-cases.sh:3|T10 関数の名前だけを渡す @trap@ は NG|a-cases.sh=fixtures,function
NG a-cases.sh:3|T11 EXIT の代わりに 0 を書いた補助の形は NG|a-cases.sh=fixtures,helper-zero
NG a-cases.sh:2|T12 補助の形でも cases-fixtures.sh を読む行より前なら NG|a-cases.sh=helper,fixtures
NG a-cases.sh:3|T13 cases-report.sh しか読まないスクリプトの補助の形は NG|a-cases.sh=report-only,helper
NG a-cases.sh:3|T14 cases-fixtures.sh を読む行がコメントなら、補助の形も NG|a-cases.sh=fixtures-comment,helper
NG a-cases.sh:3|T15 @trap@ -- で書いた補助の形は NG|a-cases.sh=fixtures,helper-dashdash
NG a-cases.sh:3|T16 cd の後に続けて書いた補助の形は NG|a-cases.sh=fixtures,helper-after-cd
NG a-test.sh:3|T17 テストのスクリプトの rm を直に呼ぶ @trap@ も NG|a-test.sh=fixtures,direct
NG a-cases.sh:3 lib/script.sh:2|T18 ほかのスクリプト(判定表・テストのスクリプトでない .sh)の rm を直に呼ぶ @trap@ も NG|a-cases.sh=fixtures,direct lib/script.sh=direct
NG a-cases.sh:3 a-cases.sh:4|T19 1 本に照らす行が 2 行あれば、どちらも報告する|a-cases.sh=fixtures,direct,cd-root
NG|T20 .sh が 1 本も無い根は NG|lib/script.txt=direct
NG a-cases.sh:3|T21 単引用符で複数行に分けた @trap@ は、頭の行を報告する|a-cases.sh=fixtures,multiline-open,multiline-body,multiline-close
NG a-cases.sh:3|T22 小文字の exit を書いた補助の形は NG|a-cases.sh=fixtures,helper-lowercase
NG a-cases.sh:4|T23 字下げした補助の形は報告しない|a-cases.sh=fixtures,helper-indented,direct
NG a-cases.sh:3|T24 行末にコメントが付いた補助の形は NG|a-cases.sh=fixtures,helper-tail-comment
NG a-cases.sh:4|T25 ${名前} を渡す補助の形は報告しない|a-cases.sh=fixtures,helper-braced,direct
NG a-cases.sh:4|T26 ヒアドキュメントの中の rm を直に呼ぶ @trap@ も NG|a-cases.sh=fixtures,heredoc-open,direct,heredoc-close
NG a-cases.sh:3|T27 行末の \ で次の行の EXIT へ続けた @trap@ は NG|a-cases.sh=fixtures,continued-action,continued-signal
NG a-cases.sh:3|T28 @trap@ \ で次の行へ続けた @trap@ は NG|a-cases.sh=fixtures,continued-bare,continued-rest
NG a-cases.sh:3|T29 二重引用符で複数行に分けた @trap@ は NG|a-cases.sh=fixtures,double-quoted-open,double-quoted-body,double-quoted-close
NG a-cases.sh:3|T30 EXIT の代わりに 00 を書いた @trap@ は NG|a-cases.sh=fixtures,direct-zeros
NG a-cases.sh:3|T31 シグナルを変数で渡す @trap@ は NG|a-cases.sh=fixtures,direct-variable
NG a-cases.sh:3|T32 cases-fixtures.sh を source・. でなく写すだけの行の後の補助の形は NG|a-cases.sh=fixtures-copied,helper
ok|T33 字下げしたコメント行の @trap@ は報告しない|a-cases.sh=comment-indented
NG lib/script.sh:3|T34 ほかのスクリプトの、@trap@ "" INT で始まる文字列を渡す @trap@ は報告しない|lib/script.sh=inline-ignore,direct
NG lib/script.sh:3|T35 ほかのスクリプトの、字下げした @trap@ "" INT で始まる文字列を渡す @trap@ は報告しない|lib/script.sh=inline-ignore-indented,direct
NG lib/script.sh:3|T36 ほかのスクリプトの、EXIT を含まない @trap@ '' INT は報告しない|lib/script.sh=ignore-int,direct
NG lib/script.sh:2|T37 ほかのスクリプトの、rm の後で SIGINT を無視する文字列を渡す @trap@ は NG|lib/script.sh=inline-ignore-late
NG lib/script.sh:2|T38 ほかのスクリプトの、SIGINT を無視した後に @trap@ - INT で戻す文字列を渡す @trap@ は NG|lib/script.sh=inline-ignore-restored
NG lib/script.sh:2|T39 ほかのスクリプトの、EXIT の代わりに 0 を書いた @trap@ は、SIGINT を無視する文字列でも NG|lib/script.sh=inline-ignore-zero
NG lib/script.sh:2|T40 ほかのスクリプトの、SIGINT を無視せずに cd / から始まる文字列を渡す @trap@ は NG|lib/script.sh=cd-root-then-rm
NG lib/script.sh:3|T41 ほかのスクリプトの、cd の後に続けて書いた、SIGINT を無視する文字列を渡す @trap@ は NG|lib/script.sh=inline-ignore,inline-ignore-after-cd
NG lib/script.sh:2|T42 ほかのスクリプトの、行末にコメントが付いた、SIGINT を無視する文字列を渡す @trap@ は NG|lib/script.sh=inline-ignore-tail-comment
NG lib/script.sh:2|T43 ほかのスクリプトの、関数の名前だけを渡す @trap@ は NG|lib/script.sh=function
NG lib/script.sh:6|T44 ほかのスクリプトの、本体の最初で @trap@ '' INT を呼ぶ関数でも、名前だけを渡す @trap@ は NG|lib/script.sh=function-open,body-ignore,body-rm,function-close,function
NG lib/script.sh:3|T45 ほかのスクリプトの、判定表・テストのスクリプト用の補助の形は NG|lib/script.sh=fixtures,helper
NG lib/script.sh:3|T46 ほかのスクリプトの、ヒアドキュメントの中の rm を直に呼ぶ @trap@ も NG|lib/script.sh=heredoc-open,direct,heredoc-close
NG lib/script.sh:4|T47 ほかのスクリプトの、コメント行(字下げしたものも)の @trap@ は報告しない|lib/script.sh=comment,comment-indented,direct
NG lib/script.sh:3|T48 ほかのスクリプトの、SIGINT を無視した後に、名前が @trap@ で終わる別のコマンドを呼ぶ文字列を渡す @trap@ は報告しない|lib/script.sh=inline-ignore-other-word,direct
NG lib/script.sh:2|T49 ほかのスクリプトの、最初で SIGINT を無視せずに @trap@ - INT で既定に戻す文字列を渡す @trap@ は NG|lib/script.sh=inline-default-int
NG lib/script.sh:2|T50 ほかのスクリプトの、最初で SIGINT でなく SIGTERM を無視する文字列を渡す @trap@ は NG|lib/script.sh=inline-ignore-term
NG lib/script.sh:2|T51 ほかのスクリプトの、最初の @trap@ "" INT を & でバックグラウンドに回す文字列を渡す @trap@ は NG|lib/script.sh=inline-ignore-background
NG lib/script.sh:2|T52 ほかのスクリプトの、SIGINT を無視した後に、単引用符で囲んだ @trap@ で戻す文字列を渡す @trap@ は NG|lib/script.sh=inline-ignore-quoted-restore
NG a-cases.sh:2 lib/script.sh:2|T53 EXIT 以外のシグナルの @trap@ と同じ行に続けた、rm を直に呼ぶ @trap@ は、判定表でもほかのスクリプトでも NG|a-cases.sh=term-then-direct lib/script.sh=term-then-direct
NG lib/script.sh:2|T54 語 @trap@ の後をタブで空けた、rm を直に呼ぶ @trap@ は NG|lib/script.sh=direct-tab
NG lib/cases-lib.sh:3|T55 名前に cases を含んでも -cases.sh で終わらないスクリプトは、ほかのスクリプトの規則で照らす|lib/cases-lib.sh=inline-ignore,direct
NG a-cases.sh:3 a-cases.sh:4 lib/script.sh:3|T57 行の全体が @trap@ 'export BASH_ENV' DEBUG の行は、ほかのスクリプトでは報告せず、判定表では NG|a-cases.sh=fixtures,debug-reexport,direct lib/script.sh=debug-reexport,direct
NG a-cases.sh:2 lib/script.sh:2|T58 DEBUG に @trap@ - INT を渡す @trap@ は、判定表でもほかのスクリプトでも NG|a-cases.sh=debug-int-restore lib/script.sh=debug-int-restore
NG a-cases.sh:2 lib/script.sh:2|T59 'export BASH_ENV' を DEBUG と EXIT に渡す @trap@ は、判定表でもほかのスクリプトでも NG|a-cases.sh=debug-reexport-exit lib/script.sh=debug-reexport-exit
NG a-cases.sh:2 lib/script.sh:2|T60 行末にコメントが付いた @trap@ 'export BASH_ENV' DEBUG は、判定表でもほかのスクリプトでも NG|a-cases.sh=debug-reexport-tail-comment lib/script.sh=debug-reexport-tail-comment
NG a-cases.sh:2 lib/script.sh:2|T61 字下げした @trap@ 'export BASH_ENV' DEBUG は、判定表でもほかのスクリプトでも NG|a-cases.sh=debug-reexport-indented lib/script.sh=debug-reexport-indented
NG lib/script.sh:2|T62 'export BASH_ENV' で始まり DEBUG で終わっても、間に rm を直に呼ぶ EXIT の @trap@ を挟んだ行は NG|lib/script.sh=debug-reexport-split
NG lib/script.sh:2|T63 後ろに空白が付いた @trap@ 'export BASH_ENV' DEBUG は NG|lib/script.sh=debug-reexport-trailing-space
NG lib/script.sh:2|T64 二重引用符で囲んだ @trap@ "export BASH_ENV" DEBUG は NG|lib/script.sh=debug-reexport-double-quoted
表に知らない綴りがある|T56 表に無い行の綴りを置こうとすると、置けなかったことを答えにする|a-cases.sh=unlisted-spelling,fixtures b-cases.sh=fixtures
EXIT_TRAP_CASES
report_cases_ran EXIT_TRAP_CASES "$cases_before"

report "範囲にある" \
  "$(shell_script_range_answer_of "$repo_root" .github/scripts/red-commits-cases.sh .claude/hooks/session-url-notice-test.sh)" \
  "S1 本物の根で集めた一覧に、判定表の red-commits-cases.sh とテストのスクリプトの session-url-notice-test.sh が入っている"

report "範囲にある" "$(shell_script_range_answer_of "$repo_root" .github/scripts/check-red-commits.sh harness/deps/resolve.sh)" \
  "S2 本物の根で集めた一覧に、ほかのスクリプトの check-red-commits.sh と resolve.sh が入っている"

report "範囲に無い" "$(shell_script_range_answer_of "$repo_root" .github/scripts/missing.sh harness/deps/resolve.sh)" \
  "S3 本物の根で集めた一覧に、無い missing.sh と、在る resolve.sh の両方が入っているとは答えない"

report "一覧を出せなかった" \
  "$(shell_script_range_answer_of "$work/missing-root" .github/scripts/check-red-commits.sh harness/deps/resolve.sh 2>/dev/null)" \
  "S4 無い根で集めれば、一覧を出せなかったと答える"

: >"$work/not-a-directory" || exit 1
report "置き場を作れなかった" \
  "$(first_interrupt_answer_of "$work/not-run.sh" "$work/not-a-directory/place" 2>/dev/null)" \
  "A1 first_interrupt_answer_of は、置き場の親が通常のファイルなら、走らせずにそのことを答える"

report_unguarded_exit_traps "$repo_root" R1

missing_status="0"
unguarded_table_exit_trap_lines_of "$work/missing-cases.sh" >/dev/null 2>&1 || missing_status="0 以外"
report "0 以外" "$missing_status" "D1 無いファイルを渡すと、判定表・テストのスクリプトを照らす関数が 0 以外を返す"

missing_status="0"
unguarded_other_script_exit_trap_lines_of "$work/missing.sh" >/dev/null 2>&1 || missing_status="0 以外"
report "0 以外" "$missing_status" "D2 無いファイルを渡すと、ほかのスクリプトを照らす関数が 0 以外を返す"

missing_status="0"
exit_trap_violations_of "$work/missing-cases.sh" >/dev/null 2>&1 || missing_status="0 以外"
report "0 以外" "$missing_status" "D3 判定表の名前の無いファイルを渡すと、名前で振り分ける関数が 0 以外を返す"

missing_status="0"
exit_trap_violations_of "$work/missing.sh" >/dev/null 2>&1 || missing_status="0 以外"
report "0 以外" "$missing_status" "D4 ほかのスクリプトの名前の無いファイルを渡すと、名前で振り分ける関数が 0 以外を返す"

unreadable_root="$work/unreadable"
unreadable_decision="偽の find を置けなかった"
if place_program "$work/missing-listing-bin/find" <<<"printf '%s\n' $(printf '%q' "$unreadable_root/missing.sh")"; then
  unreadable_decision="$(PATH="$work/missing-listing-bin:$PATH" reporting_verdict_of report_unguarded_exit_traps \
    "$unreadable_root" D5 2>/dev/null)"
fi
report NG "$unreadable_decision" "D5 一覧にあるファイルを読めないと、許す形でない行が無いとは読まずに NG にする"

listed_root="$work/listed"
listed_decision="置くものを置けなかった"
if place_scripts_from_line_names exit_trap_fixture_line_of "a-cases.sh=fixtures,helper" "$listed_root"; then
  listed_decision="偽の find を置けなかった"
  if listed_prefix="$(listed_then_failing_find_path_prefix_of "$work")"; then
    listed_decision="$(PATH="$listed_prefix$PATH" reporting_verdict_of report_unguarded_exit_traps "$listed_root" D6)"
  fi
fi
report NG "$listed_decision" "D6 find が一覧を出してから 0 以外で終わると、許す形の判定表だけの根でも NG にする"

past_root="$work/past-capacity"
past_decision="判定表を置けなかった"
if place_tables_past_pipe_capacity "$past_root"; then
  past_output="$(with_unwritable_here_string reporting_output_of report_unguarded_exit_traps "$past_root" D7)"
  past_decision="$(verdict_requiring_line_of "$past_output" 'の下の *.sh の一覧を読めない')"
fi
report NG "$past_decision" "D7 *.sh の一覧を渡す here-string を読めず、1 本も照らせないと NG にする"

text_root="$work/text"
text_answer="置くものか、落ちる awk を置けなかった"
if mkdir "$work/empty" &&
  place_scripts_from_line_names exit_trap_fixture_line_of "a-cases.sh=direct,cd-root b-cases.sh=fixtures c.sh=comment" "$text_root" &&
  awk_prefix="$(failing_program_path_prefix "$work" awk "$text_root/b-cases.sh")"; then
  text_answer="$(PATH="$awk_prefix$PATH" && { report_unguarded_exit_traps "$text_root" D8 && report_unguarded_exit_traps "$work/empty" D8; } 2>/dev/null | paste -sd '/' -)"
fi
text_reason='補助の形でも、EXIT 以外のシグナルの名前だけを 1 行で指定する形でもない'
text_expected="$(printf '%s\n' 'NG   D8 a-cases.sh に、EXIT の片付けを許す形で書いていない行がある' \
  "       a-cases.sh:2: $text_reason: $(exit_trap_fixture_line_of direct)" "       a-cases.sh:3: $text_reason: $(exit_trap_fixture_line_of cd-root)" \
  'NG   D8 b-cases.sh を読めない' 'ok   D8 c.sh に、EXIT の片付けを許す形で書いていない行は無い' \
  "NG   D8 $work/empty の下に *.sh が見つからない" | paste -sd '/' -)"
report "$text_expected" "$text_answer" "D8 許す形でない行のある・読めない・許す形でない行の無い *.sh と、*.sh の無い根の報告を、字のまま出す"

listed_text_root="$work/listed-text"
listed_text_answer="置くものか、一覧を出してから落ちる find を置けなかった"
if place_scripts_from_line_names exit_trap_fixture_line_of "a-cases.sh=fixtures,helper b-cases.sh=direct" "$listed_text_root" &&
  listed_prefix="$(listed_then_failing_find_path_prefix_of "$work")"; then
  listed_text_answer="$(PATH="$listed_prefix$PATH" && report_unguarded_exit_traps "$listed_text_root" D9 2>/dev/null | paste -sd '/' -)"
fi
report "NG   D9 $listed_text_root の下の *.sh を一覧にできない" "$listed_text_answer" \
  "D9 find が一覧を出してから 0 以外で終わると、一覧に出た *.sh を照らさず、「見つからない」とも言わず、根を付けた、一覧にできない行だけを出す"

exit "$cases_failed"
