pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import qs.settings

// The wallpaper, drawn by Quickshell itself (modules/wallpaper/WallpaperLayer)
// instead of a separate daemon. `set()` starts the transition on every screen
// and runs scripts/wallpaper-apply: ~/.cache/kinton/current_wallpaper_source points at
// the file, ~/.cache/kinton/current_wallpaper at a still of it (the lock screens and
// the Themes panel read that).
//
// With a wallpaper command set (the picker's settings, e.g. `swww img {}`)
// another program draws the wallpaper instead: WallpaperLayer makes no
// windows, and `set()` runs the command with the file in place of `{}`.
//
// kinton defaults to Omarchy's command, `omarchy-wallpaper-set {}`: it puts
// the picture up through `omarchy theme bg set` and derives a theme from its
// palette with matugen (see scripts/omarchy-wallpaper-set).
//
// `qs ipc call wallpaper set <path>` and scripts/setwall end up here too.
Singleton {
    id: root

    // The wallpaper folder (the picker's setting), as an absolute path.
    readonly property string dir: expandHome(SettingsConfig.wallpaperDir).replace(/\/+$/, "") || Quickshell.env("HOME") + "/Pictures/Wallpapers"
    readonly property string link: Quickshell.env("HOME") + "/.cache/kinton/current_wallpaper"
    readonly property string sourceLink: Quickshell.env("HOME") + "/.cache/kinton/current_wallpaper_source"
    // Omarchy's own record of the wallpaper on screen (its shell draws it and
    // points this link at the file). Read at startup when there is no cache
    // link, so the picker opens on the card that is up.
    readonly property string omarchyLink: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/current/background"

    // The wallpaper command ("" when Quickshell draws the wallpaper).
    readonly property string command: SettingsConfig.wallpaperCommand.trim()
    readonly property bool external: command !== ""
    readonly property bool managed: SettingsConfig.managed && command === SettingsConfig.defaultCommand
    // Why the last run of the command failed ("" when it didn't).
    property string commandError: ""

    // Each run of the command: ok, or not with the reason.
    signal commandFinished(bool ok, string message)

    // Absolute path of the wallpaper on screen ("" until the link is read).
    property string current: ""
    // Bumped on every change; layers run their transition on it.
    property int serial: 0
    property bool ready: false
    // The wallpaper drawn on screen, its transition over (WallpaperLayer
    // sets it): a card chosen in the picker grows into the wallpaper, and
    // the picker waits for this before it fades away over it.
    property string drawn: ""
    // The screen (its name) the picker covers while a chosen card grows
    // into the wallpaper: the wallpaper there changes without a transition,
    // which no one would see and which would cost the card its frames.
    property string pickerCovers: ""

    signal changed(string path)

    // What a file is drawn as: "video", "animated" (GIF/WebP, which may
    // still be one frame) or "image".
    function kind(path) {
        const p = String(path ?? "").toLowerCase();
        if (/\.(mp4|webm|mkv|mov|m4v)$/.test(p))
            return "video";
        if (/\.(gif|webp)$/.test(p))
            return "animated";
        return "image";
    }

    // "~" and "~/…" to absolute paths.
    function expandHome(path) {
        const p = String(path ?? "").trim();
        if (p === "~" || p.startsWith("~/"))
            return Quickshell.env("HOME") + p.substring(1);
        return p;
    }

    // A path the other way round, for showing.
    function tildeHome(path) {
        const home = Quickshell.env("HOME");
        return path === home || path.startsWith(home + "/") ? "~" + path.substring(home.length) : path;
    }

    function resolve(path) {
        let p = expandHome(String(path ?? "").trim().replace(/^file:\/\//, ""));
        if (p.length > 0 && !p.startsWith("/"))
            p = dir + "/" + p;
        return p;
    }

    function set(path) {
        const p = resolve(path);
        if (!p)
            return;
        current = p;
        serial++;
        changed(p);
        if (external)
            runCommand(p);
        // The desktop shell manages its own palette and wallpaper state.
        if (!managed)
            apply.exec([Quickshell.shellPath("scripts/wallpaper-apply"), p]);
    }

    // The command as a script taking the file as $1: each `{}` becomes it,
    // quoted for wherever the `{}` stands (bare, in "…" or in '…'), and with
    // no `{}` the file goes last.
    function fileInCommand(cmd) {
        let out = "";
        let quote = "";
        let found = false;
        for (let i = 0; i < cmd.length; i++) {
            const c = cmd[i];
            if (c === "{" && cmd[i + 1] === "}") {
                found = true;
                i++;
                out += quote === "'" ? "'\"$1\"'" : quote === "\"" ? "$1" : "\"$1\"";
                continue;
            }
            if (c === "\\" && quote !== "'") {
                out += c + (cmd[i + 1] ?? "");
                i++;
                continue;
            }
            if (quote === "" && (c === "'" || c === "\""))
                quote = c;
            else if (c === quote)
                quote = "";
            out += c;
        }
        return found ? out : out + ' "$1"';
    }

    // Runs the wallpaper command on a file (see fileInCommand). A command still
    // running after two seconds is taken for a daemon (swaybg, mpvpaper) and
    // left running on its own; one that ends sooner reports how it went.
    function runCommand(path) {
        if (!external || !path)
            return;
        if (managed) {
            if (managedRun.running) {
                pendingPath = path;
                return;
            }
            managedRun.exec([Quickshell.shellPath("scripts/backend"), SettingsConfig.backend, "set", path]);
            return;
        }
        const cmd = fileInCommand(command);
        // Prints "<exit code>\t<last line of its errors>" when it's done.
        const script = 'err=$(mktemp)\n'
            + '{ ' + cmd + '\n} </dev/null >/dev/null 2>"$err" &\n'
            + 'pid=$!\n'
            + 'for i in $(seq 20); do kill -0 $pid 2>/dev/null || break; sleep 0.1; done\n'
            + 'if kill -0 $pid 2>/dev/null; then code=0; else wait $pid; code=$?; fi\n'
            + 'printf "%s\\t%s" "$code" "$(grep . "$err" | tail -n 1)"; rm -f "$err"\n';
        commandRun.exec(["sh", "-c", script, "sh", path]);
    }

    // A shell may take several seconds to regenerate its theme. Wait for
    // the real exit status and keep only the latest queued selection.
    property string pendingPath: ""
    Process {
        id: managedRun
        stderr: StdioCollector { id: errors }
        onExited: (code, status) => {
            if (root.pendingPath) {
                const next = root.pendingPath;
                root.pendingPath = "";
                Qt.callLater(() => root.runCommand(next));
                return;
            }
            root.commandError = code === 0 ? "" : errors.text.trim() || "exit code " + code;
            if (code !== 0)
                console.warn("Kinton:", root.commandError);
            root.commandFinished(code === 0, root.commandError);
        }
    }

    Process {
        id: commandRun
        stdout: StdioCollector {
            onStreamFinished: {
                const tab = text.indexOf("\t");
                const code = parseInt(text.substring(0, tab));
                const ok = code === 0;
                root.commandError = ok ? "" : text.substring(tab + 1).trim() || "exit code " + code;
                if (!ok)
                    console.warn("wallpaper command:", root.commandError);
                root.commandFinished(ok, root.commandError);
            }
        }
    }

    Process {
        id: apply
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim())
                    console.warn("wallpaper:", text.trim());
            }
        }
    }

    // What was on screen last session: the still's link (from before videos
    // had their own), the source link, or Omarchy's own record. Omarchy is
    // what draws the wallpaper when its command is in use, so its link is
    // the one that is right after a theme switch there.
    Process {
        readonly property bool configured: SettingsConfig.loaded || SettingsConfig.settingsMissing
        onConfiguredChanged: if (configured && !root.ready) Qt.callLater(startRestore)
        Component.onCompleted: if (configured) Qt.callLater(startRestore)
        function startRestore() {
            if (!root.ready && !running)
                running = true;
        }
        command: root.managed ? [Quickshell.shellPath("scripts/backend"), SettingsConfig.backend, "get"] : ["sh", "-c", "for l in \"$1\" \"$2\" \"$3\"; do [ -e \"$l\" ] && exec readlink -f \"$l\"; done",
            "sh", root.sourceLink, root.link, root.omarchyLink]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.current) {
                    root.current = text.trim();
                    // Tools that don't remember (swaybg, hyprpaper) get
                    // last session's wallpaper back.
                    if (!root.managed)
                        root.runCommand(root.current);
                }
                root.ready = true;
            }
        }
    }
}
