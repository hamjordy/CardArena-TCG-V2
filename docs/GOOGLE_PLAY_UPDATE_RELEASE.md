# CardArena TCG V2 — Google Play update release gate

Target date: 31 January 2027  
Release type: update to the existing CardArena TCG listing (not a new app).

## Verified build state — 28 December 2026

- [x] Android application ID is configured as `cardarenatcg.com`.
- [x] Flutter static analysis and automated tests passed in CI run #194.
- [x] Debug APK built successfully.
- [x] Signed Android App Bundle built and uploaded successfully.
- [x] CI uses Java 21; Android release lint and AAB packaging completed successfully.
- [x] All four Android upload-signing GitHub secrets were present and the signing configuration step completed.
- [ ] Upload the AAB to Google Play after the newly registered upload key becomes active.
- [ ] Confirm Google Play accepts the upload certificate and bundle.

CI run: https://github.com/hamjordy/CardArena-TCG-V2/actions/runs/52332688467  
Release artifact: `cardarena-v2-release-aab` (artifact ID `18066366438`).

Google Play Console stated on 28 December 2026 that the new upload key is being processed and becomes valid on **30 December 2026 at 09:37**. Do not treat it as active before that time.

## App identity and version

- [x] Existing Play application ID: `cardarenatcg.com`.
- [x] CI enforces that application ID in its generated Android project.
- [x] Current repository version: `2.0.0+5` (`versionName=2.0.0`, `versionCode=5`).
- [ ] Check the highest versionCode already uploaded to the existing Play Console listing. VersionCode 5 is only uploadable if it is greater than the highest previously used code.
- [ ] Confirm the displayed versionName and release notes describe this as an update.

## Data and account continuity

- [ ] Test an upgrade over the currently published app without uninstalling it.
- [ ] Verify existing users can sign in with their existing accounts.
- [ ] Verify existing collection, binders, wishlist and PSA slab records remain visible after upgrade.
- [ ] Verify Supabase schema changes are applied in the production project before the app depends on them.
- [ ] Verify sign-up/login deep links and password recovery on a real Android device.
- [ ] Never put provider API keys or signing secrets in source control or the client app.

## Release build and quality

- [x] Run static analysis and automated tests in CI.
- [x] Build a signed release AAB using the configured signing secrets.
- [ ] Install and smoke-test the release build on a physical Android device.
- [ ] Test scanner capture/gallery, recognition, confirmation and price lookup.
- [ ] Test collection add/edit/remove, binder creation/card placement, wishlist and PSA slab workflows.
- [ ] Test set catalogue, search, sorting and set-completion counts.
- [ ] Test offline, slow network, expired session and empty/error states.
- [ ] Check app startup, navigation, crash logs and Android permissions.
- [ ] Verify privacy policy, Data safety answers, target SDK and store listing assets in Play Console.

## Rollout

- [ ] Upload the signed AAB to the appropriate Play testing track after the upload key is active and versionCode is confirmed.
- [ ] Install the update through Google Play (not by sideloading) and verify upgrade continuity.
- [ ] Review Play pre-launch report and tester feedback.
- [ ] Promote to production only after the release gates are green.

## Remaining release blockers

1. Wait until 30 December 2026 at 09:37 for the new upload key to become active, then verify Play accepts the AAB.
2. Check the listing's highest previously uploaded versionCode; the current build uses versionCode 5.
3. Complete physical-device upgrade and feature smoke tests.
4. Resolve the product-data-provider direction before calling the scanner/catalogue release-ready: current repository documentation and implementation describe ValoTCG/Valo.Vision, while the agreed product requirement is PokéWallet as the sole external card-data provider. Do not silently represent this as resolved.
