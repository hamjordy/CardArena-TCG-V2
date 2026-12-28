# CardArena TCG V2 — ValoTCG provider audit

Audit date: 28 December 2026  
Decision: ValoTCG / Valo.Vision remains the only external Pokémon TCG data provider. PokéWallet is out of scope and must not be added.

## Confirmed architecture

- Flutter client wrapper: `lib/services/valo_gateway_client.dart`.
- Supabase Edge Function: `supabase/functions/valo-gateway/index.ts`, currently active and proxying `https://api.valotcg.com`.
- `lib/main.dart` contains Valo-dependent game/set browsing, search, price lookup, scan, collection, wishlist, portfolio and card-detail flows.
- Existing records include provider identifiers such as `valo_card_id`. Keep these identifiers stable; do not run a destructive data migration.
- The scanner currently sends a camera/gallery image through the Valo.Vision flow. Preserve camera and gallery capture and the existing recognition workflow.

## Provider rules

1. ValoTCG / Valo.Vision is the sole external card-data and recognition provider.
2. Do not add PokéWallet SDKs, endpoints, secrets, database columns, migrations or UI.
3. Do not introduce NeoSatoshi / NeoTashi or another external card-data provider.
4. Keep Valo API credentials server-side in Supabase secrets; never put secrets in Flutter source or Git.
5. Keep existing collection, binder, wishlist, slab, portfolio and user metadata intact.
6. Treat missing price data as unknown/null; never silently convert missing values to zero.
7. Preserve provider IDs and backwards compatibility when refactoring.

## Next implementation and verification order

- [ ] Inspect and document all Valo gateway endpoints used by the Flutter app.
- [ ] Verify authentication, authorization, error handling, timeouts and rate-limit behavior in the Supabase gateway.
- [ ] Verify the scanner camera/gallery path end-to-end against Valo.Vision; retain its current user flow.
- [ ] Verify catalogue pagination, set/printing identifiers, language fields, images and price-source mapping.
- [ ] Add or strengthen tests for gateway errors, empty results, missing prices, duplicate printings and legacy `valo_card_id` records.
- [ ] Fix confirmed defects in small, reviewable commits.
- [ ] Run Flutter analysis/tests and a signed Android App Bundle build after code changes.
- [ ] Perform physical-device regression tests and an upgrade test with existing user data before release.

## Release guardrails

- A successful CI/AAB build is not proof that live Valo API flows work on a physical device.
- Do not remove or replace Valo endpoints until an independently verified Valo replacement exists; no provider replacement is planned.
- Release target remains 31 January 2027.
- PokéWallet migration notes in earlier revisions of this document are superseded by the provider decision above.
