# ふぇれびより（FerreBiyori）— 設計メモ

フェレットの写真つき日記（1日1ページ）と、フェレット特有の体調の変化を見守るアプリ。2026-12-27 に新規作成。
Bundle ID `tech.sesame.ferrebiyori`・iOS 17+・iPhone 縦のみ・SwiftData・**1.0 は広告なし・外部 SDK なし**。

## 競合（2026-12-27・iTunes 検索 JP）

専用は「ふぇれっと手帳」だけ（2026-12-11 公開・評価0・記録＋SNS）。ほかは小動物全般のアプリ。
違い：季節こみの体重判定・毛の地図・ふらつきの記録・お世話の周期とお知らせ・データの書き出し。

## 判定（`Rules/Signs.swift`）

- 体重 `SeasonalWeight`：9〜2月はふえる季節、3〜8月はへる季節。1か月で −15% は急ぎ。ふえる季節の −5%、へる季節の −10% は注意。1週間で −10% は急ぎ。1年の平均（半年以上の記録・月ごとにならす）の8割未満は注意。最新の体重が15日以上前なら判定しない（30日で案内）。
- ふらつき `WobbleRule`：2週間で1回 → 注意、2回以上・けいれん → 急ぎ。
- 毛の地図 `FurRule`：6か所×3段階。2週間〜4か月前より合計2以上ふえた、または しっぽ＋腰 → 注意（副腎）。
- その日のようす `DayRule`：今日ときのう。便が出ない＋食欲なし/吐く → 急ぎ（異物）。

根拠：体重は平均の約80〜120%で季節変動（PLoS ONE 2020・メス）。脱毛はしっぽ・腰からはじまる、インスリノーマは低血糖（Merck Veterinary Manual）。−5/−10/−15% の線は自分で決めた目安。

## つくり

- リレーションは使わず `ferretID` で引く。ページは `ModelContext.page(for:on:)` を必ず通して1日1枚を守る。
- 書き出しは写真こみの JSON（`Archive`）。読みこみは同じ日のページを置きかえる。
- 日記の途中で日付を変えたとき：新しい内容なら空いている日へ持っていく。すでにページがある日なら確認する。

## 起動引数・テスト

- `-demo`（保存しない見本）、`-tab 0〜3`、`-worry`（体調が気になる状態）
- scheme `FerreBiyori`＝単体テスト、`FerreBiyoriStroll`＝Release の画面操作テスト。

## ストア・Web

- ASC：Apple ID **6852469226**・SKU ferrebiyori。1.0 (1) を 2026-12-27 に審査提出（承認後に自動公開・中国本土以外）。
- プライバシー https://ryomasolid.github.io/privacy-ferrebiyori.html ／ サポート support-ferrebiyori.html
- 掲載文 `Store/ASO.md`、審査メモ `Store/ReviewNotes-1.0.md`、スクショ `python3 Store/screenshots/generate.py`、録画 `Store/FerreBiyori-review-1.0.mp4`（前後のホーム画面は切った）。
