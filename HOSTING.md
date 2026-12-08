# Hosting Build-a-Bot: options (nothing deployed; Liam decides)

The site is the static `web/` folder (about 210 KB): no server code, no database and no sign-in. Progress is
kept in each player's own browser (localStorage). Any static host works. All of the options below are free
for this size. Each one needs a one-time account step that only Liam can do.

| Option | Cost | Address | What becomes public, and under whose name |
|---|---|---|---|
| **Cloudflare Pages** (direct upload of `web/`) | Free | `build-a-bot.pages.dev` (name is first come, first served), or a custom domain | Only the files in `web/`. No source repo is published. The account holder (Liam's email) isn't shown on the site. |
| **GitHub Pages** | Free for a **public** repo (a private repo needs GitHub Pro, US$4/month) | `liamwenzel-boop.github.io/build-a-bot/` | The whole repo is public, including commit history with the commit author name and email (use GitHub's no-reply email), and the username `liamwenzel-boop` in the URL. Push only `web/` to a separate repo if the Swift code shouldn't be public. |
| **Netlify** (drag-and-drop `web/`) | Free | `<name>.netlify.app`, or a custom domain | Only the files in `web/`, as on Cloudflare. |
| **Custom domain**, e.g. `game.wenzelrobotics.com` | Free if the domain already exists (one CNAME record) | your choice | Same as whichever host above. Makes it clearly Wenzel Robotics, with no personal username. |

All of these serve HTTPS, which is required for the service worker and install.

## Before publishing
- **Google Fonts:** the page loads Montserrat from Google Fonts, the same as the existing web game, so visitors' browsers contact Google. To avoid that, self-host Montserrat (SIL Open Font License; downloading it needs Liam's OK).
- **Debug flags:** `?autoplay=…`, `?fresh=1` and similar flags are harmless but public. They can be removed if wanted.
- **Service worker version:** bump `VERSION` in `web/sw.js` on every release so installed copies update.
- **What the site shows:** the Wenzel Robotics wordmark, a link to youtube.com/@wenzelrobotics, the "simplified illustration / not affiliated / Made with Claude Opus 5.5" note, and nothing about what Wenzel Robotics builds (checked with a grep of `web/`).

## Not possible without paying
- **iPhone App Store or TestFlight:** Apple Developer Program, US$99 a year. A PWA installs from Safari without it.
- **Google Play:** a one-time US$25 developer fee, plus a TWA wrapper. Not needed: Chrome on Android installs the PWA directly.

## Live

Chosen host: GitHub Pages (public repo `liamwenzel-boop/build-a-bot`). `.github/workflows/pages.yml` runs the engine tests and publishes `web/` on every push to `main` or `claude/build-a-bot-pages` (Claude only pushes `claude/` branches): https://liamwenzel-boop.github.io/build-a-bot/
