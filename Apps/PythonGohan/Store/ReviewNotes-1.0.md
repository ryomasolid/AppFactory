# 1.0 の審査メモ（英語）

録画 `PythonGohan-review-1.0.mp4` を添付し、2.1 の6項目に答える。撮り直しは scheme `PythonGohanReviewWalk`（Release）を `simctl io recordVideo` しながら流して縮める。

```
1. Screen recording
The attached recording (PythonGohan-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a female ball python with her weight from the welcome screen -> logging a meal she ate (prey weight 140 g) -> logging two refused meals, which shows the fasting card with the day count -> recording today's weight -> marking "eyes went blue" and then "shed" with the shed quality -> recording the enclosure's hot side, cool side and humidity -> the Meals tab (12-week grid), the Shed tab, the Weight & Temperature tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. The app shows no ads.

2. Purpose and target audience
Python Gohan (パイソンごはん) is a care log for people in Japan who keep pet ball pythons (and other snakes). Ball pythons often refuse food for weeks or months in winter, in the breeding season or before shedding, and owners worry about whether a fast is dangerous. The main indicator is weight loss, not the number of days. Owners log each feeding attempt in one tap (ate / refused / regurgitated); after two refusals the app shows the fasting day count and the weight lost since the fast began, with a caution at 5% and a suggestion to see a vet above 10%. It also suggests the next feeding day and prey size from body weight, tracks sheds (blue eyes, shed quality, usual interval), the enclosure temperature gradient and humidity, and shows a weight chart. Several snakes can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「ヘビを登録する」 (Register a snake), enter a name (and optionally the weight) and tap 「保存」 (Save).
- きょう (Today): alerts, the fasting card, the next feeding card with 「食べた」「食べなかった」「吐き戻した」 (Ate / Refused / Regurgitated), the shed card (「目が青くなった」 Eyes went blue / 「脱皮した」 Shed), weight entry and the enclosure temperature.
- ごはん (Meals): 12-week grid, numbers and all feedings (tap to edit, swipe to delete).
- 脱皮 (Shed): next shed, usual interval and all sheds.
- 体重・温度 (Weight & Temperature): weight chart and lists.
- 設定 (Settings): add or edit snakes and the feeding-day reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
The app uses no third-party services or SDKs and makes no network requests. There are no ads, no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to see a reptile veterinarian when a snake keeps losing weight or keeps regurgitating.

The app shares no source files with my other apps. There are no in-app purchases.
```
