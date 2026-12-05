# Pro — micro-earning options (plan only)

Pro 2.0 (built with DMB Tech 1 and RetroEngine) is a free web game today. This note lists realistic ways for a solo developer to earn a little from it, and what Pro would need for each. **Nothing here is set up**: no payment, ad network or store account exists, and no SDK is in the code. Check each platform's current terms before signing up; fees and rules change.

## What is already in the game
- A **"Support the developer"** button slot in the credits roll. It is **off**. To turn it on, edit `retroengine/pro/campaign.json`:
  ```json
  "support": { "enabled": true, "label": "Support the developer", "url": "https://ko-fi.com/<your-page>" }
  ```
  It only shows when `enabled` is `true` and `url` starts with `https://`.
- Ten chapters, results grades, an ending and a credits roll, saves, chapter codes, 1–4 player co-op, an installable app (PWA, offline after first load).

## Before charging anyone: licence check (do this first)
| Asset | Status for selling |
|---|---|
| Darcy's songs (Old School Flavor, Bass Angel, Jungle Slap) | Yours. Fine. |
| CC0 assets (Quaternius, Kenney, ambientCG, Andfx's Ballisticus) | Fine for paid use. |
| CC BY music (Kevin MacLeod, Shane Ivers, others) and the CC BY 3.0 drone | Fine for paid use **with credit**: keep the in-game credits and copy them to every store page. |
| OFL fonts | Fine; fonts are bundled, not sold on their own. |
| Meshy AI models (suit, Minotaur) | Commercial use depends on the Meshy plan they were generated under. Confirm in your Meshy account; free-plan output may carry an attribution licence. |
| Mixamo animation clips | Adobe allows royalty-free use in games; keep them inside the game files. |

## Options, cheapest first
| Option | What you get | What Pro needs |
|---|---|---|
| **Ko-fi tip link** | One-off tips; Ko-fi takes no cut on donations (the payment processor does). | A Ko-fi page, then switch on the credits button above. Mention it on the title of the itch page and in release notes. |
| **itch.io, pay-what-you-want (HTML5)** | Free to play in the browser with an optional payment; you choose itch's revenue share (default 10%, can be 0%). | Upload a zip of `retroengine/` (Pro + engine + maps + assets) with `pro/index.html` as the entry; set the embed size (e.g. 1104×884, fullscreen button on, mobile friendly on). Remove `noindex`. Store page: screenshots from `dfide/qa200/`, a 30–60 s trailer, credits text. The multiplayer relay on dembysoftwaresystems.com must allow the itch.io origin (server change, needs your OK). |
| **itch.io demo + paid "Director's Cut"** | Free demo (Ch 1–3), paid full game (e.g. $3–5). | A demo build flag that stops after Chapter 3 with a store link card; the full build as a separate itch upload. Something extra for the paid version: Hard+ mode, chapter time trials, art gallery, commentary. Codes (YARDRUN…) would let demo players skip ahead, so the demo must ignore codes past Ch 3. |
| **Google Play via a TWA (Trusted Web Activity)** | A real Play Store listing that opens the PWA full screen; paid app or free + tip link. | A Play developer account (one-time fee), the site on your own domain with Digital Asset Links (`/.well-known/assetlinks.json`), Bubblewrap or PWABuilder to build the Android package, a privacy policy page, store art and a content rating. New personal accounts must run a closed test with testers for about two weeks before production. Note: Play's payment rules apply to in-app purchases; a plain paid app or an external tip link on the web version is simpler. |
| **CrazyGames (web portal)** | Ad revenue share, large audience, no upfront cost. | Their SDK for ads (midgame ads between chapters, rewarded ad for e.g. a medkit on death), gameplay start/stop events, no external links or other stores in the game (hide the Install/Support buttons in that build), fast first load (lazy-load chapter maps and big models), works in an iframe, keyboard + mouse and touch. Multiplayer needs their review. |
| **Poki (web portal)** | Ad revenue share; curated, you apply and they decide. | Poki SDK (gameplayStart/Stop, commercialBreak between chapters, rewardedBreak), a very small and fast initial download, no external links, no other branding pop-ups, strong first 30 seconds. Expect a playtest/feedback round before launch. |

## Recommended order
1. Ko-fi page → switch on the credits button (10 minutes, no code).
2. itch.io pay-what-you-want page using the existing web build (an afternoon; needs your OK for the relay origin if multiplayer should work there).
3. If people play it: a portal build (CrazyGames first) with ads only between chapters, never mid-fight.
4. Play Store via TWA once the game has a domain of its own and a privacy page.

## Hooks to add later (not built yet)
- `campaign.json` `build` flag: `web` / `itch-demo` / `portal`, read by `pro.js` to hide Install/Support/Multiplayer and cap the demo at Chapter 3.
- A tiny `ads.js` adapter with `between(chapter)` and `rewarded(reason)` that is a no-op on the web build and calls the portal SDK only in a portal build.
