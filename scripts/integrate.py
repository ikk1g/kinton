"""Install user launchers and a non-destructive compositor shortcut."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

home = Path.home()
config = Path(os.getenv("XDG_CONFIG_HOME") or home / ".config")
data = Path(os.getenv("XDG_DATA_HOME") or home / ".local/share")
exe = str(home / ".local/bin/kinton")
key = "Super+Alt+W"


def msg(en, es):
    return es if os.getenv("KINTON_LANG") == "es" else en


def desktop(path, action):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(f"""[Desktop Entry]
Type=Application
Name=Kinton
Comment=Wallpaper picker
Comment[es]=Selector de fondos de pantalla
Exec="{exe}" {action}
Icon=kinton
Terminal=false
Categories=Utility;
""")


def render(wm, text, standalone):
    startup = exe + " daemon"
    toggle = exe + " toggle"
    if wm == "umbriel":
        # Creating [keybinds] would disable Umbriel's built-in shortcuts.
        if not re.search(r"(?m)^\s*\[keybinds\]\s*$", text):
            raise ValueError(msg("Umbriel is using built-in shortcuts", "Umbriel usa sus atajos internos"))
        text = re.sub(r"(?m)^(\s*\[keybinds\][ \t]*)$",
                      lambda m: m[1]+f'\n# Kinton\n"{key}" = "spawn {toggle}"', text, count=1)
        if standalone:
            match = re.search(r"(?m)^\[general\][^\n]*\n([\s\S]*?)(?=^\[|\Z)", text)
            if not match:
                raise ValueError(msg("Missing [general]", "Falta [general]"))
            block = match[1]
            if re.search(r"(?m)^\s*autostart\s*=", block):
                block, count = re.subn(r"(?m)^([ \t]*autostart\s*=\s*\[)", lambda m:m[1]+f'"{startup}", ', block, count=1)
                if not count:
                    raise ValueError(msg("Cannot edit autostart", "autostart no editable"))
            else:
                block = f'autostart = ["{startup}"]\n' + block
            text = text[:match.start(1)] + block + text[match.end(1):]
        if sys.version_info >= (3, 11):
            import tomllib
            tomllib.loads(text)
        return text
    if wm == "niri":
        bind = f'    {key} {{ spawn "{exe}" "toggle"; }}'
        text, count = re.subn(r"(?m)^([ \t]*binds[ \t]*\{)",
                              lambda m: m[1]+"\n"+bind+"\n", text, count=1)
        if not count:
            text += "\nbinds {\n" + bind + "\n}\n"
        if standalone:
            text += f'\nspawn-at-startup "{exe}" "daemon"\n'
        return text
    lines = {
        "mango": (f"bind=SUPER+ALT,w,spawn,{toggle}", f"exec_once={startup}"),
        "hyprland": (f"bind = SUPER ALT, W, exec, {toggle}", f"exec-once = {startup}"),
        "lua": (f'hl.bind("SUPER + ALT + W", hl.dsp.exec_cmd("{toggle}"))',
                f'hl.on("hyprland.start", function() hl.exec_cmd("{startup}") end)'),
    }
    bind, start = lines[wm]
    marker = {"lua": "--"}.get(wm, "#")
    return text.rstrip()+f"\n\n{marker} Kinton\n"+bind+"\n"+(start+"\n" if standalone else "")


def integrate(wm, standalone):
    paths = {"mango":"mango/config.conf", "hyprland":"hypr/hyprland.conf",
             "lua":"hypr/hyprland.lua", "niri":"niri/config.kdl", "umbriel":"umbriel/config.toml"}
    if wm == "hyprland" and (config / paths["lua"]).exists():
        wm = "lua"
    path = config / paths[wm]
    if wm == "niri" and os.getenv("NIRI_CONFIG"):
        path = Path(os.environ["NIRI_CONFIG"])
    if not path.is_file() or path.is_symlink() or not os.access(path, os.W_OK):
        raise ValueError(msg(f"{path} is missing, linked or read-only", f"{path} ausente, enlazado o de solo lectura"))
    text = path.read_text()
    if exe+" toggle" in text or f'"{exe}" "toggle"' in text:
        print(msg(f"Shortcut already registered in {path}", f"Atajo ya registrado en {path}"))
        return
    if not re.fullmatch(r"[a-zA-Z0-9_./-]+", exe):
        raise ValueError(msg("The path requires special quoting", "La ruta necesita comillas especiales"))
    for p in path.parent.rglob("*"):
        if p.suffix in (".conf",".kdl",".toml",".lua") and p.is_file():
            for line in p.read_text(errors="ignore").lower().splitlines():
                if line.lstrip().startswith(("#","//","--")):
                    continue
                if re.search(r"(?:super|mod|mainmod)[ +\u0022.]*alt[ +,]+w\b|alt[ +]+(?:super|mod)[ +,]+w\b", line):
                    raise ValueError(msg(f"{key} may already be in use in {p}", f"{key} puede estar ocupado en {p}"))
    new = render(wm, text, standalone)
    backup = replace_config(path, text, new, wm)
    print(msg(f"Shortcut {key} · backup in {backup}", f"Atajo {key} · copia en {backup}"))


def replace_config(path, text, new, wm):
    backup = config / "kinton/backups" / (wm+"-"+str(time.time_ns()))
    backup.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(path, backup)
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as out:
        out.write(new)
    tmp = Path(out.name)
    try:
        shutil.copymode(path, tmp)
        if wm == "niri":
            subprocess.run(["niri","validate","--config",str(tmp)],check=True)
        if path.read_text() != text:
            raise ValueError(msg("The file changed during installation", "El archivo cambió durante la instalación"))
        tmp.replace(path)
        try:
            if wm == "umbriel":
                subprocess.run(["umbriel","config","validate"],check=True)
            elif wm == "mango":
                subprocess.run(["mmsg","dispatch","reload_config"],check=True)
        except (OSError, subprocess.CalledProcessError):
            shutil.copy2(backup,path)
            raise
    finally:
        tmp.unlink(missing_ok=True)
    return backup


def share_webp():
    path = config / "mango/config.conf"
    if path.is_symlink() or not os.access(path, os.W_OK):
        raise ValueError(msg("Cannot edit Mango startup", "No se puede editar el inicio de Mango"))
    text = path.read_text()
    plugins = data / "qt6-webp/plugins"
    launch = f"exec_once=env QT_PLUGIN_PATH={plugins} dms run"
    new = text
    if launch not in text.splitlines():
        new, count = re.subn(r"(?m)^[ \t]*exec_once[ \t]*=[ \t]*dms run[ \t]*$", launch, text)
        if count != 1:
            raise ValueError(msg("Check DMS startup in Mango", "Revisa el inicio de DMS en Mango"))
    source = config / "kinton/plugins/imageformats/libqwebp.so"
    target = plugins / "imageformats/libqwebp.so"
    target.parent.mkdir(parents=True, exist_ok=True)
    # Replace atomically. DMS may still have the previous library mapped.
    if not target.is_file() or source.read_bytes() != target.read_bytes():
        with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
            staged = Path(tmp) / target.name
            shutil.copy2(source, staged)
            staged.replace(target)
    if new != text:
        backup = replace_config(path, text, new, "mango")
        print(msg(f"DMS startup backup in {backup}", f"Copia del inicio de DMS en {backup}"))
        print(msg("Sign out and back in to enable WebP in DMS.",
                  "Cierra y vuelve a iniciar sesión para activar WebP en DMS."))


def main(wm, bind):
    folder = home / "Pictures/Wallpapers"
    if not folder.exists() and (home / "Pictures/wallpapers").is_dir():
        folder = home / "Pictures/wallpapers"
    folder.mkdir(parents=True, exist_ok=True)
    settings = config / "kinton/settings.json"
    if not settings.exists():
        settings.write_text(json.dumps({"wallpaperDir":"~/"+str(folder.relative_to(home))}))
    icon = data / "icons/hicolor/512x512/apps/kinton.png"
    icon.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(Path(__file__).resolve().parents[1] / "assets/kinton.png", icon)
    desktop(data/"applications/kinton.desktop", "toggle")
    # Refresh the user icon cache after upgrades without restarting the shell.
    if shutil.which("gtk-update-icon-cache"):
        subprocess.run(["gtk-update-icon-cache", "-q", "-f", "-t", str(data / "icons/hicolor")], check=False)
    if shutil.which("update-desktop-database"):
        subprocess.run(["update-desktop-database", str(data / "applications")], check=False)
    standalone = os.environ.get("KINTON_BACKEND") == "standalone"
    if bind == "1":
        try:
            if wm == "mango" and os.getenv("KINTON_DMS_WEBP") == "1" and os.getenv("KINTON_BACKEND") == "dms":
                share_webp()
            integrate(wm, standalone)
            return
        except (OSError, ValueError, subprocess.CalledProcessError) as err:
            print(msg(f"Warning: {err}. Use the Kinton launcher.", f"Aviso: {err}. Usa el lanzador Kinton."), file=sys.stderr)
    if standalone:
        desktop(config/"autostart/kinton.desktop", "daemon")


if __name__ == "__main__":
    main(*sys.argv[1:])
