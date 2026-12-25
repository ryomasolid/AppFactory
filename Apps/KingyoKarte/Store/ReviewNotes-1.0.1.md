# 1.0.1 の審査メモ（英語・4000字まで）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものを使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob) at the bottom of each tab. Nothing else changes.

1. Screen recording
The attached recording (KingyoKarte-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: launching the app -> registering a goldfish and its tank (45 L) from the welcome screen -> logging a water change for the tank -> recording what was seen (white spots, clamped fins), which shows the possible illness -> starting a white spot treatment (salt bath, heating, fasting) -> today's check (water temperature, condition, water change) -> the salt and medicine calculator -> the Treatments tab, opening the treatment and finishing it -> the Goldfish & Tanks tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist.

2. Purpose and target audience
Kingyo Karte (金魚カルテ) is a treatment log for people in Japan who keep pet goldfish. When a goldfish gets sick (white spot disease, fin rot, swim bladder problems and so on), owners usually move it to a separate container and give it a salt bath or a medicated bath, and they often wonder how many grams of salt or how much medicine to add. The app calculates salt from the water volume and medicine from the dose per 10 L on the label, suggests possible illnesses from the symptoms the owner taps, and lets the owner log the water temperature, condition, water changes and feeding every day of the treatment, with alerts and a history by illness. It also tracks water changes for each tank.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「金魚を登録する」 (Register a goldfish), enter a name and the tank volume and tap 「保存」 (Save).
- きょう (Today): alerts, the daily check for fish under treatment, 「ようすを記録」 (Record symptoms), 「治療をはじめる」 (Start a treatment) and the tank water change buttons.
- 治療 (Treatments): current and past treatments; open one to see the plan, temperature chart and daily log, and 「治療を終える」 (Finish).
- 金魚・水槽 (Goldfish & Tanks): add or edit fish and tanks.
- 塩・薬の計算 (Salt & Medicine): the calculator.
- 設定 (Settings): the daily reminder during treatment (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar. The Advertising age rating descriptor is set to Yes. There is no server of our own, account system, analytics SDK, payment processor or AI service. All records and photos stay on the device (SwiftData); notifications are local.

App Tracking Transparency: the permission dialog appears about one second after the tab screen is first shown, that is, after you register the first animal on the welcome screen. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The app does not name or sell any medicine; users type the medicine name and the dose from its label themselves. The suggestions are general guidelines, not a diagnosis, and the app tells users to ask a goldfish specialist or a veterinarian when the fish gets worse.

The app shares no source files with my other apps. There are no in-app purchases.
```
