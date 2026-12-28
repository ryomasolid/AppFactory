# でぐらし 1.0.1 の審査メモ（英語）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものをそのまま使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob). Nothing else changes.

1. Screen recording
The attached recording (Degurashi-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: registering a degu -> writing a note -> recording tooth color, weight and mood -> treats and water -> the Journal tab and a share card -> the Teeth & Weight tab -> the Food tab -> Settings. The app has no account registration, login, user-generated content shared with others through the app, or paid content, so none of those flows exist.

2. Purpose and target audience
Degurashi (でぐらし) is a one-page-a-day journal for people in Japan who keep degus, usually as a group. Healthy adult degus have orange front teeth, so the owner picks the closest of five colors and the app shows how the color changes over time. All degus are recorded on one screen. Degus handle sugar poorly, so the app has a built-in food list (staple, a little, avoid) and points out when water use rises well above the usual amount.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「デグーを登録する」 (Register my degu), enter a name and tap 「登録」 (Register).
- きょう (Today): photo, note, a check for each degu, treats and water. Entries are saved as they are typed. The house icon opens Settings.
- 日記帳 (Journal): past pages by month with search; opening a page allows editing, making a share card or deleting.
- 歯と体重 (Teeth & Weight): tooth color history, weight chart and water chart.
- 食べもの (Food): the food list with reasons.
- おうち (Settings): degus, reminders (the notification permission request appears), export and import.
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar on each tab. There are no full-screen ads. The Advertising age rating descriptor is set to Yes. Builds that are not installed from the App Store, including the one you review, request Google's test ads, so the banner may read "Test Ad". There is no server of our own, account system, analytics SDK, payment processor or AI service. All records stay on the device and are never passed to the ad SDK; notifications are local. Settings contains web links that open in the browser.

App Tracking Transparency: the permission dialog appears a few seconds after you register the first degu. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines for pet owners, not a diagnosis; the app tells users to consult a veterinarian.

The app shares no source files with my other apps. There are no in-app purchases.
```
