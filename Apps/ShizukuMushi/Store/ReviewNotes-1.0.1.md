# 1.0.1 の審査メモ（英語・4000字まで）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものを使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob) at the bottom of each tab. Nothing else changes.

1. Screen recording
The attached recording (ShizukuMushi-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: launching the app -> registering a female veiled chameleon with her weight from the welcome screen -> logging two mistings and marking that she was seen drinking -> logging a feeding with calcium + D3 dusting -> the body check (urate color, eyes) -> recording the basking and ambient temperatures and today's weight -> the Water tab, the Food tab, the Body tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist.

2. Purpose and target audience
Shizuku Mushi (しずくとむし) is a care log for people in Japan who keep pet chameleons (veiled, panther, Jackson's and others). Chameleons do not drink from a bowl; they lick droplets from leaves, so owners mist the cage several times a day and it is hard to tell whether the animal is drinking enough. Feeder insects are dusted with calcium, calcium with vitamin D3 or multivitamins, and both too little and too much are harmful. Owners log each misting in one tap, mark when they saw drinking, check urate color and sunken eyes for dehydration, and log feedings with the dusting; the app shows what to dust next on a two-week rotation, warns about too much D3 or vitamins, and checks temperatures and weight against the usual ranges for the species. Several chameleons can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「カメレオンを登録する」 (Register a chameleon), enter a name (and optionally species, sex, age and weight) and tap 「保存」 (Save).
- きょう (Today): alerts, misting (「霧吹きした」 Misted / 「飲むのを見た」 Saw drinking), feeding with the suggested dusting (「あげた」 Fed), the body check, temperatures and weight.
- しずく (Water): two-week misting chart and the misting log.
- ごはん (Food): dusting rotation, four-week calendar and the feeding log.
- からだ (Body): weight chart, body checks and temperatures.
- 設定 (Settings): add or edit chameleons and the misting reminders (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar. The Advertising age rating descriptor is set to Yes. There is no server of our own, account system, analytics SDK, payment processor or AI service. All records and photos stay on the device (SwiftData); notifications are local.

App Tracking Transparency: the permission dialog appears about one second after the tab screen is first shown, that is, after you register the first animal on the welcome screen. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to see a reptile veterinarian when the chameleon has sunken eyes, stops eating or keeps losing weight.

The app shares no source files with my other apps. There are no in-app purchases.
```
