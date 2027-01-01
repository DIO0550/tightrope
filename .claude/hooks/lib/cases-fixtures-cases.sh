#!/usr/bin/env bash
#
# `cases-fixtures.sh` の、ディレクトリの `*.sh` を写す `place_script_copies` と、渡したディレクトリごとの `*.sh` を同じ根からのパスへ写す
# `place_script_dir_copies` と、`lib-users.sh` の表のディレクトリの `*.sh` を写す
# `place_checked_lib_dir_copies` と、表の 1 列目が値と一致する行を数える `row_count_of` と、それで 2 つの表を照らす
# `report_listed_once_cases` と、出力から当てる関数が選ぶ 1 行を出す `case_line_of` と、写しの判定表の出力から 1 つの
# ケースの判定を読む `verdict_of_case` と、その行が照らした判定を読む `reported_decision_of_case` と、その行に続く詳細の行を
# 1 行ずつ出す `detail_lines_of_case` と、それを 1 行につなぐ `details_of_case` と、
# スクリプトのループに読ませるヒアドキュメントの中身を読む `loop_heredoc_of` と、
# 行の並びをパイプの容量を超えるまで繰り返す `rows_repeated_past_pipe_capacity_of` と、
# 根の下の `*.sh` を並べる `shell_scripts_of` と、既定の `set +o` の出力から `SHELLOPTS` に並べるオプションの並びを組む
# `raised_set_options_of` と、飛ばしたケースの行を出す `report_skipped_cases` と、環境に `BASHOPTS=<オプション>` を
# 付けて起こした bash がそのオプションを立てて走るかを見る `shell_option_inherited_from_bashopts` と、それが成り立たずに飛ばした
# ケースの行を出す `report_skipped_bashopts_cases` と、テストのスクリプト(`*-test.sh`)の食い違ったケースの行を出す
# `failed_test_line_of` と、標準エラーの行を書き換える
# 包みの標準エラーを包む先の検出器のそれを書き換えたものと照らす `rewritten_stderr_summary_of`(期待する行は `rewritten_lines_of` が
# 検出器の標準エラーから組む)と、前後に文字を付ける包みでそれを照らす `framed_stderr_summary_of`(書き換えるコマンドは
# `framed_pair_of`)と、渡した行・文字列を標準エラーへ出して渡した終了コードで終わるプログラムを置く
# `place_program_with_stderr_lines`・`place_program_with_stderr_text`(W のケースの偽の包みと検出器を置く `place_stderr_program`・
# `place_stderr_text_program` がそのまま委ねる)と、置いてあるプログラムのシェバンの次に行を足す `add_lines_after_shebang` と、
# 渡したプログラムを渡した引数で走らせるプログラムを置く `place_program_running` と、
# 表に行の名前で書いた置くものをスクリプトとして置く `place_scripts_from_line_names` と、ディレクトリの中身を並べて出す
# `tree_snapshot_of` と、一覧を並べ替えて出す偽の `find` を置く `sorted_find_path_prefix_of` と、
# 本物の `find` で一覧を出してから 2 で終わる偽の `find` を置く `listed_then_failing_find_path_prefix_of` と、
# 決まった値を返す関数を受け継がせる環境の綴りを出す `returning_function_entry_of` と、何もしない関数のそれを出す
# `silent_function_entry_of` と、素通しする関数 `command` のそれを出す
# `passing_command_entry` と、引数を同じ名前のプログラムへ渡す関数のそれを出す `passing_function_entry_of` と、
# Bash の呼び出しの入力を組む `bash_command_input_of` と、
# 表の 1 列目が値と一致する最初の行の残りの列を出す `row_rest_of` と、照合の表の置くものを置いた根の判定を期待と照らす
# `report_placed_script_cases` と、渡した名前のプログラムだけを並べたディレクトリを置く `place_program_links` と、根の下の判定表・
# テストのスクリプトを並べる `case_scripts_of` と、渡したパスが `*.sh` の一覧にあるかを見る `shell_script_range_answer_of` と、
# プログラムの標準出力か標準エラーを渡した行の並びと照らす `stream_lines_summary_of` と、
# ツリーと組み方の組ごとにコマンドを同時に走らせる `run_in_parallel_per_tree` と、
# 検出器を包むときに包みが走らせる位置を出す `renamed_wrap_target_of`・`moved_wrap_target_of` と、写したツリーの検出器を改名・
# 移動して包みを置く `place_renamed_wrapper`・`place_moved_wrappers` と、包みを別のツリーへ写して包みが走らせる位置に偽の検出器を
# 置く `place_wrapper_copy_over_fake_detector` と、その偽の検出器のシェバンの次に行を足す
# `place_wrapper_copy_over_fake_detector_with_added_lines` と、その偽の検出器を受け取った引数も標準出力へ出すものにする
# `place_wrapper_copy_over_argument_printing_fake_detector` と、包みをその偽の検出器の上で引数付きで走らせて照らす
# `wrapper_with_arguments_summary_of`(`wrapper_with_whole_stdout_summary_of` に、期待の標準出力の先頭の行を足して
# 委ねる)と、写しに置いた包みを引数付きで照らしたかのケースを報告する `report_argued_wrapper_cases` と、包む先の標準エラーと終了コードを
# 受ける包みの前半の行を出す `stderr_capturing_head_lines_of` と、
# 読めなかったと言って 2 で落ちるプログラムを置く `failing_program_path_prefix_in` と、渡した行を先に走らせてから本物へ渡すプログラムを置く
# `intercepting_program_path_prefix_in` と、書けるファイルの大きさを限ってコマンドを走らせる `run_with_file_size_limit` と、
# CPU 時間の上限を掛けてコマンドを走らせる `run_within_cpu_seconds`(`ulimit` の上限を 1 つ掛ける `run_within_resource_limit` に委ねる)と、
# 2 つのファイルの違いを関数の行と並べて出す `function_line_differences_of` と、
# ディレクトリから渡した深さにあるものの数を出す `entry_count_at_depth_of` と、
# EXIT の trap から呼んで SIGINT を無視にしてからパスを消す `remove_ignoring_interrupts` と、
# 同じスクリプトが続けて自分を起こし続けると止める印を置く `place_self_call_stopper`(U24・U25 は、名前を渡して印を読んだ bash に
# 関数を定義させる形を、U26 は印を書けないときを照らす)と、その印が記録した名前を並べて出す
# `self_called_programs_of` と、印を `BASH_ENV` に export する行を出す `self_call_stopper_export_line_of`(U21・U22 は、それを通して
# `BASH_ENV` に渡すパスを bash が展開して元のパスへ戻る値にして出す `bash_env_value_of` も照らす)と、印を `BASH_ENV` に
# export したサブシェルでコマンドを走らせる `run_with_self_call_stopper` の
# 判定表。写す 3 つは一時ディレクトリに置いた元を直に写させ、終了コードと、
# 写し先のパスに何があるかを照らす。写し先のパスの答えは `通常のファイル:<中身>`・`リンク`・`ディレクトリ`・`無い` のどれか
# (`entry_of`)。`case_line_of` は組んだ出力を直に渡し、出したものと終了コードを照らす(`case_line_result_of`)。`verdict_of_case`・
# `reported_decision_of_case`・`detail_lines_of_case`・`details_of_case` は組んだ出力を直に渡し、出したものを照らす。
# K7・K10・G21 は、パイプの容量を超える出力を here-string の一時ファイルを書けなくして(`with_unwritable_here_string`)渡す。
# I3・I4 は、パイプの容量を超える表を同じく渡す。
# `loop_heredoc_of` は一時ディレクトリに置いたスクリプトを渡し、出したものを照らす。
#
# ケース
# - S0〜S6: 通常のファイル `real.sh`・通常のファイルを指すリンク `link.sh`・ディレクトリを指すリンク `dirlink.sh`・壊れたリンク
#   `broken.sh`・ディレクトリ `dir.sh/`・通常のファイル `note.txt` を置いた元を写す。0 で終わり、`real.sh` と、リンク先の中身の
#   `link.sh` だけが通常のファイルとして写る
# - S7: 通常のファイルの `.sh` を 3 つ置いた元を、起動ごとに記録のファイルへ 1 行足してから本物の `cp`(置いた時点の PATH で
#   見つかるもの。同じ名前の関数・組み込みは見ない)に渡す偽の `cp` を PATH の先頭に置いて写すと、0 で終わり、3 つとも写り、
#   `cp` の起動は 1 回
# - C1: 写し先に `a.sh/` ディレクトリを置いた元の `a.sh` を写すと、写せずに 1 を返す
# - C2: 写せる `a.sh` と、写し先に同じ名前のディレクトリがあって写せない `b.sh` を置いた元を写すと、1 を返し、`a.sh` は写し先に残る
# - N1・N2: 元が通常のファイル・無いパスなら、そのパスを標準エラーに出して 1 を返す
# - E1: 元に `*.sh` が 1 つも無くても 0 で終わり、写し先を空のディレクトリとして作る
# - F1・R0〜R2: lib のパスが `/` で始まり、表のディレクトリに空の行が出る表(F1 で確かめる)で、0 で終わり、照らすディレクトリ
#   `sub` の `*.sh` は写り、元の根の直下の `*.sh` は写らない
# - L1: `lib-users.sh` が無ければ 1 を返す
# - K1〜K5: `case_line_of` は、当てる関数が選ぶ行がちょうど 1 行ならその行を出して 0 を返し、0 行・2 行なら `該当 <行数> 行` を
#   出して 1 を返す。行末の当て方(`is_report_line_of_case`)は、名前を行の途中に含む行・空白でない字の直後に名前が続く行を
#   選ばず、名前の `*` を字として当てる。当てる関数を渡し替えれば、選ぶ行も変わる
# - K6: `verdict_of_case` は、空白でない字の直後に名前が続く行と、行末が空白と名前の行を並べた出力から、後者の判定を読む
# - K7〜K9: `case_line_of` は、出力を読めなければ当たる行があっても `出力を読めない` を出して 2 を返し(K7)、当てる関数が 0・1 以外で
#   終われば `当てる関数が <終了コード> で終わった` を出して 2 を返す。見つからない当てる関数(K8。127 で終わる)も、0・1 以外で
#   終わる行の後ろに選ぶ行がある当てる関数(K9。`fails_unless_ok_line`)もそうする
# - K10: `verdict_of_case` は、出力を読めなければ `出力を読めない` を出す
# - K11: `case_line_of` は、選ぶ行・3 で終わる行・選ばない行をこの順に並べた出力と当てる関数(`fails_on_ng_line`)を渡すと、
#   選んだ行が 1 行でもその行を出さずに、`当てる関数が 3 で終わった` を出して 2 を返す
# - G1〜G9: `reported_decision_of_case` に、`cases-report.sh` の `report` をコマンド置換の中で呼んで組んだ行(呼んだ側の件数は
#   変わらない)と、`report` の形でない行を渡す。ok の行からは期待を、空白を含むもの(G1)も 4 字に満たないもの(G2。`report` が
#   後ろに詰めた空白は除く)も読み、NG の行からは期待でなく got= の値を、空白を含むもの(G3)も空のもの(G4)も読む。ケース名の
#   `*`・`(` は字として当て、got= の値が `*` の位置に別の字が入ったケース名を含んでもそのまま読む(G5)。当たる行が 0 行・2 行なら
#   `該当 <行数> 行` を出し(G6・G7)、`NG` で始まっても expected= と got= を持たない行(G8)・`ok` の後ろに空白 3 つが続かない行
#   (G9)からは先頭の語を読む
# - G10〜G13: `reported_decision_of_case` は、NG の行の got= の値が ` got=` を含んでも最初の ` got=` の後ろをそのまま読み(G10)、
#   空白を含むケース名を名前の全体で当てて got= の値を読み(G11)、`ok` の後ろの空白が 1 つの行(G12)・`NG` の後ろに
#   expected= が続かずに got= を持つ行(G13)という `report` が出さない形の行からは先頭の語を読む
# - G14・G15: `reported_decision_of_case` は、ok の行の期待(G14)・NG の行の got= の値(G15)が `-n`・`-E` のような echo の
#   オプションの綴りでも、そのまま読む
# - G16・G17: `reported_decision_of_case` は、NG の行の got= の値の前後の空白(G16)と、ok の行の期待の前の空白(G17)を、
#   落とさずに読む(ok の行の期待の後ろの空白を除くことは G2 が見る)
# - G18: `reported_decision_of_case` は、空白でない字の直後にケース名が続く `ok` の行と、行末が空白とケース名の `NG` の行を
#   並べた出力から、`NG` の行の判定だけを読む
# - G19〜G21: `details_of_case` は、対象のケースの報告の行に続く詳細の行だけを読んで `; ` でつなぎ(G19)、対象のケースの報告の行が
#   2 行ある出力では詳細を読まずに `該当 2 行` を出し(G20)、対象のケースの報告の行と詳細の行に続けてパイプの容量を超える行を
#   並べた出力を読めなければ、詳細を読まずに `出力を読めない` を出す(G21)
# - G22: `detail_lines_of_case` は、対象のケースの報告の行に続く詳細の行だけを、先頭の中身が空の詳細を空行として、`; ` を含む詳細を
#   そのまま、1 行ずつ出す。出したものの改行を `|` に直して照らす
# - I2・I3: `row_count_of` は、1 列目が値と一致する行の数を、最後の行が一致しない表でも出して 0 を返し(I2)、パイプの容量を超える表を
#   here-string の一時ファイルを書けなくして(`with_unwritable_here_string`)渡せば、何も出さずに 1 を返す(I3。
#   `row_count_result_of`)
# - I4: `report_listed_once_cases` に、拾ったものを載せた 1 行の表と、拾ったものを載せたパイプの容量を超える表を、I3 と同じく一時
#   ファイルを書けなくして渡すと、1 行だけあると数えず、`表を読めない` と照らす。一時ファイルを書けない bash で 1 行の here-string も
#   落ちる(bash 5.1 より前)なら、拾ったものを読めずにケースが走らないので飛ばす
# - I5: `report_listed_once_cases` に、拾ったものを 1 行ずつ載せた 2 つの表を渡すと、`2` と照らす
# - I6・I7: `row_rest_of` は、1 列目が値と字で一致する最初の行の残りの列を、`|` を含んでいてもそのまま出して 0 を返し(I6。値の後ろに字が続く行・
#   値をパターンと読めば当たる行・一致する 2 つ目の行を並べる)、一致する行が無ければ何も出さずに 1 を返す(I7)。
#   残りが 1 列だけで行末が `|` なら、その `|` を出さない(I8)
# - D1・D2: `loop_heredoc_of` に、区切りが `ROWS` の変数のヒアドキュメント・区切りが `OTHER` の表・`done <<'ROWS'` の表・その区切りの
#   後ろの行をこの順に並べたスクリプトを渡す。区切り `ROWS` ならその表の中身だけを読み(D1)、表の無い区切り `ROW` なら何も
#   出さない(D2)
# - D3〜D5: `loop_heredoc_of` は、字下げした `done <<'ROWS'` の行の表(D3)・`done <<'ROWS'` の後ろに文字が続く行の表(D4)を読まずに、
#   同じスクリプトの `done <<'ROWS'` の行の表を読み、`done <<'ROWS'` の行の表が 2 つあれば 2 つの中身をこの順に並べて読む(D5)
# - B1・B2: `rows_repeated_past_pipe_capacity_of` が出したもののバイト数はパイプの容量を超え、1 回分を減らせば容量以下になる
#   (`repeated_bytes_answer_of`)。B1 は 1 行、B2 は改行を含む並びを渡す
# - H1: `shell_scripts_of` は、`pipefail` を下ろしたシェルから呼んでも、一覧を出してから落ちる `find` で 0 以外を返す
#   (`listing_status_with_failing_find_of`)
# - H4・H5: `shell_scripts_of` は、名前に改行を含む `.sh`(H4)・改行を含む名前のディレクトリの下の `.sh`(H5)が根の下にあれば
#   0 以外を返し、そのパスを標準エラーに出し、標準出力にはパスの行のほかに何も出さない(`listing_answer_with_file_of`)
# - H6・H7: 改行を含む名前でも、`.sh` で終わらないファイル(H6)・`node_modules` の下の `.sh`(H7)なら、`shell_scripts_of` は、
#   そのパスを標準エラーに出さずに 0 で終わる(H4・H5 と同じ答えで照らす)
# - H19・H20: `case_scripts_of` は、`*-cases.sh`・`*-test.sh` だけを昇順に並べ(H19)、一覧を出してから落ちる `find` の下では 0 以外を返す(H20)
# - H21〜H23: `shell_script_range_answer_of` は、渡したパスがすべて一覧にあれば `範囲にある`(H21)、在るパスに無いパスを混ぜる・在るパスの途中
#   までを渡す・在るパスに正規表現で当たる綴りを渡すなら `範囲に無い`(H22)、一覧を出してから落ちる `find` の下では `一覧を出せなかった`(H23)
# - H24〜H26: `shell_scripts_of` は、根の名前が `target`(H24)・`node_modules`(H25)・`.git`(H26)でも、`a.sh`・`.x/e.sh`・
#   `target/b.sh`・`node_modules/c.sh`・`.git/d.sh` を置いた根の下から `.x/e.sh`・`a.sh` だけを並べて 0 で終わる(`named_root_listing_of`)
# - A7・A8: `report_placed_script_cases` に、`a.sh` の `echo 2` の行を拾う照合(`report_two_lines`)と `numbered_line_of` を渡す。行ごとに別の根へ
#   置き、判定を期待と照らした行だけを出す。照合には表に書いたままのケース名を渡し、報告には `@<英字>@` を戻して出す。ケース名の
#   無い行は飛ばし、知らない行の名前は `表に知らない綴りがある` と照らし、期待と判定がどちらも `NG` でも行番号が違えば食い違いと読む。
#   食い違いは `cases_failed` に残す(A7)。行の無い表なら、何も報告しない(A8)
# - A1〜A6: `place_scripts_from_line_names` に、行の名前 `one`・`two` を `echo 1`・`echo 2` の行にし、ほかの名前では何も出さずに 1 を返す関数
#   (`numbered_line_of`)を渡す。2 本を書いた順の行の実行できるスクリプトとして置き、親のディレクトリも作る(A1・A2)。3 本のうち
#   2 本目の途中に知らない名前があれば、`pipefail` を下ろしたシェルから呼んでも、1 本目と、知らない名前の前の行までの 2 本目を残し、
#   3 本目を置かずに 1 を返す(A3)。`-` なら空の根だけを作って 0 で終わる(A4)。`-` でも、根のパスに通常のファイルがあれば
#   1 を返す(A5)。親の無い根へ置け、既にある根へは、前に置いたものを残してもう一度置ける(A6)
# - V1〜V8: `tree_snapshot_of` の、変える前と後の出力が、何も変えなければ同じで(V1)、同じ大きさのまま中身を変えたファイル(V2)・
#   空のディレクトリを足した木(V3)なら違う(`snapshot_change_of`)。`pipefail` を下ろしたシェルから呼んでも、パスを並べる `find` が
#   落ちれば中身のチェックサムを(V4)、`cksum` が落ちればパスを(V5)出してから 0 以外を返す(`failing_snapshot_answer_of`)。無い
#   ディレクトリなら何も出さずに 0 以外を返す(V6)。ファイルの無い木でも 0 で終わる(V7)。`find` が一覧を逆の順に出しても、
#   昇順に出すときと同じものを出す(V8。`listing_order_answer_of`)
# - M1: `sorted_find_path_prefix_of` は、置き場の親が通常のファイルなら、標準出力へ何も出さずに 1 を返す
# - M2: `sorted_find_path_prefix_of` が置いた偽の `find` は、本物の `find` が 0 以外で終わる無いパスを渡されても、`sort` の終了コードの
#   0 で終わる。環境から `SHELLOPTS` を外したときと、`SHELLOPTS=pipefail` を受け継がせたときを並べる
# - M3・M4: `sorted_find_path_prefix_of` は、`find`(M3)・`sort`(M4)だけが PATH に無ければ 1 を返す。どちらも揃った PATH で
#   0 を返すことを対照に並べる(`sorted_find_answer_without`)
# - M5〜M9: `place_program_links` は、渡した名前のリンクだけを置き、そのディレクトリだけの PATH で走る(M5)。置く側に同じ名前の関数があっても
#   PATH の実行ファイルを指す(M6)。PATH に無い名前があれば、その名前を標準エラーへ出して 1 を返し、後ろの名前は置かない(M7)。
#   ディレクトリを作れない(M8)・同じ名前のものが既にあってリンクを置けない(M9。後ろの名前は置かない)なら 1 を返す
# - X1・X2: `returning_function_entry_of` の綴りを環境に足して起こした bash で、その関数は、値を省けば 0(X1)、3 を渡せば 3(X2)を返す
# - X3: `passing_command_entry` の綴りを環境に足して起こした bash で、`command` は関数で、引数のコマンドを走らせる
# - X4・X5: その `command` は、空白が 2 つ続く引数と空の引数を、分けず・詰めず・落とさずに渡し(X4)、3 で終わるコマンドの終了コードを
#   そのまま返す(X5)
# - X6・X7: `silent_function_entry_of` の綴りを受け継いだ bash では、その関数は何も(改行だけも)出さずに 0 を返し(X6)、名前に
#   パターンの字のある `a*` もその名前の関数になる(X7)
# - X8: `passing_function_entry_of` の綴りを受け継いだ bash では、その名前は関数で、空白を含む引数と空の引数を、分けず・落とさずに
#   同じ名前のプログラムへ渡し、関数へ渡した標準入力をそのプログラムに読ませ、そのプログラムが標準エラーへ出した行を関数の
#   標準エラーへ出し、5 で終わるプログラムの終了コードをそのまま返して、呼んだ後の行へ進む
# - I1: `bash_command_input_of` は、渡したコマンドを、書いた `\"` と 2 文字の `\n` も含めてそのまま入れた JSON を、末尾の改行無しで出す
# - O1: `raised_set_options_of` に環境を空にして起こした bash の `set +o` の出力を渡すと、出した並びは keyword・noglob・errexit・
#   allexport・xtrace を持ち、emacs・posix・noexec・onecmd と、渡した出力で既定で立っている(`set -o` の行の)オプションを持たない
#   (`raised_set_options_answer_of`)
# - P2・Z1・Z2: `report_skipped_cases` は、ケース名ごとに飛ばしたことの行を出して 0 で終わり、理由が空・ケース名が無ければ
#   何も出さずに標準エラーへ出して 2 を返す(`skipped_cases_result_of`)。期待の行は `@skip@` と書いて `spelled_out` で戻す
#   (書いたままにすると `harness/githooks/lib/skipped-case-lines-cases.sh` に掛かる)
# - P3: `report_skipped_cases` は `cases_reported`・`cases_failed` を変えない
# - P4・P5: `shell_option_inherited_from_bashopts nullglob` は、環境の BASHOPTS の `:` で区切ったオプションをそれぞれ `-O` に直し、
#   BASHOPTS を落として bash を起こす `/bin/sh` のスクリプトを確かめる bash に渡せば 0 を(P4。PATH の bash が BASHOPTS を受け継ぐかに
#   よらない)、`env -u BASHOPTS` で BASHOPTS を落として bash を起こすスクリプトを渡せば 0 以外を返す(P5)
# - P6・P7: `report_skipped_bashopts_cases` は、ケース名ごとに、渡したオプションの名前(nocasematch でない nullglob)を理由に入れた
#   飛ばしたことの行を出して 0 で終わり(P6)、オプションの名前が空なら何も出さずに標準エラーへ出して 2 を返す(P7。
#   `skipped_cases_result_of`)
# - T1〜T5: `failed_test_line_of` は `FAIL <ケース名>: <理由>` の 1 行を出して 0 で終わり(T1)、理由を省く(T2)・空で渡す(T3)と
#   `FAIL <ケース名>` の 1 行を出す。ケース名と理由の `%` とバックスラッシュ(T4)・ケース名と理由の改行とケース名の連続した
#   空白(T5)はそのまま出す。行末の改行まで照らし、この表の標準出力に行頭が `FAIL` の行を出さないため、出したものの改行を `|` に
#   直して照らす
# - W1〜W7・W9: `framed_stderr_summary_of` に、標準エラーへ決まった中身を出して決まった終了コードで終わる偽の包みと検出器
#   (`place_stderr_program`・`place_stderr_text_program`。置くのは `place_program_with_stderr_lines`・
#   `place_program_with_stderr_text`)を渡す。検出器の標準エラーは字下げした行で始まり末尾が空行で、
#   各行の前に `! ` を付けた行と後ろに ` !` を付けた行をこの順に出す包みは `framed=yes`(W1。末尾の空行を落とす・行頭の
#   字下げを落とすと no になる)、何も出さない・前にだけ付ける・後ろにだけ付ける包みは `framed=no`(W2〜W4)、検出器の
#   標準エラーが空なら `framed=対照が空`(W5)、`exit=` は包みの終了コード(W6)。包みも検出器も標準エラーに何も出さなければ、
#   2 つが同じでも `framed=対照が空`(W7)。検出器の標準エラーの最後の行が改行で終わらなくても、その行まで正しく付けた包みは
#   `framed=yes`(W9)
# - W8: `rewritten_lines_of` は空の並びに何も出さない
# - W10〜W14・W17: `rewritten_stderr_summary_of` に、答えの名前 `dropped` と、書き換えるコマンド `line_unless_starting_with` と
#   頭を渡す。W10〜W12・W17 は頭を `lock-publish-age: ` にし、検出器の標準エラーは頭で始まる行・`curl: ` の行・頭の途中まで同じ行
#   (`lock-publish-age:x`)・字下げの後に頭が続く行・空行で、頭で始まる行だけを落として 2 で終わる包みは `dropped=yes`(W10。
#   頭の途中まで同じ行と字下げの後の頭は落とさない)、何も出さない・落とさずにそのまま流す包みは `dropped=no`(W11・W12。W12 は
#   検出器そのものを包みとして渡す)。検出器の標準エラーが頭で始まる行だけなら、何も出さない包みでも
#   `dropped=対照が空`(W13)。頭の `*` は字として当てる(W14。頭を `a*: ` にして、`ab: ` の行は落とさない)。W10 の包みから
#   末尾の空行だけを落とした包みは `dropped=no`(W17。標準エラーは末尾の空行も含めて比べる)
# - W15・W16: 答えの名前と書き換えるコマンドは呼ぶ側が渡したものに従う。書き換えるコマンドを `printf '! %s\n'` にすると、
#   各行の前に `! ` を付けて 2 で終わる包みは `prefixed=yes`(W15)、前後に付けて 2 行ずつ出す包みは `prefixed=no`(W16)
# - W18: `place_program_with_stderr_text`(`place_stderr_text_program` が委ねる)で置いたプログラムは、`$HOME`・`"`・`` ` ``・`\`・
#   `'` を含む文字列を、展開も引用符の解釈もせずにバイト単位で同じまま標準エラーへ出し、渡した終了コード 3 で終わる
#   (`stderr_text_result_of`)
# - W19〜W28: `stream_lines_summary_of` に、標準出力へ `出力` と空行を、標準エラーへ `エラー` を出して 4 で終わるプログラム
#   (`both-streams.sh`)などを渡す。`stdout` を照らすと、末尾の空行まで渡した行と同じなら `same=yes` で、プログラムの標準エラーは
#   照らさず補助の標準エラーにも出さない(W19)。標準エラーと同じ行を渡しても標準出力と違えば `same=no`(W20)。`stderr` を照らすと
#   標準出力は照らさず補助の標準エラーにも出さない(W21)。末尾の空行を渡さなければ `same=no`(W22)。照らす出力の名前が `stdout`・
#   `stderr` のどちらでもなければ、プログラム(走れば印のファイルを置く `marking.sh`)を走らせず、標準出力へ何も出さずに、標準エラーへ
#   1 行出して 2 を返す(W23)。行を渡さずに `stdout` を照らすと、標準エラーにだけ出すプログラム(W18 の `quoted-text.sh`)は
#   `same=yes`(W24)、標準出力に出すプログラムは `same=no`(W25)。プログラムには、照らす行を渡しても引数を渡さない(W26。引数の数を
#   出す `argument-count.sh` は `0` の 1 行を出す)。プログラムの標準入力は /dev/null にする(W27。標準入力を標準出力へ写す
#   `stdin-copying.sh` は、補助に中身のある標準入力を渡しても何も出さない)。渡した行は字として比べ、`*` をパターンとして読まない
#   (W28。`*` と空行を渡すと、`出力` と空行を出す `both-streams.sh` は `same=no`)。`exit=` はプログラムの終了コード
# - W29: `place_program_running` で置いたプログラムは、空白を含む引数・空文字列・`$HOME`・`*` を、分けず・落とさず・展開せずに渡して
#   走らせ、その終了コードで終わる(引数の数と引数を 1 行ずつ標準出力へ出して 5 で終わる `argument-printing.sh` を走らせる)
# - J1〜J5: `run_in_parallel_per_tree` に、`$work/parallel` の下のツリーと組み方の組を渡す。組ごとにコマンドへツリーと組み方を
#   この順に渡し、標準出力だけを `<ツリー>.out`、標準エラーだけを `<ツリー>.err` に書く(J1)。組は同時に走る(J2。互いの印を上限
#   10 秒で待ち合わせる)。標準エラーは、後から終わった組の分も組を渡した順に出し、標準出力へは何も出さない(J3)。最後に渡した組が
#   先に 3 で終わっても、ほかの組を待って 0 を返す(J4)。親のディレクトリが無く `<ツリー>.out` を作れない組は、親を作らずに
#   走らせず、その `<ツリー>.out` についてのリダイレクトの失敗が標準エラーに 1 行出て、対照の組は走らせて 0 を返す(J5)
# - J6〜J9・J18: 組の組み方が欠ける(J6)・組が無い(J7)・引数が無い(J8)・コマンドが見つからない(J9)・先頭でも末尾でもない 2 組に、
#   別の組を挟んで、名前に空白を含む同じツリーを渡す(J18)なら、そのことを 1 行出して何も走らせずに 2 を返す(`refusal_of`)
# - J19: J18 の対照。一方の名前が他方の先頭と同じツリーと、名前に `?` を含み、パターンとして読めばほかの名前に当たるツリーは、
#   違うツリーとして断らずに、すべての組を走らせて 0 を返す
# - J10〜J12: 呼ぶ側が先に起こした子を待たない(J10)。すべての組が終わってから返る(J11)。呼ぶ側の標準入力を組に渡さない(J12)
# - J13〜J16: 別の bash の中で呼ぶ。組は SIGINT を受ければ止まる(J13)。J14〜J16 は、この判定表が SIGINT を無視したまま
#   起こされた(`is_started_ignoring_interrupts`)なら、補助の INT の trap が立たないので飛ばす。SIGINT を
#   無視して 1 秒・0.5 秒待つ 2 組を渡した bash を別のプロセスグループに起こし、両方の組が始まってからそのグループへ SIGINT を
#   送ると、すべての組が終わるまで待ってから SIGINT で止まり、補助の次の文へ進まない(J14。`interrupted_run_answer_of`。上限の
#   10 秒までに両方の組が始まらなければ SIGINT を送らず `started=no` を出す)。呼ぶ側の INT の trap を変えない(J15)。補助にだけ
#   SIGINT を送ると、組が終わってから補助だけが止まり、同じプロセスグループで SIGINT を既定にして待つプロセスは止まらない(J16。
#   `helper_only_interrupt_answer_of`)
# - J17: 中身が既にある `<ツリー>.out`・`<ツリー>.err` は、後ろに足さずに書き直す
# - H2・H3: `cases-fixtures.sh` を読んでから `mktemp -d` で一時ディレクトリを作り、EXIT の trap で `remove_ignoring_interrupts` に
#   それを渡すスクリプトを、空の TMPDIR で、TMPDIR の直下を消すときに SIGINT を送る偽の `rm`(`interrupting_rm_path_prefix_of`)の
#   下で、`cases-fixtures.sh` のパスを渡して走らせる(`interrupted_cleanup_answer_of`)。自分に SIGINT を送って中断した
#   スクリプト(H2)は 130 で、3 で終わるスクリプト(H3)は 3 で終わり、どちらも TMPDIR に何も残さず、偽の `rm` が TMPDIR の
#   直下を消そうとしたのは 1 回。台本とケース名の trap は `@trap@` と書いて `spelled_out` で戻す。この判定表が SIGINT を
#   無視したまま起こされた(`is_started_ignoring_interrupts`)なら、偽の `rm` の SIGINT が届かないので飛ばす。偽の `rm` が
#   SIGINT を届けていることは `exit-trap-cases.sh` の C1 が見る
# - H8・H9: TMPDIR にファイルを置いてから、TMPDIR を改名して同じ名前の通常のファイルを置くスクリプト(H8)・TMPDIR を改名するだけの
#   スクリプト(H9)を `interrupted_cleanup_answer_of` で走らせる(`cleanup_answer_of_lines`)と、残ったものを `数えられない` と答える。
#   どちらのスクリプトも `rm` を呼ばず 0 で終わる。SIGINT は送られないので、この判定表が SIGINT を無視したまま起こされても飛ばさない
# - H15: H8・H9 の対照。TMPDIR にファイルを 1 つ残して終わるだけのスクリプトを同じく走らせると、残ったものを 1 つと答える
# - H16〜H18: `interrupted_cleanup_answer_of` は、置き場の親が通常のファイルなら(H16)・偽の `rm` の置き場が通常のファイルなら(H17)、
#   スクリプトを走らせずにそのことを答え、スクリプトが偽の `rm` の記録を動かして読めなくすれば、片付けの rm を `数えられない` と答える
#   (H18)。どれも SIGINT は送られない
# - H10〜H14: `entry_count_at_depth_of` は、深さ 1 なら `.` で始まる名前・改行を含む名前・ディレクトリを指すシンボリックリンク自身も
#   1 つずつ数え(H10)、深さ 2 で `-name diff` を渡せば、その深さの `diff` だけを、`.` で始まるディレクトリの下も含め、シンボリックリンクの
#   先へは入らずに数える(H11)。空のディレクトリなら `0` を出して 0 で終わる(H12)。本物の一覧を出してから 2 で終わる偽の `find` の下
#   (H13。途中のディレクトリを読めない形の代わり)と、`find` が起こす `printf` が必ず落ちる下(H14)では、何も出さずに 1 を返す
# - Y1・Y2: `renamed_wrap_target_of` は同じディレクトリの `wrapped-<ファイル名>` を、`moved_wrap_target_of` は検出器の
#   ディレクトリの親の下の `wrapped/<ファイル名>` を、根からのパスで出す
# - Y3・Y4: `place_renamed_wrapper` は、検出器を中身のまま `wrapped-<ファイル名>` へ改名し、元の位置に `#!/usr/bin/env bash` と
#   標準入力の中身の包みを置いて 0 で終わる(Y3)。検出器が無ければ包みを置かずに 1 を返す(Y4)
# - Y5・Y6: `place_moved_wrappers` に同じディレクトリの 2 つの検出器を渡すと、2 つとも中身のまま兄弟の `wrapped/` へ同じ名前で
#   移し、写したツリーの `lib/` の `*.sh`(実物の `.github/scripts/lib` に無い名前)を `wrapped/lib` へ写し、元の 2 つの位置に
#   同じ包みを置いて 0 で終わる(Y5)。検出器のディレクトリに `lib/` が無ければ 1 を返す(Y6)。検出器のディレクトリに `lib/` が
#   あっても検出器が無ければ、元の位置に包みを置かずに 1 を返す(Y13)
# - Y7〜Y9: `place_wrapper_copy_over_fake_detector` に `moved_wrap_target_of`(Y7)・`renamed_wrap_target_of`(Y8)を渡すと、
#   0 で終わり、包みを写す先の同じパスへバイト単位で同じまま写し、ケースに書いた包む先のパスに、渡した行(末尾が空行)を
#   標準エラーへ出して 3 で終わる偽の検出器を置き(`stream_lines_summary_of` で照らす)、包みを置いたツリーの包む先には何も
#   置かない(`fake_detector_placement_answer_of`)。包みを置いたツリーに包みが無ければ 1 を返す(Y9)
# - Y10〜Y12: `stderr_capturing_head_lines_of` の行に、区切りの行と `errors` を標準出力へ出して `status` で終わる 3 行を続けた
#   包み(`place_errors_after_separator_wrapper`)を、標準出力へ 1 行出してから Y7 と同じ行を標準エラーへ出して 3 で終わる偽の
#   検出器(`place_wrapper_copy_over_stdout_line_fake_detector`)の上で走らせると、包みは偽の検出器の標準出力の行を区切りの行より
#   前にそのまま流し、区切りの行の後に偽の検出器の標準エラーを末尾の空行まで出して 3 で終わり(Y10)、標準エラーへは何も出さない
#   (Y11)。包む先のパスに `$(basename -- "${BASH_SOURCE[0]}")` を含む式を渡しても、引用せずに埋めるので、包みは走るときに
#   展開した位置の偽の検出器を走らせる(Y12)
# - Y14: `add_lines_after_shebang` は、置いてあるプログラムのシェバンの次に渡した行を足し、元の行をその後ろに末尾の空行まで残して
#   0 で終わる
# - Y15・Y17〜Y21: `wrapper_with_arguments_summary_of` に、`printf_format_line` の後に Y7 と同じ行(末尾が空行)を並べて標準エラーへ
#   出し 3 で終わる偽の検出器の行を渡す。Y10 と同じ包み(標準エラーの行を標準出力へ出し、標準エラーへは何も出さない)は、引数の
#   行の後に続く分に区切りの行と渡した行を、期待の標準エラーに空文字列を渡すと、どちらも `same=yes`(Y15)。標準エラーをそのまま
#   流す包み(`place_errors_printing_wrapper`)は、続く分に空文字列を、期待の標準エラーに渡した行を渡すと、どちらも
#   `same=yes`(Y17)、続く分に空行を足し、期待の標準エラーから末尾の空行を除くと、どちらも `same=no`(Y18)。受けた標準エラーを
#   `printf` の書式文字列として出す包みは、Y17 と同じ期待で標準エラーだけが `same=no`(Y19)。包みが無ければ、標準出力へ何も
#   出さずに 1 を返す(Y20)。受け取った引数の数と引数を自分でも標準出力へ出す包みで、包みに渡す引数が `a b` と空文字列の 2 つで
#   あることを見る(Y21)
# - Y16: プログラムが無ければ `add_lines_after_shebang` は何も置かずに、包みを置いたツリーに包みが無ければ
#   `place_wrapper_copy_over_argument_printing_fake_detector` は、それぞれ 1 を返す
# - Y22・Y23: `place_wrapper_copy_over_argument_printing_fake_detector` は、偽の検出器を既に置いた写す先へ、包みの無いツリーから
#   置くと 1 を返し(Y22。同じ写す先への 1 回目は包みのあるツリーから置いて 0)、PATH の先頭に失敗する `tail`
#   (`failing_program_path_prefix`)を足して、置いた偽の検出器に行を足せなくすると 1 を返す(Y23。Y22 の 1 回目と同じツリーの同じ包みを、
#   別の写す先へ置く)
# - Y24・Y25: `wrapper_with_whole_stdout_summary_of` に、期待の標準出力の全体として空文字列を、期待の標準エラーに Y17 と同じ行を
#   渡す。標準出力へ何も出さない包みは、どちらも `same=yes`(Y24)。偽の検出器の標準出力をそのまま漏らす包み(Y17 と同じ包み)は、
#   標準出力だけが `same=no`(Y25)
# - Y26〜Y36・Y38・Y39: `report_argued_wrapper_cases` に、`place_moved_wrappers` で 2 つの包みを置いた写し `moved`・`place_renamed_wrapper` で
#   包みを置いた写し `renamed`・包みを置かない写し `bare` の置き場と、`bare` に理由を付けた表を渡す(`argued_wrapper_answer_of`)。置いた包みを
#   すべて引数付きで照らしてあれば NG の行を出さない(Y26)。ほかは、NG の行がその写しか包みの 1 行だけになる: 照らしていない包み
#   (Y27 は 2 つの位置の片方、Y28 は改名した形)・包みが消えていて照らせなかった包み(Y29)・照らした記録がディレクトリで読めない写しの
#   包み(Y38)・表に無い包みの無い写し(Y30)・包みを置いた記録が空のファイルの、表に無い写し(Y39)・理由の空の行(Y31)・
#   包みのある写しの行(Y32)・写しの無い行(Y33)・表に 2 行ある写し(Y36)。包みを置いた記録を読めなければ、読めないことが NG の行に
#   なる。写しが 1 つも無い置き場(Y34。ほかの NG の行は照らさない)も、2 つの写しの記録のうち `moved` のものだけがディレクトリで読めない置き場
#   (Y35。NG の行はその 1 行だけ)もそうなる
# - Y37: 包みを置いた記録を書く位置がディレクトリで書けなければ、`place_renamed_wrapper` と `place_moved_wrappers` は 1 を返す
# - Y40: 包みを引数付きで照らした記録を書く位置がディレクトリで書けなければ、`wrapper_with_arguments_summary_of` は、Y17 と同じ包みでも、
#   標準出力へ何も出さずに 1 を返す
# - Y41: PATH の先頭に失敗する `mkdir`(`failing_program_path_prefix`)を足して、検出器を改名した後に包みを置けなくすると、
#   `place_renamed_wrapper` は標準出力へ何も出さずに 1 を返し、元の位置には何も置かない。包みを置いた後に記録しない
#   `place_renamed_wrapper` でも通る対照で、包みを置けなかったことを、続く記録の成功が隠さないことを見る
# - Y42・Y43: `report_argued_wrapper_cases` に、Y26 と同じ 3 つの写しに名前が `.` で始まる写しを足した置き場と、Y26 と同じ表を渡す
#   (`argued_wrapper_answer_of`)。`place_renamed_wrapper` で包みを置いた `.argued` と `.unargued` のうち、引数付きで照らしていない
#   `.unargued` の包みだけが NG になり(Y42)、包みを置いた記録の無い、表に無い写し `.unlisted` だけが NG になる(Y43)
# - U1〜U5: `failing_program_path_prefix_in` に、引数の数と引数を 1 行ずつ標準出力へ出し、標準入力を写して 5 で終わる `tool` を PATH の
#   先頭に置いて渡す。置くディレクトリの後ろに `:` を付けた値を出して 0 で終わる(U1。一時ディレクトリの頭を除いて照らす)。綴り `b* c` を
#   渡して置いた偽物は、引数の並びに綴りを含めば、渡した行を字のまま標準出力へ、読めなかったことを標準エラーへ出して 2 で終わる(U2)。
#   綴りの `*` の位置に別の字が入る引数・綴りの前に空白でない字が付く引数・綴りの後ろに空白でない字が続く引数では落ちず、空文字列を
#   含む引数と標準入力を `tool` に渡して 5 で終わる(U3)。綴りを渡さず、出す行を空にして置いた偽物は、引数が無くても標準出力へ何も
#   出さずに 2 で終わる(U4)。PATH に同じ名前のプログラムが無ければ、何も置かず何も出さずに 1 を返す(U5)。U2〜U4 は
#   `program_answer_of` で照らす
# - U6〜U8: `intercepting_program_path_prefix_in` に、U1〜U5 と同じ `tool` を PATH の先頭に置いて渡す。2 つ目の引数を出す行を渡して置いた偽物は、
#   その行を受け取った引数で先に走らせてから、空文字列を含む引数と標準入力を `tool` に渡して 5 で終わる(U6。`program_answer_of` で照らす)。
#   置くディレクトリのパスが通常のファイルなら(U7)、標準入力を読めなければ `pipefail` に依らず(U8。`pipefail` を下ろしたシェルから、
#   ディレクトリを標準入力にして呼ぶ)、標準出力へ何も出さずに 1 を返す
# - U9・U10: 同じ名前の関数を export したサブシェルで偽物を置き、置いた偽物をパスで呼ぶ(`program_answer_of` で照らす)。
#   `intercepting_program_path_prefix_in` に U1〜U5 と同じ `tool` を PATH の先頭に置いて渡し、2 回目の起動で印を見て 3 で終わる行を
#   渡して置いた偽物は、置いたディレクトリと `tool` のディレクトリを PATH の先頭に置いて呼んでも、自分ではなく `tool` に渡して 5 で
#   終わる(U9。サブシェルの頭で印を外す)。`listed_then_failing_find_path_prefix_of` で置いた `find` は、`bash` と `cat` のリンク
#   だけを並べたディレクトリ(`place_program_links`)を PATH にして、ファイル `a` だけを置いた木で `-type f` を渡すと、関数ではなく本物の
#   `find` で木の下の `a` のパスを出してから 2 で終わる(U10)
# - U11: `intercepting_program_path_prefix_in` に、ファイルの無い組み込み `shopt` を渡すと、何も置かず何も出さずに 1 を返す
# - U12〜U16: `place_self_call_stopper` で置いた印を `run_with_self_call_stopper` で `BASH_ENV` に渡してスクリプトを走らせ、
#   終了コードと、記録を `self_called_programs_of` で読んだものを照らす(`self_call_answer_of`)。U12〜U15 のスクリプトは、
#   自分の引数で数えた段が 50 に届けば 98 で終わる。自分を起こし続けるスクリプトは 97 で終わり、名前が記録に残る(U12)。24 段だけ自分を
#   起こすなら止まらずに 0 で、25 段なら 97 で終わる(U13)。自分を起こす前に `BASH_ENV` を unset するスクリプトも 97 で終わる(U14)。
#   2 つのスクリプトが互いを起こし合うだけなら止まらずに 98 で終わり(U15)、24 段自分を起こしてから、1 回だけ自分を起こす別の
#   スクリプトを起こせば、そちらは 0 から数えて止まらずに 0 で終わる(U16)。止まらなかったときの記録は `無し`
# - U17・U18: `self_called_programs_of` は、記録が無い・空なら `無し` を出し(U17)、記録の名前を重複を除いて並べ替え、空白で
#   つないで出す(U18)
# - U19: `run_with_self_call_stopper` に、U12 のスクリプトを起こす関数を渡すと、そのスクリプトは 97 で終わり、名前が記録に残る
#   (`self_call_answer_of`)
# - U20: `run_with_self_call_stopper` を呼んだ後も、呼んだシェルの `BASH_ENV` は呼ぶ前のまま
# - U21: `self_call_stopper_export_line_of` に空白・`'`・`"`・`\`・`$HOME`・`\\`・`\"` を含むパスを渡して出した行をシェバンの次に置き、U12 の
#   スクリプトを起こすスクリプトを、印を渡さずに走らせると、97 で終わり、名前がそのパスの印の記録に残る
# - U22: `run_with_self_call_stopper` は、印のパスが `$HOME`・`\"`・`\\`・`` ` `` を含んでも、U12 のスクリプトを 97 で止め、名前がそのパスの
#   印の記録に残る(`self_call_answer_of`)
# - U23: 印の下で起こしたスクリプトが、`self_call_stopper_export_line_of` の行で別の印を `BASH_ENV` に export してから U12 のスクリプトを
#   起こしても、先の印で 97 で終わり、名前は先の印の記録にだけ残る(`self_call_answer_of` と、別の印の記録を `self_called_programs_of` で
#   読んだもの)
# - U24: `place_self_call_stopper` に名前を 2 つ渡した印の下で起こした bash では、どちらの名前も関数で、PATH の先頭に置いた同じ名前の
#   偽物へ引数をそのまま渡す(2 つの `type -t` の答えと、それぞれの偽物が出した `偽物 <名前>` と `|<引数>` の並びを `・` でつないで
#   照らす。標準エラーは捨てる)
# - U25: `place_self_call_stopper` に置くパスと記録のファイルだけを渡した印の下で起こした bash には、置くパスの名前の関数も記録の
#   ファイルの名前の関数も無い(名前は 3 番目の引数から取る)
# - U26: `place_self_call_stopper` は、印を書けない置くパス(`/dev/full`)を名前を渡さずに渡すと 1 を返す
# - U27〜U32: 印の下で、自分を起こす前に `BASH_ENV` に `export -n` を掛けるスクリプト(U27)・`declare +x` を掛けるスクリプト(U28)と、
#   関数の中(U29)・サブシェルの中(U30)・コマンド置換の中(U32)で `export -n` を掛けてから自分を起こすスクリプトと、`export -n` を掛けた
#   後に `exec` を使わずに自分を起こすスクリプト(U31)も、97 で終わり、名前が記録に残る(`self_call_answer_of`)
# - U33: `place_self_call_stopper` の印の下で起こした bash は、関数・サブシェル・コマンド置換を走らせても、標準エラーに何も出さずに
#   0 で終わる
# - Q1〜Q3: `place_script_dir_copies` は、渡した 2 つのディレクトリのすべての `.sh` を元の根からと同じパスへ写して 0 で終わる(Q1)。元の根の
#   下に無いディレクトリを先に渡せば、後ろに写せるディレクトリがあっても写さずにやめ、そのパスを標準エラーに出して 1 を返す(Q2。
#   一時ディレクトリの頭を除いて照らす)。ディレクトリを 1 つも渡さなければ、標準エラーに出し、何も写さずに 2 を返す(Q3)
# - FS1: `run_with_file_size_limit` に上限 2 を渡して走らせた bash は、2048 バイトのファイルを書けて(0)、2049 バイトのファイルを書けない(1)
# - FS2: `run_with_file_size_limit` に数でない上限を渡すと、コマンドを走らせずに 1 で終わる
# - CT1: `run_within_cpu_seconds` に上限 7 を渡して走らせたコマンドの `ulimit -t`(ソフトの上限)と `ulimit -Ht`(ハードの上限)はどちらも 7 で、
#   その標準出力・標準エラー・終了コードがそのまま返る
# - CT2: `run_within_cpu_seconds` に数でない上限を渡すと、コマンドを走らせずに理由の行を標準エラーの最後に出して 3 で終わる(その前の
#   行には bash の `ulimit` が出すものが出るので、最後の行だけを照らす)
# - CT3: `run_within_cpu_seconds` を呼んだ後も、呼んだ側のシェルの `ulimit -t` は変わらない
# - FD1〜FD6: `function_line_differences_of` に、一時ディレクトリに置いた 2 つのファイルと関数の行の正規表現を渡し、出した 1 行を照らす。
#   まとまりごとに、その前で最も近い関数の行と消えた行・足された行を出し(FD1)、関数の行は正規表現に当たった部分だけを出し(FD2)、
#   まとまりの前に関数の行が無ければ、後ろにあっても出さない(FD3)。違いが無ければ `無し`(FD4)、照らすファイルが無ければ標準エラーに
#   何も出さずに `比べられない`(FD5)、diff が 40 バイトで切った見出しに正規表現が当たらなければ `照らせない(<見出し>)`(FD6)を出す。
#   FD6 は、FD6 の 2 つのファイルを `diff -U0 -F '^a'` で比べた見出しが関数の行の先頭 40 バイトでなければ(ホストの diff が見出しを
#   40 バイトで切らなければ)飛ばす
#
# 使い方: bash .claude/hooks/lib/cases-fixtures-cases.sh
# 出力が `ok` だけなら期待どおり。`NG` が 1 行でも出たら判定が変わっている。

set -uo pipefail

here="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

source "$here/cases-report.sh" || exit 1
source "$here/cases-fixtures.sh" || exit 1

work="$(mktemp -d)" || exit 1
trap 'remove_ignoring_interrupts "$work"' EXIT

# パスに何があるかを出す。リンクなら `リンク`、通常のファイルなら `通常のファイル:<中身>`、ディレクトリなら `ディレクトリ`、
# 何も無ければ `無い`。
#
# $1 照らすパス
entry_of() {
  if [ -L "$1" ]; then
    echo リンク
    return 0
  fi
  if [ -f "$1" ]; then
    echo "通常のファイル:$(cat "$1")"
    return 0
  fi
  if [ -d "$1" ]; then
    echo ディレクトリ
    return 0
  fi
  echo 無い
}

# 表 `checked_libs` に渡した行を並べた `lib-users.sh` を置く。
#
# $1 置くパス
# $2 表の行(1 行 1 つ)
place_checked_libs_table() {
  printf '%s\n' "checked_libs=\"\$(cat <<'checked_libs'" "$2" checked_libs ')"' | place_file_under "$(dirname -- "$1")" "$(basename -- "$1")"
}


# 実体が通常のファイルの `*.sh` だけを写す

mkdir -p "$work/targets" "$work/kinds/dir.sh" || exit 1
printf 'linked' >"$work/targets/file.txt" || exit 1
printf 'real' >"$work/kinds/real.sh" || exit 1
printf 'note' >"$work/kinds/note.txt" || exit 1
ln -s "$work/targets/file.txt" "$work/kinds/link.sh" || exit 1
ln -s "$work/targets" "$work/kinds/dirlink.sh" || exit 1
ln -s "$work/nowhere" "$work/kinds/broken.sh" || exit 1

kinds_status=0
place_script_copies "$work/kinds" "$work/kinds-copy" || kinds_status=$?
report 0 "$kinds_status" "S0 リンク・ディレクトリ・.sh 以外のファイルが混ざっていても、写して 0 で終わる"
report 通常のファイル:linked "$(entry_of "$work/kinds-copy/link.sh")" "S1 通常のファイルを指すリンクの .sh は、リンク先の中身の通常のファイルとして写る"
report 通常のファイル:real "$(entry_of "$work/kinds-copy/real.sh")" "S2 通常のファイルの .sh は、そのまま写る"
report 無い "$(entry_of "$work/kinds-copy/dirlink.sh")" "S3 ディレクトリを指すリンクの .sh は写らない"
report 無い "$(entry_of "$work/kinds-copy/broken.sh")" "S4 壊れたリンクの .sh は写らない"
report 無い "$(entry_of "$work/kinds-copy/dir.sh")" "S5 名前が .sh で終わるディレクトリは写らない"
report 無い "$(entry_of "$work/kinds-copy/note.txt")" "S6 .sh 以外の通常のファイルは写らない"

recording_cp_prefix="$(intercepting_program_path_prefix_in "$work/recording-cp-bin" cp <<SH
echo x >>$(printf '%q' "$work/recording-cp.log")
SH
)" || exit 1
mkdir -p "$work/several" || exit 1
printf 'one' >"$work/several/one.sh" || exit 1
printf 'two' >"$work/several/two.sh" || exit 1
printf 'three' >"$work/several/three.sh" || exit 1
several_status=0
PATH="$recording_cp_prefix$PATH" place_script_copies "$work/several" "$work/several-copy" || several_status=$?
several_cp_runs="$(($(wc -l <"$work/recording-cp.log")))"
report '終了コード 0・写し 3 件・cp 1 回' \
  "終了コード $several_status・写し $(entry_count_at_depth_of "$work/several-copy" 1) 件・cp $several_cp_runs 回" \
  "S7 写す .sh が 3 つあっても、cp を 1 回だけ起動して写す"


# 写せなければ 1 を返す

mkdir -p "$work/blocked" "$work/blocked-copy/a.sh" || exit 1
printf 'a' >"$work/blocked/a.sh" || exit 1
blocked_status=0
place_script_copies "$work/blocked" "$work/blocked-copy" 2>/dev/null || blocked_status=$?
report 1 "$blocked_status" "C1 写し先に同じ名前のディレクトリがあって写せなければ、1 を返す"

mkdir -p "$work/partly-blocked" "$work/partly-blocked-copy/b.sh" || exit 1
printf 'a' >"$work/partly-blocked/a.sh" || exit 1
printf 'b' >"$work/partly-blocked/b.sh" || exit 1
partly_blocked_status=0
place_script_copies "$work/partly-blocked" "$work/partly-blocked-copy" 2>/dev/null || partly_blocked_status=$?
report '終了コード 1・通常のファイル:a' "終了コード $partly_blocked_status・$(entry_of "$work/partly-blocked-copy/a.sh")" \
  "C2 写せる .sh と写せない .sh が混ざっていれば、1 を返し、写せたものは写し先に残る"


# 元がディレクトリでなければ理由を出して 1、*.sh が無くても写し先を作る

# 写す元を渡して `place_script_copies` を呼び、`終了コード <終了コード>` に、元のパスが標準エラーに出たかを `・理由あり` /
# `・理由なし` で足して出す。
#
# $1 写す元
# $2 写し先
source_error_answer_of() {
  local status=0 stderr
  place_script_copies "$1" "$2" 2>"$work/source-error.stderr" || status=$?
  stderr="$(cat "$work/source-error.stderr")"
  if grep -qF -- "$1" <<<"$stderr"; then
    echo "終了コード $status・理由あり"
    return 0
  fi
  echo "終了コード $status・理由なし"
}

printf 'file' >"$work/not-a-dir" || exit 1
report 終了コード\ 1・理由あり "$(source_error_answer_of "$work/not-a-dir" "$work/not-a-dir-copy")" "N1 元が通常のファイルなら、そのパスを標準エラーに出して 1 を返す"
report 終了コード\ 1・理由あり "$(source_error_answer_of "$work/missing" "$work/missing-copy")" "N2 元が無ければ、そのパスを標準エラーに出して 1 を返す"

mkdir -p "$work/no-scripts" || exit 1
printf 'note' >"$work/no-scripts/note.txt" || exit 1
no_scripts_status=0
place_script_copies "$work/no-scripts" "$work/no-scripts-copy" || no_scripts_status=$?
no_scripts_answer="終了コード $no_scripts_status・$(entry_of "$work/no-scripts-copy")・中身 $(entry_count_at_depth_of "$work/no-scripts-copy" 1) 件"
report "終了コード 0・ディレクトリ・中身 0 件" "$no_scripts_answer" "E1 元に .sh が 1 つも無くても 0 で終わり、写し先を空のディレクトリとして作る"


# 表のディレクトリを同じ根からのパスへ写す

mkdir -p "$work/rows/src/sub" || exit 1
printf 'top' >"$work/rows/src/top.sh" || exit 1
printf 'sub' >"$work/rows/src/sub/s.sh" || exit 1
place_checked_libs_table "$work/rows/lib-users.sh" '/top-lib.sh|sub' || exit 1
rows_dirs="$(checked_lib_dirs_of "$work/rows/lib-users.sh")"
report ,sub "${rows_dirs//$'\n'/,}" "F1 表の行 /top-lib.sh|sub から、表のディレクトリとして空の行と sub が出る(, 区切り)"

rows_status=0
place_checked_lib_dir_copies "$work/rows/lib-users.sh" "$work/rows/src" "$work/rows/dst" || rows_status=$?
report 0 "$rows_status" "R0 表のディレクトリに空の行があっても、写して 0 で終わる"
report 通常のファイル:sub "$(entry_of "$work/rows/dst/sub/s.sh")" "R1 表の照らすディレクトリの .sh は、元の根からと同じパスへ写る"
report 無い "$(entry_of "$work/rows/dst/top.sh")" "R2 表のディレクトリの空の行からは、元の根の直下の .sh を写さない"

unreadable_status=0
place_checked_lib_dir_copies "$work/no-lib-users.sh" "$work/rows/src" "$work/unreadable-dst" 2>/dev/null || unreadable_status=$?
report 1 "$unreadable_status" "L1 lib-users.sh が無ければ、1 を返す"


# 当てる関数が選ぶ行をちょうど 1 行出す

# `case_line_of` に渡した引数のまま呼び、出したものに `・終了コード <終了コード>` を足して出す。
#
# $@ `case_line_of` に渡す引数(出力・ケース名・当てる関数)
case_line_result_of() {
  local line status=0
  line="$(case_line_of "$@")" || status=$?
  echo "$line・終了コード $status"
}

# 行が対象のケース名で始まるか。
#
# $1 行
# $2 対象のケース名
is_line_starting_with_case() {
  [[ "$1" == "$2"* ]]
}

single_line_output="$(printf '%s\n' 'ok   K1対象' 'ok   K1対象 の後ろ' 'ok   前K1対象')"
report 'ok   K1対象・終了コード 0' "$(case_line_result_of "$single_line_output" K1対象 is_report_line_of_case)" \
  "K1 行末が空白とケース名の行が 1 行だけなら、その行を出して 0 を返す(名前を行の途中に含む行・空白でない字の直後に名前が続く行は選ばない)"

two_lines_output="$(printf '%s\n' 'ok   K2対象' 'NG   K2対象')"
report '該当 2 行・終了コード 1' "$(case_line_result_of "$two_lines_output" K2対象 is_report_line_of_case)" \
  "K2 当たる行が 2 行なら、該当 2 行 を出して 1 を返す"

report '該当 0 行・終了コード 1' "$(case_line_result_of 'ok   別のケース' K3対象 is_report_line_of_case)" \
  "K3 当たる行が無ければ、該当 0 行 を出して 1 を返す"

star_output="$(printf '%s\n' 'ok   K4*対象' 'ok   K4の対象')"
report 'ok   K4*対象・終了コード 0' "$(case_line_result_of "$star_output" 'K4*対象' is_report_line_of_case)" \
  "K4 ケース名の * は字として当て、* の位置に別の字が入った行は選ばない"

starting_output="$(printf '%s\n' 'K5対象: 先頭' 'ok   K5対象')"
report 'K5対象: 先頭・終了コード 0' "$(case_line_result_of "$starting_output" K5対象 is_line_starting_with_case)" \
  "K5 渡した当てる関数が選ぶ行を出す(行末がケース名の行ではなく、ケース名で始まる行)"


# 写しの判定表の出力から 1 つのケースの判定を読む

decoy_verdict_output="$(printf '%s\n' 'ok   前K6対象' 'NG   K6対象')"
report NG "$(verdict_of_case "$decoy_verdict_output" K6対象)" \
  "K6 verdict_of_case は、空白でない字の直後にケース名が続く行を選ばず、行末が空白とケース名の行の判定を読む"


# 出力を読めない・当てる関数が 0・1 以外で終わったときを、当たる行の数で答えない

# 行が `ok` と空白 3 つで始まれば 0 を、そうでなければ 2 を返す。
#
# $1 行
# $2 対象のケース名(見ない)
fails_unless_ok_line() {
  [[ "$1" == 'ok   '* ]] && return 0
  return 2
}

# 行が `ok` と空白 3 つで始まれば 0 を、`NG` と空白 3 つで始まれば 3 を、そうでなければ 1 を返す。
#
# $1 行
# $2 対象のケース名(見ない)
fails_on_ng_line() {
  [[ "$1" == 'ok   '* ]] && return 0
  [[ "$1" == 'NG   '* ]] && return 3
  return 1
}

filler_past_pipe_capacity="$(lines_past_pipe_capacity '埋め草の行')"

unreadable_output="$(printf '%s\n' 'ok   K7対象' "$filler_past_pipe_capacity")"
report '出力を読めない・終了コード 2' \
  "$(with_unwritable_here_string case_line_result_of "$unreadable_output" K7対象 is_report_line_of_case)" \
  "K7 here-string の一時ファイルを書けず出力を読めなければ、当たる行があっても 出力を読めない を出して 2 を返す"

report '当てる関数が 127 で終わった・終了コード 2' \
  "$(case_line_result_of "$(printf '%s\n' 'ok   K8対象' 'NG   K8対象')" K8対象 undefined_matcher 2>/dev/null)" \
  "K8 当てる関数が見つからなければ、当てる関数が 127 で終わった を出して 2 を返す"

failing_first_output="$(printf '%s\n' 'NG   K9対象' 'ok   K9対象')"
report '当てる関数が 2 で終わった・終了コード 2' \
  "$(case_line_result_of "$failing_first_output" K9対象 fails_unless_ok_line)" \
  "K9 当てる関数が 0・1 以外で終わる行があれば、その後ろに選ぶ行があっても 当てる関数が 2 で終わった を出して 2 を返す"

unreadable_verdict_output="$(printf '%s\n' 'NG   K10対象' "$filler_past_pipe_capacity")"
report 出力を読めない "$(with_unwritable_here_string verdict_of_case "$unreadable_verdict_output" K10対象)" \
  "K10 verdict_of_case は、here-string の一時ファイルを書けず出力を読めなければ、出力を読めない を出す"

failing_after_selected_output="$(printf '%s\n' 'ok   K11対象' 'NG   K11対象' '--   K11対象')"
report '当てる関数が 3 で終わった・終了コード 2' \
  "$(case_line_result_of "$failing_after_selected_output" K11対象 fails_on_ng_line)" \
  "K11 選ぶ行の後ろで当てる関数が 0・1 以外で終われば、選んだ行が 1 行でもその行を出さずに 当てる関数が 3 で終わった を出して 2 を返す"


# 写しの判定表の出力から 1 つのケースの行が照らした判定を読む

spaced_ok_output="$(report 'exit=2 usage_on_stderr=yes' 'exit=2 usage_on_stderr=yes' G1対象)"
report 'exit=2 usage_on_stderr=yes' "$(reported_decision_of_case "$spaced_ok_output" G1対象)" \
  "G1 reported_decision_of_case は、ok の行から、空白を含む期待をそのまま読む"

short_ok_output="$(report ab ab G2対象)"
report ab "$(reported_decision_of_case "$short_ok_output" G2対象)" \
  "G2 reported_decision_of_case は、ok の行から、4 字に満たない期待を report が後ろに詰めた空白を除いて読む"

spaced_ng_output="$(report 'exit=2 usage_on_stderr=no' 'exit=1 usage_on_stderr=yes' G3対象)"
report 'exit=1 usage_on_stderr=yes' "$(reported_decision_of_case "$spaced_ng_output" G3対象)" \
  "G3 reported_decision_of_case は、NG の行から、期待ではなく空白を含む got= の値を読む"

empty_got_output="$(report exit127 '' G4対象)"
report '' "$(reported_decision_of_case "$empty_got_output" G4対象)" \
  "G4 reported_decision_of_case は、NG の行の got= の値が空なら、空を読む"

starred_output="$(report a 'b G5x対象(注)' 'G5*対象(注)'; report c c 'G5x対象(注)')"
report 'b G5x対象(注)' "$(reported_decision_of_case "$starred_output" 'G5*対象(注)')" \
  "G5 reported_decision_of_case は、ケース名の * と ( を字として当て、got= の値が * の位置に別の字が入ったケース名を含んでもそのまま読む"

report '該当 0 行' "$(reported_decision_of_case "$(report a a 別のケース)" G6対象)" \
  "G6 reported_decision_of_case は、当たる行が無ければ 該当 0 行 を出す"

doubled_output="$(report a a G7対象; report b c G7対象)"
report '該当 2 行' "$(reported_decision_of_case "$doubled_output" G7対象)" \
  "G7 reported_decision_of_case は、当たる行が 2 行なら 該当 2 行 を出す"

report NG "$(reported_decision_of_case 'NG   数えられない G8対象' G8対象)" \
  "G8 reported_decision_of_case は、NG で始まっても expected= と got= を持たない行からは、先頭の語を読む"

report okay "$(reported_decision_of_case 'okay 何か G9対象' G9対象)" \
  "G9 reported_decision_of_case は、ok の後ろに空白 3 つが続かない行からは、先頭の語を読む"

repeated_got_output="$(report a 'x got=y' G10対象)"
report 'x got=y' "$(reported_decision_of_case "$repeated_got_output" G10対象)" \
  "G10 reported_decision_of_case は、NG の行の got= の値が got= を含んでも、最初の got= の後ろをそのまま読む"

spaced_name_output="$(report a b 'G11 空白を含む 対象')"
report b "$(reported_decision_of_case "$spaced_name_output" 'G11 空白を含む 対象')" \
  "G11 reported_decision_of_case は、空白を含むケース名を名前の全体で当て、NG の行の got= の値だけを読む"

report ok "$(reported_decision_of_case 'ok x  G12対象' G12対象)" \
  "G12 reported_decision_of_case は、ok の後ろの空白が 1 つの行からは、先頭の語を読む"

report NG "$(reported_decision_of_case 'NG x got=y  G13対象' G13対象)" \
  "G13 reported_decision_of_case は、NG の後ろに expected= が続かず got= を持つ行からは、先頭の語を読む"

option_like_ok_output="$(report -n -n G14対象)"
report -n "$(reported_decision_of_case "$option_like_ok_output" G14対象)" \
  "G14 reported_decision_of_case は、ok の行の期待が echo のオプションの綴り(-n)でも、そのまま読む"

option_like_got_output="$(report a -E G15対象)"
report -E "$(reported_decision_of_case "$option_like_got_output" G15対象)" \
  "G15 reported_decision_of_case は、NG の行の got= の値が echo のオプションの綴り(-E)でも、そのまま読む"

padded_got_output="$(report a ' y ' G16対象)"
report ' y ' "$(reported_decision_of_case "$padded_got_output" G16対象)" \
  "G16 reported_decision_of_case は、NG の行の got= の値の前後の空白を、落とさずに読む"

leading_spaces_ok_output="$(report '  a b' '  a b' G17対象)"
report '  a b' "$(reported_decision_of_case "$leading_spaces_ok_output" G17対象)" \
  "G17 reported_decision_of_case は、ok の行の期待の前の空白を、落とさずに読む"

decoy_answer_output="$(printf '%s\n' 'ok   1件   前G18対象' 'NG   expected=1件 got=確かめられない  G18対象')"
report 確かめられない "$(reported_decision_of_case "$decoy_answer_output" G18対象)" \
  "G18 reported_decision_of_case は、空白でない字の直後にケース名が続く行を選ばず、行末が空白とケース名の行の判定を読む"


# 写しの判定表の出力から 1 つのケースの行に続く詳細の行を読む

decoy_details_output="$(printf '%s\n' '       余分 y' 'ok   一致 前G19対象' '       余分 z' 'NG   expected=一致 got=食い違う  G19対象' '       欠け a' '       余分 a2' \
  'ok   一致 後G19対象' '       余分 b' 'NG   expected=一致 got=食い違う  別のケース' '       余分 c')"
report "欠け a; 余分 a2" "$(details_of_case "$decoy_details_output" G19対象)" \
  "G19 details_of_case は、対象のケースの報告の行に続く詳細の行だけを読んで ; でつなぎ、どの報告の行にも続かない詳細・前のケースの詳細・名前に対象のケース名を含むケースの詳細・後ろのケースの詳細を読まない"

duplicated_details_output="$(printf '%s\n' 'NG   expected=一致 got=食い違う  G20対象' '       欠け a' 'ok   一致 G20対象')"
report "該当 2 行" "$(details_of_case "$duplicated_details_output" G20対象)" \
  "G20 details_of_case は、対象のケースの報告の行が 2 行あれば詳細を読まず、該当 2 行 を出す"

unreadable_details_output="$(printf '%s\n' 'NG   expected=一致 got=食い違う  G21対象' '       欠け a'; lines_past_pipe_capacity '埋め草の行')"
report 出力を読めない "$(with_unwritable_here_string details_of_case "$unreadable_details_output" G21対象)" \
  "G21 details_of_case は、here-string の一時ファイルを書けず出力を読めなければ、詳細を読まずに 出力を読めない を出す"

detail_lines_output="$(printf '%s\n' 'NG   expected=一致 got=食い違う  前のケース' '       余分 y' 'NG   expected=一致 got=食い違う  G22対象' '       ' '       欠け a; 余分 b' \
  '       余分 c' 'NG   expected=一致 got=食い違う  後ろのケース' '       余分 z')"
report '|欠け a; 余分 b|余分 c|' "$(detail_lines_of_case "$detail_lines_output" G22対象 | tr '\n' '|')" \
  "G22 detail_lines_of_case は、対象のケースの報告の行に続く詳細の行だけを、先頭の空の詳細も ; を含む詳細もそのまま 1 行ずつ出し、前後のケースの詳細を出さない(| 区切り)"


# 表の 1 列目が値と一致する行を数える

# 渡した引数のまま `row_count_of` を呼び、`<出したもの>・終了コード <終了コード>` を出す。
#
# $@ `row_count_of` に渡す引数(表・1 列目の値)
row_count_result_of() {
  local count status=0
  count="$(row_count_of "$@")" || status=$?
  echo "$count・終了コード $status"
}

counted_table="$(printf '%s\n' 'Q対象|a' 'Qほか|b' 'Q対象|c' 'Qほか|d')"
report '2・終了コード 0' "$(row_count_result_of "$counted_table" Q対象)" \
  "I2 row_count_of は、最後の行が一致しない表でも、1 列目が一致する行の数を出して 0 を返す"
past_capacity_table="$(printf '%s\n' 'Q対象|a' "$filler_past_pipe_capacity")"
report '・終了コード 1' "$(with_unwritable_here_string row_count_result_of "$past_capacity_table" Q対象)" \
  "I3 row_count_of は、here-string の一時ファイルを書けず表を読めなければ、何も出さずに 1 を返す"

listed_once_premise=no
here_string_readable_without_temp_files Q対象 && ! here_string_readable_without_temp_files "$past_capacity_table" && listed_once_premise=yes
listed_once_label="I4 report_listed_once_cases は、両方の表に載るものを、片方の表を読めないときに 1 行だけと数えず、表を読めないと照らす"
if [ "$listed_once_premise" = yes ]; then
  listed_once_output="$(with_unwritable_here_string report_listed_once_cases Q対象 'Q対象|a' "$past_capacity_table" は一度だけ載る 表)"
  report 表を読めない "$(reported_decision_of_case "$listed_once_output" 'C:Q対象 は一度だけ載る')" "$listed_once_label"
else
  report_skipped_cases '一時ファイルを書けない bash で、1 行の here-string が通り、パイプの容量を超える here-string が落ちる、が成り立たない' \
    "$listed_once_label"
fi

listed_twice_output="$(report_listed_once_cases Q対象 "$(printf '%s\n' 'Qほか|a' 'Q対象|b')" 'Q対象|c' は一度だけ載る 表)"
report 2 "$(reported_decision_of_case "$listed_twice_output" 'C:Q対象 は一度だけ載る')" \
  "I5 report_listed_once_cases は、両方の表に 1 行ずつ載るものを、1 行だけと数えず、2 と照らす"

rest_table="$(printf '%s\n' 'a*b|後ろに字が続く' 'axx|パターンなら当たる' 'a*|x|y  z' 'a*|2 つ目')"
rest="$(row_rest_of 'a*' <<<"$rest_table")"
report '終了コード 0・x|y  z' "終了コード $?・$rest" \
  "I6 row_rest_of は、1 列目が字で一致する最初の行の、残りの列をそのまま出して 0 を返す"
rest="$(row_rest_of a <<<"$rest_table")"
report '終了コード 1・' "終了コード $?・$rest" "I7 row_rest_of は、1 列目が一致する行が無ければ、何も出さずに 1 を返す"
rest="$(row_rest_of a <<<'a|x|')"
report '終了コード 0・x' "終了コード $?・$rest" "I8 row_rest_of は、残りが 1 列だけで行末が | なら、その | を出さない"


# ループに読ませるヒアドキュメントの中身を読む

printf '%s\n' 'ROWS="$(cat <<'"'"'ROWS'"'"'' '変数の表の行' ROWS ')"' 'while read -r row; do' '  :' \
  "done <<'OTHER'" '別の表の行' OTHER 'while read -r row; do' '  :' "done <<'ROWS'" '1|一つ目' '2|二つ目' ROWS '後ろの行' \
  >"$work/loop-heredoc.sh" || exit 1
loop_rows="$(loop_heredoc_of "$work/loop-heredoc.sh" ROWS)"
report '1|一つ目,2|二つ目' "${loop_rows//$'\n'/,}" \
  "D1 loop_heredoc_of は、done <<'ROWS' の行の次から区切り ROWS の行の前までを読み、同じ区切りの変数のヒアドキュメント・別の区切りの表・区切りの後ろの行は読まない(, 区切り)"
report '' "$(loop_heredoc_of "$work/loop-heredoc.sh" ROW)" \
  "D2 loop_heredoc_of は、渡した区切りの表が無ければ、前の部分が同じ区切り ROWS の表も読まずに何も出さない"

printf '%s\n' 'while read -r row; do' '  :' "  done <<'ROWS'" '字下げした行の表' ROWS 'while read -r row; do' '  :' \
  "done <<'ROWS'" '1|読む表' ROWS >"$work/indented-loop-heredoc.sh" || exit 1
indented_rows="$(loop_heredoc_of "$work/indented-loop-heredoc.sh" ROWS)"
report '1|読む表' "${indented_rows//$'\n'/,}" \
  "D3 loop_heredoc_of は、字下げした done <<'ROWS' の行の表を読まず、字下げの無い done <<'ROWS' の行の表を読む(, 区切り)"

printf '%s\n' 'while read -r row; do' '  :' "done <<'ROWS' x" '後ろに文字が続く行の表' ROWS 'while read -r row; do' '  :' \
  "done <<'ROWS'" '1|読む表' ROWS >"$work/trailing-loop-heredoc.sh" || exit 1
trailing_rows="$(loop_heredoc_of "$work/trailing-loop-heredoc.sh" ROWS)"
report '1|読む表' "${trailing_rows//$'\n'/,}" \
  "D4 loop_heredoc_of は、done <<'ROWS' の後ろに文字が続く行の表を読まず、done <<'ROWS' だけの行の表を読む(, 区切り)"

printf '%s\n' 'while read -r row; do' '  :' "done <<'ROWS'" '1|一つ目の表' ROWS 'while read -r row; do' '  :' \
  "done <<'ROWS'" '2|二つ目の表' ROWS '後ろの行' >"$work/twice-loop-heredoc.sh" || exit 1
twice_rows="$(loop_heredoc_of "$work/twice-loop-heredoc.sh" ROWS)"
report '1|一つ目の表,2|二つ目の表' "${twice_rows//$'\n'/,}" \
  "D5 loop_heredoc_of は、done <<'ROWS' の行の表が 2 つあれば、2 つの中身をこの順に並べて読む(, 区切り)"


# 行の並びをパイプの容量を超えるまで繰り返す

# 渡した並びを `rows_repeated_past_pipe_capacity_of` で繰り返したもののバイト数と、そこから 1 回分（並びと改行）を減らした
# バイト数を、それぞれ `bytes_against_pipe_capacity_of` で `<全体>・1 回減らすと<減らした後>` の形に出す。数えられなければ 1 を返す。
#
# $1 繰り返す行の並び
repeated_bytes_answer_of() {
  local bytes
  bytes="$(rows_repeated_past_pipe_capacity_of "$1" | wc -c)" || return 1
  printf '%s・1 回減らすと%s\n' "$(bytes_against_pipe_capacity_of "$bytes")" \
    "$(bytes_against_pipe_capacity_of "$((bytes - ${#1} - 1))")"
}

report '容量を超える・1 回減らすと容量以下' "$(repeated_bytes_answer_of abc)" \
  "B1 1 行の並びは、繰り返すとパイプの容量を超え、1 回分を減らせば容量以下になる"
report '容量を超える・1 回減らすと容量以下' "$(repeated_bytes_answer_of $'ab\ncd')" \
  "B2 改行を含む並びも、繰り返すとパイプの容量を超え、1 回分を減らせば容量以下になる"


# 根の下の `*.sh` を並べる

# `a.sh` を置いた根で、`pipefail` を下ろしたシェルから、一覧を出してから落ちる偽の `find`
# (`listed_then_failing_find_path_prefix_of`)を PATH の先頭に置いて `shell_scripts_of` を呼び、`0 で終わった` か
# `0 以外で終わった` を出す。根か偽の `find` を置けなければ `偽の find を置けなかった` を出す。
#
# $1 置くルート
listing_status_with_failing_find_of() {
  local root="$1" prefix
  { printf ':\n' | place_program "$root/a.sh"; } || {
    echo "偽の find を置けなかった"
    return 0
  }
  prefix="$(listed_then_failing_find_path_prefix_of "$root.bin")" || {
    echo "偽の find を置けなかった"
    return 0
  }
  (
    set +o pipefail
    PATH="$prefix$PATH"
    if shell_scripts_of "$root" >/dev/null; then
      echo "0 で終わった"
    else
      echo "0 以外で終わった"
    fi
  )
}

report "0 以外で終わった" "$(listing_status_with_failing_find_of "$work/listing")" \
  "H1 shell_scripts_of は、pipefail を下ろしたシェルから呼んでも、find が一覧を出してから落ちれば 0 以外を返す"

# 根にファイルを 1 つ置いて `shell_scripts_of` を呼び(標準出力は `<根>.out`、標準エラーは `<根>.err` に受ける)、
# `<0 で終わった|0 以外で終わった> 標準エラーのパス=<置いたファイルのパスがそのまま出ていれば あり、無ければ 無し>
# 標準出力のほかの行=<置いたファイルのパスを改行で分けたどの行とも違う行の数>` を出す。ファイルを置けなければ
# `ファイルを置けなかった` を出す。
#
# $1 根(無ければ作る)
# $2 置くファイルの、根からのパス
listing_answer_with_file_of() {
  local path="$1/$2" ended="0 で終わった" path_in_stderr=無し
  place_file_under "$1" "$2" <<<':' || {
    echo "ファイルを置けなかった"
    return 0
  }
  shell_scripts_of "$1" >"$1.out" 2>"$1.err" || ended="0 以外で終わった"
  [[ "$(cat "$1.err")" == *"$path"* ]] && path_in_stderr=あり
  echo "$ended 標準エラーのパス=$path_in_stderr 標準出力のほかの行=$(grep -vxFc -e "$path" "$1.out")"
}

report "0 以外で終わった 標準エラーのパス=あり 標準出力のほかの行=0" \
  "$(listing_answer_with_file_of "$work/newline-file" $'a\nb.sh')" \
  "H4 shell_scripts_of は、名前に改行を含む .sh があれば、標準出力に理由の行を混ぜずに、そのパスを標準エラーへ出して 0 以外を返す"
report "0 以外で終わった 標準エラーのパス=あり 標準出力のほかの行=0" \
  "$(listing_answer_with_file_of "$work/newline-directory" $'a\nb/c.sh')" \
  "H5 shell_scripts_of は、改行を含む名前のディレクトリの下に .sh があれば、標準出力に理由の行を混ぜずに、そのパスを標準エラーへ出して 0 以外を返す"
report "0 で終わった 標準エラーのパス=無し 標準出力のほかの行=0" \
  "$(listing_answer_with_file_of "$work/newline-text" $'a\nb.txt')" \
  "H6 shell_scripts_of は、名前に改行を含むファイルが .sh でなければ 0 で終わる"
report "0 で終わった 標準エラーのパス=無し 標準出力のほかの行=0" \
  "$(listing_answer_with_file_of "$work/newline-pruned" $'node_modules/a\nb.sh')" \
  "H7 shell_scripts_of は、名前に改行を含む .sh が node_modules の下なら 0 で終わる"

ranged="$work/ranged"
for ranged_name in b-test.sh lib/a-cases.sh lib/cases-lib.sh lib/mycases.sh lib/a-cases-lib.sh lib/a-cases.bash node_modules/c-cases.sh; do
  place_program "$ranged/$ranged_name" <<<'exit 0' || exit 1
done
listed="$(case_scripts_of "$ranged")"
listed="$?・${listed//$'\n'/|}"
report '0・<根>/b-test.sh|<根>/lib/a-cases.sh' "${listed//"$ranged"/<根>}" \
  "H19 case_scripts_of は、*-cases.sh と *-test.sh だけを 1 行 1 本で並べる"
ranged_find_prefix="$(listed_then_failing_find_path_prefix_of "$work/ranged-bin")" || exit 1
ranged_status=0
PATH="$ranged_find_prefix$PATH" case_scripts_of "$ranged" >/dev/null || ranged_status='0 以外'
report '0 以外' "$ranged_status" "H20 case_scripts_of は、find が一覧を出してから落ちれば 0 以外を返す"
report 範囲にある "$(shell_script_range_answer_of "$ranged" lib/cases-lib.sh b-test.sh)" \
  "H21 shell_script_range_answer_of は、渡したパスがすべて一覧にあれば、範囲にあると答える"
report '範囲に無い 範囲に無い 範囲に無い' \
  "$(shell_script_range_answer_of "$ranged" b-test.sh missing.sh) $(shell_script_range_answer_of "$ranged" lib/cases-lib) $(shell_script_range_answer_of "$ranged" lib/cases.lib.sh)" \
  "H22 shell_script_range_answer_of は、在るパスに無いパスを混ぜても、在るパスの途中まででも、正規表現で当たるだけの綴りでも、範囲に無いと答える"
report 一覧を出せなかった "$(PATH="$ranged_find_prefix$PATH" shell_script_range_answer_of "$ranged" b-test.sh)" \
  "H23 shell_script_range_answer_of は、find が一覧を出してから落ちれば、渡したパスが一覧に出ていても、一覧を出せなかったと答える"

# 根に `a.sh`・`.x/e.sh`・`target/b.sh`・`node_modules/c.sh`・`.git/d.sh` を置いて `shell_scripts_of` を呼び、`<終了コード>・<並べた
# パスの根を `<根>` に直して `|` でつないだもの>` を出す。置けなければ `置けなかった` を出す。
#
# $1 根(無ければ作る)
named_root_listing_of() {
  local root="$1" entry listed status
  for entry in a.sh .x/e.sh target/b.sh node_modules/c.sh .git/d.sh; do
    place_program "$root/$entry" <<<'exit 0' || {
      echo 置けなかった
      return 0
    }
  done
  listed="$(shell_scripts_of "$root")"
  status=$?
  listed="${listed//$'\n'/|}"
  echo "$status・${listed//"$root"/<根>}"
}

report '0・<根>/.x/e.sh|<根>/a.sh' "$(named_root_listing_of "$work/named-root/target")" \
  "H24 shell_scripts_of は、根の名前が target でも、根の下の .sh を根の直下の隠しディレクトリの下も含めて並べ、根の下の target・node_modules・.git の下は並べない"
report '0・<根>/.x/e.sh|<根>/a.sh' "$(named_root_listing_of "$work/named-root/node_modules")" \
  "H25 shell_scripts_of は、根の名前が node_modules でも、根の下の .sh を根の直下の隠しディレクトリの下も含めて並べ、根の下の target・node_modules・.git の下は並べない"
report '0・<根>/.x/e.sh|<根>/a.sh' "$(named_root_listing_of "$work/named-root/.git")" \
  "H26 shell_scripts_of は、根の名前が .git でも、根の下の .sh を根の直下の隠しディレクトリの下も含めて並べ、根の下の target・node_modules・.git の下は並べない"


# 表に行の名前で書いた置くものを、スクリプトとして置く

# 行の名前 `one`・`two` を、`echo 1`・`echo 2` の行にする。ほかの名前なら何も出さずに 1 を返す。
#
# $1 行の名前
numbered_line_of() {
  case "$1" in
    one) echo 'echo 1' ;;
    two) echo 'echo 2' ;;
    *) return 1 ;;
  esac
}

# ディレクトリの直下にあるもの(`.` で始まる名前を含む)の名前を、バイトで比べた昇順に空白でつないで出す。
#
# $1 ディレクトリ
entry_names_of() (
  shopt -s nullglob dotglob
  LC_ALL=C
  local entries=("$1"/*)
  echo "${entries[*]##*/}"
)

placed="$work/line-names"
placed_status=0
place_scripts_from_line_names numbered_line_of 'a.sh=one,two lib/deep/b.sh=two' "$placed" || placed_status=$?
report '終了コード 0・#!/usr/bin/env bash|echo 1|echo 2|' "終了コード $placed_status・$(tr '\n' '|' <"$placed/a.sh")" \
  "A1 place_scripts_from_line_names は、名前の指す行を書いた順にシェバンの次から並べたスクリプトを置いて 0 で終わる"
report 2 "$("$placed/lib/deep/b.sh" 2>/dev/null)" \
  "A2 place_scripts_from_line_names は、2 本目も、親のディレクトリを作って実行できるスクリプトとして置く"

unlisted_status=0
(
  set +o pipefail
  place_scripts_from_line_names numbered_line_of 'a.sh=two b.sh=one,unlisted,two c.sh=one' "$work/line-names-unlisted"
) || unlisted_status=$?
report '終了コード 1・置いたもの a.sh b.sh・b.sh #!/usr/bin/env bash|echo 1|' \
  "終了コード $unlisted_status・置いたもの $(entry_names_of "$work/line-names-unlisted")・b.sh $(tr '\n' '|' <"$work/line-names-unlisted/b.sh")" \
  "A3 place_scripts_from_line_names は、pipefail を下ろしたシェルから呼んでも、知らない名前が 2 本目の途中にあれば、そこまでに置いたものを残し、3 本目を置かずに 1 を返す"

empty_status=0
place_scripts_from_line_names numbered_line_of - "$work/line-names-empty" || empty_status=$?
report '終了コード 0・ディレクトリ・0 件' \
  "終了コード $empty_status・$(entry_of "$work/line-names-empty")・$(entry_count_at_depth_of "$work/line-names-empty" 1) 件" \
  "A4 place_scripts_from_line_names は、- なら空の根だけを作って 0 で終わる"

: >"$work/line-names-file" || exit 1
blocked_root_status=0
place_scripts_from_line_names numbered_line_of - "$work/line-names-file" 2>/dev/null || blocked_root_status=$?
report 1 "$blocked_root_status" "A5 place_scripts_from_line_names は、何も置かないときでも、根のパスに通常のファイルがあれば 1 を返す"

parentless_status=0
place_scripts_from_line_names numbered_line_of a.sh=one "$work/line-names-parentless/deep/root" || parentless_status=$?
existing_status=0
place_scripts_from_line_names numbered_line_of b.sh=two "$work/line-names-parentless/deep/root" || existing_status=$?
report '1 回目 0・2 回目 0・置いたもの a.sh b.sh' \
  "1 回目 $parentless_status・2 回目 $existing_status・置いたもの $(entry_names_of "$work/line-names-parentless/deep/root")" \
  "A6 place_scripts_from_line_names は、親の無い根へ置け、既にある根へは、前に置いたものを残してもう一度置ける"

# 根の `a.sh` に `echo 2` の行があれば、NG の行とその位置の行を出して `cases_failed` を立て、無ければ ok の行を出す。渡されたケース名を
# `$work/received-labels` に 1 行足す。
#
# $1 根
# $2 ケース名
report_two_lines() {
  local two_line
  printf '%s\n' "$2" >>"$work/received-labels"
  if two_line="$(grep -n 'echo 2' "$1/a.sh")"; then
    printf 'NG   %s\n       a.sh:%s\n' "$2" "${two_line/:/: }"
    cases_failed=1
    return 0
  fi
  printf 'ok   %s\n' "$2"
}

placed_output="$(
  report_placed_script_cases report_two_lines numbered_line_of "$work/placed-cases" <<'ROWS'
NG a.sh:3|L1 @two@ を拾う|a.sh=one,two

ok|L2 期待と違う|a.sh=two
ok|L3 知らない名前|a.sh=unlisted
ok|L4 拾わない|b.sh=two a.sh=one
NG a.sh:9|L5 行が違う|a.sh=two
ROWS
  echo "cases_failed=$cases_failed"
)"
expected_placed_output="$(printf '%s\n' 'ok   NG a.sh:3 L1 two を拾う' 'NG   expected=ok got=NG a.sh:2  L2 期待と違う' \
  'NG   expected=ok got=表に知らない綴りがある  L3 知らない名前' 'ok   ok   L4 拾わない' \
  'NG   expected=NG a.sh:9 got=NG a.sh:2  L5 行が違う' cases_failed=1)"
report "${expected_placed_output//$'\n'/|}・L1 @two@ を拾う|L2 期待と違う|L4 拾わない|L5 行が違う・tree-1 tree-2 tree-3 tree-4 tree-5" \
  "${placed_output//$'\n'/|}・$(paste -sd '|' - <"$work/received-labels")・$(entry_names_of "$work/placed-cases")" \
  "A7 report_placed_script_cases は、表の行ごとに別の根へ置いて照合を呼び、その判定を期待と照らして出し、食い違いを cases_failed に残す"
rowless_output="$(report_placed_script_cases report_two_lines numbered_line_of "$work/no-placed-cases" <<<'')"
report '終了コード 0・' "終了コード $?・$rowless_output" "A8 report_placed_script_cases は、行の無い表なら、何も報告しない"


# ディレクトリの中身を並べて出す

# `d/a.txt`(中身は `abc`)を置いた木の `tree_snapshot_of` の出力が、渡したコマンドを木の中で走らせる前と後で `同じ` か `違う` かを出す。
# 置けない・読めない・コマンドが落ちれば `比べられなかった` を出す。
#
# $1   置く木のルート
# $2.. 木の中で走らせるコマンド
snapshot_change_of() {
  local root="$1" before after
  shift
  {
    place_file_under "$root" d/a.txt <<<abc &&
      before="$(tree_snapshot_of "$root")" &&
      (cd -- "$root" && "$@") &&
      after="$(tree_snapshot_of "$root")"
  } || {
    echo 比べられなかった
    return 0
  }
  [ "$before" = "$after" ] && echo 同じ || echo 違う
}

report 同じ "$(snapshot_change_of "$work/snapshot-same" true)" "V1 tree_snapshot_of は、何も変えなければ前後で同じものを出す"
report 違う "$(snapshot_change_of "$work/snapshot-content" sh -c 'echo abd >d/a.txt')" \
  "V2 tree_snapshot_of は、大きさを変えずに中身だけを変えたファイルがあれば、前後で違うものを出す"
report 違う "$(snapshot_change_of "$work/snapshot-directory" mkdir d/empty)" \
  "V3 tree_snapshot_of は、空のディレクトリが増えれば、前後で違うものを出す"

# `d/a.txt` を置いた木で、`pipefail` を下ろしたシェルから、渡したプログラムを落ちる偽物にして `tree_snapshot_of` を呼び、
# `終了コード <0 / 0 以外>・パス <あり / 無し>・チェックサム <あり / 無し>` を出す。置けなければ `置けなかった` を出す。
#
# $1 置く木のルート
# $2 落とすプログラムの名前
# $3 落ちる引数の綴り(省くと、どの引数でも落ちる)
failing_snapshot_answer_of() {
  local root="$1" prefix output ended=0 paths=無し checksums=無し
  shift
  { place_file_under "$root" d/a.txt <<<abc && prefix="$(failing_program_path_prefix "$root.bin" "$@")"; } || {
    echo 置けなかった
    return 0
  }
  output="$(
    set +o pipefail
    PATH="$prefix$PATH"
    tree_snapshot_of "$root" 2>/dev/null
  )" || ended="0 以外"
  grep -qxF ./d/a.txt <<<"$output" && paths=あり
  grep -qE '^[0-9]+ 4 \./d/a\.txt$' <<<"$output" && checksums=あり
  echo "終了コード $ended・パス $paths・チェックサム $checksums"
}

report '終了コード 0 以外・パス 無し・チェックサム あり' "$(failing_snapshot_answer_of "$work/snapshot-find" find '. -print')" \
  "V4 tree_snapshot_of は、pipefail を下ろしたシェルから呼んでも、パスを並べる find が落ちれば、チェックサムを出してから 0 以外を返す"
report '終了コード 0 以外・パス あり・チェックサム 無し' "$(failing_snapshot_answer_of "$work/snapshot-cksum" cksum)" \
  "V5 tree_snapshot_of は、pipefail を下ろしたシェルから呼んでも、cksum が落ちれば、パスを出してから 0 以外を返す"
missing_snapshot_ended=0
missing_snapshot="$(tree_snapshot_of "$work/snapshot-missing" 2>/dev/null)" || missing_snapshot_ended="0 以外"
report '終了コード 0 以外・' "終了コード $missing_snapshot_ended・$missing_snapshot" \
  "V6 tree_snapshot_of は、無いディレクトリを渡すと、何も出さずに 0 以外を返す"
mkdir -p "$work/snapshot-empty" || exit 1
empty_snapshot_ended=0
empty_snapshot="$(tree_snapshot_of "$work/snapshot-empty")" || empty_snapshot_ended="0 以外"
report '終了コード 0・.' "終了コード $empty_snapshot_ended・$empty_snapshot" \
  "V7 tree_snapshot_of は、ファイルが 1 つも無い木でも、パスだけを出して 0 で終わる"

# `a.txt`・`b.txt` を置いた木で、`find` が一覧を昇順に出すときと逆の順に出すときの、`find` の一覧と `tree_snapshot_of` の出力を比べ、
# `find の一覧 <同じ / 違う>・tree_snapshot_of <同じ / 違う>` を出す。置けないか、読めなければ `比べられなかった` を出す。
#
# $1 置く木のルート
listing_order_answer_of() {
  local root="$1" ascending descending listings=違う snapshots=違う
  local ascending_listing descending_listing ascending_snapshot descending_snapshot
  {
    place_file_under "$root" a.txt <<<abc &&
      place_file_under "$root" b.txt <<<abd &&
      ascending="$(sorted_find_path_prefix_of "$root.ascending")" &&
      descending="$(sorted_find_path_prefix_of "$root.descending" -r)" &&
      ascending_listing="$(PATH="$ascending$PATH" && find "$root")" &&
      descending_listing="$(PATH="$descending$PATH" && find "$root")" &&
      ascending_snapshot="$(PATH="$ascending$PATH" && tree_snapshot_of "$root")" &&
      descending_snapshot="$(PATH="$descending$PATH" && tree_snapshot_of "$root")"
  } || {
    echo 比べられなかった
    return 0
  }
  [ "$ascending_listing" = "$descending_listing" ] && listings=同じ
  [ "$ascending_snapshot" = "$descending_snapshot" ] && snapshots=同じ
  echo "find の一覧 $listings・tree_snapshot_of $snapshots"
}

report 'find の一覧 違う・tree_snapshot_of 同じ' "$(listing_order_answer_of "$work/snapshot-order")" \
  "V8 tree_snapshot_of は、find が一覧を逆の順に出しても、昇順に出すときと同じものを出す"


# 一覧を並べ替えて出す偽の find を置く

: >"$work/sorted-find-file" || exit 1
unplaced_find_status=0
unplaced_find_prefix="$(sorted_find_path_prefix_of "$work/sorted-find-file/bin" 2>/dev/null)" || unplaced_find_status=$?
report '終了コード 1・' "終了コード $unplaced_find_status・$unplaced_find_prefix" \
  "M1 sorted_find_path_prefix_of は、置き場の親が通常のファイルなら、何も出さずに 1 を返す"

sorted_find_path_prefix_of "$work/sorted-find" >/dev/null || exit 1
real_find_ended=0
find "$work/sorted-find-missing" >/dev/null 2>&1 || real_find_ended="0 以外"
sorted_find_status=0
env -u SHELLOPTS "$work/sorted-find/find" "$work/sorted-find-missing" >/dev/null 2>&1 || sorted_find_status=$?
pipefail_sorted_find_status=0
env SHELLOPTS=pipefail "$work/sorted-find/find" "$work/sorted-find-missing" >/dev/null 2>&1 || pipefail_sorted_find_status=$?
report '本物の find 0 以外・偽の find 0・pipefail を受け継いだ偽の find 0' \
  "本物の find $real_find_ended・偽の find $sorted_find_status・pipefail を受け継いだ偽の find $pipefail_sorted_find_status" \
  "M2 sorted_find_path_prefix_of が置いた find は、無いパスを渡されて本物の find が落ちても、pipefail を受け継いでも、sort の終了コードの 0 で終わる"

# `sorted_find_path_prefix_of` が走らせるか探すプログラムへのリンクだけを並べたディレクトリを PATH にして、
# `sorted_find_path_prefix_of` を呼ぶ。すべて揃えたときと、渡した名前のリンクだけを外したときの終了コードを
# `揃えて <終了コード>・外して <終了コード>` の形で出す。置けなければ `用意できなかった` を出す。
#
# $1 リンクと偽の find を置くディレクトリ
# $2 外すプログラムの名前
sorted_find_answer_without() {
  local directory="$1" name names=(find sort dirname mkdir cat chmod) remaining_names=() complete=0 lacking=0
  for name in "${names[@]}"; do
    [ "$name" = "$2" ] || remaining_names+=("$name")
  done
  place_program_links "$directory/bin" "${names[@]}" && place_program_links "$directory/lacking-bin" "${remaining_names[@]}" || {
    echo 用意できなかった
    return 0
  }
  (PATH="$directory/bin" && sorted_find_path_prefix_of "$directory/complete") >/dev/null || complete=$?
  (PATH="$directory/lacking-bin" && sorted_find_path_prefix_of "$directory/lacking") >/dev/null || lacking=$?
  echo "揃えて $complete・外して $lacking"
}

report '揃えて 0・外して 1' "$(sorted_find_answer_without "$work/sorted-find-no-find" find)" \
  "M3 sorted_find_path_prefix_of は、find が PATH に無ければ 1 を返す"
report '揃えて 0・外して 1' "$(sorted_find_answer_without "$work/sorted-find-no-sort" sort)" \
  "M4 sorted_find_path_prefix_of は、sort が PATH に無ければ 1 を返す"

place_program "$work/linked-source/linked-tool" <<<'echo 道具' || exit 1
links_status=0
PATH="$work/linked-source:$PATH" place_program_links "$work/links/deep" linked-tool bash || links_status=$?
report '終了コード 0・bash linked-tool・道具' \
  "終了コード $links_status・$(entry_names_of "$work/links/deep")・$(PATH="$work/links/deep" bash -c linked-tool 2>&1)" \
  "M5 place_program_links は、渡した名前のリンクだけを置き、そのディレクトリだけの PATH で走る"
function_shadowed="$(
  linked-tool() { :; }
  PATH="$work/linked-source:$PATH" place_program_links "$work/links/shadowed" linked-tool && "$work/links/shadowed/linked-tool"
)"
report 道具 "$function_shadowed" "M6 place_program_links は、置く側に同じ名前の関数があっても、PATH の実行ファイルを指すリンクを置く"
lacking_message="$(place_program_links "$work/links/lacking" sort no-such-tool cat 2>&1 >/dev/null)"
report 'place_program_links: no-such-tool が PATH に無い・終了コード 1・sort' \
  "$lacking_message・終了コード $?・$(entry_names_of "$work/links/lacking")" \
  "M7 place_program_links は、PATH に無い名前を標準エラーへ出して 1 を返し、その後ろの名前は置かない"

: >"$work/links-file" || exit 1
unplaceable_status=0
place_program_links "$work/links-file/bin" sort 2>/dev/null || unplaceable_status=$?
report 1 "$unplaceable_status" "M8 place_program_links は、置くディレクトリを作れなければ 1 を返す"
place_program_links "$work/links/occupied" cat || exit 1
occupied_status=0
place_program_links "$work/links/occupied" sort cat wc 2>/dev/null || occupied_status=$?
report '終了コード 1・cat sort' "終了コード $occupied_status・$(entry_names_of "$work/links/occupied")" \
  "M9 place_program_links は、既にある名前のリンクを置けなければ 1 を返し、その後ろの名前は置かない"


# 受け継がせる関数の環境の綴りと、Bash の呼び出しの入力を出す

report 0 "$(env "$(returning_function_entry_of git)" "$BASH" -c 'git >/dev/null 2>&1; echo "$?"')" \
  "X1 returning_function_entry_of の綴りを受け継いだ bash では、値を省いた関数が 0 を返す"
report 3 "$(env "$(returning_function_entry_of git 3)" "$BASH" -c 'git >/dev/null 2>&1; echo "$?"')" \
  "X2 returning_function_entry_of の綴りを受け継いだ bash では、3 を渡した関数が 3 を返す"
report 'function 素通し' "$(env "$(passing_command_entry)" "$BASH" -c 'echo "$(type -t command) $(command echo 素通し)"')" \
  "X3 passing_command_entry の綴りを受け継いだ bash では、command が関数で、引数のコマンドを走らせる"
report '<a  b><>' "$(env "$(passing_command_entry)" "$BASH" -c 'command printf "<%s>" "a  b" ""')" \
  "X4 passing_command_entry の綴りを受け継いだ bash では、command が、空白の 2 つ続く引数と空の引数をそのまま渡す(X3 が対照)"
report 3 "$(env "$(passing_command_entry)" "$BASH" -c 'command "$BASH" -c "exit 3"; echo "$?"')" \
  "X5 passing_command_entry の綴りを受け継いだ bash では、command が、0 以外で終わるコマンドの終了コードをそのまま返す(X3 が対照)"

report 'function・|0' "$(env "$(silent_function_entry_of git)" "$BASH" -c 'printed="$(git --version 2>&1; echo "|$?")"; echo "$(type -t git)・$printed"')" \
  "X6 silent_function_entry_of の綴りを受け継いだ bash では、その関数が何も出さずに 0 を返す"
report 'declare -fx a*' "$(env "$(silent_function_entry_of 'a*')" "$BASH" -c 'declare -Fx' | grep -F 'a*')" \
  "X7 silent_function_entry_of は、a* を渡せば、その字のままの名前の関数を受け継がせる"
place_program "$work/passing-function/bin/tool" <<'SH' || exit 1
printf 'tool %s:' "$#"
printf '%s|' "$@"
IFS= read -r line
printf '入力 %s' "$line"
echo 'tool の標準エラー' >&2
exit 5
SH
report 'function・tool 3:a|b c||入力 行・終了コード 5・標準エラー tool の標準エラー・後' \
  "$(PATH="$work/passing-function/bin:$PATH" env "$(passing_function_entry_of tool)" "$BASH" -c 'printf "%s・" "$(type -t tool)"; tool a "b c" "" <<<行 2>"$1"; status=$?; echo "・終了コード $status・標準エラー $(<"$1")・後"' _ "$work/passing-function/errors")" \
  "X8 passing_function_entry_of の綴りを受け継いだ bash では、その名前は関数で、引数・標準入力・標準エラーをそのまま同じ名前のプログラムとつなぎ、その終了コードを返して、呼んだ後の行へ進む"

report '{"tool_name":"Bash","tool_input":{"command":"git commit -m \"%s\n\""}}|' "$(bash_command_input_of 'git commit -m \"%s\n\"'; echo '|')" \
  'I1 bash_command_input_of は、渡したコマンドを、\" と 2 文字の \n も書いたまま入れた JSON を、末尾の改行無しで出す'


# 飛ばしたケースの行を出す

# 飛ばしたことの行を出す関数を渡した引数で呼び、出した行を `|` でつないだもの・終了コード・標準エラーに何か出たかを
# `<行>・終了コード <n>・標準エラー<あり|無し>` の形で出す(行をつなぐのは、この表の報告の行頭に飛ばしたことの行を出さないため)。
#
# $1   呼ぶ関数(`report_skipped_cases` / `report_skipped_bashopts_cases`)
# $2.. その関数に渡す引数
skipped_cases_result_of() {
  local output status stderr_answer=無し
  output="$("$@" 2>"$work/skipped-cases-stderr")"
  status=$?
  [ -s "$work/skipped-cases-stderr" ] && stderr_answer=あり
  printf '%s・終了コード %s・標準エラー%s\n' "$(printf '%s' "$output" | paste -sd '|' -)" "$status" "$stderr_answer"
}

report "$(spelled_out '@skip@ P2一(前提が成り立たないので飛ばした)|@skip@ P2二(前提が成り立たないので飛ばした)・終了コード 0・標準エラー無し')" \
  "$(skipped_cases_result_of report_skipped_cases '前提が成り立たない' P2一 P2二)" \
  "P2 report_skipped_cases は、渡したケース名ごとに、ケース名と理由を入れた飛ばしたことの行を出して 0 で終わる"
report '・終了コード 2・標準エラーあり' "$(skipped_cases_result_of report_skipped_cases '' Z1対象)" \
  "Z1 report_skipped_cases は、理由が空なら行を出さず、標準エラーへ出して 2 を返す"
report '・終了コード 2・標準エラーあり' "$(skipped_cases_result_of report_skipped_cases '前提が成り立たない')" \
  "Z2 report_skipped_cases は、ケース名が 1 つも無ければ行を出さず、標準エラーへ出して 2 を返す"

counts_before_skip="$cases_reported:$cases_failed"
report_skipped_cases '前提が成り立たない' P3対象 >/dev/null
report "$counts_before_skip" "$cases_reported:$cases_failed" \
  "P3 report_skipped_cases は、cases_reported と cases_failed を変えない"

bashopts_dropping_bash="$work/bashopts/bashopts-dropping-bash"
place_program "$bashopts_dropping_bash" <<<'exec env -u BASHOPTS bash "$@"' || exit 1
bashopts_applying_bash="$work/bashopts/bashopts-applying-bash"
{
  printf '#!/bin/sh\n'
  cat <<'SCRIPT'
set -f
options=$BASHOPTS
IFS=:
for option in $options; do
  set -- -O "$option" "$@"
done
unset IFS
exec env -u BASHOPTS bash "$@"
SCRIPT
} >"$bashopts_applying_bash" || exit 1
chmod +x "$bashopts_applying_bash" || exit 1
nullglob_inherited=no
shell_option_inherited_from_bashopts nullglob "$bashopts_applying_bash" && nullglob_inherited=yes
report yes "$nullglob_inherited" \
  "P4 shell_option_inherited_from_bashopts は、渡した bash が環境の BASHOPTS のオプションを立てて bash を起こせば 0 を返す"
nullglob_inherited_without_bashopts=no
shell_option_inherited_from_bashopts nullglob "$bashopts_dropping_bash" && nullglob_inherited_without_bashopts=yes
report no "$nullglob_inherited_without_bashopts" \
  "P5 shell_option_inherited_from_bashopts は、渡した bash が BASHOPTS を落として bash を起こせば 0 以外を返す"
report "$(spelled_out '@skip@ P6一(BASHOPTS=nullglob を付けて起こした bash が nullglob を立てて走る、が成り立たないので飛ばした)|@skip@ P6二(BASHOPTS=nullglob を付けて起こした bash が nullglob を立てて走る、が成り立たないので飛ばした)・終了コード 0・標準エラー無し')" \
  "$(skipped_cases_result_of report_skipped_bashopts_cases nullglob P6一 P6二)" \
  "P6 report_skipped_bashopts_cases は、渡したケース名ごとに、渡したオプションの名前を理由に入れた飛ばしたことの行を出して 0 で終わる"
report '・終了コード 2・標準エラーあり' "$(skipped_cases_result_of report_skipped_bashopts_cases '' P7対象)" \
  "P7 report_skipped_bashopts_cases は、オプションの名前が空なら行を出さず、標準エラーへ出して 2 を返す"


# テストのスクリプト(`*-test.sh`)の、食い違ったケースの行を出す

report 'FAIL T1対象: 「a」ではなく「b」|終了コード 0|' \
  "$({ failed_test_line_of T1対象 '「a」ではなく「b」'; echo "終了コード $?"; } | tr '\n' '|')" \
  "T1 failed_test_line_of は、ケース名と理由を : でつないだ、行頭が FAIL の 1 行を出して 0 で終わる"
report 'FAIL T2対象|' "$(failed_test_line_of T2対象 | tr '\n' '|')" \
  "T2 failed_test_line_of は、理由を省けば、行頭が FAIL でケース名だけの 1 行を出す"
report 'FAIL T3対象|' "$(failed_test_line_of T3対象 '' | tr '\n' '|')" \
  "T3 failed_test_line_of は、理由が空なら、省いたときと同じ形の行を出す"
report 'FAIL T4%s\n対象: 「%d\t」が無い|' "$(failed_test_line_of 'T4%s\n対象' '「%d\t」が無い' | tr '\n' '|')" \
  "T4 failed_test_line_of は、ケース名と理由の % とバックスラッシュを文字どおりに出す"
report 'FAIL T5  対象|名前の続き: 理由の 1 行目|理由の 2 行目|' \
  "$(failed_test_line_of $'T5  対象\n名前の続き' $'理由の 1 行目\n理由の 2 行目' | tr '\n' '|')" \
  "T5 failed_test_line_of は、ケース名の連続した空白と、ケース名と理由の改行をそのまま出し、改行の続きを次の行に分ける"


# 前後に文字を付ける包みの標準エラーを照らす

# `$work/framing/<名前>.sh` に、渡した行を 1 行ずつ標準エラーへ出し、渡した終了コードで終わるプログラムを
# `cases-fixtures.sh` の `place_program_with_stderr_lines` で置く。行を渡さなければ標準エラーへ何も出さない。置けなければ 1 を返す。
#
# $1   名前
# $2   終了コード
# $3.. 標準エラーへ出す行
place_stderr_program() {
  place_program_with_stderr_lines "$work/framing/$1.sh" "${@:2}"
}

# `$work/framing/<名前>.sh` に、渡した文字列を改行を足さずにそのまま標準エラーへ出し、渡した終了コードで終わるプログラムを
# `cases-fixtures.sh` の `place_program_with_stderr_text` で置く。置けなければ 1 を返す。
#
# $1 名前
# $2 終了コード
# $3 標準エラーへ出す文字列
place_stderr_text_program() {
  place_program_with_stderr_text "$work/framing/$1.sh" "$2" "$3"
}

place_stderr_program detector 2 '  字下げした行' '' || exit 1
place_stderr_program empty-detector 2 || exit 1
place_stderr_program framed 2 '!   字下げした行' '  字下げした行 !' '! ' ' !' || exit 1
place_stderr_program silent 2 || exit 1
place_stderr_program front-only 2 '!   字下げした行' '! ' || exit 1
place_stderr_program back-only 2 '  字下げした行 !' ' !' || exit 1
place_stderr_program framed-exit-one 1 '!   字下げした行' '  字下げした行 !' '! ' ' !' || exit 1
place_stderr_text_program unterminated-detector 2 $'一行目\n  二行目' || exit 1
place_stderr_program unterminated-framed 2 '! 一行目' '一行目 !' '!   二行目' '  二行目 !' || exit 1

report 'exit=2 framed=yes' "$(framed_stderr_summary_of "$work/framing/framed.sh" "$work/framing/detector.sh")" \
  "W1 字下げした行で始まり末尾が空行の標準エラーの各行を、前に ! を付けた行と後ろに ! を付けた行の順に出して 2 で終わる包みは framed=yes"
report 'exit=2 framed=no' "$(framed_stderr_summary_of "$work/framing/silent.sh" "$work/framing/detector.sh")" \
  "W2 標準エラーに何も出さずに 2 で終わる包みは framed=no"
report 'exit=2 framed=no' "$(framed_stderr_summary_of "$work/framing/front-only.sh" "$work/framing/detector.sh")" \
  "W3 各行の前にだけ文字を付ける包みは framed=no"
report 'exit=2 framed=no' "$(framed_stderr_summary_of "$work/framing/back-only.sh" "$work/framing/detector.sh")" \
  "W4 各行の後ろにだけ文字を付ける包みは framed=no"
report 'exit=2 framed=対照が空' "$(framed_stderr_summary_of "$work/framing/framed.sh" "$work/framing/empty-detector.sh")" \
  "W5 包む先の検出器の標準エラーが空なら framed=対照が空"
report 'exit=1 framed=yes' "$(framed_stderr_summary_of "$work/framing/framed-exit-one.sh" "$work/framing/detector.sh")" \
  "W6 正しく付けて 1 で終わる包みは exit=1 framed=yes(exit= は包みの終了コード)"
report 'exit=2 framed=対照が空' "$(framed_stderr_summary_of "$work/framing/silent.sh" "$work/framing/empty-detector.sh")" \
  "W7 包みも検出器も標準エラーに何も出さずに 2 で終わるなら、2 つの標準エラーが同じでも framed=対照が空"
rewritten_lines_of_empty_bytes="$(rewritten_lines_of '' framed_pair_of | wc -c)"
report 0 "$((rewritten_lines_of_empty_bytes))" \
  "W8 rewritten_lines_of は空の並びに何も出さない(0 バイト)"
report 'exit=2 framed=yes' "$(framed_stderr_summary_of "$work/framing/unterminated-framed.sh" "$work/framing/unterminated-detector.sh")" \
  "W9 検出器の標準エラーの最後の行が改行で終わらなくても、その行まで前に ! を付けた行と後ろに ! を付けた行の順に出す包みは framed=yes"


# 標準エラーの行を書き換える包みの標準エラーを照らす

place_stderr_program drop-detector 2 'lock-publish-age: 理由' 'curl: (37) 読めない' 'lock-publish-age:x' \
  '  lock-publish-age: 字下げ' '' || exit 1
place_stderr_program dropped 2 'curl: (37) 読めない' 'lock-publish-age:x' '  lock-publish-age: 字下げ' '' || exit 1
place_stderr_program dropped-without-trailing-blank 2 'curl: (37) 読めない' 'lock-publish-age:x' '  lock-publish-age: 字下げ' ||
  exit 1
place_stderr_program reason-only-detector 2 'lock-publish-age: 理由' 'lock-publish-age: 二つ目の理由' || exit 1
place_stderr_program star-detector 2 'a*: 星' 'ab: 字' || exit 1
place_stderr_program star-dropped 2 'ab: 字' || exit 1

report 'exit=2 dropped=yes' \
  "$(rewritten_stderr_summary_of dropped "$work/framing/dropped.sh" "$work/framing/drop-detector.sh" line_unless_starting_with 'lock-publish-age: ')" \
  "W10 頭で始まる行だけを落とし、curl の行・頭の途中まで同じ行・字下げの後に頭が続く行・空行を残して 2 で終わる包みは dropped=yes"
report 'exit=2 dropped=no' \
  "$(rewritten_stderr_summary_of dropped "$work/framing/silent.sh" "$work/framing/drop-detector.sh" line_unless_starting_with 'lock-publish-age: ')" \
  "W11 頭で始まらない行があるのに、標準エラーに何も出さずに 2 で終わる包みは dropped=no"
report 'exit=2 dropped=no' \
  "$(rewritten_stderr_summary_of dropped "$work/framing/drop-detector.sh" "$work/framing/drop-detector.sh" line_unless_starting_with 'lock-publish-age: ')" \
  "W12 頭で始まる行を落とさずにそのまま流す包みは dropped=no"
report 'exit=2 dropped=対照が空' \
  "$(rewritten_stderr_summary_of dropped "$work/framing/silent.sh" "$work/framing/reason-only-detector.sh" line_unless_starting_with 'lock-publish-age: ')" \
  "W13 検出器の標準エラーが頭で始まる行だけなら、期待が空なので、何も出さない包みでも dropped=対照が空"
report 'exit=2 dropped=yes' \
  "$(rewritten_stderr_summary_of dropped "$work/framing/star-dropped.sh" "$work/framing/star-detector.sh" line_unless_starting_with 'a*: ')" \
  "W14 頭の * は字として当て、a*: で始まる行だけを落として ab: の行を残す包みは dropped=yes"
report 'exit=2 prefixed=yes' \
  "$(rewritten_stderr_summary_of prefixed "$work/framing/front-only.sh" "$work/framing/detector.sh" printf '! %s\n')" \
  "W15 書き換えるコマンドを printf '! %s\n' にすると、各行の前に ! を付けて 2 で終わる包みは prefixed=yes"
report 'exit=2 prefixed=no' \
  "$(rewritten_stderr_summary_of prefixed "$work/framing/framed.sh" "$work/framing/detector.sh" printf '! %s\n')" \
  "W16 書き換えるコマンドを printf '! %s\n' にすると、前に ! を付けた行と後ろに ! を付けた行を出す包みは prefixed=no"
report 'exit=2 dropped=no' \
  "$(rewritten_stderr_summary_of dropped "$work/framing/dropped-without-trailing-blank.sh" "$work/framing/drop-detector.sh" line_unless_starting_with 'lock-publish-age: ')" \
  "W17 頭で始まる行だけを正しく落としても、末尾の空行まで落として 2 で終わる包みは dropped=no"


# 渡した文字列を標準エラーへ出すプログラムの標準エラーを照らす

# プログラムを `bash <パス>` で引数を渡さず標準入力を /dev/null にして走らせ、`exit=<終了コード> same=<答え>` を出す。答えは、
# 標準エラーが渡した文字列とバイト単位で同じなら `yes`、ほかは `no`。
#
# $1 走らせるプログラム
# $2 標準エラーと比べる文字列
stderr_text_result_of() {
  local stderr status answer=no
  stderr="$(bash "$1" </dev/null 2>&1 >/dev/null; status=$?; printf x; exit "$status")"
  status=$?
  [ "${stderr%x}" = "$2" ] && answer=yes
  printf 'exit=%s same=%s\n' "$status" "$answer"
}

quoted_stderr_text='$HOME "二重" `逆` \ '"'"'単'"'"' 終わり'
place_stderr_text_program quoted-text 3 "$quoted_stderr_text" || exit 1
report 'exit=3 same=yes' "$(stderr_text_result_of "$work/framing/quoted-text.sh" "$quoted_stderr_text")" \
  "W18 place_program_with_stderr_text で置いたプログラムは、\$HOME・二重引用符・逆引用符・バックスラッシュ・単引用符を含む文字列を、そのまま標準エラーへ出して渡した 3 で終わる"


# プログラムの標準出力か標準エラーを行の並びと照らす

place_program "$work/framing/both-streams.sh" <<'SH' || exit 1
printf '出力\n\n'
printf 'エラー\n' >&2
exit 4
SH
place_program "$work/framing/marking.sh" <<SH || exit 1
: >$(printf '%q' "$work/framing/marking-ran")
SH
place_program "$work/framing/argument-count.sh" <<'SH' || exit 1
printf '%s\n' "$#"
SH
place_program "$work/framing/stdin-copying.sh" <<'SH' || exit 1
cat
SH

stream_lines_stderr_file="$work/framing/stream-lines-summary.err"
both_streams_stdout_summary="$(stream_lines_summary_of stdout "$work/framing/both-streams.sh" 出力 '' 2>"$stream_lines_stderr_file")"
report 'exit=4 same=yes 補助の標準エラー=' "$both_streams_stdout_summary 補助の標準エラー=$(<"$stream_lines_stderr_file")" \
  "W19 stdout を照らすと、末尾の空行まで渡した行と同じ標準出力は same=yes で、プログラムの標準エラーは照らさず補助の標準エラーにも出さない"
report 'exit=4 same=no' "$(stream_lines_summary_of stdout "$work/framing/both-streams.sh" エラー)" \
  "W20 stdout を照らすと、標準エラーと同じ行を渡しても、標準出力と違えば same=no"
both_streams_stderr_summary="$(stream_lines_summary_of stderr "$work/framing/both-streams.sh" エラー 2>"$stream_lines_stderr_file")"
report 'exit=4 same=yes 補助の標準エラー=' "$both_streams_stderr_summary 補助の標準エラー=$(<"$stream_lines_stderr_file")" \
  "W21 stderr を照らすと、標準エラーと同じ行を渡せば、標準出力は照らさず補助の標準エラーにも出さずに same=yes"
report 'exit=4 same=no' "$(stream_lines_summary_of stdout "$work/framing/both-streams.sh" 出力)" \
  "W22 stdout を照らすと、標準出力の末尾の空行を渡さなければ same=no"
unknown_stream_status=0
unknown_stream_stdout="$(stream_lines_summary_of both "$work/framing/marking.sh" 2>"$stream_lines_stderr_file")" ||
  unknown_stream_status=$?
unknown_stream_ran=no
[ -e "$work/framing/marking-ran" ] && unknown_stream_ran=yes
report 'exit=2 stdout= stderr_lines=1 ran=no' \
  "exit=$unknown_stream_status stdout=$unknown_stream_stdout stderr_lines=$(($(wc -l <"$stream_lines_stderr_file"))) ran=$unknown_stream_ran" \
  "W23 照らす出力の名前が stdout・stderr のどちらでもなければ、プログラムを走らせず、標準出力へ何も出さずに、標準エラーへ 1 行出して 2 を返す"
report 'exit=3 same=yes' "$(stream_lines_summary_of stdout "$work/framing/quoted-text.sh")" \
  "W24 行を渡さずに stdout を照らすと、標準エラーにだけ出すプログラムは same=yes"
report 'exit=4 same=no' "$(stream_lines_summary_of stdout "$work/framing/both-streams.sh")" \
  "W25 行を渡さずに stdout を照らすと、標準出力に出すプログラムは same=no"
report 'exit=0 same=yes' "$(stream_lines_summary_of stdout "$work/framing/argument-count.sh" 0)" \
  "W26 照らす行を渡しても、プログラムには引数を渡さない(引数の数を出すプログラムは 0 を出す)"
report 'exit=0 same=yes' "$(stream_lines_summary_of stdout "$work/framing/stdin-copying.sh" <<<'入力')" \
  "W27 補助に中身のある標準入力を渡しても、プログラムの標準入力は /dev/null で、標準入力を写すプログラムは何も出さない"
report 'exit=4 same=no' "$(stream_lines_summary_of stdout "$work/framing/both-streams.sh" '*' '')" \
  "W28 渡した行は字として比べ、* と空行を渡すと、出力 と空行を出すプログラムは same=no"

place_program "$work/framing/argument-printing.sh" <<'SH' || exit 1
printf '%s\n' "$#" "$@"
exit 5
SH
place_program_running "$work/framing/running.sh" "$work/framing/argument-printing.sh" '空 白' '' '$HOME' '*' || exit 1
report 'exit=5 same=yes' "$(stream_lines_summary_of stdout "$work/framing/running.sh" 4 '空 白' '' '$HOME' '*')" \
  "W29 place_program_running で置いたプログラムは、空白を含む引数・空文字列・\$HOME・* を渡したまま走らせ、その終了コード 5 で終わる"


# SHELLOPTS に並べるオプションの並びを組む

# `raised_set_options_of` に渡した既定の `set +o` の出力から組んだ並びを照らし、`欠け <名前>,…・余り <名前>,…` を出す(どちらも
# 無ければ `無し`)。欠けは、要る名前のうち並びに無いもの。余りは、emacs・posix・noexec・onecmd と、渡した出力の `set -o` の行の
# 名前のうち、並びにあるもの。
#
# $1 既定の `set +o` の出力
# $2 要る名前(空白区切り)
raised_set_options_answer_of() {
  local listed name missing=() extra=()
  listed=":$(raised_set_options_of "$1"):"
  for name in $2; do
    [[ "$listed" == *":$name:"* ]] || missing+=("$name")
  done
  for name in emacs posix noexec onecmd $(awk '$2 == "-o" { print $3 }' <<<"$1"); do
    [[ "$listed" == *":$name:"* ]] && extra+=("$name")
  done
  printf '欠け %s・余り %s\n' "$(names_or_none_of ${missing[@]+"${missing[@]}"})" "$(names_or_none_of ${extra[@]+"${extra[@]}"})"
}

# 渡した名前を `,` でつないで出す。1 つも無ければ `無し`。
#
# $@ 名前
names_or_none_of() {
  if [ "$#" -eq 0 ]; then
    echo 無し
    return 0
  fi
  (IFS=,; echo "$*")
}

default_set_options="$(exec -c "$BASH" -c 'set +o')"
report '欠け 無し・余り 無し' "$(raised_set_options_answer_of "$default_set_options" 'keyword noglob errexit allexport xtrace')" \
  "O1 raised_set_options_of は、既定で立っていない keyword・noglob・errexit・allexport・xtrace を並べ、emacs・posix・noexec・onecmd と既定で立っているものを並べない"


# ツリーと組み方の組ごとにコマンドを同時に走らせる

parallel="$work/parallel"
mkdir -p "$parallel" || exit 1

# 組が始まるのを 0.1 秒ごとに見る回数の上限(10 秒)。
start_wait_tries=100

# ファイルの中身の行を `|` でつないで出す。ファイルが無ければ `無い` を出す。
#
# $1 ファイル
lines_joined_of() {
  if [ ! -f "$1" ]; then
    echo 無い
    return 0
  fi
  paste -sd '|' - <"$1"
}

# 標準出力へ `<ツリーの名前>:<組み方>` を、標準エラーへ `<組み方>` を出す。
#
# $1 ツリー
# $2 組み方
print_tree_and_kind() {
  printf '%s:%s\n' "${1##*/}" "$2"
  printf '%s\n' "$2" >&2
}

# 自分のツリーの印 `<ツリー>.mark` を置き、組み方に渡した相手のツリーの印を 0.1 秒ごとに `start_wait_tries` 回まで見て、見つかれば `会えた`、
# 見つからなければ `会えない` を出す。
#
# $1 自分のツリー
# $2 相手のツリー
meet_other_tree() {
  local tries
  : >"$1.mark"
  for ((tries = 0; tries < start_wait_tries; tries++)); do
    if [ -e "$2.mark" ]; then
      echo 会えた
      return 0
    fi
    sleep 0.1
  done
  echo 会えない
}

# 組み方に渡した秒数だけ待ってから、ツリーの名前を標準エラーへ出す。
#
# $1 ツリー
# $2 待つ秒数
name_to_stderr_after() {
  sleep "$2"
  printf '%s\n' "${1##*/}" >&2
}

# 組み方の `<秒数>:<終了コード>` の秒数だけ待ってから `終わった` を出し、その終了コードを返す。
#
# $1 ツリー
# $2 `<秒数>:<終了コード>`
finish_after() {
  sleep "${2%:*}"
  echo 終わった
  return "${2#*:}"
}

# 標準入力をそのまま標準出力へ出す。
#
# $1 ツリー
# $2 組み方
echo_stdin() {
  cat
}

run_in_parallel_per_tree print_tree_and_kind "$parallel/j1a" 一つ目 "$parallel/j1b" 二つ目 2>/dev/null
j1_answer="$(lines_joined_of "$parallel/j1a.out")/$(lines_joined_of "$parallel/j1a.err")"
j1_answer+="/$(lines_joined_of "$parallel/j1b.out")/$(lines_joined_of "$parallel/j1b.err")"
report 'j1a:一つ目/一つ目/j1b:二つ目/二つ目' "$j1_answer" \
  "J1 run_in_parallel_per_tree は、組ごとにコマンドへツリーと組み方をこの順に渡し、標準出力だけを <ツリー>.out、標準エラーだけを <ツリー>.err に書く(/ 区切り)"

run_in_parallel_per_tree meet_other_tree "$parallel/j2a" "$parallel/j2b" "$parallel/j2b" "$parallel/j2a" 2>/dev/null
report 会えた/会えた "$(lines_joined_of "$parallel/j2a.out")/$(lines_joined_of "$parallel/j2b.out")" \
  "J2 run_in_parallel_per_tree は、組を同時に走らせる(互いの印を上限 10 秒で待ち合わせて、どちらも会える。/ 区切り)"

j3_stderr="$(run_in_parallel_per_tree name_to_stderr_after "$parallel/j3a" 0.4 "$parallel/j3b" 0 2>&1 >"$parallel/j3.stdout")"
report 'stderr=j3a,j3b stdout=' "stderr=${j3_stderr//$'\n'/,} stdout=$(lines_joined_of "$parallel/j3.stdout")" \
  "J3 run_in_parallel_per_tree は、後から終わった組の標準エラーも渡した組の順に標準エラーへ出し、標準出力へは何も出さない(, 区切り)"

j4_status=0
run_in_parallel_per_tree finish_after "$parallel/j4a" 0.3:0 "$parallel/j4b" 0:3 2>/dev/null || j4_status=$?
report 'status=0 j4a=終わった j4b=終わった' \
  "status=$j4_status j4a=$(lines_joined_of "$parallel/j4a.out") j4b=$(lines_joined_of "$parallel/j4b.out")" \
  "J4 run_in_parallel_per_tree は、最後に渡した組が先に 3 で終わっても、組の終了コードを見ずにほかの組を待って 0 を返す"

j5_status=0
run_in_parallel_per_tree print_tree_and_kind "$parallel/j5" 対照 "$parallel/no-parent/j5" 走らない 2>"$parallel/j5.stderr" ||
  j5_status=$?
j5_parent=無い
[ -e "$parallel/no-parent" ] && j5_parent=ある
j5_failures="$(grep -cF -- "$parallel/no-parent/j5.out" "$parallel/j5.stderr")"
j5_answer="status=$j5_status 対照=$(lines_joined_of "$parallel/j5.out") 親の無い組=$(lines_joined_of "$parallel/no-parent/j5.out")"
report 'status=0 対照=j5:対照 親の無い組=無い 親=無い 失敗の行=1' "$j5_answer 親=$j5_parent 失敗の行=$j5_failures" \
  "J5 run_in_parallel_per_tree は、<ツリー>.out を作れない組を親のディレクトリを作らずに走らせず、そのリダイレクトの失敗を標準エラーに 1 行出し、対照の組は走らせて 0 を返す"

# `run_in_parallel_per_tree` を渡した引数で呼び、`status=<終了コード> 走った=<確かめるツリーの .out があるか>
# 標準エラー=<標準エラーの行を | でつないだもの>` を出す。組を起こしてから断っても、起こされた組がすべて終わってから .out を見る
# (組は書き込み先の 3 を継ぐので、`cat` はどの組も終わるまで返らない)。
#
# $1   確かめるツリー
# $2.. `run_in_parallel_per_tree` に渡す引数
refusal_of() {
  local tree="$1" status=0 ran=no
  shift
  run_in_parallel_per_tree "$@" 2>"$parallel/refusal.stderr" 3>&1 | cat || status=$?
  [ -e "$tree.out" ] && ran=yes
  printf 'status=%s 走った=%s 標準エラー=%s\n' "$status" "$ran" "$(lines_joined_of "$parallel/refusal.stderr")"
}

pairs_refusal='run_in_parallel_per_tree: コマンドに続けて、ツリーと組み方の組を 1 組以上渡してください'
report "status=2 走った=no 標準エラー=$pairs_refusal" \
  "$(refusal_of "$parallel/j6a" print_tree_and_kind "$parallel/j6a" 一つ目 "$parallel/j6b")" \
  "J6 run_in_parallel_per_tree は、組の組み方が欠ければ、そのことを 1 行出して何も走らせずに 2 を返す"
report "status=2 走った=no 標準エラー=$pairs_refusal" "$(refusal_of "$parallel/j7" print_tree_and_kind)" \
  "J7 run_in_parallel_per_tree は、組が無ければ、そのことを 1 行出して 2 を返す"
report "status=2 走った=no 標準エラー=$pairs_refusal" "$(refusal_of "$parallel/j8")" \
  "J8 run_in_parallel_per_tree は、引数が無ければ、組が無いことを 1 行出して 2 を返す"
report 'status=2 走った=no 標準エラー=run_in_parallel_per_tree: no-such-command-j9 を走らせられません' \
  "$(refusal_of "$parallel/j9" no-such-command-j9 "$parallel/j9" 組み方)" \
  "J9 run_in_parallel_per_tree は、コマンドが見つからなければ、そのことを 1 行出して何も走らせずに 2 を返す"
report "status=2 走った=no 標準エラー=run_in_parallel_per_tree: ツリー $parallel/j18 x を 2 回渡しています" \
  "$(refusal_of "$parallel/j18-before" print_tree_and_kind "$parallel/j18-before" 前 "$parallel/j18 x" 一つ目 \
    "$parallel/j18-between" 間 "$parallel/j18 x" 二つ目 "$parallel/j18-after" 後)" \
  "J18 run_in_parallel_per_tree は、同じツリーを 2 回渡せば、そのことを 1 行出して何も走らせずに 2 を返す"

j19_status=0
run_in_parallel_per_tree print_tree_and_kind "$parallel/j19 ab" 一つ目 "$parallel/j19" 二つ目 "$parallel/j19 a?" 三つ目 2>/dev/null ||
  j19_status=$?
j19_answer="$(lines_joined_of "$parallel/j19 ab.out")/$(lines_joined_of "$parallel/j19.out")/$(lines_joined_of "$parallel/j19 a?.out")"
report 'status=0 j19 ab:一つ目/j19:二つ目/j19 a?:三つ目' "status=$j19_status $j19_answer" \
  "J19 run_in_parallel_per_tree は、名前の先頭が同じツリー・パターンとして読めば当たるツリーを、違うツリーとして断らずに走らせる(/ 区切り)"

# 呼ぶ側のシェルで 5 秒の sleep を起こしてから `run_in_parallel_per_tree` に 1 組を渡し、返った時点でその sleep が走っていれば
# `待たない`、終わっていれば `待った` を出す。sleep は出し終えてから止める。
caller_child_answer_of() {
  local pid answer=待った
  sleep 5 >/dev/null 2>&1 &
  pid=$!
  run_in_parallel_per_tree print_tree_and_kind "$parallel/j10" 組み方 2>/dev/null
  kill -0 "$pid" 2>/dev/null && answer=待たない
  echo "$answer"
  kill "$pid" 2>/dev/null
  wait "$pid" 2>/dev/null
}

report 待たない "$(caller_child_answer_of)" \
  "J10 run_in_parallel_per_tree は、呼ぶ側が先に起こした子を待たない"

run_in_parallel_per_tree finish_after "$parallel/j11a" 0.2:0 "$parallel/j11b" 0.2:0 2>/dev/null
report 'j11a=終わった j11b=終わった' "j11a=$(lines_joined_of "$parallel/j11a.out") j11b=$(lines_joined_of "$parallel/j11b.out")" \
  "J11 run_in_parallel_per_tree は、すべての組が終わってから返る"

printf '呼ぶ側の入力\n' | run_in_parallel_per_tree echo_stdin "$parallel/j12" 組み方 2>/dev/null
report '標準入力=' "標準入力=$(lines_joined_of "$parallel/j12.out")" \
  "J12 run_in_parallel_per_tree は、呼ぶ側の標準入力を組に渡さない(組の標準入力は空)"

bash -c '
  source "$1" || exit 1
  interrupt_self() {
    echo 始めた
    kill -INT "$(exec sh -c "echo \$PPID")"
    echo 止まらなかった
  }
  run_in_parallel_per_tree interrupt_self "$2" 組み方 2>/dev/null
' _ "$here/cases-fixtures.sh" "$parallel/j13"
report 始めた "$(lines_joined_of "$parallel/j13.out")" \
  "J13 run_in_parallel_per_tree の組は、SIGINT を受ければ止まる(| 区切り)"

# ディレクトリに組 a・b がどちらも始まった印を置いたか。
#
# $1 ディレクトリ
both_pairs_started() {
  [ -e "$1/a.started" ] && [ -e "$1/b.started" ]
}

# bash を別のプロセスグループに起こし、SIGINT を無視して 1 秒・0.5 秒待ってから終わった印を置き 130 で終わる 2 組を
# `run_in_parallel_per_tree` に渡させる。両方の組が始まった印を置いたら(0.1 秒ごとに `start_wait_tries` 回まで見る)そのプロセス
# グループへ SIGINT を送り、`status=<bash の終了コード> done=<終わった印の数> after=<bash が補助の次の文まで進んだか>` を出す。
# 両方の組が始まらなければ SIGINT を送らずに bash を待ち、`started=no` を出す。
#
# $1 印を置くディレクトリ
interrupted_run_answer_of() {
  local dir="$1" pid tries status done_count after=no
  mkdir -p "$dir" || return 1
  set -m
  bash -c '
    source "$1" || exit 1
    slow_pair() {
      trap "" INT
      : >"$1.started"
      sleep "$2"
      : >"$1.done"
      exit 130
    }
    run_in_parallel_per_tree slow_pair "$2/a" 1 "$2/b" 0.5
    : >"$2/after"
  ' _ "$here/cases-fixtures.sh" "$dir" >/dev/null &
  pid=$!
  set +m
  for ((tries = 0; tries < start_wait_tries; tries++)); do
    both_pairs_started "$dir" && break
    sleep 0.1
  done
  if ! both_pairs_started "$dir"; then
    wait "$pid"
    echo started=no
    return 0
  fi
  kill -INT -- "-$pid"
  wait "$pid"
  status=$?
  done_count="$(find "$dir" -name '*.done' | wc -l)"
  [ -e "$dir/after" ] && after=yes
  echo "status=$status done=$((done_count)) after=$after"
}

# ディレクトリに、補助の pid を書いた `a.helper` と、同じプロセスグループで待つプロセスが置く `bystander.ready` がどちらもあるか。
#
# $1 ディレクトリ
helper_pid_and_bystander_ready() {
  [ -e "$1/a.helper" ] && [ -e "$1/bystander.ready" ]
}

# bash を別のプロセスグループに起こし、その中で、SIGINT を既定にして `release` の印を待ち、見えたら `bystander.survived` を置く
# プロセス(居合わせたもの)を起こしてから、1 組を `run_in_parallel_per_tree` に渡させる。組は自分の親(補助)の pid を `a.helper` に
# 書き、`interrupted` の印を待ってから終わった印を置く。両方の印が揃ったら(0.1 秒ごとに `start_wait_tries` 回まで見る)補助にだけ
# SIGINT を送って `interrupted` を置き、bash が終わってから `release` を置いて、`done=<組が終わった印を置いたか>
# bystander=<居合わせたものが release を見て印を置いたか>` を出す。両方の印が揃わなければ SIGINT を送らず `started=no` を出す。
#
# $1 印を置くディレクトリ
helper_only_interrupt_answer_of() {
  local dir="$1" pid tries done_mark=no bystander=止まった
  mkdir -p "$dir" || return 1
  cat >"$dir/pair.sh" <<'pair' || return 1
printf '%s\n' "$PPID" >"$1.helper-pid"
mv -- "$1.helper-pid" "$1.helper"
for ((tries = 0; tries < $3; tries++)); do
  [ -e "$2" ] && break
  sleep 0.1
done
: >"$1.done"
pair
  set -m
  bash -c '
    source "$1" || exit 1
    tries_limit="$3"
    pair_reporting_helper() {
      exec bash "${1%/*}/pair.sh" "$1" "$2" "$tries_limit"
    }
    {
      trap - INT
      : >"$2/bystander.ready"
      for ((tries = 0; tries < tries_limit; tries++)); do
        if [ -e "$2/release" ]; then
          : >"$2/bystander.survived"
          exit 0
        fi
        sleep 0.1
      done
    } &
    run_in_parallel_per_tree pair_reporting_helper "$2/a" "$2/interrupted"
  ' _ "$here/cases-fixtures.sh" "$dir" "$start_wait_tries" >/dev/null 2>&1 &
  pid=$!
  set +m
  for ((tries = 0; tries < start_wait_tries; tries++)); do
    helper_pid_and_bystander_ready "$dir" && break
    sleep 0.1
  done
  if ! helper_pid_and_bystander_ready "$dir"; then
    : >"$dir/interrupted"
    wait "$pid"
    : >"$dir/release"
    echo started=no
    return 0
  fi
  kill -INT "$(<"$dir/a.helper")"
  : >"$dir/interrupted"
  wait "$pid"
  : >"$dir/release"
  for ((tries = 0; tries < start_wait_tries; tries++)); do
    if [ -e "$dir/bystander.survived" ]; then
      bystander=止まらなかった
      break
    fi
    sleep 0.1
  done
  [ -e "$dir/a.done" ] && done_mark=yes
  echo "done=$done_mark bystander=$bystander"
}

j14_label="J14 run_in_parallel_per_tree は、中断されたら、すべての組が終わるまで待ってから SIGINT で止まる"
j15_label="$(spelled_out 'J15 run_in_parallel_per_tree は、呼ぶ側の INT の @trap@ を変えない')"
j16_label="J16 run_in_parallel_per_tree は、自分にだけ送られた SIGINT では、組が終わってから自分だけが止まり、同じプロセスグループのほかのプロセスへ SIGINT を送らない"

if is_started_ignoring_interrupts; then
  report_skipped_cases "$(spelled_out 'この判定表が SIGINT を無視したまま起こされ、補助の INT の @trap@ が立たない')" \
    "$j14_label" "$j15_label" "$j16_label"
else
  report 'status=130 done=2 after=no' "$(interrupted_run_answer_of "$parallel/j14")" "$j14_label"

  j15_trap="$(bash -c '
    source "$1" || exit 1
    trap "echo 呼ぶ側の trap" INT
    run_in_parallel_per_tree : "$2" 組み方 2>/dev/null
    trap -p INT
  ' _ "$here/cases-fixtures.sh" "$parallel/j15")"
  report "trap -- 'echo 呼ぶ側の trap' SIGINT" "$j15_trap" "$j15_label"

  report 'done=yes bystander=止まらなかった' "$(helper_only_interrupt_answer_of "$parallel/j16")" "$j16_label"
fi

printf '前の中身\n' >"$parallel/j17.out"
printf '前の中身\n' >"$parallel/j17.err"
run_in_parallel_per_tree print_tree_and_kind "$parallel/j17" 組み方 2>/dev/null
report 'j17:組み方/組み方' "$(lines_joined_of "$parallel/j17.out")/$(lines_joined_of "$parallel/j17.err")" \
  "J17 run_in_parallel_per_tree は、中身が既にある <ツリー>.out・<ツリー>.err を、後ろに足さずに書き直す(/ 区切り)"


# EXIT の trap から片付ける

h2_label="$(spelled_out 'H2 補助で片付ける @trap@ は、Ctrl-C で中断され、片付けの途中にもう 1 度 SIGINT が届いても、一時ディレクトリを消して 130 で終わる')"
h3_label="$(spelled_out 'H3 補助で片付ける @trap@ は、3 で普通に終わる途中に SIGINT が届いても、3 で終わり一時ディレクトリを消す')"

if is_started_ignoring_interrupts; then
  report_skipped_cases 'この判定表が SIGINT を無視したまま起こされ、偽の rm の SIGINT が届かない' "$h2_label" "$h3_label"
else
  spelled_out "$(
    cat <<'SCRIPT'
source "$1" || exit 1
work="$(mktemp -d)" || exit 1
@trap@ 'remove_ignoring_interrupts "$work"' EXIT
kill -INT "$$"
exit 0
SCRIPT
  )" | place_program "$work/exit-trap/interrupted.sh"
  report "終了コード=130 残り=0 片付けの rm=1" \
    "$(interrupted_cleanup_answer_of "$work/exit-trap/interrupted.sh" "$work/exit-trap/h2" "$here/cases-fixtures.sh")" "$h2_label"

  spelled_out "$(
    cat <<'SCRIPT'
source "$1" || exit 1
work="$(mktemp -d)" || exit 1
@trap@ 'remove_ignoring_interrupts "$work"' EXIT
exit 3
SCRIPT
  )" | place_program "$work/exit-trap/exits-3.sh"
  report "終了コード=3 残り=0 片付けの rm=1" \
    "$(interrupted_cleanup_answer_of "$work/exit-trap/exits-3.sh" "$work/exit-trap/h3" "$here/cases-fixtures.sh")" "$h3_label"
fi


# 中断したスクリプトが TMPDIR に残したものを数える

# 置き場に、渡した行のスクリプト `script.sh` を置き、`<置き場>/run` を置き場に `interrupted_cleanup_answer_of` で走らせた答えを出す。
# スクリプトを置けなければ、何も出さずに 1 を返す。
#
# $1 置き場(無ければ作る)
# $2 スクリプトのシェバンの次からの行
cleanup_answer_of_lines() {
  place_program "$1/script.sh" <<<"$2" || return 1
  interrupted_cleanup_answer_of "$1/script.sh" "$1/run" 2>/dev/null
}

report '終了コード=0 残り=数えられない 片付けの rm=0' \
  "$(cleanup_answer_of_lines "$work/tmpdir-replaced" ': >"$TMPDIR/left" && mv -- "$TMPDIR" "$TMPDIR.moved" && : >"$TMPDIR"')" \
  "H8 interrupted_cleanup_answer_of は、TMPDIR にファイルを残したスクリプトが TMPDIR を通常のファイルに置き換えたら、残ったものを数えられないと答える"
report '終了コード=0 残り=数えられない 片付けの rm=0' \
  "$(cleanup_answer_of_lines "$work/tmpdir-gone" ': >"$TMPDIR/left" && mv -- "$TMPDIR" "$TMPDIR.moved"')" \
  "H9 interrupted_cleanup_answer_of は、スクリプトの後に TMPDIR が無ければ、残ったものを数えられないと答える"
report '終了コード=0 残り=1 片付けの rm=0' "$(cleanup_answer_of_lines "$work/tmpdir-left" ': >"$TMPDIR/left"')" \
  "H15 interrupted_cleanup_answer_of は、スクリプトが TMPDIR にファイルを 1 つ残して終われば、残りを 1 と答える(H8・H9 の対照)"
mkdir -p "$work/unplaceable" && : >"$work/unplaceable/file" && : >"$work/unplaceable/interrupting-rm-bin" || exit 1
place_program "$work/unplaceable/marking.sh" <<<": >$(printf '%q' "$work/unplaceable/ran")" || exit 1
report '置き場を作れなかった・走らない' \
  "$(interrupted_cleanup_answer_of "$work/unplaceable/marking.sh" "$work/unplaceable/file/place" 2>/dev/null)・$([ -e "$work/unplaceable/ran" ] && echo 走った || echo 走らない)" \
  "H16 interrupted_cleanup_answer_of は、置き場の親が通常のファイルなら、スクリプトを走らせずに置き場を作れなかったと答える"
report '偽の rm を置けなかった・走らない' \
  "$(interrupted_cleanup_answer_of "$work/unplaceable/marking.sh" "$work/unplaceable" 2>/dev/null)・$([ -e "$work/unplaceable/ran" ] && echo 走った || echo 走らない)" \
  "H17 interrupted_cleanup_answer_of は、偽の rm を置く場所が通常のファイルなら、スクリプトを走らせずに偽の rm を置けなかったと答える"
report '終了コード=0 残り=0 片付けの rm=数えられない' \
  "$(cleanup_answer_of_lines "$work/log-moved" 'mv -- "$TMPDIR/../interrupted-rm.log" "$TMPDIR/../moved.log"')" \
  "H18 interrupted_cleanup_answer_of は、スクリプトの後に偽の rm の記録を読めなければ、片付けの rm を数えられないと答える"

counted="$work/counted"
mkdir -p "$counted/tree/a" "$counted/tree/.b" "$counted/tree/c/deep" "$counted/empty" || exit 1
for counted_name in a/diff a/other .b/diff c/deep/diff diff $'改行\nを含む名前'; do
  : >"$counted/tree/$counted_name" || exit 1
done
ln -s a "$counted/tree/link-to-a" || exit 1
report 6 "$(entry_count_at_depth_of "$counted/tree" 1)" \
  "H10 entry_count_at_depth_of は、深さ 1 なら、. で始まる名前・改行を含む名前・シンボリックリンク自身も 1 つずつ数え、下のディレクトリの中は数えない"
report 2 "$(entry_count_at_depth_of "$counted/tree" 2 -name diff)" \
  "H11 entry_count_at_depth_of は、深さ 2 で名前の条件を渡せば、. で始まるディレクトリの下も含め、シンボリックリンクの先へは入らずに、その深さの合うものだけを数える"
empty_count="$(entry_count_at_depth_of "$counted/empty" 1)"
report '終了コード 0・0' "終了コード $?・$empty_count" "H12 entry_count_at_depth_of は、空のディレクトリなら 0 を出して 0 で終わる"
failing_find_prefix="$(listed_then_failing_find_path_prefix_of "$counted")" || exit 1
failed_count="$(PATH="$failing_find_prefix$PATH" && entry_count_at_depth_of "$counted/tree" 1)"
report '終了コード 1・' "終了コード $?・$failed_count" \
  "H13 entry_count_at_depth_of は、find が一覧を出してから落ちれば(途中のディレクトリを読めないときなど)、数を出さずに 1 を返す(H10 が対照)"
failing_printf_prefix="$(failing_program_path_prefix "$counted" printf)" || exit 1
uncounted="$(PATH="$failing_printf_prefix$PATH" && entry_count_at_depth_of "$counted/tree" 1 2>/dev/null)"
report '終了コード 1・' "終了コード $?・$uncounted" \
  "H14 entry_count_at_depth_of は、find が起こす printf が落ちれば、数を出さずに 1 を返す(H10 が対照)"


# 検出器を包む・包みが走らせる位置に偽の検出器を置く

wrapping="$work/wrapping"
wrapper_body_joined='#!/usr/bin/env bash|包み'

report harness/deps/wrapped-tool-cooldown.sh "$(renamed_wrap_target_of harness/deps/tool-cooldown.sh)" \
  "Y1 renamed_wrap_target_of は、検出器と同じディレクトリの wrapped-<ファイル名> の根からのパスを出す"
report .github/wrapped/lock-publish-age.sh "$(moved_wrap_target_of .github/scripts/lock-publish-age.sh)" \
  "Y2 moved_wrap_target_of は、検出器のディレクトリの親の下の wrapped/<ファイル名> の根からのパスを出す"

place_file_under "$wrapping/renamed" harness/deps/tool-cooldown.sh <<<'検出器' || exit 1
renamed_status=0
place_renamed_wrapper "$wrapping/renamed" harness/deps/tool-cooldown.sh <<<'包み' || renamed_status=$?
report "終了コード 0・包む先 検出器・元の位置 $wrapper_body_joined" \
  "終了コード $renamed_status・包む先 $(lines_joined_of "$wrapping/renamed/harness/deps/wrapped-tool-cooldown.sh")・元の位置 $(lines_joined_of "$wrapping/renamed/harness/deps/tool-cooldown.sh")" \
  "Y3 place_renamed_wrapper は、検出器を中身のまま wrapped-<ファイル名> へ改名し、元の位置に #!/usr/bin/env bash と標準入力の中身の包みを置いて 0 で終わる"

mkdir -p "$wrapping/renamed-missing" || exit 1
renamed_missing_status=0
place_renamed_wrapper "$wrapping/renamed-missing" harness/deps/tool-cooldown.sh <<<'包み' 2>/dev/null || renamed_missing_status=$?
report "終了コード 1・元の位置 無い" \
  "終了コード $renamed_missing_status・元の位置 $(lines_joined_of "$wrapping/renamed-missing/harness/deps/tool-cooldown.sh")" \
  "Y4 place_renamed_wrapper は、検出器が無ければ包みを置かずに 1 を返す(Y3 が対照)"

place_file_under "$wrapping/moved" .github/scripts/first.sh <<<'一つ目' || exit 1
place_file_under "$wrapping/moved" .github/scripts/second.sh <<<'二つ目' || exit 1
place_file_under "$wrapping/moved" .github/scripts/lib/only-in-tree.sh <<<'写しの lib' || exit 1
moved_status=0
place_moved_wrappers "$wrapping/moved" .github/scripts/first.sh .github/scripts/second.sh <<<'包み' || moved_status=$?
moved_answer="終了コード $moved_status"
moved_answer+="・移した先 $(lines_joined_of "$wrapping/moved/.github/wrapped/first.sh")/$(lines_joined_of "$wrapping/moved/.github/wrapped/second.sh")"
moved_answer+="・隣の lib $(lines_joined_of "$wrapping/moved/.github/wrapped/lib/only-in-tree.sh")"
moved_answer+="・元の位置 $(lines_joined_of "$wrapping/moved/.github/scripts/first.sh")/$(lines_joined_of "$wrapping/moved/.github/scripts/second.sh")"
report "終了コード 0・移した先 一つ目/二つ目・隣の lib 写しの lib・元の位置 $wrapper_body_joined/$wrapper_body_joined" "$moved_answer" \
  "Y5 place_moved_wrappers は、2 つの検出器を中身のまま兄弟の wrapped/ へ同じ名前で移し、写したツリーの lib/ の .sh を wrapped/lib へ写し、元の 2 つの位置に同じ包みを置いて 0 で終わる(/ 区切り)"

place_file_under "$wrapping/moved-without-lib" .github/scripts/first.sh <<<'一つ目' || exit 1
moved_without_lib_status=0
place_moved_wrappers "$wrapping/moved-without-lib" .github/scripts/first.sh <<<'包み' 2>/dev/null || moved_without_lib_status=$?
report 1 "$moved_without_lib_status" \
  "Y6 place_moved_wrappers は、検出器のディレクトリに lib/ が無ければ 1 を返す(Y5 が対照)"

# 偽の検出器(Y7・Y8・Y10〜Y12・Y15・Y17〜Y21・Y24・Y25・Y40)が標準エラーへ出す行。末尾を空行にする。
fake_detector_lines=(
  '偽の検出器: 決められない'
  '  字下げした行'
  ''
)

# 偽の検出器(Y10〜Y12)が、`fake_detector_lines` を標準エラーへ出す前に標準出力へ出す行。
fake_detector_stdout_line='偽の検出器の標準出力'

# 包み(Y10〜Y12)が `errors` の前に標準出力へ出す区切りの行。
errors_separator_line='---'

# 包む先の標準エラーと終了コードを `stderr_capturing_head_lines_of` の行で受け、包む先が終わってから、区切りの行
# (`errors_separator_line`)と受けた標準エラーを標準出力へ出して同じ終了コードで終わる包みを置く。包む先の標準出力は区切りの
# 行より前に出る。
#
# $1 置くパス
# $2 包む先を包みのディレクトリから指すパス(`stderr_capturing_head_lines_of` の $1)
place_errors_after_separator_wrapper() {
  printf '%s\n' "$(stderr_capturing_head_lines_of "$2")" "printf '%s\\n' '$errors_separator_line'" \
    'printf '"'"'%s'"'"' "$errors"' 'exit "$status"' | place_program "$1"
}

# 包みを置いたツリーから写す先のツリーへ、`moved_wrap_target_of` を渡した
# `place_wrapper_copy_over_fake_detector_with_added_lines` で包みを写して偽の検出器を置き、その偽の検出器を、
# `fake_detector_stdout_line` を標準出力へ出してから `fake_detector_lines` を標準エラーへ出して 3 で終わるものにする。
# 写せない・置けない・行を足せなければ 1 を返す。
#
# $1 包みを置いたツリー
# $2 写す先のツリー
# $3 包みの根からのパス
place_wrapper_copy_over_stdout_line_fake_detector() {
  printf 'printf '"'"'%%s\\n'"'"' %q\n' "$fake_detector_stdout_line" |
    place_wrapper_copy_over_fake_detector_with_added_lines moved_wrap_target_of "$1" "$2" "$3" 3 "${fake_detector_lines[@]}"
}

# 包みを置いたツリーから写す先のツリーへ `place_wrapper_copy_over_fake_detector` で包みを写して 3 で終わる偽の検出器を置き、
# `終了コード <n>・偽の検出器 <stream_lines_summary_of の答え>・包み <同じ / 違う>・元のツリーの包む先 <lines_joined_of の答え>` を出す。
# 偽の検出器は呼ぶ側が書いたパスで走らせる。
#
# $1 包む先のパスを出すコマンド
# $2 包みを置いたツリー
# $3 写す先のツリー
# $4 包みの根からのパス
# $5 偽の検出器の根からのパス
fake_detector_placement_answer_of() {
  local status=0 same=違う
  place_wrapper_copy_over_fake_detector "$1" "$2" "$3" "$4" 3 "${fake_detector_lines[@]}" || status=$?
  cmp -s -- "$2/$4" "$3/$4" && same=同じ
  printf '終了コード %s・偽の検出器 %s・包み %s・元のツリーの包む先 %s\n' "$status" \
    "$(stream_lines_summary_of stderr "$3/$5" "${fake_detector_lines[@]}")" "$same" "$(lines_joined_of "$2/$5")"
}

place_errors_after_separator_wrapper "$wrapping/capturing/.github/scripts/wrapper.sh" ../wrapped/wrapper.sh || exit 1
report '終了コード 0・偽の検出器 exit=3 same=yes・包み 同じ・元のツリーの包む先 無い' \
  "$(fake_detector_placement_answer_of moved_wrap_target_of "$wrapping/capturing" "$wrapping/moved-fake" .github/scripts/wrapper.sh .github/wrapped/wrapper.sh)" \
  "Y7 place_wrapper_copy_over_fake_detector に moved_wrap_target_of を渡すと、包みを同じパスへバイト単位で同じまま写し、写す先の .github/wrapped/<ファイル名> に渡した行を標準エラーへ出して 3 で終わる偽の検出器を置き、包みを置いたツリーに偽の検出器を置かない"
place_errors_after_separator_wrapper "$wrapping/renamed-capturing/harness/deps/wrapper.sh" wrapped-wrapper.sh || exit 1
report '終了コード 0・偽の検出器 exit=3 same=yes・包み 同じ・元のツリーの包む先 無い' \
  "$(fake_detector_placement_answer_of renamed_wrap_target_of "$wrapping/renamed-capturing" "$wrapping/renamed-fake" harness/deps/wrapper.sh harness/deps/wrapped-wrapper.sh)" \
  "Y8 place_wrapper_copy_over_fake_detector に renamed_wrap_target_of を渡すと、包みを同じパスへバイト単位で同じまま写し、写す先の wrapped-<ファイル名> に渡した行を標準エラーへ出して 3 で終わる偽の検出器を置き、包みを置いたツリーに偽の検出器を置かない"

missing_wrapper_status=0
place_wrapper_copy_over_fake_detector moved_wrap_target_of "$wrapping/capturing" "$wrapping/missing-wrapper-fake" \
  .github/scripts/absent.sh 3 "${fake_detector_lines[@]}" 2>/dev/null || missing_wrapper_status=$?
report 1 "$missing_wrapper_status" \
  "Y9 place_wrapper_copy_over_fake_detector は、包みを置いたツリーに包みが無ければ 1 を返す(Y7 が対照)"

place_wrapper_copy_over_stdout_line_fake_detector "$wrapping/capturing" "$wrapping/stdout-line-fake" .github/scripts/wrapper.sh ||
  exit 1
report 'exit=3 same=yes' \
  "$(stream_lines_summary_of stdout "$wrapping/stdout-line-fake/.github/scripts/wrapper.sh" "$fake_detector_stdout_line" "$errors_separator_line" "${fake_detector_lines[@]}")" \
  "Y10 stderr_capturing_head_lines_of の行に続けて区切りの行と errors を標準出力へ出す包みは、偽の検出器の標準出力を区切りの行より前にそのまま流し、区切りの行の後に偽の検出器の標準エラーを末尾の空行まで出し、偽の検出器の終了コード 3 で終わる"
report 'exit=3 same=yes' "$(stream_lines_summary_of stderr "$wrapping/stdout-line-fake/.github/scripts/wrapper.sh")" \
  "Y11 stderr_capturing_head_lines_of の行に続けて区切りの行と errors を標準出力へ出す包みは、偽の検出器の標準エラーを包みの標準エラーへは流さない"

place_errors_after_separator_wrapper "$wrapping/capturing-by-name/.github/scripts/wrapper.sh" \
  '../wrapped/$(basename -- "${BASH_SOURCE[0]}")' || exit 1
place_wrapper_copy_over_stdout_line_fake_detector "$wrapping/capturing-by-name" "$wrapping/by-name-fake" .github/scripts/wrapper.sh ||
  exit 1
report 'exit=3 same=yes' \
  "$(stream_lines_summary_of stdout "$wrapping/by-name-fake/.github/scripts/wrapper.sh" "$fake_detector_stdout_line" "$errors_separator_line" "${fake_detector_lines[@]}")" \
  "Y12 stderr_capturing_head_lines_of は、包む先のパスに渡した bash の式を引用せずに埋め、包みが走るときに展開した位置の包む先を走らせる"

place_file_under "$wrapping/moved-without-detector" .github/scripts/lib/only-in-tree.sh <<<'写しの lib' || exit 1
moved_without_detector_status=0
place_moved_wrappers "$wrapping/moved-without-detector" .github/scripts/first.sh <<<'包み' 2>/dev/null ||
  moved_without_detector_status=$?
report "終了コード 1・元の位置 無い" \
  "終了コード $moved_without_detector_status・元の位置 $(lines_joined_of "$wrapping/moved-without-detector/.github/scripts/first.sh")" \
  "Y13 place_moved_wrappers は、検出器のディレクトリに lib/ があっても検出器が無ければ、元の位置に包みを置かずに 1 を返す(Y5 が対照)"

printf '#!/usr/bin/env bash\n元の行\n\n' | place_file_under "$wrapping/added" program.sh || exit 1
added_status=0
printf '足した行 1\n足した行 2\n' | add_lines_after_shebang "$wrapping/added/program.sh" || added_status=$?
report '終了コード 0・#!/usr/bin/env bash|足した行 1|足した行 2|元の行|' \
  "終了コード $added_status・$(lines_joined_of "$wrapping/added/program.sh")" \
  "Y14 add_lines_after_shebang は、置いてあるプログラムのシェバンの次に標準入力の行を足し、元の行を末尾の空行までその後ろに残して 0 で終わる"

# 包む先を受け取った引数のまま走らせ、標準出力はそのまま流し、受けた標準エラーを渡したコマンドで標準エラーへ出して、同じ終了コードで
# 終わる包みを `<ツリー>/.github/scripts/wrapper.sh` に置く。
#
# $1 置くツリー
# $2 受けた標準エラー(`errors`)を出すコマンド
place_errors_printing_wrapper() {
  printf '%s\n' "$(stderr_capturing_head_lines_of ../wrapped/wrapper.sh)" "$2 >&2" 'exit "$status"' |
    place_program "$1/.github/scripts/wrapper.sh"
}

argued_fake_lines=("$printf_format_line" "${fake_detector_lines[@]}")
printf -v argued_fake_text '%s\n' "${argued_fake_lines[@]}"
report '標準出力 exit=3 same=yes・標準エラー exit=3 same=yes' \
  "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$wrapping/capturing" "$wrapping/argued-capturing" .github/scripts/wrapper.sh 3 \
    "$errors_separator_line"$'\n'"$argued_fake_text" '' "${argued_fake_lines[@]}")" \
  "Y15 wrapper_with_arguments_summary_of は、引数の数と引数の行の後に区切りの行と偽の検出器の標準エラーを末尾の空行まで標準出力へ出し、標準エラーへ何も出さない包みを、その期待と同じとする"
place_errors_printing_wrapper "$wrapping/passing" 'printf '"'"'%s'"'"' "$errors"' || exit 1
report '標準出力 exit=3 same=yes・標準エラー exit=3 same=yes' \
  "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$wrapping/passing" "$wrapping/argued-passing" .github/scripts/wrapper.sh 3 \
    '' "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "Y17 wrapper_with_arguments_summary_of は、引数の数と引数の行だけを標準出力へ出し、偽の検出器の標準エラーを末尾の空行までそのまま流す包みを、その期待と同じとする"
report '標準出力 exit=3 same=no・標準エラー exit=3 same=no' \
  "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$wrapping/passing" "$wrapping/argued-passing-mismatched" .github/scripts/wrapper.sh 3 \
    $'\n' "${argued_fake_text%$'\n'}" "${argued_fake_lines[@]}")" \
  "Y18 wrapper_with_arguments_summary_of は、期待の標準出力の続きに空行を 1 行足し、期待の標準エラーから末尾の空行を 1 行除くと、どちらも違うとする(Y17 が対照)"
place_errors_printing_wrapper "$wrapping/formatting" 'printf "$errors"' || exit 1
report '標準出力 exit=3 same=yes・標準エラー exit=3 same=no' \
  "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$wrapping/formatting" "$wrapping/argued-formatting" .github/scripts/wrapper.sh 3 \
    '' "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "Y19 偽の検出器の行に printf_format_line を混ぜると、wrapper_with_arguments_summary_of は、標準エラーを書式文字列として出す包みの標準エラーを違うとする(Y17 が対照)"
place_program "$wrapping/argument-echoing/.github/scripts/wrapper.sh" <<'SH' || exit 1
bash "$(dirname -- "${BASH_SOURCE[0]}")/../wrapped/wrapper.sh" "$@"
status=$?
printf '%s\n' "$#" "$@"
exit "$status"
SH
report '標準出力 exit=3 same=yes・標準エラー exit=3 same=yes' \
  "$(wrapper_with_arguments_summary_of moved_wrap_target_of "$wrapping/argument-echoing" "$wrapping/argued-argument-echoing" .github/scripts/wrapper.sh 3 \
    $'2\na b\n\n' "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "Y21 wrapper_with_arguments_summary_of は、包みに a b と空文字列の 2 つの引数を渡す(包みが受け取った引数の数と引数を、引数の行の後に続けて出させて見る)"
place_program "$wrapping/stdout-discarding/.github/scripts/wrapper.sh" <<'SH' || exit 1
exec bash "$(dirname -- "${BASH_SOURCE[0]}")/../wrapped/wrapper.sh" "$@" >/dev/null
SH
report '標準出力 exit=3 same=yes・標準エラー exit=3 same=yes' \
  "$(wrapper_with_whole_stdout_summary_of moved_wrap_target_of "$wrapping/stdout-discarding" "$wrapping/argued-stdout-discarding" .github/scripts/wrapper.sh 3 \
    '' "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "Y24 wrapper_with_whole_stdout_summary_of は、期待の標準出力の全体に空文字列を渡すと、標準出力へ何も出さない包みを、その期待と同じとする"
report '標準出力 exit=3 same=no・標準エラー exit=3 same=yes' \
  "$(wrapper_with_whole_stdout_summary_of moved_wrap_target_of "$wrapping/passing" "$wrapping/argued-passing-leaked" .github/scripts/wrapper.sh 3 \
    '' "$argued_fake_text" "${argued_fake_lines[@]}")" \
  "Y25 wrapper_with_whole_stdout_summary_of は、期待の標準出力の全体に空文字列を渡すと、偽の検出器の標準出力を漏らす包みの標準出力を違うとする(Y24 が対照)"

missing_program_status=0
add_lines_after_shebang "$wrapping/added/absent.sh" <<<'足した行' 2>/dev/null || missing_program_status=$?
missing_wrapper_status=0
place_wrapper_copy_over_argument_printing_fake_detector moved_wrap_target_of "$wrapping/capturing" "$wrapping/missing-wrapper-argument-printing-fake" \
  .github/scripts/absent.sh 3 "${fake_detector_lines[@]}" 2>/dev/null || missing_wrapper_status=$?
report '足す補助 1・プログラムの位置 無い・偽の検出器を置く補助 1' \
  "足す補助 $missing_program_status・プログラムの位置 $(lines_joined_of "$wrapping/added/absent.sh")・偽の検出器を置く補助 $missing_wrapper_status" \
  "Y16 add_lines_after_shebang はプログラムが無ければ何も置かずに、place_wrapper_copy_over_argument_printing_fake_detector は包みを置いたツリーに包みが無ければ、1 を返す(Y14・Y15 が対照)"
argued_missing_status=0
argued_missing_summary="$(wrapper_with_arguments_summary_of moved_wrap_target_of "$wrapping/capturing" "$wrapping/argued-missing" \
  .github/scripts/absent.sh 3 '' "$argued_fake_text" "${argued_fake_lines[@]}" 2>/dev/null)" || argued_missing_status=$?
report '終了コード 1・出したもの ' "終了コード $argued_missing_status・出したもの $argued_missing_summary" \
  "Y20 wrapper_with_arguments_summary_of は、包みを置いたツリーに包みが無ければ、標準出力へ何も出さずに 1 を返す(Y15 が対照)"

first_placement_status=0
place_wrapper_copy_over_argument_printing_fake_detector moved_wrap_target_of "$wrapping/capturing" "$wrapping/placed-twice" \
  .github/scripts/wrapper.sh 3 || first_placement_status=$?
mkdir -p "$wrapping/without-wrapper" || exit 1
second_placement_status=0
place_wrapper_copy_over_argument_printing_fake_detector moved_wrap_target_of "$wrapping/without-wrapper" "$wrapping/placed-twice" \
  .github/scripts/wrapper.sh 3 2>/dev/null || second_placement_status=$?
report '1 回目 0・2 回目 1' "1 回目 $first_placement_status・2 回目 $second_placement_status" \
  "Y22 place_wrapper_copy_over_argument_printing_fake_detector は、偽の検出器を既に置いた写す先へ置くときも、包みを置いたツリーに包みが無ければ 1 を返す(1 回目が対照)"

failing_tail_prefix="$(failing_program_path_prefix "$wrapping" tail)" || exit 1
unadded_lines_status=0
(
  PATH="$failing_tail_prefix$PATH"
  place_wrapper_copy_over_argument_printing_fake_detector moved_wrap_target_of "$wrapping/capturing" "$wrapping/unadded-lines-fake" \
    .github/scripts/wrapper.sh 3
) 2>/dev/null || unadded_lines_status=$?
report 1 "$unadded_lines_status" \
  "Y23 place_wrapper_copy_over_argument_printing_fake_detector は、偽の検出器を置いた後に tail が失敗して行を足せなければ 1 を返す(Y22 の 1 回目が対照)"

# 置き場の直下に、`run_in_parallel_per_tree` が走らせたのと同じ形(`<写し>.out` を持つ)の写しを 3 つ置く。写しは、
# `place_moved_wrappers` で `first.sh`・`second.sh` を包んだ `moved`・`place_renamed_wrapper` で `first.sh` を包んだ `renamed`・包みを
# 置かない `bare`。置けなければ 1 を返す。
#
# $1 置き場(無いディレクトリ)
place_moved_renamed_bare_copies() {
  local dir="$1"
  place_file_under "$dir/moved" .github/scripts/first.sh <<<: || return 1
  place_file_under "$dir/moved" .github/scripts/second.sh <<<: || return 1
  place_file_under "$dir/moved" .github/scripts/lib/any.sh <<<: || return 1
  place_file_under "$dir/renamed" .github/scripts/first.sh <<<: || return 1
  mkdir -p "$dir/bare" || return 1
  : >"$dir/moved.out" >"$dir/renamed.out" >"$dir/bare.out" || return 1
  place_moved_wrappers "$dir/moved" .github/scripts/first.sh .github/scripts/second.sh <<<: || return 1
  place_renamed_wrapper "$dir/renamed" .github/scripts/first.sh <<<:
}

# `place_moved_renamed_bare_copies` で置いた包みのうち渡したものを、`wrapper_with_arguments_summary_of` で引数付きで照らす。照らした
# 答えは捨てる。照らせない包みがあっても、残りを照らして 0 を返す。
#
# $1   置き場
# $2.. 照らす包み(`<写し>/<ファイル名>`)
run_wrappers_with_arguments() {
  local dir="$1" wrapper copy target_of
  shift
  for wrapper in "$@"; do
    copy="${wrapper%%/*}" target_of=moved_wrap_target_of
    [ "$copy" = moved ] || target_of=renamed_wrap_target_of
    wrapper_with_arguments_summary_of "$target_of" "$dir/$copy" "$dir/argued-$copy-${wrapper#*/}" ".github/scripts/${wrapper#*/}" 0 '' '' >/dev/null
  done
  return 0
}

# `report_argued_wrapper_cases` をサブシェルで走らせ、`終了コード <n>・ok <ok の行の数>・NG <NG の行の、ケース名の頭(空白まで)を , で
# つないだもの>` を出す。ok の行を数えられなければ `ok 数えられない`、NG の行が無ければ `NG 無し`。
#
# $1 写しの置き場のディレクトリ
# $2 包みを置かない写しの表
argued_wrapper_answer_of() {
  local output status=0 ok_lines ng_labels
  output="$(report_argued_wrapper_cases "$1" "$2" 2>/dev/null)" || status=$?
  ok_lines="$(selected_line_count_of '^ok ' <<<"$output")" || ok_lines=数えられない
  ng_labels="$(sed -nE 's/^NG   (expected=[^ ]* got=[^ ]*  )?([^ ]+) .*/\2/p' <<<"$output" | paste -sd , -)"
  printf '終了コード %s・ok %s・NG %s\n' "$status" "$ok_lines" "${ng_labels:-無し}"
}

all_argued=(moved/first.sh moved/second.sh renamed/first.sh)
bare_row='bare|写したまま走らせる'
place_moved_renamed_bare_copies "$wrapping/all-argued" || exit 1
run_wrappers_with_arguments "$wrapping/all-argued" "${all_argued[@]}"
report '終了コード 0・ok 10・NG 無し' "$(argued_wrapper_answer_of "$wrapping/all-argued" "$bare_row")" \
  "Y26 report_argued_wrapper_cases は、置いた包みをすべて引数付きで照らし、包みを置かない写しに理由があれば、NG の行を出さない"
place_moved_renamed_bare_copies "$wrapping/second-unargued" || exit 1
run_wrappers_with_arguments "$wrapping/second-unargued" moved/first.sh renamed/first.sh
report '終了コード 0・ok 9・NG T:moved/.github/scripts/second.sh' "$(argued_wrapper_answer_of "$wrapping/second-unargued" "$bare_row")" \
  "Y27 report_argued_wrapper_cases は、place_moved_wrappers で置いた 2 つの包みの片方だけを照らしていなければ、その包みを NG にする(Y26 が対照)"
place_moved_renamed_bare_copies "$wrapping/renamed-unargued" || exit 1
run_wrappers_with_arguments "$wrapping/renamed-unargued" moved/first.sh moved/second.sh
report '終了コード 0・ok 9・NG T:renamed/.github/scripts/first.sh' "$(argued_wrapper_answer_of "$wrapping/renamed-unargued" "$bare_row")" \
  "Y28 report_argued_wrapper_cases は、place_renamed_wrapper で置いた包みを照らしていなければ、同じファイル名の包みを別の写しで照らしていても、NG にする(Y26 が対照)"
place_moved_renamed_bare_copies "$wrapping/wrapper-gone" || exit 1
run_wrappers_with_arguments "$wrapping/wrapper-gone" moved/first.sh moved/second.sh
rm -- "$wrapping/wrapper-gone/renamed/.github/scripts/first.sh" || exit 1
run_wrappers_with_arguments "$wrapping/wrapper-gone" renamed/first.sh 2>/dev/null
report '終了コード 0・ok 9・NG T:renamed/.github/scripts/first.sh' "$(argued_wrapper_answer_of "$wrapping/wrapper-gone" "$bare_row")" \
  "Y29 report_argued_wrapper_cases は、置いた後に消えて引数付きで走らせられなかった包みを、照らした包みに数えない(Y26 が対照)"
place_moved_renamed_bare_copies "$wrapping/unlisted-copy" || exit 1
run_wrappers_with_arguments "$wrapping/unlisted-copy" "${all_argued[@]}"
: >"$wrapping/unlisted-copy/unlisted.out" || exit 1
report '終了コード 0・ok 10・NG C:unlisted' "$(argued_wrapper_answer_of "$wrapping/unlisted-copy" "$bare_row")" \
  "Y30 report_argued_wrapper_cases は、包みを置いた記録の無い写しが包みを置かない写しの表に無ければ、その写しを NG にする(Y26 が対照)"
report '終了コード 0・ok 9・NG X:bare' "$(argued_wrapper_answer_of "$wrapping/all-argued" 'bare|')" \
  "Y31 report_argued_wrapper_cases は、包みを置かない写しの表の行の理由が空なら、その行を NG にする(Y26 が対照)"
report '終了コード 0・ok 11・NG T:renamed' "$(argued_wrapper_answer_of "$wrapping/all-argued" "$bare_row"$'\n''renamed|包みを置いてある')" \
  "Y32 report_argued_wrapper_cases は、包みを置いた写しが包みを置かない写しの表にあれば、その行を NG にする(Y26 が対照)"
report '終了コード 0・ok 11・NG T:gone' "$(argued_wrapper_answer_of "$wrapping/all-argued" "$bare_row"$'\n''gone|写しごと消した')" \
  "Y33 report_argued_wrapper_cases は、写しの無い行が包みを置かない写しの表にあれば、その行を NG にする(Y26 が対照)"
mkdir -p "$wrapping/no-copies" || exit 1
unreadable_record_label='T:包みを置いた記録を読めない'
no_copies_answer="$(argued_wrapper_answer_of "$wrapping/no-copies" "$bare_row")"
[[ ",${no_copies_answer##*・NG }," == *",$unreadable_record_label,"* ]] && no_copies_answer="NG の行に $unreadable_record_label がある"
report "NG の行に $unreadable_record_label がある" "$no_copies_answer" \
  "Y34 report_argued_wrapper_cases は、写しが 1 つも無い置き場では、照らすものが無いとして通さず、包みを置いた記録を読めないことを NG にする"
place_moved_renamed_bare_copies "$wrapping/unreadable-record" || exit 1
run_wrappers_with_arguments "$wrapping/unreadable-record" "${all_argued[@]}"
rm -f -- "$wrapping/unreadable-record/moved.placed-wrappers" || exit 1
mkdir "$wrapping/unreadable-record/moved.placed-wrappers" || exit 1
report "終了コード 0・ok 8・NG $unreadable_record_label" "$(argued_wrapper_answer_of "$wrapping/unreadable-record" "$bare_row")" \
  "Y35 report_argued_wrapper_cases は、写しの 1 つの包みを置いた記録を読めなければ、読めた記録の包みだけを照らして通さず、記録を読めないことを NG にする(Y26 が対照)"
report '終了コード 0・ok 11・NG C:bare' "$(argued_wrapper_answer_of "$wrapping/all-argued" "$bare_row"$'\n''bare|理由を 2 回書いた')" \
  "Y36 report_argued_wrapper_cases は、包みを置かない写しの表に同じ写しの行が 2 行あれば、その写しを NG にする(Y26 が対照)"

for copy in renamed moved; do
  place_file_under "$wrapping/unwritable-record/$copy" .github/scripts/first.sh <<<: || exit 1
  place_file_under "$wrapping/unwritable-record/$copy" .github/scripts/lib/any.sh <<<: || exit 1
  mkdir "$wrapping/unwritable-record/$copy.placed-wrappers" || exit 1
done
unrecorded_renamed_status=0
place_renamed_wrapper "$wrapping/unwritable-record/renamed" .github/scripts/first.sh <<<: 2>/dev/null || unrecorded_renamed_status=$?
unrecorded_moved_status=0
place_moved_wrappers "$wrapping/unwritable-record/moved" .github/scripts/first.sh <<<: 2>/dev/null || unrecorded_moved_status=$?
report '改名する補助 1・移す補助 1' "改名する補助 $unrecorded_renamed_status・移す補助 $unrecorded_moved_status" \
  "Y37 place_renamed_wrapper と place_moved_wrappers は、包みを置いた記録を書けなければ 1 を返す(Y3・Y5 が対照)"

place_moved_renamed_bare_copies "$wrapping/unreadable-argued-record" || exit 1
run_wrappers_with_arguments "$wrapping/unreadable-argued-record" "${all_argued[@]}"
rm -f -- "$wrapping/unreadable-argued-record/renamed.argued-wrappers" || exit 1
mkdir "$wrapping/unreadable-argued-record/renamed.argued-wrappers" || exit 1
report '終了コード 0・ok 9・NG T:renamed/.github/scripts/first.sh' "$(argued_wrapper_answer_of "$wrapping/unreadable-argued-record" "$bare_row")" \
  "Y38 report_argued_wrapper_cases は、写しの 1 つの、包みを引数付きで照らした記録を読めなければ、その写しの包みを NG にする(Y26 が対照)"

place_moved_renamed_bare_copies "$wrapping/empty-record" || exit 1
run_wrappers_with_arguments "$wrapping/empty-record" "${all_argued[@]}"
: >"$wrapping/empty-record/emptied.out" >"$wrapping/empty-record/emptied.placed-wrappers" || exit 1
report '終了コード 0・ok 10・NG C:emptied' "$(argued_wrapper_answer_of "$wrapping/empty-record" "$bare_row")" \
  "Y39 report_argued_wrapper_cases は、包みを置いた記録が空のファイルの写しを、包みを置いた写しに数えず、包みを置かない写しの表に無ければ NG にする(Y26 が対照)"

place_errors_printing_wrapper "$wrapping/unwritable-argued-record" 'printf '"'"'%s'"'"' "$errors"' || exit 1
mkdir "$wrapping/unwritable-argued-record.argued-wrappers" || exit 1
unrecorded_argued_status=0
unrecorded_argued_summary="$(wrapper_with_arguments_summary_of moved_wrap_target_of "$wrapping/unwritable-argued-record" "$wrapping/argued-unwritable-argued-record" \
  .github/scripts/wrapper.sh 3 '' "$argued_fake_text" "${argued_fake_lines[@]}" 2>/dev/null)" || unrecorded_argued_status=$?
report '終了コード 1・出したもの ' "終了コード $unrecorded_argued_status・出したもの $unrecorded_argued_summary" \
  "Y40 wrapper_with_arguments_summary_of は、包みを引数付きで照らした記録を書けなければ、標準出力へ何も出さずに 1 を返す(Y17 が対照)"

place_file_under "$wrapping/renamed-unplaced" .github/scripts/first.sh <<<'検出器' || exit 1
failing_mkdir_prefix="$(failing_program_path_prefix "$wrapping" mkdir)" || exit 1
unplaced_status=0
unplaced_output="$(PATH="$failing_mkdir_prefix$PATH" && place_renamed_wrapper "$wrapping/renamed-unplaced" .github/scripts/first.sh <<<'包み' 2>/dev/null)" ||
  unplaced_status=$?
report '終了コード 1・出したもの ・包む先 検出器・元の位置 無い' \
  "終了コード $unplaced_status・出したもの $unplaced_output・包む先 $(lines_joined_of "$wrapping/renamed-unplaced/.github/scripts/wrapped-first.sh")・元の位置 $(lines_joined_of "$wrapping/renamed-unplaced/.github/scripts/first.sh")" \
  "Y41 place_renamed_wrapper は、検出器を改名した後に mkdir が失敗して包みを置けなければ、標準出力へ何も出さずに 1 を返す(Y3 が対照)"

place_moved_renamed_bare_copies "$wrapping/dotted-unargued" || exit 1
run_wrappers_with_arguments "$wrapping/dotted-unargued" "${all_argued[@]}"
for copy in .argued .unargued; do
  place_file_under "$wrapping/dotted-unargued/$copy" .github/scripts/first.sh <<<: || exit 1
  place_renamed_wrapper "$wrapping/dotted-unargued/$copy" .github/scripts/first.sh <<<: || exit 1
  : >"$wrapping/dotted-unargued/$copy.out" || exit 1
done
wrapper_with_arguments_summary_of renamed_wrap_target_of "$wrapping/dotted-unargued/.argued" "$wrapping/dotted-unargued/argued-dotted" \
  .github/scripts/first.sh 0 '' '' >/dev/null || exit 1
report '終了コード 0・ok 11・NG T:.unargued/.github/scripts/first.sh' "$(argued_wrapper_answer_of "$wrapping/dotted-unargued" "$bare_row")" \
  "Y42 report_argued_wrapper_cases は、名前が . で始まる 2 つの写しの包みのうち、引数付きで照らしていないほうだけを NG にする(Y26 が対照)"
place_moved_renamed_bare_copies "$wrapping/dotted-unlisted" || exit 1
run_wrappers_with_arguments "$wrapping/dotted-unlisted" "${all_argued[@]}"
: >"$wrapping/dotted-unlisted/.unlisted.out" || exit 1
report '終了コード 0・ok 10・NG C:.unlisted' "$(argued_wrapper_answer_of "$wrapping/dotted-unlisted" "$bare_row")" \
  "Y43 report_argued_wrapper_cases は、名前が . で始まる写しに包みを置いた記録が無く、包みを置かない写しの表にも無ければ、その写しを NG にする(Y26 が対照)"


# 読めなかったと言って落ちる偽物を置く

# 渡したプログラムを渡した引数で走らせ、`終了コード <終了コード>・標準出力 <標準出力>・標準エラー <標準エラー>` を、改行を `|` に直して出す。
# 標準入力は呼んだ側のものをそのまま渡す。
#
# $1   走らせるプログラムのパス
# $2.. プログラムに渡す引数
program_answer_of() {
  local stdout status stderr
  stdout="$("$@" 2>"$work/program-answer.stderr"; status=$?; printf x; exit "$status")"
  status=$?
  stdout="${stdout%x}"
  stderr="$(cat "$work/program-answer.stderr"; printf x)"
  stderr="${stderr%x}"
  printf '終了コード %s・標準出力 %s・標準エラー %s\n' "$status" "${stdout//$'\n'/|}" "${stderr//$'\n'/|}"
}

faked="$work/faked"
place_program "$faked/real/tool" <<'SH' || exit 1
printf '%s\n' "$#" "$@"
cat
exit 5
SH

spelled_prefix="$(PATH="$faked/real:$PATH" failing_program_path_prefix_in "$faked/spelled" 'x  $y' tool 'b* c')"
report '終了コード 0・/spelled:' "終了コード $?・${spelled_prefix#"$faked"}" \
  "U1 failing_program_path_prefix_in は、置くディレクトリの後ろに : を付けた値を出して 0 で終わる"
report '終了コード 2・標準出力 x  $y|・標準エラー tool: cannot open|' \
  "$(program_answer_of "$faked/spelled/tool" a 'b* c' </dev/null)" \
  "U2 failing_program_path_prefix_in で置いた偽物は、引数の並びに綴りを含めば、渡した行を字のまま標準出力へ、読めなかったことを標準エラーへ出して 2 で終わる"
report '終了コード 5・標準出力 6|bX|c|b*|cd|ab* c||入力|・標準エラー ' \
  "$(program_answer_of "$faked/spelled/tool" bX c 'b*' cd 'ab* c' '' <<<入力)" \
  "U3 failing_program_path_prefix_in で置いた偽物は、綴りの * を字として、前後を空白で区切って当て、含まなければ引数と標準入力をそのまま本物に渡してその終了コードで終わる"
PATH="$faked/real:$PATH" failing_program_path_prefix_in "$faked/always" '' tool >/dev/null || exit 1
report '終了コード 2・標準出力 ・標準エラー tool: cannot open|' "$(program_answer_of "$faked/always/tool" </dev/null)" \
  "U4 failing_program_path_prefix_in に綴りを渡さず、出す行を空にすると、偽物は引数が無くても標準出力へ何も出さずに 2 で終わる"
missing_tool_output="$(failing_program_path_prefix_in "$faked/missing" '' no-such-tool 2>&1)"
report '終了コード 1・・無い' "終了コード $?・$missing_tool_output・$(entry_of "$faked/missing")" \
  "U5 failing_program_path_prefix_in は、PATH に同じ名前のプログラムが無ければ、何も置かず何も出さずに 1 を返す"


# 渡した行を先に走らせ、残りを本物へ渡す偽物を置く

PATH="$faked/real:$PATH" intercepting_program_path_prefix_in "$faked/intercepting" tool <<<'printf "前 %s\n" "$2"' >/dev/null || exit 1
report '終了コード 5・標準出力 前 a b|2||a b|入力|・標準エラー ' \
  "$(program_answer_of "$faked/intercepting/tool" '' 'a b' <<<入力)" \
  "U6 intercepting_program_path_prefix_in で置いた偽物は、渡した行を受け取った引数で先に走らせ、そこで終わらなければ、引数と標準入力をそのまま本物に渡してその終了コードで終わる"
blocked_prefix="$(PATH="$faked/real:$PATH" intercepting_program_path_prefix_in "$faked/real/tool" tool <<<: 2>/dev/null)"
report '終了コード 1・' "終了コード $?・$blocked_prefix" \
  "U7 intercepting_program_path_prefix_in は、置くディレクトリのパスが通常のファイルで置けなければ、標準出力へ何も出さずに 1 を返す"
unreadable_lines_prefix="$(set +o pipefail; PATH="$faked/real:$PATH" intercepting_program_path_prefix_in "$faked/unreadable-lines" tool <"$work" 2>/dev/null)"
report '終了コード 1・' "終了コード $?・$unreadable_lines_prefix" \
  "U8 intercepting_program_path_prefix_in は、標準入力を読めなければ、pipefail に依らず、標準出力へ何も出さずに 1 を返す"


# 同じ名前の関数を export した環境で偽物を置く

report '終了コード 5・標準出力 1|a|入力|・標準エラー ' "$(
  unset INTERCEPTED_DEPTH
  tool() { echo 関数の tool; }
  export -f tool
  PATH="$faked/real:$PATH" intercepting_program_path_prefix_in "$faked/exported" tool <<'SH' >/dev/null || exit 1
[ -z "${INTERCEPTED_DEPTH-}" ] || { echo 偽物が自分を呼んだ; exit 3; }
export INTERCEPTED_DEPTH=1
SH
  PATH="$faked/exported:$faked/real:$PATH" program_answer_of "$faked/exported/tool" a <<<入力
)" "U9 intercepting_program_path_prefix_in で置いた偽物は、同じ名前の関数を export した環境でも、自分ではなく置いた時点の PATH の本物に渡す"
mkdir -p "$faked/listed-tree" || exit 1
: >"$faked/listed-tree/a" || exit 1
place_program_links "$faked/only-bash" bash cat || exit 1
report "終了コード 2・標準出力 $faked/listed-tree/a|・標準エラー " "$(
  find() { echo 関数の find; }
  export -f find
  listed_then_failing_find_path_prefix_of "$faked/listed" >/dev/null || exit 1
  PATH="$faked/only-bash" program_answer_of "$faked/listed/listed-then-failing-find-bin/find" "$faked/listed-tree" -type f
)" "U10 listed_then_failing_find_path_prefix_of で置いた find は、find という関数を export した環境でも、関数ではなく本物の find で一覧を出してから 2 で終わる"
builtin_output="$(intercepting_program_path_prefix_in "$faked/builtin" shopt <<<: 2>&1)"
report '終了コード 1・・無い' "終了コード $?・$builtin_output・$(entry_of "$faked/builtin")" \
  "U11 intercepting_program_path_prefix_in は、渡した名前がファイルの無い組み込みだけなら、何も置かず何も出さずに 1 を返す"


# 自分を起こし続けるスクリプトを止める印を置く

# `place_self_call_stopper` の印と記録を置き場に置き、`run_with_self_call_stopper` で印を `BASH_ENV` に渡してコマンドを渡した引数で
# 走らせ(標準入力は /dev/null、出力は捨てる)、`終了コード <n>・記録 <記録を self_called_programs_of で読んだもの>` を出す。印を
# 置けなければ、走らせずに `印を置けなかった` を出す。
#
# $1   置き場(無ければ作る)
# $2   コマンド(スクリプトか関数)
# $3.. コマンドに渡す引数
self_call_answer_of() {
  local place="$1" runnable="$2" status=0
  shift 2
  place_self_call_stopper "$place/stopper" "$place/record" || {
    echo 印を置けなかった
    return 0
  }
  run_with_self_call_stopper "$place/stopper" "$runnable" "$@" </dev/null >/dev/null 2>&1 || status=$?
  echo "終了コード $status・記録 $(self_called_programs_of "$place/record")"
}

self_calls="$work/self-calls"
place_program "$self_calls/bin/self-calling" <<'SH' || exit 1
[ "$1" -lt 50 ] || exit 98
[ "$1" -lt "$2" ] || exit 0
exec "$0" "$(($1 + 1))" "$2"
SH
place_program "$self_calls/bin/unsetting" <<'SH' || exit 1
unset BASH_ENV 2>/dev/null
[ "$1" -lt 50 ] || exit 98
exec "$0" "$(($1 + 1))"
SH
for partner in ping:pong pong:ping; do
  place_program "$self_calls/bin/${partner%%:*}" <<SH || exit 1
[ "\$1" -lt 50 ] || exit 98
exec $(printf '%q' "$self_calls/bin/${partner#*:}") "\$((\$1 + 1))"
SH
done
place_program "$self_calls/bin/switching" <<SH || exit 1
[ "\$1" -lt 24 ] || exec $(printf '%q' "$self_calls/bin/other")
exec "\$0" "\$((\$1 + 1))"
SH
place_program "$self_calls/bin/other" <<'SH' || exit 1
[ "${1-0}" -lt 1 ] || exit 0
exec "$0" 1
SH

report '終了コード 97・記録 self-calling' "$(self_call_answer_of "$self_calls/endless" "$self_calls/bin/self-calling" 0 1000)" \
  "U12 place_self_call_stopper の印を BASH_ENV に渡すと、自分を起こし続けるスクリプトは 97 で終わり、名前が記録に残る"
report '24 段 終了コード 0・記録 無し・25 段 終了コード 97・記録 self-calling' \
  "24 段 $(self_call_answer_of "$self_calls/24" "$self_calls/bin/self-calling" 0 24)・25 段 $(self_call_answer_of "$self_calls/25" "$self_calls/bin/self-calling" 0 25)" \
  "U13 place_self_call_stopper の印の下で、24 段だけ自分を起こすスクリプトは止まらずに 0 で、25 段自分を起こすスクリプトは 97 で終わる"
report '終了コード 97・記録 unsetting' "$(self_call_answer_of "$self_calls/unsetting" "$self_calls/bin/unsetting" 0)" \
  "U14 place_self_call_stopper の印の下で、自分を起こす前に BASH_ENV を unset するスクリプトも 97 で終わる"
report '終了コード 98・記録 無し' "$(self_call_answer_of "$self_calls/ping-pong" "$self_calls/bin/ping" 0)" \
  "U15 place_self_call_stopper の印の下で、互いを起こし合うだけの 2 つのスクリプトは止まらず、自分の数えた段で 98 で終わる"
report '終了コード 0・記録 無し' "$(self_call_answer_of "$self_calls/switching" "$self_calls/bin/switching" 0)" \
  "U16 place_self_call_stopper の印の下で、24 段自分を起こしてから、1 回だけ自分を起こす別のスクリプトを起こせば、そちらは 0 から数えて止まらずに 0 で終わる"
: >"$self_calls/empty-record" || exit 1
report '無い 無し・空 無し' \
  "無い $(self_called_programs_of "$self_calls/no-record")・空 $(self_called_programs_of "$self_calls/empty-record")" \
  "U17 self_called_programs_of は、記録が無い・空なら 無し を出す"
printf '%s\n' sleep git sleep >"$self_calls/repeated-record" || exit 1
report 'git sleep' "$(self_called_programs_of "$self_calls/repeated-record")" \
  "U18 self_called_programs_of は、記録の名前を重複を除いて並べ替え、空白でつないで出す"

starting_self_calling() {
  "$self_calls/bin/self-calling" 0 1000
}
report '終了コード 97・記録 self-calling' "$(self_call_answer_of "$self_calls/function" starting_self_calling)" \
  "U19 run_with_self_call_stopper は、渡したコマンドが関数でも、その中で起こした自分を起こし続けるスクリプトを 97 で止める"
place_self_call_stopper "$self_calls/kept/stopper" "$self_calls/kept/record" || exit 1
bash_env_before="${BASH_ENV-無い}"
run_with_self_call_stopper "$self_calls/kept/stopper" true
report "BASH_ENV $bash_env_before" "BASH_ENV ${BASH_ENV-無い}" \
  "U20 run_with_self_call_stopper は、呼んだシェルの BASH_ENV を変えない"
quoted_stopper_place="$self_calls/quoted dir' \"a\\b\""' $HOME c\\d e\"f'
place_self_call_stopper "$quoted_stopper_place/stopper" "$quoted_stopper_place/record" || exit 1
{
  self_call_stopper_export_line_of "$quoted_stopper_place/stopper"
  printf 'exec %q 0 1000\n' "$self_calls/bin/self-calling"
} | place_program "$self_calls/bin/exporting" || exit 1
"$self_calls/bin/exporting" </dev/null >/dev/null 2>&1
exporting_status=$?
report '終了コード 97・記録 self-calling' \
  "終了コード $exporting_status・記録 $(self_called_programs_of "$quoted_stopper_place/record")" \
  "U21 self_call_stopper_export_line_of の行をシェバンの次に置いたスクリプトが起こした、自分を起こし続けるスクリプトは、空白・引用符・\・\$ を含むパスの印で 97 で終わる"
expanding_stopper_place="$self_calls/"'expanded $HOME a\"b c\\d e`f'
report '終了コード 97・記録 self-calling' \
  "$(self_call_answer_of "$expanding_stopper_place" "$self_calls/bin/self-calling" 0 1000)" \
  'U22 run_with_self_call_stopper は、印のパスが $・\"・\\・` を含んでも、自分を起こし続けるスクリプトを 97 で止める'
place_self_call_stopper "$self_calls/nested-inner/stopper" "$self_calls/nested-inner/record" || exit 1
{
  self_call_stopper_export_line_of "$self_calls/nested-inner/stopper"
  printf 'exec %q 0 1000\n' "$self_calls/bin/self-calling"
} | place_program "$self_calls/bin/nesting" || exit 1
report '終了コード 97・記録 self-calling・内側の記録 無し' \
  "$(self_call_answer_of "$self_calls/nested-outer" "$self_calls/bin/nesting")・内側の記録 $(self_called_programs_of "$self_calls/nested-inner/record")" \
  "U23 印の下で起こしたスクリプトが別の印を BASH_ENV に export してから自分を起こし続けるスクリプトを起こしても、先の印で 97 で終わり、名前は先の印の記録にだけ残る"
place_self_call_stopper "$self_calls/passing/stopper" "$self_calls/passing/record" cases_probe_tool cases_probe_other || exit 1
for probe_name in cases_probe_tool cases_probe_other; do
  place_program "$self_calls/passing/bin/$probe_name" <<'SH' || exit 1
printf '%s' "偽物 ${0##*/}"
printf '|%s' "$@"
echo
SH
done
report 'function・function・偽物 cases_probe_tool|a|b c|・偽物 cases_probe_other|d' \
  "$(run_with_self_call_stopper "$self_calls/passing/stopper" bash -c '
    printf "%s・%s・" "$(type -t cases_probe_tool)" "$(type -t cases_probe_other)"
    PATH="$1:$PATH"
    printf "%s・%s\n" "$(cases_probe_tool a "b c" "")" "$(cases_probe_other d)"' _ "$self_calls/passing/bin" 2>/dev/null)" \
  "U24 place_self_call_stopper に名前を 2 つ渡した印の下で起こした bash では、どちらの名前も関数で、PATH の先頭に置いた同じ名前の偽物へ引数をそのまま渡す"
place_self_call_stopper "$self_calls/argless/stopper" "$self_calls/argless/record" || exit 1
argless_answers="$(run_with_self_call_stopper "$self_calls/argless/stopper" bash -c '
  for name in "$@"; do
    if declare -F -- "$name" >/dev/null; then echo 関数; else echo 無し; fi
  done' _ "$self_calls/argless/stopper" "$self_calls/argless/record" 2>/dev/null)"
report '置くパス 無し・記録 無し' "置くパス ${argless_answers%%$'\n'*}・記録 ${argless_answers#*$'\n'}" \
  "U25 place_self_call_stopper に置くパスと記録のファイルだけを渡した印の下で起こした bash には、置くパスの名前の関数も記録のファイルの名前の関数も無い"
place_self_call_stopper /dev/full "$self_calls/full/record" 2>/dev/null
report '終了コード 1' "終了コード $?" "U26 place_self_call_stopper は、印を書けない置くパスを名前を渡さずに渡すと 1 を返す"
place_program "$self_calls/bin/unexporting" <<'SH' || exit 1
export -n BASH_ENV
[ "$1" -lt 50 ] || exit 98
exec "$0" "$(($1 + 1))"
SH
place_program "$self_calls/bin/undeclaring" <<'SH' || exit 1
declare +x BASH_ENV
[ "$1" -lt 50 ] || exit 98
exec "$0" "$(($1 + 1))"
SH
place_program "$self_calls/bin/unexporting-in-function" <<'SH' || exit 1
starting_unexported() {
  export -n BASH_ENV
  exec "$0" "$(($1 + 1))"
}
[ "$1" -lt 50 ] || exit 98
starting_unexported "$1"
SH
place_program "$self_calls/bin/unexporting-in-subshell" <<'SH' || exit 1
[ "$1" -lt 50 ] || exit 98
(
  export -n BASH_ENV
  exec "$0" "$(($1 + 1))"
)
SH
place_program "$self_calls/bin/unexporting-without-exec" <<'SH' || exit 1
export -n BASH_ENV
[ "$1" -lt 50 ] || exit 98
"$0" "$(($1 + 1))"
SH
place_program "$self_calls/bin/unexporting-in-command-substitution" <<'SH' || exit 1
[ "$1" -lt 50 ] || exit 98
called="$(
  export -n BASH_ENV
  exec "$0" "$(($1 + 1))"
)"
SH
report '終了コード 97・記録 unexporting' "$(self_call_answer_of "$self_calls/unexporting" "$self_calls/bin/unexporting" 0)" \
  "U27 place_self_call_stopper の印の下で、自分を起こす前に BASH_ENV に export -n を掛けるスクリプトも 97 で終わる"
report '終了コード 97・記録 undeclaring' "$(self_call_answer_of "$self_calls/undeclaring" "$self_calls/bin/undeclaring" 0)" \
  "U28 place_self_call_stopper の印の下で、自分を起こす前に BASH_ENV に declare +x を掛けるスクリプトも 97 で終わる"
report '終了コード 97・記録 unexporting-in-function' \
  "$(self_call_answer_of "$self_calls/unexporting-in-function" "$self_calls/bin/unexporting-in-function" 0)" \
  "U29 place_self_call_stopper の印の下で、関数の中で BASH_ENV に export -n を掛けてから自分を起こすスクリプトも 97 で終わる"
report '終了コード 97・記録 unexporting-in-subshell' \
  "$(self_call_answer_of "$self_calls/unexporting-in-subshell" "$self_calls/bin/unexporting-in-subshell" 0)" \
  "U30 place_self_call_stopper の印の下で、サブシェルの中で BASH_ENV に export -n を掛けてから自分を起こすスクリプトも 97 で終わる"
report '終了コード 97・記録 unexporting-without-exec' \
  "$(self_call_answer_of "$self_calls/unexporting-without-exec" "$self_calls/bin/unexporting-without-exec" 0)" \
  "U31 place_self_call_stopper の印の下で、BASH_ENV に export -n を掛けた後に exec を使わずに自分を起こすスクリプトも 97 で終わる"
report '終了コード 97・記録 unexporting-in-command-substitution' \
  "$(self_call_answer_of "$self_calls/unexporting-in-command-substitution" "$self_calls/bin/unexporting-in-command-substitution" 0)" \
  "U32 place_self_call_stopper の印の下で、コマンド置換の中で BASH_ENV に export -n を掛けてから自分を起こすスクリプトも 97 で終わる"
place_self_call_stopper "$self_calls/quiet/stopper" "$self_calls/quiet/record" || exit 1
quiet_errors="$(run_with_self_call_stopper "$self_calls/quiet/stopper" bash -c 'f() { :; }; f; ( : ); echo "$(:)"' </dev/null 2>&1 >/dev/null)"
report '終了コード 0・標準エラー ' "終了コード $?・標準エラー $quiet_errors" \
  "U33 place_self_call_stopper の印の下で起こした bash は、関数・サブシェル・コマンド置換を走らせても、標準エラーに何も出さずに 0 で終わる"


# 渡したディレクトリごとの *.sh を同じ根からのパスへ写す

mkdir -p "$work/dirs/src/a" "$work/dirs/src/b/c" || exit 1
printf 1 >"$work/dirs/src/a/one.sh" || exit 1
printf 2 >"$work/dirs/src/a/two.sh" || exit 1
printf 3 >"$work/dirs/src/b/c/three.sh" || exit 1
place_script_dir_copies "$work/dirs/src" "$work/dirs/both" a b/c
report '終了コード 0・通常のファイル:1・通常のファイル:2・通常のファイル:3' \
  "終了コード $?・$(entry_of "$work/dirs/both/a/one.sh")・$(entry_of "$work/dirs/both/a/two.sh")・$(entry_of "$work/dirs/both/b/c/three.sh")" \
  "Q1 place_script_dir_copies は、渡したディレクトリのすべての .sh を、元の根からと同じパスへ写して 0 で終わる"
missing_dir_error="$(place_script_dir_copies "$work/dirs/src" "$work/dirs/missing" gone b/c 2>&1)"
report '終了コード 1・/dirs/src/gone はディレクトリではありません・無い' \
  "終了コード $?・${missing_dir_error#"$work"}・$(entry_of "$work/dirs/missing/b/c")" \
  "Q2 place_script_dir_copies は、元の根の下に無いディレクトリがあれば、後ろに写せるディレクトリがあっても写さずにやめて、そのパスを標準エラーに出して 1 を返す"
no_dirs_error="$(place_script_dir_copies "$work/dirs/src" "$work/dirs/none" 2>&1 >/dev/null)"
report '終了コード 2・place_script_dir_copies: 写すディレクトリを 1 つ以上渡してください・無い' \
  "終了コード $?・$no_dirs_error・$(entry_of "$work/dirs/none")" \
  "Q3 place_script_dir_copies は、ディレクトリを 1 つも渡さなければ、そのことを標準エラーに出し、何も写さずに 2 を返す"


# 書けるファイルの大きさを限る

# 上限 2 で走らせた bash に、渡したバイト数のファイルを書かせた終了コードを出す。
#
# $1 バイト数
limited_write_status_of() {
  run_with_file_size_limit 2 bash -c 'printf "%$1s" "" >"$2"' _ "$1" "$work/limited" 2>/dev/null
  echo "$?"
}

report '2048 バイト 0・2049 バイト 1' \
  "2048 バイト $(limited_write_status_of 2048)・2049 バイト $(limited_write_status_of 2049)" \
  "FS1 run_with_file_size_limit は、上限を 1024 バイト単位で読み、上限ちょうどのファイルは書かせ、1 バイト超えるファイルは書かせない"
rejected_limit_output="$(run_with_file_size_limit 数でない echo 走った 2>/dev/null)"
report '終了コード 1・' "終了コード $?・$rejected_limit_output" \
  "FS2 run_with_file_size_limit は、上限を掛けられなければ、コマンドを走らせずに 1 で終わる"


# CPU 時間の上限を掛ける

limited_cpu_seconds=7
cpu_limited_stdout="$(run_within_cpu_seconds "$limited_cpu_seconds" \
  bash -c 'echo "$(ulimit -t):$(ulimit -Ht)"; echo 標準エラーへ >&2; exit 5' 2>"$work/cpu-limited-stderr")"
report "終了コード 5・標準出力 $limited_cpu_seconds:$limited_cpu_seconds・標準エラー 標準エラーへ" \
  "終了コード $?・標準出力 $cpu_limited_stdout・標準エラー $(cat "$work/cpu-limited-stderr")" \
  "CT1 run_within_cpu_seconds は、渡した値をソフトとハードの上限に掛けたコマンドを走らせ、その標準出力・標準エラー・終了コードをそのまま返す"
cpu_unlimited_stdout="$(run_within_cpu_seconds 数でない echo 走った 2>"$work/cpu-unlimited-stderr")"
report '終了コード 3・標準出力 ・理由 CPU 時間の上限(数でない 秒)を掛けられない' \
  "終了コード $?・標準出力 $cpu_unlimited_stdout・理由 $(tail -n 1 "$work/cpu-unlimited-stderr")" \
  "CT2 run_within_cpu_seconds は、上限を掛けられなければ、コマンドを走らせずに理由の行を標準エラーの最後に出して 3 で終わる"
report "$(ulimit -t)" "$(run_within_cpu_seconds "$limited_cpu_seconds" true; ulimit -t)" \
  "CT3 run_within_cpu_seconds は、呼んだ側のシェルの CPU 時間の上限を変えない"


# 2 つのファイルの違いを関数の行と並べる

mkdir -p "$work/function-lines" || exit 1
printf '%s\n' 'one() {' '  a' '}' 'two() {' '  b' '  c' '}' >"$work/function-lines/functions" || exit 1
printf '%s\n' 'one() {' '  A' '}' 'two() {' '  b' '}' >"$work/function-lines/changed-functions" || exit 1
printf '%s\n' 'key="rest"' '  k' >"$work/function-lines/key" || exit 1
printf '%s\n' 'key="rest"' '  K' >"$work/function-lines/changed-key" || exit 1
printf '%s\n' a b 'f() {' c >"$work/function-lines/later-function" || exit 1
printf '%s\n' a B 'f() {' c >"$work/function-lines/changed-later-function" || exit 1
printf '%s\n' 'a_function_name_that_is_longer_than_forty_bytes() {' '  a' '}' >"$work/function-lines/long-function" || exit 1
printf '%s\n' 'a_function_name_that_is_longer_than_forty_bytes() {' '}' >"$work/function-lines/changed-long-function" || exit 1
function_line='^[a-z]*[(][)] [{]$'

report 'one() {,-  a,+  A,two() {,-  c' \
  "$(function_line_differences_of "$function_line" "$work/function-lines/functions" "$work/function-lines/changed-functions")" \
  "FD1 function_line_differences_of は、違いのまとまりごとに、その前で最も近い関数の行と、消えた行・足された行を , でつないだ 1 行を出す"
report 'key=,-  k,+  K' \
  "$(function_line_differences_of '^key=' "$work/function-lines/key" "$work/function-lines/changed-key")" \
  "FD2 function_line_differences_of は、関数の行のうち、正規表現に当たった部分だけを出す"
report '-b,+B' \
  "$(function_line_differences_of "$function_line" "$work/function-lines/later-function" "$work/function-lines/changed-later-function")" \
  "FD3 function_line_differences_of は、まとまりの前に関数の行が無ければ、後ろに関数の行があっても、消えた行と足された行だけを出す"
report 無し "$(function_line_differences_of "$function_line" "$work/function-lines/functions" "$work/function-lines/functions")" \
  "FD4 function_line_differences_of は、違いが無ければ 無し を出す"
uncomparable_output="$(function_line_differences_of "$function_line" "$work/function-lines/functions" "$work/function-lines/absent" 2>"$work/function-lines/uncomparable-stderr")"
report '比べられない・標準エラー ' "$uncomparable_output・標準エラー $(cat "$work/function-lines/uncomparable-stderr")" \
  "FD5 function_line_differences_of は、照らすファイルが無ければ、標準エラーに何も出さずに 比べられない を出す"
fd6_label='FD6 function_line_differences_of は、diff が 40 バイトで切った関数の行に正規表現が当たらなければ、照らせない(<見出し>) を出す'
truncated_heading="$(LC_ALL=C diff -U0 -F '^a' -- "$work/function-lines/long-function" "$work/function-lines/changed-long-function" 2>/dev/null |
  LC_ALL=C sed -n 's/^@@ [^@]* @@ //p')"
if [ "$truncated_heading" = a_function_name_that_is_longer_than_fort ]; then
  report '照らせない(a_function_name_that_is_longer_than_fort),-  a' \
    "$(function_line_differences_of '^[a-z_]*[(][)] [{]$' "$work/function-lines/long-function" "$work/function-lines/changed-long-function")" \
    "$fd6_label"
else
  report_skipped_cases 'diff が見出しに関数の行の先頭 40 バイトだけを出す、が成り立たない' "$fd6_label"
fi

exit "$cases_failed"
