pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

// The picker's settings, kept in settings.json next to this config. The
// folder, command, API key and the chosen card's animation are set from the
// picker's gear; the Wallhaven filters from its chips; the live preview
// from its play button.
Singleton {
    id: root

    // The launcher probes active shells every time the daemon starts.
    readonly property string backend: Quickshell.env("KINTON_BACKEND") || "standalone"
    readonly property bool managed: ["dms", "noctalia", "noctalia4", "inir"].includes(backend)
    readonly property string defaultCommand: managed ? "backend " + backend + " set {}" : omarchy ? omarchyCommand : ""
    readonly property string omarchyCommand: "omarchy-wallpaper-set {}"
    readonly property string omarchyDir: "~/Pictures"

    readonly property bool omarchy: backend === "omarchy"

    property alias wallpaperDir: settingsAdapter.wallpaperDir
    property alias customCommand: settingsAdapter.wallpaperCommand
    readonly property string wallpaperCommand: wallpaperCommandChosen ? customCommand : defaultCommand
    property alias wallpaperCommandChosen: settingsAdapter.wallpaperCommandChosen
    property alias wallpaperLivePreview: settingsAdapter.wallpaperLivePreview
    property alias wallpaperAnimateChoice: settingsAdapter.wallpaperAnimateChoice
    property alias wallpaperScheme: settingsAdapter.wallpaperScheme
    property alias wallhavenApiKey: settingsAdapter.wallhavenApiKey
    property alias wallhavenCategories: settingsAdapter.wallhavenCategories
    property alias wallhavenPurity: settingsAdapter.wallhavenPurity
    property alias wallhavenSorting: settingsAdapter.wallhavenSorting
    property alias wallhavenOrder: settingsAdapter.wallhavenOrder
    property alias wallhavenTopRange: settingsAdapter.wallhavenTopRange
    property alias wallhavenAtleast: settingsAdapter.wallhavenAtleast
    property alias wallhavenRatios: settingsAdapter.wallhavenRatios

    // True once settings.json has been read; until then the properties above
    // hold their defaults.
    readonly property bool loaded: settingsFile.loaded
    // True when there's no settings.json yet, so a default command may be
    // chosen before the file is written.
    property bool settingsMissing: false

    Timer {
        id: writeTimer
        interval: 100
        onTriggered: settingsFile.writeAdapter()
    }

    Timer {
        id: reloadTimer
        interval: 100
        onTriggered: settingsFile.reload()
    }

    FileView {
        id: settingsFile
        path: Quickshell.shellPath("settings.json")
        watchChanges: true
        onFileChanged: reloadTimer.restart()
        onAdapterUpdated: writeTimer.restart()
        onLoadFailed: error => {
            if (error == FileViewError.FileNotFound) {
                root.settingsMissing = true;
                writeTimer.restart();
            }
        }

        adapter: JsonAdapter {
            id: settingsAdapter
            property string wallpaperDir: root.omarchy ? root.omarchyDir : "~/Pictures/Wallpapers"
            // "" = Quickshell draws the wallpaper; else e.g. "swww img {}"
            property string wallpaperCommand: ""
            // Set when the command field was applied, even emptied: the
            // user's choice, so the default hand-off stops replacing it.
            property bool wallpaperCommandChosen: false
            // Videos and animated pictures play in the preview
            property bool wallpaperLivePreview: false
            // The card set grows into the wallpaper (false: set straight
            // away, the deck stays open)
            property bool wallpaperAnimateChoice: true
            // Kept for compatibility with an upstream settings.json. kinton
            // derives its palette with matugen from the wallpaper itself, so
            // there is no scheme menu to fill this in.
            property string wallpaperScheme: ""
            property string wallhavenApiKey: ""
            property string wallhavenCategories: "111"
            property string wallhavenPurity: "100"
            property string wallhavenSorting: "toplist"
            property string wallhavenOrder: "desc"
            property string wallhavenTopRange: "1M"
            property string wallhavenAtleast: ""
            property string wallhavenRatios: ""
        }
    }
}
