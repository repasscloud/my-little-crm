# YouTube videos

Two versions of the same one-minute walkthrough, 1920 × 1080 with a voice-over:

```sh
python3 tool/store_listing/youtube.py android
python3 tool/store_listing/youtube.py iphone
```

They go to `dist/youtube/android/` and `dist/youtube/iphone/`, each with subtitles
(`.srt`) and a thumbnail. To record the app again after a UI change, run
`tool/store_listing/app_preview_android.sh` or `tool/store_listing/app_preview.sh`,
then check the cut times in `youtube.py`.

## Settings for both

- Audience: not made for kids. Age restriction: none.
- Category: Science & Technology. Language: English.
- Subtitles: upload the `.srt`, "With timing".
- Android: visibility Public or Unlisted (not Private), embedding allowed, and
  monetisation off, or Google Play won't show it. Then paste its full
  `https://www.youtube.com/watch?v=...` address into Play Console, under
  Grow users > Store presence > Main store listing > Video.

## Android (use this one on Google Play)

**Title**

```
My Little CRM for Android: keep a record of every call and promise
```

**Description**

```
Ever been told "we have no record of that call"? My Little CRM keeps your own private record of who you spoke with, what was said, and what they promised.

Get it on Google Play: https://play.google.com/store/apps/details?id=com.repasscloud.mylittlecrm

In this video:
• Log a call, email, chat or letter in seconds
• Keep names, reference numbers, promises and files together
• See which follow-ups are still outstanding, and get a reminder
• Open any company to see the full history, and export it as a PDF
• Search for a name, a reference number or a word like "refund"

Private by design: no account, no ads and no tracking. It works offline, and your records stay on your device.

More about the app: https://repasscloud.com/products/my-little-crm/
Privacy: https://repasscloud.com/legal/my-little-crm-privacy/
Help: https://repasscloud.com/contact/

Made by RePass Cloud in Australia. The companies and people shown are fictional. The voice is computer-generated.

#MyLittleCRM #Android #Productivity
```

**Tags**

```
my little crm, personal crm, call log, conversation log, contact history, customer service complaint, how to complain, refund tracker, follow up reminder, case number, reference number, consumer rights, record keeping, offline app, private app, no account app, repass cloud, android app, google play
```

## iPhone

**Title**

```
My Little CRM for iPhone: keep a record of every call and promise
```

**Description**

```
Ever been told "we have no record of that call"? My Little CRM keeps your own private record of who you spoke with, what was said, and what they promised.

Download on the App Store: https://apps.apple.com/app/my-little-crm/id6848443858

In this video:
• Log a call, email, chat or letter in seconds
• Keep names, reference numbers, promises and files together
• See which follow-ups are still outstanding, and get a reminder
• Open any company to see the full history, and export it as a PDF
• Search for a name, a reference number or a word like "refund"

Private by design: no account, no ads and no tracking. It works offline, and your records stay on your device.

More about the app: https://repasscloud.com/products/my-little-crm/
Privacy: https://repasscloud.com/legal/my-little-crm-privacy/
Help: https://repasscloud.com/contact/

Made by RePass Cloud in Australia. The companies and people shown are fictional. The voice is computer-generated.

#MyLittleCRM #iPhone #Productivity
```

**Tags**

```
my little crm, personal crm, call log, conversation log, contact history, customer service complaint, how to complain, refund tracker, follow up reminder, case number, reference number, consumer rights, record keeping, offline app, private app, no account app, repass cloud, iphone app, app store
```
