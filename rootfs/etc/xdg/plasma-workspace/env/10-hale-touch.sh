# The on-screen keyboard takes about 180 MB, so it only runs on computers with a touch screen.
if grep -qs '^E:ID_INPUT_TOUCHSCREEN=1' /run/udev/data/c13:*; then
    case ":${XDG_CONFIG_DIRS}:" in
    *:/usr/share/hale/xdg-touch:*) ;;
    *:/usr/share/hale/xdg:*) XDG_CONFIG_DIRS=$(printf '%s' "$XDG_CONFIG_DIRS" | sed 's|/usr/share/hale/xdg|/usr/share/hale/xdg-touch:&|') ;;
    *) XDG_CONFIG_DIRS=/usr/share/hale/xdg-touch:${XDG_CONFIG_DIRS:-/etc/xdg} ;;
    esac
    export XDG_CONFIG_DIRS
fi
