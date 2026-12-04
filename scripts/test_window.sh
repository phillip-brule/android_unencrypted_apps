#!/usr/bin/env bash
# Watch one installed app for port 80, then force-stop it.
# start does not install the app and does not open it.
set -euo pipefail

usage() {
    echo "usage: test_window.sh start|stop <package>" >&2
    exit 1
}

[ $# -eq 2 ] || usage
command_name="$1"
package="$2"

if ! [[ "$package" =~ ^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$ ]]; then
    echo "package id is not valid" >&2
    exit 1
fi

if command -v adb >/dev/null 2>&1; then
    ADB="adb"
elif [ -x "$HOME/Android/Sdk/platform-tools/adb" ]; then
    ADB="$HOME/Android/Sdk/platform-tools/adb"
else
    echo "adb was not found. Install Android Studio and use its platform-tools." >&2
    exit 1
fi

if ! "$ADB" get-state >/dev/null 2>&1; then
    echo "No emulator is connected. Boot the Play Store device from Android Studio first." >&2
    exit 1
fi

state_dir="${TMPDIR:-/tmp}/port80-survey/$package"
mkdir -p "$state_dir"

package_uid() {
    "$ADB" shell pm list packages -U "$package" | tr -d '\r' | sed -n 's/.*uid:\([0-9][0-9]*\).*/\1/p' | head -n 1
}

finish_watch() {
    local elapsed="$1"
    if [ -f "$state_dir/finished" ]; then
        return 0
    fi
    if [ -f "$state_dir/poller.pid" ]; then
        kill -- "-$(cat "$state_dir/poller.pid")" >/dev/null 2>&1 || kill "$(cat "$state_dir/poller.pid")" >/dev/null 2>&1 || true
    fi
    "$ADB" shell am force-stop "$package" >/dev/null 2>&1 || true
    printf '%s\n' "$elapsed" > "$state_dir/elapsed"
    : > "$state_dir/finished"
}

print_result() {
    local seen="false"
    if [ -s "$state_dir/hits" ]; then
        seen="true"
    fi
    echo "port80=$seen duration_sec=$(cat "$state_dir/elapsed")"
}

start_watch() {
    local uid
    uid="$(package_uid)"
    if [ -z "$uid" ]; then
        echo "$package is not installed" >&2
        exit 1
    fi
    if [ -f "$state_dir/poller.pid" ]; then
        kill -- "-$(cat "$state_dir/poller.pid")" >/dev/null 2>&1 || kill "$(cat "$state_dir/poller.pid")" >/dev/null 2>&1 || true
    fi
    rm -f "$state_dir/hits" "$state_dir/finished" "$state_dir/elapsed" "$state_dir/poller.pid"
    date +%s > "$state_dir/started"
    setsid bash -c '
        deadline=$(( $(date +%s) + 30 ))
        while [ "$(date +%s)" -lt "$deadline" ]; do
            "$1" shell cat /proc/net/tcp /proc/net/tcp6 /proc/net/udp /proc/net/udp6 2>/dev/null \
                | awk -v uid="$2" -v hitfile="$3/hits" '\''
                    $2 ~ /:0050$/ || $3 ~ /:0050$/ {
                        if ($8 == uid) print "1" >> hitfile
                    }
                '\'' || true
            sleep 0.2
        done
        "$1" shell am force-stop "$4" >/dev/null 2>&1 || true
        printf "%s\n" 30 > "$3/elapsed"
        : > "$3/finished"
    ' bash "$ADB" "$uid" "$state_dir" "$package" &
    echo $! > "$state_dir/poller.pid"
}

stop_watch() {
    if [ ! -f "$state_dir/started" ]; then
        echo "no watch is running for $package" >&2
        exit 1
    fi
    if [ ! -f "$state_dir/finished" ]; then
        local now started elapsed
        now="$(date +%s)"
        started="$(cat "$state_dir/started")"
        elapsed=$(( now - started ))
        if [ "$elapsed" -gt 30 ]; then
            elapsed=30
        fi
        finish_watch "$elapsed"
    fi
    print_result
}

case "$command_name" in
    start) start_watch ;;
    stop) stop_watch ;;
    *) usage ;;
esac
