# shellcheck shell=bash
#
# パスが場所の一覧に当たるかを決める awk `listed_place_awk`。
#
# 一覧は 1 行 1 つで、根からのパス。`/` で終わる行はその下すべて(前方一致)、それ以外はそのファイルだけ(完全一致)。
# `listed_place_awk` は、環境変数 `LISTED_PLACES` で受け取った一覧で照らす関数 `is_listed_place(path)`(path は根からのパス)を持つ。
#
# 使う側(どれも source し、`LISTED_PLACES=<一覧>` を付けて、`listed_place_awk` を awk のプログラムの前に連結して渡す)
# - io-outside-driver.sh: `io-places.sh` の `io_places` で照らし、場所の外で使った I/O を落とす
# - driver-public-api.sh: `io-places.sh` の `io_places` で照らし、場所の中のファイルの公開 API に出す型を照らす
# - spawn-outside-thread-driver.sh: 自分の `spawn_places` で照らし、場所の外で起こした std のスレッドを落とす
#
# Why(照らし方を一覧と別のファイルに置く): 一覧を読む検査と、別の一覧で照らし方だけを使う検査がある。一覧と同じファイルに
# 置くと、照らし方だけを使う検査もその一覧を読み込むことになり、一覧を読めないとき(一時ファイルに書けないときなど)に、
# 使わない一覧で止まる。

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
