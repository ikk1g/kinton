# shellcheck shell=bash
has_font() {
    fc-match -f '%{family}' 'Material Symbols Rounded' 2>/dev/null | grep -F 'Material Symbols Rounded' >/dev/null
}
install_deps() {
    : "${os:?}" "${cfg:?}" "${data:?}"
    local pkg tool pair font
    local -a missing=()
    if [[ $os == nixos ]]; then
        nix --extra-experimental-features 'nix-command flakes' build "path:$PWD/nix#runtime" --out-link "$cfg/runtime"
        export PATH="$cfg/runtime/bin:$PATH"
    else
        for pair in qs:quickshell matugen:matugen ffmpeg:ffmpeg curl:curl jq:jq fc-match:fontconfig python3:python3; do
            tool=${pair%:*}; pkg=${pair#*:}
            if [[ $os == arch && $pkg == python3 ]]; then pkg=python; fi
            command -v "$tool" >/dev/null || missing+=("$pkg")
        done
        if [[ $os == arch ]]; then
            for pkg in qt6-multimedia qt6-multimedia-ffmpeg qt6-imageformats; do
                pacman -Q "$pkg" &>/dev/null || missing+=("$pkg")
            done
            if ((${#missing[@]})); then sudo pacman -S --needed --noconfirm "${missing[@]}"; fi
        else
            xbps-query -p pkgver qt6-multimedia &>/dev/null || missing+=(qt6-multimedia)
            if ((${#missing[@]})); then sudo xbps-install -Sy "${missing[@]}"; fi
            if [[ ! -e /usr/lib/qt6/plugins/imageformats/libqwebp.so ]]; then
                void_webp
            fi
        fi
    fi
    if ! has_font; then
        mkdir -p "$data/fonts"
        font="$data/fonts/MaterialSymbolsRounded.ttf"
        curl -fLsS --retry 2 'https://raw.githubusercontent.com/google/material-design-icons/master/variablefont/MaterialSymbolsRounded%5BFILL%2CGRAD%2Copsz%2Cwght%5D.ttf' -o "$font.part"
        fc-query -f '%{family}' "$font.part" | grep -F 'Material Symbols Rounded' >/dev/null
        mv "$font.part" "$font"
        fc-cache "$data/fonts"
    fi
    has_font || { msg 'Fontconfig cannot find Material Symbols Rounded.' 'Fontconfig no reconoce Material Symbols Rounded.' >&2; return 1; }
}
# Extract only the matching WebP plugin from the signed XBPS repository index.
void_webp() (
    set -e
    local pkg=qt6-imageformats version arch repo sum qt tmp
    version=$(xbps-query -R -p pkgver "$pkg")
    qt=$(xbps-query -p pkgver qt6-base)
    qt=${qt#qt6-base-}
    [[ ${version%_*} == "qt6-imageformats-${qt%_*}" ]] || {
        msg 'Update Qt and qt6-imageformats together with XBPS.' 'Actualiza Qt y qt6-imageformats juntos con XBPS.' >&2; exit 1
    }
    arch=$(xbps-query -R -p architecture "$pkg")
    repo=$(xbps-query -R -p repository "$pkg")
    sum=$(xbps-query -R -p filename-sha256 "$pkg")
    local plugin="$cfg/plugins/imageformats/libqwebp.so"
    if [[ -s $plugin && -f $plugin.package && $(cat "$plugin.package") == "$sum" ]]; then
        exit 0
    fi
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    cd "$tmp"
    curl -fsSL --retry 2 "$repo/$version.$arch.xbps" -o pkg
    echo "$sum  pkg" | sha256sum -c -
    tar -xf pkg ./usr/lib/qt6/plugins/imageformats/libqwebp.so
    install -Dm755 usr/lib/qt6/plugins/imageformats/libqwebp.so "$plugin"
    echo "$sum" > "$plugin.package"
)
