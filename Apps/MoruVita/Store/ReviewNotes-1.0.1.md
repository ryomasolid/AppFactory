# もるビタ 1.0.1 の審査メモ（英語）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものをそのまま使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob) at the bottom of each tab. Nothing else changes.

1. Screen recording
The attached recording (MoruVita-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: launching the app -> registering a guinea pig with its weight -> logging vegetables given (vitamin C is calculated) -> logging the weight, room temperature and humidity -> the daily check (hay, eating, coat and skin, movement) -> the Vitamin C tab, the Weight tab, the Daily check tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist.

2. Purpose and target audience
Moruvita (もるビタ) is a care log for people in Japan who keep guinea pigs. Guinea pigs cannot make or store vitamin C, so they need it every day; a lack of it causes scurvy (joint pain, bleeding gums). They also hide illness, so weight loss, hay intake and drooling (overgrown teeth) are important signs. Owners pick a vegetable and its weight in grams (the app calculates vitamin C from a per-100g table), or log pellets and supplements, and compare the daily total with a target based on the guinea pig's weight. They also log the weight, the room temperature and humidity, and a daily check. The app shows charts and alerts when something is off (low vitamin C, 5-10% weight loss in two weeks, not eating hay, drooling, limping, hot or humid room). Several guinea pigs can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「モルモットを登録する」 (Register a guinea pig), enter a name (optionally breed, color, sex and weight) and tap 「保存」 (Save).
- きょう (Today): alerts, vitamin C (pick a vegetable, then 「あげた」 Given), weight and room (「記録」 Log), daily check.
- ビタミンC (Vitamin C): two-week chart with the daily target, weekly summary and log.
- 体重 (Weight): three-month weight chart and log.
- ようす (Daily check): two-week table, room temperature chart and log.
- 設定 (Settings): add or edit guinea pigs, the pellet's vitamin C content and opening date, and the vitamin C reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar. The Advertising age rating descriptor is set to Yes. There is no server of our own, account system, analytics SDK, payment processor or AI service. All records and photos stay on the device (SwiftData); notifications are local.

App Tracking Transparency: the permission dialog appears a few seconds after the tab screen is first shown, that is, after you register the first guinea pig on the welcome screen. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. Vitamin C values per 100 g come from the public Standard Tables of Food Composition in Japan. The alerts are general guidelines, not a diagnosis; the app tells users to consult a veterinarian who treats small animals when the guinea pig stops eating, drools, loses weight quickly or limps.

The app shares no source files with my other apps. There are no in-app purchases.
```
