# 1.0 の審査メモ（英語）

録画 `ShizukuMushi-review-1.0.mp4` を添付し、2.1 の6項目に答える。撮り直しは scheme `ShizukuMushiTour`（Release）を `simctl io recordVideo` しながら流し、`avconvert --preset Preset640x480` で縮める。

```
1. Screen recording
The attached recording (ShizukuMushi-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a female veiled chameleon with her weight from the welcome screen -> logging two mistings and marking that she was seen drinking -> logging a feeding with calcium + D3 dusting -> the body check (urate color, eyes) -> recording the basking and ambient temperatures and today's weight -> the Water tab, the Food tab, the Body tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. The app shows no ads.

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
The app uses no third-party services or SDKs and makes no network requests. There are no ads, no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to see a reptile veterinarian when the chameleon has sunken eyes, stops eating or keeps losing weight.

The app shares no source files with my other apps. There are no in-app purchases.
```
