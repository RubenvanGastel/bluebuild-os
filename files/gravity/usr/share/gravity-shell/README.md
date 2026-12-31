# Gravity shell

A Quickshell desktop for niri inspired by Gravity Rush: floating wallpapers, notifications that
fall away and a lock screen, all coloured by an accent colour of your choice or by your
wallpaper.

Everything shares one Material 3 Expressive style: solid surfaces without borders, fully
rounded pills, the accent colour for whatever is focused or selected, tonal fills for the
rest, and bold [Google Sans Flex](https://fonts.google.com/specimen/Google+Sans+Flex) text.

- **Wallpaper**: your own image or video (mp4, webm, mkv, mov; muted and looping, decoded
  with VA-API), on every screen. Videos also play live in the picker; for colours and the
  lock screen a still frame is taken with ffmpeg. `Super+Y` (or `gravity-shell wallpaper`)
  opens the picker: the wallpaper zooms out into a preview and three wallpapers rise from the
  bottom and float there. Left/Right (or the mouse wheel) scrolls them, Enter
  applies, Esc closes. It lists only your wallpaper folder: `Wallpapers` inside your Pictures
  folder (whatever it is called in your language, e.g. `~/Afbeeldingen/Wallpapers`), or the
  folder set as `wallpaperDir`. The folder is created the first time the picker opens.
  Beside the preview you pick light or dark: by hand, by the wallpaper (the preview shows
  each one's as you browse) or by time of day. `gravity-shell wallpaper ~/pic.jpg` sets one
  directly.
- **Colours**: a Material You palette made by [matugen](https://github.com/InioX/matugen)
  from one accent colour (GNOME's nine accents, or any other), or picked from the
  wallpaper. The default is GNOME's blue, built in so it works without matugen. GNOME apps
  get the nearest of their accents to match. Switch in the settings or the picker, which also
  offer matugen's scheme variants (tonal, vibrant, expressive, ...).
- **Bar**: a solid Material 3 Expressive style bar along the top edge (or the bottom, left
  or right; along a side its contents stack) that curves into the screen with inverted
  corners, with status in tonal pills and the clock in an accent pill. Two other styles:
  **floating**, a fully rounded bar a little away from the edge with the panels as separate
  cards under it, and **frame**, a thin border around the rest of the screen whose inner
  corners are rounded, so windows sit in a rounded frame.
  The niri workspaces are numbered circles in it; switching stretches an accent pill from
  the old one to the new one. It also holds the window title, the tray, a visualiser beside the clock, a battery pill (on
  laptops), a status pill (network, Bluetooth and a volume icon) and a clock.
- **App launcher** (`Super+Space`, or its button in the bar): the bar grows into a card in
  the middle of the bar, or at its start or far end (Settings > Launcher; the button stays at
  the start of the bar, and Settings > Bar can hide it). With the frame bar style it can also
  come out of another screen edge, e.g. up from the bottom, where the search field sits
  against the edge and the best match just above it, with a search field and your apps, the ones you start most first. Search is
  forgiving, like GNOME's: an app is found by its name, what kind of app it is, its keywords
  and its id, in English and Dutch whatever language you use, so `files`, `bestanden`,
  `explore`, `explorer` and `nautilus` all find Files; letters in order (`ffx` for
  Firefox) and small typos (`nautlius`) work too. As you type, apps that
  stop matching fade out, new matches fade and rise in, and the rest slide to their new
  places. Up/Down or Tab pick one, Enter or a click starts it, Esc or a click outside
  closes. A badge at the end of a row shows where an app comes from: Flatpak (the Flathub
  logo), AppImage, or the system's own packages (the distribution's logo, e.g. Fedora's);
  Settings > Launcher > Package badges turns them off.
  How often you start each app is kept in `~/.local/state/gravity-shell/launcher.json`.
- **System monitor**: a pill in the bar with short bars for CPU and memory use. Click it
  (or `Super+M`) and the bar grows down into a panel with the last minute of CPU and memory
  use, every core, all temperature sensors and fans, memory and GPU use and the busiest
  processes.
- **Battery panel**: click the battery pill (laptops). The bar grows into a panel with the
  level, the power going in or out, energy left, battery health and charge cycles, the
  charge over the last 3, 6 or 12 hours (from UPower's history), the power mode and the battery's
  make and charging mode. Also `gravity-shell ipc call battery toggle`.
- **Media panel**: while a media player is around, a pill beside the clock shows a few bars
  of the music's spectrum (from cava). Click it (or `gravity-shell ipc call media toggle`)
  and the bar grows into a panel with the album art, title, artist and album, a large
  visualiser, a seek bar, shuffle, previous, play/pause, next and repeat, and with several
  players, which one to follow. The visualisers' frame rate is under Settings > Bar.
- **Quick panel**: click the status pill. The cog opens the settings, the power button beside it the session menu. Wi-Fi and Bluetooth tiles (the round icon
  switches them on or off, the rest of the tile unfolds the networks or devices to connect
  to, and asks for a Wi-Fi password in place), the audio output, volume and brightness
  sliders, Light/Dark and the power mode. The volume stops at 100% unless Settings > Media >
  Volume boost is on, which lets it (keys, slider and scroll wheel) go up to 150%.
- **Switching panels**: clicking another item in the bar while a panel is open doesn't close
  it first: the card glides and stretches into the next panel, whose contents fade in on the
  way. From closed, a panel grows out of its item in the bar, and closes back into it.
  It moves on Material 3 Expressive's springs, as [Mandara](https://github.com/linuxmobile/mandara)'s panels do. The app launcher, away from the rest, just opens and closes.
- **Light and dark**: the Light/Dark switch in the quick panel (or
  `gravity-shell ipc call appearance toggle`) turns the shell, niri's borders and every app
  light or dark. It sets GNOME's `color-scheme`, which GNOME (libadwaita) apps and, through
  the desktop portal, browsers and Flatpaks follow, and switches GTK 3 apps between
  `adw-gtk3` and `adw-gtk3-dark`. The shell's colours switch to their light variant.
  Changing the setting elsewhere (e.g. with gsettings) is picked up too. In the settings it can
  also go automatic: by the **wallpaper** (light when its average brightness is above 35%,
  measured with ffmpeg) or by **time of day**: light between sunrise and sunset where you
  live (worked out on the machine; the place is looked up once with Open-Meteo's place
  search). The quick panel's Light/Dark buttons grey out then; clicking one goes back to
  choosing by hand.
- **Displays**: Settings > Displays. With another monitor connected: extend the desktop,
  mirror the built-in display on it (wl-mirror, fullscreen there), or use only the built-in
  display or only the others; remembered per set of monitors connected together, and a set
  never seen before extends, every monitor in its preferred mode, to the right. Drag the
  monitors into place in the arrangement picker. Per monitor (following it from port to
  port): resolution and refresh rate, scale, variable refresh rate (always or on demand)
  and custom modes: a size and refresh rate with niri's CVT timings or GTF ones for CRTs,
  or a modeline of your own, shown with the horizontal frequency it needs before it is
  tried. Changes to modes, scale and how monitors are used go back after 15 s unless kept,
  from a prompt on every screen (or `gravity-shell ipc call displays keep`/`revert`;
  `displays mode extend|mirror|internal|external` switches from a keybind). It all goes into
  niri's config as output sections. niri has no HDR yet.
- **Blur**: Settings > Apps > Blur turns the bar, panels, notifications and cards
  see-through, with niri 26.04's blur behind them (each window tells niri exactly where,
  so the inverted corners blur too). Ghostty (`background-opacity` and `background-blur`
  in its theme), Zen (`zen.widget.linux.transparency` and a see-through `gravity.css`) and,
  with their colours on, GTK apps (see-through window, header bar, sidebar and content
  colours) and Vesktop (Vencord's transparent window, set once Vesktop has quit) go along, and niri blurs behind every window. By default niri's xray blur is
  used: only the wallpaper, blurred once and shared, so it costs little. *Blur windows
  too* blurs whatever is behind instead, other windows included, which niri redraws
  whenever that changes. *Blur strength* sets niri's `blur { offset }` for both. Off
  returns everything to solid.
- **Settings** (`Super+Comma`, or the cog in the quick panel): the screen dims and a card
  springs up with a sidebar of pages. *Appearance*: light or dark, built-in or wallpaper
  colours and the scheme, the wallpaper and its folder. *Apps*: blur, and which toolkits and
  apps take the shell's colours. *Bar*: which edge it
  runs along, its style and what it shows. *Launcher*: where the app launcher opens and its
  package badges. *Media*: the visualiser in the bar, the
  visualisers' style (bars, a wave or dots) and frame rate. *Displays*: see above. *Wi-Fi*: on or off, the network you're on with its addresses,
  every network in range (join, with the password asked in place, or forget) and hidden
  networks. *Bluetooth*: on or off, visible to other devices, your devices (connect, rename,
  trust, forget) and devices nearby to pair. *General*: the language, idle lock time, 24-hour
  time and the date. Changes apply at once. Ctrl+Tab goes through the pages, Esc closes.
- **Session menu** (`Super+Shift+Q`, or the power button in the quick panel): the screen dims and a card springs up with Lock,
  Suspend (locks first), Log out, Reboot, BIOS (reboot into the firmware setup; only when the
  machine supports it) and Power off. Left/Right or Tab picks one, Enter or a click runs it,
  Esc or a click outside closes. The number keys 1-6 run one after a three-second countdown
  (Enter skips it, Esc or any other key cancels), so a mispress can be undone.
- **Keybind cheatsheet** (`Super+F1`): the screen dims and a card springs up with all niri
  keybinds at once, grouped into blocks spread over even columns. The groups are the
  comments in the `binds` block of your niri config (a comment after a blank line starts
  one) and each bind shows its `hotkey-overlay-title`, or else its action. Esc or a click
  outside closes.
- **Notifications**: the bar grows into a surface at its far end, flowing into the screen
  edge as the quick panel does, and each notification slides in from the edge, newest
  against the bar, with the first action as an accent pill and the others tonal. The surface
  stretches as more arrive and closes up as they slide back into the edge when they expire
  or are dismissed; while the quick panel is open there, they tuck into the bar.
  The shell's own short popups show there too, against the bar: changing the power mode
  with `Super+P` (or `powerprofilesctl`) pops up the new mode, and pressing it again updates
  that popup. These are not notifications: they don't go through the notification server
  and are never kept.
- **Lock screen** (`Super+Alt+L`, after 10 idle minutes, and before every suspend): your wallpaper blurs in behind a
  bold clock, the date in a tonal pill and a password pill.
- **Password prompt for apps** (polkit): when an app or `pkexec` needs an administrator
  password, a card springs up with the same password pill, the request's message and a
  Cancel/Authenticate button group.

## Settings

Optional `~/.config/gravity-shell/config.json` (live-reloaded). The settings card and the
picker write it, storing only settings that differ from the defaults:

```json
{
  "wallpaper": "/path/to/image.jpg",
  "wallpaperDir": "~/Somewhere/Else",
  "colors": "wallpaper",
  "accent": "#3584e4",
  "colorScheme": "scheme-tonal-spot",
  "appearanceMode": "manual",
  "locationName": "Eindhoven, North Brabant, Netherlands",
  "latitude": 51.44,
  "longitude": 5.48,
  "idleLockMinutes": 10,
  "use24h": true,
  "language": "",
  "showDate": true,
  "barPosition": "top",
  "barStyle": "edge",
  "barLauncher": true,
  "launcherPosition": "center",
  "launcherEdge": "",
  "launcherBadges": true,
  "barWorkspaces": true,
  "barTitle": true,
  "barClock": true,
  "barStats": true,
  "barTray": true,
  "barBattery": true,
  "barStatus": true
}
```

`"colors"` is `"default"`, `"accent"` (made from `"accent"`, a `#rrggbb` colour) or
`"wallpaper"`; `"appearanceMode"` is `"manual"`, `"wallpaper"` or `"sun"`; `"barPosition"` is `"top"`, `"bottom"`, `"left"`
or `"right"`; `"barStyle"` is `"edge"`, `"floating"` or `"frame"`; `"launcherPosition"` is `"left"`, `"center"` or `"right"`; `"launcherEdge"` (frame style only) is `""` (the bar's) or `"top"`, `"bottom"`, `"left"` or `"right"`; `"language"` is `""` (the system's) or a
language code such as `"nl"`. Generated colours are cached in
`~/.cache/gravity-shell/colors.json`. matugen can't read `.jxl` images, so with those the
default colours are used. From a terminal:

```sh
gravity-shell ipc call theme set wallpaper     # or: accent, default
gravity-shell ipc call theme accent "#e62d42"  # switches to accent colours
gravity-shell ipc call theme scheme vibrant
```

## Languages

The shell is in English and Dutch. It follows the system language (`LANGUAGE`, `LC_ALL`,
`LC_MESSAGES`, `LANG`) unless *Settings > General > Language* picks one; dates and times
follow it too. Text is written in English as `I18n.tr("Charging")` (`services/I18n.qml`),
and `i18n/<code>.json` maps each English text to its translation, with `%1`, `%2`, ... for
values and `I18n.trn()` for singular and plural. Missing text stays English.

To add a language: list it in `I18n.languages`, then `i18n/check.py <code> --add` creates
the file with every text to fill in. `i18n/check.py nl` lists what is missing or unused.

## Changing the shell itself

`cp -r /usr/share/gravity-shell ~/.config/quickshell/gravity`, then edit. `gravity-shell`
prefers that copy, and Quickshell reloads it live as you save.

Keybinds use the IPC targets `volume` (increase, decrease, muteOutput, muteInput),
`powerProfile` (cycle), `launcher` (toggle, close), `wallpaper` (toggle, set), `theme`, `appearance` (toggle, set
`light|dark`, auto `wallpaper|sun|manual`), `settings` (toggle, open `appearance|apps|bar|launcher|media|displays|wifi|bluetooth|general`), `lock`, `keybinds` (toggle), `session`
(toggle, run `lock|suspend|logout|reboot|firmware|poweroff`) and `polkit` (cancel).

Useful commands: `gravity-shell lock`, `gravity-shell wallpaper [image]`, `gravity-shell ipc show`, `gravity-shell log`.
