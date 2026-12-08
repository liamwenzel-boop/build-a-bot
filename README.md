# Robot Toolbox: Build-a-Bot (phone app)

**The app is the installable web app (PWA) in `web/`.** It is mobile-first, works offline, and can be added to a
home screen on iPhone (Safari: Share, then Add to Home Screen) and Android (Install prompt). Liam chose this over
the native app on 2026-12-07, because the native app needs Xcode and would need a paid account to publish.

## Web app (`web/`)
| File | What |
|---|---|
| `web/game-data.json` | **The one game-data file** (categories, 40 libraries, 7 missions). The Swift app reads it through a symlink |
| `web/engine.js` | The browser game's `working()`, `why()` and `run()` with the same behaviour, plus progress, daily challenge and solver |
| `web/app.js`, `web/app.css`, `web/index.html` | Screens (home and campaign, mission, codex, about), the animated robot, synthesised sound, vibration |
| `web/sw.js`, `web/manifest.webmanifest`, `web/icons/` | Offline service worker, install manifest, icons (192, 512, maskable, apple-touch) |

Run it locally:
```
cd web && python3 -m http.server 8765     # then open http://localhost:8765 at a phone size
```
Debug URL flags: `?fresh=1` (clear progress), `&unlockAll=1`, `&autoplay=<mission>:<pass|fail>`, `&still=1`
(no animations, for screenshots).

Checks:
```
node tools/test_web_engine.mjs     # 202 logic checks
node tools/check_web_parity.mjs "$HOME/Movies/Wenzel Robotics YouTube/game/index.html"
```
Screenshots of every mission passing and failing at 375×812: `screenshots/web/`.
Hosting options: `HOSTING.md`. Nothing is deployed.

---

# Native SwiftUI version (parked)


A SwiftUI iOS app version of the Build-a-Bot browser game
(`~/Movies/Wenzel Robotics YouTube/game/index.html`). You plug open-source robotics libraries into a
wheeled one-arm home helper robot, press Run, and watch which step works.

**Platform: native SwiftUI for iOS 17+.** It is free to build and run in the iOS Simulator and on your
own iPhone (free Apple ID, apps expire after 7 days), it gives real haptics and native feel, and there is
nothing to host.

## What's in it
- **Campaign of 7 missions.** Each one unlocks when the one before it earns a star:
  Dock to charge → Map the new flat* → Open a drawer → Stack the blocks* → Wipe the table → Fetch the mug →
  Cross a cluttered room*. (* = app-only missions; the other four match the web game exactly.)
- **A robot that acts out the run.** Drawn from the web game's SVG. Body parts light up as libraries snap in.
  During a run the base drives, the arm swings, the eyes scan, and failures shake red. Each mission has
  props that change when you pass: the charger lights up, the map draws, the drawer opens, the blocks stack,
  the table gets clean, the mug ends up in the gripper, the route weaves past the chairs.
- **Why it failed, as tips.** The red step line uses the web game's exact wording. An "Open the right shelf"
  button jumps to the toolbox shelf that has the fix.
- **Stars and scoring.** Identical to the web game: 80 for a pass, +20 for a practice gym, −6 for each extra
  library, never below 60.
- **Daily challenge and streak.** Everyone gets the same challenge on a given date. Three rules: Lean build,
  Perfect run, and CPU only. CPU only is offered only on missions where a CPU build really exists; this is
  checked by a solver.
- **Library codex (40 entries).** An entry unlocks when that library takes part in a passing run. Each page
  shows what the library gives the robot, what it needs, whether it needs a GPU, and a link that searches
  youtube.com/@wenzelrobotics for its Robot Toolbox episode.
- **Feel.** Snap and step haptics. Sounds are synthesised in code, so there are no audio files and no
  licences to worry about. Sound and haptics can each be switched off. Dark mode is supported.
- **Brand.** Red dot wordmark and the 7 Toolbox category colours. Montserrat is used if its font file is
  bundled (see "Font" below); otherwise the app falls back to the system font. A "simplified illustration /
  not affiliated / Made with Claude Opus 5.5" note appears on the home screen, every mission screen and
  About.

## Layout
| Path | What |
|---|---|
| `BuildABot/Resources/game-data.json` | Symlink to `web/game-data.json` |
| `BuildABot/Core/` | Pure-Swift game logic: an exact port of the web game's `working()`, `why()` and `run()`, plus progress, daily challenge and solver |
| `BuildABot/App/` | SwiftUI screens: Home, Mission, Robot, Codex, About, Feedback |
| `BuildABot.xcodeproj` | Xcode 16+ project (synchronised folder, so new files are picked up automatically) |
| `tools/check_web_parity.mjs` | Fails if the JSON drifts from the web game's data |
| `tools/test_core.sh` | Headless logic tests (219 checks), using the Mac's Swift compiler only |
| `tools/mac_preview.sh` | Builds the same SwiftUI code as a phone-sized Mac app, for use without Xcode |
| `tools/mac_autoplay.sh` | Mac preview: auto-runs a mission's pass or fail (`dock pass`) |
| `tools/make_icon.sh` | Renders the app icon |
| `screenshots/mac-preview/` | Pass and fail screenshot for every mission (Mac preview build) |

## Run it
Needs Xcode (free, Mac App Store) selected with `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`.
```
open BuildABot.xcodeproj        # pick an iPhone simulator, press Run
```
Debug launch arguments: `-resetProgress`, `-unlockAll`, `-autoplay <mission>:<pass|fail>`.

Checks that need no Xcode:
```
node tools/check_web_parity.mjs "$HOME/Movies/Wenzel Robotics YouTube/game/index.html"
tools/test_core.sh
```

## Keeping web and app in sync
The web game is one self-contained HTML file with its data inline, so it does not read the JSON yet.
`check_web_parity.mjs` checks that the categories, the 40 libraries, `eigenUsers` and the 4 shared missions
are identical. If the web data changes, update the JSON and rerun the check.

## Font
Montserrat (SIL Open Font License) isn't bundled yet; it needs a download. To add it, drop
`Montserrat-VariableFont_wght.ttf` into `BuildABot/Resources/Fonts/`; the app registers it at launch.
