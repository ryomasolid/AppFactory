# 1.0.1 の審査メモ（英語・4000字まで）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものを使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob) at the bottom of each tab. Nothing else changes.

1. Screen recording
The attached recording (Yadokae-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: launching the app -> registering a tank together with the first hermit crab -> logging the temperature and humidity -> logging a water dish change -> logging a meal -> the crab's condition check -> marking that the crab dug in to molt and came back up -> the Humidity tab, the Molting tab, the Food tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist.

2. Purpose and target audience
Yadokae (やどかえ, "changing shells") is a care log for people in Japan who keep land hermit crabs. Land hermit crabs breathe through moist gills, so dry air is the biggest danger; when they molt they bury themselves in the sand for weeks and must not be dug up. Owners register a tank (sand depth, number of spare shells) and the crabs in it. They log temperature and humidity (24-28 C, 70-80%), the fresh-water and salt-water dishes, meals, each crab's molting period (dug in / came up), shell changes and a quick condition check (antennae, legs, out of its shell). The app shows charts, a molting timeline and alerts when something is off.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「ケースとヤドカリを登録する」 (Register a tank and a hermit crab), enter the first crab's name and tap 「保存」 (Save).
- きょう (Today): alerts, temperature and humidity (「記録」 Log), water dishes (「両方かえた」 Changed both / 真水 fresh / 海水 salt), meals, and a card for each crab (「潜った」 Dug in / 「出てきた」 Came up, 「引っ越した」 Changed shell, condition check).
- 湿度 (Humidity): two-week humidity and temperature charts and the log.
- 脱皮 (Molting): six-month molting timeline and each crab's molting log.
- ごはん (Food): three-week food table, meal and water dish logs.
- 設定 (Settings): tanks and crabs, and the water dish reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar. The Advertising age rating descriptor is set to Yes. There is no server of our own, account system, analytics SDK, payment processor or AI service. All records and photos stay on the device (SwiftData); notifications are local.

App Tracking Transparency: the permission dialog appears about one second after the tab screen is first shown, that is, after you register the first animal on the welcome screen. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general care guidelines. The app also reminds users that land hermit crabs are a protected species in Japan and should not be taken from the wild.

The app shares no source files with my other apps. There are no in-app purchases.
```
