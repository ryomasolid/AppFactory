# 1.0 の審査メモ（英語）

新規アプリは「2.1 Information Needed」で止められやすいので、はじめから録画 `UsaMogu-review-1.0.mp4` を添付し、6項目に答える。撮影環境は書かない。
撮り直しは scheme `UsaMoguWalkthrough`（Release・`-noAds`）を `simctl io recordVideo` しながら流し、`avconvert --preset Preset640x480` で縮める。

```
1. Screen recording
The attached recording (UsaMogu-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a rabbit from the welcome screen -> adding a normal tummy check -> adding a check with no droppings, which shows the urgent GI stasis alert -> adding a normal check again, which clears the alert -> recording the room temperature and humidity -> recording a weight on the Weight tab -> starting a molt and marking brushing as done on the Grooming tab -> the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. Ads are not shown in the recording; in normal use a banner appears at the bottom of each tab after the consent and App Tracking Transparency prompts.

2. Purpose and target audience
UsaMogu (うさもぐ) is a daily health log for people in Japan who keep pet rabbits. Rabbits hide illness, and gastrointestinal stasis can become life-threatening within hours, so owners are advised to check appetite and droppings every day. The app records a quick morning/evening "tummy check" (pellets, hay, droppings, urine), flags "not eating" or "no droppings" as urgent and repeated small droppings as a warning, charts weekly weight with month-over-month change, suggests a daily pellet amount from age and weight, tracks molting and grooming (brushing, nails, scent glands, teeth, ears, vet check-ups), and warns when the room is too hot. Several rabbits can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「うちの子を登録する」 (Register my rabbit), enter a name and tap 「保存」 (Save).
- おなか (Tummy): profile, alerts, 「おなかチェックをつける」 (Add a tummy check), stats, daily food guideline, room temperature (type values and tap 「記録」), and checks from the last 3 days.
- 体重 (Weight): enter grams and tap 「記録」; change since last time and over a month; chart.
- お手入れ (Grooming): 「換毛期が始まった」 starts a molt; each grooming task has a 「やった」 (Done) button.
- 設定 (Settings): add or edit rabbits, and turn on the morning reminder (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
The only third-party service is Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) for a banner ad at the bottom of each tab. The App Tracking Transparency prompt is shown before ads are requested. There is no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese. In regions where Google requires it, the consent form is shown before ads.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts, pellet amounts, grooming intervals and temperature ranges are general husbandry guidelines; the app tells users to see a rabbit-savvy veterinarian when their rabbit seems unwell. It does not diagnose.

The app shares no source files with my other apps. There are no in-app purchases.
```
