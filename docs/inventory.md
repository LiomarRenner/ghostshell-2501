# ghostshell: inventory

| Field | Value |
|---|---|
| Type | Specification of the installed state (source of truth for `bootstrap.sh`) |
| Updated | 2026-12-25 |
| Rule | Only what is installed or applied goes in, with the version verified on the reference machine. No justifications, no personal data |
| Related | [`README.md`](README.md) · [`../README.md`](../README.md) |

**Source:** `core`/`extra`/`multilib` (Arch) · `cachyos` (CachyOS repository) · `aur` (via paru) · `github` (author's official script) · `mise` · `google` (official download) · `openvsx` (VS Code extensions) · `config` (configuration)

---

## 1. Reference hardware

| Item | Value |
|---|---|
| CPU | AMD Ryzen 5 5625U, 6 cores/12 threads, x86-64-v3 |
| Graphics | Integrated Radeon Vega 7 |
| Memory | 16 GB |
| Disk | NVMe 512 GB |
| Display | 16", 1920x1200 at 60 Hz, ~139 pixels per inch |
| System | CachyOS, KDE Plasma 6.8.4 (Wayland) |
| Shell | fish |

## 2. Base system

| Item | Version | What it does | Source |
|---|---|---|---|
| linux-cachyos | 7.4.0 | Main kernel, BORE scheduler | cachyos |
| linux-cachyos-lts | 6.18.68 | Fallback kernel | cachyos |
| `-v3` repositories | — | Packages built for the CPU | cachyos |
| amd-pstate-epp | — | Frequency control (`balance_performance`) | config |
| ananicy-cpp | 1.2.0 | Automatic process priorities | cachyos |
| cachyos-ananicy-rules | 1.1.50 | CachyOS priority rules | cachyos |
| scx-scheds | 1.1.5 | Alternative schedulers (installed, off) | cachyos |
| scx-manager | 1.17.1 | Scheduler GUI | cachyos |
| cachyos-settings | 1.4.9 | CachyOS system tweaks | cachyos |
| cachyos-kernel-manager | 1.19.0 | Kernel manager | cachyos |
| limine | 12.12.0 | Boot loader | cachyos |
| Secure Boot | — | Off | config |
| LUKS2 + btrfs | — | Encrypted disk with subvolumes | config |
| snapper | 0.13.2 | Snapshots | extra |
| snap-pac | 3.0.1 | Snapshot before and after every install | extra |
| limine-snapper-sync | 1.33.3 | Snapshots in the boot menu | cachyos |
| btrfs-assistant | 3.1.0 | Snapshot GUI | cachyos |
| zram | — | 15 GB of compressed swap (zstd) | config |
| power-profiles-daemon | 0.30 | Power profiles · automatic: `performance` on AC, `balanced` on battery (`/etc/udev/rules.d/99-ghostshell-power.rules`, matches any `Mains` adapter) | extra |
| cachyos-rate-mirrors | 27 | Picks the fastest mirrors | cachyos |
| pacman-contrib | 1.13.1 | pacman utilities · `paccache.timer` active (weekly cache cleanup) | extra |
| paru | 2.2.1 | AUR helper | cachyos |
| Baloo (KDE indexer) | — | File names only, no content and no hidden files · excludes `~/Android`, `~/.android`, `~/.cache`, mise, `node_modules`, `.expo`, `build` | config |
| obex | — | Masked (Bluetooth file transfer off; headphones and mouse still work) | config |
| cachyos-hello | — | Removed from autostart | config |
| cachy-update | 4.7.0 | Update notifier in the tray (CachyOS version of arch-update): news, update on click, post-update checks | cachyos |

## 3. Security

| Item | Version | What it does | Source |
|---|---|---|---|
| ufw | 0.36.2 | Firewall: blocks incoming · only exception: LocalSend (53317 tcp/udp), only from `LAN_SUBNET` (personal value in `~/.config/ghostshell/bootstrap.conf`, for example `192.0.2.0/24`); without it, no incoming rule | extra |
| opensnitch | 1.7.2 | Per-app outbound firewall · learning phase: default action `allow` (`OPENSNITCH_DEFAULT_ACTION`) · 26 rules in `/etc/opensnitchd/rules/` (from `system/files/`, `@HOME@` filled in at install): 21 allow rules for the essentials, Android CLI and Python limited to their known hosts (Google repositories; GitHub and Open VSX), every other destination denied for both, Obsidian denied entirely · UI in autostart: prompts for 20 s, allows on timeout, the created rule lasts "always" (`~/.config/opensnitch/settings.conf`) | extra |
| nmap | 7.993 | Network scanner (defensive use on the home network) | extra |
| mullvad-vpn · mullvad-vpn-daemon | 2026.6 | VPN installed and disconnected · no auto-connect · lockdown mode off · local network allowed (LocalSend, emulator) · `mullvad-daemon` enabled at boot, `mullvad-early-boot-blocking` off | extra |
| apparmor | 5.0.2 | Kernel mandatory access control (active after reboot; profiles only for risky apps) · `lsm=...,apparmor,...` on the Limine command line (`bootstrap.sh` adds `/etc/limine-entry-tool.d/50-ghostshell-apparmor.conf` when it is missing) · `apparmor.service` enabled | extra |
| apparmor.d · apparmor.d-base · apparmor.d-tools | 0.4918.0 | 611 profiles for the installed programs (Brave, Steam, VS Code, KDE, systemd, dev tools), all in **complain** mode (vendor default `default complain` in `/usr/share/apparmor/modes`); they replace the AppArmor profiles of the same name listed in `overwrite.d`; deployed by the pacman hook `aa-install --install` · log with `aa-log` · remove with `aa-install --uninstall` | cachyos |
| CPU mitigations | — | On | config |
| systemd-resolved | — | LLMNR and mDNS off (mDNS only via avahi) · `/etc/systemd/resolved.conf.d/ghostshell.conf` | config |
| Network sysctl | — | `send_redirects=0` · `/etc/sysctl.d/99-ghostshell.conf` | config |
| SSH key | — | ed25519 with a passphrase (`-a 100`), loaded into the agent at login by an autostart entry · used for GitHub authentication and commit signing · restricted to `github.com` in `~/.ssh/config` | config |
| ssh-agent (user systemd) | — | `ssh-agent.socket` + ksshaskpass | openssh |
| Auto-login | — | Logs in without a password after the disk is unlocked | config |

## 4. Terminal and shell

| Item | Version | What it does | Source |
|---|---|---|---|
| ghostty | 1.4.0 | Terminal · Catppuccin Mocha, JetBrainsMono Nerd Font 13 · `~/.config/ghostty/config.ghostty` · personal overrides in the optional `config.local.ghostty` | extra |
| fish | 4.9.3 | Shell (CachyOS configuration) · personal overrides in `~/.config/fish/local.fish`, sourced last by `conf.d/zz-local.fish` | cachyos |
| fisher | 5.0.0 | fish plugins | extra |
| eza | 0.23.5 | Modern `ls` | extra |
| bat | 0.27.0 | `cat` with colors · `~/.config/bat/config` | extra |
| fzf | 0.76.0 | Interactive fuzzy finder | extra |
| ripgrep | 16.0.0 | Text search | extra |
| fd | 10.5.2 | File search | extra |
| fastfetch | 2.73.1 | System information | extra |
| btop | 1.4.8 | System monitor | extra |
| tealdeer (`tldr`) | 1.9.1 | Quick command help | extra |
| jq | 1.8.2 | JSON in the terminal | extra |
| starship | 1.28.1 | Single-line prompt: folder, git, Node, Java, duration · Catppuccin Mocha · `~/.config/starship.toml` · `conf.d/starship.fish` | extra |
| zoxide | 0.11.0 | `cd` that learns folders (`z`, `zi`) · `conf.d/zoxide.fish` | extra |

**Catppuccin Mocha:** Ghostty · starship · fish (`conf.d/catppuccin.fish`) · fzf (`FZF_DEFAULT_OPTS`) · bat · Kate · delta · lazygit · VS Code

## 5. Development

### React Native / Expo environment
| Item | Version | What it does | Source |
|---|---|---|---|
| mise | 2026.12.16 | Per-project tool versions · `~/.config/mise/config.toml` · `conf.d/mise.fish` | extra |
| Node (LTS) | 26.14.0 | JavaScript runtime | mise |
| pnpm | 12.26.0 | JavaScript package manager | mise |
| jdk17-openjdk | 17.0.21.1.u2 | Java for Android and Maestro (system default) | extra |
| watchman-bin | 2026.11.23 | Metro file watcher | aur |
| Maestro CLI | 2.13.0 | End-to-end tests on the emulator · telemetry off · ~/.maestro · conf.d/maestro.fish | github |
| android-udev | 20260922 | USB permissions for Android phones | extra |
| Expo CLI / EAS CLI | — | Through `npx expo` and `npx eas-cli`, no global install | npm |

### Android
| Item | Version | What it does | Source |
|---|---|---|---|
| android-studio | 2026.2.2.11 | Android IDE (uses `~/Android/Sdk`) | aur |
| cmdline-tools (`android` CLI, `avdmanager`) | 24.0 | SDK and emulator management | google |
| platform-tools (`adb`) | 37.0.3 | Device communication | google |
| emulator | 37.3.10 | Android emulator | google |
| platforms;android-36 | rev. 2 | Android 16 platform | google |
| system-images;android-36;google_apis;x86_64 | rev. 7 | Emulator system image | google |
| Virtual device `pixel` | — | Pixel 7, Android 16, 2 GB of RAM, host GPU, hardware keyboard, KVM | config |

**Graphical session variables** (`~/.config/environment.d/10-dev.conf`, also inherited by apps launched from the menu): `JAVA_HOME`, `ANDROID_HOME`, `CHROME_PATH`, `BROWSER`, `EXPO_NO_TELEMETRY=1`, `DO_NOT_TRACK=1`, `MAESTRO_CLI_NO_ANALYTICS=1`, `PATH` with mise shims, Maestro and Android SDK

**Gradle** (`~/.gradle/gradle.properties`): JVM up to 2 GB, Kotlin up to 1 GB, stops after 10 idle minutes, up to 4 workers, cache on

**fish variables** (`conf.d/android.fish`, `conf.d/privacy.fish`): `JAVA_HOME=/usr/lib/jvm/java-17-openjdk` · `ANDROID_HOME=~/Android/Sdk` · `PATH` with platform-tools, emulator and cmdline-tools · `CHROME_PATH=/usr/bin/brave` (`conf.d/brave.fish`)

### Git
| Item | Version | What it does | Source |
|---|---|---|---|
| git | 2.98.0 | Version control · shared defaults in `~/.config/git/config` (delta pager, `zdiff3` conflicts, default branch `main`) · identity and SSH signing of every commit and tag in the personal `~/.gitconfig` | core |
| github-cli (`gh`) | 2.108.0 | GitHub from the terminal · token in the KDE wallet, SSH protocol | extra |
| git-delta | 0.25.0 | Colored diffs with line numbers | extra |
| bruno-bin | 4.4.0 | API client, collections saved as files in the repository | aur |
| lazygit | 0.69.0 | Terminal UI for git · `~/.config/lazygit/config.yml` | extra |
| lefthook-bin | 2.3.3 | Git hooks manager (pre-commit, commit-msg, pre-push) · official release binary | aur |
| gitleaks | 8.30.1 | Secret scanning for commits and CI | extra |
| typos | 1.53.0 | Spell checker for source code and docs | extra |
| shfmt | 3.14.1 | Shell script formatter | extra |
| actionlint | 1.7.12 | GitHub Actions workflow linter | extra |
| shellcheck-bin | 0.12.0 | Shell script linter · official static binary | aur |

### Editors and AI
| Item | Version | What it does | Source |
|---|---|---|---|
| Claude Code | 2.1.339 | Coding agent · commit and PR attribution off (`"attribution": {"commit": "", "pr": ""}` in `~/.claude/settings.json`) | — |
| stably-orca-bin (Orca IDE) | 1.4.295 | Agent IDE | aur |
| code (open-source VS Code) | 1.138.0 | Editor · no telemetry, Microsoft AI and cloud off, workspace trust · `~/.config/Code - OSS/User/settings.json` | extra |
| obsidian | 1.16.2 | Markdown reader and notes vault · `md.obsidian.Obsidian.desktop` matches the Wayland window to its launcher (otherwise the panel shows a blank icon) and the packaged entry is hidden from the menu · vault settings, not managed by chezmoi: Catppuccin Mocha theme, Inter, reading view by default · automatic link updates, in-app updates, Sync, Publish and community plugins off · no network (OpenSnitch rule `30-obsidian`) | extra |
| `open-note` | — | Opens `.md` files in Obsidian, one new tab each, and appends each to the vault inbox (time, opener, link; oldest first); files outside the vault are linked into an external folder · the `code` command sends `.md` here so the VS Code window keeps its workspace · needs `jq` and an existing vault · default app for `.md` through `open-note.desktop` (set by hand: `xdg-mime default open-note.desktop text/markdown`) · existing `.md` only; `--wait`, `--diff`, `--merge`, `--goto`, new files and a failed open stay in VS Code · `~/.local/bin/open-note` and the `~/.local/bin/code` wrapper, settings in `~/.config/open-note.conf` | config |
| kate | 26.12.0 | Text editor | extra |

**VS Code extensions** (openvsx):
| Extension | Version | What it does |
|---|---|---|
| expo.vscode-expo-tools | 1.6.3 | Autocomplete and validation for `app.json` and Expo config |
| msjsdiag.vscode-react-native | 1.13.0 | React Native debugging and commands |
| dbaeumer.vscode-eslint | 3.0.34 | Linting (ESLint) |
| esbenp.prettier-vscode | 12.4.0 | Code formatting (Prettier) |
| redhat.vscode-yaml | 2.0.0 | YAML support (dependency; telemetry off) |
| catppuccin.catppuccin-vsc | 3.19.0 | Catppuccin Mocha theme |
| catppuccin.catppuccin-vsc-icons | 1.26.0 | Catppuccin icons |
| anthropic.claude-code | 2.1.353 | Claude Code inside the editor (`claudeCode.newLook` on) |

## 6. Browser

| Item | Version | What it does | Source |
|---|---|---|---|
| brave-bin | 1.101.68 | Default browser (links, HTML, PDF) · native Wayland and video acceleration (`~/.config/brave-flags.conf`) | cachyos |
| Brave policies | — | `/etc/brave/policies/managed/ghostshell.json` · locked: telemetry (P3A, ping, metrics), wallet, rewards, Leo AI, VPN, Talk, news, password manager and autofill · HTTPS-only · third-party cookies blocked · no background mode · bookmarks bar visible with the managed "Dev" folder (GitHub) | config |

## 7. Applications

| Item | Version | What it does | Source |
|---|---|---|---|
| mpv | 0.42.0 | Video player | extra |
| spectacle | 6.8.4 | Screenshots and screen recording | extra |
| filen-desktop-bin | 3.0.55 | End-to-end encrypted cloud: sync, virtual drive · uses the system's electron43 43.8.9 and rclone 1.76.0 | aur |
| localsend-bin | 1.19.0 | File transfer with iPhone, Android and Mac | aur |
| gnome-calculator | 51.1 | Calculator (follows the dark color scheme) | extra |

## 8. Gaming

| Item | Version | What it does | Source |
|---|---|---|---|
| steam | 1.0.0.87 | Game store and library | multilib |
| proton-cachyos-slr | 11.0.20261204 | CachyOS-optimized Proton (compatibility layer for Windows games) | cachyos |
| heroic-games-launcher | 2.22.1 | Epic, GOG and Amazon games | cachyos |
| vulkan-radeon · lib32-vulkan-radeon | 26.3.3 | Radeon Vulkan drivers (64 and 32 bit) | extra / multilib |

## 9. Visuals

| Item | Version | What it does | Source |
|---|---|---|---|
| MacTahoe-kde (dark) | 2026-08-16 (`cbf6a1f`) | Global theme, colors, Kvantum, decorations · `install.sh -c dark` into `~/.local/share` · clone in `~/.cache/themes` | github |
| MacTahoe-gtk-theme (dark) | 2026-09-28 (`1e45e19`) | GTK theme for Brave, Steam and LocalSend · `install.sh -c dark` into `~/.themes` (`gnome-theme-switcher` app removed) · clone in `~/.cache/themes` | github |
| kvantum | 1.1.9 | Qt style engine: applies MacTahoe to buttons, tabs, menus and scrollbars of KDE apps | extra |
| mactahoe-icon-theme | 2026.09.10 | MacTahoe icons and cursor | aur |
| whitesur-kde-theme-git | r157 | WhiteSur theme | aur |
| whitesur-icon-theme-git | r962 | WhiteSur icons | aur |
| whitesur-cursor-theme-git | r18 | WhiteSur cursor | aur |
| cachyos-nord-kde-theme-git | r17 | CachyOS Nord theme | cachyos |
| papirus-icon-theme | 20260801 | Papirus icons | extra |
| inter-font | 4.1 | UI font | extra |
| ttf-jetbrains-mono-nerd | 3.5.1 | Monospace font | extra |

| Setting | Value |
|---|---|
| Global theme | MacTahoe-Dark |
| Colors / icons / cursor | MacTahoeDark / MacTahoe-dark / MacTahoe-dark |
| UI / title font | Inter 10 / Inter 10 semibold |
| Monospace font | JetBrainsMono Nerd Font 10 |
| Widget style (KDE apps) | Kvantum, MacTahoeDark theme (`~/.config/Kvantum/kvantum.kvconfig`) |
| GTK theme | MacTahoe-Dark-solid (no transparency) · gsettings, `~/.config/gtk-3.0/settings.ini`, xsettingsd |
| Dark mode for GTK and Electron apps | `color-scheme=prefer-dark` · `gtk-application-prefer-dark-theme=true` (`gtk-3.0` and `gtk-4.0`) · portal reports dark |
| Scale | 145% (~96 effective pixels per inch) |
| Animation speed | 0.25 |
| Top bar | Global menu, CPU and RAM monitors, tray, clock · height 28 |
| Dock | Bottom, always visible, height 44 · Dolphin, Brave, Ghostty, VS Code, settings |
| Touchpad | Tap to click + natural scrolling |
| Cursor | MacTahoe-dark, size 32 |
| Zoom | Meta+= zoom in · Meta+- zoom out · Meta+0 actual size |
| Konsole | Removed (Ghostty is the terminal) |
| Removed apps | KCalc (replaced by GNOME Calculator), pavucontrol (Plasma's audio applet covers it), Shelly, micro (with `cachyos-micro-settings`), Alacritty, Meld |
| Hidden from the menu | KWrite, Qt Assistant/Designer/Linguist/D-Bus Viewer, lstopo, OpenJDK Console/Shell, V4L2 test tools · `NoDisplay=true` overrides in `~/.local/share/applications/` (chezmoi); the apps still run when called |
| Night light | Automatic from the local sunset time, 4000 K |
| Shortcuts | Meta+T Ghostty · Meta+E Dolphin (Meta+T freed from the block editor) |
| Theme and layout backups | `~/.config/tema-backups/` |


## 10. Maintenance

| Item | Version | What it does | Source |
|---|---|---|---|
| chezmoi | 2.75.0 | Versioned configuration: source in `home/` of this repository (`.chezmoiroot`), 42 files · minimum version 2.74.2 (`home/.chezmoiversion`) · personal override files ignored (`home/.chezmoiignore`) | extra |
| `update-extras` | — | Updates what lives outside pacman (Android SDK, Maestro, MacTahoe KDE and GTK themes, VS Code extensions), item by item with confirmation · `--check` only lists · `~/.local/bin/update-extras` | config |
| `update-extras-notify.timer` | — | Weekly check, Sunday 10:00 (random delay up to 15 min), notify only; the "Update now" button opens Ghostty · `~/.config/systemd/user/` | config |
| `bootstrap.sh` | — | System layer: installs the missing packages of the active profiles (`system/packages/<profile>.list` with pacman `--needed`, `<profile>.aur.list` with paru as the user and PKGBUILD review; `base` always, others from `PROFILES`; this machine: all), installs `system/files/` into `/etc` (only what differs, atomic writes, one backup of any file it replaces in `/var/lib/ghostshell/backup/`, manifest with sha256 in `/var/lib/ghostshell/manifest`), removes files from earlier versions (`system/migrations.list`), sets the OpenSnitch default action, ufw defaults and LAN rule, enables services (`system/settings.conf`) · `--dry-run`, `--verify` (also `verify.sh`), `--revert` · root only through one pkexec prompt | config |
| Repository guards | — | `.githooks/pre-commit` (enable with `git config core.hooksPath .githooks`): gitleaks with the default rules plus private IPv4 and MAC address rules (`.gitleaks.toml`), personal fixed strings from the untracked `~/.config/ghostshell/forbidden-patterns`, shellcheck on staged shell scripts · CI (`.github/workflows/checks.yml`): gitleaks 8.30.1 (pinned, checksum verified) on the tree and the new commits, shellcheck on every script, container tests of both layers (`tests/`, `archlinux:base` pinned by digest); SHA-pinned actions, read-only token · chezmoi `add.secrets = "error"` (`home/.chezmoi.toml.tmpl`) | config |
| Screen lock | — | KDE default: locks after 5 min and on resume from suspend, asking for the password | config |


### Weekly reminders

| Weekly reminder | When | Script |
|---|---|---|
| `downloads-notify.timer` | Sunday 10:05 | `~/.local/bin/downloads-notify`: notifies about items older than 30 days in Downloads, never deletes |
