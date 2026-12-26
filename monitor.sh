
# Resource collection

cpu_sample() {
    awk '/^cpu / {print $2+$3+$4+$5+$6+$7+$8+$9, $5+$6}' /proc/stat
}

collect() {
    read -r t1 i1 < <(cpu_sample)
    sleep 1
    read -r t2 i2 < <(cpu_sample)

    CPU=$(( t2>t1 ? 100*((t2-t1)-(i2-i1))/(t2-t1) : 0 ))

    RAM=$(awk '/^MemTotal:/ {t=$2} /^MemAvailable:/ {a=$2} END {printf "%d",100*(t-a)/t}' /proc/meminfo)

    SWAP=$(free -m | awk '/^Swap:/ {printf "%d", $2 ? 100*$3/$2 : 0}')

    DISK=$(df -P / | awk 'NR==2 {gsub(/%/,"",$5); print $5}')

    LOAD=$(awk '{print $1}' /proc/loadavg)
}

# Progress bar

bar() {
    local name=$1 value=$2 color=$GREEN status=HEALTHY i

    if (( value >= 90 )); then
        color=$RED
        status=CRITICAL
    elif (( value >= 70 )); then
        color=$YELLOW
        status=WARNING
    fi

    printf '%-6s %b[' "$name" "$color"

    for ((i=0;i<20;i++)); do
        if (( i < value/5 )); then
            printf '#'
        else
            printf '-'
        fi
    done

    printf '] %3d%% %-8s%b\n' "$value" "$status" "$RESET"
}

# System dashboard

dashboard() {
    collect

    printf 'Host: %s | Load: %s\n' "$(hostname)" "$LOAD"

    bar CPU "$CPU"
    bar RAM "$RAM"
    bar Disk "$DISK"
    bar Swap "$SWAP"
}

# System information

info() {
    hostname
    uname -sr
    grep '^PRETTY_NAME=' /etc/os-release
    uptime -p
}

# Process monitoring

processes() {
    ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 11

    echo 'Top memory processes:'

    ps -eo pid,comm,%cpu,%mem --sort=-%mem | head -n 11
}

# Network monitoring

network() {
    ip -brief address

    if ping -c 1 -W 2 1.1.1.1 >/dev/null 2>&1; then
        echo 'Ping reachable'
    else
        echo 'Ping failed (network or ICMP blocked)'
    fi
}

