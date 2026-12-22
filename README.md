# The Turning Sky — A Clockwork Ring Puzzle

An offline paid iOS puzzle game built with Godot 4.8. Turn coupled brass rings on a midnight observatory dial and return every star marker to its fixed golden notch.

**Status:** pre-submission local preparation package — no App Store Connect record, build upload or review submission has been made.

## Project layout
```
project.godot               Godot 4.8 project (portrait, GL Compatibility)
export_presets.cfg          iOS export preset (team 98KA35Y747, bundle com.lixing.turningsky, min iOS 16.0)
scenes/TurningSky.tscn      Main scene
scripts/                    Game rules, UI, procedural art and synthesized audio
assets/                     Icon and bundled Lato fonts (OFL)
tests/                      Rule tests and real-button UI playthrough
tools/                      Puzzle generator, icon builder, store-frame composer, Pages checker
shots/                      20 captures at 720×1280
shots_tall/                 20 captures at 1320×2868 (iPhone 6.7"/6.9")
shots_wide/                 20 captures at 2064×2752 (iPad 13")
store/                      8 iPhone + 8 iPad App Store frames
index.html, privacy.html, support.html   Static GitHub Pages site
docs/                       Release checklist and milestone report
.github/workflows/ci.yml    Linux CI: tests, captures, store frames, Pages validation
```

## Run locally
Godot 4.8 is required (`Godot_v4.8-stable_linux.x86_64` on the build VM, or Godot 4.8 on desktop).

```bash
# Rules only (no display)
godot --headless --path . --script tests/test_rules.gd

# Full UI playthrough (needs a display; xvfb works)
xvfb-run -a -s "-screen 0 800x1400x24" \
  godot --path . --resolution 720x1280 --audio-driver Dummy \
  --script tests/test_playthrough.gd

# Capture 20 deterministic screens (set the output directory each time)
TURNING_SKY_SHOT_DIR="$PWD/shots" xvfb-run -a -s "-screen 0 800x1400x24" \
  godot --path . --resolution 720x1280 --rendering-driver opengl3 --audio-driver Dummy \
  --script scripts/capture_shots.gd
TURNING_SKY_SHOT_DIR="$PWD/shots_tall" xvfb-run -a -s "-screen 0 1400x3000x24" \
  godot --path . --resolution 1320x2868 --rendering-driver opengl3 --audio-driver Dummy \
  --script scripts/capture_shots.gd
TURNING_SKY_SHOT_DIR="$PWD/shots_wide" xvfb-run -a -s "-screen 0 2400x3200x24" \
  godot --path . --resolution 2064x2752 --rendering-driver opengl3 --audio-driver Dummy \
  --script scripts/capture_shots.gd

# Compose store frames and validate the Pages bundle
python3 tools/make_store_shots.py shots_tall shots_wide store
python3 tools/check_pages.py
```

Expected test output:
- `RULES PASS: 3973 checks, 0 failures`
- `PLAYTHROUGH PASS: 3009 checks, 0 failures`
- `PAGES OK: 3 pages, 16 store frames, 60 captures, local refs and anchors valid`

## Puzzle generation
`tools/gen_puzzles.py` is the deterministic source for the 36 dials, 8 Daily pools and 8 Weekly pools. Only matrices with `gcd(det(A), N) = 1` over `Z_N` are accepted, guaranteeing a unique solution and a working modular inverse for hints. Output is embedded into `scripts/data.gd`; `tools/puzzles_source.json` keeps the source parameters.

## Static site
`index.html`, `privacy.html` and `support.html` are single-file pages with inline CSS, no JavaScript and no external requests. Images use repository-relative paths (`store/iphone-01.png` etc.). Published via GitHub Pages at `https://lm203688.github.io/turning-sky/` from the public repository `https://github.com/lm203688/turning-sky`.

## Current release state
- Complete Godot project with all screens, 36 campaign dials, Daily, Weekly, Atlas, Ledger, Settings, Help and endings.
- Icon, 60 captures across three device sizes and 16 App Store frames generated and checked.
- GitHub repository `lm203688/turning-sky` is public; Pages (`/`, `/privacy.html`, `/support.html`) and key images return HTTP 200; CI run `50957428587` passed every step (rules, playthrough, three capture sizes, store frames, Pages validation).
- `export_presets.cfg` and CI workflow are committed; no build archive has been uploaded and no ASC API or web action has been taken for this title.
- Next steps (only when the user asks to submit): create the ASC app record; upload metadata, privacy answers, pricing and availability; archive with Xcode 27 / iOS 27 SDK; upload build; submit for review. See `docs/RELEASE_CHECKLIST.md`.
