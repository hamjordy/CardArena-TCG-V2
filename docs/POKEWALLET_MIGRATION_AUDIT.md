# CardArena TCG V2 — PokéWallet migration audit

Audit date: 28 December 2026  
Scope: prepare the existing V2 app to use PokéWallet as its sole external card-data provider while preserving the camera capture flow.

## Findings in the current repository

- `lib/services/valo_gateway_client.dart` is the current client gateway wrapper.
- `supabase/functions/valo-gateway/index.ts` is an active Supabase Edge Function (version 4) and proxies requests to `https://api.valotcg.com`.
- `lib/main.dart` contains Valo-dependent catalogue, game/set browsing, search, price lookup, scan, collection, wishlist, portfolio, and detail-screen logic. The references are spread across the app; this is not a one-file endpoint rename.
- Stored card records use provider-specific identifiers such as `valo_card_id`; those identifiers and price refresh paths need a deliberate data migration/compatibility plan.
- The scanner UI currently uploads a camera/gallery image to Valo.Vision. Replacing the provider must not remove the camera or imply PokéWallet has an image-recognition endpoint.

## PokéWallet API capabilities verified from its official documentation

- REST base URL: `https://api.pokewallet.io`.
- Authentication: server-side API key via `X-API-Key` (or Authorization Bearer). Never put the secret key in Flutter/client code or Git.
- Free tier documented as 100 requests/hour and 1,000/day.
- Search, card details, sets, set-card listings and images are documented.
- Card pricing includes TCGPlayer USD and CardMarket EUR where available; CardMarket coverage is not identical for every variant.
- Set listings distinguish printings and may include alternate finishes as separate entries.
- Language handling documented for translated card text: German, Spanish, French, Italian, Portuguese, Korean, Simplified Chinese, Traditional Chinese and Thai/Indonesian; English and Japanese use the default response. Dutch is not listed as a supported translated text language.
- The documented REST API does not expose a camera/image-recognition endpoint.

Official docs: https://pokewallet.io/api-docs

## Safe target architecture

1. Keep camera and gallery capture in the Flutter app.
2. Keep image processing/OCR and candidate extraction as a separate recognition layer. Use on-device OCR where practical; do not send photos to an undocumented PokéWallet endpoint.
3. Match extracted name, collector number, set and language against PokéWallet search/set/card data. Require the user to confirm ambiguous candidates.
4. Add a dedicated authenticated Supabase Edge Function gateway for PokéWallet. Store the PokéWallet API key only as a server secret; validate the signed-in user and apply request limits.
5. Introduce a provider-neutral internal card model and persist the PokéWallet card ID separately from legacy Valo IDs. Preserve old records and user-owned collection metadata during migration.
6. Move catalogue, pricing, set completion, portfolio and card-detail flows to the new repository abstraction; keep explicit unknown/null prices rather than substituting zero.
7. Add tests for pagination, API errors/rate limits, language mapping, variant/finish matching, ambiguous scans, and legacy record continuity.

## Required implementation order

- [ ] Define provider-neutral card/set/price models and legacy ID compatibility.
- [ ] Implement and test PokéWallet server gateway without exposing the API key.
- [ ] Implement PokéWallet catalogue repository and pagination.
- [ ] Implement OCR-to-catalogue matching while retaining camera/gallery capture.
- [ ] Migrate collection, binders, wishlist, PSA slabs, portfolio and detail screens.
- [ ] Remove Valo gateway/function and Valo-specific UI only after all replacement flows pass tests.
- [ ] Run CI, then physical-device regression tests and an upgrade test against existing user data.

## Important limits and release implications

- Dutch card-text translation is not listed in PokéWallet's documented language options; do not promise Dutch card names/text until verified with the provider.
- The camera can remain, but automatic recognition quality will depend on OCR and catalog matching; it is not equivalent to Valo.Vision until measured in a real test set.
- PokéWallet prices and variants must be represented exactly as returned. Missing CardMarket values remain unknown.
- This migration is a significant feature/data-layer change and must be completed and tested before the 31 January 2027 release target; a successful AAB build alone does not complete it.
