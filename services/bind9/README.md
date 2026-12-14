# Bind9

**BIND9 (Berkeley Internet Name Domain)** is one of the most widely used open-source DNS servers. It translates
human-readable domain names into IP addresses and vice versa. In a homelab context, running a local BIND9 instance
allows you to define custom DNS records for internal services, enabling name resolution without relying on an
external DNS provider or editing `/etc/hosts` on every machine.

## Setup

1. Refresh the package index
    - `sudo apt update`
2. Install Bind9
    - `sudo apt install bind9 bind9-utils bind9-doc`
3. Replace the contents of the `named.conf*` files in `/etc/bind/` with the contents of the corresponding files from
   the `resources/` directory of this guide
4. Create the zones directory and add zone files to `/etc/bind/zones/`
    - `sudo mkdir /etc/bind/zones`
    - Use the files in `resources/zones/` as a reference:
        - `example.com` — forward zone; maps hostnames to IP addresses
        - `homelab.rev` — reverse zone; maps IP addresses back to hostnames
    - **Note:** the `Serial` value in each zone file must be incremented on every change — Bind9 uses it to detect
      updates and will ignore changes if the serial has not increased
5. Create the `systemd-resolved` drop-in config directory
    - `sudo mkdir -p /etc/systemd/resolved.conf.d`
6. Create the `/etc/systemd/resolved.conf.d/bind9.conf` file with the contents of the
   [resources/resolved.conf.d/bind9.conf](./resources/resolved.conf.d/bind9.conf) file to avoid a port 53 conflict —
   `systemd-resolved` runs a DNS stub listener on port 53 by default, which prevents Bind9 from binding to the same port
    - `DNS=127.0.0.1` — redirects system DNS resolution to Bind9
    - `DNSStubListener=no` — disables the stub listener, freeing port 53 for Bind9
    - A drop-in file is used instead of editing the main `resolved.conf`, which may not exist in `/etc/systemd/` on
      newer releases and is not overwritten by package updates
7. Restart Network Name Resolution service
    - `sudo systemctl restart systemd-resolved`
8. Check that the server itself can still resolve names
    - `getent hosts ubuntu.com`
    - If the command prints nothing, `/etc/resolv.conf` still points to the disabled stub listener (`127.0.0.53`);
      continue with step 9, otherwise skip it
9. Point `/etc/resolv.conf` to the file that lists the real DNS servers
    - `sudo ln -sf /run/systemd/resolve/resolv.conf /etc/resolv.conf`
10. Validate the Bind9 configuration
    - `sudo named-checkconf`
    - The command prints nothing if the configuration is valid
11. Validate the zone files
    - `sudo named-checkzone example.com /etc/bind/zones/example.com`
    - `sudo named-checkzone 88.168.192.in-addr.arpa /etc/bind/zones/homelab.rev`
    - Replace the zone names and file paths with your own; each command should end with `OK`
12. Restart Bind9 service
    - `sudo systemctl restart named`
    - `bind9` is an alias of the `named` service, so `sudo systemctl restart bind9` works as well
13. Check that the Bind9 service is up and running
    - `sudo systemctl status named`
14. Check the Bind9 service logs for errors
    - `sudo journalctl -u named`

## Materials

### Docs

- [BIND9](https://www.isc.org/bind/)
- [BIND9 Docs](https://bind9.readthedocs.io/en/v9.20.0/)
- [Configuration Reference](https://bind9.readthedocs.io/en/latest/reference.html)

### Articles

- [BIND9 Docker](https://hub.docker.com/r/ubuntu/bind9)
- [Set Up Local DNS Resolver on Ubuntu 22.04/20.04 with BIND9](https://www.linuxbabe.com/ubuntu/set-up-local-dns-resolver-ubuntu-20-04-bind9)

### YouTube

- [You want a real DNS Server at home? (bind9 + docker)](https://youtu.be/syzwLwE3Xq4)
