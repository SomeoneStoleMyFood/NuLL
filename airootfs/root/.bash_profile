if [ -x ~/.automated_script.sh ]; then
    ~/.automated_script.sh
fi

if [ "$(tty)" = "/dev/tty1" ] && [ -z "$WAYLAND_DISPLAY" ]; then
    export QT_QPA_PLATFORM=wayland
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    mkdir -p "$XDG_RUNTIME_DIR"
    chmod 700 "$XDG_RUNTIME_DIR"
    exec cage -s -- python3 /opt/null-installer/main.py --kiosk
fi
