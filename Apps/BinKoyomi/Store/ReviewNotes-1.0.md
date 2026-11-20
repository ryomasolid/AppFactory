# 1.0 の審査メモ（英語）

録画 `BinKoyomi-review-1.0.mp4` を添付し、2.1 の6項目に答える。撮り直しは scheme `BinKoyomiWalkthrough`（Release・`-noAds`）を `simctl io recordVideo` しながら流し、`avconvert --preset Preset640x480` で縮める。

```
1. Screen recording
The attached recording (BinKoyomi-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering three stag beetle larvae at once from the welcome screen -> opening larva OK-01 on the Larvae tab -> recording a bottle change with the larva's weight -> recording a bottle check with a visible pupal chamber, which shows the "do not move" alert -> advancing the stage -> the Schedule tab -> recording the room temperature on the Temperature tab -> the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. Ads are not shown in the recording; in normal use a banner appears at the bottom of each tab after the consent and App Tracking Transparency prompts.

2. Purpose and target audience
BinKoyomi (ビンこよみ, "bottle calendar") is a breeding log for hobbyists in Japan who raise stag beetles and rhinoceros beetles (for example Dorcus hopei, Dorcus titanus, Dynastes hercules and Japanese rhinoceros beetles) from larvae. Breeders keep each larva in its own bottle of fungus or fermented mat that must be replaced every one to three months, and they track each larva's weight, bloodline and stage. The app gives each larva a code, schedules the next bottle change from the species, instar and medium, charts weight, records bottle checks (eaten percentage, water, wandering, pupal chamber), stops the schedule during the prepupa and pupa stages, predicts eclosion and the first feeding date, and compares the room temperature with each species' range.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「幼虫を登録する」 (Register larvae), optionally change the count, and tap 「保存」 (Save).
- 予定 (Schedule): counts by stage, alerts from recent bottle checks, and upcoming bottle changes / eclosions / feeding dates. Tap a row to open the larva.
- 個体 (Larvae): list by stage; + adds larvae. On a larva: 「ビンを替えた」 (Changed bottle, with weight), 「見回り」 (Bottle check), 「段階を進める」 (Advance stage), next schedule, weight chart and history.
- 温度 (Temperature): record the current, minimum and maximum temperature.
- 設定 (Settings): turn on the morning reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
The only third-party service is Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) for a banner ad at the bottom of each tab. The App Tracking Transparency prompt is shown before ads are requested. There is no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese. In regions where Google requires it, the consent form is shown before ads.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The intervals, durations and temperature ranges are general husbandry guidelines. The app does not sell or trade animals.

The app shares no source files with my other apps. There are no in-app purchases.
```
