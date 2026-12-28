#!/usr/bin/env bash
# Linux Hardening Check
# Read-only script that compares a Linux system to basic hardening settings.
# It does not change anything. Run with sudo so it can read every setting.

pass=0
warn=0
skip=0

print_pass() { echo "[PASS] $1"; pass=$((pass + 1)); }
print_warn() { echo "[WARN] $1"; warn=$((warn + 1)); }
print_skip() { echo "[SKIP] $1"; skip=$((skip + 1)); }

# "sshd -T" prints the settings the SSH server is really using
check_ssh() {
    local settings root_login password_login
    if ! command -v sshd >/dev/null; then
        print_skip "SSH server not found"
        return
    fi
    settings=$(sshd -T 2>/dev/null)
    if [ -z "$settings" ]; then
        print_skip "Could not read SSH settings (try sudo)"
        return
    fi

    root_login=$(echo "$settings" | awk '$1 == "permitrootlogin" {print $2}')
    if [ "$root_login" = "no" ]; then
        print_pass "SSH root login is disabled"
    else
        print_warn "SSH root login is set to '$root_login' (recommended: no)"
    fi

    password_login=$(echo "$settings" | awk '$1 == "passwordauthentication" {print $2}')
    if [ "$password_login" = "no" ]; then
        print_pass "SSH password login is disabled (keys only)"
    else
        print_warn "SSH allows password login (keys are safer)"
    fi
}

# Fedora uses firewalld, Ubuntu and Kali can use ufw
check_firewall() {
    if command -v firewall-cmd >/dev/null; then
        if firewall-cmd --state >/dev/null 2>&1; then
            print_pass "Firewall (firewalld) is running"
        else
            print_warn "firewalld is installed but not running"
        fi
    elif command -v ufw >/dev/null; then
        if [ "$EUID" -ne 0 ]; then
            print_skip "Checking ufw needs sudo"
        elif ufw status | grep -q "Status: active"; then
            print_pass "Firewall (ufw) is active"
        else
            print_warn "ufw is installed but not active"
        fi
    else
        print_warn "No firewalld or ufw firewall found"
    fi
}

# Only root should have user ID 0
check_root_accounts() {
    local extra
    extra=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | xargs)
    if [ -z "$extra" ]; then
        print_pass "Only root has user ID 0"
    else
        print_warn "Other accounts have root's user ID: $extra"
    fi
}

check_empty_passwords() {
    local empty
    if [ ! -r /etc/shadow ]; then
        print_skip "Checking for empty passwords needs sudo"
        return
    fi
    empty=$(awk -F: '$2 == "" {print $1}' /etc/shadow | xargs)
    if [ -z "$empty" ]; then
        print_pass "No accounts have an empty password"
    else
        print_warn "Accounts with an empty password: $empty"
    fi
}

# The last digit of the permissions is what "everyone else" can do.
# /etc/passwd must be readable by everyone, /etc/shadow must not be.
check_file_permissions() {
    local mode
    mode=$(stat -c "%a" /etc/passwd)
    if [ "$mode" = "644" ]; then
        print_pass "/etc/passwd permissions are 644"
    else
        print_warn "/etc/passwd permissions are $mode (expected 644)"
    fi

    mode=$(stat -c "%a" /etc/shadow)
    if [ "${mode: -1}" = "0" ]; then
        print_pass "/etc/shadow is not open to other users ($mode)"
    else
        print_warn "/etc/shadow is open to other users ($mode)"
    fi
}

check_password_age() {
    local max_days
    max_days=$(awk '$1 == "PASS_MAX_DAYS" {print $2}' /etc/login.defs 2>/dev/null)
    if [ -z "$max_days" ]; then
        print_skip "PASS_MAX_DAYS is not set in /etc/login.defs"
    elif [ "$max_days" -le 365 ]; then
        print_pass "New account passwords expire after $max_days days"
    else
        print_warn "New account passwords last $max_days days (recommended: 365 or less)"
    fi
}

if [ "$(uname -s)" != "Linux" ]; then
    echo "This script only runs on Linux."
    exit 1
fi

echo "=================================================="
echo "Linux Hardening Check"
echo "Host: $(uname -n)"
echo "Date: $(date '+%Y-%m-%d %H:%M')"
echo "=================================================="

check_ssh
check_firewall
check_root_accounts
check_empty_passwords
check_file_permissions
check_password_age

echo "--------------------------------------------------"
echo "Passed: $pass   Warnings: $warn   Skipped: $skip"
