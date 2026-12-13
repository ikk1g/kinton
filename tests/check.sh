#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
for file in setup install.sh bin/kinton scripts/{backend,platform.sh,deps.sh,wallpaper-still,wallpaper-apply}; do bash -n "$file"; done
source scripts/platform.sh
(
    unset KINTON_LANG LC_ALL LC_MESSAGES
    menu=$(LANG=es_ES.UTF-8 ./setup <<<0)
    [[ $menu == *"SELECTOR DE FONDOS"* && $menu == *"Diagnóstico"* ]]
    menu=$(LANG=es_ES.UTF-8 LC_MESSAGES=en_US.UTF-8 ./setup <<<0)
    [[ $menu == *"WALLPAPER PICKER"* && $menu == *"Diagnostics"* ]]
    menu=$(LC_ALL=es_ES.UTF-8 LC_MESSAGES=en_US.UTF-8 ./setup <<<0)
    [[ $menu == *"Salir"* ]]
    menu=$(LC_ALL=C KINTON_LANG=es_MX ./setup <<<0)
    [[ $menu == *"Salir"* ]]
    menu=$(LC_ALL=C ./setup <<<0)
    [[ $menu == *"Quit"* ]]
    menu=$(KINTON_LANG=fr_FR ./setup <<<0)
    [[ $menu == *"Quit"* ]]
)
echo 'OK · idiomas del instalador'
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp XDG_CONFIG_HOME=$tmp/.config XDG_DATA_HOME=$tmp/.local/share
unset NIRI_CONFIG UMBRIEL_SOCKET HYPRLAND_INSTANCE_SIGNATURE NIRI_SOCKET XDG_SESSION_DESKTOP
for os in arch void nixos; do
    for wm in hyprland niri mango umbriel; do
        [[ $(detect_os "$os") == "$os" ]]
        [[ $(XDG_CURRENT_DESKTOP="${wm^^}" detect_wm) == "$wm" ]]
    done
done
[[ $(detect_os d77void void) == void ]]
[[ $(detect_os cachyos 'arch linux') == arch ]]
[[ $(detect_os debian) == unknown ]]
[[ $(XDG_CURRENT_DESKTOP="" NIRI_SOCKET=abc detect_wm) == niri ]]
echo 'OK · detección'
mkdir -p "$tmp/bin" "$tmp/.config/kinton"
export PATH="$tmp/bin:$PATH"
cat > "$tmp/bin/mock" <<'MOCK'
#!/usr/bin/env bash
case "$ACTIVE:${0##*/}:$*" in
    "dms:dms:ipc call wallpaper get"|"noctalia:noctalia:msg wallpaper-get") echo "$WALL" ;;
    "dms:dms:ipc call wallpaper set $WALL") [[ $# == 5 ]] ;;
    "noctalia:noctalia:msg wallpaper-set $WALL") [[ $# == 3 ]] ;;
    "noctalia4:qs:-c noctalia-shell ipc call wallpaper get all") jq -n --arg p "$WALL" '{DP1:$p}' ;;
    "noctalia4:qs:-c noctalia-shell ipc call wallpaper set $WALL all") [[ $# == 8 ]] ;;
    "inir:qs:-p $XDG_CONFIG_HOME/quickshell/inir ipc show") echo ok ;;
    *) exit 1 ;;
esac
MOCK
chmod +x "$tmp/bin/mock"
for name in dms noctalia qs; do ln -s mock "$tmp/bin/$name"; done
inir="$XDG_CONFIG_HOME/quickshell/inir/scripts"
mkdir -p "$inir"/{colors,lib}
echo '[[ $1 == --image && $2 == "$WALL" && $# == 2 ]]' > "$inir/colors/switchwall.sh"
echo 'inir_config_file() { echo "$HOME/config.json"; }' > "$inir/lib/config-path.sh"
export WALL="$tmp/My pictures/Fran's (1).jpg"
jq -n --arg p "$WALL" '{background:{wallpaperPath:$p}}' > "$HOME/config.json"
unset OMARCHY_PATH
export ACTIVE
for ACTIVE in dms noctalia noctalia4 inir standalone; do
    [[ $(detect_backend) == "$ACTIVE" ]]
    if [[ $ACTIVE != standalone ]]; then
        [[ $(scripts/backend "$ACTIVE" get) == "$WALL" ]]
        scripts/backend "$ACTIVE" set "$WALL"
    fi
done
echo 'OK · protocolos simulados'
python3 - <<'PY'
from scripts import integrate as app
import json,shutil,subprocess
from pathlib import Path
for wm in ("mango","hyprland","lua","niri","umbriel"):
    text={"niri":"binds {\n Mod+T { spawn \"kitty\"; }\n}\n",
          "umbriel":'[general]\nautostart = ["kitty"]\n[keybinds]\n"Mod+T" = "spawn kitty"\n'}.get(wm,"")
    result=app.render(wm,text,True)
    assert result.count("toggle")==1 and result.count("daemon")==1
    assert "daemon" not in app.render(wm,text,False)
    if wm=="niri" and shutil.which("niri"):
        path=app.home/"test.kdl"
        path.write_text(result)
        subprocess.run(["niri","validate","--config",str(path)],check=True)
    if wm=="lua" and shutil.which("luac"):
        subprocess.run(["luac","-p","-"],input=result,text=True,check=True)
path=app.config/"hypr/hyprland.conf"
path.parent.mkdir()
path.write_text("bind = SUPER, T, exec, kitty\n")
app.main("hyprland","1")
assert "Icon=kinton\n" in (app.data/"applications/kinton.desktop").read_text()
assert (app.data/"icons/hicolor/512x512/apps/kinton.png").read_bytes() == Path("assets/kinton.png").read_bytes()
first=path.read_text()
settings=app.config/"kinton/settings.json"
settings.write_text('{"wallpaperDir":"/custom"}')
app.main("hyprland","1")
assert path.read_text()==first and first.count("toggle")==1
assert json.loads(settings.read_text())["wallpaperDir"]=="/custom"
path.write_text("bind = SUPER ALT, W, exec, kitty\n")
app.main("hyprland","1")
assert "kinton" not in path.read_text()
print("OK · configuración, reinstalación y conflictos")
PY

# A fresh Mango install and an upgrade from a custom Kinton shortcut.
export KINTON_BACKEND=dms KINTON_DMS_WEBP=1
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/mmsg"
chmod +x "$tmp/bin/mmsg"
python3 - <<'PY'
from scripts import integrate as app
path = app.config / "mango/config.conf"
path.parent.mkdir()
src = app.config / "kinton/plugins/imageformats/libqwebp.so"
src.parent.mkdir(parents=True)
src.write_bytes(b"fixture")
target = app.data / "qt6-webp/plugins/imageformats/libqwebp.so"
original = "exec_once=dms run\n"
path.write_text(original)
app.main("mango", "0")
assert path.read_text() == original and not target.exists()
app.main("mango", "1")
assert target.read_bytes() == src.read_bytes()
assert any(p.read_text() == original for p in (app.config/"kinton/backups").glob("mango-*"))
first = path.read_text()
assert first.count("QT_PLUGIN_PATH=") == 1 and first.count(" toggle") == 1
app.main("mango", "1")
assert first == path.read_text()
shortcut = f"bind=SUPER,w,spawn,{app.exe} toggle\n"
path.write_text(original + shortcut)
src.write_bytes(b"updated")
app.main("mango", "1")
assert path.read_text().endswith(shortcut) and path.read_text().count(" toggle") == 1
assert target.read_bytes() == b"updated"
path.write_text("exec_once=dms run --hidden\n")
try:
    app.share_webp()
except ValueError:
    assert path.read_text() == "exec_once=dms run --hidden\n"
else:
    raise AssertionError("Unexpected change to custom startup")
print("OK · WebP, Mango, DMS")
PY
