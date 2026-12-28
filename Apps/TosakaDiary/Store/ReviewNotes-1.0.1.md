# とさか日記 1.0.1 の審査メモ（英語）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものをそのまま使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob). Nothing else changes.

1. Screen recording
The attached recording (TosakaDiary-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: registering a cockatiel -> choosing the crest mood -> writing today's diary page (note, weight, meal, droppings) -> making a share card -> the Calendar, Night and Weight tabs -> logging a night fright -> Settings. The app has no account registration, login, user-generated content shared with others through the app, or paid content, so none of those flows exist.

2. Purpose and target audience
Tosaka Diary (とさか日記) is a photo diary and care log for people in Japan who keep cockatiels. A cockatiel shows its mood with its crest, so the owner starts by choosing how the crest looks today (raised, relaxed or flat) and the bird on screen changes to match. Cockatiels are also known for "night frights", sudden panic in the dark, so the app records when each one happened, the likely cause and whether a night light was on, and shows the hours when they tend to happen. Weight is compared with the same bird's recent weight.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「オカメを登録する」 (Register my cockatiel), enter a name and tap 「保存」 (Save).
- とまり木 (Home): crest mood, alerts, 「きょうの日記を書く」 (Write today's page), share card. The gear opens Settings.
- こよみ (Calendar): pages by month; the "..." menu edits, shares or deletes a page.
- よる (Night): 「パニックを記録する」 logs a night fright; hours and causes are summarized.
- 体重 (Weight): chart with this bird's usual range.
- 設定 (Settings): birds, reminders (the notification permission request appears), data export and import.
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar on each tab. There are no full-screen ads. The Advertising age rating descriptor is set to Yes. Builds that are not installed from the App Store, including the one you review, request Google's test ads, so the banner may read "Test Ad". There is no server of our own, account system, analytics SDK, payment processor or AI service. All records stay on the device and are never passed to the ad SDK; notifications are local. Settings contains web links that open in the browser.

App Tracking Transparency: the permission dialog appears a few seconds after you register the first cockatiel. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines for pet owners, not a diagnosis; the app tells users to consult a veterinarian.

The app shares no source files with my other apps. There are no in-app purchases.
```
