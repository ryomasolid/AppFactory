# くしゅん帳 1.0.1 の審査メモ（英語）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものをそのまま使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob). Nothing else changes.

1. Screen recording
The attached recording shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: launching the app -> counting sneezes and nose blows -> choosing symptom levels -> logging the day's habits -> adding a medicine and marking it as used (the remaining count goes down) -> adding a doctor's appointment (the notification permission request appears) -> sharing the summary as a PDF -> the calendar and charts -> Settings. There is no account, login, user-generated content shared with others, or paid content.

2. Purpose and target audience
Kushun-cho (くしゅん帳) is a personal diary for people in Japan with hay fever or allergic rhinitis. Doctors ask when and how badly symptoms occur, and patients often cannot answer. Users tap to count sneezes and nose blows, pick a level for nasal congestion, itchy eyes and effect on daily life, record the medicines they already use, and show a one-page summary at the clinic.

3. How to access the main features
No login or setup is needed. Tap 「はじめる」 (Start).
- きょう (Today): counters, symptom levels, medicines, habits, memo. The arrows open past days; the gear opens Settings.
- ふりかえり (Look back): calendar, four-week chart, comparison of days with and without a habit.
- くすり (Medicines): add a medicine, times per day, remaining doses and a daily reminder.
- 受診メモ (Visit note): next appointment and the summary, which can be shared as a PDF.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar on each tab. There are no full-screen ads. The Advertising age rating descriptor is set to Yes. Builds that are not installed from the App Store, including the one you review, request Google's test ads, so the banner may read "Test Ad". There is no server of our own, account system, analytics SDK, payment processor or AI service. All records stay on the device and are never passed to the ad SDK; notifications are local. Settings contains web links that open in the browser.

App Tracking Transparency: the permission dialog appears a few seconds after you tap 「はじめる」 (Start). All features work whether or not tracking is allowed.

5. Regional differences
The app works the same way in every region. The interface is in Japanese.

6. Medical information
The app is a diary. It does not diagnose, rate severity, measure anything with sensors, or recommend a medicine or dose; times per day are entered by the user. The level boundaries (for example 6-10 sneezes a day) follow the symptom table of the Japanese practice guideline for allergic rhinitis, as published by the Ministry of Health, Labour and Welfare. Sources are linked in Settings under 「参考にした資料」 (References). The app tells users to consult a doctor or pharmacist before changing medicines.

All text, the icon and the illustrations are my own work. The app shares no source files with my other apps. There are no in-app purchases.
```
