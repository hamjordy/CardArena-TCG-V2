# CardArena TCG V2 — ValoTCG backend setup

The ValoTCG API key must only exist in the Supabase Edge Function runtime. Never put it in Flutter assets, Dart source, build arguments, GitHub Actions artifacts, or a committed `.env` file.

## Architecture

`CardArena Flutter app → authenticated Supabase Edge Function → ValoTCG API`

The `valo-gateway` function:
- Requires a signed-in Supabase user (`withSupabase({ auth: "user" })`).
- Reads `VALO_API_KEY` from the Edge Function environment.
- Allows only the documented ValoTCG routes implemented in `index.ts`; it is not an open URL proxy.
- Accepts JPEG, PNG, or WebP scan images up to 8 MB.
- Supports single-card scan, binder-page scan, games, editions, card search, card details, and card prices.
- Forwards Valo request/credit identifiers without exposing the upstream API key.

## One-time Supabase project setup

Use a **new, dedicated Supabase project for CardArena TCG V2**. Do not reuse another app's project.

1. Create a project at [Supabase Dashboard](https://supabase.com/dashboard).
2. Install the Supabase CLI and sign in:
   ```sh
   supabase login
   ```
3. From the repository root, link the new project:
   ```sh
   supabase link --project-ref YOUR_CARD_ARENA_PROJECT_REF
   ```
4. Add the Valo Sandbox key as a server secret. Paste it only into your local terminal prompt:
   ```sh
   supabase secrets set VALO_API_KEY
   ```
   If your CLI version asks for a value inline, use `supabase secrets set VALO_API_KEY=YOUR_KEY` locally. Do not commit the command or value to a file, and do not send the key in chat.
5. Deploy the gateway:
   ```sh
   supabase functions deploy valo-gateway
   ```

The function uses Supabase's authenticated-user verification. Do not disable authentication or deploy it as a public function.

## Gateway routes

All routes require a valid signed-in Supabase user session.

| Method | Gateway route | Purpose |
| --- | --- | --- |
| GET | `/health` | Server/provider configuration check |
| GET | `/games` | Valo.Data supported games |
| GET | `/editions?game=pokemon` | Editions/sets |
| GET | `/cards/search?game=pokemon&q=pikachu&language=en` | Search catalogue |
| GET | `/cards/{card_id}` | Card details |
| GET | `/cards/{card_id}/prices` | Current price quotes |
| POST | `/scan` | One card photo; multipart fields `image`, `game`, optional `language` |
| POST | `/scan/multi` | Binder-page photo; same multipart fields |

The deployed base URL is:

`https://YOUR_CARD_ARENA_PROJECT_REF.supabase.co/functions/v1/valo-gateway`

For scans, the client must send `multipart/form-data`. For catalogue and prices, use GET. The Flutter app must call these routes with the user's Supabase session JWT. Do not add `VALO_API_KEY` to any client request.

## Important Valo behavior and limits

- Valo.Vision returns candidate card IDs; it does not return prices. Fetch prices separately through Valo.Data.
- A scan can return `matched`, `ambiguous`, or `no_match`. Always let the user confirm ambiguous candidates.
- A similarity score is not a probability or confidence percentage.
- Valo does not authenticate cards or determine condition/grade.
- The Valo.Vision trial is a limited, non-commercial test entitlement. Confirm the correct licence before any public/commercial release.
- Only display a price when Valo.Data returns an available quote. Preserve its currency, source, variant, status, and observation date.
- When showing Valo.Data prices in the app, include the required attribution: **Data: ValoTCG** linking to https://valotcg.com.

## Current implementation boundary

This repository change adds the secure server gateway only. It does **not** deploy the function, create a Supabase project, configure secrets, add Supabase Auth screens, or connect the Flutter scanner yet. Those steps require the dedicated project and its public project URL/key; the Valo API key remains server-only.
