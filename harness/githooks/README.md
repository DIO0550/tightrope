# harness/githooks — 実行環境に依存しない push 前検査

git ネイティブのフック置き場。`core.hooksPath` をここへ向けると、CLI・IDE・素の git の
どれから push しても同じ検査が走る。強制力の序列での位置は `AGENTS.md`「強制力の序列」の層 2。

## 何が走るか

| フック | 検査 |
| --- | --- |
| `pre-commit` | fmt（整形だけのコミットを積まないため。cargo の引数は [`lib/rust-checks.sh`](lib/rust-checks.sh) が持つ） |
| `pre-push` | fmt / clippy / doc / test（cargo の引数は [`lib/rust-checks.sh`](lib/rust-checks.sh) が持つ。例外は [`lib/disallowed-clippy.sh`](lib/disallowed-clippy.sh) を通る clippy（使う側はその冒頭）で、cargo の引数はそのファイルが持つ。clippy はどれも [`lib/isolated-clippy.sh`](lib/isolated-clippy.sh) を通して走らせる）、常時ロードのラチェット（`harness/records/count.sh --ratchet`）、ハーネス自身の判定表（`*-cases.sh` / `*-test.sh`） |

検査の一覧の原本は [`pre-push`](pre-push) 自身。ここ・スキル・CI へ写さない
（CI の `harness` ジョブは `PRE_PUSH_REQUIRE_ALL=1 PRE_PUSH_REQUIRE_ALL_CASES=1 bash harness/githooks/pre-push` をそのまま走らせる）。
例外は [`lib/toolchain-files.sh`](lib/toolchain-files.sh) で、pre-push を走らせずに cargo を起動する CI のジョブにも写す
（理由と、写したステップの並びの検査は、そちらの冒頭「置き場所」）。

道具（`cargo` / `jq` / `curl` / `rustup`）が無い区間は飛ばし、飛ばしたことを最後の行に出す（下の「結果の読み方」）。
無条件のゲートは CI（層 1）にある。

## 配線 — cargo に `prepare` が無い

npm / pnpm のリポジトリなら `package.json` の `prepare` が `install` のたびに配線できるが、
**cargo にこれに当たるフックは無い**。

**手で 1 度実行する形は採らない。** リモート実行環境は毎回クローンからやり直すうえ
DevContainer の `postCreateCommand` も走らない。そこは Claude Code のフックが読まれない環境と
同じなので、**層 2 と層 3 が同時に抜ける**。

代わりに、**配線する入口を重ねる**。どちらも [`set-hooks-path.sh`](set-hooks-path.sh) を呼ぶ。

| 入口 | 効く環境 |
| --- | --- |
| Claude Code の `SessionStart` フック（`.claude/hooks/wire-githooks.sh`） | Claude Code のセッションを開いたとき |
| DevContainer の `postCreateCommand`（`.devcontainer/devcontainer.json`） | DevContainer でコンテナを作ったとき |

`postCreateCommand` では `&&` ではなく `;` で繋ぐ。前段のセットアップが失敗しても配線だけは通したいため。

```bash
# 手元で配線する・配線されているかを確かめる
bash harness/githooks/set-hooks-path.sh
git config --get core.hooksPath   # → harness/githooks
```

## 配線の穴と、それを誰が塞ぐか

**単独で穴の無い入口は無い。** 残る穴を書き出しておく。

| 状況 | 層 2 | 層 3 | 塞ぐもの |
| --- | --- | --- | --- |
| DevContainer で開いた | 効く | 効く | — |
| Claude Code のセッション（フックが読まれる） | 効く | 効く | — |
| Claude Code のセッション（フックが読まれない） | **抜ける** | **抜ける** | **CI（層 1）** |
| 素の `git clone` + 別のクライアントから push | **抜ける** | **抜ける** | **CI（層 1）** |

**穴が残ることを承知で層 2 を置く。** 層 2 は「push の前に気づける」ための層で、
**ゲートそのものではない**。ゲートは層 1 にあり、そこは無条件に効く。

**Why not（CI で配線の有無を検査する）**: `core.hooksPath` はクローンごとのローカル設定で、
リポジトリには痕跡が残らない。CI が見られるのは push されたものだけなので、検査できない。

## 結果の読み方

**最後の行が結果を言う。** 落ちた検査があっても止めずに最後まで走らせ、最後に内訳と結果を出す
（集計は [`lib/check-tally.sh`](lib/check-tally.sh)）。

```
pre-push: 失敗した検査: cargo clippy
pre-push: 飛ばした検査: post-edit-rust のテスト
pre-push: 結果 失敗(失敗 1 / 通過 18 / 飛ばした 1)
```

| 最後の行 | 終了コード | 意味 |
| --- | --- | --- |
| `pre-push: 結果 すべて通過(…)` | 0 | すべて走って、すべて通った |
| `pre-push: 結果 飛ばした検査があるまま通過(…)` | 0 | 走ったものは通ったが、道具が無くて走らせていないものがある |
| `pre-push: 結果 失敗(…)` | 1 | 落ちた検査がある |
| 行が無い | 0 | 検査は 1 つも走っていない |

- **止めずに最後まで走らせるのは、結果を最後の 1 行で言うため。** 最初の失敗で止まる形だと、
  通ったことを「落ちた証拠が見当たらない」から推測するしかなく、途中の出力を読み落とすと読み違える
- **`PRE_PUSH_REQUIRE_ALL=1` のときは、飛ばした検査も失敗に数える。** push 前手順
  （`implementation-flow` フェーズ 7）と CI はこのモードで走らせ、「すべて確かめた」を、検査の終了コードと下の 2 項が数える行で判定する。
  引数にしないのは、git が `pre-push` へリモート名と URL を位置引数で渡すため
- **`PRE_PUSH_REQUIRE_ALL_CASES=1` のときは、判定表が前提の成り立たないケースを飛ばした検査も失敗に数える。**
  CI の `harness` ジョブだけがこのモードで走らせ、検査が 0 で終わっても飛ばしたケースの行を出した判定表を失敗に数える
  （数える行は [`lib/check-tally.sh`](lib/check-tally.sh) の `relay_rejecting_skipped_cases`）。手元の push 前手順（`PRE_PUSH_REQUIRE_ALL=1`）では
  飛ばしたケースの行を残したまま通す
- **行頭が `NG` の行（判定表）か `FAIL` で始まる行（テストのスクリプト `*-test.sh`）を出した検査は、終了コードによらず失敗に数える。**
  判定表・テストのスクリプトが食い違ったケースの行を出したまま（`EXIT` の trap や最後の文で）0 で終わっても通さない。
  `PRE_PUSH_REQUIRE_ALL`・`PRE_PUSH_REQUIRE_ALL_CASES` によらず、手元の pre-push でも数える
  （数える行は [`lib/check-tally.sh`](lib/check-tally.sh) の `relay_rejecting_failed_cases` と `relay_rejecting_failed_tests`）
- **検査を走らせる前に止まることがある。** [`pre-push`](pre-push) は最初の文で、受け継いだ関数を消し、`set -o` のオプションを既定へ戻し、
  `SHELLOPTS`・`BASHOPTS` の export を外し、`BASH_ENV`・`FUNCNEST`・`TMOUT`・`IFS` を消す。そこで環境を空にして起こした bash から既定の `set -o` の
  オプションを読めないときと、根へ移った直後に既定のシェルオプションへ戻す lib（[`lib/inherited-shell-state.sh`](lib/inherited-shell-state.sh)）を
  読み込めない・環境を空にして起こした bash から既定のシェルオプションを読めないときは、結果の行を出さずに、
  `pre-push:` で始まる理由の行を標準エラーへ出して exit 1 で止まる
- **受け継いだ環境のうち、pre-push の中からは戻せないものがある。** `SHELLOPTS` の `noexec`（何も走らせない）と `onecmd`（1 行目だけを
  読んで終わる）、pre-push 自身が 1 行目より前に読む `BASH_ENV`、root でないときに受け継いだ `xtrace`（`SHELLOPTS`）と `PS4` の組（最初の文の
  `eval` が `xtrace` を下ろすまで、`PS4` のコマンド置換が走る）、最初の文が関数を消すのに使う組み込み（`set`・`declare`・`unset`）を呼ぶ
  `builtin` と同じ名前の export した関数は、最初の文より前か最初の文の中で効く
  - **`builtin` の関数を受け継ぐと、0 を返しても 0 でない値を返しても、最初の文のループは関数を 1 つも消さずにすぐ終わり、根へ移る行と
    lib を読む行は受け継いだ関数（`git` など）で走る**。lib を読んだ後は、lib が `command` を付けて関数を消す
  - `errexit` と、readonly を付けた関数（`BASH_ENV` の中で付けたもの）を共に受け継ぐと、最初の文がその関数を消せずに exit 1 で終わり、
    `pre-push:` で始まる理由の行も結果の行も出さない（止まる側に倒れる）
  - readonly を付けた `TMOUT`（`BASH_ENV` の中で付けたもの）は消せずに pre-push の中に残り、検査の出力を流す `read` が時間切れになって、
    その検査を失敗に数える（止まる側に倒れる）
  - `noexec`・`onecmd` を受け継ぐと、最後の行が無いまま 0 で終わる（上の表の「行が無い」）

## 動作確認

```bash
PRE_PUSH_REQUIRE_ALL=1 bash harness/githooks/pre-push   # push 前の検査をすべて
bash harness/githooks/lib/check-tally-cases.sh          # 集計そのものの判定表
bash harness/githooks/lib/test-placement-cases.sh       # テストの置き場所の検査の判定表
bash harness/githooks/lib/comment-style-cases.sh        # コメントの形の検査の判定表
```
