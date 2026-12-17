# Steam Companion

A KDE Plasma widget for your Steam library, by froe.

Jump back into your recent games, watch downloads finish, and see which
friends are online — right from your panel or desktop. Linux PC only.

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

Showing friends needs a free Steam Web API key. To get one:

1. Go to <https://steamcommunity.com/dev/apikey> and sign in with your
   Steam account.
2. In the **Domain Name** box, type `localhost` — that's the standard
   entry for personal use, and Steam doesn't check it.
3. Tick **"I agree to the Steam Web API Terms of Use"** and click
   **Register**. Steam may show a scary warning about API keys and ask
   you to confirm in the Steam Mobile app — that's normal and appears
   for everyone, because scammers abuse keys. You're creating this key
   yourself for your own widget, so it's fine to approve it.
4. Copy the key Steam shows you, paste it under Configure → Friends in
   the widget, and use **Test key** to check it.

Treat the key like a password: it's tied to your Steam account, so don't
share it. The widget stores it only in its own settings on your PC and
only ever sends it to Steam.

## Privacy

Everything except Friends works offline. The widget reads Steam's own
local files (library list, playtimes, download state) and never sends
them anywhere. Friends is off by default; when you turn it on, the widget
asks Steam's API for your friend list using your key.

## License

MIT. Made by froe, with Muse as a contributor.
