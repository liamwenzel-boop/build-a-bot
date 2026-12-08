# Store release: listing draft and checklist

Seller name everywhere is **Wenzel Robotics** (organization accounts), so no personal name appears in either store.

## Who does what

| Step | Who | Cost |
|---|---|---|
| D-U-N-S number for Wenzel Robotics (look it up or request it free through Apple's D-U-N-S lookup during enrolment) | Company | Free, about 1–2 weeks if new |
| Apple Developer Program, enrolled as an **organization** | Company (enrols and pays) | US$99/year |
| Google Play Console, **organization** account (same D-U-N-S) | Company (signs up and pays) | US$25 once |
| Build, simulator test, screenshots, listing text, privacy page | Claude | — |
| Final "Submit for review" in each store | Company says go | — |

## Shared listing text

- **Name:** Build-a-Bot: Robot Toolbox
- **Subtitle (Apple, 30 chars):** Plug in robotics libraries
- **Short description (Play, 80 chars):** Build a home helper robot from real open-source robotics libraries.
- **Description:**

  Build-a-Bot is a puzzle game about how real robots are put together.

  Each mission gives you a home helper robot with its own hardware and a job to do: drive to its charger, map a new flat, open a drawer, stack blocks, wipe a table, pick up a mug, cross a cluttered room. Plug open-source robotics libraries into it, press Run, and watch the robot try. Every step needs a library that can actually run on that robot. When a step fails, the game tells you why and opens the right shelf.

  - 7 campaign missions that unlock as you go
  - 40 real libraries across 7 categories, from ROS 2 and Nav2 to MoveIt 2, OpenCV and MuJoCo
  - A daily challenge with streaks: lean builds, CPU-only builds, perfect runs
  - A codex that fills in as you use each library, with a link to its Robot Toolbox episode on YouTube
  - Stars for clean builds; a practice gym (simulator) earns a bonus
  - No ads, no accounts, no tracking. Works offline.

  A simplified illustration, not a design tool: real robots wire these libraries together with far more choices and glue code. Not affiliated with any of the projects named.

- **Keywords (Apple, 100 chars):** robotics,robot,ROS,puzzle,engineering,STEM,coding,learn,AI,open source,simulation
- **Category:** Apple: Games › Educational (primary), Education (secondary). Play: Game › Educational, with the "Puzzle" tag.
- **Age rating:** 4+ (Apple) / Everyone (Play). No violence, no user content, no purchases, no web browsing inside the app.
- **Privacy:** Apple "Data Not Collected". Play Data safety: no data collected, no data shared.
- **Privacy policy URL:** `privacy.html` on the game website.
- **Support URL:** `support.html` on the game website. Not written yet: it needs a company contact address.
- **Price:** Free.

## Before submitting

- [ ] Xcode installed; app builds and runs in the iOS Simulator; all 7 missions pass and fail there
- [ ] App Store screenshots: 6.9" iPhone (1320×2868), at least 3
- [ ] Android build (Trusted Web Activity via Bubblewrap) on a custom domain, with `/.well-known/assetlinks.json`
- [ ] Play screenshots and a 1024×500 feature graphic
- [ ] Support page with a company contact address
