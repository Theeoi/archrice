#!/usr/bin/env bash
set -euo pipefail

source /usr/local/lib/battery-utils.sh

readonly STATE_FILE="/run/framework-charge.state"
readonly LOCK_FILE="/run/framework-charge.lock"
readonly DEFAULT_LIMIT=80

set_charge_limit() {
    /usr/sbin/framework_tool --charge-limit "$1"
}

manage_charge_limit() (
    flock -x 9

    local state percentage time_to_empty
    local charge_mode="unset"

    [[ -f "$STATE_FILE" ]] && charge_mode=$(<"$STATE_FILE")

    case "${1:-check}" in
    full)
        read -r state percentage time_to_empty < <(
            read_battery
        ) || return 1

        set_charge_limit 100

        if ((percentage >= DEFAULT_LIMIT)); then
            echo awaiting_discharge >"$STATE_FILE"
        else
            echo awaiting_charge >"$STATE_FILE"
        fi
        ;;

    reset)
        set_charge_limit "$DEFAULT_LIMIT"
        echo default >"$STATE_FILE"
        ;;

    check)
        if [[ "$charge_mode" == "unset" ]]; then
            set_charge_limit "$DEFAULT_LIMIT"
            echo default >"$STATE_FILE"
            return
        fi

        [[ "$charge_mode" == "default" ]] && return 0

        read -r state percentage time_to_empty < <(
            read_battery
        ) || return 0

        case "$charge_mode" in
        awaiting_charge)
            if ((percentage >= DEFAULT_LIMIT)); then
                echo awaiting_discharge >"$STATE_FILE"
            fi
            ;;
        awaiting_discharge)
            if ((percentage < DEFAULT_LIMIT)); then
                set_charge_limit "$DEFAULT_LIMIT"
                echo default >"$STATE_FILE"
            fi
            ;;
        esac
        ;;
    esac
) 9>"$LOCK_FILE"

case "${1:-monitor}" in
monitor)
    monitor_battery manage_charge_limit
    ;;
full | reset)
    manage_charge_limit "$1"
    ;;
*)
    echo "Usage: $0 {monitor|full|reset}" >&2
    exit 1
    ;;
esac
