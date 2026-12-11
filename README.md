# bluebuild-os

[![bluebuild](https://github.com/RubenvanGastel/bluebuild-os/actions/workflows/build.yml/badge.svg)](https://github.com/RubenvanGastel/bluebuild-os/actions/workflows/build.yml)

My personal Fedora Atomic desktops: GNOME, niri with my Gravity shell, niri with Dux Shell, or Hyprland with the Caelestia shell, built with [BlueBuild](https://blue-build.org) on top of [Universal Blue](https://universal-blue.org). The images are rebuilt every day at 06:00 UTC.

| Image | For | Base |
| --- | --- | --- |
| `ghcr.io/rubenvangastel/gnome` | GNOME, Intel / AMD graphics | `silverblue-main` |
| `ghcr.io/rubenvangastel/gnome-nvidia` | GNOME, NVIDIA graphics | `silverblue-main` + NVIDIA open driver |
| `ghcr.io/rubenvangastel/gravity` | niri + Gravity shell, Intel / AMD graphics | `base-main` |
| `ghcr.io/rubenvangastel/gravity-nvidia` | niri + Gravity shell, NVIDIA graphics | `base-main` + NVIDIA open driver |
| `ghcr.io/rubenvangastel/niri` | niri + Dux Shell, Intel / AMD graphics | `base-main` |
| `ghcr.io/rubenvangastel/niri-nvidia` | niri + Dux Shell, NVIDIA graphics | `base-main` + NVIDIA open driver |
| `ghcr.io/rubenvangastel/hyprland` | Hyprland + Caelestia shell, Intel / AMD graphics | `base-main` |
| `ghcr.io/rubenvangastel/hyprland-nvidia` | Hyprland + Caelestia shell, NVIDIA graphics | `base-main` + NVIDIA open driver |
| `ghcr.io/rubenvangastel/kde-retro` | KDE Plasma for CRTs (15 kHz / interlaced), Intel / AMD graphics | `kinoite-main` + 15 kHz kernel |
| `ghcr.io/rubenvangastel/kde-retro-nvidia` | KDE Plasma for CRTs, AMD + NVIDIA graphics (hybrid laptops) | `kinoite-main` + 15 kHz kernel + NVIDIA open driver |

The gravity, niri and hyprland images have no GNOME. Each recipe is put together from module lists in [`recipes/`](recipes/):

| Module list | Used by |
| --- | --- |
| [`shared-modules.yml`](recipes/shared-modules.yml) | all images: terminal, zsh, flatpaks, Plymouth |
| [`gnome-modules.yml`](recipes/gnome-modules.yml) | gnome, gnome-nvidia |
| [`niri-base-modules.yml`](recipes/niri-base-modules.yml) | gravity and niri images: niri, the greetd login screen, desktop basics |
| [`gravity-modules.yml`](recipes/gravity-modules.yml) | gravity, gravity-nvidia |
| [`dux-modules.yml`](recipes/dux-modules.yml) | niri, niri-nvidia |
| [`hyprland-modules.yml`](recipes/hyprland-modules.yml) | hyprland, hyprland-nvidia: Hyprland, Caelestia, the greetd login screen, desktop basics |
| [`kde-retro-modules.yml`](recipes/kde-retro-modules.yml) | kde-retro, kde-retro-nvidia: kwin-modeline, CRT ujust recipes, RetroArch |

## What's inside

### Desktops

- **GNOME** with the [MoreWaita](https://github.com/somepaulo/MoreWaita) icon theme and the [Hot Edge](https://extensions.gnome.org/extension/4222/hot-edge/), [AppIndicator](https://extensions.gnome.org/extension/615/appindicator-support/) and [Alphabetical App Grid](https://extensions.gnome.org/extension/4269/alphabetical-app-grid/) extensions turned on.
- **Gravity shell** (gravity images): [niri](https://github.com/niri-wm/niri), a scrollable-tiling Wayland compositor, with my own [Quickshell](https://quickshell.org) desktop inspired by Gravity Rush: an animated wallpaper, a bar, notifications and a lock screen ([details](files/gravity/usr/share/gravity-shell/README.md)). The shell has its own app launcher (`Super+Space`). Coming from the niri image? Run `ujust gravity-niri-config` to move the Dux `~/.config/niri` aside (keeping a backup) so niri uses the Gravity config in `/etc/niri`.
- **Dux Shell** (niri images), formerly [DankMaterialShell](https://duxlabs.dev): niri with the Dux Shell bar, launcher (Mod+Space), notifications, lock screen and settings (Mod+Comma). On your first login `/etc/niri` is copied to `~/.config/niri`, because Dux Shell keeps its colours and keybinds in `~/.config/niri/dms/`. Run `ujust dux-greeter-sync` once to give the login screen your theme and wallpaper. Already have your own `~/.config/niri`, e.g. from the gravity image? `ujust dux-niri-config` swaps it for the Dux one (keeping a backup).
- **Caelestia shell** (hyprland images): [Hyprland](https://hypr.land) with the [Caelestia](https://github.com/caelestia-dots/shell) bar, launcher (Mod+Space), dashboard, notifications, lock screen and settings (Mod+Comma). Hyprland is set up to work like niri on the gravity images: windows open in columns on a strip that scrolls sideways (Hyprland's scrolling layout), and the keybinds do the same things, Mod+F1 lists them. A few niri actions have no Hyprland counterpart and are close stand-ins: Mod+Tab fits every column on screen instead of opening an overview, and Mod+W makes a tab group. The config is [`/etc/xdg/hypr/hyprland.lua`](files/hyprland/etc/xdg/hypr/hyprland.lua); `ujust hyprland-user-config` makes `~/.config/hypr/hyprland.lua`, which loads it and then your own settings. The focus ring takes its colour from Caelestia's wallpaper colours.
- The gravity, niri and hyprland images log in with **Dux Greeter** (greetd).
- A **Miku Plymouth** boot animation.

### Apps

| | RPM (part of the image) | Flatpak (installed on first boot) |
| --- | --- | --- |
| Browser & chat | | Zen Browser, Vesktop |
| Gaming | | Steam |
| System | | Resources, Flatseal, Gear Lever, DistroShelf, Pods, Bazaar, Refine (GNOME) |
| Terminal | Ghostty, zsh, eza, fastfetch | |

Dev tools are installed per user, so they update themselves without an image rebuild:

- `ujust install-claude-code`: Claude Code in `~/.local/bin` (auto-updates)
- `ujust install-antigravity`: Antigravity IDE in `~/.local/opt` (run again to update)
- `ujust install-jetbrains-toolbox`: JetBrains Toolbox in `~/.local/opt`, which installs and updates the IDEs (and itself)

Resources replaces the System Monitor, htop and nvtop that come with the base images.

### CRTs: the kde-retro images

KDE Plasma (from Universal Blue's Kinoite) on Fedora's own kernel with the [15 kHz patches](https://github.com/Redemp/linux_kernel_15khz). The stock `amdgpu` driver refuses interlaced modes on DCN display engines; the patches allow them (DCN 1 to 4, which includes the Radeon 780M's DCN 3.1.4) and fix the PLL for low pixel clocks, so a CRT TV or arcade monitor gets real 240p, 480i and 576i.

- **The kernel** is built by the [`build-kernel-15khz`](.github/workflows/build-kernel-15khz.yml) workflow (about an hour) whenever `kinoite-main` gets a new kernel, and published as `ghcr.io/rubenvangastel/kernel-15khz`. Run it once by hand before the first `kde-retro` build. When Fedora moves to a kernel the patches don't cover yet, the workflow fails and the image keeps the last kernel it built.
- **NVIDIA** (`kde-retro-nvidia`): the NVIDIA open driver from negativo17, as on Universal Blue's NVIDIA images, but with the kernel modules built by the same workflow for the 15 kHz kernel (the prebuilt ones are for Fedora's kernel). They're rebuilt on every run, so they match the driver negativo17 has when the image is built. RTX 20xx / GTX 16xx and newer. The CRT must be on a port the AMD GPU drives: on hybrid laptops HDMI is often wired to NVIDIA, which gets no 15 kHz modes. To see which GPU drives which port, plug the adapter in and run `for c in /sys/class/drm/card*-*; do echo "$(basename $c) $(cat $c/status) $(basename $(readlink $c/device/driver))"; done`.
- **Secure Boot:** the kernel isn't signed by Fedora. Either turn Secure Boot off, or add your own key as the `KERNEL_SB_KEY` and `KERNEL_SB_CERT` repository secrets (PEM, e.g. `openssl req -new -x509 -newkey rsa:2048 -nodes -days 3650 -subj "/CN=kernel-15khz/" -keyout MOK.key -out MOK.crt`) and run `ujust enroll-15khz-kernel-key` once. The same key signs the NVIDIA modules.
- **Modelines:** System Settings can only make CVT modes, but Plasma 6.8's `kscreenctl` takes full timings, interlace included, and KWin saves them itself. `kwin-modeline` wraps it, with the 15 kHz patch's modes as presets:
  ```bash
  kscreenctl list-outputs               # connector names, e.g. DP-1
  kwin-modeline presets                 # 240p, 480i, 576i, ...
  kwin-modeline set DP-1 720x480i       # add the mode and switch to it
  kwin-modeline add DP-1 'Modeline "2560x240" 51.84 2560 2688 2944 3312 240 243 246 261 -hsync -vsync'
  kwin-modeline list DP-1
  kwin-modeline remove DP-1 0
  ```
  Then pick added modes in System Settings > Display & Monitor. `kscreenctl` doesn't revert a mode the display can't show: switch back with `kscreenctl DP-1 set-mode 1920x1080` (or a number from `kscreenctl DP-1 list-modes`). Don't edit `~/.config/kwinoutputconfig.json` by hand: KWin drops interlaced modes added there at login.
- **Hardware:** the 780M has no analog output. Use a DisplayPort/USB-C to VGA adapter that passes low pixel clocks (adapters based on the Realtek RTD2166/RTD2168 are the usual choice); HDMI adapters usually stop at 25 MHz, which rules out plain 240p/480i. Many USB-C and DP adapters are really DP-to-HDMI plus HDMI-to-VGA inside, and those mangle or refuse interlaced modes. To see which chip yours has, run `sudo dd if=/dev/drm_dp_auxN bs=1 skip=$((0x500)) count=12 status=none | xxd` for each `N` in `/sys/class/drm_dp_aux_dev`: `00 e0 4c` followed by `2166` or `2168` is the Realtek chip you want; `00 1c f8` is Parade (the PS186, for example, is a DP-to-HDMI chip). Without an EDID from the DAC, turn the connector on at boot with `ujust crt-connector DP-1` (or `ujust crt-connector DP-1 720x480i` to boot straight into a 15 kHz mode).
- Modules built for the stock kernel (`kmod-*`) are left out of this image, and RetroArch is installed as a Flatpak.

### Defaults

- The Compose key is **Right Alt**. For example, press Right Alt, then `'` and `e` to type é. On gravity and niri it is set once on first boot in the system keyboard settings (`localectl`), so the layout you picked in the installer stays. Hyprland reads the layout from those settings too, and uses Compose on Right Alt unless you set XKB options there.
- **Ghostty** uses the [cursor warp and ripple shaders](https://github.com/sahaj-b/ghostty-cursor-shaders). Your `~/.config/ghostty/config.ghostty` includes `/etc/ghostty/config`: new users get it from `/etc/skel`, and a user service puts it in place once, at the first login with the image, when the file is missing or holds only comments (the template Ghostty writes itself). A config with settings of your own is left alone; add `config-file = /etc/ghostty/config` to it to keep the defaults.
- **zsh** is everyone's login shell, set up like fish: suggestions from your history (Right arrow accepts), syntax highlighting, a Tab completion menu, history shared between terminals and a prompt with the folder and git branch. Every new user gets it. The defaults are in `/etc/zshrc.d`, and your own `~/.zshrc` overrides them.
- `ls`, `ll`, `la` and `lt` run **eza** with icons, using Nerd Font symbols.
- Each user can change any of these. The defaults live in [`files/gschema-overrides/`](files/gschema-overrides/).

## Installing

### From the ISO (Flatpaks included)

Run **Actions → build-iso → Run workflow** and pick an image. When it's done, download the ISO from the run's artifacts (kept for 14 days), write it to a USB stick and boot it. The live session opens the installer, which installs the signed image and copies the Flatpaks from the USB stick, so your apps are there on first boot. The image itself is downloaded during the install, so you need internet.

### By rebasing an existing install

Here the Flatpaks are downloaded on first boot, which takes a few minutes. If that fails (no network, laptop suspended), it's retried every few minutes.

Start from any Fedora Atomic install, for example Fedora Silverblue, and rebase twice:

```bash
IMAGE=gnome             # or gnome-nvidia, gravity, gravity-nvidia, niri, niri-nvidia, hyprland, hyprland-nvidia, kde-retro, kde-retro-nvidia

# 1. Unsigned first, to get the signing policy
rpm-ostree rebase ostree-unverified-registry:ghcr.io/rubenvangastel/$IMAGE:latest
systemctl reboot

# 2. Then switch to the signed image
rpm-ostree rebase ostree-image-signed:docker://ghcr.io/rubenvangastel/$IMAGE:latest
systemctl reboot
```

Switching between these images takes both steps as well: the signing policy is set up per image name. The old `gnome-os` / `gnome-os-nvidia` images no longer get updates; their GNOME is now `gnome`, their niri session `gravity`.

> [!NOTE]
> **NVIDIA with Secure Boot:** enroll the Universal Blue key once with `ujust enroll-secure-boot-key`. The password is `universalblue`.

## Repository layout

```text
recipes/
  recipe-*.yml          one recipe per image
  *-modules.yml         module lists the recipes are put together from (see above)
files/
  gschema-overrides/    default GNOME settings
  scripts/              build scripts (Plymouth theme, zsh, greetd, Dux, Gravity and Hyprland setup)
  shared/               copied into every image root (/)
  niri-base/            copied into the gravity and niri images (greetd config)
  gravity/              copied into the gravity images (Gravity shell, its niri config, ujust recipes)
  dux/                  copied into the niri images (Dux Shell niri config, ujust recipes)
  hyprland/             copied into the hyprland images (Hyprland config, greetd config, Caelestia defaults, ujust recipes)
  kde-retro/            copied into the kde-retro image (kwin-modeline, ujust recipes)
kernel-15khz/           build and install scripts for the 15 kHz kernel (build-kernel-15khz workflow)
iso/                    live installer image for the build-iso workflow (Flatpaks on the ISO)
```

<details>
<summary><strong>Setting up a fork from scratch</strong></summary>

1. Push the repository to a **public** GitHub repo.
2. Generate a signing key pair. Press Enter twice for an empty password.
   ```bash
   nix shell nixpkgs#cosign -c cosign generate-key-pair
   # without Nix:
   # podman run --rm -it -v "$PWD:/w:Z" -w /w ghcr.io/sigstore/cosign/cosign generate-key-pair
   ```
3. Add the contents of `cosign.key` as a repository secret named `SIGNING_SECRET` (Settings → Secrets and variables → Actions). **Never commit `cosign.key`.**
4. Commit `cosign.pub`, push, and wait for the Actions build to finish.
5. In GitHub → Packages, make all eight packages **public**.

</details>
