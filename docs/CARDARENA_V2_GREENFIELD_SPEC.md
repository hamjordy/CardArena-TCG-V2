# CardArena TCG V2 — Greenfield Specification

## Non-negotiable direction
This is a clean-room rebuild in a new repository. Do not copy the legacy app's screens, navigation, state management, database schema, scanner implementation, or architecture. The legacy repository remains untouched as historical reference.

The product may target the breadth and quality of professional binder-management apps, but must have original UX, visual design, copy, assets and implementation. Do not reproduce protected source, artwork, text or exact screen designs.

## Collector-only product
CardArena is exclusively a professional trading-card collection manager. Never add match tracking, life/score counters, turn timers, tournaments, battle screens or deck-play utilities. Core areas: discovery, scanning, collections, binders, set completion, European market value, wishlist, trading and graded-card records.

## Providers
- Valo.Vision is the intended AI recognition engine. Verify official API documentation, endpoint/schema, supported games/languages, image limits, authentication, rate limits, privacy, licensing and pricing before production integration.
- PokéWallet is the sole external catalog and market-data provider. Do not add Valo.Data, TCGdex, TCGPlayer direct, Cardmarket direct or another catalog/price provider without explicit approval.
- Provider secrets must stay on a secure backend and never ship in the app.
- Scanner outcomes: matched, ambiguous, no_match, unavailable, invalid_image, rate_limited, error. User confirms every match; ambiguous results require selection. Manual search remains available.

## App requirements
- Flutter/Dart, Android first, iOS-compatible architecture.
- Dutch and English initially; localization-ready.
- Original dark-luxury design: charcoal, deep navy, violet, cyan, restrained gold.
- Multi-TCG registry for Pokémon, One Piece, Yu-Gi-Oh!, Magic: The Gathering, Disney Lorcana, Dragon Ball and other games only when PokéWallet and Valo.Vision actually support them.
- Multiple collections and binders, custom covers, game/set/language/rarity filters, quantities, owned/missing/duplicate states, favorites, trade flags, import/export and secure sharing.
- Wishlist, missing-card lists, trade binder/offers/comparison/history.
- Portfolio value, price history, per-binder/per-set values, acquisition costs and profit/loss only where real provider data supports it.
- Graded records: grader, grade, certificate, front/back photos and value when available. Scanner output is not authentication or an official grade.
- Offline-safe collection viewing/editing with explicit sync state and conflict handling.

## Historical catalog coverage
Provide a browsable historical set library: Pokémon from the 1996 Japanese launch era through the latest verified release; every other supported game from its first official release through its latest verified release. Import and reconcile the complete PokéWallet set index. Track coverage by game, year, language, set and printing. Mark gaps and unsupported records explicitly. Never claim completeness without an automated reconciliation report. Preserve promos, alternate printings and language-specific releases when provider IDs distinguish them. Future releases appear only after verified catalog data exists.

## European pricing
Cardmarket EUR is the primary European reference wherever PokéWallet supplies it. Show available average, trend, low and 1-, 7- and 30-day averages according to the verified live contract. Every price view must show source, currency, update timestamp and relevant variant/finish/language/printing context. Set summaries must not mix currencies, variants, sealed products or missing prices. Never convert USD and label it EUR. Missing Cardmarket data is unavailable, never €0. Store historical snapshots only when permitted by provider terms. Respect quotas, pagination, plan entitlements and rate limits.

## Architecture
Feature-first clean architecture: presentation, application/use cases, provider-independent domain, data/repositories/DTOs/migrations, infrastructure (camera, secure storage, auth), and secure backend proxy. Stable internal IDs; external IDs as references. Include backup/restore and privacy-safe diagnostics.

## Quality gates
Require unit, widget, integration, repository, migration, API-contract, authorization, offline, timeout, quota, camera-permission, scanner sample-set, accessibility and performance tests as applicable. Maintain a labeled scanner evaluation set and measure top-1 accuracy, candidate recall and false-positive rate. Never claim bug-free.

## Phases
1. Architecture, ADRs, feature map, threat model and acceptance matrix.
2. Domain model, local database, migrations, repository tests and backup/sync.
3. Secure backend, auth, PokéWallet catalog integration and contract tests.
4. Valo.Vision adapter and scanner UI with mocked contracts before live API calls.
5. Collections, binders, import/export and sharing.
6. Portfolio and price history using only approved PokéWallet data.
7. Wishlist and trading.
8. Graded-card records and slab capture.
9. UI polish, accessibility, localization and performance.
10. Physical Android validation, signing, APK/AAB and release qualification.

## Release gate
Release only after static analysis, all automated tests, successful APK/AAB builds and signing verification, physical Android camera/scanner/manual fallback/collection/offline/permission tests, and zero open critical/high defects. CI is not device validation. Do not merge or publish without explicit approval.
