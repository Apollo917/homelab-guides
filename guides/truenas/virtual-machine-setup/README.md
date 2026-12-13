# TrueNAS Community 25.x Virtual Machine Setup

TrueNAS Community is best known as a NAS: it handles storage pools, datasets, and network shares very well. But it
is not limited to that. It also ships with a built-in virtualization layer, so you can create and run your own virtual
machines right on the same box, managed from the same web interface. This guide walks through setting one up

## Setup

In this guide, we will set up an **Ubuntu Server 26.04** virtual machine

Before you start, make sure hardware virtualization (Intel VT-x / AMD-V) is enabled in your BIOS/UEFI, otherwise
TrueNAS cannot run virtual machines

### 1. Download OS ISO

The VM needs an installation image to install the guest operating system from, so we store the ISO on TrueNAS first

1. Download the ISO image of the operating system you want to install
2. Create a dataset (e.g. `iso`) for your operating system ISO image, or use an existing one and upload the ISO image
   there. We will use it later during the VM setup

### 2. Set up a network bridge

A network bridge connects the VM to your LAN as a regular device with its own IP address. Without a bridge, the VM
cannot communicate with the TrueNAS host itself. We assume that your TrueNAS host uses a static IP address. You can
watch the video "How To Setup a Network Bridge in TrueNAS (and Why You Should)" from [Materials](#materials) and repeat
the steps from its first part

1. In the TrueNAS web interface, navigate to **System > Network**
2. In the **Interfaces** widget, click edit on your current NIC, write down its IP address together with the netmask,
   and remove it from the NIC
3. Click **Save**; the changes are not applied yet
    - ⚠️ **WARNING: DO NOT PRESS TEST CHANGES YET! FINISH THE NEXT STEPS FIRST, OTHERWISE YOU MAY LOSE ACCESS TO
      TRUENAS** ⚠️
4. In the **Interfaces** widget, click **Add** and fill in the form:
    - **Type**: Bridge
    - **Name**: `br0`
    - **Bridge Members**: your NIC
    - **Define static IP address**: select it, otherwise the option to add an IP address is not available
    - **IP Addresses**: the IP address you removed from the NIC
5. Click **Save**
6. Click **Test Changes**
7. If you still have access to the web interface, click **Save Changes** to make the changes permanent
    - If you lose access, do nothing; TrueNAS reverts the changes automatically after the timeout

### 3. Create a Zvol

A **Zvol** is the fastest and most suitable type of dataset for a virtual machine disk: the VM gets a raw block device
and you still keep ZFS features such as snapshots. We also want to place the Zvol on an SSD pool rather than on hard
drives, because a running VM constantly produces small random reads and writes, which SSDs handle much faster and with
far lower latency than HDDs

1. In the TrueNAS web interface, navigate to **Datasets**, select your pool, and click **Add Zvol**
2. Fill in the form using the following values:
    - **Name**: choose a meaningful name for your VM disk
    - **Size**: depends on your operating system; for Ubuntu Server I chose 40 GB
    - **Sparse**: disabled
        - Sparse (thin provisioning) does not reserve pool space up front. We disable it so the full Zvol size is
          reserved immediately, which guarantees the VM can never hit I/O errors or filesystem corruption because the
          pool ran out of space
    - **Block size**: 16K
    - **Sync**: Standard (do not use Disabled — it risks data loss during power outages)
    - **Compression**: off, but you can leave the default value (usually LZ4) instead
        - We disable it because compression adds a small CPU overhead and gives almost no gain on already compressed
          data. Also, with **Sparse** disabled the full Zvol size is reserved in the pool anyway, so the saved space
          would not be freed for other datasets
3. Click **Save**

> **Different block sizes:** in some cases you may want a Zvol with a different **Block size**. For example, PostgreSQL
> stores data in 8 KB pages, so a Zvol with an 8K block size matches them and is used more efficiently. Such a Zvol
> should be attached to the VM as an additional disk and mounted only for the database data, not used for the whole
> operating system. The block size cannot be changed after the Zvol is created

### 4. Create a VM

The VM creation wizard consists of several pages; fill them in using the following values

1. In the TrueNAS web interface, navigate to **Virtual Machines** and click **Add**
2. On the **Operating System** page:
    - **Guest Operating System**: Linux
    - **Name**: choose a meaningful name (e.g. `prod`, `testvm`)
    - **System Clock**: UTC
        - Clock the VM sees; Linux expects UTC
    - **Boot Method**: UEFI
        - Modern firmware mode instead of legacy BIOS
    - **Enable Secure Boot**: off
        - Restricts booting to signed bootloaders, not needed here
    - **Enable Trusted Platform Module (TPM)**: off
        - Emulated security chip, mainly required by Windows 11
    - **Shutdown Timeout**: 120
        - Seconds TrueNAS waits for a clean guest shutdown before forcing power off
    - **Start on Boot**: on
        - Starts the VM automatically when TrueNAS boots
    - **Enable Display (VNC)**: on
        - Remote graphical console, used just to run the installer
        - **Bind**: the LAN IP address of your TrueNAS host (`<TRUENAS_IP>`), not `0.0.0.0`
            - Address the console listens on; `0.0.0.0` would expose it on every interface
        - **Password**: up to 8 characters
            - Protects the console; VNC does not accept longer passwords
3. On the **CPU and Memory** page:
    - **Virtual CPUs**: 1
        - Number of virtual sockets; total CPUs = sockets × cores × threads
    - **Cores**: depends on your hardware; I chose 4
        - Cores per virtual socket
    - **Threads**: 1
        - Threads per core; keep 1 on CPUs without Hyper-Threading
    - **CPU Set**: empty
        - Restricts the VM to specific host cores; empty lets the host schedule freely
    - **Pin vcpus**: off
        - Binds each virtual CPU to a dedicated host core
    - **CPU Mode**: Host Passthrough
        - Exposes the real host CPU model to the guest for best performance
    - **Memory Size**: depends on your hardware; I chose 16 GiB
        - RAM given to the VM; leave enough for TrueNAS itself (ZFS ARC, apps)
    - **Minimum Memory Size**: empty
        - Lower limit for dynamic memory ballooning; empty gives the VM the full amount at all times
    - **NUMA nodeset**: empty
        - Pins VM memory to specific NUMA nodes, irrelevant on single-socket hosts
4. On the **Disks** page:
    - Select **Use existing disk image**
        - Attaches an already existing Zvol instead of creating a new disk
    - **Select Disk Type**: VirtIO
        - Paravirtualized disk controller, faster than emulated ones and supported by Linux out of the box
    - **Select Existing Zvol**: the Zvol created in step 3
        - The block device the VM boots from and stores its data on
5. On the **Network Interface** page:
    - **Adapter Type**: VirtIO
        - Paravirtualized network card, faster than emulated ones
    - **MAC Address**: auto
        - TrueNAS generates a unique address for the virtual network card
    - **Attach NIC**: `br0` in my case (the bridge created in step 2, required for access between the VM and TrueNAS)
        - Host interface the VM connects to; a bridge gives the VM its own address in your LAN
    - **Trust Guest Filters**: off
        - Lets the guest change its MAC address and network filters, a security risk
6. On the **Installation Media** page:
    - **ISO**: choose the ISO image you uploaded in step 1
7. On the **GPU** page:
    - **Hide from MSR**: off
        - Hides virtualization from the guest to work around NVIDIA driver checks, only needed for GPU passthrough
    - **Ensure Display Device**: on
        - Guarantees the guest has a video device, needed for headless installs such as Ubuntu Server
    - **GPUs**: empty
        - Host GPUs passed through to the VM; empty keeps them all with TrueNAS
8. Review the settings on the last page and click **Save**
9. Before the first start, adjust the disk of the VM:
    - Expand the newly created VM in the **Virtual Machines** list, open **Devices**, and edit the **Disk** device
    - Set the **Disk Sector Size** property value to **4096**
        - Sector size reported to the guest; 4096 matches modern disks and avoids misaligned writes
10. Turn on the virtual machine using the toggle next to it in the **Virtual Machines** list
11. Connect to the VM display:
    - Open the **Devices** page of the VM and note the port of the **Display** device (5900 by default)
    - On a Mac, press `⌘K` in Finder and enter `vnc://<TRUENAS_IP>:5900`
12. Proceed with the standard Ubuntu Server installation; it is the same as on a physical machine
    - Select **Install OpenSSH server** when the installer offers it; it is required for the SSH access in step 16
13. When the installation is finished, the installer asks for a reboot. Do not reboot; turn off the virtual machine
    instead using the toggle in the **Virtual Machines** list
14. Open the **Devices** page of the VM and delete the **CD-ROM** device
    - Otherwise the VM may boot from the installation ISO again instead of the installed system
15. Turn on the virtual machine again
16. Make sure you can access the VM by other means than VNC, e.g. connect via SSH: `ssh <USERNAME>@<VM_IP>`
    - `<VM_IP>` is assigned automatically by the DHCP server of your network; you can see it in the VNC console after
      you log in
17. Once the access is confirmed, turn off the virtual machine
18. Open the **Devices** page of the VM and delete the **Display** device
    - VNC is only needed for the installation, and removing it closes an extra way into the VM
    - You can add the **Display** device back at any time if you need the console
19. Turn on the virtual machine again

## Next Steps

This repository already has guides for Ubuntu Server 26.04 (static IP, basic security setup, and more); you can find
them in the [root README](../../../README.md)

## Materials

### YouTube

- [How To Setup a Network Bridge in TrueNAS (and Why You Should)](https://youtu.be/rcWbMNTsbFI?si=adLewlioougFNWrB)