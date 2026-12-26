
#!/bin/bash

export LC_ALL=C

BASE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

mkdir -p "$BASE"/{logs,reports,state} || exit 1

# Terminal colors

RED= GREEN= YELLOW= CYAN= RESET=

if [[ -t 1 ]]; then
    RED=$'\e[31m'
    GREEN=$'\e[32m'
    YELLOW=$'\e[33m'
    CYAN=$'\e[36m'
    RESET=$'\e[0m'
fi

# Load project modules

source "$BASE/monitor.sh"
source "$BASE/tools.sh"

# Load configuration

source "$BASE/sysguard.conf" || exit 1

# Validate settings

for n in CPU_LIMIT RAM_LIMIT DISK_LIMIT; do

    if [[ ! ${!n} =~ ^(0|[1-9][0-9]?)$|^100$ ]]; then
        log ERROR "Invalid $n"
        echo "Invalid $n"
        exit 1
    fi

done

if [[ ! $COOLDOWN =~ ^(0|[1-9][0-9]{0,5})$ || ! $LOAD_LIMIT =~ ^[0-9]+([.][0-9]+)?$ ]]; then
    log ERROR 'Invalid cooldown or load limit'
    echo 'Invalid configuration'
    exit 1
fi

# Command line mode

case ${1:-} in

    --check)
        check
        exit
        ;;

    --report)
        report
        exit
        ;;

    '')
        ;;

    *)
        echo 'Usage: ./sysguard.sh [--check|--report]'
        exit 1
        ;;

esac

trap 'echo; exit 0' INT

# Main menu

while true; do

    clear

    printf '%b========== SYSGUARD v1.0 ==========\nLINUX SYSTEM HEALTH MONITOR%b\n' "$CYAN" "$RESET"

    dashboard

    cat <<'MENU'
-----------------------------------
01 System Information
02 Live Dashboard
03 CPU Monitoring
04 RAM & Swap Monitoring
05 Disk Monitoring
06 Process Monitoring
07 Network Monitoring
08 Uptime & Active Users
09 Run Health Check
10 View System Logs
11 Generate Health Report
12 Automatic Monitoring
13 Settings
00 Exit
MENU

    read -rp 'Select an option: ' choice || break

    case $choice in

        1|01)
            info
            ;;

        2|02)
            while true; do
                clear
                dashboard
                read -rt 3 -p 'Enter to return, or wait for refresh: ' && break
            done
            ;;

        3|03)
            collect
            bar CPU "$CPU"
            echo "Load: $LOAD"
            ;;

        4|04)
            free -h
            ;;

        5|05)
            df -h /
            ;;

        6|06)
            processes
            ;;

        7|07)
            network
            ;;

        8|08)
            uptime -p
            who
            ;;

        9|09)
            check
            ;;

        10)
            if [[ -f $BASE/logs/system.log ]]; then
                tail -n 30 "$BASE/logs/system.log"
            else
                echo 'No logs yet'
            fi
            ;;

        11)
            report
            ;;

        12)
            read -rp '1 Enable / 2 Disable / 3 View: ' opt

            case $opt in
                1) cron_setup enable;;
                2) cron_setup disable;;
                3) crontab -l;;
                *) echo 'Invalid option';;
            esac
            ;;

        13)
            cat "$BASE/sysguard.conf"
            echo 'Edit sysguard.conf and restart to change settings.'
            ;;

        0|00)
            echo 'Goodbye!'
            break
            ;;

        *)
            echo 'Invalid option'
            ;;

    esac

    read -rp 'Press Enter to return...' || break

done

