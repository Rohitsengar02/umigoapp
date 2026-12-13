# Releasing Umigo to the App Store and Google Play

Files here: listing.md (store text), privacy-answers.md (App Privacy, Data safety, age rating,
reviewer notes), iap-products.md (coin products), graphics/ (icons, Play feature graphic),
screenshots/ (draft screenshots from the web build).

## GitHub secrets (Settings > Secrets and variables > Actions)
| Secret | What |
|---|---|
| ANDROID_KEYSTORE_BASE64 | `base64 -w0 upload-keystore.jks` (make it once, see below; back it up) |
| ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD | from the keystore |
| PLAY_SERVICE_ACCOUNT_JSON | optional: Play Console API service account, to upload from CI |
| APP_STORE_CONNECT_KEY_ID, APP_STORE_CONNECT_ISSUER_ID | App Store Connect > Users and Access > Integrations > API key (Admin role, for cloud signing) |
| APP_STORE_CONNECT_KEY_P8 | the text of that AuthKey_XXXX.p8 file |
| APPLE_TEAM_ID | 10-character Team ID from developer.apple.com > Membership |

Variables (same page, Variables tab): TOKEN_URL, SITE_URL, SUPPORT_EMAIL.

Make the Android upload key once (on your computer, needs Java):
`keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`

## Build
Actions > Store release > Run workflow. Android gives a signed `app-release.aab` (artifact);
iOS uploads to TestFlight when the Apple secrets are set. Version name comes from pubspec.yaml
(`version:`); build numbers go up by themselves. Bump `version:` for each store release.

The first Play upload must be done by hand in Play Console (Internal testing), after which CI can
upload with play_track = internal. Personal Play accounts need a 12-tester closed test for 14 days
before production.
