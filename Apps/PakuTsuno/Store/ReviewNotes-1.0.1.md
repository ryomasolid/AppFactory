# 1.0.1 の審査メモ（英語・4000字まで）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものを使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob) at the bottom of each tab. Nothing else changes.

1. Screen recording
The attached recording (PakuTsuno-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: launching the app -> registering a horned frog with its weight -> logging a feeding (cricket, ate) -> logging the weight -> logging a substrate water change and the temperature -> logging a shed -> the Weight tab, the Food tab, the Substrate & Temperature tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist.

2. Purpose and target audience
Pakutsuno (ぱくつの, "munching horned frog") is a care log for people in Japan who keep horned frogs (Ceratophrys). Horned frogs eat almost anything, so overfeeding, regurgitation and weight changes are the main worries; low temperatures stop digestion, and their wet substrate must be changed often. Owners log each feeding with its result (ate / refused / regurgitated), the weight, substrate water changes, the temperature (25-28 C), sheds and dormancy (cocoon) periods. The app shows the next feeding day from the weight (every 2 days under 15 g, 4 days under 100 g, 7 days for adults), the substrate change day for the chosen substrate, charts, and alerts when something is off. Several frogs can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「ツノガエルを登録する」 (Register a horned frog), enter a name (optionally variety, substrate and weight) and tap 「保存」 (Save).
- きょう (Today): alerts, feeding (prey type, then 「食べた」 Ate / 「食べない」 Refused / 「吐き戻した」 Regurgitated), weight (「記録」 Log), substrate water change (「水をかえた」) and temperature, shed (「脱皮した」) and dormancy (「休眠に入った」 / 「起きた」).
- 体重 (Weight): weight chart and log.
- ごはん (Food): eight-week feeding chart and log.
- 床・温度 (Substrate & Temperature): two-week temperature chart with substrate changes, sheds, dormancy and the temperature log.
- 設定 (Settings): add or edit frogs and the feeding-day reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar. The Advertising age rating descriptor is set to Yes. There is no server of our own, account system, analytics SDK, payment processor or AI service. All records and photos stay on the device (SwiftData); notifications are local.

App Tracking Transparency: the permission dialog appears about one second after the tab screen is first shown, that is, after you register the first animal on the welcome screen. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to consult a veterinarian who treats amphibians when regurgitation or weight loss continues.

The app shares no source files with my other apps. There are no in-app purchases.
```
