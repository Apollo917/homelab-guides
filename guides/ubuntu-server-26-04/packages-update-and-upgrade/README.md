# Ubuntu Server 26.04 – Packages Update and Upgrade

## Steps

1. Refresh the package index
    - `sudo apt-get update`
2. Upgrade all installed packages
    - `sudo apt-get dist-upgrade`
    - If a screen asks which services to restart, keep the default selection
3. Remove dependencies that are no longer needed (e.g. old kernels)
    - `sudo apt-get autoremove`
4. Check if a reboot is required
    - `cat /var/run/reboot-required`
    - If the file exists, a kernel or core library was updated; if it does not, no reboot is needed
5. Reboot the server if step 4 showed that a reboot is required
    - `sudo reboot`

**Why this combination:**

- `apt-get update` refreshes the package index so the system knows what versions are available — it installs nothing
- `apt-get dist-upgrade` upgrades all packages and, unlike plain `apt-get upgrade`, also handles dependency changes —
  it can install new dependencies or remove conflicting packages to complete the upgrade
- `apt-get autoremove` cleans up packages that were installed as dependencies but are no longer used — without it, old
  kernels pile up and fill `/boot`

**Note:** right after the first boot, `unattended-upgrades` (enabled by default on Ubuntu Server) may already be
installing security updates in the background, and `apt-get` fails with a `Could not get lock` error. Wait a few
minutes and run the command again.

## Materials

- [apt-get upgrade vs apt-get dist-upgrade](https://askubuntu.com/questions/194651/why-use-apt-get-upgrade-instead-of-apt-get-dist-upgrade)
