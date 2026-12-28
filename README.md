# CardArena TCG V2

A collector-focused Flutter application for managing multi-TCG collections. This V2 repository is the development home for the major update to the existing CardArena TCG Google Play app; it is not intended to become a separate Play Store listing.

## Product direction

- Original collector experience with a dark-luxury visual direction.
- Android first, with an architecture that can be extended to iOS.
- Collection management, catalog search, scanner, binders, wishlist, portfolio values, set completion and PSA slab tracking.
- No matches, score/life counters, timers, tournaments, battle screens or deck-play utilities.
- ValoTCG is the only external provider platform: Valo.Vision handles recognition and Valo.Data supplies catalog and supported pricing data.
- Cardmarket EUR prices are shown only when actually supplied by Valo.Data; unavailable prices are never represented as €0.
- Attribution for provider data: “Data: ValoTCG” with a link to valotcg.com.

## Implemented V2 areas

The repository currently contains the authenticated app shell, Valo gateway client, scanner flow, collection persistence, binders, wishlist, portfolio overview, PSA slab management, and live Valo.Data game and edition catalogue flows with set-completion progress. Automated CI performs Dart static analysis, tests and a generated Android debug build.

A green debug CI run does not mean the app is ready for Google Play production. Real-device upgrade testing, app identity/signing verification and a signed release AAB are separate release gates.

## Google Play update release

The target is an update to the existing CardArena TCG listing, not a new app. Before preparing the production bundle, verify the existing listing's exact Android application ID, upload signing identity and current versionCode. See [Google Play update release gates](docs/GOOGLE_PLAY_UPDATE_RELEASE.md).

## Local development

```sh
flutter pub get
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --debug
```

See [the greenfield specification](docs/CARDARENA_V2_GREENFIELD_SPEC.md) for the original scope and architecture.
