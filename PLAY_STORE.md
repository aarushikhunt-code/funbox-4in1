# Publishing Fun Box to Google Play

## 1. Pick your final app ID (do this first)

The application ID is currently `com.funbox.fourinone` in
`android/app/build.gradle.kts`. Change it to something you own, such as
`com.yourname.funbox`. **You can never change it after the first upload.**

## 1b. App details

In `lib/core/app_info.dart`, `packageId` must equal `applicationId`, because
"Rate the app" uses it. The privacy policy and contact email live on the website
(`docs/`) and in the Play Console listing, not inside the app.

## 2. Upload keystore (already created)

The keystore is `android/app/funbox4in1.jks`. Its alias and passwords are in
`android/key.properties`. Both files are git-ignored: never commit them or
write the passwords in this repo, because the repo is public.
**Back up `funbox4in1.jks`** (Google Drive / USB). If you lose it you cannot
sign updates. With Play App Signing you can ask Google to reset the upload
key, but that takes days.

To make a new keystore instead:

```powershell
keytool -genkey -v -keystore $env:USERPROFILE\upload-keystore.jks `
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties`. This file is git-ignored, so never commit it:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=C:/Users/YOU/upload-keystore.jks
```

Back up the `.jks` file and the passwords. Without them you cannot publish
updates. If you use Play App Signing (recommended), Google holds the real
signing key and this file is only your upload key.

## 3. Build the release bundle

```powershell
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

Before each update, bump `version:` in `pubspec.yaml`, for example `1.0.1+2`.
The number after `+` is the versionCode, and it must increase every time.

## 4. Play Console checklist

| Item | Where / what |
|---|---|
| App icon 512×512 | `store/play_icon_512.png` |
| Feature graphic 1024×500 | `store/feature_graphic_1024x500.png` |
| Phone screenshots (2–8) | Take them on a device or emulator: one per game plus the home screen |
| Short and full description | `store/listing.md` |
| Privacy policy URL | Host `PRIVACY_POLICY.md` (GitHub Pages, Google Sites…) and paste the URL |
| Category | Game → Casual (or Puzzle) |
| Content rating | Complete the IARC questionnaire. There is no violence beyond cartoon fruit slicing, no ads and no chat |
| Target audience | 13+ is simplest. If you pick under-13 ages, Families policy rules apply |
| Data safety | "No data collected / no data shared". Scores stay on the device only |
| Ads | "No, my app does not contain ads" (unless you add them) |
| Testing | New personal developer accounts must run a closed test (12+ testers for 14 days) before production |

## 5. What is already configured

- Portrait lock (manifest + `SystemChrome`)
- App label "Fun Box 4 in 1", adaptive launcher icon, dark splash colour
- Release signing read from `key.properties`, with R8 minify and resource shrinking
- No INTERNET permission and no third-party SDKs, so the Data safety form is trivial
- Edge-to-edge UI with safe-area padding (required for targetSdk 35+)
- Back button pauses the game first, and a second press leaves

## Website (GitHub Pages)

The site is in `docs/`: `index.html` (landing page) and `privacy.html` (the
privacy policy URL for Play Console).

1. Create a GitHub repo and push this project (the keystore stays out because of `.gitignore`).
2. In the repo, go to Settings → Pages → Source: "Deploy from a branch", Branch: `main`, Folder: `/docs`.
3. The site goes live at `https://<username>.github.io/<repo>/`.
4. Put `https://aarushikhunt-code.github.io/funbox-4in1/privacy.html` in
   Play Console → App content → Privacy policy.
5. The contact email (lavishagajera@gmail.com) is in `docs/index.html` and `docs/privacy.html`.

## Regenerating the art

```powershell
powershell -ExecutionPolicy Bypass -File tool\make_store_art.ps1
dart run flutter_launcher_icons
```
