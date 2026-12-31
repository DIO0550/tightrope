# .claude/hooks — Claude Code のフック（層 3）

`.claude/settings.json` から配線する。**どれも enforcement として数えない** —
フック自体が読まれない実行環境があり、しかもフェイルオープンかつサイレントなので、
通ったのか検査されなかったのかを区別できない。ゲートは層 2（`harness/githooks/`）と
層 1（`.github/workflows/`）にある。

移植元は dryguard（Rust の検査・カナリア・セッション URL・マージ後の促し）と
design-composer（サブエージェントの制御・発火ログ）。どちらかの記録から生まれた介入のうち、
tightrope の記録にまだ根拠が無いものは持ってきていない（`AGENTS.md`「実装を始める前に」）。

## 何が走るか

| フック | イベント | すること |
| --- | --- | --- |
| `wire-githooks.sh` | `SessionStart` | `core.hooksPath` を `harness/githooks` へ向ける（`harness/githooks/README.md`「配線 — cargo に `prepare` が無い」） |
| `session-url-notice.sh` | `SessionStart` | このセッションの URL（`https://claude.ai/code/session_<id>`）を組み立ててコンテキストに出す。ブランチが `claude/issue-<N>-...` なら Issue 番号も添える |
| `record-firings.sh` | `SessionStart` / `PostToolUse`（`Skill` / `Task` / `Agent`） | セッション見出しと、スキル・サブエージェントの発火を `${TMPDIR:-/tmp}/tightrope-firings-<session_id>.log` へ 1 行ずつ書く |
| `pre-push-check.sh` | `PreToolUse`（`Bash`） | コマンドに `git push` があれば `harness/githooks/pre-push` を走らせ、落ちたら exit 2 で止める |
| `hook-canary.sh` | `PreToolUse`（`Bash`） | コマンドが `echo hook-canary` そのものなら exit 2 で止める。このセッションでフックが発火しているかを確かめるためだけのもの |
| `block-git-during-verification-agent.sh` | `PreToolUse`（`Bash`） | 作業ツリーを書き換えるサブエージェント（`implementer` / `test-reviewer`）の実行中は、`git add` / `commit` / `push` を拒否する |
| `track-verification-agent-activity.sh` | `PreToolUse` / `PostToolUse`（`Task` / `Agent`） | 上の 2 つのサブエージェントの実行中の印を置く・消す。背景での起動は拒否する |
| `block-parent-session-edit.sh` | `PreToolUse`（`Edit` / `Write`） | 発火ログに `implementation-flow` の区切りがあれば、親セッションによるリポジトリの中の編集を拒否する（編集は `implementer` が担う） |
| `post-edit-rust.sh` | `PostToolUse`（`Edit` / `Write` / `MultiEdit`） | `.rs` を編集したら、そのクレートに `cargo fmt` をかけ、`cargo clippy` が落ちたら診断を exit 2 で返す |
| `post-merge-review.sh` | `PostToolUse`（`mcp__github__merge_pull_request` / `Bash`） | PR のマージ（MCP のマージか `gh pr merge`）を検知したら、Issue への追記と `harness-record` の記録を `additionalContext` で促す。止めない |

## 配線

[`.claude/settings.json`](../settings.json) の `hooks` から参照する。パスは `${CLAUDE_PROJECT_DIR:-.}` 基準。

`lib/` はフック本体から読む共有部品と、フックの判定を固定する判定表(`*-cases.sh`)の置き場。
`settings.json` からは参照しない。判定表はどれも `harness/githooks/pre-push` が走らせ、行頭が `NG` の行を出した
判定表は終了コードによらず失敗に数える（層 2）。CI の `harness` ジョブはそれを
`PRE_PUSH_REQUIRE_ALL=1 PRE_PUSH_REQUIRE_ALL_CASES=1` で走らせ、飛ばしたケースの行を出した判定表も失敗に数える
（層 1。数える行は `harness/githooks/lib/check-tally.sh` の `relay_rejecting_failed_cases` と `relay_rejecting_skipped_cases`）。

| ファイル | 使う側 | 内容 |
| --- | --- | --- |
| `lib/command-segments.sh` | `lib/git-push-command.sh` / `lib/gh-pr-merge-command.sh` | 引用符の中身を落とし、`&&` / `||` / `;` / `|` / `&` / 括弧 / 改行でコマンドを区切る |
| `lib/git-push-command.sh` | `pre-push-check.sh` | 区切った 1 つずつの先頭が `git push` かを見る。読み損ねた形は「push ではない」側へ倒す |
| `lib/gh-pr-merge-command.sh` | `post-merge-review.sh` | 区切った 1 つずつの先頭が `gh pr merge` か（`--auto` / `--disable-auto` は除く）を見る |
| `lib/hook-input.sh` | `record-firings.sh` / `track-verification-agent-activity.sh` / `block-git-during-verification-agent.sh` / `block-parent-session-edit.sh` | 標準入力の JSON から文字列の値を取り出す `extract`（出す）と `extracted_value_of`（変数に入れる。コマンド置換で受けると落ちる末尾の改行も残る）。jq を使わず bash の組み込みだけで読む。値の中の逃がしは JSON の規則どおりに戻し、戻せない綴りは字のまま残す（戻す綴りと残す綴りは lib の冒頭） |
| `lib/firings-log.sh` | `record-firings.sh` / `block-parent-session-edit.sh` | 発火ログのパスを組み立てる `firings_log_path <session_id>` |
| `lib/inherited-shell-settings.sh` | `record-firings.sh` / `block-git-during-verification-agent.sh` / `block-parent-session-edit.sh` / `track-verification-agent-activity.sh` / `pre-push-check.sh` / `post-merge-review.sh` / `wire-githooks.sh` / `post-edit-rust.sh` / `hook-canary.sh` / `session-url-notice.sh` | 受け継いだシェルの設定を消して既定へ戻す `reset_inherited_shell_settings`（消すもの・戻すものは lib の冒頭。「受け継いだシェルの設定を戻す」） |
| `lib/cases-report.sh` | これを source する判定表と、判定表がこれの後に source する lib（引き方は `lib/cases-report.sh` の冒頭） | 判定表が共有する、判定の読み取りと報告と照合と、照合を 1 回呼んだときの判定の取り出しと、ファイルの一覧を 1 ファイルずつ照らした結果の報告（何をするときにどの関数を呼ぶかは `lib/cases-report.sh` の冒頭） |
| `lib/cases-report-cases.sh` | `harness/githooks/pre-push` | `cases-report.sh` 自身の判定表。`cases-report.sh` を source する判定表の最後の文が `exit "$cases_failed"` かも見る |
| `lib/table-sourcing-cases.sh` | `harness/githooks/pre-push` | 判定表（`*-cases.sh`）が共有の lib（`cases-*.sh`）を読む行が 0 以外の exit で終わるかを照らし、lib の末尾を壊した写しで `chained-conditions-cases.sh` が 1 で終わるかを見る |
| `lib/cases-report-cases-cases.sh` | `harness/githooks/pre-push` | `cases-report-cases.sh` の判定表。判定表を並べた一覧がパイプの容量を何倍も超えても、写しの相手役の照合を取り違えないか、狙った判定(got=)で落ちるかと、判定表の一覧を出す `grep`・最後の文を読む `grep` が行を出してから落ちたときに、写しの最後の文の照合が ok と照らさないかと、`target/` の下の判定表を読むと落ちる `grep` でも、写しが判定表を一覧にできるかを見る |
| `lib/table-sourcing-cases-cases.sh` | `harness/githooks/pre-push` | `table-sourcing-cases.sh` の判定表。判定表を並べた一覧と `chained-conditions-cases.sh` の出力がパイプの容量を超えても、写しの照合と走らせ方の判定を取り違えないか、狙った判定(got=)で落ちるかと、判定表の一覧を出す `find`・守られている行を除く `grep` が落ちたときに、写しの照合が判定表を ok と照らさないかと、`target/` の下まで歩くと落ちる `find` でも、写しが判定表を一覧にできるかを見る |
| `lib/exit-trap-cases.sh` | `harness/githooks/pre-push` | 判定表・テストのスクリプト（`*-cases.sh` / `*-test.sh`）と、4 本（`upsert-sticky-comment.sh`・`rust-checks.sh`・`check-red-commits.sh`・`disallowed-clippy.sh`）の EXIT の trap の判定表。代表の判定表と 4 本を走らせて、片付けの途中に届いた SIGINT（4 本は片付けより前の SIGINT の後も）で一時ファイル・一時ディレクトリ（作業ツリーは `check-red-commits.sh` だけ）が残らないかを見る。`crate-deps.sh` を cargo の途中の SIGINT で止めて一時ファイルが残らないかと、判定表 2 本（`check-pr-closing-issue-cases.sh`・`check-duplicate-issue-pr-cases.sh`）を jq の途中の SIGINT で止め、片付けの途中にも SIGINT を届けて一時ファイルが残らないかと、`check-duplicate-issue-pr-cases.sh`・`verification-agent-cases.sh` を関数の呼び出しだけに TMPDIR を差し替えている途中の SIGINT で止めて何も残らないか（`verification-agent-cases.sh` は片付けの途中にも SIGINT を届ける）と、`harness/mutants/README.md` の「走らせる」のブロックを取り出して 4 本と同じ SIGINT で作業用の一時ディレクトリが残らないかも見る。`implementation-flow` の SKILL.md の、main で通るテストの名前と比べるブロックも取り出して走らせ、基準のテストの途中の SIGINT で止め、片付けの途中にも SIGINT を届けて一時ディレクトリが残らないかと、SIGINT を送らずに走らせて、通らなくなったテストの名前だけを出し、一時ディレクトリを残さないか・`mktemp` が失敗したら、比べられないと出し、残りを走らせずに止まり、貼ったシェルは閉じないか・基準のテストが走らなければ、比べられないと出すかを見る。すべての `*.sh` の EXIT の trap は字句で照らし、許す形は判定表・テストのスクリプトとそれ以外の `*.sh` で違う（許す形とケースは冒頭） |
| `lib/exit-trap-cases-cases.sh` | `harness/githooks/pre-push` | `exit-trap-cases.sh` の判定表。`exit-trap-cases.sh` を 2 回走らせる。1 回目は K7・K12 の片付けでは TMPDIR を読めなくし、K11 の片付けでは何も消さない偽の `rm` を PATH に足して走らせ、K7・K12 が残ったものを数えられないと答えて `NG` になるかと、K11 が残ったものを数えて答えるかを見る。2 回目は `sleep` と `git` の関数を定義する印の下で走らせ、K5 が `ok` になり、偽物が自分を起こし続けないかを見る（ケースは冒頭） |
| `lib/inherited-git-env-cases.sh` | `harness/githooks/pre-push` | 判定表・テストのスクリプト（`*-cases.sh` / `*-test.sh`）が受け継いだ git の環境の判定表。代表のスクリプトを `GIT_DIR` 付きで走らせて、その指すリポジトリが変わらないかを見て、それらのスクリプトが `cases-fixtures.sh` を最初の `mktemp` より前に読むかを字句で照らす（ケースは冒頭） |
| `lib/inherited-tmpdir-cases.sh` | `harness/githooks/pre-push` | 判定表・テストのスクリプトが受け継いだ `TMPDIR` の判定表。`cases-fixtures.sh` を読んだスクリプトが、使えない `TMPDIR`（使えない値は `require_usable_tmpdir` の doc）では `TMPDIR` の理由の行を出して止まり、使える `TMPDIR` は渡した綴りのまま子へ渡すかと、判定表・テストのスクリプトに `mktemp` に失敗しても止まらない行が無いか（字句で照らす）を見る（ケースは冒頭） |
| `lib/inherited-tmpdir-cases-cases.sh` | `harness/githooks/pre-push` | `inherited-tmpdir-cases.sh` の判定表。必ず落ちる `ls` を PATH に足して走らせ、`TMPDIR` の直下に残ったものを調べるケースだけが、読めなかったと答えて `NG` になるかを見る（ケースは冒頭） |
| `lib/inherited-functions-cases.sh` | `harness/githooks/pre-push` | 判定表・テストのスクリプトが受け継いだ関数の判定表。`cases-fixtures.sh` を読んだスクリプトが、受け継いだ export された関数より PATH の先頭に置いた偽のプログラムを呼ぶかを、小さなスクリプトと代表の本物 2 本（`test-file-path-cases.sh`・`skipped-case-lines-cases.sh`）で見る（ケースは冒頭） |
| `lib/inherited-bash-env-cases.sh` | `harness/githooks/pre-push` | 判定表・テストのスクリプトが受け継いだ `BASH_ENV` の判定表。readonly でない `BASH_ENV` の下では理由を出して止まるかと、readonly にした・空の・自分を unset した `BASH_ENV` の下では読み進むかを見る（ケースは冒頭） |
| `lib/hook-canary-test-cases.sh` | `harness/githooks/pre-push` | `hook-canary-test.sh` の判定表。フックの標準エラーがパイプの容量を超えても、写しの `hook-canary-test.sh` が出るべき文言・出てはいけない文言を取り違えないかを見る |
| `lib/hook-test-stdin-cases.sh` | `harness/githooks/pre-push` | `session-url-notice-test.sh`・`post-merge-review-test.sh` の判定表。フックへ JSON を書く側の出力がパイプの容量を超えても、2 本がフックの結果だけで ok / FAIL を決め、書く側が落ちたこと(SIGPIPE の 141 か EPIPE の 1)で落ちないかを見る |
| `lib/hook-test-stdin-cases-cases.sh` | `harness/githooks/pre-push` | `hook-test-stdin-cases.sh` の判定表。サブシェルの書き手の本来の出力の後ろに、パイプの容量を超える改行を足して走らせても、`hook-test-stdin-cases.sh` の答えが書き手と読み手のどちらが先に終わるかで変わらないかを見る（足す書き手の範囲は冒頭） |
| `lib/cases-fixtures.sh` | これを source する判定表・テストのスクリプト（どの形のスクリプトかは `lib/cases-fixtures.sh` の冒頭） | 判定表・テストのスクリプトが共有する、ケースの前提の置き方と照らす相手の読み方（何を持つかは `lib/cases-fixtures.sh` の冒頭）。読まれた時点で、readonly でない `BASH_ENV` の下では理由を出して止め（外すには `env -u BASH_ENV bash <パス>` の形で走らせる。止める値は `require_empty_or_readonly_bash_env` の doc）、その時点で export されている関数のうちプログラムと同じ名前のものを消し（消す・残す関数は `drop_inherited_program_functions` の doc）、読んだスクリプトを受け継いだ git の環境（`GIT_DIR` など）から切り離し、受け継いだ `TMPDIR` が一時ファイルの置き場に使えなければ理由を出して止める（使えない値は `require_usable_tmpdir` の doc）。前提が成り立たずに飛ばしたケースの行の綴りの約束は `report_skipped_cases` の doc、テストのスクリプト（`*-test.sh`）が食い違ったケースに出す行の綴りの約束は `failed_test_line_of` の doc |
| `lib/cases-fixtures-cases.sh` | `harness/githooks/pre-push` | `lib/cases-fixtures.sh` の補助の判定表（何を見るかは `lib/cases-fixtures-cases.sh` の冒頭） |
| `lib/cases-fixtures-cases-cases.sh` | `harness/githooks/pre-push` | `cases-fixtures-cases.sh` の判定表。`cp` の関数を定義する印（readonly の `BASH_ENV`）の下で 1 回走らせ、S7 が `cp` を 1 回だけ起動して 3 つ写したと照らすかと、S7 の偽の `cp` が自分を起こし続けないかを見る（ケースは冒頭） |
| `lib/verification-agent-cases.sh` | `harness/githooks/pre-push` | `track-verification-agent-activity.sh` と `block-git-during-verification-agent.sh` へ呼び出しを順に流し、起動の拒否と git 操作の拒否が期待どおりかと、印を消すときに印の外のファイルを消さないかを報告する |
| `lib/parent-session-edit-cases.sh` | `harness/githooks/pre-push` | 本物の `record-firings.sh` に発火ログを書かせてから `block-parent-session-edit.sh` へ Edit / Write を流し、親の編集の拒否と素通りが期待どおりかを報告する。file_path を JSON の逃がしの綴りで書くケースのうち、ルートの名前に特別な字が要るものは、その字を名前に含む根へ `.claude/hooks` を写し、写しのフックへ流す（組み方は冒頭） |
| `lib/hook-inherited-shell-settings-cases.sh` | `harness/githooks/pre-push` | `lib/inherited-shell-settings.sh` を読むフックのうち 6 本(どの 6 本かと、残りを何が見るかは冒頭)を、受け継いだ `SHELLOPTS`・`POSIXLY_CORRECT`・関数・`FUNCNEST`・`TMOUT`・`BASH_ENV` の下で写しで動かし、判定・終了コード・置くものが受け継がないときと同じかと、戻せないときに何もせず 0 で終わるかを報告し、`.claude/hooks` の直下のフックが頭の 6 行の形を持つかを字句で照らす（何を見るかは冒頭。「受け継いだシェルの設定を戻す」） |
| `lib/hook-inherited-shell-settings-cases-cases.sh` | `harness/githooks/pre-push` | `hook-inherited-shell-settings-cases.sh` の判定表。フックを走らせる前か後の TMPDIR の中身を読めなかったケースが、読めなかったと答えて `NG` になるかを、選んだケースでだけ落ちる `cksum` を PATH に足して走らせて見る（ケースは冒頭） |
| `lib/hook-unchanged-answers-cases.sh` | `harness/githooks/pre-push` | `hook-canary.sh`・`session-url-notice.sh` が、受け継いだ関数・`TMOUT` などの下でも、`lib/inherited-shell-settings.sh` を読めない・戻せないときも、決まった答えを返すかを見る（ケースは冒頭） |

**部品が無い・読めないと、その部品を使う経路ではフックが何もせずに exit 0 で終わりうる**
（`post-merge-review.sh` の MCP のマージは `gh-pr-merge-command.sh` を使わないので、それが無くても促す）。
`inherited-shell-settings.sh` は、それを読むフック(上の表のその行の「使う側」)がどの経路でも最初に読む。読めないときは、
答えを返す終わり方のフックは戻さずに答え、何もせずに終える終わり方のフックはどの入力でも何もせずに exit 0 で終わる
(`post-merge-review.sh` の MCP のマージも促さない。どのフックがどちらかは「受け継いだシェルの設定を戻す」)。無い・読めない部品は層 2・層 1 が落とす。
コマンドの判定の部品（`command-segments.sh` / `git-push-command.sh` / `gh-pr-merge-command.sh`）は、
`pre-push-check-test.sh` / `post-merge-review-test.sh` がそれぞれのフックと同じ部品を読むので、読めなければ 0 以外で終わる
（層 2 でこの 2 本を飛ばす条件は `harness/githooks/pre-push`）。`hook-input.sh` / `firings-log.sh` は、それを読むフックを
走らせる判定表（`verification-agent-cases.sh` / `parent-session-edit-cases.sh`）で、拒否するはずの入力が通って `NG` になる
（この 2 本は判定でフックの出力を jq で読むので jq が要り、層 2 でこの 2 本を飛ばす条件は `harness/githooks/pre-push`）。
`inherited-shell-settings.sh` は、`verification-agent-cases.sh` / `parent-session-edit-cases.sh` と
`hook-inherited-shell-settings-cases.sh`（この部品のファイルが無い・開けないときは、`NG` の行を出さずに 1 で終わる）/ `hook-inherited-shell-settings-cases-cases.sh` が `NG`、`pre-push-check-test.sh` / `post-merge-review-test.sh` が `FAIL` になり、`post-merge-review-test.sh` を走らせる `hook-test-stdin-cases.sh` と、それを走らせる `hook-test-stdin-cases-cases.sh` も `NG` になる
（どれも jq が要り、層 2 で飛ばす条件は `harness/githooks/pre-push`）。`post-edit-rust-test.sh` / `wire-githooks-test.sh` も `FAIL` に
なる（`post-edit-rust-test.sh` は cargo と jq が要り、層 2 で飛ばす条件は `harness/githooks/pre-push`。`wire-githooks-test.sh` は git
だけで走り、層 2 で飛ばさない）。`hook-unchanged-answers-cases.sh`（git だけで走る）と `hook-canary-test-cases.sh` も `NG` になる
（どちらも層 2 で飛ばさない）。`inherited-git-env-cases.sh` は、`pre-push-check-test.sh` を走らせる G3 が `NG` になる（jq が無ければ
G3 だけを自分で飛ばす）。
落とすのは部品そのもので、読めない間にフックがしなかったこと（止める・促す・記録する・向ける・診断を返す）を後から拾えるかは、
フックが発火しないときと同じ（「カバー範囲と残る穴」）。

## 受け継いだシェルの設定を戻す

**`lib/inherited-shell-settings.sh` を読むフック(上の部品の表のその行の「使う側」)は、受け継いだシェルの設定を消して既定へ戻してから
自分の `set -uo pipefail` を立てる。** 消すもの・戻すもの、行の形は lib の冒頭が持つ。`.claude/hooks` の直下のフック(`*-test.sh` を
除く)がすべて同じ 6 行で始まるかを、`lib/hook-inherited-shell-settings-cases.sh` が字句で照らす。フックによって違うのは、置き場の
変数の名前と、読んで戻す行の `||` の後ろ(終わり方)だけ。終わり方を字句で照らすのは次の 2 つのどちらかであることまでで、そのフックに
合うほうかは、lib を読めない・戻せない写しを動かす判定表・テストが照らす。

- 答えを返す終わり方(`|| :`): `hook-canary.sh` と `session-url-notice.sh`。lib を読めない・戻せないときも、戻さずに答える
  (読めないときは、戻す関数を呼ばない)。ここで終えると、発火しているのに不発と読まれる・URL が出ない
- 何もせずに終える終わり方(`|| exit 0`): ほかのフック。lib を読めない・戻せないときは何もせずに 0 で終わる

harness の側で同じことをするのは `harness/githooks/pre-push` の最初の文と
`harness/githooks/lib/inherited-shell-state.sh` で、その lib が消すもの・戻すものと使う側は lib の冒頭、pre-push で起きることは
`harness/githooks/README.md`「結果の読み方」が持つ。

フックの lib(`lib/inherited-shell-settings.sh`)の冒頭に並べたもののほか(`BASHOPTS` のシェルオプション・`BASH_COMPAT`・`GLOBIGNORE`・
ロケールなど)は戻さない。

防げないもの(読んで戻す行より前に効くものと、読んで戻す行が消せないもの)は次のとおり。

- フック自身が起動時に読む `BASH_ENV`: それが `exit` してフックを終えることと、戻さないもの(`IFS` など)を変えることは防げない。
  そこで定義した関数と、そこで代入した `FUNCNEST`・`TMOUT`・`BASH_ENV`・立てた `set -o` は読んで戻す行が戻すが、readonly を付けたもの
  (関数・`FUNCNEST`・`TMOUT`・`BASH_ENV`)は消せずに残る(`export BASH_ENV; readonly BASH_ENV` とすると、後で起こす子の bash も
  その `BASH_ENV` を読む)。readonly を付けた `IFS` は、読んで戻す行の `local` が標準エラーへ行を出し、既定でない値なら関数が消えずに残る。
  値を入れて readonly を付けた `POSIXLY_CORRECT` の下では、どのフックも `POSIXLY_CORRECT=1` の行で、答えずに 1 で終わる。0 か 1 を
  返す関数 `command` に readonly を付けたものの下では、lib を読めないときと同じになる
- `POSIXLY_CORRECT` で受け継いだ posix: 識別子でない名前の関数(環境の `BASH_FUNC_my-f%%` など)は取り込まれず `declare -F` に出ない
  ので、読んで戻す行が消せずに環境に残り、後で起こす子の bash が取り込む
- `POSIXLY_CORRECT` と、特殊組み込みと同じ名前の関数(`exit`・`unset` など)の組: bash 自身が、フックを 1 行も走らせずに 2 で終わる。
  `PreToolUse` のフックなら、どの呼び出しも止める。`SHELLOPTS=posix` で受け継いだ posix では起きない(どちらも bash 5.2 で確かめた)
- 受け継いだ noexec・onecmd: どのフックも判定まで届かずに 0 で終わる(noexec は何も走らせず、onecmd は最初の 1 文だけで終える)。
  `hook-canary.sh` も止めずに通すので、フックが発火していないときと同じ見え方になる
- 読んで戻す行より前の行が、受け継いだもので走った痕
  - xtrace・verbose: 読んで戻す行までの行を標準エラーへ出す。root でないときに受け継いだ xtrace(`SHELLOPTS`)と `PS4` の組では、読んで戻す行が
    xtrace を下ろすまで、`PS4` のコマンド置換が走る
  - allexport: 戻す前に代入した変数(置き場)が export されたまま残り、後で起こす子の環境に入る(読んだ関数は読んで戻す行が消すので
    残らない)

## 強制力の序列

序列そのものは `AGENTS.md`「強制力の序列」が持つ。**push 前検査の enforcement は git hooks と CI が担う。**
ここにある `pre-push-check.sh` / `post-edit-rust.sh` は、同じ検査を編集中に走らせる**最速フィードバック層**。
`harness-growth` が「`hook` に置く」と判断したときは、`harness/githooks/` か CI のどちらかに置き、
Claude Code 側はその共有版として足す。

### カバー範囲と残る穴

git hooks へ移せるのは **push 前に痕跡が残る検査だけ**。CI の代替が「**無し**」の行は、
発火しない環境では効かず、git のイベントに対応物が無いので移設もできない。

| 効かなくなるもの | CI の代替 |
| --- | --- |
| `pre-push-check.sh` / `post-edit-rust.sh`(即時フィードバック) | 結果は push 前の検査(git hooks)と CI が拾う。**即時性だけが失われる** |
| `block-git-during-verification-agent.sh`(セッション中の行為の禁止) | **無し**。競合はセッションの実行タイミングだけが原因で、コミット後のリポジトリには痕跡が残らない |
| `block-parent-session-edit.sh`(セッション中の行為の禁止) | **無し**。誰が編集したか(親かサブエージェントか)はコミットに残らない |
| `record-firings.sh`(発火ログ) | **無し**。セッション見出しが無いログは `harness-record` が「計測対象外」と書くので、誤ったゼロにはならない。ただし同じログを読む `block-parent-session-edit.sh` は、区切りが無ければ素通りする |
| `session-url-notice.sh`(セッション URL の提示) | **無し**。落ちても情報が 1 つ足りないだけでガードは破れない |

`record-firings.sh` は、タブか改行を含むスキル名・エージェント名の発火と、タブか改行を含む session_id の見出しを書かない
（ログの行をタブ区切りの 3 列に保つため。理由は `record-firings.sh` の冒頭）。区切りになる名前はどれもタブも改行も含まないので、
`block-parent-session-edit.sh` の判定は変わらない。

`block-parent-session-edit.sh` が発火する環境でも残る穴。

| 残る穴 | 内容 |
| --- | --- |
| 区切りがログに残らない起動 | Skill ツールを通らない起動(打ったスラッシュコマンド・手順を読んで進める回)は、スキルの起動がログに残らない。区切りが無いので親の編集を止めない |
| matcher の外の道具 | `NotebookEdit` / `MultiEdit` は matcher(`Edit\|Write`)に入っていない |
| Bash 経由の書き換え | `sed -i` やリダイレクトでの書き換えは見ない。コマンド文字列から書き換え先のパスを確定できない |
| 正規化しないパス | `..` を挟んだ絶対パスや symlink 越しのパスは、綴りがルートと前方一致しないとリポジトリの外として通る |
| ルートの部分の戻せない逃がし | file_path のルートの部分に戻せない逃がし(`lib/hook-input.sh` の冒頭)があり、字のまま残った綴りがルートの実際の綴りと違うと、前方一致しないのでリポジトリの外として通る |
| 発火ログを書けない | ディスクが一杯などで `record-firings.sh` が発火ログを書けないと、区切りが無いので親の編集を止めない |

**不発がカナリアで確定したら、「記録のみ」で終わらせず手で肩代わりする。**

| 不発したフック | 手動で確認すること |
| --- | --- |
| `block-git-during-verification-agent.sh` | サブエージェントの実行中に作られたコミットの diff を、そのエージェントが返したはずの内容とだけ照合する |
| `block-parent-session-edit.sh` | このセッションの親の Edit / Write の履歴を見直し、implementation-flow の中でリポジトリの中のファイルを編集していないか確認する |

## `pre-push-check.sh` — 層 2 との違いは発火条件だけ

**検査の本体を二重管理にしない。** 呼ぶのは `harness/githooks/pre-push` そのもので、
検査の並びを持つのはそこだけ。こちらが足すのは、**Bash のコマンドが実行される前に**、
落ちた検査の出力を Claude に返すことだけ。

**`core.hooksPath` が配線されていても走る。** 同じ push で検査が 2 回走るが、
配線済みなら飛ばす形にすると `git push --no-verify` が素通りする。

**黙って通す条件**: `jq` が無い・入力の JSON が読めない・`CLAUDE_PROJECT_DIR` が
git の作業ツリーでない・読む `lib/` の部品が無い（読めないときは壊れ方による。「配線」）・受け継いだ `set -o` を戻せない・
here-string の一時ファイルを書けずに読めなかった区切り（その区切りが `git push` でも検査しない。読めないのは、一時ファイルを
使う 5.1 より前の bash と `BASH_COMPAT=50` を付けた 5.2 以降の bash ではすべての区切り、末尾の改行を含めてパイプの容量を超える区切りではその区切りだけ）。
**タイムアウトは 600 秒**（`cargo test` がビルドから始まると長い）。

## `post-edit-rust.sh` — 最速のフィードバック

**ゲートではない。** exit 2 は診断を Claude に返すだけで、**編集は取り消されない**。

- **検査するのは、編集したファイルから上へ最も近い `Cargo.toml` のクレート。** テスト用の
  フィクスチャなど別のクレートを根で走らせると、そのファイルを fmt も clippy も見ない
- **`rustfmt <file>` ではなく `cargo fmt`**。版（edition）を `Cargo.toml` と二重に持たない
- **fmt が落ちたら clippy は走らせない。** fmt が落ちるのは構文が壊れているときで、
  clippy は同じエラーを重ねて出すだけ
- clippy は層 1 / 層 2 と同じ `harness/githooks/lib/rust-checks.sh clippy` で走らせる（引数と lock の扱いはそちらが持つ）

**黙って通す条件**: `lib/inherited-shell-settings.sh` が無い・読めない（「配線」）・受け継いだ `set -o` を戻せない・
`jq` か `cargo` が無い・`file_path` が `.rs` でない / 存在しない・上へ辿っても `Cargo.toml` が無い。**タイムアウトは 300 秒**。

## `hook-canary.sh` — 発火しているかを確かめる

push の前に `echo hook-canary` を 1 度実行する。**止められれば**このセッションでフックが
発火しており、**通ってしまえば**発火していない（PR 本文と `harness/records/` の記録に残す）。

**止めるのは害の無いコマンド 1 つだけで、ゲートではない。**

- **止めるかどうかを外部コマンドにも lib にも頼らない。** 理由は `hook-canary.sh` の冒頭
- **止めたとき、他のフックが使う `jq` / `cargo` が無ければその名前も出す。** 発火していても、
  それらが欠けていれば他のフックは黙って素通りする
- **止め方は exit 2 と stderr。** stdout に `permissionDecision` の JSON を出す形は、
  組み立てを誤ると非ブロック扱いで黙って通る
- **止めたとき、`lib/inherited-shell-settings.sh` を読めない・戻せないなら、それも文にして出す。** そのとき、何もせずに終える
  終わり方のフック(「受け継いだシェルの設定を戻す」)は黙って 0 で通る
- **`bash -p` で起こさない。** ほかのフックと同じ起こし方(`bash`)で起こすから、受け継いだ noexec などでカナリアが通ることが、
  ほかのフックも黙っている印になる。`-p` を付けると、その下でカナリアだけが止めうるので、ほかのフックが黙っていることが見えなくなりうる

**`echo hook-canary` が通っても、それだけでは不発と決まらない。** 受け継いだ noexec・onecmd や、フックを終える `BASH_ENV` の下では、
発火していても通しうる（「受け継いだシェルの設定を戻す」の防げないもの）。`lib/inherited-shell-settings.sh` を読めないときに、
受け継いだ関数・`TMOUT` の下で走ったときも同じで、通したときは lib の欠けも知らせない(stderr が Claude に返るのは 2 で終えたときだけ)。
そのとき関数 `printf` を受け継いでいれば、止めても文が出ないことがある。`.claude/settings.json` は
セッションの起動時に読まれるので、**起動した時点の** `PreToolUse` に `hook-canary.sh` が
配線されていたかを確かめる。配線より前のブランチから起動したセッションでは通って当たり前で、
そのときは「canary が無いので判定できなかった」と書く。`PreToolUse` には `pre-push-check.sh` も
配線されていて、こちらは canary を止めないので、`PreToolUse` があることだけを見て判断しない。

## `session-url-notice.sh` — URL はセッションの中からしか作れない

`AGENTS.md`「Issue に紐づいて起動したら、セッションの URL を Issue に残す」の材料。

- **ID は `CLAUDE_CODE_REMOTE_SESSION_ID`（`cse_<id>`）の接頭辞を `session_` に替えたもの。**
  stdin の `session_id` と `CLAUDE_CODE_SESSION_ID` はローカルの UUID で URL の ID とは別物
- **組み立てられないときは黙らず、組み立てられないと出す。** 黙ると不発と区別できず、
  URL を推測で書く余地が残る
- **Issue 番号はブランチ名だけから読む。** `claude/issue-<N>` の後ろが `-` か終わりのときだけ
- **終了コードは常に 0。** セッションの開始を止める理由は無い

## `post-merge-review.sh` — マージ後の振り返りへの入口

- **止めない。** `additionalContext` を返すだけで、終了コードは常に 0
- **検知するのは `mcp__github__merge_pull_request` と `gh pr merge` だけ。** 素の `git merge` は
  ベースブランチの取り込みで日常的に走るので見ない。`--auto` / `--disable-auto` 付きも見ない
- **読み損ねた形は「マージではない」側へ倒す。** マージでないコマンドをマージと読むと、
  まだ続いている PR の記録を書き始めさせてしまう
- **マージの成否は見ない。** 文言を「マージが成功していれば」に留める

## 終了コードまで見る

層 1（CI の `harness` ジョブの `run:` は `pre-push` そのものを走らせる）も層 2（`pre-push`）も検査を `run_check` に
通すので、**判定は終了コードと、行頭が `NG` か `FAIL` の行**（`PRE_PUSH_REQUIRE_ALL_CASES=1` なら飛ばしたケースの行も）で決まり、
ほかの出力は読まない。判定表・検査を手で確かめるときは標準出力の文字列だけで済ませず、`; echo "exit=$?"` を付ける。

**PreToolUse の deny だけは例外で、判定は出力に出る。** `permissionDecision` の JSON を返して
`exit 0` で終わるので、終了コードでは deny と pass が区別できない（判定表は `hook_verdict_by_permission` /
`verdict_by_permission_of` で、フックの出力を変数に取り込まずに jq で読む。jq が読めない出力と、生の NUL のバイトを
含む出力は deny とも pass とも読まず broken。jq は JSON の文法の外の形も受け入れるので、それを含む出力も deny と
読みうる。受け入れる形は `verdict_by_permission_of` の doc）。

## 拒否の JSON をヒアドキュメントで出さない

`block-parent-session-edit.sh` と `track-verification-agent-activity.sh` は、拒否の JSON を変数に入れて `printf` で出す。
小さなヒアドキュメントも一時ファイルに書く bash(`BASH_COMPAT=50` を付けた bash 5.2 以降)は、一時ファイルを書けないと
(ディスクが一杯・ファイルの大きさの上限など)拒否の JSON を出さずに次の `exit 0` へ進み、拒否が消える。

落ちる検査があるのは、2 本をヒアドキュメントへ戻すこと(`lib/parent-session-edit-cases.sh` と
`lib/verification-agent-cases.sh` が、一時ファイルを書けなくして `BASH_COMPAT=50` を付けた bash で確かめる)。
その bash で 1 行のヒアドキュメントが落ちる、が成り立たない bash では、確かめる 2 件は `skip` になる。

## `*-test.sh` が出力に文言を探す形

直下の `*-test.sh` は、フックの出力に文言があるかを、文言を引用符で囲んだ `[[ $output == *"$message"* ]]` で探す
（引用符の中の `*` や `[` も文字どおりに比べる）。

- **パイプの先の `grep -q` に渡さない。** 出力が大きいと一致を不一致と読む（仕組みは `lib/cases-report.sh` の冒頭）。
  出るべき文言が出ているのに FAIL になり、出てはいけない文言が出ているのに ok になる
- **here-string で `grep` に渡さない。** here-string を一時ファイルに書けないと、grep は走らずに不一致と同じ 1 で終わる。
  出てはいけない文言を見る枝はその 1 を「見つからなかった」= ok と読むので、`lib/cases-report.sh` の冒頭が
  here-string を使う前提の「pass・成功の側へ倒れる読み方にしない」が、この枝では成り立たない。`[[ ]]` は一時ファイルを使わない
- 出るべき文言が空なら `*""*` がいつも一致するので、何も見ない。出てはいけない文言は、空を除いてから探す

落ちる検査があるのは、`hook-canary-test.sh` の 2 行（出るべき文言・出てはいけない文言を見る枝）をパイプの先の
`grep -q` へ戻すことと、here-string で `grep` に渡す形にすること（`lib/hook-canary-test-cases.sh` が、パイプの容量を
超える出力と、その出力を here-string の一時ファイルに書けない状態で確かめる）。引用符を外す（`*$message*`）ことは、
上の決まりにあるだけで落ちる検査は無い。残りの
`post-edit-rust-test.sh`・`post-merge-review-test.sh`・`pre-push-check-test.sh`・`session-url-notice-test.sh` の行にも
検査は無い。

## `*-test.sh` がフックへ標準入力を渡す形

直下の `*-test.sh` は、**フックが標準入力を読む前に終わりうるなら、フックへパイプで渡さない。** 読まないフックへは
`</dev/null`、読む経路もあるフックへは here-string(`<<<"$input"`)で渡す。パイプで渡すと、フックが読まずに終わったときに
書いている側が落ちうる(必ず落ちるのは、書き手がパイプの容量を超えて書くとき)。落ちると `set -o pipefail` の下で
フックの結果によらず FAIL になる。SIGPIPE が既定なら書き手は SIGPIPE で落ちて「終了コードが 0 ではなく 141」、SIGPIPE が
無視された状態で起動した環境(GitHub Actions のランナー)では SIGPIPE で死なずに EPIPE の書き込みエラーで 1 を返して
「終了コードが 0 ではなく 1」になる(bash は起動時に無視されていたシグナルを trap で戻せない)。

- `session-url-notice-test.sh`・`wire-githooks-test.sh` はフックが標準入力を一度も読まないので `</dev/null`、
  `post-merge-review-test.sh` はフックが jq が無ければ読む前に終わるので here-string。`post-edit-rust-test.sh` も、フックが
  jq か cargo が無ければ読む前に終わり、`lib/inherited-shell-settings.sh` を読めない・戻せない写しと、すべての bash を終える `BASH_ENV`
  の下では読まずに終わるので here-string
- 残りの 2 本はパイプのまま。`hook-canary-test.sh` はフックが `read -d ''` で必ず読み切る。`pre-push-check-test.sh` の
  フックは jq が無ければ読む前に終わるが、入力を jq で組み、`harness/githooks/pre-push` はそれを jq の要る区間で走らせる
- here-string の仕組みは `lib/cases-report.sh` の冒頭と、上の節の「here-string で `grep` に渡さない」が持つ。違うのは
  一時ファイルに書けなかったときの倒れ方だけで、フックへ渡す側はフックが走らずに 1 で終わり「終了コードが 0 ではなく 1」の
  FAIL へ倒れる(`grep` に渡す側は不一致と読んで ok へ倒れうる)

落ちる検査があるのは、`session-url-notice-test.sh`・`post-merge-review-test.sh` のフックへ渡す 3 行がパイプへ戻ること
(`lib/hook-test-stdin-cases.sh` が、上書きした `printf`・`echo` で書き手の出力をパイプの容量より大きくして確かめる。
どの書き手に埋め草を足すかの条件は、そのファイルの冒頭が持つ)。どの形まで落ちるかは 2 本で違う。

- `post-merge-review-test.sh` は、入力を組む `mcp_input` の `printf` にも埋め草が付き(フックの出力を `jq` へ渡す
  `printf '%s' "$output"` にも付くが、`jq` が読み切るので落ちない)、フックへ渡す入力そのものがパイプの容量を超える。
  このため `printf`・`echo`・`command printf`・`cat <<<"$input"` のどれでパイプへ戻しても書き手が落ちて 141(SIGPIPE が
  無視された環境では 1)で落ち、
  `/usr/bin/printf '%s' "$input" |` は引数が長すぎて起動できず 126 で落ちる(SIGPIPE とは別の理由)
- `session-url-notice-test.sh` は入力が 2 バイトの `{}` なので、落ちるのは上書きを通る `printf '{}' |`・`echo '{}' |` へ
  戻したときだけ。`cat <<<… |`・`command printf`・`/usr/bin/printf` へ戻しても検査しない側へ倒れる
- lib の関数の中の書き手には埋め草が付かないので、フックへ渡す書き手を lib の関数へ移すと検査しない側へ倒れる。
  残りの 4 本も検査しない（`wire-githooks-test.sh` の `</dev/null` をパイプへ戻すことにも検査は無い）

## 動作確認

```bash
# jq が要るものは、`harness/githooks/pre-push` で jq が無ければ飛ばす区間にあるもの
# フック本体のテスト(dryguard から移したもの)
bash .claude/hooks/pre-push-check-test.sh
bash .claude/hooks/post-edit-rust-test.sh
bash .claude/hooks/hook-canary-test.sh
bash .claude/hooks/session-url-notice-test.sh
bash .claude/hooks/wire-githooks-test.sh
bash .claude/hooks/post-merge-review-test.sh

# 判定表(design-composer から移したもの。`ok` だけなら期待どおり)
bash .claude/hooks/lib/verification-agent-cases.sh
bash .claude/hooks/lib/parent-session-edit-cases.sh
bash .claude/hooks/lib/hook-inherited-shell-settings-cases.sh
bash .claude/hooks/lib/hook-inherited-shell-settings-cases-cases.sh
bash .claude/hooks/lib/hook-unchanged-answers-cases.sh
bash .claude/hooks/lib/cases-report-cases.sh
bash .claude/hooks/lib/cases-fixtures-cases.sh
bash .claude/hooks/lib/cases-fixtures-cases-cases.sh
bash .claude/hooks/lib/table-sourcing-cases.sh
bash .claude/hooks/lib/cases-report-cases-cases.sh
bash .claude/hooks/lib/table-sourcing-cases-cases.sh
bash .claude/hooks/lib/exit-trap-cases.sh
bash .claude/hooks/lib/exit-trap-cases-cases.sh
bash .claude/hooks/lib/inherited-git-env-cases.sh
bash .claude/hooks/lib/inherited-tmpdir-cases.sh
bash .claude/hooks/lib/inherited-tmpdir-cases-cases.sh
bash .claude/hooks/lib/inherited-functions-cases.sh
bash .claude/hooks/lib/inherited-bash-env-cases.sh
bash .claude/hooks/lib/hook-canary-test-cases.sh
bash .claude/hooks/lib/hook-test-stdin-cases.sh
bash .claude/hooks/lib/hook-test-stdin-cases-cases.sh

# 発火ログが書き出されること(見出し + skill の 2 行)
d="$(mktemp -d)"
printf '{"session_id":"probe","hook_event_name":"SessionStart"}' | TMPDIR="$d" bash .claude/hooks/record-firings.sh
printf '{"session_id":"probe","hook_event_name":"PostToolUse","tool_name":"Skill","tool_input":{"skill":"implementation-flow"}}' | TMPDIR="$d" bash .claude/hooks/record-firings.sh
cat "$d"/tightrope-firings-probe.log
```

どれも `harness/githooks/pre-push` に入っており、CI の `harness` ジョブでも走る。
