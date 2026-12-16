# Intel NIC e1000e Hangs Bug Fix

Intel NICs that use the `e1000e` driver (e.g., I217, I218, I219, 82574L) can hang or drop connections under high
throughput (e.g., large file copies over SMB). The kernel log usually shows `Detected Hardware Unit Hang`. Other Intel
drivers (e.g., `igc`, `ixgbe`) may show similar symptoms. This is caused by buggy TSO (TCP Segmentation Offload), GSO
(Generic Segmentation Offload), and GRO (Generic Receive Offload) handling in the driver and hardware. Disabling these
features resolves the issue

1. Identify your physical NIC name by running the `ip link show` command
2. Replace `<NIC_NAME>` with the actual interface name of your NIC (e.g., `nic0`)
3. Check which offloads are currently enabled:
    - `ethtool -k <NIC_NAME> | grep -E '^(tcp-segmentation|generic-segmentation|generic-receive)-offload'`
    - If any of them is `on`, the fix below is applicable
    - (Optional) Confirm the NIC uses an Intel driver (e.g., `e1000e`, `igc`, `ixgbe`): `ethtool -i <NIC_NAME>`
4. To resolve this bug, apply the following fix:
    - Open `/etc/network/interfaces`
    - Locate the stanza corresponding to your physical NIC name (e.g., `iface nic0 inet manual`)
    - Add `post-up ethtool -K <NIC_NAME> tso off gso off gro off` to the stanza from the previous step
        - Use a tab offset before adding
    - Apply the changes live by running `ifreload -a` or rebooting the host
5. Verify the fix by running the check from step 3 again — all three offloads must be `off`