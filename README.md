# NixOS Journey

**[Install from USB](#1-boot-the-minimal-usb)** · [Rebuild](#rebuild-safely) · [Roll back](#roll-back-a-change) · [Disk layout](#disk-layout)

NixOS 26.11 with COSMIC, Limine and encrypted Btrfs on my Intel/NVIDIA System76 laptop.

## 1. Boot the minimal USB

Use the [NixOS minimal x86_64 ISO](https://nixos.org/download/). Boot in **UEFI mode**
with Secure Boot off. Plug in the charger. Allow about 5 minutes for setup and
30–90 minutes for installation, depending on download speed.

> [!WARNING]
> Back up the entire drive to another device first. This guide is for a fresh install.

## 2. Get online

Ethernet with DHCP should connect automatically. For Wi-Fi, run `nmtui` and
choose **Activate a connection**, select the network, enter its password and quit.

```sh
nmcli device status
```

**Continue when Wi-Fi or Ethernet says `connected`.** The [minimal installer](https://nixos.org/manual/nixos/stable/)
includes NetworkManager and Git.

## 3. Clone and check the laptop

```sh
git clone https://github.com/Psyhackological/nixos-journey.git && cd nixos-journey
lspci | grep -Ei 'VGA|3D|Display'
sudo ./install.sh --check
```

**`--check` stops before partitioning.** The [installer](install.sh) scans the
hardware, evaluates the flake and builds the pinned [Disko script](https://github.com/nix-community/disko/blob/master/docs/quickstart.md).
The desktop downloads during installation.

- [ ] The drive **model, serial and size** match the drive I want to erase.
- [ ] The GPU addresses match [configuration.nix](configuration.nix) — Intel `00:02.0` and NVIDIA `01:00.0`.
- [ ] My backup is on another device.

If the drive ID differs, use `ls -l /dev/disk/by-id/` to find the whole drive.
Edit [disko.nix](disko.nix), avoid any `-partN` entry and repeat the check.

## 4. Install

> [!CAUTION]
> **Confirming the wipe erases every partition on the selected drive.**

```sh
sudo ./install.sh
```

1. Check the drive again. **Type `yes` only to erase it.** Any other answer cancels.
2. Enter a new LUKS passphrase twice using the Polish `pl2` keyboard layout. You need it at every boot.
3. Set the root password when NixOS finishes downloading.
4. Set the password for `konradkon`. Use this one at the COSMIC login screen.
5. After `Installed` appears, run `sudo reboot` and remove the USB drive.

Reconnect Wi-Fi in COSMIC. The live USB's network credentials stay on the live system.

<details>
<summary>Download failed after formatting?</summary>

Stay in the live session. Reconnect with `nmtui`. Run `findmnt -R /mnt` and
check that `/mnt`, `/mnt/boot`, `/mnt/home`, `/mnt/nix` and `/mnt/var/log` are mounted.
If `/mnt/etc/nixos/hardware-configuration.nix` exists, retry just the install.

```sh
sudo nixos-install --no-update-lock-file --flake path:/mnt/etc/nixos#nixos &&
  sudo nixos-enter --root /mnt -- /nix/var/nix/profiles/system/sw/bin/passwd konradkon
```

</details>

## Rebuild safely

Edit the installed files in `/etc/nixos`. Keep the generated `hardware-configuration.nix`
beside the flake. Track it if you use Git there. Keep `system.stateVersion` at the
original install version.

```sh
sudo nixos-rebuild switch --flake /etc/nixos#nixos
```

Rebuilds leave partitions alone. To refresh pinned inputs, run `sudo nix flake update`
in `/etc/nixos` before rebuilding.

## Roll back a change

| What went wrong? | What to do |
| --- | --- |
| New system fails to boot | In Limine, open **NixOS generations** and select an older working entry. |
| Undo the last system switch | Run `sudo nixos-rebuild switch --rollback`. Revert the source change before rebuilding. |
| Lost a file in `/home` | Restore a backup or an existing snapshot of `@home`. Switching generations keeps your files as they are. |

[NixOS adds up to 10 generations to Limine](https://github.com/NixOS/nixpkgs/blob/nixos-26.11/nixos/modules/system/boot/loader/limine/limine-install.py).
Weekly garbage collection can remove generations older than 35 days.

Btrfs snapshots have no automatic boot entries. The included `btrfs` tool can
take manual snapshots. For scheduled snapshots, configure
[Snapper](https://github.com/NixOS/nixpkgs/blob/nixos-26.11/nixos/modules/services/misc/snapper.nix).

## Disk layout

- **2 GiB EFI** at `/boot` holds Limine, kernels and initrds unencrypted. Check space with `df -h /boot`.
- **90% of the whole disk** goes to LUKS2 `cryptroot`, rounded down to MiB. The initrd unlocks it.
- **Unallocated space** is the remaining 10% minus EFI, GPT and alignment.

All four subvolumes share one Zstd-compressed Btrfs filesystem.

| Subvolume | Mount | Contents |
| --- | --- | --- |
| `@` | `/` | System files and state |
| `@home` | `/home` | Personal files |
| `@nix` | `/nix` | Nix store and profiles |
| `@log` | `/var/log` | Logs |

A [snapshot of `@`](https://btrfs.readthedocs.io/en/latest/Subvolumes.html) excludes
the other three. One [monthly scrub](https://btrfs.readthedocs.io/en/latest/Scrub.html)
checks the shared filesystem. Run `sudo btrfs scrub status /` to see the last result.
Keep backups on another device for damage that has no good local copy.
