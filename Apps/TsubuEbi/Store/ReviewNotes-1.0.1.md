# つぶえび 1.0.1 の審査メモ（英語）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものをそのまま使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob). Nothing else changes.

1. Screenrecording
The attached recording (TsubuEbi-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: creating a tank -> entering water parameters -> logging a water change -> logging a shrimp carrying eggs and the hatching estimate -> the Water charts -> the Log tab -> Settings. The app has no account registration, login, user-generated content shared with others through the app, or paid content, so none of those flows exist.

2. Purpose and target audience
TsubuEbi (つぶえび) is a tank log for hobbyists in Japan who breed bee shrimp and other dwarf shrimp. When a female is found carrying eggs, the app estimates the hatching date from the logged water temperature and from how long earlier broods took in the same tank. It also charts temperature, pH, GH and TDS against a range the owner can adjust, and keeps an approximate population count. The owner types the readings from their own instruments; the app does not measure anything itself.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「水そうを立ち上げる」, enter a tank name and tap 「保存」 (Save).
- 水そう (Tank): 「水をはかる」 adds readings; the row of small buttons logs eggs, water changes, a head count, losses and notes. The slider icon opens Settings; the tank name switches or adds tanks.
- 抱卵 (Broods): the estimate for each female; 「卵に目が見えた」 and 「結果を記録」 update it.
- 水質 (Water): charts and the target range.
- 日誌 (Log): everything in date order; the "..." menu edits or deletes.
- 設定 (Settings): tanks, reminders (the notification permission request appears), export and import.
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar on each tab. There are no full-screen ads. The Advertising age rating descriptor is set to Yes. Builds that are not installed from the App Store, including the one you review, request Google's test ads, so the banner may read "Test Ad". There is no server of our own, account system, analytics SDK, payment processor or AI service. All records stay on the device and are never passed to the ad SDK; notifications are local. Settings contains web links that open in the browser.

App Tracking Transparency: the permission dialog appears a few seconds after you create the first tank. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The water ranges and hatching estimates are general guidelines; the user can adjust the ranges for each tank.

The app shares no source files with my other apps. There are no in-app purchases.
```
