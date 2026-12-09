# Ubuntu Server 26.04 – QEMU Guest Agent Installation

- The QEMU Guest Agent is a daemon that runs inside a VM and allows the hypervisor (e.g. Proxmox) to communicate with
  the guest OS directly
- It enables graceful shutdown and reboot commands, filesystem freeze/thaw for consistent
  snapshots, and exposes guest info like IP addresses to the host
- It is required whenever the VM is managed by a
  QEMU-based hypervisor and you want reliable snapshot consistency or proper VM lifecycle management

> **Not needed on bare-metal hosts** — if the OS is running directly on physical hardware with no hypervisor, the
> agent has nothing to communicate with and can be skipped

## Installation

1. Refresh the package index
    - `sudo apt-get update`
2. Install the QEMU Guest Agent package
    - `sudo apt-get install qemu-guest-agent -y`
3. Shut down the VM
    - `sudo shutdown now`
4. In the Proxmox web UI, enable the agent for the VM
    - Select the VM → **Options** → **QEMU Guest Agent** → **Edit** → check **Use QEMU Guest Agent** → **OK**
    - Skip this step if the option is already enabled (e.g. the VM was cloned from a template that has it enabled)
5. Start the VM from the Proxmox web UI
    - A full stop/start is required — the agent's communication device is only added to the VM on a cold start, not
      on a reboot from inside the guest
6. Verify the agent is running inside the VM
    - `systemctl status qemu-guest-agent`
7. Verify the host can reach the agent from the Proxmox host shell
    - `qm agent <VM_ID> ping`
    - No output means success; the VM's **Summary** page should now also show its IP addresses

## Materials

### Docs

- [Proxmox VE wiki: QEMU Guest Agent](https://pve.proxmox.com/wiki/Qemu-guest-agent)
