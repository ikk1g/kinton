# Kinton 1.02

Kinton now uses the golden cloud from the project README as its application launcher icon.

- The installer adds a transparent 512 × 512 PNG to the user's hicolor icon theme.
- New installations and upgrades refresh the icon and desktop application caches when the relevant tools are available.
- The launcher now appears under Utilities to avoid duplicate menu entries.

Download [kinton-1.02.tar.gz](https://github.com/ikk1g/kinton/releases/download/v1.02/kinton-1.02.tar.gz) and run these commands from the download directory in a Wayland session.

```bash
tar -xzf kinton-1.02.tar.gz
cd kinton-1.02
./setup
```

Choose **1** to install or update. If your launcher still shows the previous icon, restart the launcher or sign out and back in.

# Kinton 1.01

## WebP wallpapers in DMS on Void Linux

Kinton could preview a WebP image while DMS failed to display it on the desktop or lock screen. The installer now makes the Qt WebP plugin available to both processes.

- On Mango, setup backs up the standard DMS startup configuration and adds the verified plugin path.
- Custom launch commands, other compositors, and `--no-bind` use the system package through XBPS.
- Updates preserve existing shortcuts, settings, and original WebP files.

Download [kinton-1.01.tar.gz](https://github.com/ikk1g/kinton/releases/download/v1.01/kinton-1.01.tar.gz) and run these commands from the download directory in a Wayland session.

```bash
tar -xzf kinton-1.01.tar.gz
cd kinton-1.01
./setup
```

Choose **1** to install or update. If setup changes the DMS launch command, sign out and back in once.

## Kinton 1.0

The first standalone release introduced the Wayland wallpaper picker, Matugen color previews, Wallhaven search, favorites, and the English and Spanish installer. See the [1.0 release notes](https://github.com/ikk1g/kinton/releases/tag/v1.0).
