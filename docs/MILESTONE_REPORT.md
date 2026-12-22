# The Turning Sky — Milestone Report (Local Preparation Package)

**Date:** 2026-12-22  
**Phase:** Planning + complete offline build of the next iOS title after Waystone M5; explicitly **not submitted** to App Store Connect.

## Deliverables
| Area | Output | Verification |
|---|---|---|
| Project | Godot 4.8 project in `/home/user/Doubao/chats/38459585081558274/TheTurningSky` | Main scene boots; tests pass |
| Rules | 36 dials, 8 Daily pools, 8 Weekly pools, 12 constellations, 6 lenses, 8 seals, 7 ranks | `RULES PASS: 4149 checks, 0 failures` |
| UI | Title, Journey, Chapter, board HUD, Atlas, Ledger, How to Play, Settings, modals, ending; 36/36 dials solved through real button presses | `PLAYTHROUGH PASS: 3016 checks, 0 failures` |
| Icon | 1024×1024 RGB, no alpha, procedural brass orrery | `assets/icon.png`, `project.godot` icon binding |
| Captures | 20 screens × 3 resolutions | 720×1280 / 1320×2868 / 2064×2752, 60 files |
| Store art | 8 iPhone + 8 iPad frames with copy and astronomical footers | `PAGES OK` dimension checks |
| Web | `index.html`, `privacy.html`, `support.html` with midnight/brass styling, local images, no scripts or external URLs | `PAGES OK`; live at `https://lm203688.github.io/turning-sky/` with all three pages and key images verified HTTP 200 |
| Release config | `export_presets.cfg` (iOS 16+, team 98KA35Y747, bundle com.lixing.turningsky) | Godot loads preset; excludes docs/tests/shots from export; `import_etc2_astc=true` fixed after dry run |
| Archive dry run | Unsigned Xcode 27 / iOS 27 archive via `followdeck-ios` workflow `turning-sky-ios-dryrun.yml` | Run `50975730958`: **success** with Xcode 27.3 / SDK 27.3, arm64 app, UIScene manifest, no upload/ASC writes |
| CI | `.github/workflows/ci.yml`: boot, import, rules, playthrough, three captures, store frames, Pages check, artifact | Latest GitHub Actions runs `50974156022` / `50974157889`: **success**, all steps green (4149 rule checks, 3016 UI checks) |
| Documentation | `GDD.md`, `README.md`, `APP_STORE_METADATA.md`, this report, `docs/RELEASE_CHECKLIST.md` | Metadata limits checked: 15-char name, 23-char subtitle, 169-char promo, 88-char keywords, 2304-char description |
| GitHub / Pages | Public repo `lm203688/turning-sky` (commit `9dca972`), Pages from `main` `/` | Pages built; home, privacy, support and key images HTTP 200 |
| Windows backup | `iOS游戏备份\工程\TheTurningSky` + `压缩包\TheTurningSky.zip` | 208 files; latest SHA-256 recorded in `备份清单.md` and `备份校验.json` (31 zips); git HEAD updated after audit |

## Key design choices
- **Unique puzzle geometry:** concentric rings coupled by `+`/`−` gears with one-way ratchets; midpoint state vector over `Z_N^R`, with solvability guaranteed by `gcd(det(A), N) = 1`. No overlap with the existing portfolio's grid, bridge, merge, sort, hidden-object, card, memory or camera games.
- **Content volume:** 36 campaign dials in six chapters, 12 constellation cards, 6 orrery lenses, Daily and Weekly offline pools and seals, complete story from First Light to THE SKY TURNS.
- **Accessibility:** Larger Text (115%), High Contrast, Reduce Motion, Sound toggle; large labelled buttons; disabled states visibly grey; locked cards legible.
- **Commercial posture:** US$4.99 paid, English only, offline, no ads/IAP/accounts, Data Not Collected, availability excluding mainland China once configured.

## Open items intentionally deferred
Every App Store Connect step (record creation, metadata, pricing/availability, build upload, review submission) remains gated on a future explicit submission instruction; see `docs/RELEASE_CHECKLIST.md`. No ASC record, build, or submission exists for this title.
