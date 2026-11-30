# 1.0 の審査メモ（英語）

録画 `PakuTsuno-review-1.0.mp4`（scheme `PakuTsunoWalk` の Release を収録）。

```
1. Screen recording
The attached recording (PakuTsuno-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a horned frog with its weight -> logging a feeding (cricket, ate) -> logging the weight -> logging a substrate water change and the temperature -> logging a shed -> the Weight tab, the Food tab, the Substrate & Temperature tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. The app shows no ads.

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
The app uses no third-party services or SDKs and makes no network requests. There are no ads, no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to consult a veterinarian who treats amphibians when regurgitation or weight loss continues.

The app shares no source files with my other apps. There are no in-app purchases.
```
