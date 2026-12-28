# Linux Hardening Check

A read-only Bash script that compares a Linux system to basic hardening settings and prints PASS, WARN, or SKIP for each one. It only reports what it finds and never changes the system.

## What It Checks

| Check | Why It Matters |
|-------|----------------|
| SSH root login | Attackers can guess root's password directly if this is allowed |
| SSH password login | Keys are much harder to brute force than passwords |
| Firewall status | Blocks access to services that shouldn't be exposed |
| Extra accounts with user ID 0 | Any account with ID 0 has full root access |
| Empty passwords | Anyone could log in to the account |
| `/etc/passwd` and `/etc/shadow` permissions | Loose permissions can expose password hashes |
| Password expiration | Old passwords stay useful to attackers if they leak |

## Demo

Example output from an Ubuntu 24.04 test machine without an SSH server or firewall:

```
==================================================
Linux Hardening Check
Host: test-vm
Date: 2026-12-28 15:30
==================================================
[SKIP] SSH server not found
[WARN] No firewalld or ufw firewall found
[PASS] Only root has user ID 0
[PASS] No accounts have an empty password
[PASS] /etc/passwd permissions are 644
[PASS] /etc/shadow is not open to other users (640)
[WARN] New account passwords last 99999 days (recommended: 365 or less)
--------------------------------------------------
Passed: 4   Warnings: 2   Skipped: 1
```

## Usage

```bash
git clone https://github.com/khanzajir1212-netizen/linux-hardening-check.git
cd linux-hardening-check
sudo bash hardening_check.sh
```

It also runs without `sudo`, but checks that need root access are skipped.

## How It Works

Each check is its own Bash function. The script reads settings with standard Linux tools such as `awk`, `stat`, and `sshd -T`, then compares them to a recommended value.

`sshd -T` prints the settings the SSH server is really using, which is more reliable than searching `sshd_config` because settings can be spread across several files.

## Limitations

- Covers a small set of basics, not a full CIS Benchmark
- Only recognizes `firewalld` and `ufw`, so a firewall built directly with `nftables` shows as a warning
- A WARN is something to review, not proof of a problem

## Future Improvements

- Check for pending security updates
- Save results to a file to compare over time
- Build a PowerShell version for Windows endpoints

## Author

**Zajir Khan** — Cybersecurity Student at Collin College
GitHub: [@khanzajir1212-netizen](https://github.com/khanzajir1212-netizen)
