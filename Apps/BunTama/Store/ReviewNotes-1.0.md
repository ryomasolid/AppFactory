# 1.0 の審査メモ（英語）

録画 `BunTama-review-1.0.mp4` を添付し、2.1 の6項目に答える。撮り直しは scheme `BunTamaWalkthrough`（Release）を `simctl io recordVideo` しながら流し、`avconvert --preset Preset640x480` で縮める。

```
1. Screen recording
The attached recording (BunTama-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a female Java sparrow with her weight from the welcome screen -> tapping "Good morning" (the room got light) -> tapping two breeding signs seen today -> logging an egg -> starting "sitting on eggs" -> recording today's weight -> starting a moult -> tapping "Good night" (the cage was covered) -> the Eggs tab, the Breeding & Light tab, the Weight & Moult tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. The app shows no ads.

2. Purpose and target audience
Buntama (ぶんたま) is a care log for people in Japan who keep pet Java sparrows (bunchou). Female Java sparrows often keep laying eggs when the days are long, a nest is in the cage or the food is rich, and chronic laying can lead to soft-shelled eggs and egg binding. Owners log when the room got light and when the cage was covered (two taps), the breeding signs they saw that day and each egg with its shell condition. The app shows the light hours (alert above 12 hours), how many of the last 7 days had breeding signs with tips to calm it down, alerts for too many eggs or weak shells, the days of sitting on eggs, a list of egg-binding signs that need a vet, and a weight chart with moults. Several birds can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「文鳥を登録する」 (Register a Java sparrow), enter a name (and optionally the sex and weight) and tap 「保存」 (Save).
- きょう (Today): alerts, the light card with 「おはよう」「おやすみ」 (Good morning / Good night), today's breeding signs, the egg card (「卵を産んだ」 Laid an egg / 「抱卵をはじめた」 Started sitting), the moult card and weight entry.
- たまご (Eggs): yearly counts, egg-binding signs and all eggs grouped by clutch (tap to edit, swipe to delete).
- 発情・明るさ (Breeding & Light): 4-week grid of breeding signs, 2-week light-hours chart and the light log.
- 体重・換羽 (Weight & Moult): weight chart and lists.
- 設定 (Settings): add or edit birds, the usual light schedule and the bedtime reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
The app uses no third-party services or SDKs and makes no network requests. There are no ads, no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to see an avian veterinarian when an egg does not come out or the bird keeps losing weight.

The app shares no source files with my other apps. There are no in-app purchases.
```
