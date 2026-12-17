# Changelog

## 1.0.0 — Initial release

- Panel widget with popover, plus a desktop form with library totals.
  The panel icon is the froe mark.
- "Jump back in" recent games as clean text rows (last-played and
  playtime), launched through Steam silently — no Steam window popping
  open — so overlay and Proton settings still apply. Native, Flatpak,
  and Snap installs are handled.
- Download progress with sizes and percentage; paused downloads are
  labeled "Paused"; idle state can hide or show "All up to date".
- Optional friends list (online / in-game) using a free Steam API key,
  with a built-in key test.
- Panel badges for download percentage and friends online.
- Settings for recent-games count and sorting, refresh interval,
  Steam folder override, per-library inclusion, theme (follow Plasma /
  dark / light), accent color, system-matched or custom transparency
  with opacity, and badges. Settings help text uses full-strength theme
  text at reduced opacity for readability in both light and dark
  schemes.
- Automatic detection of Steam, including Flatpak installs and extra
  library folders.
