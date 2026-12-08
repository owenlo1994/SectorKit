# SectorKit — DESIGN.md (Visual System & Widget Spec)

Structured after `VoltAgent/awesome-design-md`. **Director alone edits `DESIGN.md`; UI agent implements assigned sections only.**
- **App Name:** `SectorKit: Pilot & Crew Tools` — *Roster, Logbook & Weather Pack* (English-only)
- **Visual Direction:** Flighty-grade `systemMedium` Packing Widget, calm utility on Today & Tools, crisp 1:1 Paper-Copy Logbook, and relaxed travel-journal Map. Never a dark EFB clone or a colored-dot iOS Settings-list clone.

## 1. Color Tokens & Surfaces
| Token | Light | Dark | Usage |
|---|---|---|---|
| `surfaceCanvas` | `#F6F7F9` | `#0E1116` | Main background |
| `surfaceCard` | `#FFFFFF` | `#171C24` | Cards, Pinned Tool tiles, Crew Room threads |
| `surfaceSubtle` | `#ECEFF4` | `#202733` | Prefill chips, segmented pills, dividers |
| `inkPrimary` | `#111827` | `#F3F4F6` | Primary text, temps, airport codes |
| `inkSecondary` | `#5B6475` | `#9AA4B5` | Metadata, post age, subtitles |
| `accentPrimary` | `#0F62FE` | `#4D9BFF` | Primary actions, active toggles |
| `routeFlown` | `#E5484D` | `#FF6369` | Map logged great-circle arcs |
| `routeUpcoming` | `#E5A000` | `#FFB82E` | Map upcoming rostered arcs |
| `statusWarn` | `#D97706` | `#FBBF24` | AWC TAF workload cue |
| `statusSafe` | `#0D9488` | `#2DD4BF` | Copied-to-paper checkmarks, synced states |

### Packing Widget Gradients (`containerBackground`)
- **Clear / Mild:** `#164E87` -> `#2974B8` | **Rain:** `#2B3A4E` -> `#475A72`
- **Cold (<=8°C) / Snow:** `#1E324A` -> `#385575` | **Early Sign-On / Night:** `#0F172A` -> `#1E293B`
- **Off-Day / Missing:** `#1F2937` -> `#334155`

## 2. Typography
- `SF Pro` UI + `SF Mono` for raw METAR/TAF and Logbook columns.
- Mandatory `.monospacedDigit()` on ALL temps, clocks, altitudes, headings, block times, and calculator outputs.

## 3. Hero Component: `systemMedium` Packing Widget
- Snapshot fixture includes `338 x 158 pt`; layout adapts cleanly to any `systemMedium` size.
- Strictly **3 horizontal bands** (`14pt` H / `12pt` V margins):
  1. **Header:** `HKG -> KIX` + `09:00 HKT Report`
  2. **Dual-City Split:** DEP leaving-for-report vs ARR arrival + evening (multicolor `SF Symbols`, temp, rain %, <=2-word cue like `Umbrella` / `Jacket`)
  3. **Footer:** Pilot shows `AWC TAF: ...` + official **` Weather`** mark; Cabin shows clean arrival local cue + official **` Weather`** mark.
- **Required CI Snapshot Matrix (7 fixtures):** `rain_dep_cold_arr_light`, `early_signon_cross_midnight_dark`, `late_widgetkit_refresh_state`, `negative_double_digit_temp`, `missing_weather_offline`, `missing_report_time_prompt`, `off_day_empty_state` (+ Cabin-mode variant without AWC).

## 4. Key Screen Layouts
- **Today:** Compact Sector Card (with `Share to Family` quick action) -> **Crew Room Preview above the fold** (`ARR` default / `DEP`, `Pilot`/`Cabin` channel) -> Quick Row (`Log Flight` + `Tools` for Pilot; `Layover Guide` for Cabin).
- **Tools (Pilot Only):** `Search tools` bar + Active-Sector Prefill Pill -> **3x3 Pinned Card Grid** (`Crosswind`, `Curfew`, `Timezone`, `Weather Decode`, `Distance`, `Fuel Units`, `ILS / PAPI`, `GS & FPM`, `Turn Radius`) -> **5 Collapsible Categories** (monochrome SF Symbols).
- **Logbook Paper-Copy Mode (Pilot Pro):** Clean horizontal/landscape-friendly 1:1 paper grid (`Date | Type | Reg | DEP-ARR | OUT-IN | Block | PIC | Night | T/O-Ldg | Copied ✓`), sticky Page Total / BF / CF bar, disclaimer footer.
- **Paywall (Guideline 3.1.2):** 3 crisp tier cards (`Cabin Crew HK$48 Lifetime` · `Pilot Basic HK$88 Lifetime (No Logbook)` · `Pilot Pro HK$98/yr + Logbook`). Conditional `"1 month free"` badge ONLY when StoreKit returns eligible offer for Pro. Footer: `Restore Purchases · Terms · Privacy · Continue to Free Crew Room`.
- **v1.1 Relaxed Map (Only When Requested):** Light `.standard` `MapKit`, right frosted toggles (`Layover`, `Crew`, plus Pilot-only `Routes`/`WX`/`RWY`), bottom `Custom | Week | Month | Year`. Half-sheet tabs: `Layover (Free: 5 Restaurants + Sightseeing + 5 Souvenirs)` | `Crew Room (Free)` | `Overview (WX/RWY/Cam)`.
