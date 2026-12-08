#!/usr/bin/env bash

source /usr/local/lib/battery-utils.sh

readonly STATE_FILE="${XDG_RUNTIME_DIR}/battery-notification-state"

check_battery() {
    local state percentage time_to_empty last=""

    # Get battery status from UPower (through battery-utils.sh)
    read -r state percentage time_to_empty < <(
        read_battery
    ) || return 0

    # Reset the state if we are charging.
    # Don't do anything during undefined state
    case "$state" in
    charging | fully-charged | pending-charge)
        [[ -f "$STATE_FILE" ]] && rm -r "$STATE_FILE"
        return
        ;;
    discharging)
        ;;
    *)
        return
        ;;
    esac

    # Read the latest notification state
    [[ -f "$STATE_FILE" ]] && last=$(<"$STATE_FILE")

    # Define the notification levels and message
    local message="${time_to_empty:+Estimated time remaining: $time_to_empty}"

    if ((percentage <= 10)); then
        if [[ "$last" != "10" ]]; then
            if notify-send \
                --urgency=critical \
                "Battery is critically low (${percentage}%)" \
                "$message"; then
                printf '%s\n' 10 >"$STATE_FILE"
            fi
        fi
    elif ((percentage <= 25)); then
        if [[ -z "$last" ]]; then
            if notify-send \
                --app-name=battery-power-saver \
                --urgency=normal \
                "Battery is low (${percentage}%)" \
                "$message${message:+$'\n'}Click to enable Power Saver."; then
                printf '%s\n' 25 >"$STATE_FILE"
            fi
        fi
    fi
}

monitor_battery check_battery
