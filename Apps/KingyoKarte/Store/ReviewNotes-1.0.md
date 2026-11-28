# 1.0 の審査メモ（英語）

録画 `KingyoKarte-review-1.0.mp4` を添付し、2.1 の6項目に答える。撮り直しは scheme `KingyoKarteReviewRun`（Release）を `simctl io recordVideo` しながら流し、`avconvert --preset Preset640x480` で縮める。

```
1. Screen recording
The attached recording (KingyoKarte-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a goldfish and its tank (45 L) from the welcome screen -> logging a water change for the tank -> recording what was seen (white spots, clamped fins), which shows the possible illness -> starting a white spot treatment (salt bath, heating, fasting) -> today's check (water temperature, condition, water change) -> the salt and medicine calculator -> the Treatments tab, opening the treatment and finishing it -> the Goldfish & Tanks tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. The app shows no ads.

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
The app uses no third-party services or SDKs and makes no network requests. There are no ads, no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The app does not name or sell any medicine; users type the medicine name and the dose from its label themselves. The suggestions are general guidelines, not a diagnosis, and the app tells users to ask a goldfish specialist or a veterinarian when the fish gets worse.

The app shares no source files with my other apps. There are no in-app purchases.
```
