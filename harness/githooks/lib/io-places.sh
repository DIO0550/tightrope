# shellcheck shell=bash
#
# infrastructure の中で I/O を持ってよい場所の一覧 `io_places` と、パスが場所の一覧に当たるかを決める awk `listed_place_awk`、
# 行が根の下にあるかを確かめる bash の関数 `first_missing_io_place_of`(空でない行を 1 行も読めなければ確かめられないことを返す)。
# `io_places` のヒアドキュメントを読めなければ(一時ファイルに書けないときなど)、読み込み(source)は 1 を返す。
#
# `io_places` は 1 行 1 つで、根からのパス。`/` で終わる行はその下すべて(前方一致)、それ以外はそのファイルだけ(完全一致)。
# `listed_place_awk` は、環境変数 `LISTED_PLACES` で受け取った一覧で照らす関数 `is_listed_place(path)`(path は根からのパス)を持つ。
# 照らす一覧は `io_places` に限らず、同じ綴りの一覧なら何でもよい。
#
# 使う側(どれも source し、`LISTED_PLACES=<一覧>` を付けて、`listed_place_awk` を awk のプログラムの前に連結して渡す)
# - io-outside-driver.sh: `io_places` で照らし、場所の外で使った I/O を落とす。`io_places` に行を足すとその場所の I/O を
#   許し(緩む)、行を消すとその場所の I/O を落とし始め、その判定表の C10 がフォルダの依存の許可表との食い違いを落とす
# - driver-public-api.sh: `io_places` で照らし、場所の中のファイルの公開 API に出す型を照らす。照らす前に
#   `first_missing_io_place_of` ですべての行が根の下にあるかを確かめ、空でない行を 1 行も読めなければ検査できない。`io_places` に行を
#   足すとその場所の公開 API を照らし(締まる)、行を消すとその場所を照らさなくなる(すべての行を消すと検査できない)
# - spawn-outside-thread-driver.sh: 自分の `spawn_places` で照らし、場所の外で起こした std のスレッドを落とす(`io_places` は読まない)
#
# Why(1 つの一覧を 2 つの検査で使い回す): I/O を許す場所と、公開 API を照らす場所を常に同じにするため。足した場所は、
# `io_places` を読む両方の検査で同時に I/O の境界になる。消した場所は、公開 API を照らす検査から外れる代わりに、場所の外の
# I/O を落とす検査がその場所の I/O を落とし始める。

io_places="$(cat <<'io_places'
crates/infrastructure/src/driver.rs
crates/infrastructure/src/driver/
crates/infrastructure/tests/
io_places
)" || return 1

# `io_places` のうち、根の下に無い最初の行を出す(`/` で終わる行はディレクトリ、それ以外はファイルとして探す)。
# すべての行があれば何も出さない。空でない行を 1 行も読めなければ(`io_places` が空のとき)、何も出さずに 1 を返す。
#
# $1 根
first_missing_io_place_of() {
  local place place_exists read_place=no
  while IFS= read -r place; do
    [ -n "$place" ] || continue
    read_place=yes
    place_exists=no
    case "$place" in
      */) [ -d "$1/$place" ] && place_exists=yes ;;
      *) [ -f "$1/$place" ] && place_exists=yes ;;
    esac
    [ "$place_exists" = yes ] && continue
    printf '%s\n' "$place"
    return 0
  done <<<"$io_places"
  [ "$read_place" = yes ]
}

listed_place_awk='
BEGIN { place_count = split(ENVIRON["LISTED_PLACES"], places, "\n") }
function is_directory_place(place) { return substr(place, length(place)) == "/" }
function is_listed_place(path,   i, under_directory, in_place) {
  for (i = 1; i <= place_count; i++) {
    under_directory = is_directory_place(places[i]) && index(path, places[i]) == 1
    in_place = under_directory || path == places[i]
    if (in_place) return 1
  }
  return 0
}
'
