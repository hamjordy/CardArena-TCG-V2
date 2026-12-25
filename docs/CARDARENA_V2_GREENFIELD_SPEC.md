# CardArena TCG V2 — Greenfield Specification

## Non-negotiable direction
This is a clean-room rebuild in a new repository. Do not copy the legacy app's screens, navigation, state management, database schema, scanner implementation, or architecture. The legacy repository remains untouched as historical reference.

The product may target the breadth and quality of professional binder-management apps, but must have original UX, visual design, copy, assets and implementation. Do not reproduce protected source, artwork, text or exact screen designs.

## Collector-only product
CardArena is exclusively a professional trading-card collection manager. Never add match tracking, life/score counters, turn timers, tournaments, battle screens or deck-play utilities. Core areas: discovery, scanning, collections, binders, set completion, European market value, wishlist, trading and graded-card records.

## Providers
- ValoTCG is the only external provider platform. Use Valo.Vision for visual card recognition and Valo.Data for the catalogue, card records, supported market prices and price history. These are separate ValoTCG API products under one provider; do not describe Valo.Data as an AI model.
- Single-card recognition uses POST /vision/v1/scans; binder-page recognition uses POST /vision/v1/scans/multi (up to 12 readable cards per photo). Both use multipart image + game and optional language, Bearer authentication, JPEG/PNG/WebP, max 8 MB and 40 MP, shortest side at least 480 px. Parse matched/ambiguous/no_match/rejected, candidate ids, finish_confidence and latency. Treat score as visual similarity, never a probability. Ambiguous results require human selection.
- Use Valo.Data endpoints for game/set/card catalogues, card details, prices and price history, including Cardmarket EUR where available. Do not integrate PokéWallet, TCGdex, direct Cardmarket, direct TCGPlayer or any other external catalogue, scanner or pricing provider.
- Valo.IA is not required for card recognition or price retrieval; do not add it unless a separately approved product feature genuinely requires it. The product requirement is one provider ecosystem: ValoTCG.
- Provider secrets must stay on a secure backend and never ship in the app. Valo.Vision photos are processed in memory according to its API docs; do not persist scan photos unless the user explicitly chooses to save them.
- Scanner outcomes: matched, ambiguous, no_match, unavailable, invalid_image, rate_limited, error. User confirms every match; ambiguous results require selection. Manual search remains available.

## App requirements
- Flutter/Dart, Android first, iOS-compatible architecture.
- Dutch and English initially; localization-ready.
- Original dark-luxury design: charcoal, deep navy, violet, cyan, restrained gold.
- Multi-TCG registry for Pokémon, One Piece, Yu-Gi-Oh!, Magic: The Gathering, Disney Lorcana, Dragon Ball and other games only when the live Valo.Data catalogue and Valo.Vision actually support them. Display verified coverage per game and language; never imply universal coverage.
- Multiple collections and binders with custom covers/themes, sections, page layouts, pocket positions, reorder/move cards, card quantities, owned/missing/duplicate states, favorites, trade flags, tags/notes, acquisition date/cost, condition, language, finish/variant, rarity and set filters, binder-specific set completion and value, search/sort, import/export, backup/restore and permission-controlled sharing. Binder-page scanning must support a multi-card photo workflow, with every candidate reviewed before insertion.
- Wishlist, missing-card lists, trade binder/offers/comparison/history.
- Portfolio value, price history, per-binder/per-set values, acquisition costs and profit/loss only where real provider data supports it.
- Graded records: grader, grade, certificate, front/back photos and value when available. Scanner output is not authentication or an official grade.
- Offline-safe collection viewing/editing with explicit sync state and conflict handling.

## Historical catalog coverage
Provide a browsable historical set library: Pokémon from the 1996 Japanese launch era through the latest verified release; every other supported game from its first official release through its latest verified release. Import and reconcile the complete Valo.Data set index. Track coverage by game, year, language, set and printing. Mark gaps and unsupported records explicitly. Never claim completeness without an automated reconciliation report. Preserve promos, alternate printings and language-specific releases when provider IDs distinguish them. Future releases appear only after verified catalog data exists.

## European pricing
Cardmarket EUR is the primary European reference wherever Valo.Data supplies it. Show available average, trend, low and 1-, 7- and 30-day averages according to the verified live contract. Every price view must show source, currency, update timestamp and relevant variant/finish/language/printing context. Set summaries must not mix currencies, variants, sealed products or missing prices. Never convert USD and label it EUR. Missing Cardmarket data is unavailable, never €0. Store historical snapshots only when permitted by provider terms. Respect quotas, pagination, plan entitlements and rate limits.

## Architecture
Feature-first clean architecture: presentation, application/use cases, provider-independent domain, data/repositories/DTOs/migrations, infrastructure (camera, secure storage, auth), and secure backend proxy. Stable internal IDs; external IDs as references. Include backup/restore and privacy-safe diagnostics.

## Quality gates
Require unit, widget, integration, repository, migration, API-contract, authorization, offline, timeout, quota, camera-permission, scanner sample-set, accessibility and performance tests as applicable. Maintain a labeled scanner evaluation set and measure top-1 accuracy, candidate recall and false-positive rate. Never claim bug-free.

## Phases
1. Architecture, ADRs, feature map, threat model and acceptance matrix.
2. Domain model, local database, migrations, repository tests and backup/sync.
3. Secure backend, auth, Valo.Data catalogue integration and contract tests.
4. Valo.Vision adapter and scanner UI with mocked contracts before live API calls.
5. Collections, binders, import/export and sharing.
6. Portfolio and price history using only approved Valo.Data.
7. Wishlist and trading.
8. Graded-card records and slab capture.
9. UI polish, accessibility, localization and performance.
10. Physical Android validation, signing, APK/AAB and release qualification.

## Release gate
Release only after static analysis, all automated tests, successful APK/AAB builds and signing verification, physical Android camera/scanner/manual fallback/collection/offline/permission tests, and zero open critical/high defects. CI is not device validation. Do not merge or publish without explicit approval.
