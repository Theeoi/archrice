#!/usr/bin/env bash

readonly BAT_DEVICE="/org/freedesktop/UPower/devices/DisplayDevice"

read_battery() {
    LC_ALL=C upower --show-info "$BAT_DEVICE" |
        awk '
            $1 == "state:" {
                state = $2
            }
            $1 == "percentage:" {
                gsub(/%/, "", $2)
                percentage = int($2)
            }
            $1 == "time" && $2 == "to" && $3 == "empty:" {
                sub(/^[[:space:]]*time to empty:[[:space:]]*/, "")
                time_to_empty = $0
            }
            END {
                if (state == "" || percentage == "")
                    exit 1

                print state, percentage, time_to_empty
            }
        '
}

monitor_battery() {
    local callback="$1"

    "$callback"

    while IFS= read -r _; do
        "$callback"
    done < <(LC_ALL=C upower --monitor)
}
