# 1.0 の審査メモ（英語）

録画 `NekoChikko-review-1.0.mp4` を添付し、2.1 の6項目に答える。撮り直しは scheme `NekoChikkoWalkthrough`（Release・`-noAds`）を `simctl io recordVideo` しながら流し、`avconvert --preset Preset640x480` で縮める。

```
1. Screen recording
The attached recording (NekoChikko-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a male cat from the welcome screen -> recording two urinations with one tap each (medium and small) -> recording a urination with straining, which shows the urgent alert for male cats -> recording a stool -> recording a vomit -> recording today's water intake -> the 14-day History tab -> recording a weight on the Water & Weight tab -> the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. Ads are not shown in the recording; in normal use a banner appears at the bottom of each tab after the consent and App Tracking Transparency prompts.

2. Purpose and target audience
NekoChikko (ねこちっこ) is a daily urine log for cat owners in Japan. Urinary diseases are very common in cats: cystitis and bladder stones show up as small, frequent urination, kidney disease and diabetes as large volumes and heavy drinking, and a blocked urethra in male cats can be fatal within a day. The app lets owners record each urination with one tap by clump size, compares today with the cat's own average over the past 14 days, and shows alerts for small frequent urination, several heavy days, blood, straining and 24 hours without urine. It also logs stool, vomiting, daily water intake (per kg of body weight) and weight. Several cats can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「うちの猫を登録する」 (Register my cat), enter a name and tap 「保存」 (Save).
- きょう (Today): alerts, one-tap 小/中/大 (small/medium/large) urination buttons, 「血・力み・トイレ以外も記録する」 (record blood/straining/outside the box), 「うんち」 (stool), 「吐いた」 (vomit), today's count vs. normal, water intake, and today's records.
- 記録 (History): 14-day chart and the list by day.
- 水・体重 (Water & Weight): water per kg chart and weight entry/chart.
- 設定 (Settings): add or edit cats, and turn on reminders (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
The only third-party service is Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) for a banner ad at the bottom of each tab. The App Tracking Transparency prompt is shown before ads are requested. There is no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese. In regions where Google requires it, the consent form is shown before ads.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to see a veterinarian right away when a cat cannot urinate, has blood in the urine or seems unwell.

The app shares no source files with my other apps. There are no in-app purchases.
```
