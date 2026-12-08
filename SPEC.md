# SectorKit — Master Antigravity Handoff (v2.4 Final)

Build an **English-only**, iOS 17+ SwiftUI daily companion for pilots and cabin crew.
- **App Name:** `SectorKit: Pilot & Crew Tools` (Subtitle: `Roster, Logbook & Weather Pack`)
- **Tagline:** *Roster, Logbook & Weather Pack*
- **Core Loop:** One on-device roster powers **Packing Widget -> Today & Crew Room -> Family Roster Export -> Paper-Copy Logbook & Offline Tools**.
- **Dual Mode (`UserRole`):** `.pilot` / `.cabin` selectable at onboarding and in Settings inside ONE app (avoids Guideline 4.3).

## 0. Canonical Lock & Locked Identifiers
- **Canonical Status:** `LOCKED (Sprint 0 — Director alone edits DESIGN.md and triggers CI)`
- **App Store Connect App ID:** `6844359753` (SKU: `SECTORKIT2026`)
- **Apple Team ID:** `49SFPZD545`
- **Codemagic App ID:** `6b16e8ede2ebdad8c2ae2ccb`
- **Primary Bundle ID (App):** `com.owenlo.sectorkit`
- **Future Widget Bundle ID (Sprint 2+):** `com.owenlo.sectorkit.PackingWidget`
- **Future App Group (Sprint 2+):** `group.com.owenlo.sectorkit`
- **Future CloudKit Container (Sprint 1+):** `iCloud.com.owenlo.sectorkit`
- **Minimum iOS:** `17.0` | **Language:** English-only (`en`)
- **Codemagic Workflow ID:** `ios_sprint_release`
- **Codemagic ASC Integration:** `Apple_API`
- **Codemagic Signing Variable Group:** `apple_signing` (`DIST_CERT_PRIVATE_KEY`, `secure: true`)

## 1. Swarm, Token & Git Rules
- **Max 3 Agents:**
  - **Director / Integration:** owns `SPEC.md`, `DESIGN.md`, `project.yml`, `codemagic.yaml`, entitlements, shared types, CI triggers, integration. Runs Sprint 0 solo. **Director alone edits `DESIGN.md` and triggers CI.**
  - **Data / iOS Systems:** owns roster parsers, Family Export, SwiftData, WeatherKit/AWC caches, CloudKit Public DB/moderation, `AviationMath` (validated tools & weather decode), Logbook CSV/PDF, unit tests.
  - **SwiftUI / WidgetKit (UI):** implements assigned `DESIGN.md` section, Packing Widget, Today, Crew Room, Logbook, Tools, Map UI, snapshot tests.
- **Token Budget:** Read this file + `DESIGN.md` once -> lock `SPEC.md` & `DESIGN.md` in Sprint 0. Subsequent runs read ONLY the assigned sprint section, relevant `DESIGN.md` section, and touched interfaces. Workers reply `changed paths | tests | blockers` in <=5 lines. Never paste full files, CSVs, or raw CI logs.
- **Gate Discipline:** Execute ONLY `Run Sprint N only.` Mark physical-device checks `unverified` unless run. **Sprint 6 starts only when requested.**

## 2. Product Contract (Zero / Near-Zero Server Cost)
- **Strict Cuts (DO NOT BUILD):** NOTAMs, custom radar/wind/airspace tiles, Google Places API, hardcoded HOT lookup tables, YouTube frame/GIF scraping, tax-refund guides, authority-certified legal logbook claims, follower/like social feeds.
- **Roster Engine + Family Export (On-Device Only):**
  - Import `.ics` / `.pdf` (PDFKit + Vision OCR), or connect 1 iCloud Calendar via EventKit (`requestFullAccessToEvents`; read ONLY the selected calendar, NEVER write; keep file import available if denied). Distinguish file "import/re-import" vs calendar "sync".
  - Canonical sector identity preserves service date, TZ, flight, route, duty type, source IDs; separates report/STD/ETD/actuals; handles overnight/multi-leg/cancellations/duplicates; skips standby/leave/positioning; protects manual edits & confirmed logs.
  - **Family-Friendly Export:** Translate IATA/ICAO to plain city names (`NRT -> Tokyo (Narita)`) and all times to Home Local Time. Export as clean family `.ics` (e.g. `Away: Tokyo (Narita) · Back Thu 18:30`) or shareable monthly PNG card.
- **Packing Widget (Hero Paid Feature — `systemMedium`):**
  - Schedule entry for **report minus 5 hours** (cross-midnight safe; NEVER silently substitute STD; prompt if report time missing) and test **late WidgetKit refresh state**.
  - Use `338 x 158 pt` as one `swift-snapshot-testing` fixture; layout fits any `systemMedium` size.
  - WeatherKit hourly forecasts: DEP leaving-for-report vs ARR arrival + first layover evening (temp, feels-like, rain %, <=2-word packing cue).
  - **Dual Mode & Attribution:** Official **` Weather`** mark on widget + legal attribution link in-app. Pilot mode shows 1-line **`AWC`** cue; Cabin mode hides `AWC` jargon.
- **Today (WX + Windy):**
  - Compact flight/report + **Pilot:** plain-language `AWC` METAR/TAF workload cue + `Radar in Windy` / `Webcams in Windy` links; **Cabin:** simplified WeatherKit hourly + packing view. Destination **Crew Room** visibly above the fold.
- **Crew Room (Free Forever — Apple Guideline 1.2):**
  - CloudKit Public DB (strictly separate from private roster/logbook). Airport-tagged threads + replies (`channel`: `pilot` default for Pilot, `cabin` default for Cabin; optional `Food / Layover` tag), sorted by airport + latest reply. Read signed-out where supported; stable author ID to post.
  - **Named Moderator & Inbox:** `Owen Lo (Developer / Lead Moderator)` · `owenlo1994@gmail.com` (published in Settings only per owner direction; in-app report/block remain active in Crew Room).
  - **Mandatory Controls & Tests:** Keyword filtering on **posts AND replies**; **private** reports; **app-wide author blocking**; moderator **content removal AND posting suspension**; 24h internal response target; pre-share confidentiality reminder (no company manuals/PII); withdrawal purges body on sync; zero fabricated seed posts.
- **Logbook — Paper-Copy Aid (Pilot Pro Only; Hidden in Cabin Mode):**
  - Positioned strictly as **Personal Flight Log & Paper-Copy Aid** (disclaimer: *Personal flight log & paper-copy aid — not an authority-certified legal document*).
  - 1-tap prefilled draft; store ALL times as `Int` minutes. Pilot confirms actual OUT/IN or block duration, in-seat minutes, role, PIC, reg, and **explicit** day/night takeoffs & landings (NO auto landing credit from PF/PM toggle).
  - **Paper-Copy View / Print Mode:** 1:1 paper-logbook column layout, automatic **Page Total / Brought Forward / Carried Forward**, per-row **"Copied to Paper" checkmark**, clean CSV backup + printable paginated PDF.
- **Offline Tools (Pilot Basic & Pro; Hidden in Cabin Mode — NO Settings-List Clone):**
  - Top `Search tools` bar + Active-Sector Prefill Chip -> **Pinned 3x3 Card Grid** -> **5 Collapsible Categories** (monochrome/accent SF Symbols). Footer: `Situational awareness & cross-check only`.
  - **Sprint 4 Named Validated Set (13 tools; >=3 ASA CX-3 / ICAO unit tests per calc):**
    - *Default 9 Pinned:* `Crosswind` (wind components + exact WCA), `Curfew`, `Timezone` (ICAO/IATA -> IANA TZ, UTC offset, synced Zulu/Local + DST date picker), `Weather Decode` (offline METAR/TAF/SNOWTAM), `Distance` (unit conv + T/S/D), `Fuel Units` (`kg/lb/L/USG` + SG), `ILS / PAPI` (`Canvas` profile, 3 deg w/ & w/o ILS, widebody Eye-to-GS offset), `GS & FPM` (FPM + TOD/VPA), `Turn Radius` (Rate 1 bank + 25/30 deg limit warning).
    - *Core 4 in Categories:* `Cold Weather Altimetry` (ICAO Doc 8168 exact, <=10 ft vs table), `Holding Pattern` (70 deg + +/-5 deg flex, `Canvas`), `Density Altitude` (PA/ISA Dev/DA), `HOT Countdown Timer` (pure timer + Live Activity; no tables).
  - Extra E6B calculators (CAS/TAS/Mach, Cloud Base, Wind Triangle, Fuel Burn, HH:MM) scheduled separately.
- **Monetization & Tiers (StoreKit 2 — Guideline 3.1.2):**
  - **Free (HK$0):** Crew Room (free forever), manual sector entry, basic weather, **v1.1 Layover Map (5 restaurants via `MKLocalSearch` + `Google Maps` link, sightseeing & 5 souvenirs via `layover_guides.json`)**. On any expiry: **NEVER delete imported sectors, logs, or saved posts**.
  - **Cabin Crew (HK$48 Lifetime, Non-Consumable):** Roster import, Family Export, Packing Widget (simplified), simplified hourly weather.
  - **Pilot Basic (HK$88 Lifetime, Non-Consumable):** All Cabin Crew features + `AWC` weather + 3x3 Pinned & validated offline Tools (no Logbook).
  - **Pilot Pro (HK$98/yr Annual-Only Subscription, 1-Month Free Trial):** All Pilot Basic features + Personal Logbook, visual route stats, Paper-Copy View/Print PDF & CSV. *(One Subscription Group, annual plan only; no monthly plan. Submit both Non-Consumables + Annual Sub together in v1.0.)*
  - **Paywall Rules:** Clearly distinguish **HK$88 Lifetime (Tools, no Logbook)** vs **HK$98/yr Pro (includes Logbook)**. Show full localized renewal price (`HK$98/year`). Show `"1 month free"` ONLY when StoreKit returns an applicable offer AND `isEligibleForIntroOffer` is true. Include Restore Purchases, Terms, Privacy, and Dismiss -> Free Crew Room. Bundle sample `.ics` for App Review.
- **v1.1 Unified Relaxed Map + Layover + Top-15 Cams (Sprint 6 — Only When Requested):**
  - Light `.standard` `MapKit` (`Custom/Week/Month/Year`, shareable screenshot). **Free layer:** `Layover` (5 restaurants via free `MKLocalSearch` centered on layover city + `Google Maps` link; sightseeing & 5 souvenirs from GitHub Pages `layover_guides.json`; NO tax-refund guides) + `Crew Room` + Top-15 YouTube `/@Channel/live` via GitHub Pages `cams.json` (`SFSafariViewController`, fallback Windy Webcams). **Paid layers:** Red/Yellow flight routes (Pilot Pro), `WX/APT` & `RWY` (Pilot Basic/Pro; hidden in Cabin mode).

## 3. macOS-Free CI/CD, 3-Certificate Cap & Release Guardrails
- **Auth & Roles:** Dedicated GitHub repo & unique Bundle ID. Reserve **Admin** ASC API key for provisioning/certificate ops; use **App Manager** for routine publishing. Store secrets ONLY in Codemagic encrypted env groups (`secure: true`); **ZERO tokens or private keys in Git**. Validate spaces-only YAML. **Never overlap Codemagic builds.**
- **3-Certificate Cap Pre-Flight (Before First Build):**
  1. Individual Apple Developer accounts cap at **3 active `Apple Distribution` certificates** (currently at 3/3).
  2. Check Codemagic global/group env vars for an existing reusable `DIST_CERT_PRIVATE_KEY`.
  3. If none exists and active `IOS_DISTRIBUTION` / `DISTRIBUTION` count == 3: use ASC API (`GET /v1/certificates`, `DELETE /v1/certificates/{id}`) to **revoke the oldest unused Distribution certificate** (does NOT affect live App Store apps).
  4. Generate **one** reusable 2048-bit RSA key (`openssl genrsa 2048`), persist it ONLY in Codemagic encrypted env vars as `DIST_CERT_PRIVATE_KEY` (base64 or PEM), and delete any local temp `.pem` file immediately.
  5. **NEVER run `openssl genrsa` inside `codemagic.yaml` builds.** Every build MUST reuse `$DIST_CERT_PRIVATE_KEY` so future builds never consume new certificate slots.
- **Codemagic Signing Sequence (`codemagic.yaml`):**
  1. **NO static `environment: ios_signing:` block.**
  2. Exact sequence: `keychain initialize` -> write `$DIST_CERT_PRIVATE_KEY` to `/tmp/cert_key.pem` -> `app-store-connect fetch-signing-files "<EXPLICIT_BUNDLE_ID>" --type IOS_APP_STORE --create --certificate-key=@file:/tmp/cert_key.pem` (Sprint 2+: fetch BOTH App + Widget Extension Bundle IDs) -> `keychain add-certificates` -> `xcodegen generate` -> `xcode-project use-profiles` -> parse `.mobileprovision` (`security cms -D` + `PlistBuddy`) -> echo non-empty `TEAM_ID` & `PROFILE_UUID`(s) -> manual `CODE_SIGN_STYLE=Manual` archive flags.
- **Entitlements Verification:** Enable CloudKit (App), identical App Group (App + Widget), WeatherKit (fetching target(s)). Regenerate affected profiles after any change. Verify **BOTH signed targets inside exported `.ipa`** + require a **processed TestFlight build**.
- **StoreKit 2 API & QA (Sprint 5):** Convert ES256 DER signatures to raw 64-byte `R||S`. Configure 2 Non-Consumables + 1 Annual Sub (`ONE_MONTH` `FREE_TRIAL`). Verify intended price/offer per launch storefront; on HTTP 409 conflict, **read back and compare**. Refresh live StoreKit 2 state on `PaywallView.onAppear`. Ship temporary TestFlight-only `QA` menu (`Reset to Free`, `Preview Paywall`, `Restore Real Status`) -> remove cleanly before submission. **33-locale promotional artwork deferred post-v1.0.**

## 4. Sprint Gates
| Sprint | Deliver & Verify |
|---|---|
| **0 · Shell** | Cert cap cleanup + persisted `DIST_CERT_PRIVATE_KEY` in Codemagic, `SPEC.md`, `DESIGN.md`, `project.yml`, `codemagic.yaml`, English-only shell + `UserRole` toggle. Verify exact signing order, signed `.ipa`, processed internal TestFlight, and confirm Apple Distribution cert count did NOT increase on a 2nd check. |
| **1 · Today + Crew Room** | Manual sector, AWC/Windy (Pilot) & simplified WX (Cabin), CloudKit entitlement + regenerated profile + Public prod schema (`pilot`/`cabin` channels). 2-account Guideline 1.2 verify (`owenlo1994@gmail.com` inbox). *(Internal QA only)* |
| **2 · Pack -> Today** | `.ics` import (+ sample `.ics`), App Group (both targets) + WeatherKit (fetching target) + regenerated profiles, Packing Widget (` Weather` + Pilot `AWC` / Cabin clean), `swift-snapshot-testing` (`338x158` + late-refresh). Verify both signed targets in `.ipa` & processed TestFlight. **-> SHIP FIRST COLLEAGUE TESTFLIGHT.** |
| **3 · Full Roster + Family Export** | PDF OCR + EventKit full-access connect (read selected calendar only, never write, file fallback), reconciliation + **Family-Friendly `.ics` & PNG export**. |
| **4 · Paper-Copy Logbook + Validated Tools** | Personal Logbook (`Int` minutes, pilot-confirmed actuals/explicit T/O & Ldg, Paper-Copy 1:1 view, Page Total/BF/CF, copied checkmarks, CSV); named 13 validated Tools (3x3 Pinned Grid + categories, `Search tools`, >=3 unit tests/calc, Today prefill). |
| **5 · 3-Tier Paywall + v1.0 Release** | StoreKit 2 ($48 Cabin, $88 Basic, $98/yr Pro w/ 1-mo trial), Guideline 3.1.2 Paywall, storefront read-back verification, printable paginated Paper-Copy PDF, sample `.ics` in Review Notes, QA menu -> clean removal -> **App Store v1.0**. |
| **6 · v1.1 Map + Layover + Cam *(Only When Requested)*** | Unified light `MapKit`, **Free** Layover tab (`MKLocalSearch` 5 restaurants + `Google Maps` link + GitHub Pages `layover_guides.json` sightseeing/5 souvenirs + `cams.json` Top-15 YouTube `/live`), Paid route/WX/RWY layers. |
