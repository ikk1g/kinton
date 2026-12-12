pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

// What the wallpaper layer needs from the window manager: the windows on
// each screen's active workspace, so a video wallpaper can pause while it is
// covered. Only Hyprland exposes this, read with `hyprctl` (deliberately not
// through Quickshell's Hyprland backend, so the shell doesn't warn and keeps
// running on KWin, Sway, niri, … — there the list stays empty and videos
// always play). On Omarchy the wallpaper is drawn by its shell instead (see
// settings/SettingsConfig.qml), so this only matters when Quickshell draws it.
Singleton {
    id: root

    readonly property bool available: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""

    // `hyprctl clients -j`: the open windows.
    property var windowList: []
    // Monitor name -> active workspace id, from `hyprctl monitors -j`.
    property var activeWorkspaces: ({})

    // The active workspace id on a screen, or -1 when unknown.
    function workspaceFor(screen) {
        const id = activeWorkspaces[screen?.name ?? ""];
        return id === undefined ? -1 : id;
    }

    // Whether the screen's workspace is covered: a fullscreen window, or any
    // tiled (non-floating) window over the wallpaper. Floating windows don't
    // count: they leave the wallpaper visible around them.
    function covered(screen) {
        const id = workspaceFor(screen);
        if (id < 0)
            return false;
        return windowList.some(w => w.workspace?.id === id && (!w.floating || (w.fullscreen ?? 0) > 0));
    }

    function refresh() {
        if (!available)
            return;
        monitors.running = true;
        clients.running = true;
    }

    Component.onCompleted: refresh()

    // Hyprland's socket events aren't read here, so the snapshots are
    // refreshed on a slow poll. Only while Hyprland is running.
    Timer {
        running: root.available
        interval: 2000
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: monitors
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const map = {};
                    for (const m of JSON.parse(text))
                        map[m.name] = m.activeWorkspace?.id ?? -1;
                    root.activeWorkspaces = map;
                } catch (e) {
                    console.warn("hyprctl monitors:", e);
                }
            }
        }
    }

    Process {
        id: clients
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.windowList = JSON.parse(text);
                } catch (e) {
                    console.warn("hyprctl clients:", e);
                }
            }
        }
    }
}
