---
name: ShapeForge AI proxy
description: Cloudflare Worker between the app and Gemini — keeps the Gemini key on the server, rate-limits per device and IP, picks models per route
type: reference
---

# ShapeForge AI proxy

Since version 1.3 the app never calls Gemini directly and holds no Gemini key. It calls
`https://ai.shapeforge-app.workers.dev/v1/models/<route>:generateContent` with a normal
Gemini `generateContent` body and two headers:

- `X-App-Token` — shared app token (`Config.aiAppToken` in the gitignored `FitMaks/Config.swift`).
- `X-Device-Id` — random per-install id, used only for the per-device rate limit.

The Worker checks the token, applies the limits (20 requests a minute per device, 120 per IP),
maps the route to a model and forwards the body to Gemini unchanged. Bodies are never parsed or logged.

| Route | Used for | Model (`wrangler.toml`) |
|---|---|---|
| `food` | photo, text and chat corrections of food | `gemini-3.8-flash` (the app asks for `thinkingLevel: low`) |
| `general` | workouts, body metrics, summaries, recipes, grocery lists | `gemini-3.5-flash-lite` |

## Permanent Pro (`/v1/access`)

Pro without a subscription for the owner, tied to the iCloud account. App side: `FitMaks/Services/PermanentAccess.swift`.

- The list is a JSON array of salted hashes of CloudKit user ids, key `accounts` in the KV namespace `shapeforge-access`
  (binding `ACCESS`). The app downloads it (`GET`) and compares its own hash on the phone, so no user's id is sent.
- While enrollment is open, a TestFlight build sends its hash once (`POST`) and takes a free place.
  It is open until `ACCESS_ENROLL_UNTIL` and while fewer than `ACCESS_PLACES` accounts are on the list.
- **Never submit a version to App Review while `GET` answers `"enrollment":true`:** reviewers run in the sandbox too
  and would take the place and never see the paywall.
- A granted phone remembers it and keeps working offline or without this server.

## Change a model

Edit `[vars]` in `wrangler.toml` and deploy. No app update is needed, as long as the new model
accepts the same request options (for `food`: response schema, Google Search and `thinkingLevel`).

## Deploy

```sh
cd server/ai-proxy
export CLOUDFLARE_API_TOKEN="$(security find-generic-password -s cloudflare-shapeforge-workers -w)"
export CLOUDFLARE_ACCOUNT_ID="<account id from the Cloudflare dashboard>"
npx wrangler@4 deploy
```

Secrets are set once and live only in Cloudflare (and the Mac keychain):

```sh
security find-generic-password -s shapeforge-gemini-server -w | tr -d '\n' | npx wrangler@4 secret put GEMINI_API_KEY
security find-generic-password -s shapeforge-ai-app-token -w | tr -d '\n' | npx wrangler@4 secret put APP_TOKEN
```

Changing `APP_TOKEN` locks out every installed app version, so rotate it only together with an app update.

## Known limits

- The app token can be extracted from the app binary; the rate limits are what bound abuse.
  App Attest would be the next step.
- Cloudflare rate limits are approximate and per location.
