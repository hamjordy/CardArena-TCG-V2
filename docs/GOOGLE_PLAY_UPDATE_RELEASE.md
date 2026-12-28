# CardArena TCG V2 — Google Play update release gate

Target date: 31 January 2027  
Release type: update to the existing CardArena TCG listing (not a new app).

## Non-negotiable identity checks

- [x] Confirm the exact Android application ID/package name from the currently published Google Play app: `cardarenatcg.com`.
- [x] Configure the V2 Android CI-generated project with `applicationId "cardarenatcg.com"` before building. This is now enforced in the workflow; the generated Android namespace remains separate.
- [ ] Confirm access to the original Play App Signing / upload-key setup. Do not generate or substitute a new signing identity.
- [ ] Confirm the new versionCode is strictly greater than the highest versionCode already uploaded to Play Console.
- [ ] Confirm the displayed versionName and release notes describe this as an update.

The repository currently declares `version: 2.0.0+1` in `pubspec.yaml`. The package ID is confirmed, but `versionCode` is not yet verified against the highest version already uploaded to Play Console. The current CI generates an Android project and builds a **debug APK**; that does not prove a Play-ready AAB can be uploaded.

## Data and account continuity

- [ ] Test an upgrade over the currently published app without uninstalling it.
- [ ] Verify existing users can sign in with their existing accounts.
- [ ] Verify existing collection, binders, wishlist and PSA slab records remain visible after upgrade.
- [ ] Verify Supabase schema changes are applied in the production project before the app depends on them.
- [ ] Verify sign-up/login deep links and password recovery on a real Android device.
- [ ] Never put `VALO_API_KEY` or signing secrets in source control or the client app.

## Release build and quality

- [ ] Run static analysis and all automated tests.
- [ ] Build a release AAB using the existing app identity and secure signing configuration.
- [ ] Install and smoke-test the release build on a physical Android device.
- [ ] Test scanner capture/gallery, Valo recognition, confirmation and price lookup.
- [ ] Test collection add/edit/remove, binder creation/card placement, wishlist and PSA slab workflows.
- [ ] Test set catalogue, search, sorting and set-completion counts.
- [ ] Test offline, slow network, expired session and empty/error states.
- [ ] Check app startup, navigation, crash logs and Android permissions.
- [ ] Verify privacy policy, Data safety answers, target SDK and store listing assets in Play Console.

## Rollout

- [ ] Upload the signed AAB to the appropriate Play testing track.
- [ ] Install the update through Google Play (not by sideloading) and verify upgrade continuity.
- [ ] Review Play pre-launch report and tester feedback.
- [ ] Promote to production only after the release gates are green.

## Current known gap

The repository CI currently validates a generated Android project and uploads a debug APK artifact. A green CI run is useful engineering evidence, but it is **not** a signed release AAB and does not establish compatibility with the existing Play listing. The application ID, upload signing identity and current Play versionCode must be verified before release configuration is finalized.
