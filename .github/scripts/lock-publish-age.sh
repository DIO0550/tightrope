#!/usr/bin/env bash
#
# PR の範囲(`<base>..<head>`)で Cargo.lock に足した crates.io の版が、足したコミットの時点で公開から
# `.cargo/config.toml` の `global-min-publish-age` の期間を経ていたかを確かめる。git は呼んだ側のカレントの
# リポジトリへ打つ。判定表は `.github/scripts/lock-publish-age-cases.sh`、残る穴は
# `harness/deps/README.md`「lock の公開からの期間（PR での事後の検知）」。
#
# 使い方:
#   bash .github/scripts/lock-publish-age.sh <base> <head>
#
#   CI(.github/workflows/lock-publish-age.yml)は PR を main へマージしたコミットを取り出し、<base> に HEAD^1(main の
#   先端)、<head> に HEAD(マージ結果)を渡す。PR の先端を <head> にすると、PR が main を取り込んだ後に main が消した版が
#   PR の先端の lock に残り、取り込みのマージで足した版として確かめてしまう。マージ結果を <head> にすると、範囲に
#   マージコミット自身も入り、PR で足した版をマージでも足したと数えるが、時刻は PR のコミットの早いほうを使う
#
# 確かめる版と、その時点:
#   - 範囲の各コミットについて、そのコミットと 1 つ目の親の Cargo.lock の [[package]] を比べ、増えた
#     (name, version, source) を「そのコミットで足した版」とする。同じ版を足したコミットが複数あれば、committer の
#     時刻がいちばん早いものを使う
#   - Cargo.lock は、Cargo が書き出す形の行(`packages_of`)だけでできているときだけ読む。ほかの行が 1 行でもあれば、
#     [[package]] を読めないとして止める
#   - 範囲で変えていなくても、head の Cargo.lock が通常のファイルでなければ(シンボリックリンクなど)止める
#   - 確かめるのは、範囲で足し、base の Cargo.lock に無い版だけ
#   - そのうち 1 つでも source が、Cargo の書き出す crates.io の綴り(`crates_io_source`)・git・path のどれでもなければ、範囲の
#     後のコミットで消した版・書き換えた版でも止める
#   - 期間を見るのは、source が crates.io で head の Cargo.lock にある版だけ。git と path の版は飛ばす
#   - 足したコミットの committer の時刻が、公開の時刻に期間を足した時刻より前なら、期間を経ていない
#
# 出力(標準出力):
#   - 期間を経ていない版ごとに `lock-publish-age: <name> <version> は <pubtime> の公開で、足したコミット <hash>（<時刻>）の時点で <日数> 日経っていない`
#     (<hash> は完全なハッシュ、<時刻> は committer の時刻を UTC にした `YYYY-MM-DDTHH:MM:SSZ`、<日数> は設定の期間)。
#     exit 2 のときも、止まる前に期間を経ていないと分かった版の行は出うる
#   - 最後の行に `lock-publish-age: <base の先頭 12 桁>..<head の先頭 12 桁> の <N> コミットを見て、足した版 <M> 件を確かめた`
#     (exit 0 / 1 のときだけ。exit 2 のときは出さない)
#
# 終了コード:
#   0 = 確かめた版がすべて期間を経ていた(確かめた版が 0 件でも 0)
#   1 = 期間を経ていない版がある
#   2 = 引数が 2 つでない・引数をコミットへ解決できない・浅いクローン・浅いクローンかを git から読めない・
#       git から範囲やコミットを読めない・ルート以外の Cargo.lock を変えた・Cargo.lock の [[package]] を読めない・
#       コミットの committer の時刻を読めない・[[package]] の一覧を比べられない・足した版を足した時刻の順に
#       並べられない・確かめる版を絞れない・確かめる版の source が crates.io の綴り・git・path のどれでもない・
#       crate の名前が crates.io の文字種でない・設定 / index / 版のどれかが読めない・既定のシェルオプションへ戻せない・
#       コミットで足した [[package]] の一覧 / 確かめる版の一覧 / 確かめる crates.io の版の一覧を 1 行も読めない(空の一覧も
#       空の 1 行として読む)。どれも理由を標準エラーに出す(経ていたかを決められないので、通さない側に倒す)。
#       Cargo.lock の [[package]] を読めない理由の前には、分かれば、読めない所(Cargo が書き出す形でない行の番号・name か
#       version を読めない [[package]] の見出しの行の番号・通常のファイルでないこと)も出す。読めない行の中身は出さない
#   127 = 読み込む lib を読み込めない
#
# 環境変数(判定表が偽の index と設定へ差し替えるためのもの):
#   LOCK_PUBLISH_AGE_INDEX_URL  sparse index の根。既定は https://index.crates.io。curl が読める file:// も渡せる
#   LOCK_PUBLISH_AGE_CONFIG     期間を読む設定ファイル。既定はこのリポジトリの .cargo/config.toml

scripts_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 127
command . "$scripts_dir/../../harness/githooks/lib/inherited-shell-state.sh" || exit 127
reset_inherited_shell_state lock-publish-age || exit 2
set -uo pipefail
. "$scripts_dir/lib/usage.sh" || exit 127
. "$scripts_dir/lib/commit-range.sh" || exit 127
. "$scripts_dir/../../harness/deps/lib/publish-age.sh" || exit 127

index_url="${LOCK_PUBLISH_AGE_INDEX_URL:-https://index.crates.io}"
config="${LOCK_PUBLISH_AGE_CONFIG:-$scripts_dir/../../.cargo/config.toml}"
crates_io_source='registry+https://github.com/rust-lang/crates.io-index'
# 出力と理由の行の接頭辞。lib/commit-range.sh が出す理由の接頭辞(このファイルの名前から .sh を除いたもの)と同じ。
prefix=lock-publish-age
# 記録の欄の区切り。タブは read が空の欄(path の版の source)を詰めてしまうので、空白でない文字を使う。
sep=$'\x1f'

# 経ていたかを決められない理由を出して、exit 2 で終わる。
#
# $1 理由
undecidable() {
  echo "$prefix: $1" >&2
  exit 2
}

[ $# -eq 2 ] || usage
stop_if_shallow_clone 足した版
base="$(commit_of '<base>' "$1")" || exit 2
head="$(commit_of '<head>' "$2")" || exit 2

min_days="$(min_publish_days_of "$prefix" "$config")" || exit 2

# Cargo.lock の [[package]] を読めないコミットを理由に出して、exit 2 で終わる。
#
# $1 コミット
undecidable_for_unreadable_lock() {
  undecidable "$1 の Cargo.lock の [[package]] を読めない"
}

# コミットの木の Cargo.lock の行(`git ls-tree` の `<mode> <種類> <blob><タブ>Cargo.lock`)を出す。ルートに Cargo.lock が
# 無ければ何も出さない。
#
# $1 コミット
# 終了コード: git から読めないなら 0 以外
lock_entry_of() {
  git ls-tree --full-tree "$1" -- Cargo.lock
}

# コミットの木の Cargo.lock の行を、通常のファイルを指すときだけ出す。ルートに Cargo.lock が無ければ何も出さない。
#
# $1 コミット
# 終了コード: 通常のファイルでない(シンボリックリンクなど)なら、そのことを標準エラーに出して 1。git から読めないときも 1
regular_lock_entry_of() {
  local entry
  entry="$(lock_entry_of "$1")" || return 1
  case "$entry" in
    "" | 100*) printf '%s' "$entry" ;;
    *)
      echo "$prefix: $1 の Cargo.lock が通常のファイルでない" >&2
      return 1
      ;;
  esac
}

# そのコミットのルートの Cargo.lock の [[package]] を、`<name><区切り><version><区切り><source>` の行でバイト順に
# 重複なく出す。path の版は source が空になる。Cargo.lock が無ければ何も出さない。`[[patch.unused]]` の版は出さない
# (使われない patch で、ビルドに入らない)。
#
# $1 コミット
# 終了コード: Cargo が version 2 以降の lock に書き出す形でない行がある・name か version を読めない [[package]] がある・
#   Cargo.lock が通常のファイルでない(シンボリックリンクなど)・Cargo.lock を取り出せないなら 0 以外。前の 2 つは、
#   先に見つけた 1 つの行の番号([[package]] は見出しの行)を標準エラーに出す
# Why(知らない形の行を飛ばさずに止める): TOML は同じ [[package]] を何通りにも書けて、Cargo は受け付ける。知らない書き方を
#   飛ばすと、その版を数えないまま通す。
# Why(name・version・source の値に `\` があれば形でない行とする): Cargo は escape を解いて読むので、書いてあるままの値で
#   比べると別の版になる。
# Why(行の中身を出さない): PR の作者が書く文字列が CI のログに入る。
# Why not(version 1 の `[root]`・`[metadata]` も受け付ける): Cargo は `[root]` も [[package]] と同じく版として読むので、飛ばせない。
#   `[metadata]` は、Cargo が version 2 以降の lock に自分から足すことは無く、手で足したものを残すだけ。
packages_of() {
  local entry lock
  entry="$(regular_lock_entry_of "$1")" || return 1
  [ -n "$entry" ] || return 0
  lock="$(git show "$1:Cargo.lock")" || return 1
  awk -v sep="$sep" -v lock_name="$prefix: $1 の Cargo.lock" '
    function stop_at(line, flaw) {
      print lock_name " の " line " " flaw > "/dev/stderr"
      stopped = 1
      exit 3
    }
    function flush() {
      if (!in_package) return
      lacks_name_or_version = (name == "" || version == "")
      if (lacks_name_or_version) stop_at(heading_line, "行目の [[package]] の name か version を読めない")
      print name sep version sep source
    }
    function start_table(is_package) {
      flush()
      in_package = is_package
      heading_line = NR
      name = ""; version = ""; source = ""
    }
    $0 == "[[package]]" { start_table(1); next }
    $0 == "[[patch.unused]]" { start_table(0); next }
    /^(name|version|source) = "[^"\\]*"$/ {
      key = $0; sub(/ = .*$/, "", key)
      value = $0; sub(/^[a-z]+ = "/, "", value); sub(/"$/, "", value)
      if (key == "name") name = value
      else if (key == "version") version = value
      else source = value
      next
    }
    /^(checksum|replace) = "[^"]*"$/ { next }
    $0 == "dependencies = [" { next }
    /^ "[^"]*",$/ { next }
    $0 == "]" { next }
    /^version = [0-9]+$/ { next }
    /^#/ { next }
    $0 == "" { next }
    { stop_at(NR, "行目が Cargo の書き出す形でない") }
    END {
      if (stopped) exit 3
      flush()
    }
  ' <<<"$lock" | LC_ALL=C sort -u
}

# 2 つの [[package]] の一覧(`packages_of` の出力)を比べ、後の一覧にだけある行を出す。空行が混ざりうるので、
# 読む側が飛ばす。
#
# $1 前の [[package]] の一覧
# $2 後の [[package]] の一覧
packages_only_in_latter_of() {
  LC_ALL=C comm -13 <(printf '%s\n' "$1") <(printf '%s\n' "$2")
}

# NUL で区切ったパスの一覧(標準入力)から、ルート以外にある Cargo.lock の数を出す。
nested_lock_count_of() {
  local path count=0
  while IFS= read -r -d '' path; do
    case "$path" in
      */Cargo.lock) count=$((count + 1)) ;;
    esac
  done
  echo "$count"
}

# エポック秒を UTC の `YYYY-MM-DDTHH:MM:SSZ` で出す。
#
# $1 エポック秒
utc_time_of() {
  jq -rn --argjson at "$1" '$at | todate'
}

commits="$(git rev-list --reverse "$base..$head" --)" || undecidable "$base..$head のコミットを辿れない"
commit_count=0
# 範囲で足した版の、足したコミットごとの記録。1 行に `<name>`・`<version>`・`<source>`・`<committer の時刻>`・`<コミット>` を区切りでつなぐ。
additions=""
for commit in $commits; do
  commit_count=$((commit_count + 1))

  # Why(-z): 無いと git は非 ASCII や `"` を含むパスを引用符で囲み、末尾が `Cargo.lock` でなくなって取りこぼす。
  nested_locks="$(git diff-tree -z -r --root -m --no-commit-id --name-only "$commit" | nested_lock_count_of)" ||
    undecidable "$commit で変えたファイルを読めない"
  [ "$nested_locks" -eq 0 ] ||
    undecidable "$commit がルート以外の Cargo.lock を変えている(ルートの Cargo.lock だけを確かめるので止める)"

  # Why not(`git rev-list -- Cargo.lock` で lock を変えたコミットだけを拾う): 既定の履歴の簡略化で、マージの lock が
  # 2 つ目の親と同じときに 1 つ目の親の側を辿らず、先に足したコミットを取りこぼして遅い時刻で見る。
  parent="$(git rev-parse -q --verify "$commit^1")" || parent=""
  # Why(blob だけでなく、コミットの木の Cargo.lock の行の全体を比べる): 同じ blob のまま、通常のファイルから
  # シンボリックリンクに変えられる。
  lock_entry="$(lock_entry_of "$commit")" || undecidable_for_unreadable_lock "$commit"
  parent_lock_entry=""
  if [ -n "$parent" ]; then
    parent_lock_entry="$(lock_entry_of "$parent")" || undecidable_for_unreadable_lock "$parent"
  fi
  [ "$lock_entry" = "$parent_lock_entry" ] && continue

  packages="$(packages_of "$commit")" || undecidable_for_unreadable_lock "$commit"
  parent_packages=""
  if [ -n "$parent" ]; then
    parent_packages="$(packages_of "$parent")" || undecidable_for_unreadable_lock "$parent"
  fi
  # Why(committer の時刻): author の時刻は `--amend` や squash で古い値が残り、後から正しく足した版を落とす。
  committed_at="$(git show -s --format=%ct "$commit")" || undecidable "$commit の committer の時刻を読めない"
  added_packages="$(packages_only_in_latter_of "$parent_packages" "$packages")" ||
    undecidable "$commit で足した [[package]] を比べられない"
  read_added_package=no
  while IFS= read -r package; do
    read_added_package=yes
    [ -n "$package" ] || continue
    additions+="$package$sep$committed_at$sep$commit"$'\n'
  done <<<"$added_packages"
  [ "$read_added_package" = yes ] || undecidable "$commit で足した [[package]] の一覧を 1 行も読めない"
done

# Why(変わっていなくても head の種類を見る): base から Cargo.lock がシンボリックリンクなら、リンク先だけを変えても
# コミットの木の Cargo.lock の行は変わらない。
# Why not(中身まで読む): main の Cargo.lock を読めないとき、Cargo.lock を変えない PR も止まる。
regular_lock_entry_of "$head" >/dev/null || undecidable_for_unreadable_lock "$head"

to_check=""
packages_only_in_head=""
if [ -n "$additions" ]; then
  earliest_additions="$(printf '%s' "$additions" | LC_ALL=C sort -t "$sep" -k1,1 -k2,2 -k3,3 -k4,4n |
    awk -F "$sep" '!seen[$1 FS $2 FS $3]++')" || undecidable "足した版を、足した時刻の早い順に並べられない"
  head_packages="$(packages_of "$head")" || undecidable_for_unreadable_lock "$head"
  base_packages="$(packages_of "$base")" || undecidable_for_unreadable_lock "$base"
  packages_only_in_head="$(packages_only_in_latter_of "$base_packages" "$head_packages")" ||
    undecidable "$base と $head の Cargo.lock の [[package]] を比べられない"
  to_check="$(awk -F "$sep" 'NR == FNR { in_base[$0]; next } !(($1 FS $2 FS $3) in in_base)' \
    <(printf '%s\n' "$base_packages") <(printf '%s\n' "$earliest_additions"))" ||
    undecidable "確かめる版を絞れない"
fi

# head にある crates.io の版だけを残す。git と path の版は公開の時刻を持たないので飛ばす。
# Why(head に無い版の source も見る): Cargo は、ホスト名を大文字にした・末尾に `/` を足したような別の綴りの source も同じ crates.io と
# 読む。期間内にその綴りで足し、後のコミットで直した版は、head だけを見ると後のコミットで足したことになる。
# Why not(別の綴りを crates.io の綴りに直して比べる): Cargo の直し方の写しを持つことになり、写し漏らした綴りの版を通す。
# Why not(`packages_of` で止める): main の Cargo.lock に別の registry の版があると、Cargo.lock を変える PR がどれも止まる。
crates_io_additions=""
read_package_to_check=no
while IFS="$sep" read -r name version source added_at commit; do
  read_package_to_check=yes
  [ -n "$name" ] || continue
  case "$source" in
    "$crates_io_source")
      package_line=$'\n'"$name$sep$version$sep$source"$'\n'
      [[ $'\n'"$packages_only_in_head"$'\n' == *"$package_line"* ]] || continue
      crates_io_additions+="$name$sep$version$sep$added_at$sep$commit"$'\n'
      ;;
    git+* | "") ;;
    *) undecidable "$name $version の source '$source' は crates.io 以外の registry で、公開の時刻を読む先が無い" ;;
  esac
done <<<"$to_check"
[ "$read_package_to_check" = yes ] || undecidable "確かめる版の一覧を 1 行も読めない"

checked=0
denied=0
index_crate=""
index_lines=""
read_crates_io_addition=no
while IFS="$sep" read -r name version added_at commit; do
  read_crates_io_addition=yes
  [ -n "$name" ] || continue
  if [ "$name" != "$index_crate" ]; then
    index_lines="$(index_lines_of "$prefix" "$index_url" "$name")" || exit 2
    index_crate="$name"
  fi
  pubtime="$(pubtime_of "$prefix" "$name" "$version" "$index_lines")" || exit 2
  checked=$((checked + 1))
  has_passed_min_publish_age_at "$added_at" "$pubtime" "$min_days" && continue
  echo "$prefix: $name $version は $pubtime の公開で、足したコミット $commit（$(utc_time_of "$added_at")）の時点で $min_days 日経っていない"
  denied=$((denied + 1))
done <<<"$crates_io_additions"
[ "$read_crates_io_addition" = yes ] || undecidable "確かめる crates.io の版の一覧を 1 行も読めない"

echo "$prefix: ${base:0:12}..${head:0:12} の $commit_count コミットを見て、足した版 $checked 件を確かめた"
[ "$denied" -eq 0 ] || exit 1
