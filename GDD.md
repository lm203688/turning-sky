# The Turning Sky — Game Design Document
**Subtitle:** A Clockwork Ring Puzzle  
**Platform:** iPhone / iPad (portrait, iOS 16.0+) · Godot 4.8 (GL Compatibility)  
**Status:** Content-complete, pre-submission local build (no App Store Connect record yet)

## 1. Positioning
- **Genre:** Calm deductive logic puzzle. One-thumb playable, no timer, no fail state.
- **Pitch:** At Halden Reach observatory, turn coupled brass rings one notch at a time and bring every star marker back to its fixed golden notch.
- **Differentiation:** Cyclic modular ring alignment with coupled rows (`+`/`−` gearing) and one-way ratchet rings. It is not a grid, number-link, merge, sort, hidden-object, card, memory or camera puzzle.
- **Price / model:** Paid upfront US$4.99. No ads, IAP, subscriptions, accounts or network.
- **Audience:** 13+ logic-puzzle players who like short daily sessions and quiet, bookish storytelling. English only. App Store availability excludes mainland China.

## 2. Mathematical Model
Each dial has `R` concentric rings (3–6) and `N` stops (12, or 8 in Chapter VI and Daily). The board state is a vector
`s ∈ Z_N^R`, where `s[r]` is the offset of ring `r` from its home notch.

- The **coupling matrix** `A ∈ Z_N^{R×R}` has `A[r][r] = 1`; for each linked pair `(i, j)` the off-diagonal entries are `+1` (same direction) or `−1` (opposite).
- Turning ring `k` by direction `d ∈ {−1, +1}` adds `d · A[:, k]` to the state.
- A dial is **solvable** iff `A` is invertible over `Z_N`, i.e. `gcd(det(A), N) = 1`. The generator (`tools/gen_puzzles.py`) rejects every other matrix. Because the state graph of an invertible Cayley system is connected, every generated board has a solution from every reachable position, and the unique target move vector is
  `hint = A^{-1} · (−s) mod N`.
- **HINT** computes `hint` from the live state, picks the first ring with non-zero remainder, and chooses the shorter direction. If the ring is a **ratchet** (`ratchet[r] = true`), it may only turn clockwise; HINT converts the remainder to the clockwise equivalent.
- **Par** is the number of moves in the generated solution before any ratchet transformation. Stars: `moves ≤ par + 2` → 3★; `moves ≤ par + 6` → 2★; otherwise 1★. UNDO restores the previous state and move count; RESET returns to initial without clearing the best star count.

## 3. Content
| Chapter | Title | Dials | Rings × stops | Recovered constellation every 3rd/6th dial | Lens on 6th dial |
|---|---|---|---|---|---|
| I | First Light | d01–d06 | 3 × 12 | The Key / The Lantern | First Light Lens |
| II | The Glass Meridian | d07–d12 | 4 × 12 | The Compass Rose / The Glass Whale | Glass Meridian Lens |
| III | The Iron Orchard | d13–d18 | 4 × 12 | The Iron Pear / The Orchard Gate | Iron Orchard Lens |
| IV | The Ember Transit | d19–d24 | 5 × 12 | The Ember Kite / The Transit Bell | Ember Transit Lens |
| V | The Deep Orrery | d25–d30 | 5 × 12 | The Deep Crown / The Hidden Name | Deep Orrery Lens |
| VI | The Turning Sky | d31–d36 | 6 × 8 | The Turning Sky / The Home Star | Turning Sky Lens |

- **36 campaign dials**, **12 constellation cards (`c1..c12`)**, **6 lenses**, each with bespoke vector star-map art and text.
- **Ratchet dials:** d04 (ring 2), d10 (ring 2), d11 (ring 4), d16 (rings 1 and 3), d17 (ring 1), d22 (rings 3 and 4), d23 (ring 2), d28 (rings 2 and 4), d29 (ring 3), d34 (rings 4 and 6), d35 (ring 1). Daily pools 1 and 7 and Weekly pools 1, 3, 5 and 7 also carry ratchets.
- **Daily Evening Ephemeris:** 8 pools of 4-ring, 8-stop dials selected by local calendar date; one clear mark per day; current and best streak.
- **Weekly Grand Alignment:** 8 pools of 5-ring, 12-stop dials selected by local ISO week; 8 seals: Key Star, Lantern, Compass, Glass Whale, Ember Kite, Deep Crown, Turning Sky, Home Star. Replays improve stars only.
- **Sky Ledger:** rank thresholds by solved dials (0 Lamp Reader, 6 Brass Apprentice, 12 Ring Turner, 18 Gear Adept, 24 Orrery Mechanic, 30 Starwright, 36 Keeper of the Turning Sky), star/perfect totals, constellation and lens counts, daily streaks, weekly seals. COPY SUMMARY writes plain text to the clipboard.
- **Ending:** resolving d36 opens the ending modal with “THE SKY TURNS” and the final constellation illustration. The title becomes a completion state while all dials remain replayable.

## 4. Narrative
Elowen Marr climbs Halden Reach with Master Auberon Quill's brass key. The observatory's orrery is frozen. Each chapter reveals why Quill left: not out of pride, but to chart a safe road of stars for the fishing fleet. Keeper Isolde Rook leaves notes, letters and punched-star messages. Six chapter intros, 36 dial captions, 12 constellation cards, 6 lens descriptions, daily/weekly result lines and the ending form the complete English text.

## 5. Visual & Audio Direction
- **Palette:** deep midnight navy sky, warm brass rings, star-cream highlights. Each chapter shifts its sky accent (amber, cyan, iron copper, ember, violet, dawn green).
- **Backdrop (`backdrop.gd`):** layered night gradient, twinkling star field, constellation arcs, three mountain ridges and the Halden Reach observatory silhouette with a pale dome beam. High Contrast swaps to black with white stars and yellow plate.
- **Board (`orrery_board.gd`):** custom-drawn concentric brass rings with stamped ticks, fixed golden notch triangles, a rotating star marker per ring, `+`/`−` coupling badges, ring numbers, selection pulse, hint arc arrow, hub star and winning star lines. Animations tween state; Reduce Motion snaps instantly.
- **Title (`title_art.gd`):** six-layer decorative orrery medallion with slow star marker.
- **Cards (`constellation_view.gd`):** deep-space card with joined stars; locked state shows dim points.
- **Type:** Lato (SIL OFL 1.1, license included at `assets/fonts/OFL.txt`). Lato has no star/arrow glyphs, so stars are vector-drawn (`star_row.gd`) and controls use words/supported punctuation.
- **Audio:** fully synthesized on-device (`synth_audio.gd`): soft ring clicks, ratchet tick, solve chime, star reward, card reveal, and a quiet looping ambient pad. Master sound toggle in Settings.

## 6. UI Flow
1. **Title / Home:** progress summary, Start (or Continue), Daily, Weekly, Celestial Atlas, How to Play, Settings; completed campaign shows a completion line and keeps Journey accessible.
2. **Journey:** six chapter cards with unlock, completion and star indicators; Celestial Atlas and Sky Ledger entry buttons.
3. **Chapter:** six dial cards, chapter note button, next chapter button once complete; locked dials and chapters show clear explanatory text (never nearly invisible).
4. **Chapter intro modal:** dynamic “BEGIN DIAL N” / continued state.
5. **Board HUD:** back, chapter kicker and dial title, MOVES/PAR, interactive dial, selected ring and coupling panel (`ONE-WAY RATCHET · Turns clockwise only` when applicable), TURN LEFT, TURN RIGHT, HINT, UNDO, two-step RESET, hint/feedback line.
6. **Dial aligned modal:** stars, story caption, constellation/lens unlock if earned, Daily streak/Weekly seal lines where relevant, buttons to continue or view collection.
7. **Celestial Atlas:** 12 constellation cards and 6 lenses; detail modal with illustration and text.
8. **Sky Ledger:** rank, stats grid, streak, COPY SUMMARY.
9. **How to Play:** long-form illustrated-by-text reference.
10. **Settings:** Larger Text (115%), High Contrast, Reduce Motion, Sound, two-step Reset All Progress (keeps preferences). Close button returns to previous screen.

## 7. Accessibility & Inclusivity
- All controls are large labelled buttons; no drag, pinch or swipe-only action.
- Larger Text scales labels, buttons and HUD via a shared scale helper.
- High Contrast: pure black background, white text/rings, yellow notch and selected outline.
- Reduce Motion: disables twinkle, slow star rotation, ring tweening and pulse; state changes snap.
- Sound can be disabled independently of system volume.
- Contrast and text choices persist in the local save.

## 8. Technical Architecture (Godot 4.8)
| File | Role |
|---|---|
| `project.godot` | 360×640 logical portrait canvas, 720×1280 window override, `canvas_items`/`expand` stretch, GL Compatibility, icon and description |
| `scenes/TurningSky.tscn` | Root `Control` with `scripts/main.gd`; background and UI built in code |
| `scripts/data.gd` | Immutable `CHAPTERS`, `DIALS` (36), `DAILY_POOLS` (8), `WEEKLY_POOLS` (8), `CARDS` (12), `LENSES` (6), `WEEKLY_SEALS` (8), `RANKS` (7), lookup helpers |
| `scripts/game_state.gd` | Pure rules and persistence: state, move legality, ratchet, hint, undo/reset, star scoring, unlocks, Daily/Weekly scheduling, saves, preferences, two-step reset |
| `scripts/main.gd` | All screens, modals, input handling, HUD refresh and clipboard summary |
| `scripts/orrery_board.gd` | Interactive dial rendering and selection |
| `scripts/backdrop.gd`, `title_art.gd`, `constellation_view.gd`, `star_row.gd`, `palette.gd` | Art/drawing helpers |
| `scripts/synth_audio.gd` | Procedural SFX and ambient pad |
| `tools/gen_puzzles.py`, `tools/puzzles_source.json` | Deterministic puzzle generator and raw matrices/initial states |
| `tools/make_icon.py` | 2× supersampled 1024×1024 RGB icon |
| `scripts/capture_shots.gd` | Deterministic 20-screen capture driver (fixed date 2026-12-22, fixture save) |
| `tools/make_store_shots.py` | 8 iPhone + 8 iPad App Store frames |
| `tools/check_pages.py` | Validates pages, local refs, anchors, 16 store frames, 60 captures, icon and copy keywords |
| `tests/test_rules.gd`, `tests/test_playthrough.gd` | 3973 rule checks and 3009 real-button UI checks |

## 9. Persistence
Saved as JSON (`user://turning_sky_save.json`) after progress or settings changes. Contains best stars per dial, constellation/lens unlocks, ending flag, Daily dated marks and streaks, Weekly week marks and seals, display/sound settings, and schema version. Malformed or out-of-range saves are rejected safely. `reset_all_progress()` clears progress but retains preference toggles.

## 10. Out of Scope / Future
App Store Connect record, build upload, review submission, TestFlight, analytics, cloud sync, Android/Web ports, localisation beyond English, timers, leaderboards, ads or IAP. None are part of this preparation phase.
