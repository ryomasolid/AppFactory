# App Store 登録用メモ（地理の勇者 RPG）

提出前に App Store Connect へ入れる中身の下書き。
価格・公開国・URL は 2026-09-17 に決まったので、あとは Apple のアカウントで入力するだけ。

## アプリの基本

| 項目 | 値 |
| --- | --- |
| 名前（App Store） | 地理の勇者 RPG |
| サブタイトル | 北海道を歩く ドット絵のコマンドRPG |
| ホーム画面の名前 | 地理の勇者（`CFBundleDisplayName`） |
| バンドルID | `tech.sesame.geohero` |
| バージョン / ビルド | 1.1 / 6（1.0 / 1 は公開ずみ） |
| プライマリ言語 | 日本語 |
| カテゴリ | ゲーム → ロールプレイング（第2カテゴリ: アドベンチャー） |
| 価格 | 無料（アプリ内課金なし） |
| 公開国 | 全世界 |

名前は30文字まで。「地理の勇者 RPG」は9文字なので余裕がある。
同名のアプリがあると登録できないので、App Store Connect で先に名前を押さえる。

## 1.2 で 変えるもの（2026-09-29 に 提出ずみ）

- **副題**: 遊んで覚える 北海道の地理RPG（アプリ情報で 保存ずみ・1.2 の 公開で 反映）
- **カテゴリ**: ゲーム（ロールプレイング・トリビア）／ 2つ目 教育（同上）
- **スクショ**: 見出し入り `Docs/Store/screenshots_captioned/`（`swift Tools/caption_screenshots.swift` で 作る）
- **このバージョンの新機能**:

```
・たたかいが 手ごわく なりました。敵が 呪文や 回復を つかい、ボスは つよさを 上げてきます
・「ちしきの チャンス」に 正解すると、ボスが 上げた つよさを もとに もどせます
・地方ごとの 曲を ふやしました（全15曲）
・宝箱から 北海道の 名産や めずらしい 道具が 出るように
・冒険の きろくを 画像で シェアできるように（エンディング・つよさ画面）
・アプリ内イベント「北海道 めいしょスタンプラリー」に 対応
・こまかな 不具合を 直しました
```

2026-09-29 に ビルド8・今風の スクショ（グラデーション背景＋iPhone の 枠＋飛び出す カード）で 審査へ 提出した。

- **プロモーション用テキスト**（審査なしで いつでも 書きかえられる。**11月に なったら 書きかえる**）:
  `10/31まで「北海道 めいしょスタンプラリー」開催中！街の名所の看板を読んでスタンプを集めよう。広告・課金なしで最後まで遊べる、遊んで覚える北海道の地理RPG。`
- **App プレビュー動画**: `Docs/Store/preview/geohero_preview_886x1920.mp4`（25.5秒・タイトル→フィールド→街→クイズ→ボス、BGM つき）。
  `Tools/make_preview.sh` で 撮りなおせる。ブラウザから 上げるときは **Chrome の タブが 前に 出ていないと 動画の チェックが 進まず、何も 起きない**。
- **カスタムプロダクトページ**「先生・保護者向け（授業・自由研究）」: スクショは `Docs/Store/screenshots_edu/`
  （`swift Tools/caption_screenshots.swift edu`）、動画は 上と 同じ、検索キーワードは 北海道・地理・クイズ。
  URL は https://apps.apple.com/jp/app/id6813561253?ppid=d553ad9c-a016-4974-8bdd-9fc651c145fc （`school.md` の 紹介文に 使う）
- 2026-09-29 18:43、1.2・イベント・カスタムページの 3つを 同じ 提出物で 出しなおした。
- **アプリ内イベント**: 「北海道 めいしょスタンプラリー」（10/3〜10/31、下書きずみ）。
  ディープリンク `geohero://stamp-rally`・公開開始 9/30 0:00 で、2026-09-29 に 1.2 と 同じ 提出物で 審査へ 出した。画像は `Docs/Store/event/`（`Tools/make_event_art.swift`）。

## 1.2.1 で 変えるもの（2026-10-07 16:17 に 審査へ 提出）

10/5 までの アナリティクスで、検索の インプレッション 411 → ページ閲覧 26（約6%）→ DL 4。
**検索結果で 選ばれていない**のが いちばんの 穴なので、検索結果に 出る 最初の3枚と キーワードを 直す。

- **ビルド**: 1.2.1 (9)。中身は 十字キーを ちょんと タップしても 一歩 歩く 修正（ca43990・ビルド8 には 入っていない）。
  テストと Release の シミュレータ確認（歩く・戦闘・呪文・クイズ・ボス・店・宿屋・レベルアップ）は すんだ。
- **スクショ**: `Docs/Store/screenshots_captioned/` を 並べかえ。1枚目を「地理クイズ RPG／クイズに 答えて 北海道を 覚える」
  （問題文と 3択を 大きく）、タイトル画面は 6枚目へ。先生向けの `screenshots_edu/` は そのまま。
- **このバージョンの新機能**:

```
・十字キーを かるく タップしても 1歩 歩けるように なりました
・こまかな 不具合を 直しました
```

- **キーワード（日本語・99文字）**: 名前・副題と かぶる ことばと「ゲーム」を はずし、ゲームに 出てくる 地名を 足した。

```
ドット絵,レトロ,クイズ,函館,札幌,小樽,知床,松前,大沼,定山渓,羅臼,コマンドバトル,オフライン,広告なし,冒険,都道府県,社会,勉強,学習,小学生,観光,名所,五稜郭,流氷,アイヌ,修学旅行
```

- **英語（English (U.S.)）の 掲載情報を 足す**: 日本の ストアは 日本語と 英語（U.S.）の 両方の キーワードを 検索に 使うので、
  英語の キーワード欄を 日本語の ことばの 追加枠に する（97文字）。名前・副題・説明文は 下の「英語」の節の とおり。
  スクショは 英語用を 入れず、日本語の ものを そのまま 使う（ASC が 自動で 流用）。プライバシーポリシーURLも 日本語と 同じ。

```
地図,日本地理,社会科,自由研究,知育,子供,中学生,ご当地,旅行,ロールプレイング,運河,温泉,ラーメン,ヒグマ,rpg,pixel,hokkaido,japan,geography,quiz
```

## 説明文（4000文字まで）

1.1 で 3地方・9つの街に広げたので書き直した（2026-09-26）。

```
北海道を旅して、まおうに あやつられた守護神を解きはなつ——
歩いて 話して 地理を おぼえる、ドット絵のコマンドRPGです。

■ 3つの地方を 飛行機でめぐる
函館エリア（道南）→ 札幌・小樽 → 知床。
地方ごとに 広いフィールドがあり、ボスを倒して もらう きっぷで
空港から 次の地方へ 飛びます。

■ 9つの街と 6つのほらあな
函館・松前・大沼、札幌・小樽・定山渓、中標津・ウトロ・羅臼。
五稜郭、松前城、大沼の島めぐり、小樽運河、定山渓の足湯、知床五湖……
街を歩いて 人と話し、家に入り、名所の看板を読んで 物語を進めます。

■ 地理の知識が 武器になる「ちしきの チャンス」
こうげきすると ときどき 地理の問題が出ます。正解すれば おいうち！
答えは 街の人や 看板が 教えてくれます。

■ 寄り道も たっぷり
ラーメンの出前、まいごの 白鳥のひな・ネコ・キツネの子さがし、
名所をめぐる「めいしょスタンプ」、宝箱のある家。

■ 名産の 道具と 装備
ハスカップ、いかめし、みそラーメン、いくら丼。
五稜郭の槍、松前の刀、小樽ガラスの剣、アットゥシ……
お金をためて 上等な装備を ねらいましょう。

■ 北海道の魔物たち
ポテトー、こんぶスライム、さくらのせい、ななえりんご、ラーメンおばけ、
シャチまる、りゅうひょうゴーレム。
ボスは イカのぬし、駒ヶ岳のぬし、天狗、ヒグマのぬし、トドのぬし、そして 知床の守護神。

■ 絵も音も、すべてコードで
ドット絵は文字列から、BGMと効果音は その場で合成しています。
外部の素材は使っていません。

広告なし・課金なし・通信なし。オフラインで遊べます。
```

## 2.0 で 変えるもの（東北6県を 足す・2026-11-10）

「すぐ クリアできて しまう」ので、未提出だった 地理の勇者2（東北編）の 中身を 1 に 入れた（地理の勇者2は 出さない）。
知床の 守護神を 解きはなつと、函館エリアの 新函館北斗駅から 新幹線で 青森へ。青森→秋田→岩手→宮城→福島→山形、蔵王の 東北の守護神まで。クリア後は 恐山の 裏ボス。
東北は 北海道を 終えた LV15 から 始まる強さ（LV45 まで）。1.4 の セーブは そのまま つづけられる。

- **ビルド**: 2.0 (13)。
- **このバージョンの新機能**:

```
・東北の 6つの県が 冒険に くわわりました！
　知床の 守護神を 解きはなつと、新函館北斗駅から 新幹線で 青森へ。
　ねぶた・竿燈・さんさ・七夕・わらじ・花笠の まつりを とりもどそう
・街は 18、ボスは 19体に ふえました（クリア後には 恐山の 裏ボスも）
・まもの ずかん・ちしきの てちょう・県ごとの ちしき検定・かざり を 足しました
・つづけて 正解すると 強くなる「ちしき コンボ」を 足しました
・これまでの セーブは そのまま つづきから 遊べます
```

- **英語の 新機能**: `Six Tohoku prefectures join the adventure! After freeing the Shiretoko guardian, ride the shinkansen from Shin-Hakodate-Hokuto to Aomori. 18 towns, 19 bosses, a monster book, a quiz notebook, prefecture quiz exams and charms. Existing saves continue as before.`
- **説明文**: 冒頭の「北海道を旅して」を「北海道から 東北へ 旅して」、「■ 3つの地方を 飛行機でめぐる」の 節の あとに 次を 足す。

```
■ 新幹線で 東北6県へ（2.0）
知床の 守護神を 解きはなつと、新函館北斗駅から 新幹線で 青森へ。
青森・秋田・岩手・宮城・福島・山形、それぞれの まつりを とりもどす旅。
県ごとの ちしき検定、まもの ずかん、ちしきの てちょうで やりこみも たっぷり。
```

- **キーワード**: 東北・青森・秋田・岩手・宮城・福島・山形 を 足す（字数は ASC で 見ながら けずる）。
- **スクショ**: 東北の 画面は あとで 足す（2.0 の 審査は 北海道の スクショの まま でも 出せる）。
- **App Review へのメモ**（英語）:

```
Version 2.0 adds a second half to the adventure: the six Tohoku prefectures, reached by shinkansen after the Hokkaido chapter. Existing saves continue unchanged.
Ads are unchanged from 1.4 (top banner during play, optional rewarded ads at an inn and after a defeat; child-directed, no tracking, no ATT). No in-app purchases. All graphics and music are generated in code.
To reach Tohoku quickly is not possible without playing through Hokkaido; the Hokkaido part is the same as 1.4.
```

## 1.4 で 変えるもの（画面上部の バナー広告）

冒険中（フィールドと 戦闘）だけ、画面の上に **バナー広告** を 出す。タイトル・名前を決める画面・エンディングには 出さない。
下には 十字キーと コマンドが あって 押しまちがえやすいので 上に 置いた。リワード広告は そのまま。子ども向けの リクエストも ATT なしも 変えない。

- **ビルド**: 1.4 (11)。**広告ユニットID**: `ca-app-pub-6105029932689433/8549325778`（`Ads/TopBannerAd.swift`）。
- **このバージョンの新機能**:

```
・モンスターが 出る回数を へらしました（そのぶん 経験値と ゴールドが ふえます）
・十字キーと A・B ボタンを 操作しやすく しました
・冒険中（フィールドと 戦闘）は 画面の上に 広告が 出るように なりました
・宿屋と ぜんめつの あとの、見たい人だけが 見る広告は 今までどおりです
```

- **説明文**の さいごの かっこ書きを 次に かえる:

```
（通信できるときは、冒険中に 画面の上に 広告が 出ます。宿屋と 全滅のあとには、見たい人だけが 見る広告もあります）
```

- **英語の 説明文**の さいごの 行: `No in-app purchases. Plays fully offline. When online, a banner ad appears at the top of the screen during play. Optional ads: watch one at an inn or after a defeat for a free stay or to recover gold.`
- **英語の 新機能**: `Fewer random battles, with more EXP and gold from each. Easier D-pad and A/B controls. A banner ad now appears at the top of the screen during play. Optional ads at inns and after a defeat work as before.`
- **プライバシーポリシー**: `privacy-geohero.html`（別リポ）を 書きかえる。
- App のプライバシーの 答えと 年齢制限の「広告」は 1.3 の ままで よい（集める データの 種類は 変わらない）。
- **App Review へのメモ**（英語）:

```
Version 1.4 adds a Google AdMob banner ad at the top of the screen during field and battle screens. It is placed away from the on-screen controls. It does not appear on the title, naming or ending screens. The optional rewarded ads (at an inn and after a defeat) are unchanged.
Because children also play this game, every ad request is sent with child-directed treatment and the "G" max ad content rating; ads are not personalized and the app does not track users, so it does not request App Tracking Transparency permission.
The app still has no in-app purchases and no other third-party SDKs. All graphics and music are generated in code.
To see the banner: start a new game and walk on the field.
```

### 1.4 の 検索対策（2026-11-02）

アナリティクス（2026-10-02〜10-31）: 検索インプレッション 1,823（全体の 8割）に対して、検索の コンバージョン率は 0.85%（閲覧は 5.83%）、初回ダウンロードは 検索 11・閲覧 6。
App Store Connect に 検索語句の データは ないので、語ごとの順位は iTunes Search API（`country=jp`）で 見た（実際の App Store の順位とは ずれる。検索数は 分からない）。

- **副題（アプリ情報）**: `クイズで覚える地理ゲーム 北海道を冒険`（前は `遊んで覚える 北海道の地理RPG`）。「地理」「ゲーム」「クイズ」「冒険」を 重みの強い 欄へ。
- **キーワード（日本語・98文字）**: 副題に 入れた `クイズ`・`冒険` と、200位以内に 入らなかった `修学旅行` を はずし、`地名`・`日本地図`・`中学受験` を 足した。

```
ドット絵,レトロ,函館,札幌,小樽,知床,松前,大沼,定山渓,羅臼,コマンドバトル,オフライン,暗記,都道府県,社会,勉強,学習,小学生,観光,名所,五稜郭,流氷,アイヌ,地名,日本地図,中学受験
```

- **変える前の順位（公開の 4週間後に 比べる）**: 地理 圏外／地理 ゲーム 67／地理クイズ 142／地理 勉強 40／地理 小学生 17／日本地理 56／北海道 ゲーム 63／北海道 クイズ 15／北海道 地理 2／都道府県 ゲーム 159／レトロ RPG 14／クイズ RPG 129／ドット絵 RPG 圏外／社会 勉強 圏外／中学受験 地理 圏外／地名 圏外／日本地図 ゲーム 圏外（圏外＝200位以内に ない）。

## 1.3 で 変えるもの（見たい人だけが見る広告）

宿屋と 全滅のあとに **リワード広告**（見たい人だけが 見る広告）を 入れた。バナーや 場面の 切りかえで 勝手に 出る広告は 入れない。
見なくても 今までどおり 遊べる。小学生も 遊ぶので **子ども向けとして リクエスト**（パーソナライズなし・一般向けの 広告だけ）し、ATT の 許可は 求めない。

- **ビルド**: 1.3 (10)。AdMob の アプリID・広告ユニットID は `Project.swift`（`GAD_APP_ID` の Release）と `Ads/RewardAds.swift`（Release の `unitID`）。
- **このバージョンの新機能**:

```
・宿屋で こうこくを みると 宿代なしで とまれるように なりました
・ぜんめつ したあと、こうこくを みると なくした ゴールドを とりもどせます
・どちらも 見たい人だけ。見なくても 今までどおり 遊べます
```

- **説明文**の さいごの 行 `広告なし・課金なし・通信なし。オフラインで遊べます。` を 次に かえる:

```
課金なし。オフラインでも 最後まで 遊べます。
（宿屋と 全滅のあとに、見たい人だけが 見る広告があります。見なくても 遊べます）
```

- **キーワード（日本語）**: 1.2.1 の ものから `広告なし` を `暗記` に かえる。
- **英語の 説明文**の さいごの 行を `No in-app purchases. Plays fully offline. Optional ads: watch one at an inn or after a defeat for a free stay or to recover gold.` に、英語キーワードの `no ads` を `free` に かえる。
- **プロモーション用テキスト**（イベントが おわったので 11月から）:
  `クイズに答えて北海道を覚える、ドット絵のコマンドRPG。函館・札幌・小樽・知床など9つの街を歩いて、名所や名産を見つけよう。オフラインでも最後まで遊べます。`
- **App のプライバシー**（「データを収集していません」から 変える。AdMob が 集めるもの）:
  - ID → デバイスID／位置情報 → おおよその場所／使用状況データ → 製品の操作・広告データ／診断 → クラッシュ・パフォーマンス・その他の診断
  - 目的は どれも「サードパーティ広告」（診断は「分析」も）。ユーザーに ひもづけ: いいえ。**トラッキング: いいえ**
- **プライバシーポリシー**: `ryomasolid.github.io/privacy-geohero.html` を 書きかえずみ（**1.3 の 提出前に push する**）。
- **App Review へのメモ**（英語）:

```
Version 1.3 adds optional rewarded ads (Google AdMob) in two places only: at an inn ("watch an ad to stay for free") and after a defeat ("watch an ad to recover the lost gold"). Ads never appear unless the player chooses to watch one, and the game can be completed without watching any ads.
Because children also play this game, every ad request is sent with child-directed treatment and the "G" max ad content rating; ads are not personalized and the app does not track users, so it does not request App Tracking Transparency permission.
The app still has no in-app purchases and no other third-party SDKs. All graphics and music are generated in code.
To see an ad option: start a new game, walk into the inn in Hakodate and talk to the innkeeper.
```

## このバージョンの新機能（1.1）

```
大型アップデート！
・北海道を 函館エリア／札幌・小樽／知床の 3地方に分け、空港から 飛行機で 旅するように
・街が 3つから 9つに（松前・大沼・小樽・定山渓・中標津・ウトロ など）。家にも 入れます
・新しいボス（駒ヶ岳のぬし・天狗・トドのぬし）と 新しい魔物
・こうげき中に ときどき出る「ちしきの チャンス」。正解で おいうち
・名産に ちなんだ 道具・装備が 22しゅるいに
・寄り道の 頼まれごとと「めいしょスタンプ」
・会話の 読みやすさや 戦いの バランスを 見なおしました
```

## キーワード（100文字まで、カンマ区切り）

1.2 から（97文字）。名前・副題に ある「地理」「RPG」「北海道」は 重ねない（副題の ことばは それだけで 検索に かかる）。
他社の ゲーム名（ドラクエ など）は 審査で 指摘されるので 入れない。

```
ドット絵,レトロ,クイズ,函館,札幌,小樽,知床,コマンドバトル,オフライン,広告なし,冒険,都道府県,社会,勉強,学習,小学生,観光,ご当地,名所,五稜郭,流氷,アイヌ,旅行,ゲーム,修学旅行
```

1.1 までは `RPG,ドット絵,レトロ,北海道,地理,クイズ,函館,札幌,小樽,知床,コマンドバトル,オフライン,広告なし,冒険`（43文字）。

## 英語（English (U.S.)）の掲載情報

全世界に出すので、日本語以外の国では英語の掲載情報が使われる。入れておかないと
日本語のままになる。ゲーム本編は日本語のみなので、そのことを1行目で断っておく。

| 欄 | 値 |
| --- | --- |
| Name | Geo Hero RPG |
| Subtitle | Pixel-art RPG across Hokkaido |

```
A hand-made RPG that travels across Hokkaido, Japan.
Note: the game text is in Japanese only.

- Three regions: Hakodate, Sapporo & Otaru, and Shiretoko. Fly between them from real airports.
- Nine towns to explore: talk to people, enter houses, read landmark signs.
- Geography quizzes pop up during attacks. Answer right for a bonus hit.
- Side quests, a landmark stamp rally, and local-specialty items and gear.
- Six bosses, including the Squid Lord, a Tengu, and the Guardian of Shiretoko.
- Every sprite and every note is generated in code. No external assets.

No ads. No in-app purchases. No network access. Plays fully offline.
```

What's New（英語, 1.1）:

```
Big update! Hokkaido is now three regions (Hakodate, Sapporo & Otaru, Shiretoko) linked by flights.
Nine towns with houses to enter, three new bosses, geography quiz chances during battle,
22 local-specialty items and gear, side quests and a landmark stamp rally.
```

キーワード（英語, 100文字）:

```
rpg,pixel,retro,turn-based,jrpg,offline,no ads,hokkaido,japan,geography,quiz,adventure
```

## URL

他のアプリと同じ `ryomasolid.github.io`（別リポジトリ `git@github.com:ryomasolid/ryomasolid.github.io.git`、
ブランチ `master`）に置いた。全世界配信なので、どちらも日本語と英語を1ページに入れてある。

| 欄 | 値 |
| --- | --- |
| サポートURL | `https://ryomasolid.github.io/support-geohero.html` |
| プライバシーポリシーURL | `https://ryomasolid.github.io/privacy-geohero.html` |
| マーケティングURL | `https://ryomasolid.github.io/`（1.3 で 広告を 入れたので **app-ads.txt の 検証に 必須**。設定ずみ） |

## 年齢レーティング

想定回答（ユーザーが最終確認する）:

- 暴力（漫画・ファンタジー）: **まれ／軽度**（魔物とのコマンド戦闘があるため）
- 上記以外の項目（現実的な暴力、性的表現、下品なユーモア、ホラー、ギャンブル、
  アルコール・タバコ・薬物、医療・治療情報、コンテスト、ユーザー生成コンテンツ）: **なし**
- 無制限のWebアクセス: **なし**
- 結果の見込み: 9+ または 12+

## プライバシー

1.2.1 までは**何も集めていない**（通信もしない）。**1.3 から AdMob の リワード広告が 入るので、答えは 上の「1.3 で 変えるもの」に したがう。**

- データ収集: 1.2.1 まで なし／1.3 から あり（広告のため）
- トラッキング: なし（子ども向けの リクエスト・ATT なし）
- サードパーティSDK: 1.3 から Google Mobile Ads（リワード広告だけ）
- プライバシーポリシーURL: `https://ryomasolid.github.io/privacy-geohero.html`
  （収集なしでも入力欄は必須）

## 輸出コンプライアンス

`ITSAppUsesNonExemptEncryption = false` を Info.plist に入れてあるので、
アップロードのたびに聞かれることはない。

## スクリーンショット

`Tools/make_screenshots.sh` で撮り直せる。6.5インチ（1242×2688・透過なしJPEG）を
`Docs/Store/screenshots/` に6枚（1.1 で撮り直した）。

| ファイル | 中身 |
| --- | --- |
| `65_1_title.jpg` | タイトル画面 |
| `65_2_field.jpg` | 函館エリアのフィールド（函館の街・宝箱） |
| `65_3_town.jpg` | 大沼の街（島を はしで わたる 湖） |
| `65_4_quiz.jpg` | 戦闘の「ちしきの チャンス！」（松前の魔物3体） |
| `65_5_boss.jpg` | ボス「天狗」 |
| `65_6_shop.jpg` | 小樽の道具屋（名産の品ぞろえ） |

2.0（2026-11-27）で 東北の4枚（`65_7_tquiz`・`65_8_shinkansen`・`65_9_tboss`・`65_10_tshop`）を 足した。
`swift Tools/caption_screenshots.swift` の ふつうの 並びは 東北クイズ → 新幹線（青森県）→ 北海道の フィールド → なまはげ大王 → 弘前の 道具屋 → タイトル（`screenshots_captioned/`）。
先生向け（`edu`）も 2026-11-27 に 東北入りにした（タイトル → 東北クイズ → 新幹線 → 北海道 → なまはげ大王 → 弘前の道具屋）。1.4 から 広告が あるので「広告なし」とは 書かない（CPP の 宣伝文も 直した）。

**6.9インチ（1320×2868）は出さない。** 以前 別アプリで弾かれている。
6.5インチだけ入れておけば、他のサイズは App Store 側が縮小して使う。

## 登録の進みぐあい（2026-09-19 提出ずみ）

Apple ID: **6813561253** / SKU: `geohero`

すんだもの:

1. ✅ Apple Developer に App ID `tech.sesame.geohero`（名前 GeoHero）を登録
2. ✅ App Store Connect にアプリを作成（地理の勇者 RPG / 日本語 / iOS）
3. ✅ サブタイトル・カテゴリ（ゲーム → ロールプレイング／アドベンチャー）
4. ✅ 説明文・プロモーション用テキスト・キーワード・サポートURL・マーケティングURL・著作権
5. ✅ スクリーンショット5枚（タイトル→フィールド→戦闘→ボス→道具屋の順）
6. ✅ App Review の連絡先・メモ（サインイン不要）
7. ✅ 年齢制限指定 → **13+**（172の国と地域。ベトナム・ブラジルと OS 26 未満は 12+）
8. ✅ コンテンツ配信権: サードパーティ製コンテンツなし
9. ✅ プライバシー: データ収集なし／プライバシーポリシーURL を設定して公開
10. ✅ 価格: 無料（175の国と地域）／配信状況: すべての国または地域

11. ✅ ビルド 1（1.0）をアップロードして バージョンに紐づけた
12. ✅ リリース方法: App Review 承認後に自動でリリース

13. ✅ 「審査用に追加」→「審査へ提出」（2026-09-19 提出、**審査待ち**）

審査には最大48時間。結果はメールで届く。承認されるとそのまま自動で公開される。

### ビルドの上げかた（コマンドライン）

Xcode の Apple ID がサインインずみなら、これで通る:

```
mise exec -- tuist generate --no-open
xcodebuild archive -workspace GeoHero.xcworkspace -scheme GeoHero \
  -destination 'generic/platform=iOS' -archivePath <path>/GeoHero.xcarchive \
  -allowProvisioningUpdates
xcodebuild -exportArchive -archivePath <path>/GeoHero.xcarchive \
  -exportOptionsPlist <path>/ExportOptions.plist -exportPath <path>/export \
  -allowProvisioningUpdates
```

`ExportOptions.plist` は method `app-store-connect` / destination `upload` /
teamID `ZP3T7MAT5U` / signingStyle `automatic`。
**Xcode のセッションが切れていると「Your session has expired」で落ちる**ので、
そのときは Xcode → Settings → Accounts でサインインし直す。

### 年齢制限指定の答え

- アニメまたはファンタジーバイオレンス: **頻繁**（戦闘がゲームの中心で、何歩か歩くたびに起きる）
- 銃またはその他の武器: **まれ**（どうのつるぎ・はがねのつるぎ）
- そのほかは全部なし／いいえ

「頻繁」を「まれ」にすると 9+ まで下がる。ただし実際に戦闘は定期的に起きるので、
正確さを取って「頻繁」にしてある。

## 2026-11-19 英語（English (U.S.)）の枠の見直し案（未提出・2.0 の提出で入れる）

ユーザーの判断で、いまは ASC を触らず、東北を入れた 2.0 を審査に出すときにこの案を入れる。そのとき日本語の副題（「クイズで覚える地理ゲーム 北海道を冒険」）も北海道だけにならないよう直す。1.4 の検索対策の測定（12-01 ごろ）とも重ならない。

- 名前: `Geo Hero: 北海道・東北のご当地クイズ`（今: `Geo Hero RPG`）
- 副題: `ねぶた・竿燈・きりたんぽも覚える地理RPG`（今: `Pixel-art RPG across Hokkaido`）
- キーワード（83文字）:

```
東北地方,北海道地方,東北旅行,十和田,奥入瀬,白神山地,蔵王,中尊寺,鶴ヶ城,松島,花笠,なまはげ,ヒグマ,キタキツネ,運河,温泉,hokkaido,函館山,摩周湖
```

外すのは 地図・日本地理・社会科・自由研究・知育・子供・中学生・ご当地・旅行・ロールプレイング・ラーメン・rpg・pixel・japan・geography・quiz（ほとんど圏外・150〜196件）。日本地理（31位）は「日本地図」（日本語の KW）と「地理」（名前）の組み合わせで残る見込み、ご当地（72位）は名前の「ご当地クイズ」でカバーする。キーワードの語はすべてゲームの中に出てくる（GeoHero/ のソースで確認ずみ）。

### 2026-11-19 の順位（公開中の 1.4 の掲載で。iTunes Search API・日本・上位200件・カッコは件数。- は圏外）

| 語 | 順位 | | 語 | 順位 |
|---|---|---|---|---|
| 地理の勇者 | 1 (1) | | 東北クイズ | - (10) |
| 五稜郭 | 1 (5) | | 東北ゲーム | - (39) |
| 流氷 | 2 (11) | | 東北地方 | - (14) |
| 知床 | 11 (111) | | 北海道地方 | - (10) |
| 運河 | 22 (156) | | 東北旅行 | - (30) |
| アイヌ | 24 (73) | | ねぶた | - (8) |
| レトロRPG | 24 (195) | | 竿燈 | - (3) |
| 日本地理 | 31 (177) | | きりたんぽ | - (1) |
| ヒグマ | 33 (78) | | 十和田 | - (13) |
| 地名クイズ | 39 (74) | | 白神山地 | - (7) |
| ご当地クイズ | 40 (63) | | 蔵王 | - (15) |
| 地名 | 46 (175) | | 函館山 | - (2) |
| 北海道ゲーム | 48 (79) | | 東北・青森・秋田・岩手・宮城・山形・福島 | - (120〜144) |
| 地理ゲーム | 55 (184) | | 地理・RPG・クイズ・ドット絵・勇者 | - (155〜196) |
| ご当地 | 72 (95) | | 都道府県・都道府県クイズ | - |
| 日本地図 | 88 (181) | | 函館・札幌 | - |
| 名所 | 92 (157) | | rpg・pixel・japan・geography・quiz | - |
| hokkaido | 96 (128) | | | |
| 小樽 | 104 (166) | | | |
| 社会科 | 107 (172) | | | |
| 地理クイズ | 108 (184) | | | |
| 北海道 | 116 (135) | | | |
