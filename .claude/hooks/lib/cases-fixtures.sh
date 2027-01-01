#!/usr/bin/env bash
#
# 判定表・テストのスクリプト(`*-cases.sh` / `*-test.sh`)が共有する、ケースの前提の置き方と、照らす相手の読み方。実行できるプログラム・ファイル・空にしたケースの木の根・
# 渡した行を先に走らせてから本物へ渡すプログラム・失敗するプログラム・件数の行 `0` を出してから失敗するプログラム・一覧を出してから失敗する `find`・一覧を並べ替えて出す `find`・clippy の設定を空のディレクトリへ差し替える rustc のラッパ・本体が同じテストヘルパーを渡されたパスへ置くもの、
# 渡されたディレクトリの下に cargo の設定ファイルを置くものと、サブエージェントの中の呼び出しの入力を組むもの、
# Bash の呼び出しの入力を組むもの、渡した名前のプログラムだけを並べたディレクトリを置くもの、
# 表に行の名前で書いた置くものをスクリプトとして置くもの、ディレクトリの中身を並べて出すもの、
# 決まった値を返す関数・何もしない関数・素通しする関数 `command`・引数を同じ名前のプログラムへ渡す関数を受け継がせる環境の綴りを出すもの、
# 使い捨ての git リポジトリを外の git の環境から切り離して入るもの、偽の sparse index に版を置くもの、
# 公開からの期間の設定ファイルを置いて検出器へ渡すもの、cargo を走らせる使い捨てのクレートを置くもの、
# workspace のメンバーの crate を置くもの、workspace に Cargo.lock を置くもの、スクリプトのヒアドキュメントの中身を読むものと
# それを置き換えた写しを置くもの、スクリプトのループに読ませるヒアドキュメントの中身を読むもの、
# pre-push の `run_check` の行が走らせる `harness/githooks/lib` の検査の名前を読むもの、ディレクトリの直下の使い方の行を持つスクリプトを
# 読むもの、行の並びを並べ替えて重複を除くもの、表の 1 列目が値と一致する行を数えるものと、その最初の行の残りの列を出すもの、
# 拾ったものが 2 つの表のどちらか 1 つにだけ行を持つか・表の 1 列目が拾ったものか・外す表の行が理由を持つか・表に書いた置くものを
# 置いた根の判定が期待と合うかのケースを報告するもの、lib の `# 使う側` の一覧の項を根からのパスで読むもの、
# `lib-users.sh` の表から lib の照らすディレクトリを読むもの、環境を空にして bash を起こすスクリプトをその bash を起こせないように書き換えて写すもの、
# `lib-users.sh` の表から lib と使う側の候補のディレクトリを読むもの、ディレクトリの実体が通常のファイルの `*.sh` を
# 写すものと、渡したディレクトリごとのそれを同じ根からのパスへ写すものと、`lib-users.sh` の表のディレクトリのそれを同じ根からのパスへ写すもの、clippy の設定ファイルの禁止の一覧を読むもの、
# 行(改行を含めば複数行)を渡した回数だけ並べて出すもの、
# バイト数をパイプの容量と比べるもの、パイプの容量を超える行を出すもの、行の並びをパイプの容量を超えるまで繰り返して出すもの、
# パイプの容量を超える行を出して決まった終了コードで終わる偽の
# `chained-conditions-cases.sh` を置くもの、here-string の一時ファイルを書けなくしてコマンドを走らせるもの、
# `ulimit` の上限を 1 つ掛けてコマンドを走らせるものと、それで CPU 時間の上限を掛けてコマンドを走らせるもの、
# 書けるファイルの大きさを限ってコマンドを走らせ、標準出力と標準エラーを分けて返すものと、そうした bash で here-string を読めるかを見るもの、
# その 2 つを上限 0 で呼ぶ包み(一時ファイルを書けなくしてコマンドを走らせるものと、そうした bash で here-string を読めるかを見るもの)と、
# 一時ファイルを書けなくした bash に `BASH_COMPAT=50` を付けて走らせるものと、その bash で 1 行のヒアドキュメントを読めるかを見るもの、
# 環境に `BASHOPTS=<オプション>` を付けて起こした bash がそのオプションを立てて走るかを見るものと、それが成り立たずに飛ばしたケースの行を出すもの
# (オプションを nocasematch に決めたそれぞれを含む)、
# `shopt -p`・`set +o` の出力から `compat<数字>` の行を除くものと、既定と値の違うオプションの名前を並べるものと、その並びを照らす答えの
# 形で出すもの、既定の `set +o` の出力から `SHELLOPTS` に並べるオプションの並びを組むもの、
# `cases-report.sh` を読んで `exit "$cases_failed"` で終わる判定表の中身を出すもの、判定表を並べた一覧がパイプの容量を
# 超える数と長さの判定表を置くもの、判定表・テストのスクリプトの出力から当てる関数が選ぶ 1 行を出すもの、行末がケース名の
# 行かを見るもの、写しの判定表の出力から 1 つのケースの判定を読むものと、その行が照らした判定(`got=` の値か、ok の行なら
# 期待)を読むものと、その行に続く詳細の行を 1 行ずつ出すものと、それを 1 行につないで出すもの、
# 2 つのファイルの違いを、まとまりごとに最も近い関数の行と並べて出すもの、行の並びの各行を渡したコマンドで
# 書き換えた行を出すもの、
# 1 行から前後に文字を付けた行の対を出すもの、行が渡した頭で始まらなければその行を出すもの、標準エラーの行を書き換える包みの
# 標準エラーを包む先の検出器のそれを書き換えたものと照らすものと、前後に文字を付ける包みでそれを照らすもの、渡した文字列・行を
# 標準エラーへ出して渡した終了コードで終わるプログラムを置くもの、置いてあるプログラムのシェバンの次に行を足すもの、渡した
# プログラムを渡した引数で走らせるプログラムを置くもの、プログラムの標準出力か標準エラーを渡した行の並びと照らすもの、
# 写したツリーの検出器を改名するか兄弟のディレクトリへ移して包みを置くものと、改名した・移した検出器の位置(包みが走らせる位置)を
# 出すもの、包みを別のツリーへ写して包みが走らせる位置に偽の検出器を置くものと、その偽の検出器のシェバンの次に行を足すものと、
# その偽の検出器を受け取った引数も標準出力へ出すものにするものと、包みをその偽の検出器の上で引数付きで走らせて標準出力と
# 標準エラーを照らすものと、そのとき渡す引数を偽の検出器が出す行を期待の標準出力の先頭に足して照らすもの、写しに置いた包みを
# 引数付きで照らしたか・包みを置かない写しに理由があるかのケースを報告するもの、
# 包む先の標準エラーと終了コードを受ける包みの前半の行を出すもの、
# 字句で照らす判定表がフィクスチャに書いた `@<英字>@` を戻すもの、根の下の `*.sh` を並べるものと、そのうち判定表・テストのスクリプトだけを
# 並べるものと、渡したパスがどれも `*.sh` の一覧にあるかを見るもの、前提が成り立たずに飛ばしたケースの行を出すものと、
# 判定表の出力が飛ばしうるケースの飛ばしの行を持つかを見るもの、テストのスクリプト(`*-test.sh`)の食い違ったケースの行を出すもの、
# ツリーと組み方の組ごとにコマンドを同時に走らせるもの、見張るディレクトリの直下を消すときに SIGINT を送る偽の `rm` を置くもの、
# ディレクトリから渡した深さにあるものの数を出すもの、
# 一時ディレクトリの直下を消すときに SIGINT を送る偽の `rm` の下でスクリプトを走らせ、終了コードと一時ディレクトリに残ったものの数を出すものと、
# その前に置き場を用意するものと、その後に答えを組み立てるもの、
# EXIT の trap から呼んで SIGINT を無視にしてからパスを消すもの、
# SIGINT を無視したまま起こされたかを見るもの、ディレクトリの下に一時ディレクトリを作れるかを見るもの、
# 同じスクリプトが続けて自分を起こし続けると止める印(`BASH_ENV` に渡すファイル。渡した名前の、引数を同じ名前のプログラムへ渡す関数も
# 定義させられる)を置くものと、その印が記録した名前を並べて出すものと、
# 印を `BASH_ENV` に export する行を出すものと、`BASH_ENV` に渡すパスを bash が展開して元のパスへ戻る値にして出すものと、
# 印を `BASH_ENV` に export したサブシェルでコマンドを走らせるもの、export されている関数の名前を配列へ読むもの、export された関数を
# 名前で消すもの。
#
# 読まれた時点でまず `require_empty_or_readonly_bash_env` を呼び、`BASH_ENV` が空でなく readonly でもなければ理由を出して止める
# (`BASH_ENV` を読んだ bash とその子は、それが定義した関数を起動のたびに定義し直すので、消しても PATH の先頭に置いた偽物に勝つ)。
# 続けて `drop_inherited_program_functions` を呼び、読んだ時点で export されている関数のうちプログラムと同じ名前のものを消す
# (読んだスクリプトとその子がその名前を呼ぶと、関数ではなく PATH で見つかるプログラムが走り、PATH の先頭に置いた偽物に届く)。
# 続けて `isolate_git_env` を呼び、読んだスクリプトとその子を外の git の環境から切り離す。読んだ側は呼ばなくてよい。
# 続けて `require_usable_tmpdir` を呼び、受け継いだ `TMPDIR` が一時ファイルの置き場に使えることを確かめる。
# `BASH_ENV` が readonly でない値を持つ・関数を消せない(どのときかは `drop_inherited_program_functions` の doc)・切り離せない・
# `TMPDIR` が使えないときは、このファイルの残りを読まずに 1 を返すので、読む側は `|| exit 1` か `set -e` で止まる。

# 呼んだ時点の `BASH_ENV` が空でなく readonly でもなければ、そのことと外し方(`env -u BASH_ENV bash <読んだスクリプトの $0>`)を標準エラーへ
# 出して 1 を返し、それ以外(未設定・空・readonly)は 0 を返す。このファイルを読んだ時点で、定義のすぐ下の行が、ほかのどの関数よりも先に
# 呼ぶ。readonly かは、サブシェルの中で `BASH_ENV` に代入できるかで見る。使うのは予約語の `[[`・サブシェルの中の代入・`echo`・`return`
# だけなので、`BASH_ENV` が `type`・`unset`・`declare` を関数にしていても止める。理由の行を出す `echo` はサブシェルの中で呼ぶので、
# `echo` を関数にしていても、その関数が `exit` で終わらせるのはサブシェルだけで、1 を返す(そのとき理由の行の代わりに、関数が出すものが
# 標準エラーへ出る)。
# readonly の `BASH_ENV`(`place_self_call_stopper` の印など)の下では止めない。外し方の `$0` は引用せずにそのまま出すので、空白を含む
# パスはそのまま貼っても動かず、`bash -c` の中で読んだときは `bash -c` に渡した `$0`(`_` など)になる。
#
# 見ない形(止めずに読み進み、`BASH_ENV` が定義した関数が残る): 読んだ時点の変数しか見ないので、それより前に `BASH_ENV` が外れた
# (`BASH_ENV` が自分を unset した)・空になった・readonly になった(読む前の行か、`BASH_ENV` 自身が `readonly BASH_ENV` と書いたとき)
# 場合と、`BASH_ENV` が `return` を関数にしたとき(理由の行を出した後も読み進む)。
# 閉じる側に倒れる形: posix モード(`bash --posix`)・`bash -p` のように、bash が `BASH_ENV` を読まずに起きたときも、readonly でない
# 値があれば止める。サブシェルを起こせない(fork に失敗する)ときの振る舞いは bash に任せる(`bash -c`・`bash -s` で読ませたときは、
# 0 を返す枝へ進まずに bash が止まる)。
require_empty_or_readonly_bash_env() {
  if [[ -z ${BASH_ENV-} ]]; then
    return 0
  fi
  if ! (BASH_ENV="$BASH_ENV") 2>/dev/null; then
    return 0
  fi
  (echo "cases-fixtures.sh: readonly でない BASH_ENV の下では読めません。BASH_ENV を外して走らせてください(env -u BASH_ENV bash $0)") >&2
  return 1
}
require_empty_or_readonly_bash_env || return 1

# 呼んだ時点で export されている関数を `declare -Fx` の出力(1 行に `declare -<属性> <名前>`)から読み、名前を配列
# `exported_function_names` に、そのうち readonly でないものの名前を配列 `writable_exported_function_names` に、出た順に入れる(どちらも
# 入れる前に空にする)。属性は字を 1 つずつ比べ、名前は属性の後ろの字のまま取るので、trace などほかの属性が付いていても読み、nocasematch が
# 立っていても読み違えない。呼ぶ側は 2 つの配列を `local` にしてから呼ぶ。
read_exported_functions() {
  local listing line attributes index readonly_function
  exported_function_names=()
  writable_exported_function_names=()
  listing="$(declare -Fx)"
  while [ -n "$listing" ]; do
    line="${listing%%$'\n'*}"
    if [ "$line" = "$listing" ]; then
      listing=''
    else
      listing="${listing#*$'\n'}"
    fi
    attributes="${line#declare -}"
    attributes="${attributes%% *}"
    exported_function_names+=("${line#"declare -$attributes "}")
    readonly_function=no
    for ((index = 0; index < ${#attributes}; index++)); do
      [ "${attributes:index:1}" != r ] || readonly_function=yes
    done
    [ "$readonly_function" = yes ] || writable_exported_function_names+=("${line#"declare -$attributes "}")
  done
}

# 読んだ時点で export されている関数のうち、組み込みと同じ名前でなく、読んだ時点の PATH に同じ名前のプログラムがあるものを、呼んだ
# シェルから消す。このファイルを読んだ時点で、定義のすぐ下の行が呼ぶ。export されている `unset`・`type` の関数(読んだ bash で readonly に
# したものは見ない)があれば、何も消さずにそのことを標準エラーへ出して 1 を返し、それ以外は 0 を返す。関数の名前は
# `read_exported_functions` で読むので、trace などほかの属性が付いていても読み、nocasematch が立っていても大小文字を区別して比べる。
#
# 残すもの: 組み込みと同じ名前の関数(`printf` など)・読んだ時点の PATH に同じ名前のプログラムが無い関数・読んだ bash で readonly に
# した関数(readonly にした `BASH_ENV` や読む前の行で readonly にしたもの。PATH に同じ名前のプログラムがあれば、`unset` が出す行が標準エラーに出る)・
# export されていない関数(readonly にした `BASH_ENV` が定義したものを含む。readonly でない `BASH_ENV` の下では
# `require_empty_or_readonly_bash_env` が先に止める)・読んだ後に定義した関数。
# 見ない形: このファイルを読む行より前に呼んだ関数。`declare`・`local`・`echo`・`return`・`[` を関数にして export したとき(消す前にこの
# 関数がそれを呼ぶ)。readonly にした `BASH_ENV` か、読む前の行で export せずに定義した `type`・`unset`・`declare` などの関数(この関数が
# それを呼ぶので、消しが黙って効かないことがある)。読んだ時点の PATH に無い名前の関数は、読んだ後に同じ名前の偽物を置いても残る。
# 偽物を置く関数(`place_program` など)は置く名前で `drop_exported_function_named` を呼んで消すが、`$(…)`・パイプ・`( )` の関数の中で
# 置いたときはその中でしか消えず、補助を通さずに判定表が自分で置いた偽物では消えない。
drop_inherited_program_functions() {
  local exported_function_names writable_exported_function_names name guarded kinds
  read_exported_functions
  for name in "${writable_exported_function_names[@]}"; do
    for guarded in unset type; do
      if [ "$name" = "$guarded" ]; then
        echo "cases-fixtures.sh: 読んだ時点で export されている関数 $name があり、受け継いだ関数を消せません" >&2
        return 1
      fi
    done
  done
  for name in "${exported_function_names[@]}"; do
    kinds=$'\n'"$(type -a -t -- "$name")"$'\n'
    case "$kinds" in
      *$'\n'builtin$'\n'*) ;;
      *$'\n'file$'\n'*) unset -f -- "$name" || : ;;
    esac
  done
}
drop_inherited_program_functions || return 1

# 渡した名前の関数が export されていれば、呼んだシェルから消す(readonly の関数は消さない)。0 を返す。export されているかは
# `read_exported_functions` で読み、名前を大小文字を区別して比べる。
# 偽物を置く関数が、置く名前で呼ぶ(置いた偽物が、同じシェルとその子で同じ名前の関数に負けないようにする)。
#
# $1 関数の名前
drop_exported_function_named() {
  declare -F -- "$1" >/dev/null || return 0
  local exported_function_names writable_exported_function_names name
  read_exported_functions
  for name in "${writable_exported_function_names[@]}"; do
    if [ "$name" = "$1" ]; then
      unset -f -- "$1" || :
      return 0
    fi
  done
}

# サブエージェントの中の PreToolUse で、session_id と tool_input の間に挟むフィールドを出す(`,` で終わる)。
# サブエージェントの中の呼び出しは、入力に `agent_id` / `agent_type` が載る(並びは実物の入力に合わせた)。
#
# $1 ツール名
subagent_call_fields() {
  printf '"agent_id":"ab90e859b438c06a1","agent_type":"implementer","hook_event_name":"PreToolUse","tool_name":"%s",' "$1"
}

# Bash の PreToolUse の入力のうち、フックが読む `tool_name` と `tool_input.command` だけを持つ JSON を出す。jq は使わない(jq の無い
# PATH で走るテストからも呼べる)。コマンドは JSON の文字列の中身としてそのまま入れるので、`"` などは呼ぶ側が `\"` と書いて渡す。
#
# $1 Bash のコマンド
bash_command_input_of() {
  printf '{"tool_name":"Bash","tool_input":{"command":"%s"}}' "$1"
}

# 実行できるプログラムを置く。中身は `#!/usr/bin/env bash` の行に、標準入力から読んだ行を続けたもの。置き場の
# ディレクトリが無ければ作る。置くパスのファイル名と同じ名前の export された関数があれば、先に呼んだシェルから消す
# (`drop_exported_function_named`)。
#
# $1 置くパス
place_program() {
  drop_exported_function_named "${1##*/}"
  mkdir -p "$(dirname "$1")" || return 1
  { printf '#!/usr/bin/env bash\n' && cat; } >"$1" || return 1
  chmod +x "$1"
}

# 渡した名前のプログラムだけを並べたディレクトリを置く(PATH にすると、並べなかったプログラムの無い環境になる)。並べるのは、置いた時点の
# PATH で見つかる実行ファイルへのリンク(同じ名前の関数・組み込みは見ない)。ディレクトリが無ければ作る。PATH に無い名前があれば、
# それを標準エラーへ出して 1 を、リンクを置けなければ 1 を返す。それまでに置いたリンクは残る。
#
# $1   置くディレクトリ
# $2.. プログラムの名前
place_program_links() {
  local directory="$1" name real_program
  shift
  mkdir -p "$directory" || return 1
  for name in "$@"; do
    real_program="$(type -P "$name")" || {
      printf 'place_program_links: %s が PATH に無い\n' "$name" >&2
      return 1
    }
    ln -s "$real_program" "$directory/$name" || return 1
  done
}

# ディレクトリの下に、そこからのパスでファイルを置く。中身は標準入力から読んだもの。親のディレクトリが無ければ作る。
#
# $1 置き場のディレクトリ
# $2 置き場からのパス
place_file_under() {
  mkdir -p "$(dirname "$1/$2")" || return 1
  cat >"$1/$2"
}

# 表に書いた置くもの(`<パス>=<行の名前>,<行の名前>,…` の空白区切り。`-` なら根だけを作り、何も置かない)を、根の下へ `place_program` で置く。
# 行の名前は、呼ぶ側の判定表が「行の綴り」と呼ぶもの。
# 1 行目は `#!/usr/bin/env bash`、2 行目からは、行の名前を 1 つずつ渡した関数が出すものを書いた順に並べる。関数が 0 以外を返す名前が
# あるか、置けなければ、そこで止めて 1 を返す。それまでに置いたものは残り、0 以外を返す名前のあった 1 本も、シェバンの行と、
# 関数がそこまでに出した行だけの、実行できるスクリプトとして残る。
#
# $1 行の名前を 1 つ受け取って行を出す関数(知らない名前なら 0 以外を返す)
# $2 表に書いた置くもの
# $3 根(無ければ作る)
place_scripts_from_line_names() (
  set -o pipefail
  mkdir -p "$3" || exit 1
  [ "$2" = "-" ] && exit 0
  for placement in $2; do
    line_names="${placement#*=}"
    {
      for line_name in ${line_names//,/ }; do
        "$1" "$line_name" || exit 1
      done
    } | place_program "$3/${placement%%=*}" || exit 1
  done
)

# ディレクトリの下のすべてのパスと、ファイルの中身のチェックサムを、それぞれ並べ替えて出す。前後の出力を比べて、中身が変わったかを
# 見るのに使う。ディレクトリに入れなければ何も出さずに、パスか中身を読めなければ読めた分を出してから、0 以外を返す。
#
# $1 ディレクトリ
tree_snapshot_of() (
  set -o pipefail
  status=0
  cd -- "$1" || exit 1
  find . -print | LC_ALL=C sort || status=1
  find . -type f -exec cksum {} + | LC_ALL=C sort || status=1
  exit "$status"
)

# 前のケースが置いたものを消し、ケースの木の根を空のディレクトリとして置き直す。
#
# $1   空にして置き直す根
# $2.. あわせて消すパス(前のケースが木の外に置いたもの)
place_empty_tree() {
  local root="$1"
  rm -rf "$@" || return 1
  mkdir -p "$root"
}

# clippy の設定ファイルを持たない空のディレクトリと、`CLIPPY_CONF_DIR` をそのディレクトリに差し替えてから受け取った
# 引数のまま次のプログラムを起動する rustc のラッパを置く。
#
# $1 ラッパを置くパス
# $2 空のディレクトリを置くパス
place_empty_config_wrapper() {
  mkdir -p "$2" || return 1
  place_program "$1" <<<"CLIPPY_CONF_DIR=$(printf '%q' "$2") exec \"\$@\""
}

# ディレクトリの下に `.cargo/config.toml` を置く。中身は標準入力から読んだもの。`.cargo/` が無ければ作る。
#
# $1 `.cargo/` を置くディレクトリ
place_cargo_config() {
  place_file_under "$1" .cargo/config.toml
}

# 読めなかったと言って 2 で落ちるプログラムを置き、PATH の先頭に足す値を返す。落ちるときは標準出力へ何も出さない。
# 引数の照らし方・落ちないときに渡す先・PATH に同じ名前のプログラムが無いときの返し方は
# `failing_program_path_prefix_in` のとおり。
#
# Why(プログラムを差し替える): 走査の失敗を作りたいが、root で走るとパーミッションでファイルを読めなくできない。
#
# $1 置き場のディレクトリ(その下の `failing-<名前>-bin/` に置く)
# $2 プログラムの名前
# $3 落ちる引数の綴り(省くと、どの引数でも落ちる)
failing_program_path_prefix() {
  failing_program_path_prefix_in "$1/failing-$2-bin" '' "${@:2}"
}

# 読めなかったと言って 2 で落ちるプログラムを置き、PATH の先頭に足す値を返す。落ちるときは、終わる前に標準出力へ
# `0` の 1 行を出す。引数の照らし方・落ちないときに渡す先・PATH に同じ名前のプログラムが無いときの返し方は
# `failing_program_path_prefix_in` のとおり。
#
# $1 置き場のディレクトリ(その下の `zero-count-failing-<名前>-bin/` に置く)
# $2 プログラムの名前
# $3 落ちる引数の綴り(省くと、どの引数でも落ちる)
zero_count_failing_program_path_prefix() {
  failing_program_path_prefix_in "$1/zero-count-failing-$2-bin" 0 "${@:2}"
}

# 標準入力の行を先に走らせ、そこで終わらなければ、置いた時点の PATH で見つかる同じ名前の本物(同じ名前の関数・組み込みは見ない)へ
# 受け取った引数のまま渡す偽物を渡したディレクトリそのものに置き、PATH の先頭に足す値を出す。置いた時点の PATH に同じ名前のプログラムが
# 無ければ、何も置かずに 1 を返す。標準入力を読めない・置けなければ 1 を返す。
#
# $1 置くディレクトリ
# $2 プログラムの名前
intercepting_program_path_prefix_in() {
  local real_program leading_lines
  real_program="$(type -P "$2")" || return 1
  leading_lines="$(cat)" || return 1
  place_program "$1/$2" <<SH || return 1
$leading_lines
exec $(printf '%q' "$real_program") "\$@"
SH
  printf '%s:' "$1"
}

# 読めなかったと言って 2 で落ちるプログラムを渡したディレクトリそのものに置き、PATH の先頭に足す値を返す
# (`failing_program_path_prefix` と `zero_count_failing_program_path_prefix` が置くもの)。落ちる引数の綴りを渡せば、
# その綴りを空白で区切った引数の並びに含むときだけ落ち、それ以外は本物へ渡す。落ちるときは、終わる前に標準出力へ渡した行を出す。
# 本物の引き方・渡し方と、本物が無い・置けないときの返し方は `intercepting_program_path_prefix_in` のとおり。
#
# $1 置くディレクトリ
# $2 落ちるときに標準出力へ出す行(空なら何も出さない)
# $3 プログラムの名前
# $4 落ちる引数の綴り(省くと、どの引数でも落ちる)
failing_program_path_prefix_in() {
  local printed_line="" failing_arguments='*'
  [ -z "$2" ] || printed_line="echo $(printf '%q' "$2"); "
  [ "$#" -lt 4 ] || failing_arguments="*$(printf '%q' " $4 ")*"
  intercepting_program_path_prefix_in "$1" "$3" <<SH
case " \$* " in
  $failing_arguments) echo $(printf '%q' "$3: cannot open") >&2; ${printed_line}exit 2 ;;
esac
SH
}

# 渡した引数のまま置いた時点の PATH で見つかる本物の `find`(関数・組み込みは見ない)を走らせて一覧を出してから 2 で終わる偽の `find` を、
# `<置き場>/listed-then-failing-find-bin/` に置き、PATH の先頭に足す値を出す。本物を引いた後、export された関数 `find` があれば呼んだ
# シェルから消す(`drop_exported_function_named`)。置けなければ 1 を返す。
#
# $1 置き場のディレクトリ
listed_then_failing_find_path_prefix_of() {
  local directory="$1/listed-then-failing-find-bin" real_find
  real_find="$(type -P find)" || return 1
  drop_exported_function_named find
  printf '%q "$@"\nexit 2\n' "$real_find" | place_program "$directory/find" || return 1
  printf '%s:' "$directory"
}

# 渡した引数のまま本物の `find` を走らせ、一覧を本物の `sort` で並べ替えて出す偽の `find` をディレクトリに置き、PATH の先頭に足す値を出す。
# 本物の `find` と `sort` は、置いた時点の PATH で見つかるもの(関数・組み込みは見ない)。並べ替えはロケールによらずバイトで比べ、
# 偽の `find` の終了コードは、環境の `SHELLOPTS` から `pipefail` を受け継いでも `sort` のもの。本物を引いた後、export された関数 `find` が
# あれば呼んだシェルから消す(`drop_exported_function_named`)。置けなければ 1 を返す。
#
# $1   偽の `find` を置くディレクトリ
# $2.. `sort` に渡す引数(省けば行を昇順に並べる。`-z` なら、`find` に NUL 区切りで出させたとき(`-print0` など)だけ並べ替わる)
sorted_find_path_prefix_of() {
  local directory="$1" real_find real_sort
  real_find="$(type -P find)" || return 1
  real_sort="$(type -P sort)" || return 1
  drop_exported_function_named find
  printf 'set +o pipefail\n%q "$@" | LC_ALL=C%s\n' "$real_find" "$(printf ' %q' "$real_sort" "${@:2}")" | place_program "$directory/find" || return 1
  printf '%s:' "$directory"
}

# 深さの違う 2 つの `__tests__/`(`a/__tests__/` と `b/c/__tests__/`)の `setup.ts` に、本体が同じヘルパーを置く。
#
# $1 置き場のディレクトリ(`src` にあたるもの)
place_duplicate_helpers() {
  local folder
  for folder in "$1/a/__tests__" "$1/b/c/__tests__"; do
    mkdir -p "$folder"
    printf 'function openedAt(path: string) {\n  return OpenedDocument.create({ path, document: sampleDocument() });\n}\n' \
      >"$folder/setup.ts"
  done
}

# 外から受け継いだ git の環境を消し、使い捨てのリポジトリのコミットを決まった設定と名前で作らせる。このファイルを読んだ時点で、
# 定義のすぐ下の行が呼ぶ。消す変数の一覧を git から読めなければ、そのことを標準エラーへ出し、何も変えずに 1 を返す。
#
# Why: linked worktree から push すると pre-push に GIT_DIR が渡り、残すと使い捨てのリポジトリの代わりに
# 外側を読み、`git init` は外側の設定を書き換える。
isolate_git_env() {
  local repository_variables
  repository_variables="$(git rev-parse --local-env-vars)" || {
    echo 'isolate_git_env: 消す git の環境変数の一覧を git から読めません' >&2
    return 1
  }
  unset $repository_variables
  unset $(compgen -e | grep -E '^GIT_TRACE')
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=cases GIT_AUTHOR_EMAIL=cases@example.invalid
  export GIT_COMMITTER_NAME=cases GIT_COMMITTER_EMAIL=cases@example.invalid
}
isolate_git_env || return 1

# ディレクトリの直下に一時ディレクトリを 1 つ作って消せれば 0 を、できなければ 0 以外を返す。どちらも何も出さない。
#
# Why(`[ -w ]` で見ない): root では、作れない `/proc` にも真を返す。
# Why(`rm` で消さない): `exit-trap-cases.sh` は、`TMPDIR` の直下を消す `rm` を片付けの `rm` と数えて SIGINT を送る。
#
# $1 ディレクトリの絶対パス
can_create_temporary_directory_in() {
  local created
  created="$(mktemp -d "$1/usable-tmpdir.XXXXXX" 2>/dev/null)" && rmdir -- "$created" 2>/dev/null
}

# 受け継いだ `TMPDIR` が、判定表・テストのスクリプトの一時ファイルの置き場に使えることを確かめる。このファイルを読んだ時点で、
# 定義のすぐ下の行が呼ぶ。無い・空なら `mktemp` が既定の場所を使うので見ない。次のどれかなら、`TMPDIR` の値と、先に当たった
# 理由の 1 行を標準エラーへ出して 1 を返す。`TMPDIR` は書き換えない。
#
# - 絶対パスでない
# - ディレクトリが無い(ディレクトリでないものを指すときを含む)
# - git のリポジトリの中にある(根・`.git` の下・linked worktree・bare と、所有者が実行者と違うリポジトリを含む)。リポジトリの設定が
#   壊れていて git が答えられなければ、外にあるとみなす
# - 直下に一時ディレクトリを作れない。リポジトリの中へは作らないよう、最後に見る
#
# Why: 相対パスは `cd` の後や `git -C` の下で別の場所を指す。リポジトリの中では、根の下の `*.sh` を集める判定表がほかの判定表の
# 置いたスクリプトまで拾い、git のリポジトリでない置き場を前提にするケースが外側のリポジトリを読む。
require_usable_tmpdir() {
  local reason
  [ -n "${TMPDIR:-}" ] || return 0
  if [[ "$TMPDIR" != /* ]]; then
    reason='絶対パスでない'
  elif [ ! -d "$TMPDIR" ]; then
    reason='ディレクトリが無い'
  elif git -c 'safe.directory=*' -C "$TMPDIR" rev-parse --git-dir >/dev/null 2>&1; then
    reason='git のリポジトリの中にある'
  elif ! can_create_temporary_directory_in "$TMPDIR"; then
    reason='一時ディレクトリを作れない'
  else
    return 0
  fi
  printf 'require_usable_tmpdir: TMPDIR(%s)は使えません(%s)。git のリポジトリの外の、書けるディレクトリを絶対パスで渡してください\n' \
    "$TMPDIR" "$reason" >&2
  return 1
}
require_usable_tmpdir || return 1

# ディレクトリへ cd し、git がそのリポジトリを指していることを確かめる。指していなければ表ごと止める。
#
# Why: `--show-toplevel` だけでは足りない。GIT_DIR が漏れていても `$dir` を返し、`--absolute-git-dir`
# だけが外側を指す。`--show-toplevel` の比較は、GIT_WORK_TREE だけが漏れたときの分として残す。
#
# $1 使い捨てのリポジトリのディレクトリ
enter_repo() {
  local dir="$1" real git_dir top is_own_repo=no
  cd "$dir" || exit 1
  real="$(pwd -P)"
  git_dir="$(git rev-parse --absolute-git-dir)"
  top="$(git rev-parse --show-toplevel)"
  [ "$git_dir" = "$real/.git" ] && [ "$top" = "$real" ] && is_own_repo=yes
  [ "$is_own_repo" = yes ] && return 0
  printf 'NG   %s ではなく別のリポジトリを指している(git dir: %s / toplevel: %s)\n' "$dir" "$git_dir" "$top"
  exit 1
}

# 偽の sparse index の、そのパスに版を 1 行足す。
#
# $1 index の根のディレクトリ
# $2 index の根からのパス
# $3 版の一覧の 1 行(JSON)
put_index_line() {
  mkdir -p "$(dirname "$1/$2")"
  printf '%s\n' "$3" >>"$1/$2"
}

# 設定ファイルを置き、そのパスを出す。
#
# $1 置き場のディレクトリ
# $2 ファイル名
# $3 中身
config_of() {
  printf '%s' "$3" >"$1/$2"
  echo "$1/$2"
}

# `[registry]` の `global-min-publish-age` を `"<日数> days"` にした設定ファイルを置き、そのパスを出す。
#
# $1 置き場のディレクトリ
# $2 日数
publish_age_config_of() {
  config_of "$1" "$2-days.toml" "[registry]"$'\n'"global-min-publish-age = \"$2 days\""$'\n'
}

# 設定ファイルを渡す環境変数を付けて、コマンドを走らせる。
#
# $1 設定ファイルを渡す環境変数の名前
# $2 設定ファイル(`-` なら環境変数を付けず、検出器に既定の設定を読ませる)
# $3 以降 走らせるコマンド
run_with_config() {
  local variable="$1" config="$2"
  shift 2
  if [ "$config" = - ]; then
    "$@"
    return
  fi
  env "$variable=$config" "$@"
}

# cargo を走らせる使い捨てのクレートの置き場を作り、そのパスを出す。消すのは呼び出し側。
#
# Why(/tmp に作らない): cargo と rustup は走らせた場所より上の `.cargo/config.toml` / `rust-toolchain.toml` を読むので、
# 他人も書ける場所の下で走らせると、そこに置かれた設定で任意の実行ファイルが起動しうる。このリポジトリの `target/`
# (.gitignore にある)の下に作り、上の階層をこのリポジトリとその親(リポジトリを置いた側の場所)にする。
make_crate_workdir() {
  local target
  target="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || return 1
  target="$(CDPATH= cd -- "$target/../../.." && pwd -P && printf x)" || return 1
  target="${target%?x}/target"
  mkdir -p "$target" && mktemp -d "$target/cases.XXXXXX"
}

# 依存を持たないクレートを、空の src/lib.rs と Cargo.lock を添えて置く。`[workspace]` を置くのは、置き場より上の
# 階層の Cargo.toml(このリポジトリのものを含む)を cargo がワークスペースの根と取り違えないため。lock はネットワークを
# 使わずに作る(依存が無いので解決に index は要らない)。
#
# $1 クレートのディレクトリ
# $2 パッケージ名(省くと probe)
place_locked_crate() {
  mkdir -p "$1/src" || return 1
  printf '[package]\nname = "%s"\nversion = "0.1.0"\nedition = "2024"\n\n[workspace]\n' "${2:-probe}" >"$1/Cargo.toml"
  : >"$1/src/lib.rs"
  place_lockfile "$1"
}

# workspace の根に、ネットワークを使わずに Cargo.lock を作る(あれば作り直す)。依存が path だけなら解決に index は要らない。
#
# $1 workspace の根のディレクトリ(単独のクレートならそのディレクトリ)
place_lockfile() {
  (cd "$1" && cargo generate-lockfile --offline --quiet)
}

# 依存先のクレート `dep` を置き、クレートの Cargo.toml にそこへの path 依存を足す。Cargo.lock には触らないので、
# 先に lock があればその lock に無い依存になる。
#
# $1 依存を足すクレートのディレクトリ
# $2 依存先のクレートを置くディレクトリ
add_path_dep() {
  place_locked_crate "$2" dep || return 1
  printf '\n[dependencies]\ndep = { path = "%s" }\n' "$2" >>"$1/Cargo.toml"
}

# crate を置く。Cargo.toml は `[dependencies]` の節で終わり、依存は渡した行を並べる。src/lib.rs は空。
#
# $1 crate のディレクトリ
# $2 パッケージ名
# $3 以降 `[dependencies]` に並べる行
place_member() {
  local dir="$1" name="$2"
  shift 2
  mkdir -p "$dir/src" || return 1
  : >"$dir/src/lib.rs"
  printf '[package]\nname = "%s"\nversion = "0.1.0"\nedition = "2024"\n\n[dependencies]\n' "$name" >"$dir/Cargo.toml"
  [ "$#" -eq 0 ] && return 0
  printf '%s\n' "$@" >>"$dir/Cargo.toml"
}

# スクリプトの本文から、`<名前>="$(cat <<'<名前>'` で始まるヒアドキュメントの中身を出す。
#
# $1 スクリプトのパス
# $2 ヒアドキュメントの名前(変数名と区切りが同じもの)
heredoc_of() {
  awk -v name="$2" '
    $0 == name "=\"$(cat <<\047" name "\047" { inside = 1; next }
    $0 == name { inside = 0 }
    inside
  ' "$1"
}

# スクリプトの本文から、行の全体が `done <<'<名前>'`(字下げも後ろの文字も無い)の行で始まるヒアドキュメント(ループに読ませる表)の
# 中身を出す。中身は、その行の次の行から、行の全体が `<名前>` の行(区切り)の前の行まで。`<名前>="$(cat <<'<名前>'` で始まる
# ヒアドキュメント(`heredoc_of` が読むもの)は読まない。そうした行が無ければ何も出さず、2 つ以上あれば、それぞれの中身を
# 並べて出す。判定表が自分の表を読み直すときは、自分の置き場(`$here` など)から組んだ自分のパスを渡す。
#
# $1 スクリプトのパス
# $2 ヒアドキュメントの区切り
loop_heredoc_of() {
  awk -v name="$2" '
    $0 == "done <<\047" name "\047" { inside = 1; next }
    $0 == name { inside = 0 }
    inside
  ' "$1"
}

# スクリプトを写し、写しの中の `<名前>="$(cat <<'<名前>'` で始まるヒアドキュメントの中身を置き換える。
# そのヒアドキュメントが無ければ、そのまま写す。
#
# $1 写すスクリプトのパス
# $2 ヒアドキュメントの名前(変数名と区切りが同じもの)
# $3 置き換えた後の中身(1 行 1 件。空なら中身を空にする)
# $4 写しのパス
place_script_with_heredoc_body() {
  HEREDOC_BODY="$3" awk -v name="$2" '
    $0 == name "=\"$(cat <<\047" name "\047" {
      print
      if (ENVIRON["HEREDOC_BODY"] != "") print ENVIRON["HEREDOC_BODY"]
      inside = 1
      next
    }
    $0 == name { inside = 0 }
    !inside
  ' "$1" >"$4"
}

# pre-push の `run_check` の行が `bash harness/githooks/lib/<名前>.sh` か `"$BASH" harness/githooks/lib/<名前>.sh` で走らせる検査
# (`*-cases.sh` を除く)の名前(`.sh` を除いたもの)を、1 行 1 つで出す。pre-push を読めなければ、そのパスを標準エラーへ出して 1 を返す。
#
# $1 pre-push のパス
checks_run_by_pre_push_of() {
  local pre_push="$1" names name
  names="$(sed -nE 's#^[[:space:]]*run_check .* (bash|"\$BASH") harness/githooks/lib/([^ /"]+)\.sh([ "].*)?$#\2#p' "$pre_push")" ||
    { printf '%s を読めません\n' "$pre_push" >&2; return 1; }
  while IFS= read -r name; do
    case "$name" in
      '' | *-cases) continue ;;
    esac
    printf '%s\n' "$name"
  done <<<"$names"
}

# 根の下のディレクトリの直下の `*.sh`(`*-cases.sh`・`*-test.sh` を除く)のうち、使い方の行を持つものを、根からのパスで 1 行 1 つ出す。
# 使い方の行は、`# 使い方: ` に続けて書く形と、`# 使い方:`(後ろは空白だけ)の次の行に `#` と空白に続けて書く形の 2 つで、どちらも
# 書く中身は、`bash` と空白(省いてもよい)・`<そのディレクトリ>/`(省いてもよい)・`/` と空白を含まない `<名前>.sh`・後ろの引数の並び。
# 後ろの引数の並びは、拡張正規表現を渡せばそれに当たるもの(`.sh` の直後から行末までに当てる)、省けば空か空白で始まるもの。
# ファイルを読めなければ、そのパスを標準エラーへ出して 1 を返す。
#
# $1 根
# $2 根からのディレクトリ
# $3 後ろの引数の並びの拡張正規表現(省くと `( .*)?`)
checks_with_usage_line_of() {
  local dir="$2" file matched
  for file in "$1/$dir"/*.sh; do
    [ -f "$file" ] || continue
    case "$file" in
      *-cases.sh | *-test.sh) continue ;;
    esac
    matched="$(USAGE_SCRIPT_PATTERN="(bash[[:space:]]+)?(${dir//./\\.}/)?[^ /]+\\.sh(${3:-( .*)?})\$" awk '
      follows_heading && $0 ~ ("^#[[:space:]]+" ENVIRON["USAGE_SCRIPT_PATTERN"]) { print "yes"; exit }
      $0 ~ ("^# 使い方: " ENVIRON["USAGE_SCRIPT_PATTERN"]) { print "yes"; exit }
      { follows_heading = ($0 ~ /^# 使い方:[[:space:]]*$/) }
    ' "$file")" || { printf '%s を読めません\n' "$file" >&2; return 1; }
    [ -z "$matched" ] || printf '%s/%s\n' "$dir" "$(basename -- "$file")"
  done
  return 0
}

# 行の並びから空の行を除き、並べ替えて重複を除いて出す。
#
# $@ 行の並び(それぞれ改行を含んでよい)
sorted_unique_lines_of() {
  printf '%s\n' "$@" | grep -v '^$' | LC_ALL=C sort -u
}

# 表の行のうち、1 列目(`|` の前)が渡した値と一致する行の数を出す。表を読めなければ(パイプの容量を超える表で here-string の一時
# ファイルを書けないときなど)、何も出さずに 1 を返す。
#
# $1 表(1 行 1 つ)
# $2 1 列目の値
row_count_of() {
  local first count=0
  while IFS='|' read -r first _; do
    if [ "$first" = "$2" ]; then
      count=$((count + 1))
    fi
  done <<<"$1" || return 1
  echo "$count"
}

# 標準入力の表の行のうち、1 列目(最初の `|` の前)が渡した値と一致する最初の行の、残りの列(最初の `|` の後ろ)を出す。一致する行が
# 無ければ、何も出さずに 1 を返す。値はパターンとして読まない。残りが 1 列だけで行末が `|` なら、その `|` は出さない。
#
# $1 1 列目の値
row_rest_of() {
  local first rest
  while IFS='|' read -r first rest; do
    [ "$first" = "$1" ] || continue
    printf '%s\n' "$rest"
    return 0
  done
  return 1
}

# 拾ったものごとに、2 つの表の 1 列目に合わせて 1 行だけあるかを `C:<拾ったもの> <文>` のケースとして `report` し(期待は `1`、
# 判定は 2 つの表の行の数の和。表を読めなければ `表を読めない`)、最後に `report_cases_ran` で 1 件以上走ったかを出す。
# `cases-report.sh` を読んだ判定表から呼ぶ。
#
# $1 拾ったもの(1 行 1 つ。空の行は飛ばす)
# $2 表 1
# $3 表 2
# $4 ケース名の文
# $5 `report_cases_ran` に渡す名前
report_listed_once_cases() {
  local picked before=$cases_reported rows
  while IFS= read -r picked; do
    [ -n "$picked" ] || continue
    rows="$(row_count_of "$2"$'\n'"$3" "$picked")" || rows=表を読めない
    report 1 "$rows" "C:$picked $4"
  done <<<"$1"
  report_cases_ran "$5" "$before"
}

# 表の行ごとに、1 列目が拾ったものの 1 つかを `T:<1 列目> <文>` のケースとして `report` し(期待は `yes`)、最後に
# `report_cases_ran` で 1 件以上走ったかを出す。`cases-report.sh` を読んだ判定表から呼ぶ。
#
# $1 拾ったもの(1 行 1 つ)
# $2 表(1 行 1 つ。1 列目は `|` の前)
# $3 ケース名の文
# $4 `report_cases_ran` に渡す名前
report_picked_rows_cases() {
  local first before=$cases_reported listed
  while IFS='|' read -r first _; do
    listed=no
    grep -qxF -- "$first" <<<"$1" && listed=yes
    report yes "$listed" "T:$first $3"
  done <<<"$2"
  report_cases_ran "$4" "$before"
}

# 外す表(1 行 `<1 列目>|<理由>`)の行ごとに、理由を持つかを `X:<1 列目> 外す行は理由を持つ` のケースとして `report` し(期待は
# `yes`)、最後に `report_cases_ran` で 1 件以上走ったかを出す。`cases-report.sh` を読んだ判定表から呼ぶ。
#
# $1 外す表
# $2 `report_cases_ran` に渡す名前(省くと `excluded_checks`)
report_reasoned_rows_cases() {
  local first reason before=$cases_reported has_reason
  while IFS='|' read -r first reason; do
    has_reason=no
    [ -n "$reason" ] && has_reason=yes
    report yes "$has_reason" "X:$first 外す行は理由を持つ"
  done <<<"$1"
  report_cases_ran "${2:-excluded_checks}" "$before"
}

# 標準入力の照合の表(1 行 `期待|ケース名|置くもの`。ケース名の無い行は飛ばす)の行ごとに、置くものを新しい根へ置き
# (`place_scripts_from_line_names`)、その根を照らした判定(`reporting_verdict_of`)を期待と `report` で照らす。置けなければ
# (知らない行の名前に限らず)`表に知らない綴りがある` を判定にする。報告に出すケース名は、`@<英字>@` を戻したもの(`spelled_out`)。
# 行の無い表なら何も報告しないので、1 件以上走ったかは、呼ぶ側が表の後で `report_cases_ran` を呼んで確かめる。`cases-report.sh` を
# 読んだ判定表から呼ぶ。
#
# $1 照らして報告する関数(根と、表に書いたままのケース名を渡して呼ぶ)
# $2 行の名前を 1 つ受け取って行を出す関数(`place_scripts_from_line_names` に渡すもの)
# $3 根の置き場(行の順に `tree-1` から並べる。呼ぶたびに別のディレクトリを渡す)
report_placed_script_cases() {
  local expected label placements decision tree_count=0
  while IFS='|' read -r expected label placements; do
    [ -n "$label" ] || continue
    tree_count=$((tree_count + 1))
    decision="表に知らない綴りがある"
    if place_scripts_from_line_names "$2" "$placements" "$3/tree-$tree_count"; then
      decision="$(reporting_verdict_of "$1" "$3/tree-$tree_count" "$label")"
    fi
    report "$expected" "$decision" "$(spelled_out "$label")"
  done
}

# 根の下の lib の冒頭の `# 使う側` の一覧(読み方は `harness/githooks/lib/lib-users.sh` の冒頭の「一覧」)の項の名前を、根からの
# パスで 1 行 1 つ出す。ファイル名だけの項は、lib と同じディレクトリのファイルと読んで補う。一覧が無ければ何も出さない。lib を
# 読めなければ、そのパスを標準エラーへ出して 1 を返す。
#
# $1 根
# $2 lib の根からのパス
lib_users_of() {
  local lib_dir=.
  case "$2" in
    */*) lib_dir="${2%/*}" ;;
  esac
  awk -v lib_dir="$lib_dir" '
    function item_name_of(line,   rest, name_end, name) {
      if (index(line, "# - ") != 1) return ""
      rest = substr(line, 5)
      name_end = index(rest, ": ")
      if (name_end == 0) return ""
      name = substr(rest, 1, name_end - 1)
      if (name !~ /.\.sh$/) return ""
      return name
    }
    in_list {
      name = item_name_of($0)
      if (name != "") {
        print (index(name, "/") > 0 ? name : lib_dir "/" name)
        has_item = 1
        next
      }
      if (has_item && index($0, "#   ") == 1) next
      exit
    }
    $0 == "# 使う側" || index($0, "# 使う側(") == 1 { in_list = 1 }
  ' "$1/$2" || { printf '%s を読めません\n' "$1/$2" >&2; return 1; }
}

# `lib-users.sh` の表 `checked_libs`(1 行 1 つの `<lib の根からのパス>|<照らすディレクトリ>…`)のうち、1 列目が渡した lib の行の
# 照らすディレクトリを、1 行 1 つ出す。その行が無ければ何も出さない。
#
# $1 `lib-users.sh` のパス
# $2 lib の根からのパス
checked_lib_scan_dirs_of() {
  heredoc_of "$1" checked_libs | awk -F '|' -v lib="$2" '
    $1 == lib { field_total = split($2, dirs, " "); for (k = 1; k <= field_total; k++) print dirs[k] }
  '
}

# 環境を空にして bash を起こすスクリプト(既定のシェルオプションを尋ねる `harness/githooks/lib/inherited-shell-state.sh` など)を写し、
# 写しの、その bash を起こす綴り(`exec -c "$BASH"`)のすべてを、カレントディレクトリから見て無い相対パスの bash(`./no-such-dir/bash`)を
# 起こす綴りへ書き換える。写しは、`./no-such-dir` の無いカレントディレクトリで走らせると、書き換えた綴りの bash を起こせない。写し先の
# ディレクトリが無ければ作る。
#
# $1 写すスクリプトのパス
# $2 写しのパス
#
# 戻り値: 綴りがスクリプトに 1 つも無い・写せなければ 1
place_unstartable_empty_env_bash_copy() {
  mkdir -p "$(dirname -- "$2")" || return 1
  awk -v from='exec -c "$BASH"' -v to='exec -c "./no-such-dir/bash"' '
    {
      line = $0
      while ((at = index(line, from)) > 0) {
        line = substr(line, 1, at - 1) to substr(line, at + length(from))
        replaced = 1
      }
      print line
    }
    END { exit replaced ? 0 : 1 }
  ' "$1" >"$2"
}

# `lib-users.sh` の表 `checked_libs`(1 行 1 つの `<lib の根からのパス>|<照らすディレクトリ>…`)から、表の lib のディレクトリと
# 照らすディレクトリを、根からのパスで 1 行 1 つ、並べ替えて重複を除いて出す。`/` を含まない lib のパスからはディレクトリを
# 出さず、`|` の無い行からは照らすディレクトリを出さない。表が無ければ何も出さない。
#
# $1 `lib-users.sh` のパス
checked_lib_dirs_of() {
  heredoc_of "$1" checked_libs | awk -F '|' '
    match($1, /.*\//) { print substr($1, 1, RLENGTH - 1) }
    { field_total = split($2, dirs, " "); for (k = 1; k <= field_total; k++) print dirs[k] }
  ' | LC_ALL=C sort -u
}

# ディレクトリの直下の `*.sh` のうち、実体が通常のファイルのもの(シンボリックリンクはリンク先で見る)を、写し先のディレクトリへ写す。
# 写し先のディレクトリが無ければ作る。`*.sh` が 1 つも無ければ、写し先のディレクトリを作るだけで 0 を返す。写す元がディレクトリで
# なければ、そのパスを標準エラーへ出して 1 を返す。写すものは 1 回の `cp` にまとめて渡す。写せないものがあれば 1 を返す(写せた
# ものは写し先に残る)。
#
# $1 写す元のディレクトリ
# $2 写し先のディレクトリ
place_script_copies() {
  local file files=()
  if [ ! -d "$1" ]; then
    printf '%s はディレクトリではありません\n' "$1" >&2
    return 1
  fi
  mkdir -p "$2" || return 1
  for file in "$1"/*.sh; do
    [ -f "$file" ] || continue
    files+=("$file")
  done
  [ "${#files[@]}" -gt 0 ] || return 0
  cp -- "${files[@]}" "$2/" || return 1
}

# 渡したディレクトリごとに、元の根の下のその `*.sh` を、写し先の根の下の同じ根からのパスへ `place_script_copies` で写す。ディレクトリを
# 1 つも渡さなければ、そのことを標準エラーへ出し、何も写さずに 2 を返す。写せなければ、そこでやめて 1 を返す。
#
# $1   元の根
# $2   写し先の根
# $3.. 写すディレクトリ(根からのパス)
place_script_dir_copies() {
  local from="$1" to="$2" dir_from_root
  shift 2
  if [ "$#" -eq 0 ]; then
    echo 'place_script_dir_copies: 写すディレクトリを 1 つ以上渡してください' >&2
    return 2
  fi
  for dir_from_root in "$@"; do
    place_script_copies "$from/$dir_from_root" "$to/$dir_from_root" || return 1
  done
}

# `lib-users.sh` の表の lib と使う側の候補のディレクトリ(`checked_lib_dirs_of`)ごとに、元の根の下のそのディレクトリの `*.sh` を、
# 写し先の根の下の同じ根からのパスへ `place_script_copies` で写す。表のディレクトリが元の根の下に無ければ、そのパスを標準エラーへ
# 出して 1 を返す。写せなければ 1 を返す。
#
# $1 `lib-users.sh` のパス
# $2 元の根
# $3 写し先の根
place_checked_lib_dir_copies() {
  local dirs dir_from_root
  dirs="$(checked_lib_dirs_of "$1")" || return 1
  while IFS= read -r dir_from_root; do
    [ -n "$dir_from_root" ] || continue
    place_script_copies "$2/$dir_from_root" "$3/$dir_from_root" || return 1
  done <<<"$dirs"
}

# 設定ファイルの disallowed-macros / disallowed-methods / disallowed-types の配列に並ぶ項目を、1 行 1 つ、並べ替えて
# 重複を除いて出す。項目は文字列のままの path と、`{ path = "<path>", .. }` の path。行を前から、
# `<キー> = "<文字列>"`・`"<文字列>"`・`]`・`#` の順に読み、`path` 以外のキーの文字列(reason など)は飛ばし、
# 文字列の外の `]` で配列の終わり、`#` で行の終わりと読む。
#
# $1 設定ファイル
disallowed_items_of() {
  awk '
    /^[[:space:]]*disallowed[-_](macros|methods|types)[[:space:]]*=[[:space:]]*\[/ { inside = 1; sub(/^[^[]*\[/, "") }
    !inside { next }
    {
      line = $0
      while (match(line, /[A-Za-z_-]+[[:space:]]*=[[:space:]]*"([^"\\]|\\.)*"|"([^"\\]|\\.)*"|[]]|#/)) {
        token = substr(line, RSTART, RLENGTH)
        line = substr(line, RSTART + RLENGTH)
        if (token == "]") {
          inside = 0
          break
        }
        if (token == "#") break
        if (token ~ /^"/) {
          print substr(token, 2, length(token) - 2)
          continue
        }
        if (token !~ /^path[[:space:]]*=/) continue
        sub(/^[^"]*"/, "", token)
        print substr(token, 1, length(token) - 1)
      }
    }
  ' "$1" | LC_ALL=C sort -u
}

# パイプの容量（64KiB）のバイト数。
pipe_capacity_bytes=65536

# 改行を除いて 4 バイト以上の行なら、その行をこの回数並べるとパイプの容量（64KiB）を超える行数。
pipe_overflow_lines=20000

# バイト数を `pipe_capacity_bytes` と比べて、超えれば `容量を超える`、超えなければ `容量以下` を出す。
#
# $1 比べるバイト数（`wc -c` の出力のように前後に空白があってもよい）
bytes_against_pipe_capacity_of() {
  if [ "$(($1))" -gt "$pipe_capacity_bytes" ]; then
    echo 容量を超える
    return 0
  fi
  echo 容量以下
}

# 渡した行を、渡した回数だけ並べて出す。1 回ごとに改行で終える。
#
# $1 並べる回数
# $2 1 回に出す行。改行を含めば、その改行で分かれた複数の行を 1 回に出す
repeated_lines_of() {
  local count
  for ((count = 0; count < $1; count++)); do
    printf '%s\n' "$2"
  done
}

# 1 行を `pipe_overflow_lines` 回出す。
#
# $1 出す行
lines_past_pipe_capacity() {
  repeated_lines_of "$pipe_overflow_lines" "$1"
}

# 渡した行の並びを `repeated_lines_of` で `pipe_capacity_bytes / (<並びの字数> + 1) + 1` 回並べて出す。並べた全体(1 回ごとに
# 終える改行を含む)はパイプの容量(`pipe_capacity_bytes`)を超え、並びが ASCII なら、超える回数のうち最も少ない。
#
# $1 繰り返す行の並び(改行を含めば、その改行で分かれた複数の行を 1 回に出す)
rows_repeated_past_pipe_capacity_of() {
  repeated_lines_of "$((pipe_capacity_bytes / (${#1} + 1) + 1))" "$1"
}

# 根の下の `harness/githooks/lib/chained-conditions-cases.sh` に、渡した行を `lines_past_pipe_capacity` で並べて出し、
# 渡した終了コードで終わる偽物を置く。出す行は同じディレクトリの `chained-output.txt` に置き、偽物はそれを `cat` で出す。
# 置けなければ 1 を返す。
#
# $1 置く根
# $2 偽物が出す行
# $3 偽物の終了コード
place_chained_conditions_past_pipe_capacity() {
  lines_past_pipe_capacity "$2" | place_file_under "$1" harness/githooks/lib/chained-output.txt || return 1
  printf '%s\n' 'cat "${0%/*}/chained-output.txt"' "exit $3" |
    place_program "$1/harness/githooks/lib/chained-conditions-cases.sh"
}

# `cases-report.sh` を同じディレクトリから読み(読めなければ 1 で終わる)、`exit "$cases_failed"` で終わる判定表の中身を出す。
cases_report_table_body_of() {
  printf '%s\n' '#!/usr/bin/env bash' 'source "$here/cases-report.sh" || exit 1' 'exit "$cases_failed"'
}

# 名前が `z` を 200 字並べたディレクトリを根の下に 3 段重ね、その下に `<z を 200 字>-<n>-cases.sh`(n は 0〜339)の 340 本の
# 判定表を置く。中身はどれも `cases_report_table_body_of` が出すもの。置いた判定表のパスを 1 行 1 本で並べると、パイプの
# 容量(64KiB)を何倍も超える。名前が `z` で始まるので、根の直下の `.claude`・`.github`・`harness` の下の判定表より後ろに
# 並ぶ。置けなければ 1 を返す。
#
# $1 置く根
place_tables_past_pipe_capacity() {
  local dir="$1" component body n
  body="$(cases_report_table_body_of)" || return 1
  printf -v component '%200s' ''
  component="${component// /z}"
  for ((n = 0; n < 3; n++)); do
    dir="$dir/$component"
  done
  mkdir -p "$dir" || return 1
  for ((n = 0; n < 340; n++)); do
    printf '%s\n' "$body" >"$dir/$component-$n-cases.sh" || return 1
  done
}

# 出力のうち、当てる関数が選ぶ行がちょうど 1 行なら、その行を出して 0 を返す。選んだ行が 0 行・2 行以上なら
# `該当 <選んだ行数> 行` を出して 1 を返す。出力を読めなければ `出力を読めない` を出して 2 を返し、当てる関数が 0・1 以外で
# 終わる行があれば、選ぶ行があっても `当てる関数が <終了コード> で終わった`(終了コードは、最初に 0・1 以外で終わった行のもの)
# を出して 2 を返す。当てる関数は出力の行を先頭から順に、その行と対象のケース名を渡して呼び、0・1 以外で終わった行でやめる。
#
# $1 判定表・テストのスクリプトの出力
# $2 対象のケース名
# $3 当てる関数(行と対象のケース名を受け、その行を選ぶなら 0、選ばないなら 1 を返し、失敗したら 2 以上を返す。標準出力には
#    書かない)
case_line_of() {
  local output="$1" target="$2" matcher="$3" line matched="" hits=0 matcher_status=0
  while IFS= read -r line; do
    matcher_status=0
    "$matcher" "$line" "$target" || matcher_status=$?
    case "$matcher_status" in
      0)
        hits=$((hits + 1))
        matched="$line"
        ;;
      1) continue ;;
      *) break ;;
    esac
  done <<<"$output" || {
    echo 出力を読めない
    return 2
  }
  if [ "$matcher_status" -gt 1 ]; then
    echo "当てる関数が $matcher_status で終わった"
    return 2
  fi
  if [ "$hits" -ne 1 ]; then
    echo "該当 $hits 行"
    return 1
  fi
  printf '%s\n' "$matched"
}

# 行末が「空白 1 つと対象のケース名」なら 0、そうでなければ 1 を返す。
#
# $1 行
# $2 対象のケース名
is_report_line_of_case() {
  [[ "$1" == *" $2" ]]
}

# `case_line_of` で選んだ行の先頭の語を出す。選べなければ `case_line_of` の出力をそのまま出す。
#
# $1 判定表の出力
# $2 対象のケース名(当てる関数を渡すなら、その関数が受けるもの)
# $3 当てる関数(`case_line_of` の $3。省くと `is_report_line_of_case`)
verdict_of_case() {
  local line matcher="${3:-is_report_line_of_case}"
  if ! line="$(case_line_of "$1" "$2" "$matcher")"; then
    echo "$line"
    return 0
  fi
  echo "${line%% *}"
}

# `case_line_of`(当てる関数は `is_report_line_of_case`)で選んだ `cases-report.sh` の `report` の行から、その行が照らした判定を
# 出す。`NG   expected=<期待> got=<判定>  <ケース名>` の形の行なら `<判定>`(最初の ` got=` の後ろから、ケース名の前の空白 2 つ
# の前まで)、`ok   <期待> <ケース名>` の形の行なら(判定が期待と同じなので)`<期待>` から後ろの空白を除いたもの(`report` が
# 4 字に満たない期待の後ろに詰めた空白も除く)、どちらの形でもなければ行の先頭の語を出す。選べなければ `case_line_of` の出力を
# そのまま出す。`verdict_of_case` が出すのは `ok` / `NG` の別で、こちらは照らした値そのもの。
#
# $1 判定表の出力
# $2 対象のケース名
reported_decision_of_case() {
  local line target="$2" rest
  if ! line="$(case_line_of "$1" "$target" is_report_line_of_case)"; then
    printf '%s\n' "$line"
    return 0
  fi
  rest="${line%" $target"}"
  case "$rest" in
    'NG   expected='*' got='*)
      rest="${rest#* got=}"
      printf '%s\n' "${rest% }"
      ;;
    'ok   '*)
      rest="${rest#'ok   '}"
      printf '%s\n' "${rest%"${rest##*[! ]}"}"
      ;;
    *) printf '%s\n' "${line%% *}" ;;
  esac
}

# `case_line_of`(当てる関数は `is_report_line_of_case`)で対象のケースの報告の行を選び、その行に続く詳細の行(行頭が 7 字の
# 空白の行。次の行頭が 7 字の空白でない行の手前まで)を、行頭の 7 字を除いて 1 行ずつ出す。中身が空の詳細の行(字下げだけの行)は
# 空行として出し、詳細の行が無ければ何も出さない。選べなければ `case_line_of` の出力をそのまま出す。
#
# $1 写しの判定表の出力
# $2 対象のケース名
detail_lines_of_case() {
  local detail_indent='       ' line selected inside=no
  if ! selected="$(case_line_of "$1" "$2" is_report_line_of_case)"; then
    echo "$selected"
    return 0
  fi
  while IFS= read -r line; do
    if [[ "$line" != "$detail_indent"* ]]; then
      inside=no
      is_report_line_of_case "$line" "$2" && inside=yes
      continue
    fi
    [ "$inside" = yes ] || continue
    printf '%s\n' "${line#"$detail_indent"}"
  done <<<"$1"
}

# `detail_lines_of_case` が出す行を `; ` でつないだ 1 行で出す。詳細の行が無ければ空の 1 行を出す。選べなければ `case_line_of` の
# 出力をそのまま出す。詳細の行そのものが `; ` を含むと、つないだ境目の `; ` と見分けられず、先頭にある中身が空の詳細の行は
# 出ない(出す行は、最初の空でない詳細から始まる)。この 2 つを見分けるなら `detail_lines_of_case` で読む。
#
# $1 写しの判定表の出力
# $2 対象のケース名
details_of_case() {
  local line details=""
  detail_lines_of_case "$1" "$2" | {
    while IFS= read -r line; do
      details="${details:+$details; }$line"
    done
    printf '%s\n' "$details"
  }
}

# 2 つのファイルの違いを `diff -U0 -F` で読み、違いのまとまりごとに、その前で最も近い、渡した正規表現に当たる行(関数の行)のうち
# 正規表現に当たった部分と、消えた行(先頭に `-`)・足された行(先頭に `+`)を、`,` でつないだ 1 行を出す。まとまりの前に関数の行が
# 無ければ、消えた行と足された行だけを出す。`diff` が見出しに出した関数の行に正規表現が当たらなければ、当たった部分の代わりに
# `照らせない(<見出し>)` を出す。違いが無ければ `無し`、比べられなければ `比べられない` を出す(どちらのときも標準エラーには何も出さない)。
# GNU diff は見出しに、関数の行の行頭の空白を除いた先頭 40 バイト(その末尾の空白も除く)だけを出すので、行頭の空白に当てず、当たる
# 部分がその 40 バイトに収まる正規表現を渡す(GNU diff 3.10 で確かめた)。`diff` がバイナリとして比べるファイル(NUL を含むもの)は扱わない。
#
# $1 関数の行の正規表現(`diff -F` と `grep` に渡す。基本正規表現と拡張正規表現で同じ意味になる綴りにする)
# $2 元のファイル
# $3 照らすファイル
function_line_differences_of() {
  local function_line="$1" differences line heading matched differing_lines=()
  differences="$(LC_ALL=C diff -U0 -F "$function_line" -- "$2" "$3" 2>/dev/null)"
  case "$?" in
    0) echo 無し; return 0 ;;
    1) ;;
    *) echo 比べられない; return 0 ;;
  esac
  while IFS= read -r line; do
    case "$line" in
      '@@ '*' @@ '*)
        heading="${line#@@ * @@ }"
        matched="$(LC_ALL=C grep -o -- "$function_line" <<<"$heading" | head -n 1)"
        [ -n "$matched" ] || matched="照らせない($heading)"
        differing_lines+=("$matched")
        ;;
      [-+]*) differing_lines+=("$line") ;;
    esac
  done < <(LC_ALL=C sed '1,2d' <<<"$differences")
  (IFS=,; printf '%s\n' "${differing_lines[*]}")
}

# 渡した行の並びの各行を、書き換えるコマンドの最後の引数に 1 行ずつ渡して走らせる(出すものはコマンドが出すもののまま)。
# 最後の行が改行で終わっていてもいなくても同じに走らせ、空の並びではコマンドを走らせない。
#
# $1   行の並び
# $2   書き換えるコマンド(1 行を最後の引数に受け、書き換えた行を出す)
# $3.. 行の前にコマンドへ渡す引数
rewritten_lines_of() {
  local lines="$1" line
  shift
  [ -n "$lines" ] || return 0
  while IFS= read -r line; do
    "$@" "$line" </dev/null
  done <<<"${lines%$'\n'}"
}

# 渡した行の前に `! ` を付けた行と、後ろに ` !` を付けた行の 2 行を、この順に出す。
#
# $1 行
framed_pair_of() {
  printf '! %s\n%s !\n' "$1" "$1"
}

# 行が渡した頭で始まらなければ、その行を出す。始まれば何も出さない。頭は字として当てる(`*` などをパターンとして読まない)。
#
# $1 頭
# $2 行
line_unless_starting_with() {
  [[ "$2" == "$1"* ]] || printf '%s\n' "$2"
}

# 標準エラーの行を書き換える包みと、その包む先の検出器を、それぞれ `bash <パス>` で引数を渡さず標準入力を /dev/null にして走らせ、
# `exit=<包みの終了コード> <答えの名前>=<答え>` を出す。期待は、検出器の標準エラーの各行を書き換えるコマンドに渡して
# `rewritten_lines_of` で組む。答えは、期待が空なら `対照が空`、包みの標準エラーが期待と同じなら `yes`、ほかは `no`。
# 標準エラーは末尾の空行も含めて比べる。対照が空かを検出器の標準エラーでなく期待で決めるのは、行を落とす書き換えでは
# 検出器の標準エラーが空でなくても期待が空になり、そのとき何も出さない包みが期待と同じになるため。
# 書き換えるコマンドに `printf '%s\n'` を渡すと、期待は検出器の標準エラーそのもの(恒等の書き換え)になるので、包みが
# 書き換えずに標準エラーをそのまま流すこと(素通し)と、そのときの包みの終了コードを照らせる。
#
# 包みを直に照らす理由は `stream_lines_summary_of` の doc が持つ。標準エラーの行を書き換える写しで写しの判定表のケースが照らす
# のは、そのケースがその写しで `ok` にならないことなので、包みの書き換えが何も出さずに失敗しても、書き換えを誤っても(誤り方に
# よっては)、そのケースは正しく書き換えたときと同じく `ok` にならない。
#
# $1   答えの名前(`<名前>=<答え>` の名前)
# $2   標準エラーの行を書き換える包み
# $3   包む先の検出器
# $4   書き換えるコマンド(`rewritten_lines_of` の $2)
# $5.. 行の前にコマンドへ渡す引数
rewritten_stderr_summary_of() {
  local name="$1" wrapper="$2" detector="$3" wrapper_stderr wrapper_status detector_stderr expected answer=no
  shift 3
  wrapper_stderr="$(bash "$wrapper" </dev/null 2>&1 >/dev/null; status=$?; printf x; exit "$status")"
  wrapper_status=$?
  wrapper_stderr="${wrapper_stderr%x}"
  detector_stderr="$(bash "$detector" </dev/null 2>&1 >/dev/null; printf x)"
  detector_stderr="${detector_stderr%x}"
  expected="$(rewritten_lines_of "$detector_stderr" "$@"; printf x)"
  expected="${expected%x}"
  [ "$wrapper_stderr" = "$expected" ] && answer=yes
  [ -n "$expected" ] || answer=対照が空
  printf 'exit=%s %s=%s\n' "$wrapper_status" "$name" "$answer"
}

# 前後に文字を付ける包みと、その包む先の検出器を、`rewritten_stderr_summary_of` に答えの名前 `framed` と書き換えるコマンド
# `framed_pair_of` を渡して照らし、`exit=<包みの終了コード> framed=<答え>` を出す。照らし方と包みを直に照らす理由は
# `rewritten_stderr_summary_of` の doc が持つ。
#
# $1 前後に文字を付ける包み
# $2 包む先の検出器
framed_stderr_summary_of() {
  rewritten_stderr_summary_of framed "$1" "$2" framed_pair_of
}

# 渡した文字列を改行を足さずにそのまま標準エラーへ出し、渡した終了コードで終わるプログラムを `place_program` で置く。
# 置くパスのファイル名と同じ名前の export された関数があれば、先に呼んだシェルから消す(`drop_exported_function_named`)。
# 置けなければ 1 を返す。
#
# $1 置くパス
# $2 終了コード
# $3 標準エラーへ出す文字列
place_program_with_stderr_text() {
  drop_exported_function_named "${1##*/}"
  {
    printf 'printf %%s %q >&2\n' "$3"
    printf 'exit %s\n' "$2"
  } | place_program "$1"
}

# 渡した行を 1 行ずつ(最後の行も改行で終えて)標準エラーへ出し、渡した終了コードで終わるプログラムを
# `place_program_with_stderr_text` で置く。行を渡さなければ標準エラーへ何も出さない。置けなければ 1 を返す。
#
# $1   置くパス
# $2   終了コード
# $3.. 標準エラーへ出す行
place_program_with_stderr_lines() {
  local path="$1" status="$2" text=""
  shift 2
  [ "$#" -eq 0 ] || text="$(printf '%s\n' "$@"; printf x)"
  place_program_with_stderr_text "$path" "$status" "${text%x}"
}

# 置いてあるプログラムのシェバンの次に、標準入力から読んだ行を足す(シェバンの後ろにあった行は、足した行に続けてそのまま残す)。
# プログラムのファイル名と同じ名前の export された関数があれば、先に呼んだシェルから消す(`drop_exported_function_named`)。
# プログラムを読めない(無いときを含む)・書けなければ 1 を返す。
#
# $1 `place_program` で置いたプログラムのパス
add_lines_after_shebang() {
  drop_exported_function_named "${1##*/}"
  local rest
  rest="$(tail -n +2 -- "$1" && printf x)" || return 1
  { cat && printf '%s' "${rest%x}"; } | place_program "$1"
}

# 渡したプログラムを、渡した引数のまま `bash <プログラム> <引数>…` で走らせ、その終了コードで終わるプログラムを `place_program` で
# 置く。引数は空白・空文字列・展開される字を含んでよい。置くパスのファイル名と同じ名前の export された関数があれば、先に呼んだシェルから
# 消す(`drop_exported_function_named`)。置けなければ 1 を返す。
#
# $1   置くパス
# $2   走らせるプログラムのパス
# $3.. 走らせるプログラムへ渡す引数
place_program_running() {
  drop_exported_function_named "${1##*/}"
  local path="$1"
  shift
  { printf 'exec bash' && printf ' %q' "$@" && printf '\n'; } | place_program "$path"
}

# プログラムを `bash <パス>` で引数を渡さず標準入力を /dev/null にして走らせ、`exit=<終了コード> same=<答え>` を出す。答えは、
# 照らす出力(`stdout` なら標準出力、`stderr` なら標準エラー)が、渡した行を 1 行ずつ(最後の行も改行で終えて)並べたものと
# バイト単位で同じなら `yes`、ほかは `no`。行を渡さなければ、照らす出力が空なら `yes`。照らさないほうの出力は捨てる。照らす
# 出力の名前が `stdout`・`stderr` のどちらでもなければ、プログラムを走らせず、標準出力へ何も出さずに、そのことを標準エラーへ
# 1 行出して 2 を返す。
#
# Why(包みを直に照らす): 判定表の判定表が写しの判定表を通して照らすのは、写しのケースが `ok` になるかと、`NG` の行の `got=` に
# 出る照らした判定だけ。写しのケースが照らすのは包みの出力の一部(終了コードの別・標準エラーに理由の行があるかなど)なので、
# 包みが約束と違う終了コードを返しても、標準エラー・標準出力に行を足しても、壊さない包みと同じ判定に照らされることがあり、
# そのときは写しの判定表の判定からは包みが壊れたことを見分けられない。判定表の判定表は、包みをこの補助か `rewritten_stderr_summary_of`
# で直に走らせて照らす(包みが走らせる検出器を偽物にするときは、`place_wrapper_copy_over_fake_detector` で包みを別のツリーへ写し、
# 包みが走らせる位置に偽物を置く)。
# どちらの補助も渡したプログラムを引数無しで 1 つの終了コードの経路だけ走らせるので、引数のある経路でだけ壊した包みも、照らしていない
# 終了コードでだけ壊した包みも見分けない。引数のある経路は、包む先の標準出力をそのまま渡す包みなら
# `wrapper_with_arguments_summary_of` で、書き換える包みなら `wrapper_with_whole_stdout_summary_of` で照らす。
#
# $1   照らす出力の名前(`stdout` / `stderr`)
# $2   走らせるプログラム
# $3.. 照らす出力と比べる行
stream_lines_summary_of() {
  local stream="$1" program="$2" output status expected="" answer=no
  shift 2
  case "$stream" in
    stdout) output="$(bash "$program" </dev/null 2>/dev/null; status=$?; printf x; exit "$status")" ;;
    stderr) output="$(bash "$program" </dev/null 2>&1 >/dev/null; status=$?; printf x; exit "$status")" ;;
    *)
      printf 'stream_lines_summary_of: 照らす出力の名前は stdout か stderr にしてください(渡したもの: %s)\n' "$stream" >&2
      return 2
      ;;
  esac
  status=$?
  [ "$#" -eq 0 ] || expected="$(printf '%s\n' "$@"; printf x)"
  [ "${output%x}" = "${expected%x}" ] && answer=yes
  printf 'exit=%s same=%s\n' "$status" "$answer"
}

# 検出器を改名して包む形(`place_renamed_wrapper`)で、包みが走らせる位置(検出器と同じディレクトリの `wrapped-<ファイル名>`)の
# 根からのパスを出す。
#
# $1 検出器の根からのパス
renamed_wrap_target_of() {
  printf '%s/wrapped-%s\n' "$(dirname -- "$1")" "$(basename -- "$1")"
}

# 検出器を同じ名前で移して包む形(`place_moved_wrappers`)で、包みが走らせる位置(検出器のディレクトリの親の下の
# `wrapped/<ファイル名>`)の根からのパスを出す。
#
# $1 検出器の根からのパス
moved_wrap_target_of() {
  printf '%s/wrapped/%s\n' "$(dirname -- "$(dirname -- "$1")")" "$(basename -- "$1")"
}

# 包みを写しに置いた・引数付きで照らしたことを、`<写し>.<記録の名前>` へ `<写しのディレクトリの名前>/<包みの根からのパス>` の 1 行で
# 足す。ツリーの中には書かない。書けなければ 1 を返す。記録は `report_argued_wrapper_cases` が読む。
#
# $1   記録の名前(`placed-wrappers` / `argued-wrappers`)
# $2   写したツリー
# $3.. 包みの根からのパス
record_wrappers() {
  local record="$1" tree="$2" wrapper
  shift 2
  for wrapper in "$@"; do
    printf '%s/%s\n' "${tree##*/}" "$wrapper" >>"$tree.$record" || return 1
  done
}

# 写したツリーの検出器を `renamed_wrap_target_of` の位置へ改名し、元の位置に、標準入力から読んだ中身の包みを `place_program` で
# 置いて、`record_wrappers` で記録する。改名できない(検出器が無いなど)・置けない・記録できなければ 1 を返す。検出器と、それが
# 読み込む lib のどれかが、理由の行の頭を `$0` から組むなら使わない(改名で理由の行の綴りが変わる。そのときは `place_moved_wrappers`)。
#
# $1 写したツリー
# $2 検出器の根からのパス
place_renamed_wrapper() {
  mv -- "$1/$2" "$1/$(renamed_wrap_target_of "$2")" || return 1
  place_program "$1/$2" || return 1
  record_wrappers placed-wrappers "$1" "$2"
}

# 写したツリーの、同じディレクトリにある検出器を、それぞれ同じ名前のまま `moved_wrap_target_of` の位置(兄弟の `wrapped/`)へ
# 移し、検出器のディレクトリの `lib/` の `*.sh` を、移した先の隣の `lib/` へ `place_script_copies` で写す(写す元は写したツリーの
# 中)。最初に渡した検出器の元の位置に、標準入力から読んだ中身の包みを `place_program` で置き、残りの検出器の元の位置へ同じ包みを
# 写す。兄弟の `wrapped/` へ同じ名前で移すので、移した先の検出器が `../..` で読むファイルと、`$0` から組む名前は包む前と同じに
# なる。置いた包みは `record_wrappers` で記録する。移せない(検出器が無いときを含む)・写せない(検出器のディレクトリに `lib/` が
# 無いときを含む)・置けない・記録できなければ 1 を返す。
#
# $1   写したツリー
# $2.. 同じディレクトリにある検出器の根からのパス(1 つ以上)
place_moved_wrappers() {
  local tree="$1" first="$2" detector target first_target
  shift
  for detector in "$@"; do
    target="$tree/$(moved_wrap_target_of "$detector")"
    mkdir -p "$(dirname -- "$target")" || return 1
    mv -- "$tree/$detector" "$target" || return 1
  done
  first_target="$(moved_wrap_target_of "$first")"
  place_script_copies "$tree/$(dirname -- "$first")/lib" "$tree/$(dirname -- "$first_target")/lib" || return 1
  place_program "$tree/$first" || return 1
  for detector in "${@:2}"; do
    cp -- "$tree/$first" "$tree/$detector" || return 1
  done
  record_wrappers placed-wrappers "$tree" "$@"
}

# 包みを置いたツリーの包みを、写す先のツリーの同じパスへ写し、写す先のツリーの包みが走らせる位置(包む先のパスを出すコマンドに
# 包みの根からのパスを渡して出したもの)に、渡した行を標準エラーへ出して渡した終了コードで終わる偽の検出器を
# `place_program_with_stderr_lines` で置く。包みを置いたツリーは変えない。写せない(包みを置いたツリーに包みが無いときを含む)・
# 置けなければ 1 を返す。
#
# $1   包む先のパスを出すコマンド(`renamed_wrap_target_of` / `moved_wrap_target_of`)
# $2   包みを置いたツリー
# $3   写す先のツリー
# $4   包みの根からのパス
# $5   偽の検出器の終了コード
# $6.. 偽の検出器が標準エラーへ出す行
place_wrapper_copy_over_fake_detector() {
  local target_of="$1" from="$2" to="$3" wrapper="$4" status="$5" target
  shift 5
  target="$("$target_of" "$wrapper")" || return 1
  mkdir -p "$(dirname -- "$to/$wrapper")" || return 1
  cp -- "$from/$wrapper" "$to/$wrapper" || return 1
  place_program_with_stderr_lines "$to/$target" "$status" "$@"
}

# `place_wrapper_copy_over_fake_detector` で包みを写して偽の検出器を置き、その偽の検出器のシェバンの次に、標準入力から読んだ行を
# `add_lines_after_shebang` で足す。写せない(包みを置いたツリーに包みが無いときを含む)・置けない・足せなければ 1 を返す。
#
# $1.. `place_wrapper_copy_over_fake_detector` に渡す引数
place_wrapper_copy_over_fake_detector_with_added_lines() {
  local target_of="$1" to="$3" wrapper="$4" target
  place_wrapper_copy_over_fake_detector "$@" || return 1
  target="$("$target_of" "$wrapper")" || return 1
  add_lines_after_shebang "$to/$target"
}

# `place_wrapper_copy_over_fake_detector_with_added_lines` で包みを写して偽の検出器を置き、その偽の検出器を、受け取った引数の数と
# 引数を 1 行ずつ標準出力へ出してから、渡した行を標準エラーへ出して渡した終了コードで終わるものにする。写せない(包みを置いた
# ツリーに包みが無いときを含む)・置けない・行を足せなければ 1 を返す。
#
# $1.. `place_wrapper_copy_over_fake_detector` に渡す引数
place_wrapper_copy_over_argument_printing_fake_detector() {
  place_wrapper_copy_over_fake_detector_with_added_lines "$@" <<<'printf '"'"'%s\n'"'"' "$#" "$@"'
}

# `printf` の書式文字列として読むと、字のままと違うものになる行。`wrapper_with_arguments_summary_of` の偽の検出器の行に混ぜると、
# 受けた標準エラーを `printf '%s'` でなく書式文字列として出す包みを見分けられる。
printf_format_line='書式の字 %d と \n を含む行'

# 引数付きで走らせて照らす補助が包みに渡す引数(空白を含むものと空文字列)と、`place_wrapper_copy_over_argument_printing_fake_detector`
# の偽の検出器がそれを受けて標準出力へ出す、引数の数と引数を 1 行ずつ改行で終えて並べたもの。
wrapper_arguments=('a b' '')
printf -v wrapper_argument_text '%s\n' "${#wrapper_arguments[@]}" "${wrapper_arguments[@]}"

# 包みを `place_wrapper_copy_over_argument_printing_fake_detector` で偽の検出器の上へ写し、`wrapper_arguments` を渡して
# 走らせ、`標準出力 <答え>・標準エラー <答え>`(どちらも `stream_lines_summary_of` の答え)を出す。包みは、標準出力を照らすときと
# 標準エラーを照らすときに 1 回ずつ、写す先のツリーの直下に `place_program_running` で置いた `run.sh` を通して走らせる。写せない
# (包みを置いたツリーに包みが無いときを含む)・置けない・照らしたことを `record_wrappers` で記録できなければ、標準出力へ何も出さずに
# 1 を返す。
#
# 偽の検出器は、`wrapper_argument_text` を標準出力へ、渡した行を標準エラーへ出し、渡した終了コードで終わる。偽の検出器の標準出力を
# そのまま渡す包みは、期待の標準出力の先頭の引数の数と引数の行を組む `wrapper_with_arguments_summary_of` で照らす。
#
# 見分けるのは、渡した終了コードと引数 2 つの組での壊れ方だけで、照らしていない終了コード・引数の数でだけ壊した包みは見分けない。
# 呼ぶ側の表の行が指す写しを取り違えて別の包みを照らしても、その包みの約束が同じ組で同じなら見分けない。
#
# $1   包む先のパスを出すコマンド(`renamed_wrap_target_of` / `moved_wrap_target_of`)
# $2   包みを置いたツリー
# $3   写す先のツリー
# $4   包みの根からのパス
# $5   偽の検出器の終了コード
# $6   期待の標準出力の全体(どの行も、最後の行と空行も改行で終える。行が無ければ空文字列)
# $7   期待の標準エラーの全体(書き方は $6 と同じ)
# $8.. 偽の検出器が標準エラーへ出す行
wrapper_with_whole_stdout_summary_of() {
  local target_of="$1" from="$2" to="$3" wrapper="$4" status="$5" expected_stdout="$6" expected_stderr="$7"
  shift 7
  place_wrapper_copy_over_argument_printing_fake_detector "$target_of" "$from" "$to" "$wrapper" "$status" "$@" || return 1
  place_program_running "$to/run.sh" "$to/$wrapper" "${wrapper_arguments[@]}" || return 1
  record_wrappers argued-wrappers "$from" "$wrapper" || return 1
  printf '標準出力 %s・標準エラー %s\n' \
    "$(stream_lines_summary_of stdout "$to/run.sh" ${expected_stdout:+"${expected_stdout%$'\n'}"})" \
    "$(stream_lines_summary_of stderr "$to/run.sh" ${expected_stderr:+"${expected_stderr%$'\n'}"})"
}

# 期待の標準出力の先頭に `wrapper_argument_text` を足して `wrapper_with_whole_stdout_summary_of` を呼ぶ。出すもの・終了コードと、
# 仕組みと、見分けない壊し方はその doc。
#
# $1〜$5 `wrapper_with_whole_stdout_summary_of` の $1〜$5
# $6     期待の標準出力のうち、引数の行の後に続く分(書き方は `wrapper_with_whole_stdout_summary_of` の $6 と同じ)
# $7..   `wrapper_with_whole_stdout_summary_of` の $7 から後ろ
wrapper_with_arguments_summary_of() {
  wrapper_with_whole_stdout_summary_of "${@:1:5}" "$wrapper_argument_text$6" "${@:7}"
}

# 判定表の判定表が `run_in_parallel_per_tree` で走らせた写し(置き場の直下の `<写し>.out` があるもの)の包みを、引数付きで照らしたかの
# ケースを `report` する。名前が `.` で始まる写しも見る。呼ぶ側の `dotglob` は変えない。`cases-report.sh` を読んだ判定表から、
# 引数付きのケースをすべて走らせた後に呼ぶ。0 を返す。
# - T:<写し>/<包みの根からのパス>: 写しに置いた包み(`place_renamed_wrapper`・`place_moved_wrappers` の記録)は、
#   `wrapper_with_whole_stdout_summary_of`(`wrapper_with_arguments_summary_of` を含む)で照らした包みの 1 つ
# - C:<写し>: 包みを置いた記録の無い写しは、包みを置かない写しの表に 1 行だけある
# - T:<写し>・X:<写し>: 表の写しは、包みを置いた記録の無い写しで、理由を持つ
#
# 2 つの補助を通さずに置いた包みは記録に出ない。写しの包みがそれだけなら C が落ちるが、補助で置いた包みもある写しでは見分けない。
# 照らしたのが、どの終了コードの経路かは見ない。包みを置く判定表の判定表がこの関数を呼び忘れても、知らせるものは無い。
# 包みを置かない写しの表が空なら NG になる。
#
# $1 写しの置き場のディレクトリ
# $2 包みを置かない写しの表(1 行 `<写しのディレクトリの名前>|<包みを置かない理由>`)
report_argued_wrapper_cases() {
  local placed argued output copy unwrapped
  placed="$(shopt -s dotglob; cat -- "$1"/*.placed-wrappers)" || placed="${placed:+$placed$'\n'}包みを置いた記録を読めない"
  argued="$(shopt -s dotglob; cat -- "$1"/*.argued-wrappers)"
  unwrapped="$(
    shopt -s dotglob
    for output in "$1"/*.out; do
      [ -e "$output" ] || continue
      copy="${output%.out}"
      [ -s "$copy.placed-wrappers" ] || printf '%s\n' "${copy##*/}"
    done
  )"
  report_picked_rows_cases "$argued" "$placed" '写しに置いた包みは、引数付きで照らした包み' 写しに置いた包み
  report_listed_once_cases "$unwrapped" "$2" '' '包みを置いた記録の無い写しは、包みを置かない写しの表に 1 行だけある' 包みを置いた記録の無い写し
  report_picked_rows_cases "$unwrapped" "$2" '包みを置かない写しの表の写しは、包みを置いた記録の無い写し' 包みを置かない写しの表
  report_reasoned_rows_cases "$2" 包みを置かない写しの表の理由
}

# 包みの中身の前半の 4 行を出す。4 行は、包む先を受け取った引数のまま走らせ、その標準出力はそのまま流し、標準エラーを `errors` に、
# 終了コードを `status` に受ける(標準エラーの末尾の改行も落とさない)。後半(`errors` と `status` で何をするか)は呼ぶ側が続ける。
#
# $1 包む先を包みのディレクトリから指すパス(bash の式を含んでよい。引用せずにそのまま埋める)
stderr_capturing_head_lines_of() {
  printf '%s\n' 'exec 3>&1' \
    'errors="$(bash "$(dirname -- "${BASH_SOURCE[0]}")/'"$1"'" "$@" 2>&1 >&3 3>&-; status=$?; printf x; exit "$status")"' \
    'status=$?' 'errors="${errors%x}"'
}

# パイプの容量を超える here-string を bash が書く一時ファイルを書けなくしたうえで、渡したコマンドをサブシェルで
# 1 回走らせ、その標準出力を返す（標準エラーは捨てる）。bash 5.1 より前では、大きさによらず here-string と
# ヒアドキュメントがすべて一時ファイルを通るので、どれも失敗する。書けなくするのは `ulimit -f 0` で、`trap '' XFSZ` は、
# 書く側を SIGXFSZ で落とさず、リダイレクトの失敗（終了コード 1）にするため。制限はコマンドがファイルへ書くもの
# すべてに掛かる（0 バイトで作る・切り詰めるのは通る）。標準出力が通常のファイルだとそこへの書き込みも失敗するので、
# 標準出力はコマンド置換かパイプで受ける。サブシェルで走らせるので、コマンドが立てた `cases_failed` などの変数は
# 呼んだ側へ戻らない。上限を掛けられなければ、コマンドを走らせずに 1 で終わる。
#
# $@ 走らせるコマンドと引数
with_unwritable_here_string() (
  trap '' XFSZ
  ulimit -f 0 || exit 1
  "$@" 2>/dev/null
)

# 渡したコマンドを、`ulimit` の上限を 1 つ(ソフトとハードの両方に)掛けたサブシェルで走らせる。上限はコマンドと、それが起こすプロセスのそれぞれに掛かり、
# 呼んだ側のシェルの上限は変えない。標準出力・標準エラー・終了コードはコマンドのもの。上限を掛けられなければ、コマンドを走らせず、
# `<上限の言い方>を掛けられない` を標準エラーの最後の行へ出して 3 で終わる。
#
# $1   `ulimit` の選択肢(`-t` など)
# $2   上限の言い方(理由の行に出す。`CPU 時間の上限(5 秒)` など)
# $3   上限(`ulimit` に渡す値)
# $4.. 走らせるコマンドと引数
run_within_resource_limit() (
  if ! ulimit "$1" "$3"; then
    printf '%sを掛けられない\n' "$2" >&2
    exit 3
  fi
  shift 3
  "$@"
)

# 渡したコマンドを、CPU 時間の上限を掛けて走らせる(`run_within_resource_limit`)。上限を超えたプロセスは止まる。上限を掛けられない
# ときの理由の行は `CPU 時間の上限(<上限> 秒)を掛けられない`。
#
# $1   上限(秒)
# $2.. 走らせるコマンドと引数
run_within_cpu_seconds() {
  run_within_resource_limit -t "CPU 時間の上限($1 秒)" "$@"
}

# 渡したコマンドを、書けるファイルの大きさの上限を渡した値にしたサブシェルで走らせる。上限の掛け方と、掛けられないときの終わり方は、
# 値のほかは `with_unwritable_here_string` と同じで、掛け方の理由はその doc が持つ。上限は here-string の一時ファイルに限らず、
# コマンドとその子が書くすべての通常のファイルに 1 つずつ掛かる。標準出力と標準エラーは、どちらも上限の外の `cat` がパイプで受けるので、
# 呼ぶ側はそれぞれを通常のファイルへ書いてよい。呼ぶ側が `pipefail` を立てていれば、`cat` が落ちない限りコマンドの終了コードが返る。
#
# $1   上限(`ulimit -f` の値。1024 バイト単位)
# $2.. 走らせるコマンドと引数
run_with_file_size_limit() {
  { (
    trap '' XFSZ
    ulimit -f "$1" || exit 1
    shift
    "$@"
  ) 2>&1 1>&3 3>&- | cat >&2; } 3>&1 | cat
}

# 渡したコマンドを、書けるファイルの大きさの上限を 0 にして走らせる(`run_with_file_size_limit`)。上限はコマンドが書くすべての通常の
# ファイルに掛かる(名前の temp_files はそれを指す)。
#
# $@ 走らせるコマンドと引数
run_with_unwritable_temp_files() {
  run_with_file_size_limit 0 "$@"
}

# 書けるファイルの大きさを限った(`run_with_file_size_limit`)bash で、渡した文字列の here-string を読めるか。呼ぶ側が `pipefail` を
# 立てていれば、その bash の終了コードで答える。
#
# $1 上限(`run_with_file_size_limit` の $1)
# $2 here-string に渡す文字列
here_string_readable_with_file_size_limit() {
  run_with_file_size_limit "$1" bash -c ': <<<"$1"' _ "$2" >/dev/null 2>&1
}

# 一時ファイルを書けなくした bash で、渡した文字列の here-string を読めるか。答え方は `here_string_readable_with_file_size_limit` と同じ。
#
# $1 here-string に渡す文字列
here_string_readable_without_temp_files() {
  here_string_readable_with_file_size_limit 0 "$1"
}

# 一時ファイルを書けなくした(`run_with_unwritable_temp_files`)bash に `BASH_COMPAT=50` を付けて、渡した引数で走らせる。
# 標準入力・標準出力・標準エラーと終了コードは `run_with_unwritable_temp_files` と同じ。
#
# $@ その bash に渡す引数
run_compat50_bash_with_unwritable_temp_files() {
  run_with_unwritable_temp_files env BASH_COMPAT=50 bash "$@"
}

# `run_compat50_bash_with_unwritable_temp_files` の bash で、1 行のヒアドキュメントを読めるか。呼ぶ側が `pipefail` を
# 立てていれば、その bash の終了コードで答える。
heredoc_readable_in_compat50_without_temp_files() {
  run_compat50_bash_with_unwritable_temp_files -c $': <<\'E\'\nx\nE' >/dev/null 2>&1
}

# 環境に `BASHOPTS=<オプション>` を付けて起こした bash が、そのオプションを立てて走るか。立てて走れば 0、そうでなければ 0 以外を返す。
# 前提が成り立たずに飛ばすケースの行は `report_skipped_bashopts_cases` で出す。
#
# $1 `shopt` のオプションの名前
# $2 確かめる bash(省くと PATH の `bash`)
shell_option_inherited_from_bashopts() {
  env BASHOPTS="$1" "${2:-bash}" -c 'shopt -q "$1"' _ "$1" >/dev/null 2>&1
}

# `shell_option_inherited_from_bashopts` が成り立たずにケースを走らせないとき、渡したケース名ごとに、その理由で飛ばしたことの行を
# `report_skipped_cases` で出す。終了コードは `report_skipped_cases` のもの。オプションの名前が空なら、そのことを標準エラーへ出し、
# 何も出さずに 2 を返す。
#
# $1   `shopt` のオプションの名前
# $2.. ケース名
report_skipped_bashopts_cases() {
  local option="${1:-}"
  if [ -z "$option" ]; then
    echo "report_skipped_bashopts_cases: 空でないオプションの名前を渡してください" >&2
    return 2
  fi
  shift
  report_skipped_cases "BASHOPTS=$option を付けて起こした bash が $option を立てて走る、が成り立たない" "$@"
}

# `shell_option_inherited_from_bashopts` のオプションを nocasematch に決めたもの。
#
# $1 確かめる bash(省くと PATH の `bash`)
nocasematch_inherited_from_bashopts() {
  shell_option_inherited_from_bashopts nocasematch "$@"
}

# `report_skipped_bashopts_cases` のオプションを nocasematch に決めたもの。
#
# $@ ケース名
report_skipped_nocasematch_cases() {
  report_skipped_bashopts_cases nocasematch "$@"
}

# `shopt -p` の出力から `compat<数字>` の行を除く。
#
# 標準入力: `shopt -p` の出力
without_compat_lines() {
  awk '$3 !~ /^compat[0-9]+$/'
}

# `shopt -p` か `set +o` の出力のうち、既定と値の違うオプションの名前を、並べ替えて `,` でつないで出す(`compat<数字>` の行は両側から
# 除く)。既定に無い行・既定にあって渡した出力に無い行も、違うものに数える。
#
# $1 既定の、同じコマンドの出力
# $2 照らす出力
differing_options_of() {
  LC_ALL=C comm -3 <(without_compat_lines <<<"$1" | LC_ALL=C sort) <(without_compat_lines <<<"$2" | LC_ALL=C sort) |
    awk '{ print $3 }' | grep -v '^$' | LC_ALL=C sort -u | paste -sd ',' -
}

# 既定と違うオプションの名前の並びを、照らす答えの形 `<数> 個(<名前>,…)` で出す。1 つも無ければ `無し`。
#
# $1 `differing_options_of` の出力
differing_answer_of() {
  local names="$1" count
  if [ -z "$names" ]; then
    echo 無し
    return 0
  fi
  count="$(tr ',' '\n' <<<"$names" | wc -l)"
  printf '%s 個(%s)\n' "${count//[[:space:]]/}" "$names"
}

# 既定で立っていない `set -o` のオプションのうち、次を除いたすべての名前を、既定の `set +o` の出力の順に `:` でつないで出す
# (`SHELLOPTS` に並べて起こす並び)。1 つも無ければ空の行を出す。
# - `noexec`・`onecmd`: 立てて起こすと、起こされたスクリプトは何も走らせない・最初の行だけを読んで終わるので、スクリプトの中からは
#   戻せない
# - `emacs`: `vi` と片方しか立たない(`SHELLOPTS` の後に並べたほうが立つ)ので、`vi` だけを並べる
# - `posix`: `allexport` の後ろに並べると、posix が代入する `POSIXLY_CORRECT` が export され、それを環境に持って起こされた子の bash は
#   posix のほかに `SHELLOPTS` のオプションを立てない
#
# $1 既定の `set +o` の出力(環境を空にして起こした bash の答え)
raised_set_options_of() {
  awk -v unlisted='^(noexec|onecmd|emacs|posix)$' '$2 == "+o" && $3 !~ unlisted { print $3 }' <<<"$1" | paste -sd ':' -
}

# 渡した値を返すだけの、その名前の export された関数を受け継がせる環境の `<名前>=<値>` を出す。
#
# $1 関数の名前
# $2 関数が返す値(省くと 0)
returning_function_entry_of() {
  printf 'BASH_FUNC_%s%%%%=() { return %s; }\n' "$1" "${2:-0}"
}

# 何もしない(`:` だけの)export された関数を受け継がせる環境の綴り `BASH_FUNC_<名前>%%=() { :; }` を出す。
#
# $1 関数の名前(`a*` のようなパターンの字も、字のまま入れる)
silent_function_entry_of() {
  printf 'BASH_FUNC_%s%%%%=() { :; }\n' "$1"
}

# 引数をそのまま組み込みの `command` へ渡すだけの、export された関数 `command` を受け継がせる環境の `<名前>=<値>` を出す。
passing_command_entry() {
  printf '%s\n' 'BASH_FUNC_command%%=() { builtin command "$@"; }'
}

# 引数をそのまま同じ名前のプログラムへ `command` で渡すだけの、export された関数を受け継がせる環境の綴り
# `BASH_FUNC_<名前>%%=() { command <名前> "$@"; }` を出す。
#
# $1 関数の名前(渡す先のプログラムの名前)
passing_function_entry_of() {
  printf 'BASH_FUNC_%s%%%%=() { command %s "$@"; }\n' "$1" "$1"
}

# 渡した文の `@<英字>@`(`@cd@`・`@skip@` など)を、前後の `@` を外した綴りに戻して出す。字句で照らす判定表は、照らす綴りを
# フィクスチャ・ケース名にこの形で書き、自分の行が照らす側に掛からないようにする。
#
# $1 戻す文
spelled_out() {
  local text="$1" spelled="" marked
  while [[ "$text" =~ @([A-Za-z]+)@ ]]; do
    marked="${BASH_REMATCH[0]}"
    spelled+="${text%%"$marked"*}${BASH_REMATCH[1]}"
    text="${text#*"$marked"}"
  done
  printf '%s\n' "$spelled$text"
}

# 根の下の `*.sh` を、1 行 1 本で並べて出す。根の下の `.git`・`target`・`node_modules` の下は見ない(根の名前は問わない)。
# find か sort が落ちれば、途中まで出していても 0 以外を返す。改行を含むパスの `*.sh` があれば、1 行 1 本で並べられないので、
# そのパスを標準エラーへ出して 0 以外を返す。
#
# $1 探す根
shell_scripts_of() (
  set -o pipefail
  find "$1" -mindepth 1 \( -name .git -o -name target -o -name node_modules \) -prune -o -type f -name '*.sh' -print \
    -path $'*\n*' -exec sh -c 'printf "shell_scripts_of: パスに改行を含むので 1 行 1 本で並べられない: %s\n" "$@" >&2; exit 1' sh {} + |
    LC_ALL=C sort
)

# 根の下の判定表・テストのスクリプト(名前が `*-cases.sh` / `*-test.sh` の `*.sh`)を、1 行 1 本で並べて出す。見ない場所は
# `shell_scripts_of` と同じ。1 本も無ければ何も出さずに 0 を返す。`*.sh` を一覧にできなければ 0 以外を返す。
#
# $1 探す根
case_scripts_of() {
  local scripts script
  scripts="$(shell_scripts_of "$1")" || return 1
  while IFS= read -r script; do
    case "$script" in
      *-cases.sh | *-test.sh) printf '%s\n' "$script" ;;
    esac
  done <<<"$scripts"
}

# 根の下の `*.sh` の一覧(`shell_scripts_of`)に、渡したパスがすべて入っていれば `範囲にある`、1 つでも無ければ `範囲に無い`、一覧を
# 出せない・件数を確かめられなければ `一覧を出せなかった` を出す。`cases-report.sh` を読んだ判定表から呼ぶ。
#
# $1   探す根
# $2.. 根からのパス(1 つ以上。同じパスを 2 回渡さない)
shell_script_range_answer_of() {
  local root="$1" scripts count path patterns=()
  shift
  for path in "$@"; do
    patterns+=(-e "$root/$path")
  done
  scripts="$(shell_scripts_of "$root")" && count="$(selected_line_count_of -xF "${patterns[@]}" <<<"$scripts")" || {
    echo "一覧を出せなかった"
    return 0
  }
  [ "$count" = "$#" ] || {
    echo "範囲に無い"
    return 0
  }
  echo "範囲にある"
}

# 前提が成り立たずにケースを走らせないとき、渡したケース名ごとに `skip <ケース名>(<理由>ので飛ばした)` の行を出す。
# 行頭の `skip ` は CI が数えて判定表を失敗にする(`harness/githooks/lib/check-tally.sh` の `relay_rejecting_skipped_cases`)ので、
# 飛ばしの行はこの関数だけが作る(ほかの場所で行頭が skip 系になる文字列を書くと
# `harness/githooks/lib/skipped-case-lines-cases.sh` が落とす)。`cases_reported`・`cases_failed` は変えない。
# 理由が空か、ケース名が 1 つも無ければ、そのことを標準エラーへ出し、何も出さずに 2 を返す。
#
# $1   理由(後ろに「ので飛ばした」が付く)
# $2.. ケース名
report_skipped_cases() {
  local reason="${1:-}" label arguments_missing=no
  [ -z "$reason" ] && arguments_missing=yes
  [ "$#" -lt 2 ] && arguments_missing=yes
  if [ "$arguments_missing" = yes ]; then
    echo "report_skipped_cases: 空でない理由と、1 つ以上のケース名を渡してください" >&2
    return 2
  fi
  shift
  for label in "$@"; do
    printf 'skip %s(%sので飛ばした)\n' "$label" "$reason"
  done
}

# テストのスクリプト(`*-test.sh`)がケースの期待と実際が食い違ったときに出す行 `FAIL <ケース名>: <理由>` を出し、0 で終わる。
# 理由を省くか空で渡せば `FAIL <ケース名>` を出す。ケース名と理由はそのまま出すので、改行を含めば続きは次の行に分かれ、この関数が
# 行頭に `FAIL` を付けるのは最初の行だけ。
# 行頭の `FAIL` は pre-push が数えて検査を失敗にする(`harness/githooks/lib/check-tally.sh` の `relay_rejecting_failed_tests`)ので、
# テストのスクリプトの食い違ったケースの行はこの関数で出す(外れた書き方は `harness/githooks/lib/failed-test-lines-cases.sh` が
# 落とす。規則はその冒頭)。食い違ったケースの件数は呼ぶ側が数える。
#
# $1 ケース名
# $2 食い違った理由(省いてよい)
failed_test_line_of() {
  printf 'FAIL %s%s\n' "$1" "${2:+: $2}"
}

# 対象のケース名が、飛ばしうるケース名の一覧にあり、判定表の出力がそのケースの飛ばしの行(`report_skipped_cases` が出す、
# `skip <ケース名>(` で始まる行)を持てば 0 を、そうでなければ 1 を返す。
#
# $1 判定表の出力
# $2 飛ばしうるケース名の一覧(1 行 1 つ)
# $3 対象のケース名
is_skipped_case_in_output() {
  local line_start
  grep -qxF -- "$3" <<<"$2" || return 1
  line_start="$(spelled_out "@skip@ $3(")"
  [[ $'\n'"$1" == *$'\n'"$line_start"* ]]
}

# 渡したコマンドを、ツリーと組み方の組ごとに `<コマンド> <ツリー> <組み方>` で同時に走らせ、すべての組が終わってから返る。
# 組ごとに標準出力を `<ツリー>.out`、標準エラーを `<ツリー>.err` に書き、すべての組が終わってから、組を渡した順に `.err` の中身を
# 標準エラーへ出す(`.err` が無い組は出さない)。標準出力へは何も出さない。組の終了コードは見ずに 0 を返す。組の標準入力は、
# 非対話の bash が非同期のコマンドに渡す /dev/null。`<ツリー>.out` を作れない組(親のディレクトリが無いなど)は走らず、bash が
# リダイレクトの失敗を標準エラーへ出す。組が無い・組の組み方が欠ける・コマンドが見つからない・同じツリーを 2 回渡せば、そのことを
# 標準エラーへ 1 行出し、何も走らせずに 2 を返す。同じツリーかは綴りだけで見るので、`a` と `./a` のように綴りの違う同じツリーは
# 断らない(出力の置き場が重なりうるので、呼ぶ側が綴りを揃える)。
# 中断(SIGINT)されたら、すべての組が終わるまで待ち直してから、自分だけを SIGINT で止める。組は SIGINT を既定に戻して走る(非対話の
# bash は非同期のコマンドで SIGINT を無視にする)ので、同じ SIGINT を受ければ止まる。サブシェルで走るので、呼ぶ側の INT の trap を
# 変えず、呼ぶ側が先に起こした子は待たない。SIGINT を無視したまま起こされたとき(非対話の bash が非同期に起こしたときなど)は、
# 自分の INT の trap が立たないので、この中断の扱いは対象外(待ち直さず、自分も止めない)。
#
# $1      走らせるコマンド(関数でもよい。ツリーと組み方を引数に受ける)
# $2 $3.. ツリーと組み方の組(1 組以上)
run_in_parallel_per_tree() (
  local command="${1:-}" pairs_broken=no interrupts=0 interrupts_before=-1 position tree trees=()
  [ "$#" -lt 3 ] && pairs_broken=yes
  [ $(($# % 2)) -eq 0 ] && pairs_broken=yes
  if [ "$pairs_broken" = yes ]; then
    echo "run_in_parallel_per_tree: コマンドに続けて、ツリーと組み方の組を 1 組以上渡してください" >&2
    exit 2
  fi
  if ! type -t -- "$command" >/dev/null; then
    printf 'run_in_parallel_per_tree: %s を走らせられません\n' "$command" >&2
    exit 2
  fi
  shift
  for ((position = 1; position <= $#; position += 2)); do
    for tree in ${trees[@]+"${trees[@]}"}; do
      [ "$tree" = "${!position}" ] || continue
      printf 'run_in_parallel_per_tree: ツリー %s を 2 回渡しています\n' "$tree" >&2
      exit 2
    done
    trees+=("${!position}")
  done
  trap 'interrupts=$((interrupts + 1))' INT
  while [ "$#" -ge 2 ]; do
    { trap - INT; "$command" "$1" "$2"; } >"$1.out" 2>"$1.err" &
    shift 2
  done
  while [ "$interrupts" -ne "$interrupts_before" ]; do
    interrupts_before=$interrupts
    wait
  done
  if [ "$interrupts" -gt 0 ]; then
    trap - INT
    kill -INT "$(exec sh -c 'echo "$PPID"')"
  fi
  for tree in "${trees[@]}"; do
    [ -f "$tree.err" ] || continue
    cat -- "$tree.err" >&2
  done
)

# 見張るディレクトリの直下のパスを引数に受けたときだけ、そのパスを記録のファイルへ 1 行足し、`kill -INT "$PPID" "$$"` で
# 自分を起こしたプロセスと自分へ SIGINT を送ってから本物へ渡す偽の `rm` を、`<置き場>/interrupting-rm-bin/` に置き、PATH の先頭に
# 足す値を出す。ほかの引数では何も送らずに本物へ渡す。
# 直下かは、引数の最後の `/` より前が見張るディレクトリの綴りと同じかで見る(見張るディレクトリの綴りに `/` だけを足した引数は
# 直下と読み、直下のパスの末尾に `/` を足した引数は直下と読まない)。
# SIGINT を無視していなければ偽の `rm` は本物を走らせる前に止まり、無視していれば(無視は子に継がれる)本物が消す。
# 本物の引き方・渡し方と、本物が無い・置けないときの返し方は `intercepting_program_path_prefix_in` のとおり。
#
# $1 置き場のディレクトリ
# $2 見張るディレクトリ
# $3 記録のファイル(直下のパスを受けるたびに、そのパスを 1 行足す)
interrupting_rm_path_prefix_of() {
  intercepting_program_path_prefix_in "$1/interrupting-rm-bin" rm <<SH
for argument in "\$@"; do
  [ "\${argument%/*}" = $(printf '%q' "$2") ] || continue
  printf '%s\n' "\$argument" >>$(printf '%q' "$3")
  kill -INT "\$PPID" "\$\$"
  break
done
SH
}

# ディレクトリから渡した深さちょうどにあるもの(`.` で始まる名前も)のうち、`find` の条件に合うものの数を出す。下にあるシンボリックリンクの
# 先へは入らない。ディレクトリか、その深さまでの途中のディレクトリを 1 つでも読めなければ(渡したものが無い・ディレクトリでないときも)、
# 標準出力へ何も出さずに 1 を返す(理由は `find` が標準エラーへ出す)。
#
# $1      ディレクトリ
# $2      深さ(直下が 1)
# $3 $4.. `find` の条件(省くと、すべて数える)
entry_count_at_depth_of() {
  local marks
  marks="$(find "$1/" -mindepth "$2" -maxdepth "$2" "${@:3}" -exec printf '%.0sx' {} +)" || return 1
  echo "${#marks}"
}

# 置き場の下に、空の `tmp/` と、その直下を消すときに SIGINT を送る偽の `rm`(`interrupting_rm_path_prefix_of`)と、その記録の空の
# ファイル `interrupted-rm.log` を置き、PATH の先頭に足す値を出す。置けなければ、代わりに `置き場を作れなかった` か
# `偽の rm を置けなかった` を出して 1 を返す。
#
# $1 置き場(無ければ作る)
interrupted_cleanup_path_prefix_of() {
  { mkdir -p "$1/tmp" && : >"$1/interrupted-rm.log"; } || {
    echo "置き場を作れなかった"
    return 1
  }
  interrupting_rm_path_prefix_of "$1" "$1/tmp" "$1/interrupted-rm.log" || {
    echo "偽の rm を置けなかった"
    return 1
  }
}

# `interrupted_cleanup_path_prefix_of` の置き場を使って走らせた後の答え `終了コード=<n> 残り=<tmp/ に残ったもの(`.` で始まる
# 名前も)の数> 片付けの rm=<偽の rm が tmp/ の直下を消そうとした回数>` を出す。tmp/ を読めなければ(無い・ディレクトリでないときも)
# `残り=数えられない`、記録を読めなければ `片付けの rm=数えられない` にする。
#
# $1 置き場
# $2 走らせたスクリプトの終了コード
finished_cleanup_answer_of() {
  local hits remaining
  hits="$(wc -l <"$1/interrupted-rm.log")" || hits="数えられない"
  remaining="$(entry_count_at_depth_of "$1/tmp" 1)" || remaining="数えられない"
  echo "終了コード=$2 残り=$remaining 片付けの rm=${hits//[[:space:]]/}"
}

# `interrupted_cleanup_path_prefix_of` の置き場で、`tmp/` を TMPDIR にし、偽の `rm` を PATH の先頭に足して、スクリプトに残りの引数を
# 渡して `bash` で走らせ(標準入力は /dev/null、出力は捨てる)、`finished_cleanup_answer_of` の答えを出す。置き場・偽の `rm` を
# 置けなければ、走らせずにそのことを出す。
#
# $1      スクリプト
# $2      置き場(無いディレクトリ)
# $3 $4.. スクリプトに渡す引数(無くてもよい)
interrupted_cleanup_answer_of() {
  local script="$1" place="$2" prefix_or_failure
  shift 2
  prefix_or_failure="$(interrupted_cleanup_path_prefix_of "$place")" || {
    echo "$prefix_or_failure"
    return 0
  }
  PATH="$prefix_or_failure$PATH" TMPDIR="$place/tmp" bash "$script" "$@" </dev/null >/dev/null 2>&1
  finished_cleanup_answer_of "$place" "$?"
}

# EXIT の trap から呼び(`trap 'remove_ignoring_interrupts "$work"' EXIT`)、SIGINT を無視にしてから、渡したパスを `rm -rf --` で消す。
# 無視は戻さず、消す `rm` にも継がれるので、片付けの途中に SIGINT が届いても消すのを止めない。SIGINT で中断されて走ったときは
# 130、普通に終わって走ったときはそのスクリプトの終了コードのまま終わる。呼ぶ trap は、この関数を読む行より後に置く
# (前に置くと、それまでに終わったとき関数が無く何も消さない)。
#
# $1 消すパス
remove_ignoring_interrupts() {
  trap '' INT
  rm -rf -- "$1"
}

# この bash が SIGINT を無視したまま起こされていれば(非対話の bash が非同期に起こしたときなど)0 を返し、そうでなければ 1 を返す。
# 起こす子の bash が `trap -p INT` で `trap -- '' SIGINT` を出すかで見るので、呼ぶ側が自分で SIGINT を無視にした後に呼んでも 0 を返す。
is_started_ignoring_interrupts() {
  [ "$(bash -c 'trap -p INT')" = "trap -- '' SIGINT" ]
}

# 同じスクリプトが続けて自分を起こし続けると止める印を、`BASH_ENV` に渡すファイルとして置く(置き場のディレクトリが無ければ作る)。
# 印は 6 行と、3 番目からの引数の名前ごとに `<名前>() { command <名前> "$@"; }` を定義する 1 行で、読んだ bash で、`BASH_ENV` を readonly にし、
# functrace を立てて、コマンドの前ごとに `BASH_ENV` を export し直す DEBUG の trap を置き、
# `SELF_CALL_PROGRAM` が `$0` と同じなら `SELF_CALL_DEPTH` に 1 を足し、違えば 0 にし、`SELF_CALL_PROGRAM` に `$0` を入れて 2 つを
# export し、`SELF_CALL_DEPTH` が 25 以上なら記録に `${0##*/}` を 1 行足して 97 で終わる。読んだスクリプトが `BASH_ENV` を unset
# しても、`export -n`・`declare +x` で export を外しても(関数・コマンド置換・サブシェルの中でも、functrace を下ろす前なら)、export で
# `BASH_ENV` を別の値にしようとしても、印は子へ渡る(印の下では先の印が勝ち、後から export した印は読まれない)。
# 同じ `$0` のスクリプトが 25 段続けて自分を起こすと、25 段目に起こされたものが 97 で終わる。間に別の `$0` の bash を挟めば 0 から
# 数え直す。名前を渡して定義させた関数は export しないので `drop_inherited_program_functions` は消さず、印が `BASH_ENV` を readonly に
# するので `require_empty_or_readonly_bash_env` も止めない。印の下でこのファイルを読んだスクリプトにも残る。
# 印が子へ渡らない形: 読んだスクリプトが DEBUG の trap を置き換えた・外した後に export を外して起こす子、functrace を下ろした後
# (`reset_inherited_shell_state`・`reset_inherited_shell_settings` も下ろす)に関数・コマンド置換・サブシェルの中で export を外して
# 起こす子、`env -u BASH_ENV`・`env -i`・`exec -c`・`env BASH_ENV=<別の値>` で起こす子と、`BASH_ENV` を読まずに起きた bash
# (posix モード・`-p`・対話の bash など)。
# 印を読んだ bash では、`$-` に `T` が入り(`set +o` の functrace も on になる)、`trap -p` に DEBUG の trap が出て、`SHELLOPTS` に
# `functrace` が入る(`export SHELLOPTS` すると、印を読まない子にも `T` が入る)。`set -x` の下ではコマンドの前ごとに trap の
# `export BASH_ENV` の行が出て、最上位で置いた RETURN の trap は関数から戻るたびに走り、EXIT の trap の中でも DEBUG の trap が走り、
# コマンドが展開する `$_` は `BASH_ENV` になる。bash 5.2 では、`$?`・`PIPESTATUS`・関数の戻り値・`set -e` の振る舞いと、`export -f`
# した関数の定義は変わらない。ほかの版(bash 3.2 など)で DEBUG の trap が `PIPESTATUS` を書き換えるかは確かめていない。書き換えるなら、
# 印の下で `PIPESTATUS` を読むスクリプト(`cases-report.sh` の `verdict_by_permission_of` など)は、パイプラインの前のコマンドの失敗を見落としうる。
# 置くパスの名前は `.sh` で終えない。置けない・書けなければ 1 を返す。
#
# $1   置くパス
# $2   記録のファイル
# $3.. 印を読んだ bash に定義させる関数の名前(省けば定義しない)
place_self_call_stopper() {
  local name
  mkdir -p "$(dirname -- "$1")" || return 1
  {
    cat <<SH || return 1
readonly BASH_ENV
set -o functrace
trap 'export BASH_ENV' DEBUG
if [ "\${SELF_CALL_PROGRAM-}" = "\$0" ]; then SELF_CALL_DEPTH=\$((SELF_CALL_DEPTH + 1)); else SELF_CALL_DEPTH=0; fi
export SELF_CALL_PROGRAM="\$0" SELF_CALL_DEPTH
[ "\$SELF_CALL_DEPTH" -lt 25 ] || { printf '%s\n' "\${0##*/}" >>$(printf '%q' "$2"); exit 97; }
SH
    for name in "${@:3}"; do
      printf '%s() { command %s "$@"; }\n' "$name" "$name" || return 1
    done
  } >"$1"
}

# `place_self_call_stopper` の記録に足された名前を、重複を除いて並べ替え(`sorted_unique_lines_of`)、空白でつないで 1 行で出す。
# 記録が無い・空なら `無し` を出す。
#
# $1 記録のファイル
self_called_programs_of() {
  local names=""
  [ ! -s "$1" ] || names="$(sorted_unique_lines_of "$(<"$1")")"
  if [ -z "$names" ]; then
    echo 無し
    return 0
  fi
  echo "${names//$'\n'/ }"
}

# `place_self_call_stopper` の印を `BASH_ENV` に export する行 `export BASH_ENV=<値>` を出す(値は印のパスを `bash_env_value_of` に
# 通したもので、行では `%q` で逃がす)。スクリプトのシェバンの次に置けば、そのスクリプトが起こす bash が印を読む。
#
# $1 印の絶対パス
self_call_stopper_export_line_of() {
  printf 'export BASH_ENV=%q\n' "$(bash_env_value_of "$1")"
}

# `BASH_ENV` に渡すパスを、bash が読むときに元のパスへ戻る値にして出す(改行は付けない)。bash は `BASH_ENV` の値を展開してから読む
# ファイルの名前に使い、そのとき `\` の後ろの `$`・`` ` ``・`"`・`\` からは `\` を除くので、パスの `\`・`$`・`` ` `` の前に `\` を足す。
# `"` は、それだけなら文字どおり読まれ、前に `\` があってもその `\` を先に二重にするので元へ戻るため、逃がさない。
# 出した値は、env に渡す `BASH_ENV=<値>` にも、`BASH_ENV="$(bash_env_value_of <パス>)"` の代入にも使える。値が `~` で始まると
# チルダも展開されるので、絶対パスを渡す。
#
# $1 `BASH_ENV` に読ませるファイルの絶対パス
bash_env_value_of() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//\$/\\\$}"
  value="${value//\`/\\\`}"
  printf '%s' "$value"
}

# `place_self_call_stopper` の印を、`self_call_stopper_export_line_of` の行で `BASH_ENV` に export しようとしたサブシェルで、渡した
# コマンドを渡した引数のまま走らせる。呼んだシェルが別の印の下で起こされていれば、export は効かず、コマンドは先の印の下で走る。
# コマンドは関数でもよい。ただし、関数の中でこのファイルを読むと、理由を出して 1 で止まる(印が `BASH_ENV` を readonly に
# するのは印を読んだ子の bash で、呼んだシェルの `BASH_ENV` は readonly でないため)。呼んだシェルの `BASH_ENV` は変えない。終了コードは
# そのコマンドのもの。
#
# $1   印の絶対パス
# $2   コマンド
# $3.. コマンドに渡す引数
run_with_self_call_stopper() (
  eval "$(self_call_stopper_export_line_of "$1")"
  shift
  "$@"
)
