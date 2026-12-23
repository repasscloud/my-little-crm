# Google Play store listing assets

Upload-ready assets for the Google Play listing of My Little CRM
(`com.repasscloud.mylittlecrm`).

| Asset | File(s) | Size | Play requirement |
| --- | --- | --- | --- |
| App icon | `app-icon-512.png` | 512 × 512 | PNG/JPEG, ≤ 1 MB, 512 × 512 |
| Featured graphic | `featured-graphic-1024x500.png` | 1024 × 500 | PNG/JPEG, ≤ 15 MB, 1024 × 500 |
| Phone screenshots | `screenshots/phone/*.png` (6) | 1080 × 1920 (9:16) | 2–8, each side 320–3,840 px |
| 7-inch tablet screenshots | `screenshots/tablet-7in/*.png` (6) | 1080 × 1920 (9:16) | up to 8, each side 320–3,840 px |
| 10-inch tablet screenshots | `screenshots/tablet-10in/*.png` (6) | 1620 × 2880 (9:16) | up to 8, each side 1,080–7,680 px |
| Video | a YouTube link: see [YOUTUBE.md](../YOUTUBE.md) | 1920 × 1080 | public or unlisted, ads off, not age-restricted |

All images are 24-bit PNGs (no alpha), each well under 1 MB. Upload screenshots
in filename order.

## How they're made

The screenshots are rendered from the real app widgets with fictional sample
data (no real companies or people), so they always match the current UI:

- `tool/store_listing/screenshots_test.dart` pumps the app at each device size
  and captures the screens.
- `tool/store_listing/graphics.py` builds the icon (launcher art on white) and
  the featured graphic, and flattens the screenshots.

Regenerate everything after UI changes with:

```sh
tool/store_listing/generate.sh
```

Requires Flutter and Python 3 with Pillow. The script is not part of
`flutter test` (it lives outside `test/`), so CI is unaffected.

---

## Short description (75 characters)

Keep a record of who you spoke with, what was said, and what they promised.

## Full description (4,000 characters at most)

My Little CRM is a simple, private way to keep track of your own conversations with companies, services and people.

Called your energy provider, bank, insurer or landlord? Write down who you spoke with, what was discussed and what was promised, so the next time you call you have the details in front of you.

WHY KEEP YOUR OWN RECORD?
Important conversations get scattered across phone calls, emails, chats and letters. When a promised callback never comes or a refund goes missing, your own dated notes help you stay on top of it.

LOG EVERY INTERACTION
• Record the company or person you dealt with
• Note how you were in touch: phone, email, SMS, letter, chat or other
• Save the name, phone number or email address of the person you spoke to
• Keep reference, ticket and case numbers together
• Write down what they promised, such as "refund within 5 business days"
• Attach photos, letters and other files

NEVER MISS A FOLLOW-UP
Set a follow-up date on any interaction and get a reminder when it's due. The Follow-ups screen shows everything still outstanding. You can hide the details so nothing personal shows on your lock screen.

SEE THE FULL HISTORY
Open any company or person to see every interaction with them in order.

SEARCH
Find a past conversation, reference number or promise in seconds.

EXPORT AND BACK UP
Export a history as a PDF to share, print or attach to a complaint, or as a JSON file for your own records. Save a backup of everything, wherever you choose, and restore it when you need it.

MADE FOR PHONES AND TABLETS
Light and dark appearance, side-by-side lists and details on larger screens, and support for larger text. Available in English, German, Spanish, French, Italian, Korean and Portuguese.

PRIVATE BY DESIGN
• No account or sign-up
• Works fully offline
• The app never sends your records to us
• No ads, no analytics, no tracking

My Little CRM is made for personal, at-home use: an easy way to keep your own record and stay ahead.

## Release notes (500 characters at most)

For 1.2.0 (build 20). Paste it all, tags included:

```
<en-US>
New in 1.2.0:

• Attach photos, letters and other files
• Get reminders when a follow-up is due
• Back up and restore everything
• Undo deletes, merges and completed follow-ups
• Save phone numbers and email addresses
• Use the app in seven languages, in light or dark
• Faster search and a fresh look for phones, tablets and foldables

Still private by design: no account, works offline, and the app never uploads your data.
</en-US>
```
