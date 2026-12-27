# よるモモ 1.0.1 の審査メモ（英語）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものをそのまま使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob) at the bottom of each tab. Nothing else changes.

1. Screen recording
The attached recording (YoruMomo-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: launching the app -> registering a sugar glider with its weight -> logging a dinner plate -> logging the weight and the room temperature -> the evening check (voice, activity, fur) -> logging time spent together -> the Weight tab, the Food tab, the Behavior tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist.

2. Purpose and target audience
Yorumomo (よるモモ, "night glider") is a care log for people in Japan who keep sugar gliders. Sugar gliders love sweet food; a diet heavy in fruit and nectar causes calcium deficiency and hind-leg paralysis, small weight losses matter, and stress can lead to self-biting. Owners log each dinner plate as four parts on a 0-5 scale (fruit, vegetables, protein such as insects or pellets, nectar) with whether calcium was added and how much was left, the weight, the room temperature, an evening check (voice, activity, fur condition) and time spent together. The app shows the weekly food balance, charts and alerts when something is off (too much sugar, no calcium for a week, 5-10% weight loss in two weeks, self-biting, cold room). Several sugar gliders can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「フクロモモンガを登録する」 (Register a sugar glider), enter a name (optionally coat, sex and weight) and tap 「保存」 (Save).
- こんや (Tonight): alerts, dinner plate (「ごはんを入れた」 Served), weight and room temperature (「記録」 Log), evening check, time together (「ふれあった」).
- 体重 (Weight): three-month weight chart and log.
- ごはん (Food): two-week plate chart, weekly balance and log.
- ようす (Behavior): two-week behavior table, time together and room temperature log.
- 設定 (Settings): add or edit sugar gliders and the dinner reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar. The Advertising age rating descriptor is set to Yes. There is no server of our own, account system, analytics SDK, payment processor or AI service. All records and photos stay on the device (SwiftData); notifications are local.

App Tracking Transparency: the permission dialog appears a few seconds after the tab screen is first shown, that is, after you register the first sugar glider on the welcome screen. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to consult a veterinarian who treats exotic animals when weight drops quickly, the animal bites itself or its hind legs weaken.

The app shares no source files with my other apps. There are no in-app purchases.
```
