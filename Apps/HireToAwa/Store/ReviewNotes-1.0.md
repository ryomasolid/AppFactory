# 1.0 の審査メモ（英語）

録画 `HireToAwa-review-1.0.mp4` を添付し、2.1 の6項目に答える。撮り直しは scheme `HireToAwaWalk`（Release）を `simctl io recordVideo` しながら流し、`avconvert --preset Preset640x480` で縮める。

```
1. Screen recording
The attached recording (HireToAwa-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a betta from the welcome screen -> logging a water change and the water temperature -> logging two feedings -> the fin check (fins, body, swimming) -> logging a flaring session and a bubble nest -> the Water tab, the Food tab, the Fins tab and the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. The app shows no ads.

2. Purpose and target audience
Hire to Awa (ひれとあわ, "fins and bubbles") is a care log for people in Japan who keep betta fish. Bettas are often kept in small bowls or tanks, where the water gets dirty quickly and the temperature drops easily; dirty or cold water leads to fin rot and ich. Owners enter the volume of the tank, and the app shows the next water change date (every 2 days up to 1 L, 4 days up to 3 L, 7 days up to 10 L). They log water changes with the amount and water conditioner, water temperature (25-28 C range), a quick fin and body check (white fin edges, melting fins, white spots, raised scales, bloating), pellet counts with a weekly fasting day, flaring sessions and bubble nests. The app shows alerts when something is off. Several bettas can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「ベタを登録する」 (Register a betta), enter a name (and optionally strain, sex, tank volume and heater) and tap 「保存」 (Save).
- きょう (Today): alerts, water change (「水をかえた」 Changed the water), water temperature, feeding (「あげた」 Fed / 「絶食日にする」 Fasting day), the fin check, flaring and bubble nests.
- みず (Water): two-week temperature chart, water change log and temperature log.
- ごはん (Food): two-week food chart and the feeding log.
- ひれ (Fins): two-week fin check table, flaring and bubble nest log.
- 設定 (Settings): add or edit bettas and the water change reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
The app uses no third-party services or SDKs and makes no network requests. There are no ads, no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to consult an aquarium shop or a veterinarian who treats fish when fins melt, scales rise or the fish stops eating.

The app shares no source files with my other apps. There are no in-app purchases.
```
