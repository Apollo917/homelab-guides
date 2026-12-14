# Ubuntu Server 26.04 – Static IP Address Configuration

## Steps

1. Identify the network interface to configure (its state should be `UP`)
    - `ip -br link`
    - Note the name of the physical interface (e.g. `eth0`, `enp3s0`, `ens18`); ignore `lo` and Docker interfaces such
      as `docker0`, `br-…`, or `veth…`
2. Check the existing netplan configs and note the key used for the interface under `ethernets:`
    - `sudo cat /etc/netplan/*.yaml`
    - Leave these files in place: netplan merges all `*.yaml` files in alphabetical order, and later files override
      earlier ones, so the new `99-static.yaml` file takes precedence
3. Create the `/etc/netplan/99-static.yaml` file with the contents of the example [99-static.yaml](./99-static.yaml)
   file
    - `sudo nano /etc/netplan/99-static.yaml`
    - Replace `<INTERFACE_NAME>` with the interface key from step 2 (use the same key, otherwise netplan treats it as a
      second definition of the same interface)
    - Replace the IP address, subnet mask, gateway, and DNS servers with your own values
4. Restrict the file permissions (netplan warns if the file is readable by other users)
    - `sudo chmod 600 /etc/netplan/99-static.yaml`
5. Review the resulting configuration that netplan will apply
    - `sudo netplan get`
    - The output is the merged result of all netplan files; check that both `dhcp4` and `dhcp6` are `false` for your
      interface
    - Lists such as `addresses`, `routes`, and `nameservers` are combined across files rather than replaced, so make
      sure no unexpected entries from the existing files appear
6. Test the config temporarily to avoid permanent misconfigurations
    - `sudo netplan try --timeout 60`
    - The config reverts automatically after 60 seconds
    - If the IP address changes, the current SSH session freezes; this is expected, so leave it open
7. Within 60 seconds, open a new SSH session to the new IP address to check that it works, then close it
    - `ssh <USER>@<NEW_IP_ADDRESS>`
    - Do not run `netplan apply` in this session: when the timeout expires, `netplan try` reverts the network state
      anyway and the session drops
    - If the connection fails, wait for the config to revert, fix `/etc/netplan/99-static.yaml`, and repeat from
      step 5
8. Wait for the config to revert
    - The old SSH session resumes once the old IP address is back; if it does not, reconnect to the old IP address
9. Apply the config permanently
    - `sudo netplan apply`
    - The SSH session freezes again as the IP address changes
10. Connect to the new IP address and close the old SSH session
    - `ssh <USER>@<NEW_IP_ADDRESS>`

## Known Issue: Double DHCP on Boot

On Ubuntu Server 26.04, the `ubuntu-server` package pulls in `dracut-network`, which runs its own DHCP client in the
early boot stage (initramfs), bypassing netplan. As a result, the server may request a DHCP address before switching
to the static config, and the router or dynamic DNS may register the wrong address. See the
[Ubuntu Discourse thread](https://discourse.ubuntu.com/t/server-installation-creates-conflicting-dracut-and-netplan-networking-configuration/87238)
and bugs [#2163380](https://bugs.launchpad.net/bugs/2163380) and [#2166411](https://bugs.launchpad.net/bugs/2166411)
for the current status.

### Check If the System Is Affected

1. Check if the `dracut-network` package is installed; if it is not, the system is not affected
    - `dpkg -s dracut-network | grep Status`
2. Check which network files `systemd-networkd` used during the current boot
    - `journalctl -b -u systemd-networkd | grep "Configuring with"`
    - If any line mentions `zzzz-dracut-default.network`, the system is affected
3. Check the network file applied to the interface now
    - `networkctl status <INTERFACE_NAME> | grep "Network File"`
    - It should point to a `*-netplan-*.network` file; if it points to `zzzz-dracut-default.network`, the static
      config is not applied

### Workaround

Skip this workaround if you rely on networking during early boot (e.g. unlocking an encrypted disk over SSH).

1. Exclude the `dyn-netconf` dracut module from the initramfs
    - `echo 'omit_dracutmodules+=" dyn-netconf "' | sudo tee /etc/dracut.conf.d/systemd-networkd.conf`
2. Rebuild the initramfs images
    - `sudo dracut --regenerate-all --force`
3. Reboot the server
    - `sudo reboot`
4. Repeat the checks above to confirm that `zzzz-dracut-default.network` is no longer used

## Materials

### Articles

- [How to Configure Static IP Address on Ubuntu 26.04, 24.04 and 22.04](https://linuxcapable.com/how-to-configure-static-ip-address-on-ubuntu-linux/)
- [Setting a Static IP in Ubuntu – Linux IP Address Tutorial](https://www.freecodecamp.org/news/setting-a-static-ip-in-ubuntu-linux-ip-address-tutorial/)

### YouTube

- [How to set Static IP address in Ubuntu Server 24.04](https://youtu.be/9ETDdiWNMP0?si=jfNlkoKsREn5Ux9F)
