# shellcheck shell=bash
#
# Rust のソースを 1 行ずつ字句に分け、ファイルごとの字句の列に溜める awk `rust_tokens_awk` と、溜めた字句の列をファイルごとに
# 照らす検査の骨組みの awk `rust_token_check_awk`(下の「照らす骨組み」)。
#
# 使える関数
# - `lex_line(line)`: ファイルの 1 行 line を字句に分け、字句の列の後ろへ足す。行をまたぐ文字列・raw 文字列・ブロック
#   コメントは、開いたまま次の `lex_line` へ持ち越す。1 行目は先頭の BOM を 1 つ外して読む。1 行目が `#!` で始まれば、shebang か
#   内側の属性かを後ろの字句で決める(下の読み方)。shebang と決めたら `report_unreadable` を行 1 で呼び、`#!` を字句にしない
# - `finish_lexing()`: ファイルの最後の行を `lex_line` へ渡した後に呼ぶ。1 行目の `#!` の後ろに空白と通常のコメントしか無いまま
#   終わったなら、shebang と決めて `report_unreadable` を行 1 で呼ぶ
# - `reset_lexing()`: 字句の列と `outer_doc_line`・`doc_count`・`doc_is_inner`・`doc_start_line` を空にし、持ち越していた
#   文字列・raw 文字列・ブロックコメントを閉じた状態に戻し、shebang かを決める待ちを下ろす
# - `has_unclosed_string_or_comment()`: 文字列・raw 文字列・ブロックコメントのどれかが開いたままか
# - `is_opener(t)` / `is_closer(t)`: 字句 t が開き括弧(`(` / `[` / `{`)か / 閉じ括弧(`)` / `]` / `}`)か
# - `is_callable_name(k)`: 字句の列の k の字句が、呼べる名前(識別子のうち `rust-lexical.sh` の `rust_keyword` に無い語。`Self`
#   と生の識別子を含む。直前の字句が `$` の識別子(マクロのメタ変数 `$type`・`$fn`)は、キーワードの綴りでも呼べる名前と読む)
#   か。一覧から漏れたキーワードも呼べる名前と読む(どちらへ倒れるかは `rust-lexical.sh` の冒頭の使う側の一覧の項)
# - `is_opener_after_bang(k)`: 字句の列の k の字句が、直前が `!` の開き括弧か(`m!(…)`・`m::let! { … }` と、never 型の
#   `-> ! { … }`・`if !(…)` の括弧も当たる)。k が `ntok` より後ろなら当たらない(列の外の要素を関数の引数に渡さない。gawk 5.2 は
#   参照だけで作った要素を引数に渡すと内部エラーで止まる)
# - `opens_macro_call(k)`: 字句の列の k の字句が、マクロの呼び出しの開き括弧か。`is_opener_after_bang` に当たり、`!` の前が
#   `is_callable_name` の字句のときに当たる(`m!(…)`・`m::ret! { … }`。never 型の `-> ! { … }` と `if !(…)` の括弧と、
#   `m::let! { … }` は当たらない)
#
# 結果(字句の列。添字 k は 1 から `ntok` まで、読んだ順)
# - `ntok`: 字句の数
# - `tok[k]`: 字句の綴り。種類 S の字句のうち文字列の綴りは、内部の関数 `string_spelling_of` が接頭辞から決める。接頭辞の
#   無いもの・r は `STR`(`"…"`・`r"…"`・`r#"…"#`)、b で始まるもの(b・br)は `BSTR`(`b"…"`・`br"…"`)、それ以外(c・cr)は
#   `CSTR`(`c"…"`・`cr"…"`)。文字・バイト文字(`'…'`・`b'…'`)は `CHAR`。綴りの `STR`・`BSTR`・`CSTR`・`CHAR` は識別子
#   (`STR`・`BSTR`・`CSTR`・`CHAR`・`r#STR`)やライフタイム(`'STR`・`'BSTR`・`'CSTR`・`'CHAR`)にも出るので、文字列・文字かは
#   種類 S と合わせて見る。接尾辞(下の種類 S)は綴りに出ない
# - `tkind[k]`: 字句の種類(下)
# - `tline[k]`: 字句が始まった行(`FNR`)。1 行目の `#!` の後ろを 2 行目以降まで読んで内側の属性と決めた `#` `!` も 1
# - `tadjoins[k]`: 種類 P の字句 k が、同じ行で直前の字句の終わりにじかに続く(あいだに空白もコメントも無い)なら 1(`..=` の `=` は 1、
#   `.. =` の `=` は表に無い)。それ以外の k(行の頭の字句・行をまたぐ文字列・raw 文字列・ブロックコメントの続きの行の字句と、
#   1 行目の `#!` から内側の属性と決めた `#` `!` を含む)は表に無い
# - `outer_doc_line[k]`: k の字句の直前にある外側の doc コメント(下の読み方)の始まりの行(`FNR`)。後ろに字句が無い外側の
#   doc コメントは k を `ntok + 1` にして入れる。同じ k に外側の doc コメントが 2 つ以上あれば、最後のものの行。外側の doc
#   コメントの無い k は表に無い
# - `doc_count[k]`: k の字句の直前にある doc コメント(外側と内側。下の読み方)の数。後ろに字句が無い doc コメントは k を
#   `ntok + 1` にして数える。doc コメントの無い k は表に無い
# - `doc_is_inner[k, j]`: k の字句の直前の doc コメントのうち、読んだ順で j 番目(j は 1 から `doc_count[k]` まで。1 行に
#   並べたものも読んだ順に数える)が内側の doc コメントなら 1、外側の doc コメントなら 0。同じ k の外側と内側の doc コメントの
#   前後はこれで見る(1 行に `/** a */ /*! b */` と並べたものは、始まりの行では決まらない)
# - `doc_start_line[k, j]`: k の字句の直前の doc コメントのうち、読んだ順で j 番目のものの始まりの行(`FNR`)
#
# 結果(直前に `lex_line` へ渡した行のコメント。添字 c は 1 から `comment_count` まで、読んだ順。`lex_line` を呼ぶたびに作り直す)
# - `comment_count`: その行にあるコメントの数。複数行のブロックコメントは、かかる行のどれでも 1 つに数える。1 行目で shebang と
#   決めたら 0(`#!` の後ろの通常のコメントも数えない)。2 行目以降か、ファイルの終わり(`finish_lexing()`)で決めたときの 1 行目の
#   数は、下の読み方のずれ (a)
# - `comment_is_doc[c]`: 外側か内側の doc コメント(下の読み方)なら 1、通常のコメントなら 0。ブロックコメントの続きの行も、開きの
#   綴りで決めた値
# - `comment_text[c]`: doc コメントの中身のうち、その行にある部分(開きの 3 字の後ろか行頭から、閉じの `*/` まで(`*/` を
#   含む)か行末まで。rustc が空白とみなす字は空白 1 つ)。通常のコメントの中身は約束しない
#
# 字句の種類
# - I: 識別子とキーワード。生の識別子 `r#<語>` は `rust-lexical.sh` の `raw_ident_token` で読んだ綴り
# - P: 記号。`::`・`->`・`&&`・`||` は 2 字で 1 字句、それ以外は 1 字で 1 字句(`& &` と離した 2 つの `&` は 2 字句)
# - S: 文字列・raw 文字列・バイト文字列・C 文字列・文字・バイト文字。閉じの直後に数字でない識別子の字が続けば、そこから続く
#   識別子の字(接尾辞)までを同じ字句と読む(`"a"r"b"` は `"a"r` と `"b"`、`"a"r#if` は `"a"r` と `#` と `if`、`"a"1` は
#   `"a"` と `1`)
# - N: 数字で始まり、識別子の字が続く並び。数のリテラルは小数点と指数部の符号で分かれる(`1e-3` は N `1e`・P `-`・
#   N `3`、`0.25` は N `0`・P `.`・N `25`)
# - L: ライフタイム(ループのラベルを含む)。綴りは `'` を除いた名前。生のライフタイム `'r#<語>` は、生の識別子と同じく
#   `raw_ident_token` で読んだ綴り(`'r#if` は `r#if`、`'r#a` は `a`)。`'r#` の後ろが識別子の字でなければ、`'r` までを L と読む
#
# 読み方(字句の切り方): rustc が空白とみなす字を空白 1 つに置き換え、空白を字句の区切りにして読む。`//` から行末までと
# 入れ子の `/* */` は読み飛ばす。読み飛ばすもののうち外側の doc コメントは字句にせず、位置と行だけを `outer_doc_line` に
# 入れる。外側の doc コメントは、`//` の後ろが `/` でその次が `/` でないもの(行末の `///` を含み、`////` は含まない)と、
# `/*` の後ろが `*` でその次が `*` でも `/` でもないもの(行末の `/**` と閉じないものを含み、`/**/`・`/***/` は含まない)。
# ブロックコメントの中の `/**` は数えない。内側の doc コメントは外側の doc コメントとしては数えず、これも字句にしない。内側の
# doc コメントは、`//` の後ろが `!` のもの(`//!!` を含む)と、`/*` の後ろが `!` のもの(`/*!*/` を含む)。ブロックコメントの
# 中の `/*!` は数えない。外側と内側の doc コメントは、どちらも同じ位置の読んだ順の並び(上の結果の `doc_count`・`doc_is_inner`・
# `doc_start_line`)に入れる(外側の doc コメントは `outer_doc_line` にも入れる)。文字にもライフタイムにも読めない `'` は読めない形として、
# その行の残りを読まない。
# 1 行目(`FNR` が 1)は、空白を置き換えた後に先頭の BOM を 1 つ外して(`rust-lexical.sh` の `without_bom`)読む。その行が `#!` で
# 始まれば、rustc と同じく、後ろの空白と通常のコメント(doc コメントでないもの。行をまたいでよい)を飛ばした次で決める。次が `[`
# なら内側の属性と読み、`#` `!` を 1 行目の字句として出す。`[` でない字句か doc コメントが来るか、そのままファイルが終われば
# shebang と読み、読めない形として行 1 で報告し、`#!` を字句にしない。1 行目で決めたら、その行の残りを字句に分けない。2 行目
# 以降で決めたら、決めた字句から読み続ける(rustc が捨てるのは 1 行目だけ)。rustc とのずれは 2 つで、どちらも shebang を
# 読めない形として出すので、落とす側へ倒れる。
# - (a) 1 行目の `#!` の後ろに通常のコメントがあり、shebang と決めたのが 2 行目以降か、ファイルの終わり(`finish_lexing()`)なら、
#   1 行目の `comment_count` はそのコメントを数えたまま(1 行目を渡し終えた時点では決まっていない)
# - (b) 1 行目の `#!` の後ろで開いた通常のブロックコメントは、shebang と決めた後も閉じるまでコメントとして読む(rustc は 1 行目を
#   捨て、2 行目からコードとして読み直す)。閉じないなら閉じない文字列かコメントも出し、後ろの行の違反は shebang の行を消すまで
#   出ない
#
# 使う側との約束
# - `rust-lexical.sh` の `rust_lexical_awk` を、この awk の前に連結する。この awk はその `is_ident_char`・`ident_end`・
#   `opens_raw_ident`・`raw_ident_token`・`without_bom` を呼び、`rust_keyword` を読む
# - 関数 `report_unreadable(ln, form)` を定義する。
#   この awk は読めない形を見つけると、その行 ln と形の名前 form(上の読み方の読めない `'` なら `文字`、1 行目の shebang なら
#   `shebang`)を渡して呼ぶ
# - awk を `RUST_TOKENS_WHITESPACE="$rustc_whitespace_pattern"`(`rust-lexical.sh`)と `LC_ALL=C` を付けて走らせる
#   (式を `-v` で渡すと awk がエスケープを読み替える)
# - ファイルの 1 行目を `lex_line` へ渡す前に `reset_lexing()` を呼ぶ
# - 照らすファイルの行を、その行を読んでいる主規則の中で順に `lex_line` へ渡す(`tline` と読めない形の行は `FNR`。ただし
#   shebang の読めない形は後ろの行で決めても行 1 で、`tline` の例外は上の結果の `tline`)
# - ファイルの最後の行を `lex_line` へ渡した後、次のファイルの `reset_lexing()` の前に `finish_lexing()` を呼ぶ
# - `rust_token_check_awk` を連結するなら、`report_unreadable` の定義・`reset_lexing()` の呼び出し・主規則で `lex_line` へ渡す
#   こと・`finish_lexing()` の呼び出しの 4 つはそれが受け持つ(使う側は `report_unreadable` を定義しない)
#
# 大域の名前
# - 使う側が読むだけにするもの: `ntok` `tok` `tkind` `tline` `outer_doc_line` `doc_count` `doc_is_inner` `doc_start_line`
#   `comment_count` `comment_is_doc` `comment_text`
# - 使う側が使わないもの(読む途中の状態): `lex_in_string` `lex_in_raw` `lex_block_depth` `lex_block_is_doc` `lex_raw_closer`
#   `lex_whitespace_pattern` `lex_in_shebang_wait`
# - 使う側が定義しない関数名: 上の「使える関数」と、内部の関数 `emit` `string_end` `string_token_end` `raw_closer_of`
#   `raw_end` `block_comment_end` `block_comment_token_end` `escaped_char_end` `quoted_word_end` `quote_end` `hashes_end`
#   `opens_raw_string` `string_spelling_of` `raw_string_end` `raw_ident_end` `opens_prefixed_string` `opens_byte_char`
#   `word_end` `token_end` `resume_at` `opens_outer_line_doc` `opens_outer_block_doc` `mark_outer_doc` `opens_inner_doc`
#   `mark_inner_doc` `append_doc` `line_comment_token_end` `remember_comment` `block_comment_line_end`
#   `suffix_end` `closed_char_end` `keeps_shebang_wait` `emit_on_first_line` `shebang_wait_end`
#
# 照らす骨組み `rust_token_check_awk`
# - 主規則: 照らすファイル(`is_checked_file` が真のファイル)の行を順に `lex_line` へ渡し、次のファイルの 1 行目を読む前と
#   最後に、読み終えたファイルで `finish_lexing()` を呼び、文字列・raw 文字列・ブロックコメントが開いたままなら「閉じない
#   文字列かコメント」(行はそのファイルの最後の行)を報告し、`pair_brackets()` と `pair_angles()` を呼んでから `check_tokens()`
#   を呼ぶ。照らさないファイルの行は読まない。どのファイルも、1 行目を読む前に `unreadable_reported` を戻す
# - `report(ln, message)`: 違反の行 `<path>:<ln>: <message>` を 1 行出す
# - `report_unreadable(ln, form)`: `<path>:<ln>: 読めない形(<form>)` を出し、`unreadable_reported` を立てる
# - `unreadable_reported`: 読んでいるファイルで `report_unreadable` を呼んだか(字句分け・`pair_brackets`・使う側のどれが
#   呼んだものも数える)
# - `pair_brackets()`: 字句の列から括弧の対の表 `bracket_partner`(開き括弧の位置 k → 対の閉じ括弧の位置)を作り直す。どの
#   閉じ括弧も、一番内側の開き括弧を閉じたと読む(括弧の種類の食い違いを見ない)。対の無い閉じ括弧はその行で「余分な
#   閉じ括弧」を、閉じない開き括弧が残れば、そのうち一番外側のものの行で「閉じない括弧」を 1 回だけ報告する。対の無い
#   括弧は表に入らない
# - `group_end(k)`: 字句の列の k の開き括弧の、対の閉じ括弧の位置(`pair_brackets` の表を引く)。k の開き括弧に対が無い
#   (閉じない括弧)か、k の字句が開き括弧でなければ `ntok + 1`。何も報告しない
# - `pair_angles()`: 字句の列から `<` の対の表 `angle_partner`(`<` の位置 k → 対の `>` の位置)を作り直す。`<` と `>` は
#   同じ括弧の段(括弧の中は 1 つ深い段。括弧の段は `pair_brackets` と同じに数える)のものだけを対にし、どの `>` も、その段で
#   対の無い一番近い前の `<` を閉じたと読む(その段に対の無い `<` が無い `>` は何とも対にしない)。対の `>` より先に、その段を
#   閉じる閉じ括弧(`<` を囲む括弧の閉じか、余分な閉じ括弧)・その段の `;`・その段の対の無い開き括弧・字句の終わりのどれかが
#   来る `<` は表に入らない。何も報告しない
# - `angle_end(k)`: 字句の列の k の `<` の、対の `>` の位置(`pair_angles` の表を引く)。k の `<` に対の `>` が無いか、k の
#   字句が `<` でなければ `ntok + 1`。何も報告しない
#
# `rust_token_check_awk` と使う側の約束
# - `test-file-path.sh` の `test_file_path_awk`(この awk はその `relative_path_of` を呼ぶ)と `rust_tokens_awk` をこの awk の
#   前に、使う側の awk を後ろに連結する(`$test_file_path_awk…$rust_tokens_awk$rust_token_check_awk$violations_awk`)
# - 関数 `is_checked_file(path)`(根からのパス path(`crates/…`)のファイルを照らすか)と `check_tokens()`(読み終えた
#   ファイルの字句の列を照らして報告する)を定義する。mawk は呼ぶ関数が 1 つでも定義されていないプログラムを読まない。
#   `pair-brackets-check.sh` を通して連結する使う側がどちらを定義するかは、その冒頭の「使う側との約束」
# - 関数 `report` `report_unreadable` `pair_brackets` `group_end` `pair_angles` `angle_end` `begin_file` `end_file` を定義しない
# - `pair_brackets` と `pair_angles` を呼ばない(主規則が `check_tokens()` の前に呼ぶ。`pair_brackets` をもう一度呼ぶと、読めない
#   括弧を 2 度報告する)
# - 主規則(パターンと動作の組。`BEGIN` を除く)を持たない
# - 大域の名前のうち、`path`(照らしているファイルの根からのパス)は読むだけにし、`unreadable_reported` は直接代入しない
#   (`report_unreadable` を通してだけ立つ)。`in_scope` と `last_line` と `bracket_partner`(`pair_brackets` の表。対は
#   `group_end` で引く)と `angle_partner`(`pair_angles` の表。対は `angle_end` で引く)は使わない
#
# 使う側(source し、上の約束のとおりに連結して渡す。項に断りの無いものは `rust_token_check_awk` も連結する)
# - comment-style.sh: `rust_token_check_awk` を連結せず、`report_unreadable` の定義・`reset_lexing()` と `finish_lexing()` の
#   呼び出し・主規則を自分で持つ。字句の列は読まず、1 行ごとに `comment_is_doc` と `comment_text` を読む
# - driver-public-api.sh: 照らすファイルの字句の列から公開 API を読む。字句 `&` / `|` / `&&` / `||` を名前とも区切りとも
#   照らさず、型・式・パターンを読む関数も `&&` を `&` 2 つと、`||` を `|` 2 つと同じに読むので、`&&` / `||` を 2 字句に分けても、
#   出す項目と行は変わらない(変わるのは、項目でない字句として出す字句の綴りと数だけ)。`group_end` で開き括弧から対の閉じ括弧までを、
#   `angle_end` で `<` から対の `>` までを飛ばす(項目の並びの外と項目の見出しの中の doc コメント・属性を探す走査では、型の文脈の
#   `<` から対の `>` までを入れ物(型引数の並び・型の引数の並び)と読むのと、式の区間で型の引数を始められる位置に読んだ `<` から
#   対の `>` までの `,` では式の区間を抜けないと決めるのと、ブロックの中の項目の見出しの終わりを探すときに `<…>` を飛ばすのに使い、
#   対の `>` が無い `<` はどれにも読まない)。`opens_macro_call` は、照らす
#   範囲の終わりを探す走査(当たる括弧は終わりの字句でも飛ばす)と、`impl` / `dyn` の後ろのパスの直後(当たれば `impl` / `dyn` を
#   照らさない)と、項目の並びの外と項目の見出しの中の内側の属性・内側の doc コメントを探す走査(driver-public-api.sh の
#   `opens_macro_body` を通し、当たる括弧の中を読まない。その走査でブロックの中の項目の見出しの終わりを探すときは、当たる括弧を
#   `{` でも見出しの終わりと読まずに飛ばす)でだけ使う。照らす範囲で、後ろに `!` を挟んで `is_opener_after_bang` に
#   当たる括弧が続くパスは、名前として照らさず型の位置のマクロと出す。型・式・パターンを読む関数は、`group_end`・`angle_end` で
#   括弧・型引数・限定パス・`for<…>` を、読んでいる場では対の閉じまで飛ばして待ち行列に積み、見出しを読み終えた後で種類ごとに
#   中を読む(driver-public-api.sh の `defer_group`・`deferred_groups_have_extra`。fn の本体は、doc コメント・属性を探す走査が
#   その `{` に来たところで同じ待ち行列に積んで読み(`read_fn_body`)、const・static の初期化式は `=` に来たところで式として読む(`read_initializer`))。`is_opener_after_bang` で型・式・パターンの位置の
#   マクロを見分け、`tadjoins` で `..` の後ろの `=` が `..=` の綴りか(`.. =` と離れていないか)と、`=` の後ろの `>` が `=>` の
#   綴りか(`opens_fat_arrow_at`)と、const 引数の数の後ろの `.` が数にじかに続く小数点か(`continues_number_at`)を見分ける。
#   冒頭の違反の行の前後の字句の決まりでも、`tadjoins` で `..`・`..=` の綴り(`ends_range_operator_at`。`.` の後ろの `.` も)を見分け、
#   if の本体を探す走査(`if_condition_end_of`)でも `=>` の綴り(`opens_fat_arrow_at`)を見分ける。
#   `unreadable_reported` で読めない形(終わらない項目)を出すかを決める(決まりは
#   driver-public-api.sh の冒頭の違反の行の「終わらない項目」)。`outer_doc_line` で、項目の並びの終わりの位置・属性の前と
#   後ろに外側の doc コメントがあるか(並びの終わりの位置なら、その行も)と、項目の並びの外と項目の見出しの中(キーワードより
#   後ろ)の位置に外側の doc コメントがあるか(同じ位置の内側の属性を `{` の先頭の区間より後ろと読む)を見る。`doc_count`・
#   `doc_is_inner`・`doc_start_line` で、項目の前・属性の前と後ろ・属性を飛ばした後ろの最初の字句の次から項目のキーワードの
#   位置まで(`pub(…)` の括弧の中を含む)・項目の並びの終わりの位置と、項目の並びの外と項目の見出しの中(キーワードより後ろ)の
#   位置の doc コメントを読んだ順に、外側か内側かの同じ種類が続くまとまりに分けて見て、外側の doc コメントで項目の並びの先頭の
#   区間と内側の属性・内側の doc コメントの並びを切り、出すまとまりの最後のものの始まりの行を出す(項目の可視性の括弧の中と、
#   項目の並びにじかに並ぶ項目の見出しの中・可視性の直後・可視性の括弧の中では、外側の doc コメントのまとまりと、同じ位置で
#   それに続く外側の属性を 1 つのまとまりにして、その最後のものの行を出す。見出しの中・可視性の直後・可視性の括弧の中のまとまりは、
#   並びを切ったうえで出し、そこから新しい並びを始める。入れ物の中では、入れ物の決まりで出さない位置の外側の属性をまとまりに入れず、
#   入れ物の中のまとまりも並びを切ったうえで出す。閉じ括弧の直前のまとまりは、入れ物の決まりによらず出す)。属性の中の括弧の外の
#   位置の doc コメントは、外側か内側かによらず 1 つの並びに入れ、内側のものを含むかを見て、並びの最後のものの始まりの行を出す
#   (driver-public-api.sh の冒頭の違反の行の属性の中の決まり)。extern のブロックと extern の修飾子(`extern "C" fn`)を読むときは、
#   `extern` の後ろの字句のうち ABI の文字列(driver-public-api.sh の `is_abi_string`)だけを飛ばす。`is_callable_name` は、
#   ブロックの中の union の名前の位置の字句がキーワードでないか(キーワードなら union を項目と読まない)と、前後の字句の決まりで
#   `!` の直前の字句が呼べる名前か(マクロの呼び出しの `!` の直後の外側の doc コメント・外側の属性を出す)を見るのに使う。種類 L の字句の
#   綴りで、キーワードの名前のライフタイムを見る(生のライフタイムは綴りが `r#…` のままなので当たらない)
# - pair-brackets-check.sh: `show_pair_brackets_check_violations` で、`rust_token_check_awk` の後ろに `is_checked_file` と、
#   その関数を呼ぶ検査が渡した awk を連結する。字句の列を読むのは渡した awk で、検査ごとに次のとおり
#   - chained-conditions.sh: 照らすファイルの字句の列で、論理演算子 `&&` / `||` がつなぐ条件を数える。`group_end` で、
#     中を別の式に数える括弧の閉じを決める。直前が `is_callable_name` の字句の `(` と、`opens_macro_call` に当たる `(` を
#     呼び出しの括弧と読み、中を別の式に数える
#   - nested-value-if.sh: 照らすファイルの字句の列で、値として使う if の範囲と、その中の if と、戻り値の型を書いた関数の本体を
#     読む。`group_end` で開き括弧から対の閉じ括弧までを、`angle_end` で `<` から対の `>` までを飛ばす。開き括弧と閉じ括弧を
#     `is_opener` / `is_closer` で見分ける。`opens_macro_call` に当たる括弧は対の閉じまで飛ばし、戻り値の型を書いた関数の
#     本体の開きと読まない。`->` が 1 字句で、`<` と `>` が 1 字ずつの字句(`>>`・`<<` にまとめない)であることに頼る
#     (`->` を 2 字句に分けると引数の `)` の直後の `->` を見つけられず、`>>` を 1 字句にまとめると `-> Vec<Vec<u8>>` の、`<<` を
#     1 字句にまとめると `-> Box<<T as X>::Y>` の `<` と `>` が釣り合わず、どちらも戻り値の型を書いた関数の本体の末尾の if を
#     見逃す)
#
# Why(字句分けを使う側で使い回す): 字句をどう切るかを直す先は、言語仕様(Rust の字句の規則)の 1 つしかない。読めない形は
# `report_unreadable` で使う側へ返すので、読めなかったときに見逃しと誤検知のどちらへ倒れるかは使う側が決める。
# Why(`rust-lexical.sh` の `rust_lexical_awk` に入れず、別の lib にする): `rust_lexical_awk` を連結したうえで自前の関数
# `emit` を定義する使う側があり(`rust-lexical.sh` の使う側の一覧)、awk は同じ名前の関数を 2 度定義したプログラムを読まない。
# Why(`rust_tokens_awk` に `rust_lexical_awk` を含めない): `rust-lexical.sh` の使う側には、`rust_lexical_awk` だけを連結する
# ものと `rustc_whitespace_pattern` だけを使うものがある(`rust-lexical.sh` の使う側の一覧)。`rust_tokens_awk` が
# `rust_lexical_awk` を抱えると、どの使う側が何を連結するのかが暗黙になり、両方を連結した使う側は関数の二重定義で読めなくなる。
# Why(`is_opener` / `is_closer` をここに置く): 字句の列で括弧の対応を見るのは、字句の列を読む使う側のどれにも要る。
# 使う側ごとに写すと、括弧の字句を直す先が使う側の数だけできる。
# Why(外側の doc コメントを字句にせず、位置だけを別の表 `outer_doc_line` で渡す): 使う側は字句の列を隣の字句で読み、rustc は
# フィールド・バリアントの前にも外側の doc コメントを受け付け、型引数・match の腕・let 文・式の文の前のものも警告(unused doc
# comment)を出すだけで受け付ける。字句にすると、どの使う側にも、それらの位置の doc コメントを飛ばす分岐が要る。
# Why(ファイルごとに字句の列を溜めて照らす骨組みと括弧の対の表を `rust_token_check_awk` に置く):
# 骨組みを連結する使う側はどれも、照らすファイルを決めて字句の列を溜め、読み終えたら閉じない文字列かコメントを報告して照らす、の
# 同じ手順を持ち、括弧の対の表と読めない括弧の報告も要る。そのうち、`<` から対の `>` までを飛ばす `angle_end` も要るものは
# 1 つでない(上の一覧の項)。骨組みを連結する使う側ごとに写すと、ファイルの区切りで状態を空にする行と、括弧の対を読む行を
# 直す先がその数だけでき、使う側ごとに読めない括弧の読み方が分かれる。
# Why(`rust_token_check_awk` を `rust_tokens_awk` に入れない): 骨組みは `report_unreadable` を定義するので、入れると
# `rust_tokens_awk` の約束(読めない形をどう報告し、見逃しと誤検知のどちらへ倒れるかは使う側が決める)が崩れる。
# Why(骨組みの awk `rust_token_check_awk` を新しい lib のファイルにしない。検査が共有する外枠を別の lib に置く理由は
# `pair-brackets-check.sh` の冒頭): 骨組みの awk を連結する使う側はすでにこのファイルを source しているので、同じファイルに
# 置けば、骨組みの awk を読み込めないときの経路(exit 2)が使う側ごとに 1 つ増えない。

rust_tokens_awk='
BEGIN {
  lex_whitespace_pattern = ENVIRON["RUST_TOKENS_WHITESPACE"]
}
function emit(t, kind) { ntok++; tok[ntok] = t; tkind[ntok] = kind; tline[ntok] = FNR }
function append_doc(is_inner,   j) {
  j = ++doc_count[ntok + 1]
  doc_is_inner[ntok + 1, j] = is_inner
  doc_start_line[ntok + 1, j] = FNR
}
function mark_outer_doc() { outer_doc_line[ntok + 1] = FNR; append_doc(0) }
function mark_inner_doc() { append_doc(1) }
function opens_inner_doc(line, i) { return substr(line, i + 2, 1) == "!" }
function opens_outer_line_doc(line, i) { return substr(line, i + 2, 1) == "/" && substr(line, i + 3, 1) != "/" }
function opens_outer_block_doc(line, i,   c) {
  if (substr(line, i + 2, 1) != "*") return 0
  c = substr(line, i + 3, 1)
  return c != "*" && c != "/"
}
function remember_comment(is_doc, text) {
  comment_count++
  comment_is_doc[comment_count] = is_doc
  comment_text[comment_count] = text
}
function suffix_end(line, i) {
  if (substr(line, i, 1) ~ /[0-9]/) return i
  return ident_end(line, i)
}
function string_end(line, i,   n, c) {
  n = length(line)
  for (; i <= n; i++) {
    c = substr(line, i, 1)
    if (c == "\\") { i++; continue }
    if (c == "\"") return suffix_end(line, i + 1)
  }
  return 0
}
function string_token_end(line, i) {
  i = string_end(line, i)
  if (i) return i
  lex_in_string = 1
  return length(line) + 1
}
function raw_closer_of(hashes,   closer) {
  closer = "\""
  for (; hashes > 0; hashes--) closer = closer "#"
  return closer
}
function raw_end(line, i,   at) {
  at = index(substr(line, i), lex_raw_closer)
  if (!at) return 0
  return suffix_end(line, i + at - 1 + length(lex_raw_closer))
}
function block_comment_end(line, i,   n, two) {
  n = length(line)
  for (; i <= n; i++) {
    two = substr(line, i, 2)
    if (two == "/*") { lex_block_depth++; i++; continue }
    if (two != "*/") continue
    lex_block_depth--
    i++
    if (lex_block_depth == 0) return i + 1
  }
  return 0
}
function line_comment_token_end(line, i,   is_doc) {
  is_doc = 0
  if (opens_outer_line_doc(line, i)) { mark_outer_doc(); is_doc = 1 }
  if (opens_inner_doc(line, i)) { mark_inner_doc(); is_doc = 1 }
  remember_comment(is_doc, substr(line, i + 3))
  return length(line) + 1
}
function block_comment_token_end(line, i) {
  lex_block_is_doc = 0
  if (opens_outer_block_doc(line, i)) { mark_outer_doc(); lex_block_is_doc = 1 }
  if (opens_inner_doc(line, i)) { mark_inner_doc(); lex_block_is_doc = 1 }
  lex_block_depth = 1
  return block_comment_line_end(line, i + 2, i + 3)
}
function block_comment_line_end(line, i, text_at,   next_at) {
  next_at = block_comment_end(line, i)
  if (!next_at) next_at = length(line) + 1
  remember_comment(lex_block_is_doc, substr(line, text_at, next_at - text_at))
  return next_at
}
function closed_char_end(line, i) {
  emit("CHAR", "S")
  return suffix_end(line, i)
}
function escaped_char_end(line, i,   k) {
  k = index(substr(line, i + 3), "\047")
  if (!k) { report_unreadable(FNR, "文字"); return length(line) + 1 }
  return closed_char_end(line, i + 3 + k)
}
function quoted_word_end(line, i,   k, w) {
  k = ident_end(line, i + 1)
  if (substr(line, k, 1) == "\047") return closed_char_end(line, k + 1)
  w = substr(line, i + 1, k - i - 1)
  if (opens_raw_ident(line, w, k)) return raw_ident_end(line, k, "L")
  emit(w, "L")
  return k
}
function quote_end(line, i,   c) {
  c = substr(line, i + 1, 1)
  if (c == "\\") return escaped_char_end(line, i)
  if (is_ident_char(c)) return quoted_word_end(line, i)
  if (substr(line, i + 2, 1) == "\047") return closed_char_end(line, i + 3)
  report_unreadable(FNR, "文字")
  return length(line) + 1
}
function hashes_end(line, j) {
  while (substr(line, j, 1) == "#") j++
  return j
}
function opens_raw_string(line, w, j,   raw_prefix) {
  raw_prefix = w == "r" || w == "br" || w == "cr"
  if (!raw_prefix) return 0
  return substr(line, hashes_end(line, j), 1) == "\""
}
function string_spelling_of(prefix,   str_prefix) {
  str_prefix = prefix == "" || prefix == "r"
  if (str_prefix) return "STR"
  if (substr(prefix, 1, 1) == "b") return "BSTR"
  return "CSTR"
}
function raw_string_end(line, w, j,   h, i) {
  h = hashes_end(line, j)
  lex_raw_closer = raw_closer_of(h - j)
  emit(string_spelling_of(w), "S")
  i = raw_end(line, h + 1)
  if (i) return i
  lex_in_raw = 1
  return length(line) + 1
}
function raw_ident_end(line, j, kind,   k) {
  k = ident_end(line, j + 1)
  emit(raw_ident_token(substr(line, j + 1, k - j - 1)), kind)
  return k
}
function opens_prefixed_string(line, w, j,   string_prefix) {
  string_prefix = w == "b" || w == "c"
  if (!string_prefix) return 0
  return substr(line, j, 1) == "\""
}
function opens_byte_char(line, w, j) {
  if (w != "b") return 0
  return substr(line, j, 1) == "\047"
}
function word_end(line, i,   j, w) {
  j = ident_end(line, i)
  w = substr(line, i, j - i)
  if (opens_raw_string(line, w, j)) return raw_string_end(line, w, j)
  if (opens_raw_ident(line, w, j)) return raw_ident_end(line, j, "I")
  if (opens_prefixed_string(line, w, j)) { emit(string_spelling_of(w), "S"); return string_token_end(line, j + 1) }
  if (opens_byte_char(line, w, j)) return quote_end(line, j)
  emit(w, "I")
  return j
}
function keeps_shebang_wait(line, i,   two) {
  if (substr(line, i, 1) == " ") return 1
  two = substr(line, i, 2)
  if (two == "//") return !opens_outer_line_doc(line, i) && !opens_inner_doc(line, i)
  if (two == "/*") return !opens_outer_block_doc(line, i) && !opens_inner_doc(line, i)
  return 0
}
function emit_on_first_line(t, kind) { emit(t, kind); tline[ntok] = 1 }
function shebang_wait_end(line, i) {
  lex_in_shebang_wait = 0
  if (substr(line, i, 1) == "[") { emit_on_first_line("#", "P"); emit_on_first_line("!", "P"); return i }
  report_unreadable(1, "shebang")
  if (FNR > 1) return i
  comment_count = 0
  return length(line) + 1
}
function token_end(line, i,   c, two, joined_punctuation, j, ends_shebang_wait) {
  ends_shebang_wait = lex_in_shebang_wait && !keeps_shebang_wait(line, i)
  if (ends_shebang_wait) return shebang_wait_end(line, i)
  c = substr(line, i, 1)
  two = substr(line, i, 2)
  if (two == "//") return line_comment_token_end(line, i)
  if (two == "/*") return block_comment_token_end(line, i)
  if (c == "\"") { emit(string_spelling_of(""), "S"); return string_token_end(line, i + 1) }
  if (c == "\047") return quote_end(line, i)
  if (c ~ /[0-9]/) { j = ident_end(line, i); emit(substr(line, i, j - i), "N"); return j }
  if (is_ident_char(c)) return word_end(line, i)
  joined_punctuation = two ~ /^(::|->|&&|[|][|])$/
  if (joined_punctuation) { emit(two, "P"); return i + 2 }
  if (c == " ") return i + 1
  emit(c, "P")
  return i + 1
}
function resume_at(line,   i) {
  if (lex_block_depth > 0) return block_comment_line_end(line, 1, 1)
  if (lex_in_string) { i = string_end(line, 1); if (i) lex_in_string = 0; return i }
  if (lex_in_raw) { i = raw_end(line, 1); if (i) lex_in_raw = 0; return i }
  return 1
}
function lex_line(line,   n, i, opens_shebang_wait, emitted_from, next_at, previous_end, adjoins) {
  comment_count = 0
  gsub(lex_whitespace_pattern, " ", line)
  if (FNR == 1) line = without_bom(line)
  n = length(line)
  i = resume_at(line)
  if (!i) return
  opens_shebang_wait = FNR == 1 && substr(line, 1, 2) == "#!"
  if (opens_shebang_wait) { lex_in_shebang_wait = 1; i = 3 }
  while (i <= n) {
    emitted_from = ntok
    next_at = token_end(line, i)
    if (ntok > emitted_from) {
      adjoins = i == previous_end && tkind[emitted_from + 1] == "P"
      if (adjoins) tadjoins[emitted_from + 1] = 1
      previous_end = next_at
    }
    i = next_at
  }
}
function finish_lexing() { if (lex_in_shebang_wait) report_unreadable(1, "shebang") }
function is_opener(t) { return t == "(" || t == "[" || t == "{" }
function is_closer(t) { return t == ")" || t == "]" || t == "}" }
function is_callable_name(k) {
  if (tkind[k] != "I") return 0
  if (tok[k - 1] == "$") return 1
  return !(tok[k] in rust_keyword)
}
function is_opener_after_bang(k) {
  if (k > ntok) return 0
  if (!is_opener(tok[k])) return 0
  return tok[k - 1] == "!"
}
function opens_macro_call(k) {
  if (!is_opener_after_bang(k)) return 0
  return is_callable_name(k - 2)
}
function reset_lexing() {
  ntok = 0
  split("", tok); split("", tkind); split("", tline); split("", tadjoins); split("", outer_doc_line)
  split("", doc_count); split("", doc_is_inner); split("", doc_start_line)
  lex_in_string = 0; lex_in_raw = 0; lex_block_depth = 0; lex_in_shebang_wait = 0
}
function has_unclosed_string_or_comment() { return lex_in_string || lex_in_raw || lex_block_depth > 0 }
'

rust_token_check_awk='
function report(ln, message) { print path ":" ln ": " message }
function report_unreadable(ln, form) { unreadable_reported = 1; report(ln, "読めない形(" form ")") }
function pair_brackets(   k, depth, open_at) {
  split("", bracket_partner)
  depth = 0
  for (k = 1; k <= ntok; k++) {
    if (is_opener(tok[k])) { depth++; open_at[depth] = k; continue }
    if (!is_closer(tok[k])) continue
    if (depth == 0) { report_unreadable(tline[k], "余分な閉じ括弧"); continue }
    bracket_partner[open_at[depth]] = k
    depth--
  }
  if (depth > 0) report_unreadable(tline[open_at[1]], "閉じない括弧")
}
function group_end(k) {
  if (k in bracket_partner) return bracket_partner[k]
  return ntok + 1
}
function pair_angles(   k, t, depth, sp, pending, level_base) {
  split("", angle_partner)
  depth = 0
  sp = 0
  level_base[0] = 0
  for (k = 1; k <= ntok; k++) {
    t = tok[k]
    if (is_opener(t)) { depth++; level_base[depth] = sp; continue }
    if (is_closer(t)) { sp = level_base[depth]; if (depth > 0) depth--; continue }
    if (t == ";") { sp = level_base[depth]; continue }
    if (t == "<") { sp++; pending[sp] = k; continue }
    if (t != ">") continue
    if (sp == level_base[depth]) continue
    angle_partner[pending[sp]] = k
    sp--
  }
}
function angle_end(k) {
  if (k in angle_partner) return angle_partner[k]
  return ntok + 1
}
function begin_file() {
  path = "crates/" relative_path_of(FILENAME)
  in_scope = is_checked_file(path)
  unreadable_reported = 0
  reset_lexing()
}
function end_file() {
  finish_lexing()
  if (has_unclosed_string_or_comment()) report_unreadable(last_line, "閉じない文字列かコメント")
  pair_brackets()
  pair_angles()
  check_tokens()
}
FNR == 1 { if (in_scope) end_file(); begin_file() }
!in_scope { next }
{ last_line = FNR; lex_line($0) }
END { if (in_scope) end_file() }
'
