# へらカフェ（HeraCafe）— 設計メモ

カフェインを「やめる」のではなく、1週間に1段ずつ減らす計画と記録のアプリ。2026-12-27 作成。
Bundle ID `tech.sesame.heracafe`・iOS 17+・iPhone 縦のみ・**1.0 は広告なし・外部 SDK なし・通信なし**。

## 選んだ理由

- 「カフェイン 減らす」の競合は評価0件ばかり（2026-12-27）。記録・残量（半減期）・断ちのタイマーはあるが、段階的な計画と離脱の頭痛をいっしょに見るものは見当たらない。
- 保存は SwiftData ではなく1つの JSON（`Keeper`・Application Support/heracafe.json）。ほかのアプリと同一内容の Swift ファイルは 0。

## 決めごと

- 階段（`Stairs`）：1段で「はじめの量 × 10/15/25%」を減らす（5mg きざみ・最低 5mg）。目標まで半段もなければまとめて下りる。1段7日、「もう1週このまま」で7日ずつのびる。最後の段は終わりなし。
- 飲み物の濃さは食品安全委員会のファクトシート（コーヒー60・インスタント57・紅茶30・緑茶とウーロン茶20 mg/100ml）。エナジードリンクは範囲の下限32。デカフェは90%除去として6、コーラは 65mg/500ml から13。
- 1日の上のめやす：大人400mg、妊娠中・授乳中200mg（EFSA）。日本の公的な上限はないので「めやす」と書く。
- 気づき（`Advice`）：めやすごえ／頭痛（つらい以上）3日で2日 → 段を休む案内、10日で7日 → 医師へ／きのうが段の半分未満 → 減らしすぎ。
- 眠り（`LateSleep`）：決めた時刻より後に20mg以上飲んだ日の、次の日の「ゆうべ」。両方3日以上。
- 記録のない日は0mgとみなさない。「1杯も飲まなかった」を押した日だけ0mg。
- 日付は暦の年月日から作る通し番号（`DayNo`）。時差で日がずれない。
- 読めない JSON は `broken-…` に名前を変えて残す。

## 起動引数

`-demo`（30日の見本・ファイルに書かない）、`-tab N`、`-low`。録画は scheme `HeraCafeSteps`（Release・UITests/FirstWeek.swift）。

## ストア・Web

プライバシー https://ryomasolid.github.io/privacy-heracafe.html ／ サポート support-heracafe.html
掲載文 `Store/ASO.md`、審査メモ `Store/ReviewNotes-1.0.md`、スクショ `python3 Store/screenshots/generate.py`。
