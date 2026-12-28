# ころたま 1.0.1 の審査メモ（英語）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものをそのまま使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob). Nothing else changes.

1. Screenrecording
The attached recording (Korotama-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: registering a quail -> tapping the egg tray to log eggs and changing the shell type -> writing a note and weight -> setting the hours of light -> the Calendar tab and a monthly card for sharing -> the Quail tab -> starting an incubation countdown -> Settings. The app has no account registration, login, user-generated content shared with others through the app, or paid content, so none of those flows exist.

2. Purpose and target audience
Korotama (ころたま) is an egg and care log for people in Japan who keep Japanese quail at home. Each tap on the egg tray records one egg; the calendar shows the eggs per day. Quail laying depends on the hours of light, so the owner can enter when the light goes on and off and see whether that suits laying or resting. The app also counts the 17-18 days of incubation and points out weak shells and signs of egg binding.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「うずらを登録する」, enter a name and tap 「保存」 (Save).
- たまご (Eggs): tap an empty hole or 「たまごをひろった」 to add an egg; tap an egg to change its shell or remove it. 「きょうのようすを書く」 opens today's note. The gear opens Settings.
- こよみ (Calendar): eggs and notes by day; the share button makes a monthly card.
- うずら (Quail): each bird's profile and weight.
- ふ化 (Hatching): 「あたためはじめる」 starts a countdown.
- 設定 (Settings): reminders (the notification permission request appears), saving to and restoring from a file.
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar on each tab. There are no full-screen ads. The Advertising age rating descriptor is set to Yes. Builds that are not installed from the App Store, including the one you review, request Google's test ads, so the banner may read "Test Ad". There is no server of our own, account system, analytics SDK, payment processor or AI service. All records stay on the device and are never passed to the ad SDK; notifications are local. Settings contains web links that open in the browser.

App Tracking Transparency: the permission dialog appears a few seconds after you register the first quail. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines for pet owners, not a diagnosis; the app tells users to consult a veterinarian.

The app shares no source files with my other apps. There are no in-app purchases.
```
