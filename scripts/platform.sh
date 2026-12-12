# shellcheck shell=bash
# Shared by setup and the launcher. Inspect the active session, not installed binaries.
detect_os() {
    case " $1 ${2-} " in
        *" nixos "*) echo nixos ;;
        *" arch "*) echo arch ;;
        *" void "*|*" d77void "*) echo void ;;
        *) echo unknown ;;
    esac
}
detect_wm() {
    local desktop="${XDG_CURRENT_DESKTOP:-}:${XDG_SESSION_DESKTOP:-}"
    case ":${desktop,,}:" in
        *:hyprland:*) echo hyprland ;;
        *:niri:*) echo niri ;;
        *:mango:*|*:mangowm:*) echo mango ;;
        *:umbriel:*) echo umbriel ;;
        *)
            if [[ -n ${UMBRIEL_SOCKET:-} ]]; then echo umbriel
            elif [[ -n ${NIRI_SOCKET:-} ]]; then echo niri
            elif [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then echo hyprland
            elif [[ -n ${WAYLAND_DISPLAY:-} ]] && mmsg get version &>/dev/null; then echo mango
            else echo unknown; fi ;;
    esac
}
inir_root() {
    local root
    for root in "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/inir" "${INIR_SYSTEM_RUNTIME_DIR:-/usr/local/share/quickshell/inir}" /usr/share/quickshell/inir; do
        if [[ -f $root/scripts/colors/switchwall.sh ]] && timeout 2 qs -p "$root" ipc show &>/dev/null; then
            echo "$root"; return
        fi
    done
    return 1
}
detect_backend() {
    if timeout 2 dms ipc call wallpaper get &>/dev/null; then echo dms
    elif timeout 2 noctalia msg wallpaper-get &>/dev/null; then echo noctalia
    elif timeout 2 qs -c noctalia-shell ipc call wallpaper get all &>/dev/null; then echo noctalia4
    elif inir_root >/dev/null; then echo inir
    elif [[ -n ${OMARCHY_PATH:-} ]] && command -v omarchy &>/dev/null; then echo omarchy
    else echo standalone; fi
}
