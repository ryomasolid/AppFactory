# へらカフェ 1.0.1 の審査メモ（英語）

1.0 のメモの 1 と 4 を広告ありに直したもの。録画は 1.0 のものをそのまま使う（広告以外の画面は同じ）。

```
Version 1.0.1 adds a banner ad (Google AdMob). Nothing else changes.

1. Screen recording
The attached recording shows version 1.0 (the previous version, without ads; the other screens are unchanged) from a fresh install: launching the app -> entering the usual number of cups -> choosing a goal and pace -> logging drinks -> logging how the body feels -> the step plan and "stay one more week" -> history charts -> Settings and adding a custom drink. There is no account, login, user-generated content shared with others, or paid content.

2. Purpose and target audience
HeraCafe (へらカフェ) is for adults in Japan who want to drink less caffeine without stopping suddenly. The user enters their usual drinks and picks a goal; the app draws a plan that goes down one step a week. The user taps a button for each drink and sees how much is left for the day, and can stay on the same step for another week when they have headaches or feel sleepy.

3. How to access the main features
No login is needed. Tap 「はじめる」 (Start), enter the usual cups, tap 「つぎへ」 (Next), choose a goal and pace, then tap 「この階段ではじめる」 (Start with this plan).
- きょう (Today): remaining amount, drink buttons, today's drinks, how the body feels.
- 階段 (Steps): the plan and 「もう1週このまま」 (stay one more week).
- これまで (History): four-week charts and a comparison of sleep after late drinks.
- 設定 (Settings): cut-off time, reminders (the notification permission request appears), drinks, references.

4. External services
Google AdMob (Google Mobile Ads SDK with Google's User Messaging Platform) only, for one banner ad above the tab bar on each tab. There are no full-screen ads. The Advertising age rating descriptor is set to Yes. Builds that are not installed from the App Store, including the one you review, request Google's test ads, so the banner may read "Test Ad". There is no server of our own, account system, analytics SDK, payment processor or AI service. All records stay on the device and are never passed to the ad SDK; notifications are local. Settings contains web links that open in the browser.

App Tracking Transparency: the permission dialog appears a few seconds after you finish making the first plan. All features work whether or not tracking is allowed.

5. Regional differences
The app works the same way in every region. The interface is in Japanese.

6. Health information
The app is a diary and a drink planner. It does not diagnose or treat any condition, measure anything with sensors, or deal with medicines. Caffeine amounts come from the fact sheet of the Food Safety Commission of Japan; the daily guide values (400 mg for adults, 200 mg when pregnant or breastfeeding) are from the European Food Safety Authority as cited there; cutting down gradually follows public advice from Cornell Health. All sources are linked in Settings under 「参考にした資料」 (References). The app tells users who are pregnant, take medicines or have lasting symptoms to consult a doctor.

All text, the icon and the illustrations are my own work. The app shares no source files with my other apps. There are no in-app purchases.
```
