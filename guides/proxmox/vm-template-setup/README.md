# Proxmox – VM Template Setup

A VM template is a read-only master copy of a pre-configured virtual machine that new VMs are cloned from. Instead of
going through the OS installer every time, a ready-to-use VM is created in seconds. With Cloud-Init, the template stores
the default user, SSH key, and network settings, so every clone is accessible right after the first boot, and its
hostname is taken from the VM name. This saves time, keeps all VMs consistent, and reduces manual configuration
mistakes. Full clones are independent of the template, so the template can be updated or removed without affecting
existing VMs

> This guide describes the Ubuntu Server 26.04 VM template, but it should also work for Ubuntu Server 24.04 and 22.04.
> Only the cloud image URL and file names differ

> The VM template and the VMs created from it are expected to run on an SSD or NVMe disk, so some disk configuration
> properties in this guide are optimized for that use case

## Setup

### 1. Create an empty VM

The resources of this VM (minimum and maximum memory, number of CPU cores) are set to reasonable baseline values.
They are only a starting point and should be adjusted for each VM individually, depending on its workload.

Below you can find the configuration of my template VM, tab by tab. Use it as a reference and adjust it to your needs.

Only the properties that differ from the Proxmox VE 9.3.1 defaults are listed below. All other properties are left at
their default values:

- **OS**
    - **Do not use any media** selected — no installation media is needed, because the disk will be created from the
      Ubuntu cloud image in the following steps
- **System**
    - Machine: **q35** — a more modern chipset than the default i440fx, with native PCIe support (required for PCIe
      passthrough)
    - QEMU Agent: **enabled** — lets Proxmox communicate with the guest OS: show its IP addresses and shut it down or
      reboot it gracefully from the UI. The agent package must also be installed inside each VM, see
      [QEMU guest agent installation](../../ubuntu-server-26-04/qemu-guest-agent-installation/README.md)
- **Disks**
    - **All disks removed** — the system disk will be imported from the Ubuntu cloud image in the following steps
- **CPU**
    - Type: **host** — exposes all host CPU features to the VM for the best performance. Not suitable for live migration
      between nodes with different CPUs, which is not a concern for a single-node homelab
- **Memory**
    - Memory (MiB): **1024** — the maximum memory of the VM, a reasonable baseline for Ubuntu Server that should be
      increased according to the VM workload
    - Minimum memory (MiB): **512** — enables memory ballooning: the host can reclaim unused memory from the VM down to
      this value when it is under memory pressure

<details>
<summary>General tab</summary>

![Proxmox Create VM wizard, General tab](./materials/1-general.png)

</details>
<details>
<summary>OS tab</summary>

![Proxmox Create VM wizard, OS tab](./materials/2-os.png)

</details>
<details>
<summary>System tab</summary>

![Proxmox Create VM wizard, System tab](./materials/3-system.png)

</details>
<details>
<summary>Disks tab</summary>

![Proxmox Create VM wizard, Disks tab](./materials/4-disks.png)

</details>
<details>
<summary>CPU tab</summary>

![Proxmox Create VM wizard, CPU tab](./materials/5-cpu.png)

</details>
<details>
<summary>Memory tab</summary>

![Proxmox Create VM wizard, Memory tab](./materials/6-memory.png)

</details>
<details>
<summary>Network tab</summary>

![Proxmox Create VM wizard, Network tab](./materials/7-network.png)

</details>
<details>
<summary>Confirm tab</summary>

![Proxmox Create VM wizard, Confirm tab](./materials/8-confirm.png)

</details>

### 2. Add and configure the Cloud-Init drive

1. Select the VM created in the previous step and open its **Hardware** tab
2. Click **Add** → **CloudInit Drive**, select the storage and click **Add**
3. Once the drive is added, open the **Cloud-Init** tab and set the default properties of the template:
    - **User** and **Password** — the default credentials for logging in to the VMs cloned from this template
    - **SSH public key** — the default key authorized for the user
    - **IP Config** — set IPv4 to **DHCP**, so every new VM gets network access right after the first boot
4. Click **Regenerate Image** to apply the changes
5. Note the VM ID, as it is needed in the following steps

> Always set a password. Without it, you cannot log in from the Proxmox console, and only SSH key login will work

### 3. Import the Ubuntu Server 26.04 cloud image as the VM disk

1. Open the Proxmox node shell: select your node in the left tree and click **Shell**, or connect to the node via SSH
2. Download the cloud image
    - `wget https://cloud-images.ubuntu.com/releases/resolute/release/ubuntu-26.04-server-cloudimg-amd64.img`
    - For another Ubuntu version, find the image URL in the Ubuntu cloud images listing, see [Materials](#materials)
3. Rename the image to give it a **.qcow2** extension
    - `mv ubuntu-26.04-server-cloudimg-amd64.img ubuntu-server-2604.qcow2`
    - The image is already in the qcow2 format, only the extension changes
    - Do not skip this step: on some older Proxmox VE versions the import fails if the image keeps its **.img**
      extension
4. Resize the image to the preferred size
    - `qemu-img resize ubuntu-server-2604.qcow2 10G`
    - This disk holds the operating system, the files and the data of the services running in the VM, so choose a size
      that fits that, but keep it reasonable. **10G** is a good baseline for Ubuntu Server
    - The disk can be enlarged at any time later (VM **Hardware** tab → select the disk → **Disk Action** →
      **Resize**), but it cannot be shrunk, so there is no need to oversize it in the template
5. Import the image as the disk to the VM
    - `qm importdisk <VM_ID> ubuntu-server-2604.qcow2 <STORAGE>`
    - `<VM_ID>` — the ID of the VM created in the first step
    - `<STORAGE>` — the ID of the Proxmox storage the disk will be imported into. It must support the **Disk image**
      content type (e.g. `local-lvm` on a default installation, `local-zfs` on a ZFS one). The IDs are listed in
      **Datacenter → Storage**, and the supported content types in the **Content** column

### 4. Attach the disk, set the boot order and convert the VM to a template

1. Select the VM and open its **Hardware** tab
2. Select the imported disk, it is listed as an unused disk, and click **Attach**
    - If the storage is an SSD or NVMe disk, enable **Discard** and **SSD emulation**. Discard passes the TRIM
      commands from the VM to the storage so freed space is reclaimed, and SSD emulation makes the guest OS treat the
      disk as an SSD
3. Remove the empty **CD/DVD Drive** (optional)
    - It is not needed because the OS is already on the imported disk
4. Open the **Options** tab, select **Boot Order** and click **Edit**
    - Enable the imported disk (e.g. `scsi0`)
    - Move it to the first position
5. Right-click the VM in the left tree and select **Convert to template**
6. Once the VM icon has changed, the template is ready

### 5. (Optional) Test the template by creating a VM from it

1. Right-click the template in the left tree and select **Clone**
2. Configure the clone:
    - **VM ID** — any free ID
    - **Name** — becomes the hostname of the VM, so use a valid hostname (lowercase letters, digits and hyphens)
    - **Mode** — **Full Clone**, so the new VM is independent of the template
    - **Target Storage** — by default the same storage as the template
3. Click **Clone**
4. Override the template defaults in the **Cloud-Init** tab before the first boot (optional)
    - Per-VM settings such as the user, SSH key or a static IP
    - Click **Regenerate Image** after changing them, as Cloud-Init applies its settings during the initial setup
    - Memory, CPU cores and disk size can be changed in the **Hardware** tab at any time. Memory and CPU changes apply
      after a VM restart, and a larger disk is expanded automatically by Cloud-Init if it is resized before the first
      boot
5. Select the new VM and click **Start**
6. Open the VM **Console**
7. Wait until the login prompt appears, as Cloud-Init first finishes the initial setup (hostname, user, SSH key,
   network)
8. Log in with the user and password set in [section 2](#2-add-and-configure-the-cloud-init-drive)
9. Check the SSH key login (optional)
    - `ip -br a` — run it in the VM console to find the IP address of the VM
    - `ssh <USER>@<VM_IP>` — run it from your workstation, the account password should not be requested if the key
      matches

> Install the QEMU guest agent in every new VM before anything else, so Proxmox can show its IP addresses and shut it
> down gracefully. See [QEMU guest agent installation](../../ubuntu-server-26-04/qemu-guest-agent-installation/README.md)

> To check whether a VM is a linked or a full clone, run this command in the Proxmox node shell. It lists the logical
> volumes (VM disks) of the default `local-lvm` (LVM-thin) storage:
>
> ```bash
> lvs -a -o lv_name,vg_name,lv_size,origin,pool_lv
> ```
>
> A disk of a linked clone has the template disk (e.g. `base-<TEMPLATE_VM_ID>-disk-0`) in the `Origin` column, while the
> `Origin` column of a full clone disk is empty, as it is independent of the template

## Materials

### YouTube

- [How to build an Ubuntu 22.04 Template](https://youtu.be/MJgIm03Jxdo?si=GXgcrWV49EuSVj2s)
- [Linux VM Templates in Proxmox on EASY MODE using Prebuilt Cloud Init Images](https://youtu.be/E7rv08ttv8k?si=w21BZJqTYyIBrHEv)

### Resources

- [Ubuntu Cloud Images — Releases](https://cloud-images.ubuntu.com/releases/)