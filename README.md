# Steam Companion

<img src="docs/froe-logo-transparent.png" alt="froe" width="220">

A KDE Plasma widget for your Steam library, by froe.

Jump back into your recent games, watch downloads finish, and see which
friends are online — right from your panel or desktop. Linux PC only.

## Screenshots

| Panel | Popover |
| --- | --- |
| ![Panel icon with download badge](docs/screenshots/panel-icon.png) | ![Popover with recent games](docs/screenshots/popover.png) |

![Settings](docs/screenshots/settings-general-light.png)

## Features

- **Jump back in** — your recent games with last-played time and total
  playtime. One click on Play launches through Steam (silently, without
  popping its window open), so the overlay, Proton, and your per-game
  settings apply exactly as normal.
- **Downloads** — live progress for anything downloading, paused
  downloads labeled as paused, or an "All up to date" line when idle.
- **Friends** — who's online and who's in a game (optional, needs a free
  Steam API key).
- **Panel badges** — download percentage and friends-online count on the
  panel icon.
- **Desktop totals** — games installed, total size, and library count when
  the widget lives on the desktop.
- Follows your Plasma theme, accent color, and system transparency, with
  options to override each.

Steam is detected automatically, including Flatpak installs and extra
library folders on other drives. If Steam lives somewhere unusual, you
can point the widget at it under Configure → Library.

## Requirements

- KDE Plasma 6
- Python 3 (used to read your local Steam library files)
- Steam for Linux

## Install

```sh
kpackagetool6 -t Plasma/Applet -i steam-companion-1.0.0.plasmoid
```

Then right-click your panel or desktop → Add Widgets → Steam Companion.

Installing from this folder instead:

```sh
kpackagetool6 -t Plasma/Applet -i .
```

## Friends and the API key

Showing friends needs a free Steam Web API key from
<https://steamcommunity.com/dev/apikey>. Paste it under
Configure → Friends and use Test key to check it. The key is stored only
in the widget's settings on your PC and is only sent to Steam.

## Privacy

Everything except Friends works offline. The widget reads Steam's own
local files (library list, playtimes, download state) and never sends
them anywhere. Friends is off by default; when you turn it on, the widget
asks Steam's API for your friend list using your key.

## License

MIT. Made by froe, with Muse as a contributor.
