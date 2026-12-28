#!/usr/bin/env bash
# JokerToolkit - 15 small Linux system tools in one
set -u
VERSION="1.0.0"

if [[ -t 1 ]]; then
    G=$'\e[32m'; C=$'\e[36m'; Y=$'\e[33m'; R=$'\e[31m'; N=$'\e[0m'
else
    G=""; C=""; Y=""; R=""; N=""
fi

title() { printf '\n%s== %s ==%s\n' "$C" "$1" "$N"; }
err()   { printf '%s[!] %s%s\n' "$R" "$1" "$N" >&2; }
have()  { command -v "$1" >/dev/null 2>&1; }
need()  { have "$1" || { err "'$1' command nahi mila. Pehle install karo."; return 1; }; }

t_sysinfo() {
    title "System Info"
    local os="Unknown"
    [[ -r /etc/os-release ]] && os=$(. /etc/os-release && echo "${PRETTY_NAME:-Linux}")
    echo "OS      : $os"
    echo "Kernel  : $(uname -r)"
    echo "Arch    : $(uname -m)"
    echo "Host    : $(uname -n)"
    echo "Shell   : ${SHELL:-unknown}"
    have uptime && echo "Uptime  : $(uptime -p 2>/dev/null || uptime)"
}

t_cpu() {
    title "CPU Info"
    echo "Model : $(awk -F': ' '/model name/{print $2; exit}' /proc/cpuinfo)"
    echo "Cores : $(nproc)"
    echo "Load  : $(cut -d' ' -f1-3 /proc/loadavg) (1, 5, 15 min)"
}

t_memory() {
    title "Memory Usage"
    need free && free -h
}

t_disk() {
    title "Disk Usage"
    df -h -x tmpfs -x devtmpfs 2>/dev/null || df -h
}

t_bigfiles() {
    title "Top 10 Big Files"
    local dir="${1:-$HOME}"
    [[ -d "$dir" ]] || { err "Folder nahi mila: $dir"; return 1; }
    echo "Scanning: $dir"
    find "$dir" -xdev -type f -printf '%s\t%p\n' 2>/dev/null |
        sort -rn | head -n 10 |
        awk -F'\t' '{printf "%10.1f MB  %s\n", $1/1048576, $2}'
}

t_processes() {
    title "Top 10 Processes (by memory)"
    need ps && ps -eo pid,user,%cpu,%mem,comm --sort=-%mem | head -n 11
}

t_network() {
    title "Network Info"
    need ip || return 1
    ip -brief address
    echo
    echo "Default route:"
    ip route show default
    echo
    echo "DNS servers:"
    awk '/^nameserver/{print "  " $2}' /etc/resolv.conf 2>/dev/null
}

t_ports() {
    title "Listening Ports (is machine par)"
    need ss || return 1
    ss -tuln
}

t_services() {
    title "Failed Services"
    need systemctl || return 1
    systemctl --failed --no-pager 2>/dev/null || err "systemd available nahi hai."
}

t_battery() {
    title "Battery Status"
    local found=0 bat
    for bat in /sys/class/power_supply/BAT*; do
        [[ -r "$bat/capacity" ]] || continue
        found=1
        echo "$(basename "$bat"): $(cat "$bat/capacity")% ($(cat "$bat/status"))"
    done
    (( found )) || echo "Battery nahi mili (desktop ya VM ho sakta hai)."
}

t_users() {
    title "Users"
    echo "Current user : $(id -un)"
    echo "Groups       : $(id -Gn)"
    echo
    echo "Login wale accounts:"
    awk -F: '$7 !~ /(nologin|false|sync)$/ {print "  " $1 " -> " $7}' /etc/passwd
    echo
    echo "Abhi logged in:"
    have who && who
}

t_hash() {
    title "File Checksum"
    local file="${1:-}"
    [[ -n "$file" ]] || read -rp "File path: " file
    [[ -f "$file" ]] || { err "File nahi mili: $file"; return 1; }
    echo "SHA256: $(sha256sum < "$file" | cut -d' ' -f1)"
    echo "SHA1  : $(sha1sum   < "$file" | cut -d' ' -f1)"
    echo "MD5   : $(md5sum    < "$file" | cut -d' ' -f1)"
}

t_password() {
    title "Password Generator"
    local len="${1:-16}"
    if ! [[ "$len" =~ ^[0-9]{1,3}$ ]] || (( 10#$len < 8 || 10#$len > 128 )); then
        err "Length 8 se 128 ke beech do."
        return 1
    fi
    len=$((10#$len))
    tr -dc 'A-Za-z0-9!@#$%^&*_+=-' < /dev/urandom | head -c "$len"
    echo
}

t_backup() {
    title "Folder Backup"
    local src="${1:-}"
    [[ -n "$src" ]] || read -rp "Kis folder ka backup? " src
    [[ -d "$src" ]] || { err "Folder nahi mila: $src"; return 1; }
    src=$(realpath "$src")
    [[ "$src" != "/" ]] || { err "Poore / ka backup allowed nahi."; return 1; }
    local out
    out="$PWD/$(basename "$src")_$(date +%Y%m%d_%H%M%S).tar.gz"
    case "$out" in
        "$src"/*) err "Backup folder ke bahar se chalao."; return 1 ;;
    esac
    if (umask 077; tar -czf "$out" -C "$(dirname "$src")" -- "$(basename "$src")"); then
        echo "${G}Backup ban gaya:${N} $out"
    else
        err "Backup fail ya adhoora hai."
        return 1
    fi
}

t_report() {
    local out="system_report_$(date +%Y%m%d_%H%M%S).txt"
    (
        umask 077
        G=""; C=""; Y=""; R=""; N=""
        echo "JokerToolkit Report - $(date)"
        t_sysinfo; t_cpu; t_memory; t_disk; t_processes; t_network; t_ports
    ) > "$out" 2>&1
    echo "${G}Report save ho gayi:${N} $out"
    echo "${Y}Note:${N} isme IP aur username ho sakte hain, public share karne se pehle check karo."
}

NAMES=(sysinfo cpu memory disk bigfiles processes network ports services battery users hash password backup report)
DESCS=("System info" "CPU info" "Memory usage" "Disk usage" "Big files finder" "Top processes"
       "Network info" "Listening ports" "Failed services" "Battery status" "User accounts"
       "File checksum" "Password generator" "Folder backup" "Full system report")

usage() {
    echo "JokerToolkit v$VERSION"
    echo "Usage: $0 [tool] [argument]"
    echo "Bina tool ke chalao to menu khulega."
    echo
    local i
    for i in "${!NAMES[@]}"; do
        printf '  %-10s %s\n' "${NAMES[$i]}" "${DESCS[$i]}"
    done
}

menu() {
    local choice i
    while true; do
        printf '\n%sJokerToolkit v%s%s\n' "$G" "$VERSION" "$N"
        for i in "${!NAMES[@]}"; do
            printf ' %2d) %s\n' $((i + 1)) "${DESCS[$i]}"
        done
        echo "  0) Exit"
        read -rp "Choose: " choice || break
        [[ "$choice" == "0" ]] && break
        if [[ "$choice" =~ ^[1-9][0-9]?$ ]] && (( choice <= ${#NAMES[@]} )); then
            "t_${NAMES[$((choice - 1))]}"
            read -rp "Enter dabao..." _ || break
        else
            err "Galat option."
        fi
    done
}

main() {
    [[ $# -eq 0 ]] && { menu; return; }
    local cmd="$1" name
    shift
    case "$cmd" in
        -h|--help) usage; return 0 ;;
        -v|--version) echo "$VERSION"; return 0 ;;
    esac
    for name in "${NAMES[@]}"; do
        [[ "$cmd" == "$name" ]] && { "t_$name" "$@"; return; }
    done
    err "Unknown tool: $cmd"
    usage
    return 1
}

main "$@"
