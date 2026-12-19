# Pills Remaining

Android and iPhone app (one Flutter codebase) that tracks how many pills you
have left of each medicine and warns you before you run out.

## What it does

- Keeps a stock count per medicine: pills you have, pills per dose, doses per day.
- Counts down automatically each day, or manually with "Took a dose".
- Shows pills left, days left and the date the medicine runs out, most urgent first.
- Refill with one tap (adds a pack) or any amount; correct the count any time.
- Sends a notification when a medicine is running low and on the day it runs out.
- Works fully offline. Data stays on the phone. No account, no ads, no tracking.
- English, German, Italian and Hindi; light and dark theme.

It only tracks stock. It is not medical advice.

## Download

The latest Android test build is attached to the
[Latest build release](../../releases/tag/latest) as `pills-remaining.apk`.

## Build

The `android/` and `ios/` folders are generated, not committed:

```sh
flutter create --platforms=android,ios --org com.jamesgarapati --project-name pills_remaining .
git checkout -- .
python3 tool/patch_platforms.py
flutter pub get
flutter test
flutter build apk --release                  # Android
flutter build ios --release --no-codesign    # iPhone, on a Mac
```

`.github/workflows/build.yml` runs the same steps on every push.

## Before publishing to the stores

- Pick the final app ID (currently `com.jamesgarapati.pills_remaining`).
- Add an app icon and a release signing key (Play) / signing certificate (App Store).
- Write a privacy policy; both stores ask for one for health-related apps.

## Layout

- `lib/models/medicine.dart`: stock maths (remaining, days left, run-out date)
- `lib/services/app_state.dart`: storage and state
- `lib/services/notifier.dart`: alert planning and scheduling
- `lib/screens/`, `lib/widgets/`: UI
- `lib/l10n/strings.dart`: translations
- `tool/patch_platforms.py`: native settings applied to the generated folders
