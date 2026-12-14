# Ubuntu Server 26.04 – Basic Security Setup

> This guide covers basic security hardening steps that provide a reasonable baseline for a homelab Ubuntu server.
> It is not exhaustive — additional measures may be required depending on your threat model and exposure.

## 1. System updates

- Update the system
    - `sudo apt update && sudo apt full-upgrade`

## 2. Create a non-root sudo user

1. Create a new user
    - `sudo adduser <USERNAME>`
2. Grant sudo privileges
    - `sudo usermod -aG sudo <USERNAME>`
3. Log out and log back in as the new user, then verify sudo access
    - `sudo whoami` (should return **root**)

## 3. Set up an SSH key

1. Generate a new SSH key
    - `ssh-keygen -f ~/.ssh/shh_key_file_name`
2. Deploy the newly created public key to the server
    - `ssh-copy-id -i <PATH_TO_SSH_KEY_PUB_FILE> <USERNAME>@<REMOTE_HOST>`

## 4. Disable SSH root and password login

1. Open the SSH service config file
    - `sudo nano /etc/ssh/sshd_config`
2. Set the `PasswordAuthentication` value to **no**
    - Disables login with a password; only SSH key authentication will be accepted
3. Set the `PermitRootLogin` value to **no**
    - Prevents the root user from logging in directly over SSH
4. Set the `KbdInteractiveAuthentication` value to **no**
    - Disables keyboard-interactive authentication (e.g. PAM-based password prompts)
5. Set the `PubkeyAuthentication` value to **yes**
    - Explicitly enables SSH public key authentication
6. Check all included config files under `/etc/ssh/sshd_config.d/` — they may override the settings above
7. Reboot the system to apply changes
    - `sudo reboot`
8. Check the effective SSH settings after the reboot
    - `sudo sshd -T | grep -Ei '^(passwordauthentication|permitrootlogin|kbdinteractiveauthentication|pubkeyauthentication) '`
    - Expected output: `passwordauthentication no`, `permitrootlogin no`, `kbdinteractiveauthentication no`,
      `pubkeyauthentication yes`
    - This prints the final merged values, so it also catches overrides from `/etc/ssh/sshd_config.d/`
9. From your local machine (not the server), check that key login works
    - `ssh -i <PATH_TO_SSH_KEY_FILE> <USERNAME>@<REMOTE_HOST>`
    - Keep your current session open until all checks below are done, so you can still fix the config if a check fails
10. From your local machine, check that password login is rejected for your user
    - `ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no <USERNAME>@<REMOTE_HOST>`
    - Expected result: `Permission denied (publickey).` without any password prompt
11. From your local machine, check that the root login is rejected
    - `ssh -i <PATH_TO_SSH_KEY_FILE> root@<REMOTE_HOST>`
    - Expected result: `Permission denied (publickey).`
    - This check alone is not conclusive if the key is not authorized for root; the `permitrootlogin no` value from
      step 8 is the authoritative proof
12. If any check let you in, fix the config (see step 6) and repeat from step 7

## 5. Configure the firewall (UFW)

> ⚠️ **Docker bypass warning:** Docker writes its own `iptables` rules directly, bypassing UFW entirely. Any port
> published by a Docker container (via `ports:` in Compose) will be publicly accessible regardless of UFW rules.
> UFW remains useful for protecting non-containerized services (e.g. SSH, Fail2ban targets), but should not be
> relied upon to restrict Docker container traffic.

1. Allow SSH connections before enabling the firewall
    - Allows SSH traffic so you are not locked out of the server when UFW is enabled
        - `sudo ufw allow ssh`
    - (Optional) Allow DNS traffic (required if running a local DNS server, e.g. Bind9)
        - `sudo ufw allow 53`
    - (Optional) Allow Node Exporter metrics scraping on port 9100
        - `sudo ufw allow 9100/tcp`
2. Enable UFW
    - `sudo ufw enable`
3. Verify the firewall status
    - `sudo ufw status`

> **Note:** Any non-containerized service you want to be accessible (e.g. Node Exporter, custom apps) must have its
> port explicitly allowed — e.g. `sudo ufw allow 9100/tcp`

## 6. Install Fail2ban

**Fail2ban** monitors log files and temporarily bans IPs that show signs of brute-force attempts.

1. Install the fail2ban package
    - `sudo apt install fail2ban`
2. Enable and start the service
    - `sudo systemctl enable --now fail2ban`
3. Verify the service is running
    - `sudo systemctl status fail2ban`
4. Copy the minimal [jail.local](./jail.local) config file into the **Fail2ban** root directory `/etc/fail2ban` on the
   host
    - ⚠️ Never edit the default `jail.conf`
    - ⚠️ Edit `ignoreip` in `jail.local` to add your own IP or subnet — otherwise you risk banning yourself
    - **Fail2ban** uses your firewall to block IPs; if you’re using UFW, make sure it’s active
5. Restart Fail2ban to apply changes
    - `sudo systemctl restart fail2ban`
6. Check status
    - `sudo systemctl status fail2ban`
    - `sudo fail2ban-client status`
    - `sudo fail2ban-client status sshd`
    - `sudo fail2ban-client status recidive`

## Materials

### Articles

- [How to Set Up SSH Keys](https://www.digitalocean.com/community/tutorials/how-to-set-up-ssh-keys-on-ubuntu-22-04)
