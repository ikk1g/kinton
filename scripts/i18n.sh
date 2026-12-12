# shellcheck shell=bash
# The installer must work before Python and gettext are installed.
locale_name=${KINTON_LANG:-${LC_ALL:-${LC_MESSAGES:-${LANG:-C}}}}
case ${locale_name,,} in
    es|es[_@.-]*) KINTON_LANG=es ;;
    *) KINTON_LANG=en ;;
esac
export KINTON_LANG

msg() {
    if [[ $KINTON_LANG == es ]]; then printf '%s\n' "$2"
    else printf '%s\n' "$1"; fi
}
