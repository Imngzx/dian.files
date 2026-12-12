#!/usr/bin/env bash
# Toggle touchpad via sysfs inhibited attribute (runs as root via keyd)
# Sends desktop notification to user

# Find the touchpad device by name
TOUCHPAD_PATH=$(find /sys/devices -name "inhibited" -path "*input*" 2>/dev/null | while read f; do
    name_file="${f%/*}/name"
    if [[ -f "$name_file" ]] && grep -qi touchpad "$name_file"; then
        echo "$f"
        break
    fi
done | head -1)

if [[ -z "$TOUCHPAD_PATH" ]] || [[ ! -f "$TOUCHPAD_PATH" ]]; then
    logger -t "keyd-touchpad" "Touchpad inhibited file not found"
    exit 1
fi

CURRENT=$(cat "$TOUCHPAD_PATH")
if [[ "$CURRENT" = "0" ]]; then
    echo 1 > "$TOUCHPAD_PATH"
    logger -t "keyd-touchpad" "Touchpad disabled"
    STATE="disabled"
    ICON="touchpad-disabled"
else
    echo 0 > "$TOUCHPAD_PATH"
    logger -t "keyd-touchpad" "Touchpad enabled"
    STATE="enabled"
    ICON="touchpad-enabled"
fi

# Send notification to user alice
sudo -u alice \
    DISPLAY=:0 \
    DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
    notify-send -a "Touchpad" -i "$ICON" "Touchpad $STATE" 2>/dev/null || true