# JokerToolkit

15 small Linux system tools in one Bash script.

## Install

```bash
git clone https://github.com/<your-username>/JokerToolkit.git
cd JokerToolkit
chmod +x jokertoolkit.sh
./jokertoolkit.sh
```

## Usage

```bash
./jokertoolkit.sh                      # interactive menu
./jokertoolkit.sh --help               # list of tools
./jokertoolkit.sh sysinfo
./jokertoolkit.sh bigfiles /var/log
./jokertoolkit.sh password 24
./jokertoolkit.sh hash file.iso
./jokertoolkit.sh backup ~/Documents   # saved in the current folder
```

## Tools

| Command | Kaam |
|---|---|
| sysinfo | OS, kernel, uptime |
| cpu | CPU model, cores, load |
| memory | RAM and swap |
| disk | Disk usage |
| bigfiles | 10 largest files |
| processes | Top processes by memory |
| network | IP, route, DNS |
| ports | Listening ports on this machine |
| services | Failed systemd services |
| battery | Battery percentage |
| users | Accounts and logged in users |
| hash | SHA256, SHA1, MD5 |
| password | Random password |
| backup | Folder to .tar.gz |
| report | Save system report to a file |

## Requirements

Bash 4+, GNU coreutils and findutils. Some tools need `iproute2`, `procps` or `systemd`.

## Disclaimer

Use this only on systems you own or have permission to check. Reports may contain IP addresses and usernames, so review them before sharing. Provided as is, without warranty.

## License

MIT
