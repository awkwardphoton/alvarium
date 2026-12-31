# fix for screen readers
if grep -Fqa 'accessibility=' /proc/cmdline &> /dev/null; then
    setopt SINGLE_LINE_ZLE
fi

~/.automated_script.sh

# Alvarium: the installer window on the first console. Close it (or boot with
# alvarium.nogui) for the plain Arch live shell; alvarium-live-session reopens it.
if [[ "$(tty)" == /dev/tty1 && -z "${WAYLAND_DISPLAY:-}" ]] && ! grep -Fqa 'alvarium.nogui' /proc/cmdline; then
    alvarium-live-session
fi
