#!/usr/bin/env bash
#
# crate の src の macro_rules の検査(`macro-rules.sh`)の判定表。
#
# ケースごとに使い捨ての木を組み直し(根は `$work/tree`。cargo は走らせない)、検査を走らせる。
# どのケースも `place_tree` が置く木(`crates/infrastructure/src/lib.rs` と、空の `crates/infrastructure/src/driver`・
# `crates/domain/src`・`crates/infrastructure/tests/fixtures`)に、中身を直に書いて組む。対照の 1 行は
# `place_control` が置く `crates/infrastructure/src/driver.rs` の 1 行目。1 ケースの判定の綴りと、それをどう照らすかは
# `cases-allowlist.sh` の `decision_of`。期待の違反の行は、このファイルに直に書く。
# 走らせ方は、ケースの `run_case` / `run_unavailable_case` の後ろに渡すコマンド(多くは根を引数に渡す
# `run_with_root`)。例外は 4 つで、D1 は根をカレントにして引数なしで呼び(`run_in_root`)、E2 は失敗する awk を、
# E3 は失敗する sort を PATH の先頭に置いて、E4 は検査のスクリプトだけを別のディレクトリへ写して呼ぶ。
# 見出し「検査できない」の下のケースは、検査できなかった理由が標準エラーに出るかまで照らす(`cases-allowlist.sh` の
# `run_unavailable_case`)。見出し「見ない形」の M1 は、見ない形と同じ木に置いた対照の 1 行だけが出る `deny`。
#
# 使い方: bash harness/githooks/lib/macro-rules-cases.sh
# 食い違ったケースがあれば exit 1(`ok` だけなら期待どおり)。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
script="$here/macro-rules.sh"

source "$here/../../../.claude/hooks/lib/cases-report.sh" || exit 1
source "$here/../../../.claude/hooks/lib/cases-fixtures.sh" || exit 1
source "$here/cases-allowlist.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT

tree="$work/tree"

# 検査が違反を報告するときの見出し。
heading='^crates の src の Rust に macro_rules があります'

infrastructure_src="$tree/crates/infrastructure/src"

# `place_control` が置く対照の、違反の行。
control_line='crates/infrastructure/src/driver.rs:1: macro_rules! m {}'

# 前のケースの木を消し、macro_rules の無い infrastructure と空の domain を置く。
place_tree() {
  rm -rf "$tree" || return 1
  mkdir -p "$infrastructure_src/driver" "$tree/crates/domain/src" "$tree/crates/infrastructure/tests/fixtures" || return 1
  printf 'pub mod adapter;\npub mod driver;\npub mod translation;\n' >"$infrastructure_src/lib.rs"
}

# 対照の macro_rules を driver.rs の 1 行目に置く。
place_control() {
  printf 'macro_rules! m {}\n' >"$infrastructure_src/driver.rs"
}

# 落とす形

place_tree || exit 1
printf '#[macro_export]\nmacro_rules! read_env {\n    ($name:expr) => {\n        std::env::var($name).is_ok()\n    };\n}\n' >"$infrastructure_src/driver.rs" || exit 1
run_case deny 'crates/infrastructure/src/driver.rs:2: macro_rules! read_env {' \
  'R1 driver.rs で #[macro_export] した macro_rules! の行を出す' run_with_root "$tree"

place_tree || exit 1
printf 'macro_rules! read_all {\n    () => {\n        std::fs::read("x")\n    };\n}\n' >"$infrastructure_src/driver/r1.rs" || exit 1
run_case deny 'crates/infrastructure/src/driver/r1.rs:1: macro_rules! read_all {' \
  'R2 driver の下のファイル(driver/r1.rs)の macro_rules! を出す' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$infrastructure_src/driver/tests" || exit 1
printf 'macro_rules! probe {\n    () => {\n        1\n    };\n}\n' >"$infrastructure_src/driver/tests.rs" || exit 1
printf 'macro_rules! probe_files {\n    () => {\n        1\n    };\n}\n' >"$infrastructure_src/driver/tests/files.rs" || exit 1
run_case deny $'crates/infrastructure/src/driver/tests.rs:1: macro_rules! probe {\ncrates/infrastructure/src/driver/tests/files.rs:1: macro_rules! probe_files {' \
  'R3 driver の下の単体テスト(driver/tests.rs と driver/tests/<観点>.rs)の macro_rules! を出す' run_with_root "$tree"

place_tree || exit 1
cat >"$infrastructure_src/translation.rs" <<'RS' || exit 1
macro_rules! define {
    ($n:ident, $b:expr) => {
        macro_rules! $n {
            () => {
                $b
            };
        }
    };
}
RS
printf 'define!(read_env, std::env::var("HOME").is_ok());\n' >"$infrastructure_src/driver.rs" || exit 1
run_case deny $'crates/infrastructure/src/translation.rs:1: macro_rules! define {\ncrates/infrastructure/src/translation.rs:3:         macro_rules! $n {' \
  'R4 translation.rs のマクロを定義するマクロを driver で呼ぶ形は、translation.rs の外側と内側の macro_rules! の 2 行を出す' run_with_root "$tree"

place_tree || exit 1
printf 'macro_rules! probe {\n    ($p:expr) => {\n        $crate::driver::here($p)\n    };\n}\n' >"$infrastructure_src/adapter.rs" || exit 1
run_case deny 'crates/infrastructure/src/adapter.rs:1: macro_rules! probe {' \
  'R5 adapter.rs で $crate::driver を展開するマクロの macro_rules! を出す' run_with_root "$tree"

place_tree || exit 1
printf '#[macro_export]\nmacro_rules! define {\n    ($n:ident, $b:expr) => {\n        macro_rules! $n {\n            () => {\n                $b\n            };\n        }\n    };\n}\n' >"$tree/crates/domain/src/lib.rs" || exit 1
run_case deny $'crates/domain/src/lib.rs:2: macro_rules! define {\ncrates/domain/src/lib.rs:4:         macro_rules! $n {' \
  'R6 infrastructure の外の crate(domain/src/lib.rs)の macro_rules! も出す' run_with_root "$tree"

place_tree || exit 1
printf 'macro_rules ! spaced {\n    () => {\n        1\n    };\n}\n' >"$infrastructure_src/driver.rs" || exit 1
run_case deny 'crates/infrastructure/src/driver.rs:1: macro_rules ! spaced {' \
  'R7 macro_rules と ! のあいだに空白を挟んだ定義を出す' run_with_root "$tree"

place_tree || exit 1
printf 'macro_rules\n! broken {\n    () => {\n        1\n    };\n}\n' >"$infrastructure_src/driver.rs" || exit 1
run_case deny 'crates/infrastructure/src/driver.rs:1: macro_rules' \
  'R8 macro_rules の後で改行し、次の行を ! で始めた定義は macro_rules の行を出す' run_with_root "$tree"

place_tree && place_control || exit 1
mkdir -p "$tree/crates/infrastructure/tests/fixtures/project/src" "$tree/crates/infrastructure/examples" || exit 1
printf 'macro_rules! probe {\n    () => {};\n}\n' >"$tree/crates/infrastructure/tests/r1.rs" || exit 1
printf 'macro_rules! sample {\n    () => {};\n}\n' >"$tree/crates/infrastructure/tests/fixtures/sample.rs" || exit 1
printf 'macro_rules! sample {\n    () => {};\n}\n' >"$tree/crates/infrastructure/tests/fixtures/project/src/lib.rs" || exit 1
printf 'macro_rules! generated {\n    () => {};\n}\n' >"$tree/crates/infrastructure/build.rs" || exit 1
printf 'macro_rules! example {\n    () => {};\n}\n' >"$tree/crates/infrastructure/examples/e1.rs" || exit 1
printf 'macro_rules! loose {\n    () => {};\n}\n' >"$tree/crates/loose.rs" || exit 1
run_case deny "$control_line" \
  'R9 crate の src の外(結合テスト・その fixtures/ の src/・build.rs・examples/・crates の直下)の macro_rules! は出さず、src の 1 行だけを出す' \
  run_with_root "$tree"

place_tree || exit 1
printf '/// 例: macro_rules! は使わない\npub const WORD: &str = "macro_rules";\n' >"$infrastructure_src/translation.rs" || exit 1
run_case deny $'crates/infrastructure/src/translation.rs:1: /// 例: macro_rules! は使わない\ncrates/infrastructure/src/translation.rs:2: pub const WORD: &str = "macro_rules";' \
  'R10 doc と文字列の中の macro_rules も出す' run_with_root "$tree"

place_tree || exit 1
mkdir -p "$tree/crates/added/src" || exit 1
printf 'macro_rules! added {\n    () => {};\n}\n' >"$tree/crates/added/src/lib.rs" || exit 1
run_case deny 'crates/added/src/lib.rs:1: macro_rules! added {' \
  'R11 実物の workspace に無い名前の crate(crates/added/src)の macro_rules! も出す' run_with_root "$tree"

place_tree && place_control || exit 1
run_case deny "$control_line" 'D1 引数なしで呼ぶと、カレントディレクトリを根として検査する' run_in_root "$tree"

# 拾わない形

place_tree && place_control || exit 1
printf 'macro_rules! m {}\n' >"$infrastructure_src/sample.rs.txt" || exit 1
printf 'macro_rules! m {}\n' >"$tree/crates/infrastructure/README.md" || exit 1
run_case deny "$control_line" 'P1 .rs 以外のファイル(.rs.txt・.md)の macro_rules は出さず、同じ木の .rs の 1 行だけを出す' run_with_root "$tree"

place_tree && place_control || exit 1
mkdir -p "$tree/src" || exit 1
printf 'macro_rules! m {}\n' >"$tree/outside.rs" || exit 1
printf 'macro_rules! m {}\n' >"$tree/src/lib.rs" || exit 1
run_case deny "$control_line" 'P2 <根>/crates の外の .rs(<根>/outside.rs・<根>/src/lib.rs)の macro_rules は出さず、crates の下の 1 行だけを出す' run_with_root "$tree"

place_tree || exit 1
printf '#[macro_use]\npub mod driver;\n' >"$infrastructure_src/lib.rs" || exit 1
run_case pass '' 'P3 macro_rules の無い木なら(#[macro_use] があっても)exit 0 で何も出さない' run_with_root "$tree"

# 見ない形

place_tree && place_control || exit 1
printf 'macro_rules! linked {}\n' >"$tree/linked.rs" || exit 1
ln -s "$tree/linked.rs" "$infrastructure_src/translation.rs" || exit 1
run_case deny "$control_line" 'M1 (見ない形)シンボリックリンクの .rs の macro_rules は出さず、同じ木の .rs の 1 行だけを出す' run_with_root "$tree"

# 検査できない

place_tree || exit 1
rm -rf "$tree/crates" || exit 1
run_unavailable_case '^macro-rules: .*crates はディレクトリではありません' 'E1 <根>/crates が無ければ検査できない' run_with_root "$tree"

place_tree && place_control || exit 1
failing_awk_prefix="$(failing_program_path_prefix "$work" awk)" || exit 1
run_unavailable_case '^macro-rules: .*走査に失敗' \
  'E2 awk が落ちれば、走査に失敗したことを出して検査できない' env PATH="$failing_awk_prefix$PATH" bash "$script" "$tree"

place_tree && place_control || exit 1
failing_sort_prefix="$(failing_program_path_prefix "$work" sort)" || exit 1
run_unavailable_case '^macro-rules: .*走査に失敗' \
  'E3 sort が落ちれば、違反の行があっても走査に失敗したことを出して検査できない' env PATH="$failing_sort_prefix$PATH" bash "$script" "$tree"

place_tree || exit 1
mkdir -p "$work/script-alone" || exit 1
# 検査のスクリプトが無ければ写さずに走らせ、このケースだけを落とす(続くケースも走らせる)。
[ ! -f "$script" ] || cp "$script" "$work/script-alone/" || exit 1
run_unavailable_case '^macro-rules: .*test-file-path\.sh を読み込めません' \
  'E4 隣の test-file-path.sh を読み込めなければ、そのことを出して検査できない' \
  bash "$work/script-alone/macro-rules.sh" "$tree"

exit "$cases_failed"
