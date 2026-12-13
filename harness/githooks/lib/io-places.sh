# shellcheck shell=bash
#
# infrastructure の中で I/O を持ってよい場所の一覧 `io_places` と、行が根の下にあるかを確かめる bash の関数
# `first_missing_io_place_of`(空でない行を 1 行も読めなければ確かめられないことを返す)。
# `io_places` のヒアドキュメントを読めなければ(一時ファイルに書けないときなど)、読み込み(source)は 1 を返す。
#
# `io_places` は 1 行 1 つで、根からのパス。綴りは `listed-place.sh` の冒頭の、場所の一覧の綴りで、パスが `io_places` に当たるかは
# `listed-place.sh` の `listed_place_awk` で照らす。
#
# 使う側(どれも source し、`LISTED_PLACES="$io_places"` を付けて `listed-place.sh` の `listed_place_awk` で照らす)
# - io-outside-driver.sh: `io_places` で照らし、場所の外で使った I/O を落とす。`io_places` に行を足すとその場所の I/O を
#   許し(緩む)、行を消すとその場所の I/O を落とし始め、その判定表の C10 がフォルダの依存の許可表との食い違いを落とす
# - driver-public-api.sh: `io_places` で照らし、場所の中のファイルの公開 API に出す型を照らす。照らす前に
#   `first_missing_io_place_of` ですべての行が根の下にあるかを確かめ、空でない行を 1 行も読めなければ検査できない。`io_places` に行を
#   足すとその場所の公開 API を照らし(締まる)、行を消すとその場所を照らさなくなる(すべての行を消すと検査できない)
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
