# ぽかドラ 1.0.1 の審査メモ（英語）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものをそのまま使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob). Nothing else changes.

1. Screenrecording
The attached recording (PokaDora-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: registering a bearded dragon -> entering the basking and cool-side temperatures, meals, mood and weight -> setting the UVB lamp date -> the Diary tab and a postcard for sharing -> the Meals tab -> the Body tab -> Settings. The app has no account registration, login, user-generated content shared with others through the app, or paid content, so none of those flows exist.

2. Purpose and target audience
PokaDora (ぽかドラ) is a care log for people in Japan who keep bearded dragons. Two things matter most for this animal: the temperature of the basking spot and the balance of vegetables and insects, which changes with age. The owner enters temperatures read from their own thermometer (the app does not measure anything itself) and taps how much was eaten; the app compares the last seven days with an age-based guideline. It also counts down to the UVB lamp replacement date.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「フトアゴを迎える」, enter a name and tap 「保存」 (Save).
- ひなた (Home): 「きょうを記録する」 opens today's record; 「UVB ライト」 sets the lamp date; the gear opens Settings.
- 日記 (Diary): past days; the "..." menu edits, shares or deletes a day. The calendar button adds an earlier day.
- ごはん (Meals): vegetable/insect ratio and the age guideline.
- からだ (Body): weight and temperature charts.
- 設定 (Settings): bearded dragons, reminders (the notification permission request appears), export and import.
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar on each tab. There are no full-screen ads. The Advertising age rating descriptor is set to Yes. Builds that are not installed from the App Store, including the one you review, request Google's test ads, so the banner may read "Test Ad". There is no server of our own, account system, analytics SDK, payment processor or AI service. All records stay on the device and are never passed to the ad SDK; notifications are local. Settings contains web links that open in the browser.

App Tracking Transparency: the permission dialog appears a few seconds after you register the first bearded dragon. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines for pet owners, not a diagnosis; the app tells users to consult a veterinarian.

The app shares no source files with my other apps. There are no in-app purchases.
```
