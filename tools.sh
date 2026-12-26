
# Logging system

log() {
    printf '%s [%s] %s\n' "$(date '+%F %T')" "$1" "$2" >> "$BASE/logs/system.log"
}

# Alert and cooldown system

alert() {
    local name=$1 value=$2 limit=$3 now last=0 file

    file="$BASE/state/$name.last"
    now=$(date +%s)

    [[ -f $file ]] && read -r last < "$file"
    [[ $last =~ ^[0-9]+$ ]] || last=0

    log WARN "$name=$value limit=$limit"

    if (( now-last >= COOLDOWN )); then

        printf '%bALERT: %s = %s (limit %s)%b\n' "$RED" "$name" "$value" "$limit" "$RESET"

        echo "$now" > "$file"

    else
        echo "$name: alert suppressed by cooldown"
    fi
}

# Automatic health check

check() {
    local bad=0

    collect

    log INFO "CPU=$CPU RAM=$RAM DISK=$DISK SWAP=$SWAP LOAD=$LOAD"

    if (( CPU >= CPU_LIMIT )); then
        alert CPU "$CPU" "$CPU_LIMIT"
        bad=1
    fi

    if (( RAM >= RAM_LIMIT )); then
        alert RAM "$RAM" "$RAM_LIMIT"
        bad=1
    fi

    if (( DISK >= DISK_LIMIT )); then
        alert DISK "$DISK" "$DISK_LIMIT"
        bad=1
    fi

    if awk -v a="$LOAD" -v b="$LOAD_LIMIT" 'BEGIN {exit !(a>=b)}'; then
        alert LOAD "$LOAD" "$LOAD_LIMIT"
        bad=1
    fi

    if (( bad == 0 )); then
        echo 'All OK'
    fi
}

# Health report generator

report() {
    local file

    file=$(mktemp "$BASE/reports/health-$(date +%F-%H%M%S)-XXXXXX.txt") || return 1

    (
        RED= GREEN= YELLOW= RESET=

        echo 'SYSGUARD HEALTH REPORT'
        date
        info
        dashboard
        free -h
        df -h /
        processes
        who
        network

    ) > "$file"

    log INFO 'Health report generated'

    echo "Report saved: $file"
}

# Cron automation

cron_setup() {
    local action=$1 tmp

    if [[ ! $BASE =~ ^[a-zA-Z0-9_./-]+$ ]]; then
        echo 'Use a project path without spaces or special characters'
        return 1
    fi

    tmp=$(mktemp) || return 1

    crontab -l > "$tmp" 2>/dev/null || true

    sed -i '\|# SYSGUARD$|d' "$tmp"

    if [[ $action == enable ]]; then

        echo "*/5 * * * * /bin/bash $BASE/sysguard.sh --check >> $BASE/logs/cron.log 2>&1 # SYSGUARD" >> "$tmp"

    fi

    if crontab "$tmp"; then
        echo "Cron $action successful"
    else
        echo 'Cron update failed'
        log ERROR 'Cron update failed'
    fi

    rm -f "$tmp"
}

