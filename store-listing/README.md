# Play Store listing assets — All Network Packages

Prepared graphics for the Google Play Console **Main store listing**.
App package: `com.studio.pak.allsimpackages2026` · version `3.0.12` (42).

## Contents

| File | Play Console slot | Required size |
|------|-------------------|---------------|
| `graphics/app-icon-512.png` | App icon | 512 × 512, 32-bit PNG |
| `graphics/feature-graphic-1024x500.png` | Feature graphic | 1024 × 500, JPG/PNG |
| `screenshots/01-home.png` | Phone screenshot 1 — home / hero | 720 × 1280 |
| `screenshots/02-network.png` | Phone screenshot 2 — Jazz offers + quick actions | 720 × 1280 |
| `screenshots/03-packages.png` | Phone screenshot 3 — package list | 720 × 1280 |
| `screenshots/04-detail.png` | Phone screenshot 4 — package detail + activate | 720 × 1280 |
| `screenshots/05-favorites.png` | Phone screenshot 5 — saved favorites | 720 × 1280 |
| `screenshots/06-drawer.png` | Phone screenshot 6 — menu / app logo | 720 × 1280 |

## How to upload (Play Console)

1. Open https://play.google.com/console and select the app
   (`com.studio.pak.allsimpackages2026`). If it does not exist yet, create it
   first and upload the release AAB
   (`build/app/outputs/bundle/release/app-release.aab`).
2. Go to **Grow → Store presence → Main store listing**.
3. Under **Graphics**:
   - **App icon** → upload `graphics/app-icon-512.png`.
   - **Feature graphic** → upload `graphics/feature-graphic-1024x500.png`.
   - **Phone screenshots** → upload the images in `screenshots/`
     (at least 2; recommended 4–8).
4. Fill in the short/full description, then **Save** and send for review.

## Release artifacts

| Artifact | Link | SHA-256 |
|----------|------|---------|
| AAB `3.0.12+42` | https://pixeldrain.com/u/ti5cHWUi | `d4b5ebe54bbc33e1860f9311acd12ddf9a1a914363b85bdc2bb59004ce99a101` |
| APK `3.0.12+42` | https://pixeldrain.com/u/GMYAf322 | `40574ef3b8ab118aca8637b258f1ad836320c38866dfb2962ecc7c732d0603c7` |

The AAB is signed with the release keystore and includes the Impeller fix,
new logo, and updated privacy-policy URL. Upload
`build/app/outputs/bundle/release/app-release.aab` to Play Console.

## Notes

- Screenshots are captured from the real running app on a Pixel 2 emulator
  (720 × 1280), so they accurately represent the app (Play policy compliant).
- The feature graphic was composed from the app's own icon, fonts and palette.
- AI image generation was unavailable in this environment (invalid model
  credential), so the feature graphic was built programmatically instead.
- To make the app render stably on the emulator, Impeller (Vulkan) was disabled
  in `AndroidManifest.xml` (`io.flutter.embedding.android.EnableImpeller=false`),
  forcing the Skia GL backend. Visuals are unchanged. The release APK and AAB
  were both rebuilt with this fix.
