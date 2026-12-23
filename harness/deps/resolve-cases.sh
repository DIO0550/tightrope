#!/usr/bin/env bash
#
# 依存を解決する入口(`resolve.sh`)の判定表。使い捨ての git リポジトリの根をカレントにして `resolve.sh update` を走らせ、
# 終了コードと、偽の cargo が呼ばれた引数を照らす。
#
# 偽の cargo は PATH の先頭に置き、呼ばれるたびに受け取った引数を空白でつないだ 1 行を `$cargo_log` へ足して 0 で終わる
# (`+nightly --version` にも 0 で答える)。根は 2 つで、`.cargo/config.toml` に `[registry]` の `global-min-publish-age` を
# 書いた根(期間のある根)と、`.cargo/config.toml` を持たない根(期間の無い根)。答えは `exit=<終了コード> cargo=<呼ばれた引数の行を
# , でつないだもの>`。
#
# ケース
# - P1: 期間の無い根で、0 を返すだけの関数 `grep` を export して受け継いでも、cargo を起こさずに 1 で終わる
# - P2: 対照。期間の無い根で、受け継がなければ cargo を起こさずに 1 で終わる
# - P3: 対照。期間のある根で、受け継がなければ偽の cargo を `+nightly --version` と `+nightly -Zmin-publish-age update` で起こす
# - P4: 対照。受け継いだ関数を消す lib が何もしない `resolve.sh` の写しは、期間の無い根で P1 と同じ関数 `grep` を受け継ぐと、
#   偽の cargo を P3 と同じ引数で起こす
#
# 使い方: bash harness/deps/resolve-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
resolve_script="$here/resolve.sh"

source "$here/../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../.claude/hooks/lib/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

cargo_log="$work/cargo.log"

place_program "$work/bin/cargo" <<'CARGO' || exit 1
printf '%s\n' "$*" >>"$CARGO_LOG"
exit 0
CARGO

# 使い捨ての git リポジトリの根を置く。
#
# $1 根
# $2 `.cargo/config.toml` に期間を書くなら `with-age`、書かないなら `without-age`
place_root() {
  mkdir -p "$1" || exit 1
  git -C "$1" init -q || exit 1
  [ "$2" = with-age ] || return 0
  place_file_under "$1" .cargo/config.toml <<<$'[registry]\nglobal-min-publish-age = "3 days"' || exit 1
}

# 根をカレントにして `resolve.sh update` を走らせ、`exit=<終了コード> cargo=<呼ばれた引数の行を , でつないだもの>` を出す。
#
# $1 根
# $2 走らせる環境に足す `<名前>=<値>`(空なら何も足さない)
resolve_summary_of() {
  local status=0
  : >"$cargo_log" || exit 1
  (cd "$1" && env ${2:+"$2"} PATH="$work/bin:$PATH" CARGO_LOG="$cargo_log" bash "$resolve_script" update) \
    >/dev/null 2>&1 || status=$?
  printf 'exit=%s cargo=%s' "$status" "$(paste -sd , - <"$cargo_log")"
}

without_age_root="$work/without-age"
with_age_root="$work/with-age"
place_root "$without_age_root" without-age
place_root "$with_age_root" with-age

report "exit=1 cargo=" "$(resolve_summary_of "$without_age_root" "$(returning_function_entry_of grep)")" \
  "P1 期間の無い根で、0 を返す関数 grep を export して受け継いでも、cargo を起こさずに 1 で終わる"
report "exit=1 cargo=" "$(resolve_summary_of "$without_age_root" '')" \
  "P2 期間の無い根で、受け継がなければ cargo を起こさずに 1 で終わる"
report "exit=0 cargo=+nightly --version,+nightly -Zmin-publish-age update" "$(resolve_summary_of "$with_age_root" '')" \
  "P3 期間のある根で、受け継がなければ偽の cargo を +nightly -Zmin-publish-age update で起こす"

idle_deps="$work/idle/harness/deps"
place_file_under "$work/idle" harness/githooks/lib/inherited-shell-state.sh <<<'reset_inherited_shell_state() { return 0; }' || exit 1
mkdir -p "$idle_deps" && cp "$resolve_script" "$idle_deps/resolve.sh" || exit 1
report "exit=0 cargo=+nightly --version,+nightly -Zmin-publish-age update" \
  "$(resolve_script="$idle_deps/resolve.sh" && resolve_summary_of "$without_age_root" "$(returning_function_entry_of grep)")" \
  "P4 対照: 受け継いだ関数を消す lib が何もしなければ、期間の無い根でも、0 を返す関数 grep を受け継ぐと偽の cargo を起こす(P1 の対照)"

exit "$cases_failed"
