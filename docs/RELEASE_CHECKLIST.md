# The Turning Sky — Release Checklist

Status as of 2026-12-22: **local preparation complete; nothing submitted to App Store Connect by instruction.**

## A. Completed in this preparation phase
- [x] Concept chosen to avoid Apple 4.3(b) template overlap: concentric coupled-ring alignment, midnight observatory theme.
- [x] Complete Godot 4.8 project: title, Journey, six chapters, board HUD, Atlas, Ledger, Settings, How to Play, modals, ending.
- [x] 36 campaign dials + 8 Daily pools + 8 Weekly pools generated only from invertible matrices (`gcd(det(A), N) = 1`).
- [x] Rule unit suite: `RULES PASS: 4149 checks, 0 failures`.
- [x] Real-button UI playthrough: `PLAYTHROUGH PASS: 3016 checks, 0 failures`.
- [x] 1024×1024 RGB icon generated (`assets/icon.png`) and wired into `project.godot`.
- [x] 20 deterministic captures each at 720×1280, 1320×2868 and 2064×2752.
- [x] 8 iPhone + 8 iPad App Store frames composed in `store/`.
- [x] Static Pages files `index.html`, `privacy.html`, `support.html` written (English, inline CSS, no scripts, local images).
- [x] `tools/check_pages.py`: `PAGES OK: 3 pages, 16 store frames, 60 captures, local refs and anchors valid`.
- [x] `export_presets.cfg` with team `98KA35Y747`, bundle `com.lixing.turningsky`, version 1.0 (1), min iOS 16.0, export_project_only=true, artifact directories excluded.
- [x] `.github/workflows/ci.yml`: import, rules, playthrough, three capture sizes, store frames, Pages validation, artifact upload.
- [x] `GDD.md`, `README.md`, `APP_STORE_METADATA.md`, `docs/MILESTONE_REPORT.md` written.
- [x] GitHub public repository `lm203688/turning-sky` created; commit `9dca972` pushed to `main`.
- [x] GitHub Pages enabled from `main` `/`; `https://lm203688.github.io/turning-sky/`, `/privacy.html`, `/support.html`, `/assets/icon.png`, `/store/iphone-01.png`, `/store/ipad-01.png` all verified HTTP 200.
- [x] GitHub Actions CI run `50957428587` (`turning-sky-ci`) completed **success**: boot, import, 4149 rule checks, 3016 UI checks, 60 captures, 16 store frames, Pages validation, artifact upload.
- [x] Windows local backup saved to `C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\工程\TheTurningSky` and `压缩包\TheTurningSky.zip`; SHA-256 recorded in `备份清单.md` / `备份校验.json`.
- [x] All UI copy English only; no ads/IAP/subscription/account/network/permission; Data Not Collected.

## A2. Playability audit pass (2026-12-22)
- [x] Audited all 52 boards for ratchet-aware minimum moves; corrected 13 `par` values in `tools/gen_puzzles.py`, `tools/puzzles_source.json` and `scripts/data.gd` (including d04 6→14, d10 9→15, d16 14→22, d17 13→19, d22 16→22, d35 19→21, daily7 8→14, weekly7 19→25) so 3★ is reachable everywhere.
- [x] Added regression checks: every board's `par` equals the ratchet-aware optimum, a hint-driven solve takes exactly `par` moves, and earns 3 stars.
- [x] First-dial tutorial text, d02 link tip, d04 ratchet tip, next-dial shortcut on result modals, and unified mode names (`Evening Ephemeris`, `Grand Alignment`) across game UI, How to Play and store copy.
- [x] Re-ran both suites, all three capture tiers, store frames and `tools/check_pages.py` after the audit.

## A3. Xcode 27 / iOS 27 archive dry run (2026-12-22)
- [x] Added `turningsky` unsigned dry-run workflow in `followdeck-ios` (`turning-sky-ios-dryrun.yml`); no signing secrets, no App Store Connect API calls, no build upload, no submission.
- [x] First run `50973372489` caught an iOS export blocker: `project.godot` had `import_etc2_atc=true` instead of `import_etc2_astc=true`, so Godot refused iOS export ("ETC2/ASTC texture compression is required"). Corrected to `import_etc2_astc=true`.
- [x] Second run `50975730958` **success** on runner label `xcode-27`: Xcode 27.3, iPhoneOS SDK 27.3, `** ARCHIVE SUCCEEDED **`; bundle `com.lixing.turningsky` 1.0 (1), MinimumOSVersion 16.0, arm64 Mach-O, `UIApplicationSceneManifest` present (`UIApplicationSupportsMultipleScenes=false`), `ios.pck` present; unsigned `.xcarchive` artifact uploaded (29,169,317 bytes, 14-day retention). No signing, upload or App Store Connect writes were performed.
- [x] Linux CI on commit `8432f30` (runs `50974156022` / `50974157889`) **success**: 4149 rule checks, 3016 UI checks, 60 captures, 16 store frames, Pages validation.

## B. Not done by design (requires explicit go-ahead to submit)
- [ ] Re-read `apple-appstore-release-ops` skill and references before any ASC operation.
- [ ] Create ASC app record for bundle `com.lixing.turningsky`, SKU `TURNSKY001`, name `The Turning Sky`.
- [ ] Enter metadata from `APP_STORE_METADATA.md`; double-check subtitle/keywords lengths; re-read description after PATCH.
- [ ] App Privacy: Data Not Collected; Privacy Policy URL live.
- [ ] Age rating questionnaire → 4+; confirm no social/health topics unexpectedly needed; answer truthfully.
- [ ] Categories, price US$4.99, and availability in all territories **except mainland China** (use real checkbox clicks to deselect China in the web UI).
- [ ] Upload 8 iPhone (1320×2868 → `APP_IPHONE_67`) and 8 iPad (2064×2752 → `APP_IPAD_PRO_3GEN_129`) frames.
- [ ] Archive with Xcode 27 / iOS 27 SDK, team `98KA35Y747`, upload build 1, wait for VALID.
- [ ] Fill App Store review detail (contact, no login required, offline note) and attach build.
- [ ] Submit via the `reviewSubmissions` flow (not the old submit-for-review path); verify the version state becomes WAITING_FOR_REVIEW.
- [ ] Monitor review read-only; handle any rejection from the actual rejected item text.
- [ ] After approval and release: full backup to `C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\` (zip + extracted project, excluding `.git`, `.godot`, build caches and all private keys/tokens) and update `备份清单.md` and `备份校验.json`.

## C. Pre-submission sanity commands (run again before any go-ahead)
```bash
python3 tools/check_pages.py
timeout 60 godot --headless --path . --script tests/test_rules.gd
timeout 200 xvfb-run -a -s "-screen 0 800x1400x24" godot --path . --resolution 720x1280 --script tests/test_playthrough.gd
```
Expected: Pages OK; `RULES PASS: 4149 checks, 0 failures`; `PLAYTHROUGH PASS: 3016 checks, 0 failures`.

## D. Security rules carried forward
- Never print, log or embed passwords, API tokens, cookies, verification codes or private key contents.
- JWT for ASC is signed in memory only and never written to disk or printed.
- ASC work is read-only until an explicit submission instruction; no write occurs during preparation or monitoring.
