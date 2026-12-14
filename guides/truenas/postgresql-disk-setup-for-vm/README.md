# TrueNAS PostgreSQL Disk Setup for VM

PostgreSQL stores its data in 8 KiB pages. This guide creates a Zvol with a matching 8 KiB block size, so every database
page maps to exactly one ZFS block — this avoids extra read-modify-write work and makes disk I/O more efficient. The
Zvol is meant to be attached to a [TrueNAS virtual machine](../virtual-machine-setup) as an additional disk used only
for the database data

## Setup

**Prerequisite:** an existing TrueNAS virtual machine; if you do not have one yet, create it first using the
[TrueNAS virtual machine setup guide](../virtual-machine-setup)

### 1. Create a PostgreSQL-optimized Zvol

1. In the TrueNAS web interface, navigate to **Datasets**, select your pool or dataset, and click **Add Zvol**
2. Fill in the form using the following values:
    - **Name**: choose a meaningful name (e.g. `postgres`)
        - The name of the Zvol, which is also used as its device name
    - **Size**: 10 GiB
        - 10 GiB is enough for me, but you can choose another value depending on your needs
    - **Force size**: unchecked
        - Allows creating a Zvol larger than the recommended safe limit of the pool, which is not needed here
    - **Sparse**: unchecked (the full 10 GiB is reserved)
        - Reserves the whole Zvol size in the pool up front, so the database can never run out of space because the
          pool is full
    - **Comments**: leave empty or add some meaningful info
        - An optional free-form description of the Zvol
    - **Sync**: Standard
        - Honors the synchronous writes requested by PostgreSQL, so committed data survives a power outage
    - **Compression**: Off
        - I leave it off just in case, to save a bit of CPU resources
    - **ZFS Deduplication**: Off
        - Deduplication is very memory-hungry and gives almost no gain for database pages
    - **Read-only**: Off
        - The VM has to write to this disk
    - **Block size** (`volblocksize`): 8 KiB
        - Matches the PostgreSQL page size; it cannot be changed after the Zvol is created
    - **Snapdev**: Hidden
        - Does not expose snapshots as block devices under `/dev/zvol`, which keeps the device list clean
3. Click **Save**

### 2. Add the Zvol to the virtual machine

1. In the TrueNAS web interface, navigate to **Virtual Machines**
2. If the virtual machine is running, turn it off using the toggle next to it
    - The new disk is attached the next time the VM starts
3. Expand the virtual machine in the list, open **Devices**, and click **Add**
4. Fill in the form using the following values:
    - **Type**: Disk
        - Adds a virtual disk to the VM
    - **Zvol**: the Zvol created in section 1
        - The block device that will hold the database data
    - **Mode**: VirtIO
        - Paravirtualized disk controller, faster than emulated ones and supported by Linux out of the box
    - **Disk Sector Size**: 4096
        - 4096 is better than 512 here: it fits the 8 KiB block size of the Zvol and avoids misaligned writes
5. Click **Save**
6. Turn on the virtual machine using the toggle next to it

### 3. Format and mount the disk inside the VM

The new disk shows up in the VM as an empty block device. Here we format it with ext4 and mount it permanently

1. Connect to the VM
2. Find the name of the new disk
    - `lsblk -o NAME,LOG-SEC,PHY-SEC,SIZE`
    - It is the disk with the size of the Zvol and without partitions (e.g. `vdb`)
    - The `LOG-SEC` and `PHY-SEC` columns show the logical and physical sector sizes; for the new disk they should be
      4096, the value set in section 2
3. Format the disk with ext4
    - `sudo mkfs.ext4 -L postgres /dev/<DISK_NAME>`
    - This erases all data on the disk, so make sure that `<DISK_NAME>` is the new disk and not the system one
    - The whole disk is used without a partition table, so there is nothing to misalign with the Zvol blocks
4. Run the following command to check that the disk was formatted. The `FSTYPE` column of the new disk should show
   `ext4` and the `LABEL` column should show `postgres`. Copy the value of the `UUID` column of the new disk; you will
   need it in step 6
    - `lsblk -f`
5. Create the mount point directory
    - `sudo mkdir /mnt/postgres`
    - `sudo chattr +i /mnt/postgres`
        - Makes the empty directory on the system disk immutable. If the new disk fails to mount, nothing (e.g. Docker)
          can create the data directory in it, so the database cannot silently start writing to the system disk
        - The flag does not affect the mounted disk, only the directory underneath it
6. Add the disk to `/etc/fstab` so that it is mounted on every boot
    - `echo "UUID=<DISK_UUID> /mnt/postgres ext4 defaults,noatime 0 2" | sudo tee -a /etc/fstab`
        - A UUID is used because device names like `vdb` may change between boots
        - `noatime` stops the filesystem from writing a last access time on every read
7. Reload systemd and mount everything from `/etc/fstab`
    - `sudo systemctl daemon-reload`
    - `sudo mount -a`
8. Check that the disk is mounted
    - `df -h /mnt/postgres`
9. Create the PostgreSQL data directory on the mounted disk
    - `sudo mkdir /mnt/postgres/data`
    - Do not use `/mnt/postgres` itself as the PostgreSQL data directory: the filesystem root contains the `lost+found`
      directory, and PostgreSQL raises an error if its data directory is not empty
