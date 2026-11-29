# shellcheck shell=bash
#
# infrastructure の中で I/O を持ってよい場所の一覧 `io_places` と、パスがそこに当たるかを決める awk `io_place_awk`、
# 行が根の下にあるかを確かめる bash の関数 `first_missing_io_place_of`。
#
# `io_places` は 1 行 1 つで、根からのパス。`/` で終わる行はその下すべて(前方一致)、それ以外はそのファイルだけ(完全一致)。
# `io_place_awk` は、環境変数 `IO_PLACES` で受け取った一覧で照らす関数 `is_io_place(path)`(path は根からのパス)を持つ。
#
# 使う側(どれも source し、`IO_PLACES="$io_places"` を付けて、`io_place_awk` を awk のプログラムの前に連結して渡す)
# - io-outside-driver.sh: 場所の外で使った I/O を落とす
# - driver-public-api.sh: 場所の中のファイルの公開 API に出す型を照らす。照らす前に `first_missing_io_place_of` で
#   すべての行が根の下にあるかを確かめる
#
# Why(1 つの一覧を 2 つの検査で使い回す): I/O を許す場所と、公開 API を照らす場所を常に同じにするため。
# - 行を足すと、io-outside-driver.sh はその場所の I/O を許し(緩む)、driver-public-api.sh はその場所の公開 API を照らす
#   (締まる)。足した場所は、両方の検査で同時に I/O の境界になる
# - 行を消すと、driver-public-api.sh はその場所を照らさなくなる。その代わりに io-outside-driver.sh がその場所の I/O を
#   落とし始め、io-outside-driver-cases.sh の C10 が folder-deps.sh の許可表との食い違いを落とす

io_places="$(cat <<'io_places'
crates/infrastructure/src/driver.rs
crates/infrastructure/src/driver/
crates/infrastructure/tests/
io_places
)"

# `io_places` のうち、根の下に無い最初の行を出す(`/` で終わる行はディレクトリ、それ以外はファイルとして探す)。
# すべての行があれば何も出さない。
#
# $1 根
first_missing_io_place_of() {
  local place place_exists
  while IFS= read -r place; do
    [ -n "$place" ] || continue
    place_exists=no
    case "$place" in
      */) [ -d "$1/$place" ] && place_exists=yes ;;
      *) [ -f "$1/$place" ] && place_exists=yes ;;
    esac
    [ "$place_exists" = yes ] && continue
    printf '%s\n' "$place"
    return 0
  done <<<"$io_places"
  return 0
}

io_place_awk='
BEGIN { place_count = split(ENVIRON["IO_PLACES"], places, "\n") }
function is_directory_place(place) { return substr(place, length(place)) == "/" }
function is_io_place(path,   i, under_directory, in_place) {
  for (i = 1; i <= place_count; i++) {
    under_directory = is_directory_place(places[i]) && index(path, places[i]) == 1
    in_place = under_directory || path == places[i]
    if (in_place) return 1
  }
  return 0
}
'
