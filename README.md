<p align="center">
  <img src="assets/kinton.webp" alt="Kinton — a golden flying cloud" width="360">
</p>

# Kinton

Kinton is a Wayland wallpaper picker based on [omak4rd standalone](https://github.com/ikk1g/omak4rd/tree/standalone-app). Browse images and videos as a deck of cards, preview the Matugen color palette for each wallpaper, save favorites, or search Wallhaven.

## Quick start

To install [Kinton 1.01](https://github.com/ikk1g/kinton/releases/tag/v1.01), run this command as your regular user in a terminal inside your Wayland session.

```bash
git clone --branch v1.01 --depth 1 https://github.com/ikk1g/kinton.git && cd kinton && ./setup
```

The installer shows your distribution, compositor, and active wallpaper manager. Choose **1** to install or update Kinton. If you already have a copy of the project, run `./setup` from its directory.

Open **Kinton** from your application menu or press **Super+Alt+W** if the installer registered the shortcut. Put wallpapers directly in `~/Pictures/Wallpapers`, or click the gear icon to choose another folder. If only the lowercase `~/Pictures/wallpapers` directory exists, Kinton uses it.

## Installation options

Kinton requires Bash and a Wayland session with layer-shell support. You need internet access to download missing components. On Arch and Void, the package manager may ask for your sudo password. Kinton leaves your existing compositor and desktop shell in place.

| Command | Action |
| --- | --- |
| `./setup` | Open the interactive installer |
| `./setup --yes` | Install without the menu or confirmation prompt |
| `./setup --yes --no-bind` | Install without editing your compositor configuration |
| `./setup status` | Detect your platform and session |
| `./setup doctor` | Check dependencies, installation, and IPC status |
| `./setup update` | Reinstall from your current local copy |

| Distribution | How Kinton installs dependencies |
| --- | --- |
| Arch Linux and derivatives | Uses pacman and keeps your existing Quickshell installation if available |
| Void Linux and d77void | Uses XBPS. If WebP support is missing, the installer verifies the package's SHA-256 checksum against the XBPS index and extracts the WebP plugin matching your Qt version |
| NixOS | Enables flakes for the build command and links the runtime at `~/.config/kinton/runtime`. Your Nix profile stays unchanged, and no system rebuild is required |

The installer adds an application launcher, installs Material Symbols Rounded if needed, copies Kinton to `~/.config/kinton`, and creates the `~/.local/bin/kinton` command. It respects `XDG_CONFIG_HOME` and `XDG_DATA_HOME`. Updates preserve your settings and favorites.

If your terminal cannot find `kinton`, use the full path or add `~/.local/bin` to your `PATH`.

### WebP wallpapers on Void and d77void

Kinton and DMS load Qt image plugins separately. If the system WebP plugin is missing and Mango starts DMS with `exec_once=dms run`, setup shares the verified plugin with DMS and backs up the startup configuration. Sign out and back in once if setup changes the launch command. Your original WebP files stay untouched.

With a custom DMS startup command, another compositor, or `--no-bind`, setup uses the XBPS package `qt6-imageformats` instead. This may require sudo.

### Installer language

The ASCII menu, installer messages, and diagnostics use the first nonempty value in this order, `KINTON_LANG`, `LC_ALL`, `LC_MESSAGES`, then `LANG`. Spanish locales such as `es_ES` and `es_MX` select Spanish. All other locales default to English. External tools use their own translations.

You can override the language for a single run.

```bash
KINTON_LANG=en ./setup  # English
KINTON_LANG=es ./setup  # Spanish
```

## Commands

| Command | Action |
| --- | --- |
| `kinton toggle` | Open or close the picker, starting Kinton if needed |
| `kinton wallhaven` | Open Wallhaven search |
| `kinton set "photo.jpg"` | Set a wallpaper by filename or path |
| `kinton current` | Print the current wallpaper path |
| `kinton daemon` | Start Kinton in the background |
| `kinton log` | View the log |
| `kinton stop` | Stop Kinton |
| `kinton --version` | Print the installed version |

## Desktop integration

Kinton checks for active wallpaper managers at startup and uses the first match in the following order.

| Manager | How Kinton applies a wallpaper |
| --- | --- |
| DMS | Runs `dms ipc call wallpaper set` |
| Noctalia 5 | Calls [`noctalia msg wallpaper-set`](https://docs.noctalia.dev/noctalia/v5.2.0/ipc/media-and-ui/) |
| Noctalia 4 | Uses the Noctalia shell's Quickshell IPC interface |
| iNiR | Calls the active installation's [switchwall.sh](https://github.com/snowarch/iNiR/blob/6f808a11527c33e36fbb324b1f52c584bd21c99a/scripts/colors/switchwall.sh) with `--image` |
| Omarchy | Uses the wallpaper and theme scripts inherited from omak4rd |

Each manager determines which formats it supports and how it applies desktop colors. A global selection may change the wallpaper on every monitor.

If Kinton finds no supported manager, Quickshell draws the wallpaper and Matugen runs your configured templates. Avoid running another wallpaper service in this mode.

To override detection, open settings with the gear icon and edit the wallpaper command. Enter `auto` to restore automatic detection or clear the field for standalone mode. If you switch desktop shells during a session, run `kinton stop` followed by `kinton toggle` to detect the new shell.

### Keyboard shortcuts and autostart

The installer tries to register **Super+Alt+W** on Mango, Niri, Hyprland (Lua or hyprlang), and Umbriel. In standalone mode it also configures autostart. Before editing a compositor file, it saves a backup in `~/.config/kinton/backups`.

The installer checks for common shortcut conflicts. Generated configurations, variables, and external includes may need manual review. It preserves Home Manager symlinks and avoids creating an Umbriel keybindings table that would replace the built-in shortcuts.

If automatic integration is unavailable, use the application launcher or add these commands to your declarative configuration.

- Bind your preferred shortcut to `~/.local/bin/kinton toggle`.
- For standalone mode, run `~/.local/bin/kinton daemon` at login. The XDG autostart fallback depends on your session manager.

## Testing and compatibility

Run `./tests/check.sh` to test language selection, platform detection, simulated wallpaper managers, configuration generation, shortcut conflicts, and repeat installations. If `niri` or `luac` is on your `PATH`, the tests also validate the generated KDL or Lua configuration.

Kinton has been tested in a live d77void session with Mango and DMS. Other combinations still need live testing. The installer reports platform compatibility based on detection and checks that Kinton responds over IPC after startup.

## Credits and license

[iNiR](https://github.com/snowarch/iNiR/tree/6f808a11527c33e36fbb324b1f52c584bd21c99a/sdata/lib) inspired the installer menu and the separation of platform detection, dependency installation, and diagnostics.

Kinton is licensed under GPL-3.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE) for licensing and attribution.
