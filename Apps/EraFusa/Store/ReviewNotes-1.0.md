# 1.0 の審査メモ（英語）

録画 `EraFusa-review-1.0.mp4` を添付し、2.1 の6項目に答える。撮り直しは scheme `EraFusaWalk`（Release）を `simctl io recordVideo` しながら流し、`avconvert --preset Preset640x480` で縮める。

```
1. Screen recording
The attached recording (EraFusa-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering an axolotl from the welcome screen -> logging the water temperature -> logging a feeding -> logging a water change and a waste cleanup -> the gill, body and behavior check -> the Temperature tab, the Food tab, the Gills & Body tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. The app shows no ads.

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
The app uses no third-party services or SDKs and makes no network requests. There are no ads, no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to consult a veterinarian who treats amphibians when white fuzz or redness appears or the axolotl stops eating.

The app shares no source files with my other apps. There are no in-app purchases.
```
