# 1.0 の審査メモ（英語）

録画 `HariNuku-review-1.0.mp4` を添付し、2.1 の6項目に答える。撮り直しは scheme `HariNukuReviewTour`（Release・`-noAds`）を `simctl io recordVideo` しながら流して縮める。

```
1. Screen recording
The attached recording (HariNuku-review-1.0.mp4) shows the Release build of this version from a fresh install: launching the app -> registering a male hedgehog from the welcome screen -> lowering the cage temperature with the minus button and recording 19.5 C, which shows the urgent alert for a possible hibernation attempt -> raising it and recording again -> recording last night's food served/left and wheel activity -> recording today's weight -> the Temperature tab (7-day chart) -> the Weight & Food tab -> marking nail trimming as done on the Care tab -> the Settings tab. The app has no account registration, login, user-generated content shared with others, or paid content, so none of those flows exist. Ads are not shown in the recording; in normal use a banner appears at the bottom of each tab after the consent and App Tracking Transparency prompts.

2. Purpose and target audience
HariNuku (はりぬく) is a care log for people in Japan who keep pet African pygmy hedgehogs. Hedgehogs are very sensitive to cold: below about 20 C they can go into a hibernation attempt, which can be fatal, and above about 32 C they risk heat stroke. Owners record the cage temperature in the morning and evening with one tap, and the app warns when it is too cold or too hot, or when it got cold during the night. It also logs last night's food, droppings and wheel activity (hedgehogs are nocturnal), weight with alerts for sudden loss, and a care schedule (nail trimming, bath, bedding, wheel cleaning, checkups). Several hedgehogs can be registered.

3. How to access the main features
No login, setup or sample files are needed. On first launch, tap 「うちの子を登録する」 (Register my hedgehog), enter a name and tap 「保存」 (Save).
- きょう (Today): alerts, the cage temperature card (minus/plus buttons and 「この温度を記録」 Record this temperature), 「ゆうべの様子をつける」 (Log last night), weight entry, and the next care items.
- 温度 (Temperature): 7-day chart, daily lows/highs and all readings (swipe to delete).
- 体重・ごはん (Weight & Food): weight chart, food eaten per night, and the lists.
- お世話 (Care): 「やった」 (Done) for each care item; long-press for another date.
- 設定 (Settings): add or edit hedgehogs, the comfortable temperature range, and reminders (the system permission request appears).
Photos are chosen with the system photo picker; no camera or photo library permission is requested.

4. External services
The only third-party service is Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) for a banner ad at the bottom of each tab. The App Tracking Transparency prompt is shown before ads are requested. There is no server of our own, no account system, no analytics SDK, no payment processor and no AI service. All records and photos stay on the device (SwiftData); notifications are local.

5. Regional differences
The app functions the same way in every region. The interface is in Japanese. In regions where Google requires it, the consent form is shown before ads.

6. Regulated industry / third-party material
The app is not in a regulated industry and contains no protected third-party material. All text, the icon and the illustrations are my own work. The alerts are general guidelines, not a diagnosis; the app tells users to see an exotic-animal veterinarian when a hedgehog feels cold, wobbles or stops eating.

The app shares no source files with my other apps. There are no in-app purchases.
```
