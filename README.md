# ghostshell-2501

[![checks](https://github.com/LiomarRenner/ghostshell-2501/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/LiomarRenner/ghostshell-2501/actions/workflows/checks.yml)

Dotfiles and setup for a React Native / Expo development laptop on **CachyOS (Arch) with KDE Plasma 6 on Wayland**: a fast fish + Ghostty terminal, a privacy-hardened editor and browser, a ready-to-use Android toolchain, and small maintenance timers. Everything uses the **Catppuccin Mocha** palette.

Two layers: the user configuration is managed with [chezmoi](https://www.chezmoi.io/) (`home/`); the system layer (packages, files in `/etc`, firewall, services) is applied by `bootstrap.sh` (`system/`). [`docs/inventory.md`](docs/inventory.md) lists every package and setting with its version.

> **Review before applying.** chezmoi overwrites the matching files in your home directory and `bootstrap.sh` writes to `/etc`. Run `chezmoi diff` and `./bootstrap.sh --dry-run` first.

## What you get

| Area | What is applied | Files |
|---|---|---|
| Terminal | Ghostty with Catppuccin Mocha and JetBrainsMono Nerd Font 13 | `~/.config/ghostty/config.ghostty` |
| Shell | fish with a single-line starship prompt (folder, git, Node, Java, command duration), zoxide (`z`, `zi`), fzf and bat themed to match | `~/.config/fish/conf.d/`, `~/.config/starship.toml`, `~/.config/bat/config` |
| Git | delta as the pager (line numbers, Catppuccin), `zdiff3` conflicts, `main` as the default branch; lazygit themed to match | `~/.config/git/config`, `~/.config/lazygit/config.yml` |
| Editor | VS Code (open-source `code` build): Catppuccin theme and icons, telemetry, experiments, Microsoft AI and cloud features off, no auto-updates, workspace trust on; Markdown goes to Obsidian | `~/.config/Code - OSS/User/settings.json` |
| Notes | Obsidian reads every `.md` and has no network; `open-note` opens each file in a new tab (no duplicates) and lists it in the vault inbox, and the `code` wrapper hands `.md` over to it so the VS Code window keeps its workspace; vault settings (theme, link rewriting) are set in Obsidian itself | `~/.local/bin/{open-note,code}`, `~/.config/open-note.conf` |
| Browser | Brave on native Wayland with hardware video decoding; set as the browser for Expo / React Native DevTools | `~/.config/brave-flags.conf`, `conf.d/brave.fish` |
| JavaScript | mise with Node LTS and pnpm as global defaults | `~/.config/mise/config.toml` |
| Android | `JAVA_HOME` (OpenJDK 17), `ANDROID_HOME` (`~/Android/Sdk`) and SDK tools on `PATH`, in fish and in the whole graphical session | `conf.d/android.fish`, `~/.config/environment.d/10-dev.conf` |
| Gradle | Memory capped for a 16 GB machine (JVM 2 GB, Kotlin 1 GB, 4 workers), build cache on, daemon stops after 10 idle minutes | `~/.gradle/gradle.properties` |
| Testing | Maestro CLI on `PATH`, analytics off | `conf.d/maestro.fish` |
| Privacy | `DO_NOT_TRACK`, `EXPO_NO_TELEMETRY` and `MAESTRO_CLI_NO_ANALYTICS` set everywhere | `conf.d/privacy.fish`, `10-dev.conf` |
| Menu | Developer and diagnostic tools (KWrite, Qt Designer/Assistant/Linguist/D-Bus Viewer, lstopo, OpenJDK Console/Shell, V4L2 tests) hidden from the application menu; they still run when called | `~/.local/share/applications/*.desktop` |
| SSH | Session-wide OpenSSH agent (user systemd socket) with the KDE passphrase prompt | `~/.config/environment.d/20-ssh.conf` |
| Maintenance | `update-extras`: updates what pacman does not cover (Android SDK, Maestro, MacTahoe themes, VS Code extensions), one item at a time with confirmation; `--check` only lists | `~/.local/bin/update-extras` |
| | Weekly desktop notifications (Sunday morning): pending extra updates, with an "Update now" button, and Downloads items older than 30 days (never deletes) | `~/.local/bin/*-notify`, `~/.config/systemd/user/*-notify.{service,timer}` |

## System layer

| Area | What `bootstrap.sh` applies | Files |
|---|---|---|
| Packages | Grouped in profiles: `base` (always) plus the ones you choose in `PROFILES`. Official repositories through pacman (`--needed`, never upgraded here); AUR through paru as your user, showing each PKGBUILD for review | `system/packages/<profile>.list`, `<profile>.aur.list` |
| Firewall | ufw active, deny incoming, allow outgoing; LocalSend (53317 tcp/udp) only from `LAN_SUBNET`, if set | — |
| App firewall | 26 OpenSnitch rules for the dev toolchain, system services, browser and games; Android CLI and Python limited to known hosts; Obsidian without network; default action from `OPENSNITCH_DEFAULT_ACTION` (`allow` while learning) | `/etc/opensnitchd/rules/` |
| AppArmor | Added to the kernel LSM list on the Limine command line when missing | `/etc/limine-entry-tool.d/50-ghostshell-apparmor.conf` |
| Network | No ICMP redirects; LLMNR and mDNS off in systemd-resolved | `/etc/sysctl.d/99-ghostshell.conf`, `/etc/systemd/resolved.conf.d/ghostshell.conf` |
| Power | `performance` profile on AC, `balanced` on battery | `/etc/udev/rules.d/99-ghostshell-power.rules` |
| Browser | Brave policies: telemetry, wallet, rewards, AI, VPN, news and the built-in password manager off; HTTPS-only; third-party cookies blocked; Bitwarden extension | `/etc/brave/policies/managed/ghostshell.json` |
| Services | Enables ufw, opensnitchd, apparmor, paccache.timer and mullvad-daemon (when installed); keeps Mullvad's early-boot blocking off | — |

```fish
./bootstrap.sh --dry-run   # what would change (with diffs); changes nothing
./bootstrap.sh             # apply; asks for root once (pkexec)
./verify.sh                # check the machine against the setup
```

Every step checks the current state and changes only what differs, so running it again is safe. Files are written atomically; the first time a file is replaced, the previous version is kept in `/var/lib/ghostshell/backup/`, and `/var/lib/ghostshell/manifest` lists every installed file with its checksum. Defaults live in `system/settings.conf`; personal values go in `~/.config/ghostshell/bootstrap.conf` (same `KEY=value` format, never executed):

```ini
# ~/.config/ghostshell/bootstrap.conf
PROFILES="rn-dev visuals"
LAN_SUBNET=192.0.2.0/24
OPENSNITCH_DEFAULT_ACTION=deny
```

| Profile | Packages |
|---|---|
| `base` (always) | System tools (snapper, limine, paru, power profiles), fish and the terminal tools, git and code-quality tools, VS Code and Kate, Brave, ufw, OpenSnitch, AppArmor (+ apparmor.d), chezmoi, fonts the configuration uses |
| `rn-dev` | mise, OpenJDK 17, Android udev rules, Watchman, Android Studio, Bruno |
| `gaming` | Steam, Proton-CachyOS, Heroic |
| `gpu-amd` | Vulkan drivers for AMD Radeon (64 and 32 bit); skip on other GPUs |
| `visuals` | Kvantum, MacTahoe/WhiteSur/Papirus icons and themes, CachyOS Nord |
| `apps` | GNOME Calculator, mpv, Spectacle, Filen, LocalSend, Orca IDE |
| `notes` | Obsidian, the Markdown reader behind `open-note` (no network: OpenSnitch rule) |
| `vpn` | Mullvad VPN (daemon enabled, not connected; connect when wanted) |
| `security-tools` | nmap |

## Tested on

| Item | Value |
|---|---|
| System | CachyOS, KDE Plasma 6.8 (Wayland), kernel `linux-cachyos` 7.4 |
| Hardware | AMD Ryzen 5 5625U (x86-64-v3), Radeon Vega 7, 16 GB RAM |
| chezmoi | 2.75.0 (minimum 2.74.2, enforced by `home/.chezmoiversion`) |

Other Arch-based systems with Plasma 6 should work; nothing else has been tested.

## Requirements

- An Arch-based system (built on CachyOS) with KDE Plasma 6 on Wayland.
- The programs the files configure, from the official repositories: `fish ghostty starship zoxide fzf bat lazygit git-delta mise code jdk17-openjdk ttf-jetbrains-mono-nerd libnotify openssh ksshaskpass chezmoi`, plus `brave-bin` (CachyOS repository; the AUR on plain Arch).
- For the Android part: the Android SDK command-line tools in `~/Android/Sdk` and, optionally, the [Maestro CLI](https://maestro.dev) in `~/.maestro`.
- For the system layer: `polkit` (pkexec), `python`, `ufw`, `opensnitch`, `apparmor`, `power-profiles-daemon`, and Limine as the boot loader (`limine-mkinitcpio-hook`) for the AppArmor step.
- VS Code extensions referenced by the settings: `catppuccin.catppuccin-vsc`, `catppuccin.catppuccin-vsc-icons` (Open VSX).

The full reference machine, with versions, is in [`docs/inventory.md`](docs/inventory.md).

## Install

```fish
# 1. Get the files and preview what would change
chezmoi init <repository-url>
chezmoi diff

# 2. Apply them
chezmoi apply

# 3. Enable the weekly notifications
systemctl --user daemon-reload
systemctl --user enable --now update-extras-notify.timer downloads-notify.timer
```

Log out and back in once so the graphical session picks up `environment.d` (variables, `PATH`, SSH agent).

The repository keeps chezmoi's source in `home/` (see `.chezmoiroot`).

## Customize

Personal settings go in local files that the setup loads last, never overwrites and never tracks (they are listed in `home/.chezmoiignore`). No fork needed.

| Tool | Local file | Typical content |
|---|---|---|
| git | `~/.gitconfig` (read after `~/.config/git/config`, wins) | `user.name`, `user.email`, signing key, `commit.gpgsign` |
| fish | `~/.config/fish/local.fish` (sourced by `conf.d/zz-local.fish`) | Aliases, abbreviations, extra variables |
| Ghostty | `~/.config/ghostty/config.local.ghostty` (optional `config-file`) | Font size, window size, keybindings |

Example: a personal git identity with SSH commit signing.

```ini
# ~/.gitconfig
[user]
	name = Your Name
	email = you@example.com
	signingkey = ~/.ssh/id_ed25519.pub
[gpg]
	format = ssh
[commit]
	gpgsign = true
```

## Make it yours

This setup is meant to be reused without editing its files: personal choices live in local files that are never tracked. To adopt it:

1. Clone it (or fork it, to keep your own changes in git) and read `chezmoi diff` and `./bootstrap.sh --dry-run`.
2. Pick your profiles and your LAN in `~/.config/ghostshell/bootstrap.conf`.
3. Put your git identity and signing key in `~/.gitconfig`, and your own shell and terminal tweaks in `local.fish` and `config.local.ghostty` (see [Customize](#customize)).
4. Optionally list your e-mail and account names in `~/.config/ghostshell/forbidden-patterns`, so the pre-commit hook keeps them out of your fork.

What is opinion, and where to change it in a fork:

| Opinion | Where it lives |
|---|---|
| Catppuccin Mocha everywhere | `home/` (Ghostty, starship, fish, fzf, bat, lazygit, VS Code) |
| fish as the shell | `home/dot_config/fish/`; your login shell is set with `chsh` |
| Brave as the only browser | `system/files/etc/brave/`, `conf.d/brave.fish`, `10-dev.conf` (`CHROME_PATH`, `BROWSER`) |
| OpenSnitch rules for this toolchain | `system/files/etc/opensnitchd/rules/` |
| MacTahoe look on KDE | `visuals` profile installs the themes; applying the global theme, colors and Kvantum style is still done in System Settings (not automated) |
| Telemetry and AI features off | VS Code `settings.json`, Brave policies, `privacy.fish` |

## Update

| Command | What it does |
|---|---|
| `chezmoi update` | Pull the repository and apply the changes |
| `chezmoi diff` / `chezmoi apply` | Show / apply local source changes |
| `chezmoi add ~/.config/<app>/<file>` | Start tracking a new configuration file |
| `update-extras --check` | List updates outside pacman |
| `update-extras` | Review and apply them one by one |

Nothing updates on its own: system packages go through pacman, everything else through `update-extras`.

## Uninstall

```fish
# 1. Stop the timers
systemctl --user disable --now update-extras-notify.timer downloads-notify.timer

# 2. Review, then remove the files this setup manages
chezmoi managed --path-style absolute --include=files
chezmoi managed --path-style absolute --include=files | while read -l f; rm -- $f; end

# 3. Remove the system files (restores the versions they replaced, when there were any)
./bootstrap.sh --revert

# 4. Last: remove chezmoi's source (this repository clone, by default), configuration and state
chezmoi purge
```

Your local files (`~/.gitconfig`, `local.fish`, `config.local.ghostty`) are not managed, so they stay. chezmoi keeps no backups of the files it replaced at install time: restore them from your own backup. `--revert` leaves installed packages, the ufw state and rules, enabled services and the OpenSnitch default action as they are; change those by hand if wanted.

## Documentation

[`docs/`](docs/README.md) holds the reference machine's inventory: every package and setting, with versions.

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Security

See [`SECURITY.md`](SECURITY.md) to report a vulnerability privately.

## License

[MIT](LICENSE).
