# 1.0 の審査メモ（英語）

録画は `Store/SunaMofu-review-1.0.mp4`（Release ビルドを画面テストで操作して収録）。

```
1. Screen recording
The attached recording (SunaMofu-review-1.0.mp4) shows the Release build of this version from a fresh install: registering a chinchilla -> checking the room heat dial and saving a reading -> running the dust bath timer -> adding an album entry (note, weight, observation) -> the Chart page -> alerts on the Room page -> Settings. The app has no account registration, login, user-generated content shared with others through the app, or paid content, so none of those flows exist. The app shows no ads.

2. Purpose and target audience
SunaMofu (すなもふ) is a care log for people in Japan who keep chinchillas. Chinchillas tolerate heat poorly, so the owner enters the room temperature and humidity read from their own thermometer, and a dial shows how risky the air is, using the common veterinary guideline of temperature in Fahrenheit plus humidity. The app does not measure temperature itself. It also has a dust bath timer with a 15-minute guideline, a photo album with weight, and a checklist of signs related to dental and digestive problems.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「はじめる」 (Start), enter a name and tap 「保存」 (Save).
- おへや (Room): move the temperature and humidity sliders, then 「いまの空気を記録する」 (Save this reading). The slider icon at the top right opens Settings.
- 砂浴び (Dust bath): 「砂浴びスタート」 starts the timer; 「おしまい」 saves it.
- アルバム (Album): 「1枚のこす」 adds an entry; tapping an entry edits, shares or deletes it.
- グラフ (Charts): weight and the hottest reading of each day.
- 設定 (Settings): chinchillas, a daily reminder (the notification permission request appears), saving to and restoring from a file.
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
The app uses no third-party services or SDKs and makes no network requests. There are no ads, no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device; notifications are local. Settings contains two web links (privacy policy, support) that open in the browser.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines for pet owners, not a diagnosis; the app tells users to consult a veterinarian.

The app shares no source files with my other apps. There are no in-app purchases.
```
