# CardArena TCG V2

A clean-room, collector-only Flutter application. This repository is the sole home of the new V2 build and is intentionally separate from the legacy CardArena repository.

## Product direction
- Professional, original collector experience inspired by the breadth and polish of binder-management apps.
- No matches, score/life counters, timers, tournaments, battle screens, or deck-play utilities.
- Flutter/Dart, Android first, architecture ready for iOS.
- Dark luxury design: charcoal, deep navy, violet, cyan and restrained gold.
- Dutch and English foundations.
- ValoTCG is the only external provider platform: Valo.Vision handles card recognition and Valo.Data supplies catalogue and supported pricing data.
- Cardmarket EUR prices only when actually supplied by Valo.Data; unavailable prices are never represented as €0.

## Current build status
This repository starts from a minimal clean-room foundation. Scanner, provider, database and collection features are not yet production integrations. Do not treat placeholders as working features.

## Local development
```sh
flutter pub get
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --debug
```

See [the greenfield specification](docs/CARDARENA_V2_GREENFIELD_SPEC.md) for scope, architecture, coverage requirements and release gates.
