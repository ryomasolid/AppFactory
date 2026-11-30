# 1.0 の審査メモ（英語）

録画 `Yadokae-review-1.0.mp4`（scheme `YadokaeWalk` の Release を収録）。

```
1. Screen recording
The attached recording (Yadokae-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a tank together with the first hermit crab -> logging the temperature and humidity -> logging a water dish change -> logging a meal -> the crab's condition check -> marking that the crab dug in to molt and came back up -> the Humidity tab, the Molting tab, the Food tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. The app shows no ads.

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
The app uses no third-party services or SDKs and makes no network requests. There are no ads, no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general care guidelines. The app also reminds users that land hermit crabs are a protected species in Japan and should not be taken from the wild.

The app shares no source files with my other apps. There are no in-app purchases.
```
