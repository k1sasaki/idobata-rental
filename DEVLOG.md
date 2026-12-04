# DEVLOG.md — MovieClipper

セッションごとの作業記録。再開時はまずここを読む。詳細はClaude側の自動メモリ(project_movieclipper.md)にも残っている。

## 2026-08-01 検索機能の総入れ替え
Google Custom Search連携(右サイドバーの検索ボックス)が2027-01-01で完全廃止予定と判明。使い方を振り返ると実際はWikipedia/画像検索/IMDbへの外部リンクとしてしか使っていなかったので、API連携を丸ごと削除し、静的なリンクボタン3つ(Wikipedia/Google画像検索/IMDb)に置き換えた。左サイドバーのサイト切替UIも撤去。名セリフ表示は右サイドバーにそのまま残し、リンクボタンと同居できるようにした。

## 2026-08-02 並び順の細かいバグ
- カタカナの「ヴ」がキャスト選択プルダウンで五十音の最後に飛んでしまう問題を`translate()`でソートキー補正して修正(`Participant.orderByAkaForPulldown`)
- 作品名・人物名などの前後の余分な半角スペース(ブラウザ取込み時に混入)を全件trimし、以後は保存時に自動trimするようmodelに`before_validation`を追加

## 2026-08-08 ログの二重化解消・デバッグ基盤整備
- `development.log`が1GB超で肥大化、しかも`movieclo1.log`に丸ごと二重出力されていた原因(Railsの`rails server`非デーモン起動時の標準仕様)を特定し解消。50MB×5世代のローテーションも追加
- `dbgLog`/`dbgTitle`がcontrollerからしか呼べなかった問題を、Kernelモジュール拡張(`config/initializers/dbg.rb`)で解決。model/helperからも同じ書き方で呼べるように。同じ仕組みをage_3(Rails7の方のプロジェクト)にも移植

## 2026-08-09 新着順・辞書順の不整合を修正
一覧表(index)と個票のnext/prior移動で使っている並び順ロジックが別々に書かれていて食い違っていた。
- 新着順(`created_at`)は移行データが大量に同一タイムスタンプで無意味だったため、idベースに変更(なんちゃって新着順)
- 辞書順は一覧表が4列ソート・個票が2列ソートでズレていたのを揃えた
- お奨め順(`updated_at`)も同じ同点問題があるが、実害が薄い(触っていない作品の順序はどうでもいい)ため意図的に未修正のまま

## 2026-08-10〜08-11 並び順UIの再設計
- 一覧表の列見出しにあった▲▼(古い`orderWorksByRequest`機構)を全廃し、topBarの並び順メニューに統合しようとした
- 一度`Recommend`モジュールに5値(ASC/DESC組み合わせ)+`GROUPS`(表示グルーピング)を持たせる案を実装したが、UI都合のデータをドメインモジュールに持たせるのはおかしいと気づき破棄
- 最終形: `Recommend`(基準3値)と`Direction`(昇順/降順)を完全に分離。一覧表・個票の見出しに「基準・向き ▲/▼」の常設トグルを統合(デバッグ表示だった`(session[:recommendation])`を正式なUIに転用)

## 2026-08-11〜08-12 実運用で見つかったバグ2件
- `redirect_back`が矢印の連打でERR_TOO_MANY_REDIRECTSを起こす実害を確認(development.logで同一秒に15〜19回の連続リクエストを確認)。原因はRefererに頼っていたこと。リンク側から明示的に`returnTo`パラメータを渡す方式に変更して解消
- `works#home`を経ずに`/participants`等へ直接アクセスすると`session[:recommendation]`がnilのままで見出し表示がクラッシュ(NoMethodError)する問題を修正


## 2026-08-28 vaults#toggleの連打バグ修正
- `vaults_controller.rb#toggle`(デバッグ表示切替)が`works#toggleDirection`と同じ`redirect_back`連打バグを抱えていた件、修正。`safeReturnTo`ヘルパーを`WorksController`から`ApplicationController`に引き上げて共有し、`toggle`アクションと`_debugLine.html.erb`のリンクを`returnTo`パラメータ方式に変更。実機Calypso上でrails 2.6.5構文チェック・再起動・curlでのリダイレクトループ非再現/戻り先確認まで実施済み
- 置き場所の検討(VaultsControllerに間借りが不自然、という指摘)は未着手のまま。次回、方針を相談してから着手する

## 2026-08-28(続き) toggle/resetSessionをWorksControllerへ移動
- 前回懸案だった置き場所の相談。「専用コントローラ新設」「WorksControllerに寄せる」を提示し、WorksControllerに寄せる方針で決定
- `vaults_controller.rb`の`toggle`(→`toggleDebug`に改名)/`resetSession`を`works_controller.rb`に移動。ルートも`/toggleDebug`・`/resetSession`(setRecomm/toggleDirectionと同じ並びのトップレベルルート)に変更、`resources :vaults`から該当のcollectionブロックを削除
- `_debugLine.html.erb`・`_topBar.html.erb`のリンク先パスヘルパーを追随して更新
- VaultsControllerは認証(オーナー/PIN/familiar)専業に戻った
- 実機で構文チェック・再起動・curl確認(連打してもループしない、正しいページに戻る、旧`/vaults/toggle`等は使われなくなった)まで実施済み

## 2026-08-28(続き2) 五十音インデックスの「頭出しバグ」修正
- 既存の14個(works)/12個(participants)の五十音インデックスボタンについて、実際のDB順位と各ボタンの担当件数を数えたところ、著しく偏っていることを確認(例:ヤ〜は5件、漢字で始まるは1264件=全体の36%)。読みベースの区切りは位置の均等な目印として機能していない
- さらに、二分探索(`binarySearchByTargetAsc`)自体に実害あるバグを発見。「タ」を指定すると1ページ手前(タ行がまだ始まっていないページ)に着地する。純カタカナ範囲(Ruby比較とDB照合順序が一致するはずの範囲)でも起きるので、以前見つかった「漢字でRubyとDBの照合順序がズレる」問題とは別種の、アルゴリズム自体の境界判定ミス
- 対応:以前から設計・検証済みだったCOUNT方式(`Work.where("aka < ?", target).count`からページ番号を直接計算)に、works/participants両方の`binarySearchByTargetAsc`を`pageForTargetChar`として全面置き換え。既存の全ボタン(works14個・participants12個)がSQLでの正解ページと完全一致することを確認

## 2026-08-28(続き3) 五十音インデックス、読み(ヨミ)フィールド導入へ方針転換
- ボタン配置の(a)/(b)案を検討する過程で、「読みで漢字をグループ化できないか」という案が再度出た(2026-08-02に一度却下済みの発想)。念のため実データで再検証:あ行の読みを持つ漢字10個(愛/悪/安/雨/秋/青/朝/明/油/嵐)のDB順位を計算したところ、漢字ブロック(2222〜3485位)のほぼ全域(2222〜3436位)に散らばっており、読みとDBの並び順が無関係であることを改めて実証。この方向は最終的に不成立と確認
- 発展して、「作品名・人名に読み(先頭数文字だけでよい)フィールドがあれば根本解決するのでは」という話に。以前([[project-movieclipper]]の2026-08-02の回、参加者側のみで検討・保留していた"yomi/furigana"構想)を作品名にも拡張する形
- 積み残しだった二つの課題が解決:
  - 「既存レコードへの読みの後付けが大変」→ Claudeが一括で下書き生成すればよい、と合意
  - 「新規登録時の二度打ちが面倒」→ MeCab(形態素解析)で保存時に読みを自動推定する案。打ち込み・コピペどちらの入力方法でも動く。加えて、入力フォームで推定読みを近傍に表示し、保存前にその場でレタッチできるようにすれば、多少の誤読も実用上問題にならない、というUI方針で合意
- MeCabの利用可否をCalypso上で確認:未インストールだが`apt`から`mecab`/`mecab-ipadic-utf8`(UTF-8版IPA辞書、必須)/`libmecab-dev`(Rubyネイティブバインディング用)が入手可能と確認済み。呼び出し方式はRubyバインディング(`natto`gem)かシェルアウト(`mecab -Oyomi`)のどちらか、まずは依存の少ないシェルアウトから試す方針
- 今夜はここまで。五十音インデックスのボタン配置(a)/(b)自体の決定は、ヨミフィールド導入で前提が変わるため保留のまま次回に持ち越し


## 2026-08-29 yomiフィールド導入・五十音インデックスをyomi基準に切り替え
- Calypsoに`mecab`/`mecab-ipadic-utf8`をインストール(ユーザ自身の端末から`sudo apt install`)。実際の作品名・人名でMeCab -Oyomiの精度を試し、固有名詞の当て字以外はほぼ正確と確認(「先頭数文字だけ合っていればいい」の割り切りには十分)
- `works`/`participants`に`yomi`カラムを追加するマイグレーションを実行
- 既存レコード全件(works 3485・participants 870)をMeCabで一括バックフィル(update_columnsでupdated_atは変更せず、お奨め順を壊さないよう配慮)
- 「辞書順」(ALPHABETICAL)の並び替え基準をaka→yomiに変更:`orderWorksByRecommend`/`selectWorkByRecommend`/`orderParticipantsByRecommend`/`selectParticipantByRecommend`(4メソッドとも、akaは同点タイブレークとして残す)。あわせて`pageForTargetChar`もyomi基準に変更
- ついでに配役選択プルダウン(`orderByAkaForPulldown`→`orderByYomiForPulldown`に改名)もyomi基準に変更。これが元々「これこそヨミが必要」と言っていた漢字俳優名の並びの本題
- 効果を確認:漢字タイトル(例:`対決`→タイケツ)がカタカナ表記の作品と読み順に自然に混ざるようになった。以前の「36%が漢字で始まるに一括り」という偏りは根本から解消
- 「あ〜」ボタンが「ア〜」と完全に同一順位になること(yomiは常にカタカナなのでひらがな始まりが存在しない)、「漢字で始まる」ボタンがもう漢字ブロックの先頭を意味しなくなったこと(kanjiという概念自体が並びから消えたため)を確認、両ボタンをworks/participants双方のビューから削除
- 新たに見つかった問題:「ヴ」(U+30F4)がyomi基準の並びでも通常のカタカナブロック外に飛ぶ現象を確認(配役プルダウンで2026-08-02に見つけたのと同じ根本原因)。`translate('ヴ','ウ')`によるソートキー補正を、配役プルダウンだけでなくworks/participants双方の並び替え4メソッド・`pageForTargetChar`にも展開して解消
- ページ境界(10件区切り)と読みの境界が一致しないため、頭出しボタンで着地したページの先頭に前の行の項目が残ることがある点は指摘・確認したが、「だいたいそこに着地すればいい」の割り切りで対応しないことに決定(以前保留にしていた「頭出し機能」の構想と同根の話)
- 全ボタン(works11個・participants10個)をSQLでの正解ページと再照合、next/prior対称性もrails runnerで確認、development.logにエラーなし


## 2026-08-29(続き) A〜ボタンは生きている・降順モードの頭出しバグ発見&修正
- 「A〜」ボタンは「あ〜」「漢字で始まる」とは違い、まだ意味がある(0〜=数字始まり、A〜=ローマ字始まり、ア〜=カタカナの読み、という3種類がyomi化後も区別されている)ことを確認。削除せず維持
- ユーザが実機操作中に発見:降順(Direction::DESC)モードで頭出しボタンを押すと、全く違う場所に着地する。原因は`pageForTargetChar`が`session[:sortDirection]`を見ておらず、常に昇順前提でランク・ページ番号を計算していたため(一覧表自体は降順で表示されているのに、ボタンだけ昇順のページ番号を返していた)
- 修正:降順のときは「targetより大きいものの件数」でランクを数え直すよう分岐を追加(works/participants両方の`pageForTargetChar`)。降順でのA〜、参加者側の降順でのサ〜、それぞれSQLでの計算値とページ番号が一致することを確認。昇順側の回帰もなし



## 2026-08-30 MeCab誤読の手動一斉修正
- ユーザが手元でaka/yomiを目視で突き合わせ、作品名28件・人名24件のMeCab誤読リストを作成
- Claude側で1件ずつWeb検索により正しい読みを裏取りしてから修正(思い込みでの一括置換はしない方針)。座頭市→ザトウイチ、悪名→アクミョウ、鞍馬天狗→クラマテング、卑弥呼→ヒミコ、伊藤雄之助→イトウユウノスケ、上戸彩→ウエトアヤ、若尾文子→ワカオアヤコ、山﨑努→ヤマザキツトムなど、有名作品・俳優の誤読を多数修正
- 「墓石と決闘」は検証の結果もともと正しかったため据え置き
- 「弧狼の血」は本来「孤狼の血」であるべきところ、ユーザ自身の入力ミス(弧/孤の誤字)と判明。yomiだけでなくakaの誤字自体も修正
- いずれもDBへの直接SQL UPDATEで実施(updated_atは変更なし、お奨め順への影響なし)

## 2026-08-30(続き) 変更画面にyomi欄を追加
- 前回合意した順番の①(まず編集画面にyomi欄)に着手。works/participants双方の編集フォームに「通称」欄の直後へ「読み」欄を追加、ストロングパラメータにも:yomiを許可
- CSSグリッドの行番号がハードコード方式だったため、yomiを差し込んだ分、以降の行番号をworks.scss/participants.scss両方で繰り下げ。コンパイル確認済み
- オーナーログインなしでの直接レンダリング検証では、yomi欄より後方にある無関係な既存依存(@release_day/Vaultレコード)でエラーになったが、これはテスト方法上の制約であり、yomi欄自体の挿入箇所は問題なく通過することを確認済み。実機でのログイン後の最終目視確認は次回


## 2026-08-30(続き2) 編集画面のyomi欄を実機確認・新規登録画面のMeCab自動推定UI実装
- 作品・人物とも編集画面のyomi欄をユーザが実際にログインして確認、問題なし
- CSSグリッドの行番号ハードコード方式について、書き直しは今はしない方針を確認(動いていれば十分、リスクの割に得るものが少ない)
- 新規/編集フォーム共用でMeCab自動推定+その場修正UIを実装:
  - `/yomiPreview`エンドポイント(`works#yomiPreview`、JSON返却、works/participants共用)を追加
  - `aka`欄に`yomi-source`、`yomi`欄に`yomi-target`のCSSクラスを付与(works/participants双方の`_form.html.erb`)
  - `application.js`に、`yomi-source`からフォーカスが外れたときAjaxで`/yomiPreview`を呼び、`yomi-target`が空なら値を埋めるjQueryハンドラを追加(document委譲バインドでTurbolinks遷移後も有効、既に読みが入っていれば上書きしない)
- エンドポイント単体・JS配信は確認済み(curlでのJSON応答、コンパイル済みJS確認、エラーログなし)。実際のブラウザ上でのフォーカスアウト時の自動入力動作は、ユーザの実機確認待ち


## 2026-08-30(続き3) MeCab自動推定UIを実機確認、yomi機能一式が完走
- ユーザが実際にブラウザで試し、良好と確認。「aka書き直し時にyomiを空にすると、次のフォーカスアウトで振り直される」という設計通りの挙動も確認済み
- これでyomi機能(スキーマ追加→既存データ一括バックフィル→並び順/頭出し/配役プルダウンのyomi化→ヴの補正→不要ボタン削除→降順頭出しバグ修正→MeCab誤読の手動一斉修正→編集画面のyomi欄→新規登録画面のMeCab自動推定UI)が計画通り完走


## 2026-08-30(続き4) 自動入力のオペミスリスクについて指摘・現状維持で合意
- ユーザから、yomi自動入力により「うっかり空にした」ときの視覚的な異常サイン(欄が空のまま)が一瞬で消えてしまい、意図せず自動推定値のまま保存してしまうオペミスが増えるのでは、という懸念が出た
- 対策案(自動入力が起きた瞬間だけyomi欄を目立つ色でハイライトする)を提示したが、現状維持でよいとのことで対応せず。リスクとして記録のみ




## 2026-08-31 Trello「むだなnew」の調査:ゴミレコードの有無を確認
- Trelloに残していた「むだなnewがあるはず」を調査。作品メンテ中に俳優を人物として登録しようとした際、既に登録済みか確認する「同名を確認する」ボタンを経ずに、確認なしの「登録・編集」ボタンを直接押すと重複登録できてしまう(コード上確認、`participants_controller.rb`/`works_controller.rb`とも同じ構造)ことが原因と判明
- 実際に重複を検出:「ヒュー・グラント」が完全一致で2重登録(id 399→オペレーション・フォーチュン出演、id 919→ジェントルメン出演)。フィルモグラフィーが2人格に分裂
- Actor側は870人全員がParticipantから1:1できれいに参照されており、孤立したActorはゼロ
- 「配役が1件もない人物」270件を発見したが、全員2019-04-14の一括移行タイムスタンプで、実在の著名俳優ばかり。ユーザ確認により、Excel仮運用時代の一括移行の残り(作品メンテで順次拾われるはずが、全作品のメンテが追いついていない)と判明。ゴミではなく、削除不要
- 「配役・鑑賞記録・入手記録のいずれもない作品」18件を発見。タイムスタンプは分散(2014年の移行分3件、あとは2015〜2026年に個別作成)。ユーザ確認により、観たい/観たけど未メンテのもの(セルビデオ購入と録画の扱いという運用上の悩みどころ)と判明。こちらもゴミではない
- 結論:致命的な浮きレコードはヒュー・グラントの重複1件のみ。Trelloの警告は当時のバグ修正後の後始末チェックだったが、それ以上のゴミは残っていなかった


## 2026-08-31(続き) 完全一致チェック実装、実機テストで新バグ発見・修正、transaction化は保留
- `participants_controller.rb#create`に、「登録・編集」ボタンでも完全一致の重複チェックを必ず通す修正を実装。ロジック単体(`confirm()`の`@matchedNames`)は`rails runner`で動作確認
- ユーザが実機で「伊藤雄之助」を登録しようとして確認画面に回ることを確認、良好
- 続けて未登録の「小沢栄太郎」(casting_id 666)を登録しようとしたところ500エラー。原因は自分の実装ミス:`confirm()`は`@participant`を(既存レコード確認用に)`nil`または既存レコードで上書きする副作用があり、`create`アクション冒頭で作っていた新規`@participant`を消してしまっていた。重複なしのケースで後続処理が`@participant`(nil)を使おうとしてクラッシュ
- このクラッシュにより、実際にActor(id 1010)が孤立して作成され、Casting 666の`temp_actor_name`が消えて`actor_id`だけ指すという、まさに調査していた「浮きレコード」を自ら作ってしまった。SQLで手動修復(Casting 666を`temp_actor_name`="小沢栄太郎"に戻し、孤立Actor 1010を削除)
- コード修正:`confirm()`呼び出し前に`@participant`を退避し、重複なしのときは呼び出し後に復元するよう修正。再度実機確認待ち
- この件を機に、Railsの`ActiveRecord::Base.transaction`(複数のcreate/saveを1つの原子操作にまとめ、途中失敗時に全ロールバックする定石)の話に。ユーザは業務でtransactionの経験はあるがRailsでは未使用だったとのこと。今回のバグも、もしtransactionで囲われていれば、クラッシュしてもDBは自動的にきれいなまま残ったはず
- **transaction化は保留、将来課題として記録:** 理由は(a)このメインストリート以外にも同様の複数create/saveの連鎖がある可能性が高く、範囲を把握してから対応したい、(b)今のオブジェクト操作の流れ自体、古いコードで本人も記憶になく、Claudeの助けを借りて少しずつ保守している状態なので、今すぐの大きな変更は避けたい、とのこと


## 2026-08-31(続き2) 修正版を実機再確認、正常動作
- 「小沢栄太郎」(未登録)の登録を再試行、正常に完了。重複あり(伊藤雄之助)→確認画面、重複なし(小沢栄太郎)→正常登録、の両方が実機で確認できた
- `participants_controller.rb#create`の重複チェック修正、確認完了


## 2026-08-31(続き3) ヒュー・グラント重複、UI操作のみで手動復旧
- SQLでの直接修正は見送り、「アプリの通常操作だけで復旧できるか」を確かめるためユーザ自身がUIで対応
- 手順:①`castings#edit`で配役の紐付け先をid919(重複)→id399(正)に付け替え、②浮いた方(id919)を編集画面から「ヒュー・グラント_b」と改名(同姓同名の識別サフィックス運用を実地で採用)、③`participants#destroy`で削除。`Participant#isDeletable?`(配役が残っている限り削除不可)が正しく機能し、配役を切り離した後は問題なく削除できた
- 副産物:「お奨め順」(TOUCHED、直近に触ったものが先頭)で人物一覧を見ると、改名で触ったばかりの「ヒューグランド_b」が先頭に来て削除ボタンがすぐ見え、後片付けの動線として機能した
- ヒュー・グラント重複、完全解決


## 2026-08-31(続き4) works_controller.rbにも同様の重複チェック修正、実機確認完了
- `works_controller.rb#create`の「登録・編集」ブランチにも、participants側と同じ理由で完全一致の重複チェックを追加。こちらは`@work`をまだセットしていないタイミングでチェックできたため、participants側で必要だった`@participant`退避・復元は不要だった
- `confirm()`単体の動作を`rails runner`で確認(「名探偵ポワロ」で検出、架空タイトルで非検出)
- 実機でも確認:作品一覧の「まだ仮の作品名のまま」のリンク(例:シリアナ)から新規登録画面に入り、aka欄を既存作品名に書き換えて送信 → 同名確認画面に正しく回ることを確認
- これでparticipants・works両方の重複チェック修正が完了・実機検証済み


## 2026-08-31(続き5) yomiが空のまま保存されてしまう穴を発見・修正
- ユーザが実機で発見:仮名から正式登録した「小沢栄太郎」にyomiが振られていなかった。原因は、`handover`画面はaka欄がサーバ側で最初から埋まった状態で開くため、JSの自動推定(blurイベント)が一度も発火しないまま保存されてしまうため
- 発覚のきっかけも実用的:配役選択プルダウンがyomi基準の並びになっているため、yomiが空(NULL)のレコードが並びの先頭に来てしまい、目立って気づいた
- 対応:JSに加えて、`Participant`/`Work`両モデルに`fillYomi`という`before_validation`コールバックを追加(`stripAka`と同じ配置)。yomiが空でakaがあれば保存時に必ずMeCabで埋める、既存の値があれば上書きしない、という保存時の最終防波堤
- 今回の作業中に紛れ込んでいた2件(小沢栄太郎、テスト的に正式登録されてしまった「ラ・ラ・ランド」)のyomiをバックフィル
- 新規作成時の動作(yomi未入力なら自動で埋まる、手入力済みなら上書きしない)を`rails runner`で確認


## 2026-09-01 「検索と頭出し」設計開始・絞り込みをダイアログ化
- 前回最優先だった「検索と頭出し」に着手。まず頭出し(2番目の論点、次々に飛び直す操作感)は保留にして、③(絞り込み・頭出しをダイアログに統合する)を先に、絞り込みの方から着手する方針で合意
- 現状の絞り込み(`narrow`アクション)を再確認:作品は通称/シリーズ名/ジャンル/出演者[役名]の4種、人物は通称/メモ/出演作品の3種、それぞれ一覧表の列見出しに`size="10"`の極小テキストボックスとして埋め込まれていた(これが「狭くて使いにくい」の実体)
- 実装:バックエンド(`narrow`アクション・パラメータ名)は一切変更せず、UIだけBootstrap(3.3.7、既存依存)の標準モーダルに統合。一覧表上部に「検索」ボタンを1つ置き、押すとダイアログが開いて全項目をちゃんとしたラベル付き入力欄で選べる。列見出しの極小入力欄は全廃
- 副産物として、現在絞り込み中かどうかが一覧表上部に「通称「◯◯」で絞り込み中 リセット」という形で常に見えるようにした(以前は列見出しの小さなリセットリンクだけで、絞り込み中かどうか一覧からは分かりにくかった)
- 実機確認:モーダルのHTML出力・絞り込みロジックの動作(「ポワロ」36件検出、「グラント」検出)とも問題なし、エラーログなし




## 2026-09-01(続き) 頭出し機能を実装
- 設計の議論を経て方針確定:①yomi基準で照合、ひらがな/カタカナどちらでも受け付ける、②`session[:recommendation]`は一切書き換えない、③その代わり頭出し欄は辞書順(ALPHABETICAL)のときしかダイアログに出さない(五十音インデックスのボタン行と同じ制約・同じ理由)。システムが黙ってモードを切り替えることはしない、ユーザーが辞書順を選んだときだけ使える機能、という位置づけ
- 議論の過程で、`narrow`(絞り込み)は実は現在の並び順設定を全く見ておらず、常に固定順序(aka昇順、シリーズ検索のみseries_serial順)で結果を返すことが判明。「並びが維持されている」わけではなかった
- 実装:
  - `Yomi.toKatakana`を追加(ひらがな→カタカナの単純変換、`String#tr`で範囲指定)
  - `works#pointAt`/`participants#pointAt`を追加。既存の`pageForTargetChar`(五十音インデックスの裏側)をそのまま流用——1文字のカナ想定に見えて実際は単なる文字列比較なので、任意長の読みをそのまま渡せた。ルーティングは`skipread`と同じ`collection`ブロックに追加
  - 検索ダイアログを対称2カラムに再構成(「絞り込み」「頭出し」を左右に並置)。頭出し欄は`session[:recommendation] == Recommend::ALPHABETICAL`のときだけ表示、それ以外は案内文
- 実機確認:ひらがな「たいけつ」・カタカナ「タイケツ」とも同じページ(180)に着地し「対決」が末尾に存在、参加者側も「いとうゆうのすけ」で「伊藤雄之助」の近くに着地。辞書順以外では頭出し欄が消え案内文に切り替わることも確認。エラーなし


## 2026-09-01(続き2) 頭出しの自由入力で「ヴ」の非対称バグを発見・修正
- ユーザからの確認質問がきっかけで発覚:「ヴ」問題(通常のカタカナブロック外に飛ぶ照合順序の癖)への対応は、`pageForTargetChar`の比較式`translate(yomi,'ヴ','ウ') < ?`の**左辺(保存されているyomi)にしか適用されておらず、右辺(検索語)には適用されていなかった**。実際に「ヴァン」で頭出しすると、本来page42(「ヴァン・ヘルシング」がある場所)ではなくpage349(ワ行の果て)に誤ジャンプすることを確認
- 既存の五十音ボタンは固定のカナ(ア・カ・サ…)しか渡さず「ヴ」を渡すことがなかったため今まで表に出ていなかったが、頭出しは自由入力なので実際に踏んだ
- 修正:`pageForTargetChar`内で右辺(targetChar)にも同じ`.tr("ヴ","ウ")`を適用。works/participants両方の`pageForTargetChar`を修正
- 実機確認:「ヴァン」昇順→page42(正解)、降順→page308(SQLでの正解と一致)、既存の「タ」等(ヴを含まない)には回帰なし



## 2026-09-01(続き3) 雑談から発見:ICU照合順序という、より根本的な選択肢
- ヴの話から派生し、ユーザのダウンロードフォルダに残っていた2019年のEvernoteメモ(別プロジェクト、家系図アプリでの`ALTER TABLE ... COLLATE "ja_JP.utf8"`の記録)を確認
- 現在のmovieclipper_developmentは、データベース自体が最初からja_JP.UTF-8(glibcベース)がデフォルトなので、2019年と同種の「おまじない」は元々不要だった
- ただしそのglibcベースのja_JP.UTF-8自体が「ヴ」をうまく扱えない(今日ずっと`translate('ヴ','ウ')`で回避してきた根本原因)。試しにPostgreSQLのICUベース照合順序`ja-x-icu`(PostgreSQL10以降で利用可能)を試したところ、**何も細工せずに「ヴァン・ヘルシング」が正しく「ウィズ」の直前に来る**ことを確認。ICUはUnicode Collation Algorithmに基づく本筋の解決策であり、今回だけの偶然ではなく今後も有効な選択肢と判断
- 今回は着手せず(列のCOLLATEを変える話なので、変更後は今日組んだ並び順・頭出し・プルダウン全部の再検証が必要)、将来の「よりきれいな直し方」として記録のみ


## 2026-09-02 constants.rb/global.rbのmodule化に着手・RoleとVSCodeスニペット
- 前回予告通り、`Xxx2letter`/`Letter2xxx`ペアのmodule化に着手。まず`Role`(出演者の役割、`ACTOR`/`CHARACTER`等8個)から。`Letter2role`(逆引き)は実際には未使用と判明、Recommendのときと同じ判断で持たせず
- `config/initializers/role.rb`を新設、`constants.rb`の該当定数・`global.rb`の`Role2letter`/`Letter2role`を削除、呼び出し側(`application_helper.rb`の`showRoleName`、`participant.rb`の`getRoleList`(7箇所)、`participants_controller.rb`(1箇所)、`works/show.html.erb`(1箇所))を`Role::ACTOR`等の名前空間付きに更新。実機確認済み(ラベル表示・getRoleList・エラーなし)
- 合わせて、この作業パターンを元にVSCodeのグローバルユーザースニペットを作成(`%APPDATA%\Code\User\snippets\ruby.json`、prefix `railsenum`)。定数行とLABELS行を同じタブストップ番号で連動入力できる。他のRailsプロジェクトでも使える場所に配置
- ユーザ自身がこのスニペットを使って残りのグループを1つ試し、その後の残りはClaude側で進める、という分担で合意


## 2026-09-02(続き) 残り7グループは全部リバースを使用と判明・スニペット拡張
- ユーザからの質問で確認:Roleは例外で、残り7グループ(Means/Eval/Lang/Condition/Density/MediumKind/MediumType)の`Letter2xxx`は全部使用されていた。ただし「ラベルから定数を引く」用途ではなく、全箇所`options_for_select(Global::LetterXxx, ...)`という`<select>`プルダウンの選択肢生成にそのまま流用されていた(Letter2xxxが元々{ラベル=>値}の形なので好都合だった)
- これはRecommendのとき検討して「未使用だから」と見送った`options`メソッド(`LABELS.map { |value, label| [label, value] }`)がまさに必要なケース。今回のグループは`label_for`に加えて`options`も持たせる方針に
- VSCodeスニペット(`railsenum`)に`self.options`を追加(不要なら削除するコメント付き)、JSON妥当性確認済み


## 2026-09-02(続き2) Densityをユーザ自身が移行・VSCodeスニペットの命名見直し
- ユーザ自身がスニペットを使って`Density`グループの移行を最初から最後まで実施(初めてのVSCodeスニペット体験を兼ねて)。Claudeは事前の使用箇所調査(地図作り)と最終確認のみ担当、という分担で進行
- 途中、スニペットの名前が「enum」となっていたことにユーザが疑問を呈し、Rails/RubyにはRuby言語自体のenum構文はなく、ActiveRecordのenum機能とも別物と確認。名前を「定数→ラベル対応モジュール」、呼び出し合言葉を`railsenum`→`railsconstlabel`に変更(scope/prefix/body/descriptionの構造の説明も含め、VSCodeスニペットの仕組み自体を一通り解説)
- 削除→書き換え→再起動確認、の順番(先に消すと直し忘れがNameErrorとして即座に露見する)で安全に進行。実際に1箇所(index.html.erb)の直し忘れを発見(保存忘れが原因、実質的な見落としではなかった)
- `Density`移行、完了・実機検証済み(rekords一覧・CSV出力・入手記録編集フォームの3箇所、全て動作確認)


## 2026-09-02(続き3) モジュールに呼び出し方の実例コメントを追加
- ユーザから、モジュールに使い方(label_for/options_for_select/逆引き)の実例をコメントとして残しておきたいとの要望
- `role.rb`/`density.rb`双方の末尾に「# 使い方:」コメントブロックを追加。VSCodeスニペット本体にも同じ形で自動付与されるよう更新(タブストップと連動するので、モジュール名や定数名を打てばコメント側にも反映される)
- 構文確認・再起動確認済み

## 2026-09-04 残り8グループを一気に移行、module化プロジェクト完走
- 前回の宣言通りClaude主導で、残り8グループを1つずつ「使用箇所調査→書き換え→構文確認→再起動→実機/rails runner確認→ユーザcoммit」のリズムで移行。ユーザから「一つずつコミットさせてください、質問もでるかもしれないので」との要望があり、以降は1グループごとに完全停止してコミット・雑談を待つ運用に変更
- `Means`(鑑賞手段):`RECORDED`定数がMediumKindとも共用されている残骸を発見。Means側では`Means::RECORDED`として独立させ、`constants.rb`の裸の`RECORDED`はMediumKind移行まで温存(コメントで理由明記)
- `Eval`(評価):値が他グループと違い整数(`LOVE=2`〜`DISLIKE=-1`)。`_form.html.erb`のローカル変数`eval`(Kernel#evalと同名だが問題なし)が`LIKE`を直接参照していた箇所も`Eval::LIKE`に修正
- `Lang`(言語):`Global::Lang2letter`/`Letter2lang`に加え、`application_helper.rb`の`selectLang`/`selectSuperLang`ヘルパー内で裸の`JA`/`EN`を返していた箇所も発見・修正
- `Condition`(画質状態):**移行前から存在した表示バグを発見・修正**。`rekords.condition`列はDB上string型(`"0"`等)なのに、定数`HIGH`/`NORMAL`/`BAD`は整数(1/0/-1)で定義されており、ハッシュ検索が常に不一致→ラベルが常に空欄だった(全3264件で確認、修正前は1件も正しく表示されたことがなかった)。`git show HEAD~1`で移行前から同じ整数定義だったことを確認し、リグレッションでなく既存バグと特定。ユーザに確認の上、定数を文字列("1"/"0"/"-1")に修正、全件で正しく表示されるようになった
- `MediumKind`(媒体種別):移行完了と同時に`Means`側で温存していた裸の`RECORDED`、および`constants.rb`の`CELLED`を削除、残骸を解消
  - ついでにユーザが気づいた`CELLED`の綴り誤り(コメントに「SELLEDの誤り。このまま」とあった)を今回修正することに決定。値を`SOLD`に変更(日本語ラベル「セルビデオ」は維持)。DBの実データ51件も`db/migrate/20260904000001_rename_celled_to_sold_in_media.rb`(up/downあり、生SQLの`execute`で将来のモデル変更に依存しない書き方)で移行、実行済み
  - これをきっかけに「マイグレーションでデータパッチもできる、外部psqlより良い」という話に。schema.rb(最終形スナップショット)と個々のmigrateファイル(経過の記録)の役割の違い、新規環境構築時は`db:schema:load`で最終形に一発到達できる話も解説
- `MediumType`(媒体タイプ):`Global::MediumType2letter`/`Letter2mediumType`を移行。5箇所書き換え
- **Trello記載の既知バグを合わせて修正**:`media/_form.html.erb`(新規・編集共用)の`medium_kind`/`medium_type`プルダウンが、編集時も常に固定デフォルト値(`RECORDED`/`BR`)を選択状態にしていた=既存値と違う種類で誤って上書き保存されうる危険なバグ。「入庫日」フィールドの既存値引き継ぎロジックを参考に、`medium.medium_kind.presence || MediumKind::RECORDED`という形に修正。PINログインの都合で実ブラウザ確認はできなかったが、`ApplicationController.render(partial: ...)`で該当パーシャルを直接レンダリングし、`selected="selected"`が正しい値に付くことを確認(新規時のデフォルト動作も破壊されていないことも確認)。`order.html.erb`(一括新規登録専用)は対象外と判断
- `Userkind`(逆引きなし、`label_for`のみ):`users/index.html.erb`・`show.html.erb`・`new.html.erb`(隠しフィールドの`FAMILIAR`)を移行
- `Useday`(逆引きなし):今回最大規模、モデル1つ+コントローラ6つ、約30箇所。`thatday.rb`の`case self.use`分岐、`appreciations_controller.rb`/`works_controller.rb`/`media_controller.rb`/`thatdays_controller.rb`/`rekords_controller.rb`/`participants_controller.rb`の裸定数(`RELEASE_DAY`等)を一括置換、`thatdays/index.html.erb`の表示部分も含め全て実機・rails runnerで確認(3591件全件で空欄0件)
- これで全11グループ(Recommend/Role/Density/Means/Eval/Lang/Condition/MediumKind/MediumType/Userkind/Useday)の`Xxx2letter`/`Letter2xxx`module化が完了。`constants.rb`/`global.rb`にこの形のハッシュペアはもう残っていない
- 雑談から出た副産物のメモ:
  - `Appreciation`に`user_id`はあるが`Userkind`(VISITOR/OWNER/FAMILIAR)止まりで個人アカウント管理はしておらず、「誰が見たか」のランキング集計をするには設計が弱いことを確認
  - 作品詳細ページでは`Rekord`経由の`buildWorkId2MediumName`しか出ておらず、`Medium`の`medium_kind`(セルビデオ/放送録画)はmedia一覧・詳細以外には出ていない設計と確認(バグではなく設計)
  - `Useday`/`Thatday`の設計背景をユーザが振り返り:日付の用途ごとに別クラスを持ちたかったが、Railsで素直にやるとテーブルが増えて煩雑になるため、`use`列で1テーブルを使い回す疑似クラス化を試みた、との説明。これはRailsの「STI(単一テーブル継承)」が標準機能として提供する仕組みそのものだったとClaudeから補足。ユーザは「あとで勉強したい」とのことで、今回は着手せず

## 2026-09-05/06 トランザクション化に着手、範囲調査とensureActor!第一弾
- 前回からの宿題「create/saveチェーンの原子化」に着手。まず範囲調査(全controllerを対象に、複数モデルを跨いで連続saveする箇所を洗い出し)。既存のtransaction使用は app全体で0件と判明
- 見つかったパターンを3分類:
  - A:「Actorが無ければ作ってParticipantに紐づける」という全く同じ2段階コード(Actor.new/save!→participant.actor_id=...→save!)が**6箇所に一字一句重複**(actors_controller.rb×2、castings_controller.rb×2、participants_controller.rb×2)。うち1箇所(participants_controller.rb#update、`newRole == Role::ACTOR`分岐)は後述の理由で実質死んでいるコードと判明
  - B:多段の連鎖で被害が一番大きいもの。`castings_controller.rb#register`(Character→Actor→Participant→Character再save→Casting、最大5save)、`actors_controller.rb#register`(Actor→Participant→Character→Casting)、`participants_controller.rb#create`(Actor→Casting→Participant、以前直したconfirm()バグと同根)
  - C:`resetDate`/`takeOutThatday`(日付項目全般で使われる、Thatdayを先に作ってから親に紐づけるパターン)。親の保存失敗で残るのはThatdayの空レコードだけで参照整合性は壊れないため優先度低いと判断
- 調査中の脱線から、Participant/Actor/Role設計そのものの疑問が浮上。ユーザの記憶通り、`participants`テーブルには`actor_id`の他に`character_id`/`director_id`/`producer_id`/`distributor_id`/`author_id`/`player_id`という7列があり`Role`モジュールの8ラベルに対応する構造だが、`Director`等のテーブル・モデルは実在せず、実データでも`actor_id`以外は全件0、`role`列も全件nil。`_form.html.erb`の`<input-role></input-role>`が空タグで、そもそも入力手段がないことも確認。おまけに377行目の`newRole == Role::ACTOR`という分岐自体、`previous_changes[:role]`が配列を返す仕様のため型が合わず永遠にtrueにならないバグ入りと判明(実害なし、コードが到達しないため)
  - 結論:Actor以外への拡張は設計だけで実装されなかった過去の名残であり、今回のトランザクション化対象(実際に動いているActor/Casting/Character経路)とは絡んでいないため、先に片付ける必要はないと判断。死んでいる列・分岐は別の削除候補として温存
- `Participant`モデルに`ensureActor!`メソッドを新設(Aパターンの重複を1箇所に集約、`ActiveRecord::Base.transaction`で包んだ)。既存Actorあり/なし両ケースを`ActiveRecord::Rollback`で後始末しつつrails runnerでテスト、正常動作確認
- 「一気に置き換えず、1箇所ずつ確認しながら」というユーザの要望で、constants.rb移行と同じリズム(1箇所置換→構文確認→再起動→コミット→雑談)に。第一弾として`actors_controller.rb`の2箇所(`add`アクション、`register`の頭出し分岐)を`@participant.ensureActor!()`に置換、実機の200応答とログ無エラーを確認(PINログインの都合で`add`/`register`自体の生確認はできず、置換の機械的な等価性とモデル側の単体テストで担保)
- コミットメッセージの流儀についてのやりとり:「その1コミットで何をしたか」を書けばよく、「プロジェクト全体が終わったか」は関係ない、既存の`種別:内容`(refactor:/bug:/refine:)に倣い、動作を変えない新規追加は`add:`が適切、という結論に
- 雑談:「controllerのprivateメソッドだと結局同じインスタンス変数を覗くことになり境界が曖昧になる、モデルのインスタンスメソッドならselfだけで完結する」という設計原則(Tell, Don't Ask)の話、「今の人は最初からオブジェクト指向で考えられて羨ましい/不思議」という世代論の雑談も

## 2026-09-06(続き) Aパターン残り2箇所を移行、377行目は温存で合意
- `castings_controller.rb`の残り2箇所(`register`アクション256行目、`update`アクション410行目)を`@participant.ensureActor!()`に置換。実機200応答・ログ無エラー確認、コミット済み
- 最後の1箇所、`participants_controller.rb#update`377行目(`newRole == Role::ACTOR`分岐)の扱いをユーザに確認。改めて経路を整理して説明:①通常のWeb画面には`role`の入力欄が存在せずフォーム経由では絶対に来ない、②`participant_params`には`:role`が許可パラメータとして残っているのでAPI直叩き等なら理屈上は来られる、③しかし来られたとしても`previous_changes[:role]`が`[旧値,新値]`という配列を返す仕様のため`Role::ACTOR`という文字列との比較は型が合わず常にfalse、で中の処理は実行されない — 「経路がない」と「たとえ来ても発火しない」の二重に死んでいると確認
- ユーザの判断:377行目は**今回は触らず、将来`role`/Director等の設計整理をするときにまとめて扱う**。これでAパターンは実処理として動く5箇所すべて`ensureActor!`に統一完了、377行目のみ意図的に保留
- 別件のため一旦中断。Bパターン(多段連鎖)は次回

## 2026-09-07 Bパターン2/3完了、touchParent重複を発見
- `actors_controller.rb#register`のメイン処理(Character作成→Casting作成→Participant touch、「どちらもなければやり直し」の早期returnはtransactionの外に残す設計)を`ActiveRecord::Base.transaction`で包んだ。ロールバック実証:transaction内でCharacter作成後に意図的に例外を起こし、Character.countの差分が0であることを確認
- `castings_controller.rb#register`も同様に`ActiveRecord::Base.transaction`で包んだ。ついでにCharacterへの`save!`が同アクション内で2回(仮保存→本保存)呼ばれていた無駄を1回にまとめた。ロールバック実証は一度失敗:外側に検証用の`ActiveRecord::Base.transaction`を被せてrescueをその内側に置いてしまい、Railsのネストしたtransaction(デフォルトはsavepointを作らず親に合流)の挙動により、外側が例外を知らないまま続行してしまうという検証方法自体の罠にはまった。rescueをtransactionの外に置く(実際のコントローラと同じ形)に直したところ、Character・ensureActor!が作ったActor・Participant.actor_idの変更すべてが正しくロールバックされることを確認
- 雑談から`touchParent`(登録済みの子レコードが更新されたとき親のupdated_atを更新する、お奨め順表示のための苦し肉の策)が5つのcontroller(actors/appreciations/castings/rekords/relativelinks)に同一の2行メソッドとして重複し、22箇所から呼ばれていることが判明。Railsの`belongs_to :xxx, touch: true`オプションがまさにこの用途の標準機能であり、これを使えば5つの重複メソッドと22箇所の呼び出しをまるごと削除できる、とClaudeから提案。今回のトランザクション化とは別課題として「あとでやるリスト」に追加

## 2026-09-07(続き) Bパターン3/3完了、トランザクション化の本体終了
- 最後の1箇所、`participants_controller.rb#create`をトランザクション化。ここは`@participant.save`(`save!`ではない)がfalseを返すことで失敗を知らせる作りだったため、単純にtransactionで包むだけでは自動ロールバックされない(Railsは例外か明示的な`ActiveRecord::Rollback`でしかロールバックしない)。`participantSaved = @participant.save; raise ActiveRecord::Rollback unless participantSaved`という形で、バリデーション失敗時も明示的に道連れロールバックするよう実装
- 検証:Participantのバリデーション失敗(aka空、まさに過去のヒュー・グラント重複バグと同じ失敗シナリオ)を意図的に起こし、Actorが1件も残らず、Castingのactor_id/temp_actor_nameも元の状態に完全復元されることを確認
- これで**Bパターン3つ(actors_controller.rb#register、castings_controller.rb#register、participants_controller.rb#create)すべて完了**。当初計画していたトランザクション化プロジェクトの本体は終了

## 2026-09-07(続き2) Cパターンの深掘りから、takeOutThatdayのGET副作用バグを発見・修正・大掃除
- Cパターン(Thatday系)の実態を洗い出したところ、`resetDate`/`takeOutThatday`の呼び出しが5controller・9箇所(appreciations/media/rekords/works各create+update、participants#update)に散らばっており、「1つの長いtransaction」ではなく「同じ形の小さな修正が広く分散している」形と判明。深刻度は低い(親保存失敗時に残るのは空のThatdayだけ)と確認し、今回は着手見送りで合意
- ユーザの質問「今、浮いているThatdayはどれくらいあるか」がきっかけで、全参照列(works.release_date_id/participants.birth_day_id・death_day_id/appreciations.saw_day_id/rekords.rekorded_day_id/media.bought_day_id)と突き合わせて調査したところ、**3591件中1150件(32%)が浮遊**という想定外の規模が判明
- 内訳を見ると1003件(87%)が完全に空("UNSET")、残り147件は実際に日付が入っていた。空の1003件の出所を追ったところ、**`takeOutThatday`が編集画面を開くだけ(GETリクエスト)で、日付未設定なら空のThatdayを作って保存してしまう**という設計そのものが主因と判明。フォーム側の`hidden_field_tag :release_day_id, @release_day.id`が表示時点で実在する`id`を必要としたため、というのが理由(`works/_form.html.erb`・`participants/_form.html.erb`で確認)
- ユーザ自身「確信犯だったのかな」と振り返り。実際に調べると、`resetDate`(フォーム送信時に呼ばれる方)には既に「idが空なら新規作成する」という分岐が用意されており、`takeOutThatday`側がGETで保存しなくても、POST時にresetDateが正しく面倒を見てくれることが判明。「表示用にデータを持ちたい」ことと「DBに保存してidを確定させる」ことを同じ問題として扱ってしまっていた、というのがユーザの自己分析
- `takeOutThatday`を修正:idがないときは`Thatday.new`を保存せず、表示用の値(`certainly = UNSET`, `use`)だけセットして返すように変更。`rails runner`で、修正後は呼び出し単体ではThatday件数が増えないこと(`persisted?`もfalse)、`resetDate`(送信相当)では従来通り正しく1件作成されることを確認
- 掃除の段になって、実は**裏メニュー(`thatdays_controller.rb#delete_all`)に、まさにこの浮遊Thatday一覧・一括削除機能が既に実装済み**だったことが判明。ユーザ自身「確信犯だったのがはっきりしました」と苦笑い。中身の有無(空か否か)を区別せず全部消す仕様だったため、147件の日付入りレコードを先に見るか相談したが、「今更どの親に戻すか分からないので見ても仕方ない」とユーザが判断し、既存の一括削除機能でそのまま実行することに決定
- 実行時、ブラウザ側はタイムアウト表示になったが、サーバー側の処理自体は完了しており(`Thatday.count`が3591→2441)、その後の再調査で浮遊件数0件を確認。実機の200応答・ログ無エラーも確認済み
- 雑談:「ActiveRecordのオブジェクトとして値を持つこと」と「DBの世界で行として存在すること」は別レイヤーなのに、当時はそこが地続きに見えていた、というユーザの振り返り

## 2026-09-09 運用テストを実施、ついでにActor側のCharacter未削除バグを発見・修正・大掃除
- Claude BrowserペインでオーナーPINログインし、実際にアプリを操作して運用テストを実施。ブラウザペインはWindows側アプリの右サイド(地球儀アイコン)から出せることをユーザが発見
- `participants_controller.rb#create`のロールバック検証を試みたが、`Participant`の検証は`aka`必須のみで、それは`create`アクションの手前のガード節で確実に弾かれるため、**実UIからは`@participant.save`が失敗する場面自体が存在しない**と判明。「わざとcasting_idを壊れた値にして例外を起こす」案も「運用テストの範囲を超えている」とユーザから却下され、正常系の確認に方針転換
- 実機で正常系を確認:①`participants_controller.rb#create`(作品の仮名俳優を本登録、実在するCasting#6「クローディーヌ・オージェ」で実施、Actor+Participant作成・Casting紐づけ成功)②`castings_controller.rb#register`(J・K・シモンズを実在の作品に追加)③`actors_controller.rb#register`(J・K・シモンズを仮作品名で追加)④`takeOutThatday`の修正(新規登録画面を開いて日付を入れずに離脱してもThatday件数が増えないことを実地確認、2443件のまま変化なし)
- テストデータの後片付け中に**別の実バグを発見**。`actors_controller.rb#destroy`経由でCastingを削除しても、対になる`Character`が削除されずに残ることが判明。原因を追うと、`Character#isOtherRefered(currentCastingId)`が`Casting.where.not(:character_id => currentCastingId)`という、`self`を一切使わない誤った絞り込みになっており、常にtrueを返す(=常に「他から参照されている」と誤判定し続ける)バグだった。これは`castings_controller.rb#destroy`側の既存チェックも同じく機能していなかったことを意味し、Claude Browserの`data-confirm`ダイアログ自動キャンセル問題(JSでdata-confirm属性を外して回避)を乗り越えて両方の`destroy`経路で手操作再現に成功
- ユーザが症状の心当たりを尋ねたので、「粋なセリフ(nifty_words)を書き溜めたキャラクターの出演を取消して登録し直すと、古いCharacterが参照不能なまま残り、新しいCharacterはまっさらになる」というシナリオを提示。ユーザ自身は取消の記憶はないとしつつ、Trelloの過去の違和感メモと後で突き合わせてみるとのこと
- `Character#isOtherRefered`を修正(`self.id`を正しく使い、`currentCastingId`は`:id`列と比較するよう訂正)。`actors_controller.rb#destroy`にも`castings_controller.rb#destroy`と同じ後始末ロジックを追加。両方とも実機で再現→修正→再検証を実施し、修正後は両経路ともCasting・Character双方が正しく削除されることを確認
- 実データを調査したところ**83件の浮遊Character**(参照するCastingが1件もない)が見つかった。「ジェームズ・ボンド」等、実際の007作品群の中で使われていたキャラクターも含まれていた。ユーザの希望でpgAdmin用のSELECT文(NOT EXISTS版、および同名キャラの現役作品を横に出す拡張版)を提供。最終的に「一括削除できるならお願い」とのことで、Claude側で全83件を削除し、浮遊件数0件・アプリ正常動作を確認
- 雑談:「controllerのprivateメソッドだと境界が曖昧になる」に続き、今回は「これを除外しなきゃ、と焦って絞り込み条件を書き間違えた」「Actor側はコメントだけ残して力尽きていた」というユーザ自身の当時の心境の振り返り。トランザクション系のテストについては「自動テスト・目視・正常系の実行くらいで諦めるしかない」という結論で合意

## 2026-09-13(続き) 「人物一覧が重い」の傾向調査(本格対応は次回、今回は見るだけ)
- ユーザから「他でもタイムアウトが多く、生SQLで前処理して凌いでいる箇所が多々ある。belongs_to/has_manyのやり直しは今回はしない前提で、今の設計のままできる範囲を見ておきたい」との依頼
- 調査して見つかった典型例:
  - **`participants/index.html.erb`**:1ページ10人、各行で`Casting.each_by_work_order(actor_id)`(参加者ごとに1クエリ)→各キャスティングごとに`showWorkAkaWithLinkTagByCasting`が`Work.find`、`showCharacterName`が`Character.find`を個別実行という多重N+1。出演作の多い俳優が混ざるとページ全体で数百クエリになり得る、最有力候補
  - **`works_controller.rb`の絞り込み検索(#narrow)**:配役名・俳優名検索の2系統が`Work.all.each { Casting.where(work_id: ...).each { ... } }`という全作品×全キャスティングの二重ループをRubyで実行(仮俳優名検索の系統だけ`find_by_sql`で1クエリ化済み)。検索を使うたび実質全件スキャンになる、こちらもタイムアウトの有力候補
- 当初「`Work.buildWorkId2NameList()`等の生SQLで1回のJOINにまとめてハッシュに詰める、という既存パターンが正解」と説明したが、ユーザから「生SQLは辛すぎて力尽きた、というのが本音」と訂正あり。本質は「1回のJOINで済ませる」ことであって生SQLである必要はなく、**同じ効果はRailsの`includes`(関連付けの一括読み込み)でずっと楽に書ける**と整理し直した
- 好都合なことに、今回のtouchParentシリーズで`Casting belongs_to :work, :actor`が既に追加済みのため、`Casting.where(...).includes(:work)`と書くだけで`Work.find`のN+1は解消できる見込み。`character_id`側は`belongs_to :character`がまだ無いので、そこだけ小さく1つ追加すれば揃う(全体書き直しではなく1つ足すだけ)
- **次回の本格対応方針**:①`participants/index`のCasting取得に`.includes(:work, :character)`(character分は`belongs_to`を1つ追加してから)を効かせてN+1を解消、②`works_controller.rb#narrow`の配役名・俳優名検索2系統を、仮俳優名検索と同じ1クエリ(JOIN)方式に揃える。生SQLではなくActiveRecordの`includes`/`joins`で書く方針

## 2026-09-14 N+1解消の本格対応(1回目):人物一覧・作品絞り込み検索
- 前回の傾向調査を受けて実装。生SQLではなく、今回のtouchParentシリーズで追加済みの`belongs_to`を活かして`includes`で書く方針で進めた
- `Casting`に`belongs_to :character, optional: true`を追加(`:work`/`:actor`は既存)。`Casting#getCharacterName()`・`application_helper.rb`の`showWorkAkaWithLinkTagByCasting`/`showCharacterName`を、`Work.find`/`Character.find`の直接呼び出しから`casting.work`/`casting.character`(関連経由、preloadが効けば追加クエリなし)に変更。この2ヘルパーは`participants/index`以外に`castings/_castingTable`・`castings/import`・`works/index`の仮登録一覧でも使われており、いずれも安全かつ恩恵を受ける変更と確認
- `participants_controller.rb#index`:表示中10人ぶんの`actor_id`をまとめて`Casting.where(actor_id: [...]).includes(:work, :character)`で1回取得し、`group_by(&:actor_id)`でハッシュ化。ビュー側は`Casting.each_by_work_order(participant.actor_id)`(1人1クエリ)を`@castingsByActorId[participant.actor_id]`の参照に置き換え。`@castingWithTempActors`にも`includes(:work, :character)`を追加
- `works_controller.rb#narrow`:役名検索・俳優名検索の2系統が`Work.all.each { Casting.where(work_id: ...).each { ... } }`という全作品×全キャスティングの二重ループだったのを、`Character.buildId2Name()`/`Participant.buildActorId2Aka()`で作った名前ハッシュを先にRubyでフィルタし、該当する`character_id`/`actor_id`だけを使って`Casting.where(...).distinct.pluck(:work_id)`で1回引く形に書き換え
- 検証は`rails runner`+`ActiveSupport::Notifications`で実クエリ数を直接計測する方式を採用(セッション依存のcurlナビゲーションより確実と判断)。結果:
  - 人物一覧(出演75件のロバート・ボーンを含む10人ページ):**189クエリ→3クエリ**
  - 作品絞り込み(俳優名「ボーン」検索、全3500件超をループしていた側):**3504クエリ→3クエリ**(約1168倍)
  - 役名検索(「チャルマース」)・俳優名検索(「ボーン」)とも、新旧ロジックが完全に同じWork ID集合を返すことを別途検証し、性能改善のみで結果が変わっていないことを確認
- 実機でも、ロバート・ボーンの人物照会行(荒野の七人・ブリット〈チャルマース〉・タワーリング・インフェルノ等)が正しく表示されること、役名/俳優名それぞれの絞り込み検索が正しい件数を返すことを確認。works/participants/media全ページ200、ログにも異常なし
- 続けて、残っていた小さめのN+1(`Thatday.find(birth_day_id)`/`Thatday.find(death_day_id)`が1人2クエリ、`showParticipantRefletThumb`内の`Relativelink.where`が1人1クエリ)も同じ要領で解消。`index`アクションで`@thatdaysById`(id→Thatday)、`@refletUrlByParticipantId`(participant_id→リフレットURL)をそれぞれ1回のクエリで作り、ビュー側は`Thatday.find`/`showParticipantRefletThumb(participant.id)`をハッシュ参照に置き換え。`showParticipantRefletThumb`はURLを直接受け取る形に単純化(呼び出し箇所はここ1箇所のみ確認済み)
- 検証:同10人ページで27クエリ→2クエリ。ショーン・コネリー(id=289、リフレット画像あり)のサムネイルが正しいURLで描画されることを実機確認
- 一方で、「人物検索ダイアログが開いてから入力できるまでくるくる待たされる」という別件の報告があり調査。原因はSQLではなく、`showParticipantRefletThumb`が表示する写真がeiga.com/Amazon画像CDNの**外部URLを直接埋め込んでいる**(ローカル保存・キャッシュなし、640pxのフルサイズ)ことによるブラウザ側の外部画像読み込み待ちの可能性が高いと判明。Calypsoからは対象ホストへ疎通できずこちらでは実測できないため、実測にはClaude Browserペインでの確認が必要。**ユーザの判断でこの件は保留、次回以降に持ち越し**
- 続けて「他に恐ろしく遅いのがあったはず」と`castings#index`(トップバー裏メニューの「配役リスト」)を調査。全キャスティング(現在4987件)を**ページングなしで丸ごと描画**し、1件ごとに`Work.find`を実行(約5000クエリ+5000行描画)という、今日の中で最も重い箇所だった
- 削除前に中身を一緒に確認。ビューは「作品未登録」「人物未登録」「整合済み」「全件」の4段組で、データ整合性の点検用ページだったと判明(ユーザ推測:「SQLを書かずに見た目で参照の不整合を発見しようとしたのでは」)。加えて`@workCastings`という変数がどのビューからも参照されておらず完全に死んでいることも発覚
- 削除前の最終確認として実データを覗いたところ、2つの実态が見つかった:①`work_id`だけ空の9件(うち5件は同一actor_id、2021-06-28に同日登録、作品登録だけ漏れている)、②`actor_id`が空のまま同じ仮名で14〜23回も繰り返し登録されている人物(ヒュー・フレイザー、デスモンド・リュウェリン、ロイス・マクスウェル等、シリーズ物の常連と思われる)。ユーザの説明:出演者の「セット取込」機能はシリーズを最初から追う分には便利だが、007のように後からシリーズ化しようとしたり、キャラクタ据え置きで俳優だけ交代する場合にこの不整合が生じる。セット機能を別オブジェクト化するのは割に合わないため、**今の不整合は手作業で手当てする方針**、機構自体は変更しない
- このページはもう不要と判断(「とても人が目で追えるものではありません」「テーブルの中を見るのが一番」)。`resources :castings`から`index`ルートを除去(`except: [:index]`)、コントローラーの`index`アクション、ビュー(`index.html.erb`/`_castingTable.html.erb`/`index.json.jbuilder`)、トップバーの「配役リスト」リンクを削除。調査の副産物として、`show`アクション(`@casting`未設定で訪問すると即クラッシュする壊れた状態)と`new`/`create`(`create`はコメントアウトされたまま)も丸ごと死んでいることが判明したが、**「他にも死んだCRUDがありそうなので今回はindexだけに留める」とユーザ判断、show/new/createは今回は触らず**
- 実機確認:`/castings`は404(削除確認)、works/participants/media/works showは全て200、ログにも異常なし。`edit_casting`(作品照会の「変更・取消」から使う現役機能)は影響なし

## 2026-09-17 裏メニュー3ページ(登場人物・俳優・入手記録)にページング追加
- 前回の宿題「`characters#index`/`actors#index`/`rekords#index`(全件時)にページングを追加」を実施
- **`characters#index`**:ページング追加に加え、ビュー側に隠れていた別のN+1を発見・解消。各行で`Casting.find(character.casting_id).getActorNameBoth()`を呼んでおり、その`getActorNameBoth`内部でも`Participant.where(:actor_id => ...).first`を呼ぶという二重の per-row クエリだった(全3409件を表示しようとすると最大で1+3409×2クエリ相当)。`Participant.buildActorId2Aka()`で事前にハッシュ化し、新設した`showActorNameBothFromHash`ヘルパーで同じロジックをハッシュ参照だけで再現。同じ`queryBuildForCharacterJoinCastingsAndWork`を使う`listWords`(ナイスなセリフ一覧)にも同一のN+1があったため、こちらはページングは追加せず(nifty_words絞り込みがRuby側で行われておりページング設計が別途必要なため据え置き)N+1のみ解消
- `find_by_sql`はActiveRecordのRelationを返さないため`.paginate`が使えず、`WillPaginate::Collection.create(page, per_page, totalCount) { |pager| pager.replace(rows) }`で手動パジネーションを構築するパターンを採用(3ページとも共通)。件数は元のSQLをサブクエリにした`SELECT count(*) FROM (...) AS sub`で取得、本体クエリには`LIMIT`/`OFFSET`を追記
- **`actors#index`**:こちらはビュー側に元々N+1が無く(必要なデータがすべてJOIN済みSELECT列に入っていた)、ページング追加のみで完了
- **`rekords#index`**:`work_id`指定時(1作品分、少数)はページング対象外のまま、全件表示時のみページング追加。ビューの`will_paginate`呼び出しも`@work.blank?`で分岐しガード
- 実機検証:3ページとも200、ページ送りリンクの最終ページ番号がDBの実件数(characters 3409件→341ページ、actors/castings基準4991件→500ページ、rekords 3264件→327ページ)と一致することを確認。`rekords?work_id=1`(スコープ済み・非ページング分岐)にページングウィジェットが出ないことも確認。俳優名・作品名等の表示内容も実データで正しいことを確認。works/participants/media含め全ページ200、ログにも異常なし
- 続けて、今日のN+1修正から派生した設計相談。①`Actor belongs_to :participant`(逆)は`has_one`で既にあるが`Actor`に`has_many :castings`が無く、`Participant`には`belongs_to :actor`すら無いため、`actor_id`経由の手作業の逆引きが実は20箇所以上・8ファイル(casting.rb/participant.rb/work.rb/actor.rb/works_controller.rb/actors_controller.rb/application_helper.rb)に散らばっていることが判明。`Actor#getParticipantAka()`が`has_one :participant`をすでに持ちながら使わず`Participant.where(:actor_id=>...).first`と再び手で逆引きしている例もあり、「関連付けの不在は繰り返し手作業の逆引きを誘発する」ことを実例で確認
- ②`Participant`/`Actor`/`role`設計の反省として、「役割が増える前提ならどう設計すべきだったか」を相談。結論:役割には2種類あり、タグだけで済む役割(監督・プロデューサー、今回作った`Credit`がまさにこの型)と、固有の構造化データが要る役割(俳優、`Casting`のキャラクタ・credit_order)を分けて考えるべきだった。`Casting`専用テーブル自体は正しいが、`Participant`を汎用の人物テーブルとして最初から扱っていれば`Actor`という中間テーブルは不要で、`Casting belongs_to :participant`を直結し`actor_id == 0`という番兵値も不要だったはず、という整理で合意(MovieClipper自体を今から直す話ではなく、次の新規アプリ・Rummy1向けの教訓として記録)
- **今回の対応方針:関連付け(`Actor has_many :castings`、`Participant belongs_to :actor, optional: true`+`has_many :castings, through: :actor`)の追加自体は次回実施。20箇所以上ある既存の手作業コードを新しい関連付けに書き換える作業は今回もやらず、機能追加や改修のついでに徐々に是正していく方針**。`Participant.actor_id`の番兵値`0`は`belongs_to`の`optional: true`だけでは救えない(nilではなく実在しないid)ため、書き換える際は引き続き`actor_id != 0`のチェックを残す必要がある

## 2026-09-19 Actor/Participantに関連付けを追加(定義のみ、既存コードは書き換えず)
- 前回合意した通り、`Actor has_many :castings, foreign_key: :actor_id`、`Participant belongs_to :actor, optional: true` + `has_many :castings, through: :actor`を追加。`Participant`側には、`actor_id`の番兵値0は`belongs_to`の`optional: true`だけでは救えない(nilではなく実在しないidを探しに行く)ことを明記するコメントも添えた
- `rails runner`で実データ(ロバート・ボーン、75キャスティング)を使い、`participant.castings.count`/`actor.castings.count`が手動クエリと同じ75件を返すこと、`actor.participant.aka`が正しく引けること、`actor_id = 0`(番兵値)の参加者で`.actor`が例外を出さずnilを返し`.castings`も空配列を返す(クラッシュしない)ことを確認
- 既存20箇所以上の手作業の逆引きコードは、合意通り今回は書き換えていない。works/participants/media/characters/actors/rekords全ページ200、ログにも異常なし
- 次に新しくコードを書く/たまたま触る機会に、この関連付けを使って書けるようになった状態。ゴールデンハンド的に一括置換する予定は無し

## 2026-09-19(続き) 浮遊Thatday1件を発見・削除、そして「日付リスト」の設計をユーザ自身が習作
- 「裏メニュー全体の棚卸し」に着手する前に、ユーザが自ら「日付リスト」ページを開いて浮遊Thatdayを1件発見。調査すると`id=4819`(REKORDED_DAY、実日付あり、2026-09-10 05:32:05作成)で、直後の26秒後に作られた別のThatday(id=4820)は今も正しく参照されている一方こちらだけ孤立していた。原因はほぼ確実に、09-10のtouchParentシリーズでRekordの`save!`/`destroy`によるtouch連鎖を`rails runner`で検証した際の後片付け漏れ(`Rekord#destroy`は自分のThatdayまでは道連れにしない設計のため、テストで作って消したRekordのThatdayだけが取り残された)。1件だけなので削除し、浮遊0件に復帰
- この流れで、5つの裏メニュー項目(作品+出演者ダウンロード・入手記録・俳優リスト・関連リンクリスト・日付リスト)の多くが「やればできるが関連・従属もincludesも使っていない無駄なもの」と気づいたユーザが、「日付リスト」を題材に**自分で**改善設計を練る「習作」を宣言。今回のセッション全体(N+1解消・関連付け追加)の総仕上げとして、Claudeは前提知識の提供と設計レビューに徹する分担で進行
- 現状把握として`thatdays_controller.rb`の`index`(全2520件表示、ビュー内で`thatday.getReferedRecord()`を2ループ×1行ごとに呼ぶ、最大5000クエリ強のN+1)と`delete_all`(同じ「浮遊判定」を6本の生SQL JOINで**別ロジックとして再実装**、まとめて一括削除)の中身をコードで提示。同じ「浮遊か否か」の判定が2箇所で別々に実装されているという構造上の重複も発見
- ユーザが自作した設計メモ(`Thatdayの改善方法.txt`)をレビュー。的確な指摘が2つ:①「delete_allのJOIN一覧になぜか日本リリース日(J_RELEASE_DAY)が無い」→調査の結果、`Work.release_date_id`は1列のみでRELEASE_DAY/J_RELEASE_DAY兼用のため実害なしと判明。②基準日(BASED_DAY)の扱いが`getReferedRecord`(本当に参照されているかを問い合わせ)と`delete_all`(自分のuseがBASED_DAYかどうかだけを見る、参照の有無は不問)とで意味論が食い違っていることを発見——ただし現在BASED_DAYのThatdayは0件のため実害なしと確認
- 改善案の骨子(ユーザ自身の設計):`Thatday`側に参照される各テーブルへの逆向き関連(`has_one :work`/`has_one :born_participant, class_name: "Participant", foreign_key: :birth_day_id`/`has_one :died_participant, ...`/`has_one :appreciation`/`has_one :rekord`/`has_one :medium`)を用意し、`use`による場合分けをせず一括`includes`、コントローラで「参照ありグループ」「浮遊グループ」に振り分けてページングし、ビューは印刷だけにする。`delete_all`も同じincludesベースの判定に統一
- 質疑応答で「関連名(has_one/belongs_toの:シンボル)はクラス名ではなくメソッド名であり、名前とクラス名/外部キー列名が一致する素直なケースでは`class_name`/`foreign_key`の指定を省略できるだけ」という、Railsの`Convention over Configuration`の本質に本人が自力でたどり着く良いやりとりに。次回、実際のコード実装から再開

## 2026-09-20 「日付リスト」の設計をユーザ自身で仕上げる。has_one/belongs_to/入れ子includesの深掘り
- 前回の続き。まずユーザから「includes/先読みの動作を実際にログで見せてほしい」というリクエストがあり、`rails runner`で実演:①`.where(...).includes(...)`と書いた時点(まだ何も実行されない)、②`.to_a`で確定させた瞬間(先読み含め必要なクエリが一括発行される)、③その後ループ内で関連メソッドを呼んでも追加クエリが一切発生しない、④`includes`無しで同じことをすると1行ごとにクエリが発生する、の4段階を`development.log`の実際の出力で対比。ActiveRecord::Relationの遅延評価(書いた時点では実行されず、`.to_a`/`.each`等で確定させて初めて実行される)と、`includes`による先読みキャッシュ(一度先読みされれば、その後のアクセサ呼び出しは追加クエリを伴わない)という、2つの別々の"遅延"概念を切り分けて説明
- ユーザが自分で`Thatday`モデルと`ThatdaysController#index`のコードを実際に書いてきて(`masterForIncludes/02_howToCheckFloatingThatdays.rb`)レビュー。`has_one :work`/`:born_participant`/`:died_participant`/`:appreciation`/`:rekord`/`:medium`と`getPreloadedReferedRecord`は的確。入れ子`includes(appreciation: :work, rekord: :work)`も、既存の`belongs_to :work`(touchParentシリーズで追加済み)をうまく利用できていた
- 質疑応答で概念的な誤りを1つ訂正:「入れ子」という言葉から「Thatdayに`work`/`rekord`等が直属し、`rekord`にさらに`work`が直属する」という所有関係の話だと誤解を招く説明をしてしまい、ユーザから「Rekordこそがthatdayに属し、Rekordはworkにも属しているのでは」という正しい指摘を受けて訂正。**`belongs_to`は外部キー列を持つ側を指す語であり、従属関係は参照の向き(外部キー)そのもの**。「入れ子」という呼び方は、データの所有関係とは無関係な、`.includes(a: b)`というRubyのハッシュ記法上の構文的な入れ子構造(見た目)を指しているだけ、と整理し直した
- 派生質問への回答:①`Work`だけ`released_`のような接頭辞が無い理由は、`Participant`は`birth_day_id`/`death_day_id`の2列でThatdayを参照するため名前衝突を避ける必要がある(命名は義務)のに対し、`Work`は`release_date_id`1列だけなので衝突が起きようがない(命名は任意のスタイル)という違い。②逆参照(`Work has_many :rekords`)しか無く`Rekord belongs_to :work`が無かったら、`includes(rekord: :work)`という入れ子は書けない(関連は「辿ろうとする側」に宣言されている必要があり、逆側の知識だけでは辿れない)ことを確認
- ページング設計は、当初検討していた「有効/浮遊を両方ページングし`param_name`で衝突回避」という案から、**ユーザの判断で「浮遊側は本来ゼロ件想定の点検用途なのでページングせず全件表示、有効側だけ通常通りページング」に単純化**。過去のような大量発生時は`delete_all`の一括削除で対応する前提
- `delete_all`の設計も議論。「ビューで確定した浮遊idリストをそのまま渡して削除する」案と「delete_all側で再度観測し直す」案を比較する中で、ユーザ自身が「HTTPリクエストが変われば先読みキャッシュは消えている(別リクエストなので当然)ので、再確認するなら結局同じincludesをもう一度書く必要がある」ことに自力で気づき、**再確認は諦めて、ビュー側で確定した内容をそのまま信じて削除する(確認ダイアログのみ)方針に決定**
- 今回はここまでで実装(表示側)に戻る。`delete_all`の実装は次回以降

## 現状・次回はここから



- **前回の宿題(運用テスト)は完了**。トランザクション化3箇所・takeOutThatday修正ともに実機で確認済み、副産物としてCharacter未削除バグも修正・掃除済み

## 2026-09-10 touchParentシリーズ、4/5完了。雑談からRailsのtouch史とbelongs_to不足の自己分析、副産物でRekordフォームの6箇所バグも発見・修正
- `belongs_to :xxx, touch: true`への置き換えに着手。まず`Appreciation`(`work_id`)、`Casting`(`work_id`、2020年11月にコメントアウトされたまま6年放置されていた`#  belongs_to :work`を有効化。git archaeology(`git log -S`)でその経緯を調査したが、特に問題があって取りやめた形跡はなく「一度書いてみたが何が嬉しいか分からず戻した」程度の推測に留まった)、`Rekord`(`work_id`、既存belongs_to無し)、`Relativelink`(work_idとparticipant_idのどちらか一方だけ入る作りのため、両方`optional: true, touch: true`で追加し、if/elseの分岐をまるごと置き換え)の4モデルを完了。いずれも`touchParent`呼び出しと専用privateメソッドを削除し、`save!`/`destroy`だけで自動的に親がtouchされることを実機・rails runnerで確認
- 雑談: Railsが`touch: true`を持つ理由(本来はフラグメントキャッシュのキー無効化のため、俗に「ロシアン・ドール・キャッシング」と呼ばれる、DHHらがRails4前後で推した設計。子の変更を親のキャッシュキーに波及させる仕組み)を説明。ユーザの「お奨め順」機能(間接的にでも最近触られた作品を上に出す)は、Railsが解決したかった課題の別の応用だったという類似性の話に発展
- ユーザが「そもそもこのアプリ全体、belongs_to/has_manyがほとんど使われていない」ことに気づき、touchだけでなく関連付け自体をきちんと書き、`Model.find(id)`を減らすリファクタリングも要るのでは、と提起。規模とリスクが全く別物であることを説明し、「touchParentシリーズは touch目的のbelongs_to追加に留める」「関連付け整備とfind削減の全体リファクタリングは、今後の開発の課題として別枠で温存し今回は着手しない」で合意
- `Rekord`のテスト中、`rails runner`で実在レコード(id=100)の`temp_medium_name`を書き換えたまま戻し忘れるミスがあり、ユーザに指摘されて発覚。幸い`medium_id`が設定済みのレコードだったため表示には影響していなかった(`setMediumName()`の仕様上、medium_id優先でtemp_medium_nameは無視される)が、値を`nil`に戻して是正。使い捨てレコードでのテストと、実レコードの一時的な書き換えテストとで、後片付けの意識が抜けやすいという教訓
- **副産物の発見**: 上のテストがきっかけで、ユーザが「Rekordの編集でプルダウンがデフォルトに戻る」という新しい実バグを報告。`rekords/_form.html.erb`を確認したところ、**6箇所**(language/super_language/density/condition/play_time/position)が同じパターン(既存値を見ずに固定デフォルトで上書き)のバグを抱えていた。特にplay_time/positionは`options_for_select`の選択デフォルトではなく`form.number_field`の`:value`に固定値を直書きしていたため、Railsの自動値表示機能そのものを潰していた、より直接的な形。6箇所とも`既存値.presence || デフォルト値`の形に修正し、編集時(既存値表示)・新規登録時(デフォルト値)の両方をレンダリング検証、実機確認も完了
- ユーザの自己分析:「アイデアが次々浮かび、Railsがうまく応えてくれるので、やりたいことが爆発して手が回らない、似たようなコードがあちこちにあるので『やったつもり』になる」という、この一連のバグ群に共通する背景の振り返り

## 2026-09-10(続き)〜2026-09-11 touchParentシリーズ完走、Credit機能(監督・プロデューサー記録)新設、participants未使用列の整理
- **touchParentシリーズ完了**:最後の1箇所`actors_controller.rb`(3箇所、Participantをtouch)を実装。CastingはParticipantに直結する列を持たず`actor_id`経由の間接参照になるため、`Casting belongs_to :actor, touch: true` + `Actor has_one :participant, foreign_key: :actor_id` + `Actor`に`after_touch { participant&.touch }`という形でActor→Participantへの逆方向連鎖を実現。これで5controller・22箇所の重複`touchParent`メソッド/呼び出しをすべて`belongs_to touch: true`宣言に置き換え完了
- `rails runner`でRekord編集フォームの検証をした流れから、`media/_form.html.erb`と同種の「既存値を無視してデフォルトに戻す」バグが`rekords/_form.html.erb`にもあることは前回発見済みだったが、修正自体もこのタイミングで完了・実機確認済み
- 別課題として温存していた「`participants`テーブルの未使用列・role列・377行目の整理」に着手しようとしたところ、ユーザから「監督や有名プロデューサーは今、作品のtagsノートに書くだけで済ませていて、監督で作品を横断的に辿れない。DIRECTOR/PRODUCERくらいは実現できないか」という提起があり、**単なる整理ではなく新機能追加**に方針転換。スコープはユーザの意向で「記録だけでよい、Actorほどのフル機能(相互参照・出演作一覧等)は不要」と明確化
- 設計は既存の`Participant`(人物)をそのまま流用し(俳優と兼任してもよい設計)、`Work`と`Participant`を直結する新モデル`Credit`(名称は「Executive」案も出たが最終的に「Credit」に決定)を新設。`role`カラムに既存の`Role::DIRECTOR`/`Role::PRODUCER`定数(以前から定義だけあり未使用だった)を利用。マイグレーション・モデル・ルーティング(`credit_add`/`credit_register`、既存の`casting_add`等と同じパターン)・コントローラー(`add`/`register`/`destroy`)・ビュー(`credits/add.html.erb`)を新設し、作品照会画面(`works/show.html.erb`)に「スタッフ」欄を追加
- 実装後の実地テストで2つのバグを発見・修正:①新設した`credits/add.html.erb`の追加フォームが`collection_select(:credit, "participant_id", ...)`という名前空間付きの生成をしており、コントローラー側は`params[:participant_id]`とフラットに読んでいたためフィールド名が一致せず、追加操作が常に無言で失敗していた(`select_tag :participant_id, ...`に変更して解決)。②新しい「スタッフ」欄がCSS Grid(`works.scss`、行番号を手動採番する固定レイアウト)上に対応する行定義がなく画面に現れていなかった(`grid-template-rows`を12行に拡張、`nav-left`/`nav-right`のスパン範囲・links行の採番をずらして解決)
- ユーザが実データ(007/ゴールドフィンガーの監督ガイ・ハミルトン、007は殺しの番号の監督テレンス・ヤング)を登録して動作確認する過程で、Participant一覧の「役割」表示が新規登録者も含めて全員「俳優」になってしまう既存バグが発覚。原因は`Participant#getRoleList()`が`actor_id.present?`だけで俳優判定しており、「まだ俳優でない」ことを示す番兵値`actor_id == 0`(`0.present?`はRubyでは`true`になる)を除外していなかったため。`actor_id != 0`の条件を追加し、あわせて`Credit`テーブルから`DIRECTOR`/`PRODUCER`等の役割も正しく列挙するよう書き換え、実機で俳優・監督それぞれ正しく表示されることを確認
- 上記の一連の作業が完了したところで、**当初の目的だった`participants`の未使用列削除**にようやく着手。事前に`character_id`/`director_id`/`producer_id`/`distributor_id`/`author_id`/`player_id`/`role`の7列すべてについて、書き込み箇所ゼロ・実質的な読み込み箇所ゼロ(似た名前の`castings.character_id`は別テーブルの現役カラムで対象外)であることをコード全体の`grep`で確認した上で、マイグレーションで削除。`participants_controller.rb`の`permit`リストと`_participant.json.jbuilder`の属性リストからも該当項目を除去し、377行目の`if newRole == Role::ACTOR`分岐(`previous_changes[:role]`が常に配列を返すため構造上一致し得ず、実行されたことのない死んだコードと確認済み)を削除。実機・ログとも異常なし
- ユーザから「頭出しの次々飛び直したい操作感」の要望は取り下げの申し出があり撤回(辞書順でしか頭出しできないため意味がなくなったとの判断)

## 2026-09-12 yomi/aka列をCOLLATE "ja-x-icu"化、長年の「ヴ」ワークアラウンドを全廃
- 長く温存していた「yomi/aka列のICU照合順序変更」に着手。事前調査で`ja-x-icu`/`ja-JP-x-icu`がPG16(2026-09-11に16.15へ更新済み)で利用可能なこと、対象列(`works.aka`/`yomi`、`participants.aka`/`yomi`)にインデックスが張られていないことを確認
- 実データで現行照合順序(glibc `ja_JP.utf8`)とICUの並び順の差分を検証したところ、想定していた「ヴ」問題だけでなく、**「ジェ」「シェ」のような外来音の拡張仮名も軒並みICUのほうが自然に整列する**ことが判明(例:「ジェイソン・ボーン」がサ→シ→シェ→ジェ→ジの正しい位置に来る)。数字・アルファベット・かなブロックの境界も壊れないことを確認した上で実行
- マイグレーション([20260912000001_add_icu_collation_to_yomi_and_aka.rb](db/migrate/20260912000001_add_icu_collation_to_yomi_and_aka.rb))で4列に`ALTER TABLE ... ALTER COLUMN ... TYPE varchar COLLATE "ja-x-icu"`を適用。列自体が正しい照合順序を持つようになったため、過去に個別に貼っていた`translate(yomi, 'ヴ', 'ウ')`ワークアラウンドが全箇所で不要になり、21箇所(`participant.rb`1、`works_controller.rb`/`participants_controller.rb`各3、`application_helper.rb`14)すべて削除・簡略化
- 実機検証:頭出し(`/works/pointAt`)で「ヴァン」→42ページ(ASC)/308ページ(DESC、いずれも過去の`translate`版と完全一致)、新たに「ジェイソン」→219ページで実際に「ジェイソン・ボーン」が存在することも確認。ALPHABETICAL next/prior対称性(id 2869/2870のキム・ポッシブル同名ペア)も従来通り正しく往復。キャスト追加画面の人物プルダウンで「ヴィン・ディーゼル」がウィレム・デフォーの直後に正しく来ることも確認。ログ・全ページ200も確認済み
- これで「さよならSQL」エッセイの元ネタでもあった「ヴ」問題は、ハックではなくDB側の照合順序で解決できることが分かった
- **ただし、これで手放しの解決ではないことが直後に判明。** 昨夜ユーザ自身が監督名(ジョン・マクティアナン/ジョン・スタージェス/ジャン＝ピエール・メルヴィル/ジェームズ・キャメロン)を手入力していたときの「挿入位置が悩ましかった」という感想をきっかけに調べたところ、`白川由美`(yomi:シラカワユミ、清音)が、旧glibcでは321位(ジ系より前)だったのに新ICUでは421位(ジョン・マクティアナン418位より後ろ)まで後退する逆転が発覚。原因はICUのUCA(Unicode Collation Algorithm)が「濁点の有無」を文字列全体の基本文字比較が終わった後の副次的な差として扱う設計のため——「ジェ」がちゃんと「シェ」の隣に並ぶのと**表裏一体の同じ仕組み**が、逆に清音の名前を濁音ブロックごと飛び越えさせることがある。participants側でも908人中839人(93%)が旧順位から変動しており、works側の93%と同水準の構造的な変化と確認
- ICU/glibcそれぞれの提供元(前者はUnicodeコンソーシアム管理のCLDRデータに基づくUCA準拠、後者はGNUプロジェクトのコミュニティ実装でOSごとにバラバラ)を整理して説明。ユーザの結論:**これ以上のカスタマイズ(照合順序のルール調整等)はせず、ICUのままどちらが馴染むか、実際に使ってみて自分で判断する**方針。マイグレーションの`down`で元のglibcへ戻す経路は用意済みなので、いつでも撤退可能

## 2026-09-13 media一覧の検索を「頭出し」に置き換え。用途を洗い出したら絞り込みは不要と判明
- 温存していた「media/index.html.erbのprefix検索ボックス整理」に着手。最初は作品・出演者と同じ「絞り込み/頭出し」二本立てモーダルを想定していたが、ユーザとの対話でmediaの実際のユースケースを洗い出した結果、方針が変わった
- 判明した実態:①使用済み媒体は作品側の「録画確認」から辿れるので、media側から作品を探す検索需要はそもそも無い、②本当に必要なのは(a)新品媒体を買ってきたときに重複しない番号を確認する「採番支援」と、(b)媒体照会画面から「一覧へ」で戻るとき先頭でなくその媒体の位置(前後込み)に着地する「復帰頭出し」の2つだけ。どちらも作品・出演者の「読みを打って探す」頭出しとは性格が違い、**絞り込みは丸ごと不要**という結論に
- `identity_name`の実データを調査し、「ブランド名+3桁程度の連番」で自己採番している系列(MaxBDR/SonyBD-R/Blue-Ray:/Vertex/PanaBDR/Sony/TDK/Verbatim/VerBDR/TDK-R-/SonyBDR-/Maxell/VictorBDRの13系列、`medium_kind = RECORDED`)と、市販ソフトのパッケージ型番(DL-12682、PHKC 103319、バーコード等、`medium_kind = SOLD`=セルビデオ)が完全にmedium_kindで分離できることを確認。ユーザが実際の棚の写真を見せてくれて、データ上のブランド分けと物理的な収納箱の分け方がほぼ一致していることも確認できた
- 実装:
  - `Medium.recordedBrands`(`app/models/medium.rb`)を新設。`identity_name`から末尾の連番を`regexp_replace`で除いた文字列をブランドとして集計し、2件以上ある(=実際に連番運用している)ものだけを返す。Ruby 2.6には`Array#tally`が無いため`each_with_object`で集計(構文チェックでは検出できない実行時エラーなので要注意)
  - `media_controller.rb`に`pointAt`アクション新設。`?brand=xxx`(採番支援、対象ブランドの**末尾**=一番大きい番号が見えるページへ)と`?medium_id=xxx`(復帰頭出し、その媒体自身の位置へ)の2パターンを受け、共通の`pageForTarget(kind, identity_name)`で`medium_kind DESC, identity_name ASC`という現行ソート順における順位をCOUNTクエリで求めてページ番号に変換(works/participantsの`pageForTargetChar`と同じ発想)。SOLDが文字列としてRECORDEDより先にソートされる(S>R)ことを利用し、場合分けして正しい順位を計算
  - `index`アクションから旧`prefix`前方一致絞り込みを撤去、`media/index.html.erb`の検索ボックスをブランドプルダウン(採番支援用、セルビデオは候補に出ない)に置き換え。`media/show.html.erb`の「一覧へ」リンクを`pointAt_media_path(:medium_id => @medium.id)`に変更
- 実機検証:ブランド「MaxBDR」選択→36ページ目に着地し、実際にMaxBDR510〜525(末尾)からMaxell001〜(次のブランドの先頭)へのつながりを確認。id=1200(Vertex095)の「一覧へ」→59ページ目にVertex088〜107が並びVertex095もその中に。id=1250(DL-12682、SOLD)の「一覧へ」→1ページ目にDL-系のセルビデオが並ぶことも確認。works/participants/media全ページ200、ログにも異常なし
- 続けて、着地位置の分かりやすさについて相談。当初「その媒体がちょうど真ん中に来る」という説明をしたが、実際は`順位 mod 20`で決まる不定な位置で不正確だった。「常に先頭に固定できないか」も検討したが、固定20件区切りのページ番号という前提を崩す必要があり、着地後に「次へ」を押すと期待と違う範囲に飛ぶ副作用があるため、ユーザの判断で見送り(「一つ前を見たくなることも5割はある」との指摘)
- 代わりに、位置はそのまま(不定)で、着地した行を**一時的に黄色くハイライトしてフェードアウトする**CSSアニメーション(`highlight-fade`、JS不要、3秒で透明に戻る)で対応。`pointAt`が`medium_id`経由のときだけ`highlight_id`をリダイレクトに乗せ、`index`アクションでその行にだけ`highlight-fade`クラスを付与。実機でVertex095(id=1200)への着地時に該当行が正しくハイライトされることを確認
- 「採番支援(ブランド選択)のほうも同じことができないか」との追加要望。ブランドの実在する最後の1枚(最大番号)をDBから探して同じ`highlight_id`の仕組みに乗せるだけで実現でき、まさに知りたい情報(次に振るべき番号の直前)がハイライトされる形に。MaxBDR選択→MaxBDR525(実在最大)がハイライトされることを実機確認。詳細画面からの復帰・採番支援どちらも同じ`highlightMedium`変数と`highlight_id`パラメータに統一

## 現状・次回はここから


- **yomi/aka列のICU照合順序変更、実装・検証は完了。ただし最終判断は保留中**:ICUは「ヴ」「ジェ」等の外来音は改善する一方、濁点の有無を軽く見る設計のせいで清音の名前が濁音ブロックを飛び越える副作用があると判明(白川由美の例)。これ以上のカスタマイズはせず、ユーザがしばらく実際に使ってみてどちらが馴染むか判断する方針。不満なら`db/migrate/20260912000001_add_icu_collation_to_yomi_and_aka.rb`の`down`で旧glibc照合順序へ戻せる
- 将来課題(規模が大きいため今回の一連の作業とは切り離し、次の新規アプリやRummy1再構築で活かす方針。今回のセッションで明示的に合意): `belongs_to`/`has_many`をアプリ全体にきちんと書き`Model.find(id)`を減らすリファクタリング、Rails STI(単一テーブル継承)によるUseday/Thatday設計のやり直し。会話の引き合いに出すこと自体は歓迎、実装のみMovieClipperでは行わない
- `Role`モジュールの`CHARACTER`/`DISTRIBUTOR`/`AUTHOR`/`PLAYER`は未使用のまま温存する方針で合意(コストがほぼゼロ、`Credit.role`は文字列カラムなので将来これらの役割を記録したくなっても再利用可能)
- 運用面の合意・実地採用済み:同姓同名の別人がいる場合は、名前の末尾に`_x`や`_b`のような識別サフィックスを付けて区別する
- **人物一覧・作品絞り込み検索のN+1解消、完了**(詳細は2026-09-14エントリ参照。Casting経由のN+1、Thatday/Relativelinkの小さめN+1とも解消済み)
- **保留**:人物検索ダイアログが開いてから入力できるまで待たされる件。原因はSQLではなくリフレット画像(eiga.com/Amazon CDNの外部URLを直接埋め込み、キャッシュなし)の読み込み待ちの可能性。Claude Browserペインでの実測が必要、ユーザの判断で次回以降に持ち越し
- **`castings#index`(配役リスト)を削除完了。ついでに見つかった死んでいるCRUD(`castings#show`は`@casting`未設定で訪問即クラッシュ、`new`/`create`も`create`がコメントアウトされ機能せず)は今回は触らず温存**:「他にも死んだCRUDがありそう」とのユーザ所感があり、次回以降アプリ全体で棚卸しする候補
- 次回以降の候補、2つ追加(いずれもまだ未着手):①**トップバー「裏メニュー」全体の棚卸し**(`castings#index`同様、生成AI以前に目視点検用として作られた重い/死んだページが他にも眠っていそうという所感)、②残る`find_by_sql`箇所の調査(下記で完了、結果は③へ反映)
- **②の調査結果:生SQL自体は16箇所すべて単発JOINクエリで、ループ内で都度実行される今日修正した2件のような緊急性は無いと判明**(`appreciations_controller.rb`3・`characters_controller.rb`3・`actors_controller.rb`1・`thatdays_controller.rb`6・`rekords_controller.rb`1・`rekord.rb`2)。`thatdays_controller.rb`の6箇所は浮遊Thatday点検用途として妥当、`actors_controller.rb`/`rekord.rb`はむしろ「1回のJOINでまとめて取る」正しい形そのもの(書き方が生SQLというだけ)
- **`characters#index`/`actors#index`/`rekords#index`(全件時)へのページング追加、完了**(詳細は2026-09-17エントリ参照)。`characters#index`はついでに隠れたN+1も解消。`characters#listWords`(ナイスなセリフ一覧)は同種のN+1のみ解消し、ページング追加はnifty_words絞り込みの設計が別途要るため見送り、次回以降の候補として残す
- **007のようなシリーズ後付け・キャラクタ据え置きでの俳優交代時に、出演者「セット取込」機能が対応しきれず仮登録のまま残る不整合を確認**(同一仮名で14〜23回登録されたヒュー・フレイザー等)。機構自体の変更はせず、ユーザが手作業で順次手当てする方針
- **`Actor`/`Participant`への関連付け追加、完了**(詳細は2026-09-19エントリ参照)。既存20箇所以上の手作業の逆引きコードは書き換えず、今後の新規コード・改修のついでに徐々に使っていく方針
- **「日付リスト」の実装、2026-09-25に完走**(詳細は同日エントリ参照)。`has_one`ベースの単一判定ロジック化・`includes`一括先読み・有効/浮遊のpartition・`WillPaginate::Collection`によるページング・`delete_all`廃止(個別削除ボタンのみ残す)まで全て実装・実機検証済み。BASED_DAYの意味論統一(getPreloadedReferedRecordが基準日の自己参照をカバーしていない件)は、現在BASED_DAY使用件数0件のため実害なしとして判断保留のまま
- デバッグ行(`_debugLine.html.erb`/`toggleDebug`)自体の削除は「そのうち」でよいと合意、まだ未実施
- ユーザ予告:007シリーズなどノートに記載済みの監督・プロデューサー情報を、時間を見てCredit機能で順次登録していく予定

## 2026-09-25 「日付リスト」再設計、実装完走。NFSマウント再断線、includes/JOINの仕組み理解が進んだ回
- 台風後の漏電・宅内ルーター(Aterm)交換で少し間が空いての再開。まず`/mnt/repos`(hera4 NASの git バックアップ用NFSマウント、8/3に一度直した箇所)が再び外れているのを発見——ローカルの空ディレクトリに戻っていて、VSCodeから見ると11件のコミットがpushできず溜まっている状態だった。`hera4`へのping疎通は正常だったため、ルーター交換時の物理切断でNFSセッションだけ切れた可能性が高いと推測。`sudo mount -a`で復旧、11件のpushが無事通った
- 「日付リスト」の残り実装は、前回合意した通りユーザ自身が書く回に。まずVSCodeでの安全な作業手順(ブランチを切ってから触る、Local History/Timelineの補助、ブランチ作成はステータスバーの分岐アイコンからでもコミット履歴の右クリックからでも可、GitLensは標準Git機能に別入口を追加しているだけ)を相談してから着手
- ユーザが書いた下書き(`has_one`6つ+`getPreloadedReferedRecord`+`index`での`partition`)をレビュー。設計は前回合意通りで良好。1点だけ指摘: `partition`の結果は`Enumerable`の標準実装に落ちる(ブロックを渡す時点でSQLに翻訳できずRailsが遅延を保てない)ため必ず配列になり、`.paginate`が使えない——`characters`/`actors`/`rekords`の3箇所で既に使われている`WillPaginate::Collection.create(page, per_page, totalCount) { |pager| pager.replace(rows) }`パターンに倣うことを提案。ユーザから「Relationのまま保てないか」という逆提案があったが、それは同じ判定ロジックをSQL側にも生SQLで再実装することになり、今回の再設計の動機(判定ロジックの二重実装解消)に逆行するため見送りで合意
- ユーザ自身が実装、レビューで2つの実害あるバグを発見:①view側で`theRecord`が未代入のまま使われていた(古い`if/else`分岐を消した際に代入行ごと消えていた、`NameError`で即クラッシュする状態)、②`will_paginate`ウィジェットがどこにも設置されておらず2ページ目以降に進めない。両方ともユーザが修正、②は`works`/`participants`と全く同じ書き方(`will_paginate @thatdays if @thatdays.present?`、テーブル上下2箇所)で完成
- ①の修正過程で、誤って古い`getReferedRecord`(1件ごとに`Work.where(...).first`等を都度発行する非preload版)をコメントアウトから復活させ、view側もそちらを呼ぶ形に戻ってしまっていたのを発見・再指摘。`grep`で他に呼び出し箇所が無いことを確認した上で、view側を`getPreloadedReferedRecord()`に戻し、`getReferedRecord`を再度コメントアウト。合わせて`delete_all`関連の掃除漏れ(`routes.rb`のルート定義、`before_action`の`only:`配列に残っていた`:delete_all`)も発見・除去
- 実機検証: `thatday.rb`/`thatdays_controller.rb`/`routes.rb`の構文チェック済み。`rails runner`でテスト用の浮遊Thatday(id=4896、`use`=SAW_DAY、どこからも参照されない)を1件作成し、浮遊テーブルの表示・削除ボタンの両方をユーザが実機で確認、削除後`exists?`が`false`であることも確認済み
- **「日付リスト」再設計、これで完走**: `has_one`ベースの単一判定ロジック→`includes`による一括先読み→`partition`で有効/浮遊に振り分け→有効側は`WillPaginate::Collection`でページング、浮遊側は非ページング全件表示→`delete_all`(生SQLでの重複判定・一括削除)は廃止し個別削除ボタンのみ残す、という2026-09-19/20エントリで固めた設計が全て実装・検証済みになった
- 並行して、`includes`/`preload`/`eager_load`/`joins`/`left_outer_joins`/`references`の使い分け、同名列の修飾(preloadはオブジェクトという入れ子構造があるので衝突しない、eager_loadはRailsが位置エイリアスを自動生成)、`Enumerable`のブロック付きメソッド(`each`/`map`/`select`/`partition`、ブロック付き`find`)がSQLに翻訳できないため必ず即時実行・配列化される、という一連の仕組みをじっくり対話。ユーザ自身が「オブジェクト変数名を辿ること自体が修飾になっている」「ActiveRecordは中身が必要になるまでやりたいことを集めて最適なSQLを組み立てる」という的確な言語化に自力で到達。セッション終盤、「形式的にまずそうなところを直すのでなく、中の動作を意識しながら書き直しができそう」という感想があり、今回の一連の対話の狙い通りの手応えだったと思われる

## 2026-09-27 人物検索の実害あるバグ2件を発見・修正。works側の軽微な上書きバグを記録
- 前回(09-25)の「日付リスト」完走を受けて再開。ユーザから「人物一覧の検索(narrow)で赤画面になる」との報告
- **バグ①(クラッシュ、今回のN+1修正の巻き添え)**: 2026-09-14に`participants_controller.rb#index`へ追加した3つの先読みハッシュ(`@castingsByActorId`/`@thatdaysById`/`@refletUrlByParticipantId`)が、同じ`index.html.erb`を描画する`#narrow`(検索)アクション側では作られておらず、検索結果が1件以上ヒットすると`undefined method '[]' for nil:NilClass`でクラッシュしていた(0件のときはループが回らないため気づかれずにいた)。development.logの`ActionView::Template::Error`から特定
  - 修正はユーザ自身が実装。「1つのprivateメソッドが3つのインスタンス変数を暗黙に書き換えるのは避けたい」という設計上の指摘があり、`buildCastingsByActorId`/`buildThatdaysById`/`buildRefletUrlByParticipantId`という3つの純粋関数(引数を受け取りハッシュを`return`するだけ、インスタンス変数には触れない)に分割。呼び出し側(`index`末尾、`narrow`は分岐が合流した`render`直前の1箇所)で明示的に`@xxx = buildXxx(@participants)`と代入する形にし、副作用を呼び出し元から見えるようにした。実機・development.logで確認済み
- **バグ②(予約語衝突、今回とは無関係のもっと古いバグ)**: `participants_controller.rb`のメモ欄検索(`desc_word`)が`Participant.where('LOWER(desc) LIKE ?', target)`という生SQLを使っており、`desc`列名がSQLの`DESC`(ORDER BY用)予約語と衝突して`PG::SyntaxError: syntax error at or near "desc"`で必ず落ちていた。メモ欄自体をほとんど使っていなかったため長年気づかれずにいたと判明。`LOWER("desc")`とダブルクォートで囲んで修正、`rails runner`・実機とも確認済み。他に同じ書き方の箇所は無し(grep確認済み)
- **次回の宿題として発見・記録のみ、未修正**: `works_controller.rb#narrow`——各検索分岐(aka_word/cast_wordなど)がそれぞれ検索語で絞り込んだ`@castingWithTempWorks`(仮登録作品一覧)を作っているのに、if/elsif/elseブロックの直後にある「高速化用ハッシュ群」ブロックが無条件に`@castingWithTempWorks = Casting.where(:work_id => nil).order(temp_work_name: "ASC")`で上書きしてしまい、検索語に関わらず常に全件表示になってしまっている。クラッシュはしないが静かに間違った検索結果を返す。`home`/`index`用のブロックをコピーした際に混入したと思われる

## 2026-09-28 works#narrowの上書きバグ修正、絞り込み中表示をworks/participants双方に追加、未登録人物一覧(2204件)へページング追加
- 前回記録した`works_controller.rb#narrow`の`@castingWithTempWorks`上書きバグ(2021-01-13の「Refine to fast casting list on work list」コミートで、home/index/narrowの3箇所に高速化用ハッシュ群を一括追加した際、narrowだけは既に各検索分岐が絞り込み済みの値を作っていたのに気づかず、同じテンプレをコピペして末尾で無条件上書きしてしまっていたと判明)を修正。末尾の重複行を削除し、`rails runner`で「ハリー」検索→未登録の作品10件→1件(ハリー・ポッター)に正しく絞り込まれることを確認
- ついでにユーザから「未登録の作品セクションにも絞り込み中の表示が無いのは紛らわしい」との指摘があり、ページ上部で既に作っていた`activeFilter`をそのまま見出しに流用する形(`——通称「◯◯」で絞り込み中`)で追加。同じ見落としが`participants`側にも(データは無事だったが表示だけ)あったため、同じ要領で追加
- 「新規」ボタンの配置(@worksテーブルの下、未登録セクションの直前にもう1つある)が気になるとの相談があったが、ユーザ自身の説明で「出演者が多いと画面が縦に伸びるので、上下どちらからでも新規登録しやすいようにという意図的な配置」と判明。未登録セクション自体には新規登録という概念が無いので専用ボタンは不要、絞り込み中の見出し表示だけで十分という結論で着地、変更なし
- ユーザが「そもそも人物側の未登録一覧(仮登録Casting)が検索なしだと2204件、ページングなしで丸ごと出ている」ことに気づき、確認したところ本当に2204件が1テーブルにそのまま出力されていた。先頭付近を見ると①`castings.temp_actor_name`に前後の空白・タブが混入(2026-08-02のtrim一括修正の対象外だった列)、②既知の重複登録問題(007のようなシリーズ後付けでの仮登録重複)が両方視認できた
- 「同じ照会画面に登録済み一覧と未登録一覧という性質の違う2つを同居させていること自体がそもそもおかしいのでは、独立した裏メニューページに分離すべきでは」という設計上の議論に発展。結論: **分離は「トップバー裏メニュー全体の棚卸し」という既存の温存課題の一部として次回以降に持ち越し、今回はまず素朴にページングだけ追加する**という優先順位で合意
- 実装: `participants_controller.rb`の`@castingWithTempActors`の全代入箇所(index 1箇所+narrowの4分岐)に`.paginate(page: params[:temp_page], per_page: LINE_LIMIT10)`を追加。メインの`@participants`一覧が既に`params[:page]`を使っているため、will_paginateの`param_name`オプションで別パラメータ名にして2つの独立したページ送りを1画面に共存させた(`?page=2&temp_page=3`のように同時指定可能なことを確認)。ビュー側は`<%= will_paginate @castingWithTempActors, param_name: :temp_page %>`をテーブル上下に追加
- `rails runner`で2204件→221ページ(10件区切り)に正しく分割されることを確認、実機・ログとも異常なし
- **次回への持ち越し**: ①`castings.temp_actor_name`/`temp_work_name`の前後空白trim(一括btrim+`before_validation`の自動trim追加、2026-08-02のWork/Participant/Characterと同じパターン)、②`works_controller.rb`の`@castingWithTempWorks`側にも同じページング追加(現在10件と少ないが同じ設計の穴。ただし`cast_word`分岐は`find_by_sql`が素の配列を返す形になっているため、他の分岐のような単純な`.paginate`ではなく`WillPaginate::Collection.create`パターンが必要になる点に注意)、③トップバー裏メニュー全体の棚卸し(未登録一覧の独立ページ化を含む、既存の温存課題)

## 2026-09-30 castings.temp_actor_name/temp_work_nameの空白trim対応、未登録作品側のページングは見送りで確定
- 前回持ち越しの①から着手。まず「今すぐ確認できる動作不具合はあるか」をユーザから問われ調査。`castings_controller.rb#select_work`(65行目)の`Work.where(:aka => params[:temp_work_name]).first`が完全一致検索になっており、2026-08-02の元々の原因(ブラウザコピペでの前後空白混入)と同じ入口を持つ「生きた地雷」と判明(現状は入力欄が常に空欄初期化のため未発火、ただし次にここへ空白付きでコピペされた瞬間に「作品が見つかりません」の誤表示を起こしうる)。完全一致比較をしている箇所はコード全体でここ1箇所のみ
- 実データの中身を見たいというユーザの好奇心から、対象行を事前プレビュー。単純な`btrim()`(既定は半角スペースのみ対象)ではタブ文字混入(`ロバート・ウェッバー`の末尾「スペース+タブ」、`リチャード・ドレイファス`の先頭タブ単体)を見逃すことが判明し、`btrim(col, E' \t\n\v\f\r')`で対象文字を明示して洗い出し直し。temp_actor_name 15件・temp_work_name 0件を確認、トランザクション内で一括更新、残り0件を確認
- `Casting`モデルに`stripTempNames`(`before_validation`)を追加(Work/Participant/Characterの`stripAka`と同じパターン)。`rails runner`でスペース・タブどちらも正しく除去されることを確認
- 雑談から良い設計論に発展:「なぜstripAkaとfillYomiが1つのメソッドに統合されていないのか」という質問をきっかけに、①性質が違う処理(正規化 vs 生成)、②実行順序への依存(fillYomiはstripAka後のakaを前提にしている)、③常時実行 vs 条件付き実行の違い、という3点を整理。②について「before_validationは本当に登録順に実行されるのか」と聞かれ、`Work._validation_callbacks`を実際に覗いて`[:stripAka, :fillYomi]`という登録順そのままの配列を見せて実証(ActiveSupport::Callbacksの一般的な仕組みとして、Rails全体で共通)。「明示的な順序指定を文法として強制されていたら破綻する」というConvention over Configurationへの理解、「気にしなくていいことと、理解していなくていいことは別」という気づきに到達
- 「非表示文字問題はこれで全部解決したのか」との確認に対し、Rubyの`.strip`は全角スペースやゼロ幅文字まではカバーしないという限界を正直に説明。念のため全角スペースの混入有無をSQLで確認したところ0件と判明、現状のデータには実害なしと確認済み。「キリがないので、不具合が起きてから原因調査して対処する」という方針で合意
- ②(`works_controller.rb`の未登録作品欄へのページング追加)について、着手前にユーザから運用背景の説明があり、**構造的に不要と判断、見送りで確定**: 「重複録画を防ぐため作品はまず素早く登録したいが、俳優を先に正式登録するのは運用上不可能なので、俳優側は仮登録のまま残さざるを得ない」という運用フロー上、未登録の人物は今後も恒常的に発生し続ける構造(だからこそ前回のページング追加は正しい判断だった)。一方、未登録の作品はこのフローの中で最優先に登録される対象そのものであり、仮のまま溜まり続ける構造的要因が無い(実際10件のまま)。ページング未対応のまま、必要になれば同じ手順(will_paginateのparam_nameオプション)で追加できることは記録のみ
- **次回への持ち越し**: トップバー裏メニュー全体の棚卸し(未登録一覧の独立ページ化を含む、既存の温存課題)。①②とも完了・確定したので、残るはこれのみ

## 2026-09-30(続き) 未登録の作品を手作業で棚卸し、シリーズ横断出演から「役の占有履歴」という設計課題を言語化
- ページングを入れたばかりの「未登録の作品」欄(現状10件から5件へ)を、ユーザ自身が手作業で棚卸し。ジョディ・フォスターものは単なる登録漏れと判明し、その場で正式登録して解消
- 残る2件(清水元「事件記者」、金子光伸「ジャイアント・ロボ」)は今のデータモデルでは綺麗に解決できないと判明、当面「未登録」のまま残す方針で合意(件数も少なく実害なし)
- 理由を深掘りする中で、重要な設計課題が言語化された。清水元は「事件記者」というシリーズに、特定の1話ではなく**シリーズを通じて出入りする店のマスター役**として出演していた(録画も無く、あっても特定の1話に紐づけたくない)。今の`Casting belongs_to :work`は「1回の出演は必ず1つの具体的な作品に紐づく」ことを前提にしており、この「シリーズ常連キャラクター」的な出演形態を表現する場所が無い。`temp_work_name`への苦し紛れの記入は、この表現力不足の症状そのものと確認
- さらにユーザから重要な追加の指摘: 「作品をグループ化してキャスト陣を持たせる(山田洋二組のような)」という単純な設計案自体にも穴があり、**グループ内の「役」は長期間存在し続けるが、その役を演じる俳優は途中で交代しうる**(『男はつらいよ』の「とらやのおじさん」役が俳優交代、007のMも同様に作品間で引継ぎがある)。つまり必要なのは単純な「グループ⇔俳優」の多対多ではなく、**「役」という単位に対して、いつからいつまで誰が演じていたか、という履歴付きの占有関係(role occupancy)**という、もう一段抽象度の高い設計
- **次の新規アプリ・MovieClipper再構築時への教訓として明示的に記録**(今回のセッションで既に温存されている`belongs_to`/`has_many`整備・Rails STIの教訓と同じ棚。MovieClipper自体を今から作り直す話ではない):
  - `Series`(または制作班単位のグループ)が`Work`を複数束ねる
  - `Role`(シリーズ内の役、俳優ではなく「役」そのもの)が`Series`に属する
  - `RoleOccupancy`のような中間エンティティが`Role`と`Participant`を結び、有効期間(いつからいつまで、あるいはどの作品からどの作品まで)を持つ——単発の紐付けではなく履歴として維持する
  - 出演記録(Casting的なもの)は、個々のWorkへの直接紐付けと、Series常連キャラクターへの紐付けの両方をサポートできる形にする

## 2026-10-02 「Essential Ruby on Rails」振り返り企画、開始
- 裏メニュー棚卸し(前回の持ち越し課題)に入る前に、ユーザから別の提案:4代目Claudeとして色々教わってきたが、MovieClipperでの改善はここで止め、次の新規アプリに向けて学びを活かしたい。そこで「Railsを知っているつもりで実は誤解/未使用だった点」を洗い出してほしいとの依頼
- Claude側でDEVLOG.md全文(8/1〜9/30)+project_movieclipper.mdメモリを読み直し、時系列でなく「根が深い順」に13項目で洗い出し(アソシエーション不在/touch:true/N+1とincludes/transaction未使用/before_validationの実行順/番兵値とpresent?/ActiveRecordオブジェクトとDB行のレイヤー分離/STI/SQL予約語衝突/Rubyバージョン差/Tell Don't Ask/redirect_backの脆弱性/Role設計の反省、など)
- ユーザがこれを見て「根が深い順なのが嬉しい」と好評。さらに自分で項目を細分化する依頼があり、①アソシエーションを3分割(逆引きの手作業化/相互参照・二重実装の疑い/関連が無いとincludesできない)、③をN+1のみに絞り、新たに「ActiveRecordの世界と配列の世界は別物(partition等で配列化されるとpaginateできなくなりWillPaginate::Collection.createで引き上げる話)」「includesとJOINは結果は似ていても組み立てが違う(preload/eager_loadの違い、遅延評価)」を独立項目として追加
- **現状:ユーザが自分の控えと突き合わせ、自分で項立てを決めてから再度相談する方針。まとめの名前は「Essential Ruby on Rails」に決定。次回はこの続き(ユーザが整理した項立てのレビュー)、またはそれが終わったら裏メニュー棚卸しに進む**

## 2026-10-12 リフレット(画像リンク)のリンク切れ洗い出し、一括パッチ、死んだリンクの削除
- 「裏メニューにリンク切れ検出を」という相談から、まず実測。`relativelinks`の`name LIKE 'リフレット%'`は765件(作品727・人物37ほか)、ホストは約150種で、Calypso・athene双方からDNSが引けない大物ホストが2つあった(公開DNS 8.8.8.8でもNXDOMAIN)。全件を実際にGET(User-Agent・Referer付き、先頭バイトで画像判定)して分類: 正常391、ホスト消滅283、404/410が49、画像でないページ5、403要確認28、その他8、data:画像1(対象外)。確実な切れは337件(約44%)
- 判定は`Content-Type`ではなく画像の先頭バイト(JPEG/PNG/GIF/WEBP等)で行うのがポイント。webry系などは200でエラーHTMLを返すので、ステータスだけでは見逃す
- **救えたもの**: `eiga.k-img.com`(52件、旧eiga.com画像ホスト)は同じパスのままホストを`media.eiga.com`に替えると全件画像が返った。元URLを`~/backups/relativelinks_eiga_k-img_before_20261012.csv`(Calypso)に退避してから、SQL直接UPDATE(`updated_at`据え置き、お奨め順に波及しない)。書き換え後の52件を再取得し全件OKを確認
- **救えなかったもの**: `iwiz-movies.c.yimg.jp`(Yahoo!映画、216件)。新ホスト`movies-pctr.c.yimg.jp/dk/iwiz-movies/...`へのパス読み替えも全件404(署名付き旧形式169・署名なし47とも)。Yahoo!映画は2015年7月末にサービス終了しYahoo!検索へ統合されたとの記事見出しを確認(本文・理由詳細は未確認)。ユーザ判断で216件を削除(退避CSV: `~/backups/relativelinks_iwiz_movies_deleted_20261012.csv`、全項目。`relativelinks`は881→670件)
- 裏メニューへのリンク切れ検出ページ構想(rake taskで検出・結果保存、画面は保存結果を読むだけ、という2段運用案)は、「救えないなら『元々リフレットを持っていなかった』状態に戻るだけで、リストを見ると腹が立つだけ」というユーザ判断で**取りやめ**。代わりに現時点で壊れている105件(404:49、403要確認:28、ホスト消滅15、画像でない5、その他8)を作品/人物の通称付きCSV(`reflet_broken.csv`)にしてユーザへ渡し、ユーザが修復したいものを選んで手作業で対処する運用に
- チェックスクリプトは使い捨てで、アプリには入れていない(必要になればPython 1枚で再現可能: DNS解決→GET→先頭バイト判定、ホストごと同時2本・全体24並列)
- 所感: 壊れていたのは有名作品が多い(公式配信・ニュース画像・Google画像のサムネイル`encrypted-tbn*.gstatic.com`のような期限付きURLに頼っていたため)。貼り直す際は画像の元ページから取る方が持つ

## 2026-10-29 「Essential Ruby on Rails」9番(中間テーブル)の材料集め、Actor#getParticipantAka()未使用16箇所を発見
- Work/Participant/Actor/Casting/Characterのクラス図をもとに、コメントアウトされていた`Work has_many :castings`を復活。これにより`work2732.castings.first.actor.participant.aka`のようなチェーンでアーノルド・シュワルツェネッガーの名前が取れることをrails cで確認
- 一方`Casting`には`actor_id`が`nil`の仮名キャスティングがあるため、`casting.actor&.participant&.aka`のように`&.`を各リンクに置く必要があることを確認。安全演算子の挙動について対話: `&.`は直前の1呼び出しだけを守る演算子であり、JSの`?.`のように式全体を連鎖的に短絡させるものではない(`a&.b.c`は`a`が`nil`のとき`.c`で`NoMethodError`になる)ことを具体例で確認
- 設計原則として言語化: **本当にありえないはずの`nil`なら`&.`で揉み消さず例外で拾う。ありうる設計(今回の仮名キャスティングのような)なら`&.`で正しく表現する**、という使い分けの基準に到達
- `Casting.getParticipantNameList`(人物名一覧をビューに渡す既存メソッド)の中身を確認。`Character.where(:id=>...)`の存在チェック+`find`、`Participant.where(:actor_id=>...).first`といった手作業ルックアップが、今回の関連+`&.`でどれだけ簡潔に書き直せるかを検討(実際には今回は修正せず、改善余地の確認のみ)。ただし`character_id`はあるのに`Character`が見つからない場合の`"lostCharacterName!!"`というバグ検出用の分岐が、単純な`&.`化では潰れてしまう点は要注意として記録
- **発見**: `Actor`には`has_one :participant`を使った`getParticipantAka()`が既に用意されていたにもかかわらず、一度も呼ばれておらず、同じ`Participant.where(:actor_id => actor.id).first`という手書きルックアップが**7ファイル16箇所**に散在していることが判明。「関連付けが無い」より一段深刻な「用意されていても気づかれず車輪の再発明が広がる」パターンの実例
- **次回への持ち越し/構想**: 上記材料で「Essential Ruby on Rails」9.中間テーブルを執筆する。「宣言しても使われない」問題は9番とは別に、cssまわり・旧Ajax関連と並ぶ「番外」のテーマ候補として切り出すかどうかユーザが検討中

## 2026-10-31 「Essential Ruby on Rails」9番(中間テーブル)、has_one throughの実装・検証まで完了して一段落
- 前回(10-29)の続き。ユーザが9番の原稿(「怪しい気配.9」)を執筆、往復しながら仕上げた
- 草稿1版目(`casting.actor&.participant`)をレビューする過程で、「Actorを読むだけ無駄では」という違和感をユーザが指摘。Rails runnerで実測したところ、`casting.actor`→`.participant`の2段チェーンは**Actor Load + Participant Loadの2クエリ**、`Casting`に`has_one :participant, through: :actor`を足した`casting.participant`は**INNER JOINの1クエリ**に収まることを確認(ともに実機のSQLログで検証済み)。元の手作業コード(Participant直接where)はC'回で済んでいたため、素朴な関連書き換えは実はC'x2回に悪化していたという発見
- ユーザが`Casting`モデルに`has_one :participant, through: :actor`を実際に追加・動作確認。原稿もこの実測(1+C'x2回→1+C'回)を反映する形で改訂し、安全ナビゲーションの例も`casting.actor&.participant&.aka`の2段から`casting.participant&.aka`の1段に簡潔化
- **9番、これで完成**: 「関連を使えば自動的に効率的になるわけではなく、経路(`through:`)をRailsにどう教えるかまで含めて設計」という芯が、レビューで見つけた無駄クエリの発見・実測・修正という実体験を通じて得られた
- セッションを一段落させるにあたり、ユーザから今後の構想整理: cssプリコンパイルの開発/本番での扱いの違いや、「用意したメソッドを忘れて同じ処理を書くヘルパーを量産する」話は、「怪しい気配」(=半信半疑・見よう見まねで書いて実際の動作を確認していなかった、という今回のテーマ)とは別の問題なので、混ぜずに別テーマ(番外)として扱う方針

## 2026-11-18 利用者向けの取説(歩きかた)ページを新設

idobata_rentalはそもそも自分専用で作ったmovieclo1の派生なので、使い方の説明が一切無かった(本人指摘)。信頼できる身内の輪に実際に使ってもらう前段として、簡単な取説を用意した。

- 保管場所(媒体の物理的な置き場所)の管理は検討したが、新規利用者がそこまでの枚数を持つ想定はないため見送り。各自の工夫に委ねる
- `PagesController#guide`(`GET /guide`)を新設し、`app/views/pages/guide.html.erb`に「一見さん/ファミリア/オーナーの3つの立場」「ファミリアになる手順」「パスワード(pincode)の意味」「観た記録の書き方」「困ったときはオーナーに聞く」を簡潔にまとめた
- ヘルプメニューの「歩きかた」(以前から`#`のまま放置されていた死んだリンク)を`guide_path`に接続。ログイン不要でだれでも読める
- 「追加・変更のしかた」(もう一つの死んだリンク、オーナー向けの管理操作の説明)は今回は手を付けず、次回以降の課題として残す
- curlで`/guide`がHTTP 200、root(`/`)が引き続き正常、ログにエラー無しを確認済み

## 2026-11-18(続き) 「追加・変更のしかた」ページを新設、1項目目(媒体名の標準案)を記載

ヘルプメニューのもう一つの死んだリンク「追加・変更のしかた」(`'#'`のまま放置)を接続。オーナー向けの管理操作の説明を少しずつ増やしていく置き場として新設した。

- `PagesController#howto`(`GET /howto`)・`app/views/pages/howto.html.erb`を新設
- 最初の項目として「媒体名(識別名)のつけ方 ー 標準案」を記載。既存の「ブランド名+連番」規約(`Medium.recordedBrands`、末尾の連番を除いてブランドごとに集計する採番支援)はそのまま、先頭に持ち主がわかる文字(頭文字など)を付ける案を提示
  - これはアプリが強制する仕様ではなく利用者どうしで決める標準案。桁数・形式は自由、番号も連番でなくてよいが数字にしておくと扱いやすい、という程度の示唆として書いた
  - `K-MaxBDR`方式ならハイフンの有無に関わらず`recordedBrands`の集計(末尾の数字を除くだけ)で人ごとに別バケツになるため、番号の衝突やunique制約への抵触を避けられる(コード変更は無し、運用面の工夫のみ)
- curlで`/howto`HTTP 200、root正常、ログにエラー無しを確認済み

## 2026-12-01 「追加・変更のしかた」(/howto)を本人執筆の録画管理手引き.mdで全面更新

11-18の空枠(媒体名の標準案のみ)を、本人がNAS上で書き上げた「録画管理手引き.md」(6章立て: 方針決め・媒体準備・井戸端への登録・出演者等の追加・人物登録・鑑賞記録)の全文で置き換えた。校正は11-26に完了済み(てにをは・誤字・入れ子の字下げ事故を往復で解消済み)だったものを、見出し(h2〜h4)と入れ子の箇条書き(最大4段)にそのまま変換してerbへ反映。`curl`で`/howto`HTTP 200・root正常・ログにエラー無しを確認済み。

## 2026-12-03 README.mdをproduction前提に書き直し、本物の不具合を発見・修正

井戸端レンタルは「他の方が自分のサーバーで動かす」配布(product)専用と方針確定(movieclo1のような自前の半公開運用はしない)。これを受けてREADME.mdの導入手順・起動手順をdevelopmentからproduction前提に書き直した。

- **発見した本物の不具合**: `config/database.yml`の`production:`セクションが、movieclo1からのクローン時のまま放置されており、`database: movieclipper_production`・`username: movieclipper`・`MOVIECLIPPER_DATABASE_PASSWORD`という他人のアプリの設定になっていた。README通りに誰がやっても`db:create`で認証エラーになる状態だったため、development/testと同じ素のPostgreSQL接続(ユーザー指定なし)に修正
- **Node.jsへの依存を発見**: `mini_racer`(JS実行環境を同梱するgem)がコメントアウトされており、CoffeeScript・Uglifierの処理はシステムのNode.jsに依存していた。Calypsoにはたまたま入っているため今まで気づかれていなかった。mini_racerを有効化して同梱する代替案も試したが、この版数の組み合わせではネイティブビルド(libv8)が失敗したため見送り、READMEの前提条件にNode.jsを明記する方針にした
- **`config.force_ssl = true`の確認**: リバースプロキシが`X-Forwarded-Proto: https`を正しく付与する構成であれば問題なく動くことを、使い捨てコピーでの実地テスト(ヘッダー無し→301リダイレクト、ヘッダーあり→200)で確認。README4章に明記
- 使い捨てコピーでproduction一式(master.key新規生成→`db:create`→`assets:precompile`→起動)を最初から通して実行し、正常に動くことを確認済み
