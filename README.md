# Better MOTD

## Install

Ubuntu, Debian, RHEL, Fedora, and Arch Linux with PAM MOTD enabled.

```sh
curl -fsSL https://raw.githubusercontent.com/OWNER/better-motd/v0.1.0/install.sh | sudo bash
```

Replace `OWNER` here and in `install.sh` before tagging `v0.1.0`.

Custom notice: edit `/etc/better-motd/notice`, then reinstall.

Uninstall: replace `sudo bash` with `sudo bash -s -- --uninstall`.
