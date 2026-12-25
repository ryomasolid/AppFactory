# 1.0.1 の審査メモ（英語・4000字まで）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものを使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob) at the bottom of each tab. Nothing else changes.

1. Screen recording
The attached recording (EraFusa-review-1.0.mp4) shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: launching the app -> registering an axolotl from the welcome screen -> logging the water temperature -> logging a feeding -> logging a water change and a waste cleanup -> the gill, body and behavior check -> the Temperature tab, the Food tab, the Gills & Body tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist.

2. Purpose and target audience
Era Fusa (えらふさ, "fluffy gills") is a care log for people in Japan who keep axolotls. Axolotls are cold-water amphibians (15-20 C); summer heat makes them stop eating and their external gills shrink. Owners log the water temperature, feedings (ate / refused), weekly water changes, daily waste cleanup, a quick gill and skin check (shrunken or forward-curled gills, white fuzz, haze, redness, floating) and the body length. The app shows the next feeding day from the length (daily under 10 cm, every 2 days under 18 cm, every 3 days for adults), a temperature chart, a feeding calendar and a growth chart, and shows alerts when something is off. Several axolotls can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「ウーパールーパーを登録する」 (Register an axolotl), enter a name (and optionally color, length, tank floor and cooling fan) and tap 「保存」 (Save).
- きょう (Today): alerts, water temperature (「記録」 Log), feeding (「食べた」 Ate / 「食べなかった」 Refused), water change (「水をかえた」) and cleanup (「フンを取った」), the gill and body check and the length.
- 水温 (Temperature): two-week temperature chart, water change, cleanup and temperature logs.
- ごはん (Food): four-week feeding calendar and the feeding log.
- エラ・体 (Gills & Body): two-week check table, growth chart and logs.
- 設定 (Settings): add or edit axolotls and the feeding-day reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar. The Advertising age rating descriptor is set to Yes. There is no server of our own, account system, analytics SDK, payment processor or AI service. All records and photos stay on the device (SwiftData); notifications are local.

App Tracking Transparency: the permission dialog appears about one second after the tab screen is first shown, that is, after you register the first animal on the welcome screen. All features work whether or not tracking is allowed.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to consult a veterinarian who treats amphibians when white fuzz or redness appears or the axolotl stops eating.

The app shares no source files with my other apps. There are no in-app purchases.
```
