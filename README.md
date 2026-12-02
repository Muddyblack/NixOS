<h1 align="center">
   <img src="docs/readme/nix_icon_animated.svg" width="100px" alt="NixOS Logo" />
   <br>
      <img src="https://readme-typing-svg.demolab.com?font=JetBrains+Mono&weight=600&size=18&pause=3000&color=A855F7&center=true&vCenter=true&width=500&lines=muddyblack%27s+NixOS+configuration;Hyprland+%2B+KDE+%2B+COSMIC+%2B+GNOME;Btrfs+%2B+LUKS+%2B+Impermanence;Flakes+%2B+Home+Manager+%2B+Disko;Zsh+%2B+Starship" alt="Muddyblack's NixOS configuration features: Hyprland, KDE Plasma 6, COSMIC, GNOME, Btrfs, LUKS, Impermanence, Flakes, Home Manager, Disko, Zsh, and Starship" />
   <br>
      <img src="docs/readme/gradient.svg" width="100%" alt="Decorative gradient separator" /><br>
   <div align="center">



   <div align="center">
      <p></p>
      <div align="center">
         <a href="https://muddyblack.github.io/NixOS/">
            <img src="https://img.shields.io/badge/Showcase-Demo-6366f1?style=for-the-badge&logo=github&logoColor=white&labelColor=0d0d0d" alt="Live Showcase">
         </a>
         <a href="https://github.com/muddyblack/NixOS/stargazers">
            <img src="https://img.shields.io/github/stars/muddyblack/NixOS?style=for-the-badge&logo=starship&color=7c3aed&logoColor=white&labelColor=0d0d0d" alt="GitHub Stars">
         </a>
         <a href="https://github.com/muddyblack/NixOS/forks">
            <img src="https://img.shields.io/github/forks/muddyblack/NixOS?style=for-the-badge&logo=git&color=a855f7&logoColor=white&labelColor=0d0d0d" alt="GitHub Forks">
         </a>
         <a href="https://nixos.org">
            <img src="https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2FMuddyblack%2FNixOS%2Fmaster%2Fflake.lock&query=%24.nodes.nixpkgs_2.original.ref&style=for-the-badge&logo=nixos&label=NixOS&color=38bdf8&logoColor=white&labelColor=0d0d0d" alt="NixOS Version">
         </a>
         <a href="https://github.com/muddyblack/NixOS/blob/master/LICENSE">
            <img src="https://img.shields.io/github/license/muddyblack/NixOS?style=for-the-badge&color=ec4899&logoColor=white&labelColor=0d0d0d" alt="MIT License"/>
         </a>
      </div>
      <br>
   </div>
</h1>

## A Note From Me

As previous dual-boot cachyos user I wanted to switch to fully use linux in my daily life. Someone mentioned he started newly using nixos and well here we are. This rice is now built over a period of 5 months until I said it is good and bug free to use.

In the first few weeks, I managed to like break the system three times a day and I was told nixos is not breakable ...  only via live usb the pc was fixable as I edited the hardware-configuration.nix file lol stupid beginner mistake right? And the refind/grub customization caused that too but totally worth it.

> [!TIP]
> **Live Showcase:** View the interactive web showcase of this configuration at [muddyblack.github.io/NixOS](https://muddyblack.github.io/NixOS/).




---

## Screenshots

**KDE**
<img src="docs/readme/kde-desktop.png" width="100%" alt="KDE Plasma 6 Desktop Screenshot" />

**Hyprland**
<img src="docs/readme/hyprland-desktop.png" width="100%" alt="Hyprland Desktop Screenshot" />

**COSMIC**
<img src="docs/readme/cosmic-desktop.png" width="100%" alt="COSMIC Desktop Screenshot" />

**GNOME**
<img src="docs/readme/gnome-desktop.png" width="100%" alt="GNOME Desktop Screenshot" />

<details>
<summary><b>Widgets</b></summary>
<br>

**Glassy System Monitor**
<img src="docs/readme/glassy_dashboard.png" width="100%" alt="Glassy System Monitor dashboard" />

**Nixdatifier**
<p align="center">
  <img src="docs/readme/nixdatifier_panel.svg" alt="Nixdatifier panel" width="210" valign="middle"/>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="docs/readme/nixdatifier_timeline.svg" alt="Nixdatifier generations timeline" width="440" valign="middle"/>
</p>

**Plasma Audio Visualizer**
<img src="docs/readme/audio_visualizer.svg" width="100%" alt="Plasma Audio Visualizer" />

**AI API Usage**
<p align="center">
  <img src="docs/readme/ai_usage_panel.svg" alt="AI Usage panel" width="124" valign="middle"/>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="docs/readme/ai_usage.svg" alt="AI Usage popup" width="400" valign="middle"/>
</p>
<p align="center">
  <img src="docs/readme/ai_usage_chart.svg" alt="AI Usage history chart" width="400" />
</p>

**GitPulse**
<p align="center">
  <img src="docs/readme/gitpulse_panel.svg" alt="GitPulse panel" width="132" valign="middle"/>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="docs/readme/gitpulse_inbox.svg" alt="GitPulse inbox" width="440" valign="middle"/>
</p>

**Tagesschau**
<p align="center">
  <img src="docs/readme/tagesschau_panel.svg" alt="Tagesschau panel" width="128" valign="middle"/>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="docs/readme/tagesschau.svg" alt="Tagesschau widget" width="360" valign="middle"/>
</p>

**Advanced Weather**
<img src="docs/readme/weather_widget.png" width="100%" alt="Advanced Weather Widget" />

**Battery & Power Consumption Graph**
<img src="docs/readme/battery_widget.png" width="100%" alt="Battery Widget Screenshot" />

</details>


---

## Boot Animations

> Generate GIFs from the MP4s: `for f in assets/plymouth/*/; do name=$(basename $f); ffmpeg -i "$f$name.mp4" -vf "fps=15,scale=400:-1" "$f$name.gif"; done`

<div align="center">
<table>
<tr>
<td align="center" width="25%"><b>dotted</b><br><img src="assets/plymouth/dotted/dotted.gif" width="100%" alt="Dotted Plymouth Boot Animation"></td>
<td align="center" width="25%"><b>flower</b><br><img src="assets/plymouth/flower/flower.gif" width="100%" alt="Flower Plymouth Boot Animation"></td>
<td align="center" width="25%"><b>icy</b><br><img src="assets/plymouth/icy/icy.gif" width="100%" alt="Icy Plymouth Boot Animation"></td>
<td align="center" width="25%"><b>matrix</b><br><img src="assets/plymouth/matrix/matrix.gif" width="100%" alt="Matrix Plymouth Boot Animation"></td>
</tr>
</table>
</div>

---

## Bootloaders

**GRUB2**
<img src="docs/readme/grub.png" width="100%" alt="Custom GRUB2 Bootloader Theme" />

<br>

**rEFInd**
<img src="docs/readme/refind.png" width="100%" alt="Custom rEFInd Bootloader Theme" />

---

<div align="center">

| | |
|:--|:--|
| **OS** | NixOS 26.05 |
| **Kernel** | Linux Zen (nixpkgs) |
| **WM** | Hyprland · KDE Plasma 6 · COSMIC · GNOME (independently toggleable, any combo) |
| **Shell** | Zsh · Starship |
| **Terminal** | Ghostty |
| **Bar** | Caelestia Shell |
| **Widgets** | Glassy System Monitor · AI Usage · Nixdatifier · GitPulse · Tagesschau · Plasma Audio Visualizer · Advanced Weather · Powerchart |
| **Browser** | Zen Browser |
| **Editor** | Neovim (LazyVim) · Antigravity · Zed |
| **File Manager** | Yazi · Dolphin |
| **Theme** | Sweet Dark · Kvantum |
| **Icons** | Papirus-Dark · Slot-Dark · Vivid-Dark |
| **Cursor** | Sweet Cursors |
| **Login** | SDDM · Sonomatic |
| **Boot** | Plymouth · custom MP4 themes |
| **Disk** | Btrfs · LUKS · Impermanence |

</div>

---

## Structure

```
NixOS/
├── flake.nix
├── deploy.sh                    # Install & rebuild helper
├── docs/                        # Showcase site + live USB recovery runbook
├── hosts/
│   ├── common.nix               # Shared system config
│   ├── disko-config.nix         # Disk layout (LUKS + Btrfs)
│   ├── muddyblack/              # Full desktop
│   └── muddyblack-lite/         # Lightweight (VM / testing)
├── modules/
│   ├── nixos/                   # System-level modules & features
│   └── home-manager/            # User environment
├── pkgs/                        # Custom packages & overlays
├── assets/                      # Wallpapers, sounds, themes, icons
└── dev-shells/                  # Language dev environment templates
```

Locked out of the system? See [`docs/RECOVERY.md`](docs/RECOVERY.md).


---

## Install

> No `hardware-configuration.nix` in this repo — disks are partitioned at install time via Disko. You can install on a running system or from the [NixOS minimal ISO](https://nixos.org/download).

**Disk layout** — the disko config works on any drive. `deploy.sh` will prompt you for your disk device (e.g. `/dev/sda`, `/dev/nvme0n1`) or you can pass `--device` to skip the prompt. Partition sizes for dual-boot (`--win-size`, `--shared-size`) are also configurable — see `bash deploy.sh help` for all flags.

<details>
<summary>Try in a VM first (from any machine with Nix)</summary>

```bash
nix build .#nixosConfigurations.muddyblack-lite.config.system.build.vm
./result/bin/run-muddyblack-lite-vm
```

</details>

<details>
<summary>Fresh install from a live ISO</summary>

```bash
sudo su
git clone https://github.com/Muddyblack/NixOS /mnt/NixOS
cd /mnt/NixOS
bash deploy.sh fresh                          # prompts for disk device
# or: bash deploy.sh fresh --device /dev/nvme0n1 --no-dual-boot
```

</details>

<details>
<summary>Remote install via nixos-anywhere</summary>

```bash
git clone https://github.com/Muddyblack/NixOS
cd NixOS
bash deploy.sh fresh --remote root@<ip> --device /dev/sda
```

</details>

**Day-to-day rebuild:**
```bash
upnix
```

**Pick your sessions:** `deploy.sh fresh`/`install` asks which desktop sessions to enable
(Hyprland, KDE Plasma 6, COSMIC, GNOME — any combination) as part of the interactive setup, or
skip the prompt with `--desktops hyprland,plasma,cosmic` (comma-separated, no spaces). The answer
is written to `hosts/deploy-config.nix` — nothing is hardcoded per-fork, and nobody has to edit
Nix to leave GNOME off or run KDE-only.

```bash
bash deploy.sh fresh --desktops hyprland,cosmic   # e.g. skip KDE and GNOME entirely
```

To change your mind later, edit `features.desktops.<name>.enable` in `hosts/deploy-config.nix`
directly and rebuild — no need to re-run the installer. Each flag independently enables/disables
both the system session and its matching home-manager config (shortcuts, wallpaper, theme,
touchpad) — defaults live in [`modules/nixos/features/desktops.nix`](modules/nixos/features/desktops.nix)
(Hyprland/Plasma/COSMIC on, GNOME off) for anyone who calls `nixos-rebuild` directly instead of
through `deploy.sh`.

**Pick your keyboard layout:** `deploy.sh fresh`/`install` asks for it too — a short list
(de, us, gb, fr, es, it, ch) plus an *other* entry that takes any xkb layout name — or skip the
prompt with `--keyboard us`. Like the desktop flags it lands in `hosts/deploy-config.nix`
(`keyboardLayout = "…";`, default German), and from there one value feeds the console keymap,
xkb/greeter, Hyprland's `kb_layout` and Plasma's `kxkbrc`. Change it
later by editing that line and rebuilding — nothing else needs touching.

```bash
bash deploy.sh fresh --keyboard us --desktops hyprland,plasma
```

Two caveats when you move off German. `console.keyMap` reuses the same string, so a layout whose
console keymap is spelled differently (xkb `gb` → console `uk`) needs `console.keyMap` set
explicitly in `hosts/common.nix` — the installer prints a note for that case. And the
`Meta+Shift+<digit>` window-move shortcuts have to be written as the character the layout
actually produces, so add your row to `shiftedNumberRows` in
[`modules/home-manager/plasma-settings.nix`](modules/home-manager/plasma-settings.nix); unlisted
layouts fall back to the US row.

---

## Shell & Tools

Powered by **Zsh** + **Starship**, with modern CLI replacements throughout:

| Tool | Replaces | Notes |
|:--|:--|:--|
| `zoxide` | `cd` | Frecency-based directory jumping |
| `eza` | `ls` | Icons, git info; auto-runs on `cd` |
| `yazi` | file manager | Terminal file browser |
| `fzf` + `fzf-tab` | tab completion | Fuzzy completions + history search |
| `ripgrep` | `grep` | Aliased as `grep` |
| `fd` | `find` | Aliased as `find` |
| `btop` | `top` | Aliased as `top` |
| `gping` | `ping` | Graphical, aliased as `ping` |
| `xh` | `curl` | Aliased as `curl` |

The prompt is configured in `modules/home-manager/starship.toml` (rebuild to apply).

---

## Usage

**Development environments & offline work:**

direnv uses nix-direnv's [manual reload mode](https://github.com/nix-community/nix-direnv#manual-reload-of-the-nix-environment).
Entering a project reuses its cached environment, even after `flake.nix` or
`flake.lock` changes. A warning tells you when the cache is stale. Downloads and
environment rebuilds wait until you explicitly run `nix-direnv-reload`.

```bash
devnew python        # optional: initialise a project from a local template
direnv allow         # approve an existing project's .envrc
nix-direnv-reload    # first setup online, or apply changed shell definitions
```

Wait for direnv to load after allowing the project so `nix-direnv-reload` becomes
available. Commit the project's `flake.lock` to pin dependency versions. Reloading
uses those pins; run `update --flake "$PWD"` from the project root only when you want newer inputs,
then `nix-direnv-reload` to build the updated environment. `direnv reload` alone
does not rebuild the Nix cache in manual mode.

After a successful setup, enter the same project normally while offline. Keep
its `.direnv/` directory: it holds the cached environment and garbage collection
roots. `clean`, `gcnix`, and scheduled cleanup preserve direnv roots. To reclaim
an abandoned project's environment, remove that project's `.direnv/` before
running cleanup. Store projects on persistent storage (such as `/mnt/projects`
or `~/Documents`) so their caches survive a reboot.

This caches the Nix environment, not network activity in `.envrc`, `shellHook`,
or tools such as npm, pip, and Cargo. Prepare those dependencies online too.
An uncached project or a changed shell needing missing store paths still needs
an online setup; a stale cached shell keeps the previous tools until refreshed.

**Generations & rollback:**
```bash
gen           # list all generations
rollback N    # switch to generation N
gcnix         # garbage collect (keeps last 5 generations)
```

<details>
<summary>All key aliases</summary>

| Command | Does |
|:--|:--|
| `upnix` | Rebuild & switch (plays sound on done) |
| `update` | `nix flake update` |
| `gen` | List NixOS generations |
| `rollback N` | Roll back to generation N |
| `gcnix` | Garbage collect |
| `ll` | `eza` with icons & git info |
| `vim` | `nvim` |
| `top` | `btop` |
| `grep` | `ripgrep` |
| `find` | `fd` |
| `ping` | `gping` (graphical) |
| `curl` | `xh` |
| `lg` | `lazygit` |
| `gs` `ga` `gc` `gp` | git status / add / commit / push |

</details>

<details>
<summary>Keybindings (Hyprland)</summary>

| Shortcut | Action |
|:--|:--|
| `Super + Return` | Terminal (Ghostty) |
| `Super + E` | File manager (Dolphin) |
| `Super + Q` | Close window |
| `Super + F` | Fullscreen |
| `Super + Shift + S` | Screenshot (region) |
| `Super + Shift + R` | Start or stop screen recording |
| `Super + Shift + T` | Copy text from a screen region |
| `Super + Shift + Q` | Copy a QR code from a screen region |
| `Super + Ctrl + C` | Capture menu |
| `Super + Ctrl + .` | Transcode media |
| `Super + Shift + V` | Clipboard history |
| `F9` / `Super + Ctrl + X` | Hold to dictate / toggle dictation |
| `Super + Alt + P` | Pin floating window across workspaces |
| `Super + H` | Search current shortcuts |
| `Super + 1-9` | Switch workspace |
| `Super + Shift + 1-9` | Move window to workspace |
| `Super + −` | Toggle special workspace |

Caelestia's Utilities panel shows the **Keep awake** card.

</details>

<details>
<summary>Keybindings (KDE Plasma)</summary>

> `Meta` = `Super` (Windows key).

| Shortcut | Action |
|:--|:--|
| `Meta` (tap) | KRunner |
| `Meta + Space` | KRunner |
| `Meta + 1–5` | Switch to desktop 1–5 |
| `Meta + Shift + 1–5` | Move window to desktop 1–5 **and follow** |
| `Meta + Q` / `Alt + F4` | Close window |
| `Meta + Left/Right/Up/Down` | Quick-tile window |
| `Meta + PgUp` / `PgDown` | Maximize / minimize window |
| `Meta + D` | Show desktop |
| `Meta + W` | Overview |
| `Meta + B` | Toggle bottom panel (dock) |
| `Meta + L` | Lock session |
| `Meta + I` | System Settings |
| `Meta + P` | Display config |
| `Meta + Shift + N` | Toggle Night Color |
| `Meta + Drag` | Move (L) / raise-lower (M) / resize (R) window |
| `Ctrl + Alt + T` | Terminal (Ghostty) |
| `Ctrl + Alt + A` | Terminal (Konsole) |
| `Ctrl + Shift + Esc` | System monitor |
| `Print` / `Meta + Shift + S` | Screenshot (full / region) |
| `Meta + Shift + V` | Clipboard history |
| `Meta + Ctrl + X` | Toggle dictation |
| `Meta + Ctrl + C` | Capture menu |
| `Meta + Shift + R` | Start or stop screen recording |
| `Meta + Shift + T` | Copy text from a screen region |
| `Meta + Shift + Q` | Copy a QR code from a screen region |
| `Meta + Alt + P` | Keep active window on all desktops |
| `Meta + H` | Open keyboard shortcut settings |

> **Note:** Some shortcuts are powered by KWin scripts (`move-follow`, `toggle-bottom-panel`), and the `Meta`-tap is a real modifier-only global shortcut — a bare `Meta` key added to KRunner's launch binding. Plasma 6.1+ handles lone modifiers via kglobalaccel, **not** the old `kwinrc [ModifierOnlyShortcuts]` block (that is silently ignored now). After editing these in [`plasma-settings.nix`](modules/home-manager/plasma-settings.nix), **log out and back in** for the keyboard bindings to take effect.

The visible battery icon in the system tray has Plasma's **Manually block sleep and screen locking** switch.

</details>

<details>
<summary>Keybindings (COSMIC)</summary>

| Shortcut | Action |
|:--|:--|
| `Super + Return` / `Ctrl + Alt + T` | Terminal (Ghostty) |
| `Super + E` | File manager (Dolphin) |
| `Super + Q` | Close window |
| `Super + F` | Fullscreen |
| `Super + V` | Toggle window floating |
| `Super + W` | Workspace overview |
| `Alt + Tab` / `Alt + Shift + Tab` | Window switcher (forward / backward) |
| `Super + Left/Right/Up/Down` | Focus window |
| `Super + Shift + Left/Right/Up/Down` | Move window |
| `Super + 1-9/0` | Switch workspace |
| `Super + Shift + 1-9/0` | Send window to workspace |
| `Super + L` | Lock session |
| `Ctrl + Alt + Delete` | Log out |
| `Print` / `Super + Shift + S` | Screenshot |
| `Super + Shift + V` | Clipboard history |
| `Super + Ctrl + X` | Toggle dictation |
| `Super + Ctrl + C` | Capture menu |
| `Super + Shift + R` | Start or stop screen recording |
| `Super + Shift + T` | Copy text from a screen region |
| `Super + Shift + Q` | Copy a QR code from a screen region |
| `Super + H` | Open keyboard shortcut settings |
| `Super + Alt + P` | Pin active window across workspaces |

Configured declaratively via [`cosmic-manager`](https://github.com/HeitorAugustoLN/cosmic-manager) in [`modules/home-manager/cosmic.nix`](modules/home-manager/cosmic.nix).

</details>

<details>
<summary>Keybindings (GNOME)</summary>

| Shortcut | Action |
|:--|:--|
| `Super + Return` / `Ctrl + Alt + T` | Terminal (Ghostty) |
| `Super + E` | File manager (Dolphin) |
| `Super + Q` | Close window |
| `Super + F` | Fullscreen |
| `Super + 1-9/0` | Switch workspace |
| `Super + Shift + 1-9/0` | Move window to workspace |
| `Super + L` | Lock session |
| `Print` | Screenshot (native GNOME screenshot UI) |
| `Super + Shift + S` | Screenshot |
| `Super + Shift + V` | Clipboard history |
| `Super + Ctrl + X` | Toggle dictation |
| `Super + Ctrl + C` | Capture menu |
| `Super + Shift + R` | Start or stop screen recording |
| `Super + Shift + T` | Copy text from a screen region |
| `Super + Shift + Q` | Copy a QR code from a screen region |
| `Super + H` | Open keyboard shortcut settings |
| `Super + Alt + P` | Pin active window across workspaces |

Configured via `dconf.settings` in [`modules/home-manager/gnome.nix`](modules/home-manager/gnome.nix). Workspaces are pinned to a static 10 (`dynamic-workspaces = false`) to match Hyprland/COSMIC instead of GNOME's default dynamic workspace behavior.

</details>

**KDE Plasma layout:**

Desktop widgets and panel layout are managed by [plasma-manager](https://github.com/nix-community/plasma-manager) via [`modules/home-manager/plasma-settings.nix`](modules/home-manager/plasma-settings.nix). After editing and running `upnix`, Plasma needs a layout rebuild to pick up changes:

```bash
systemctl --user start plasma-layout-rebuild
```

> This backs up your current layout, wipes Plasma's cache, and re-applies everything from config. Use it whenever widgets drift or don't appear after a rebuild.

### Custom KDE Plasma Widgets

Our environment features a suite of highly-polished custom and third-party widgets integrated into the panel and desktop:

- **[Glassy System Monitor](https://github.com/Muddyblack/kde-glassy-system-monitor)** — Real-time CPU, RAM, and network traffic monitor with clean glass visual aesthetics and an interface selector popup.
- **[Tidesi](https://github.com/Muddyblack/tidesi)** — Track your Claude Code session and weekly API token usage directly on the panel.
- **[Nixdatifier](https://github.com/Muddyblack/nixdatifier)** — Tray app (also a Plasma widget and Quickshell panel) for NixOS generations, package diffs, flake updates and dev environments.
- **[GitPulse](https://github.com/Muddyblack/kde-gitpulse)** — GitHub activity, notifications, profile stats & Copilot usage monitoring widget for KDE Plasma.
- **[Tagesschau](https://github.com/Muddyblack/kde-tagesschau-rss-widget)** — News and finance feeds in a panel widget.
- **[Plasma Audio Visualizer](https://github.com/Muddyblack/audio-wave-visualizer)** — Smooth, GPU-friendly visualizer powered by `cava` to show audio waveform feedback.
- **[Advanced Weather Widget](https://github.com/pnedyalkov91/advanced-weather-widget)** — Advanced weather forecast widget with radar and detailed popup tracking.
- **[Powerchart Widget](https://github.com/jboero/kde-plasmoid-powerchart)** — Real-time power consumption and battery statistics graphing.
- **[Modern Clock](https://github.com/prayag2/kde_modernclock)** — Desktop clock widget featuring modern typography.
- **[Overview Widget](https://github.com/HimDek/Overview-Widget-for-Plasma)** — Workspace overview utility on the dock launcher.

---

## AI Integration

Local and cloud AI coding assistants are pre-configured and ready after a rebuild.

### Cloud (fast, recommended for daily use)

```bash
cc-gemini          # Claude Code → Gemini 2.5 Pro (requires GEMINI_API_KEY)
cc-openrouter      # Claude Code → OpenRouter (requires OPENROUTER_API_KEY)
oc                 # OpenCode (auto-configured to local Ollama)
```

### Local (offline / private)

[Ollama](https://ollama.com) runs as a system service. Models are **not** downloaded automatically — pull once on first use:

```bash
ai-pull            # download default model (gemma4:4b, ~3-4 GB)
ai-pull <model>    # download any other Ollama model
ai-models          # list locally installed models
```

Then launch:

```bash
cc-ollama                    # Claude Code → local Gemma 4 4B
cc-ollama qwen2.5-coder:7b   # Claude Code → a different local model
oc                           # OpenCode → same local model
ai-webui                     # Open WebUI (if enabled: features.ai.openWebui.enable = true)
ai-webui-stop                # Stop the WebUI
```

> **Performance note:** CPU-only (no dedicated GPU) runs at ~4-15 tok/s depending on model size and CPU generation. The 4B model is the sweet spot for usability. Use cloud backends for latency-sensitive work.

### Model recommendations for CPU-only

| Model | Size | Speed (i5-13420H) | Best for |
|:--|:--|:--|:--|
| `gemma4:e4b` | ~9 GB | ~10-15 tok/s | Default, general use (MoE) |
| `gemma4:e2b` | ~5 GB | ~20+ tok/s | Fast replies, weaker reasoning |
| `qwen2.5-coder:7b` | ~5 GB | ~6-10 tok/s | Coding-focused tasks |
| `gemma4:26b` | ~17 GB | ~2-4 tok/s | Higher quality, slow |

---

## Secrets

Personal secrets (e.g. the `:mail` espanso snippet) are stored encrypted in `secrets/secrets.yaml` via [sops-nix](https://github.com/Mic92/sops-nix). SOPS is **opt-in** — set `features.sops.enable = false` if you don't need it; forks build fine without it.

<details>
<summary>First-time setup on a new machine</summary>

One command generates your age key, updates `.sops.yaml`, and opens the editor:

```bash
./deploy.sh sops-setup
```

Add your secrets (see `secrets/secrets.yaml.example` for the schema), then enable and rebuild:

```nix
features.sops.enable = true;
```
```bash
upnix
```

</details>

<details>
<summary>Day-to-day secret management</summary>

```bash
secrets edit    # edit encrypted secrets
secrets rotate  # re-encrypt after adding a new key to .sops.yaml
```

Adding a new secret:
1. `secrets edit` → add a key
2. Declare it in `modules/nixos/features/sops.nix`:
   ```nix
   sops.secrets.my-secret = { owner = username; mode = "0400"; };
   ```
3. Reference as a file path: `/run/secrets/my-secret`

</details>

---

## Credits

<div align="center">

| Project | Author |
|:--|:--|
| [Caelestia Shell](https://github.com/caelestia-dots/shell) | caelestia-dots |
| [Sweet Theme & Cursors](https://github.com/EliverLara/Sweet) | EliverLara |
| [Sonomatic SDDM](https://www.opencode.net/phob1an/sonomatic) | phob1an |
| [Illusion Plymouth Splash](https://github.com/dgudim/themes) | dgudim |
| Boot Animations (Google Veo) | Google DeepMind |
| [Vivid Plasma Themes](https://github.com/L4ki/Vivid-Plasma-Themes) | L4ki |
| [Slot Icon Theme](https://github.com/L4ki/Slot-Plasma-Themes) | L4ki |
| [Colorful Icon Theme](https://github.com/L4ki/Colorful-Plasma-Themes) | L4ki |
| [Iridescent Plasma Style](https://github.com/ddh4r4m/Iridescent) | ddh4r4m |
| [Utterly Round Plasma Style](https://github.com/HimDek/Utterly-Round-Plasma-Style) | HimDek |
| [Overview Widget](https://github.com/HimDek/Overview-Widget-for-Plasma) | HimDek |
| [Modern Clock Widget](https://github.com/prayag2/kde_modernclock) | prayag2 |
| [Glassy System Monitor](https://github.com/Muddyblack/kde-glassy-system-monitor) | muddyblack |
| [Tidesi](https://github.com/Muddyblack/tidesi) | muddyblack |
| [Nixdatifier](https://github.com/Muddyblack/nixdatifier) | muddyblack |
| [Advanced Weather Widget](https://github.com/pnedyalkov91/advanced-weather-widget) | pnedyalkov91 |
| [Powerchart Widget](https://github.com/jboero/kde-plasmoid-powerchart) | jboero |
| [Plasma Audio Visualizer](https://github.com/Muddyblack/audio-wave-visualizer) | muddyblack |
| [GitPulse](https://github.com/Muddyblack/kde-gitpulse) | muddyblack |
| [Audio Wave Widget](https://github.com/zayronxio/Audio-Wave-Widget) | zayronxio (inspiration) |
| [Grub2 Themes](https://github.com/vinceliuice/grub2-themes) | vinceliuice |
| [rEFInd Theme](https://github.com/evanpurkhiser/rEFInd-minimal) | evanpurkhiser |
| [Sly-Harvey/NixOS](https://github.com/Sly-Harvey/NixOS) | Sly-Harvey |
| [home-manager](https://github.com/nix-community/home-manager) | nix-community |
| [disko](https://github.com/nix-community/disko) | nix-community |
| [impermanence](https://github.com/nix-community/impermanence) | nix-community |
| [sops-nix](https://github.com/Mic92/sops-nix) | Mic92 |
| [plasma-manager](https://github.com/nix-community/plasma-manager) | nix-community |

</div>
