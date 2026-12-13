# Privacy and content answers for both consoles

Matches what this build does (Dec 2026): no ads, no analytics SDK, no tracking, no AI services.
Update this file, ios/Runner/PrivacyInfo.xcprivacy and both consoles together when that changes
(for example when the NestJS backend, Firebase push or crash reporting is added).

## Apple App Privacy ("nutrition label")
Tracking: **No** (no ATT prompt, no IDFA).
Data collected, all **Linked to you**, **not used for tracking**, purpose **App Functionality**:
- Contact info: Name, Email address, Phone number
- Identifiers: User ID
- User content: Other user content (chat, posts, reels, reports), Photos or videos (posts/reels you upload)
- Purchases: Purchase history
Not collected: location, contacts, browsing/search history, health, financial info, sensitive info,
diagnostics (add "Crash data" if you add crash reporting), audio data (lives are streamed in real time and not stored).

## Google Play Data safety
- Does the app collect or share user data? **Yes, collects.** Shared with third parties: **No**
  (service providers acting for you do not count as sharing).
- Encrypted in transit: **Yes**. Users can request deletion: **Yes**,
  URL https://umigo-app.onrender.com/legal/delete-account.html
- Collected (required unless noted), purpose App functionality + Account management:
  - Personal info: Name, Email address, Phone number, User IDs
  - Photos and videos: Photos, Videos (optional, only what users post)
  - Audio: Voice or sound recordings: **No** (live audio is streamed, not collected)
  - Messages: Other in-app messages (chat), purpose App functionality + Fraud prevention/security
  - Financial info: Purchase history
  - App activity: Other user-generated content (posts, reels, reports)
- Not collected: location, contacts, calendar, files, health, web history, device IDs for ads.

## Permissions (both stores)
Camera and Microphone: going live and voice typing. Speech recognition (iOS): voice typing.
No location, contacts, photos library, SMS, call log, background location or foreground service.
Android BLUETOOTH_CONNECT: route live audio to Bluetooth headsets (runtime permission, no declaration).

## Age rating
- Apple (2026 questionnaire): User-generated content **Yes**, Messaging and chat **Yes**, Live streaming **Yes**,
  In-app purchases **Yes**, Mature/suggestive themes **Infrequent** (user streams; moderated),
  Gambling or loot boxes **No**, Unrestricted web access **No**, AI chat **No**. Expect **18+**; also set the
  app's own age gate to 18 (done in sign-up).
- Google Play IARC: Social / communication app; users interact **Yes**, shares location **No**,
  digital purchases **Yes**, user-generated content **Yes**. Target audience: **18 and over** only.

## App Review notes (Apple) / App access (Google)
> Umigo is a live streaming app. Sign in with this demo account: phone +91 90000 00000, code 123456
> (or tap "Look around as a guest"). To see a live: Home > Live now, or Go live from the + tab (allow camera
> and microphone). Coins are consumable in-app purchases (Buy coins). Safety: every live, profile, reel, post
> and chat message has Report and Block; reports reach our moderation queue (reviewed within 24 h);
> Umi Guard filters chat and checks live video on-device. Account deletion: Profile > Privacy & safety >
> Delete account. Users must be 18+ and accept the Terms at sign-up. No features are hidden or switched on
> remotely. The live server stays on during review.
(Replace the demo login with a real one once the backend has accounts.)

## Other declarations
- Ads: **No ads**. News app: No. Health: No. Financial features: No (payouts to creators are not a financial product; revisit if that changes).
- Government app: No. Children (Families): **Not designed for children**.
- Export compliance: uses only standard encryption (HTTPS, WebRTC DTLS-SRTP), so ITSAppUsesNonExemptEncryption = NO (set in Info.plist).
- EU trader status (both stores): you are a trader if you earn money from the app; you will need a public address, email and phone.
- Third-party AI (Apple 5.1.2(i)): not used. If you add one, ask consent in the app first.
