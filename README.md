# NixOS Journey

[Install from USB](#1-boot-the-minimal-usb) · [Niri and Waybar](#niri-and-waybar) · [Rebuild](#rebuild-safely) · [Power and graphics](#power-and-graphics) · [Roll back](#roll-back-a-change) · [Disk layout](#disk-layout)

My System76 laptop has Intel and NVIDIA graphics. This flake sets up NixOS 26.11
with Limine and encrypted Btrfs. Choose COSMIC or Niri at login.

## 1. Boot the minimal USB

> [!WARNING]
> This is a fresh install. Back up the entire drive to another device before you start.

Plug in the charger and boot the [NixOS minimal x86_64 ISO](https://nixos.org/download/)
in **UEFI mode** with Secure Boot off.

Allow about 5 minutes for setup. The install takes roughly 30–90 minutes,
depending on your download speed.

## 2. Get online

The [minimal installer](https://nixos.org/manual/nixos/stable/) includes NetworkManager
and Git. Ethernet should connect automatically if your network uses DHCP.

For Wi-Fi, run `nmtui` and choose **Activate a connection**. Select your network,
enter the password and quit.

```sh
nmcli device status
```

Look for `connected` next to your Wi-Fi or Ethernet device before you continue.

## 3. Clone and check the laptop

The [installer](install.sh) scans your hardware, evaluates the flake and builds
the [Disko script](https://github.com/nix-community/disko/blob/master/docs/quickstart.md)
pinned in the lockfile. **With `--check`, it stops before partitioning.**

```sh
git clone https://github.com/Psyhackological/nixos-journey.git && cd nixos-journey
lspci | grep -Ei 'VGA|3D|Display'
sudo ./install.sh --check
```

- [ ] The **model, serial number and size** match the drive I want to erase.
- [ ] The Intel (`00:02.0`) and NVIDIA (`01:00.0`) addresses match the ones in [configuration.nix](configuration.nix).
- [ ] My backup is on another device.

If the drive ID differs, run `ls -l /dev/disk/by-id/` and find the whole drive.
Skip entries ending in `-partN`. Update [disko.nix](disko.nix) and run the check again.

## 4. Install

> [!CAUTION]
> **Confirming the wipe erases every partition on the selected drive.**

Stay online. NixOS downloads COSMIC during the install.

```sh
sudo ./install.sh
```

1. Check the drive one last time. Type `yes` to erase it. Any other answer cancels.
2. Enter a new LUKS passphrase twice using the Polish `pl2` keyboard layout. You'll need it at every boot.
3. When the download finishes, set the root password.
4. Choose a password for `konradkon` to log in to COSMIC.
5. When you see `Installed`, run `sudo reboot` and remove the USB drive.

If you used Wi-Fi, reconnect in COSMIC. The installer doesn't copy your Wi-Fi password.

<details>
<summary>If the download fails after formatting</summary>

Stay in the live session and reconnect with `nmtui`. You can retry the install
without formatting the drive again.

1. Run `findmnt -R /mnt`. Check that `/mnt`, `/mnt/boot`, `/mnt/home`, `/mnt/nix` and `/mnt/var/log` are all mounted.
2. Check that `/mnt/etc/nixos/hardware-configuration.nix` exists.
3. If both checks pass, retry the install.

```sh
sudo nixos-install --no-update-lock-file --flake path:/mnt/etc/nixos#nixos &&
  sudo nixos-enter --root /mnt -- /nix/var/nix/profiles/system/sw/bin/passwd konradkon
```

</details>

## Niri and Waybar

**COSMIC is the default.** To try Niri, log out and choose **Niri** on the
login screen. Waybar starts with Niri. To switch back, press **Super + Shift + E**,
confirm and choose **COSMIC** at login.

Open X11 apps as usual. [Niri starts `xwayland-satellite` on demand](https://niri-wm.github.io/niri/Xwayland.html)
and sets `DISPLAY` for you.

| Shortcut in Niri | Action |
| --- | --- |
| Super + D | Find an app with Fuzzel |
| Super + T | Open Alacritty |
| Super + B | Open Mullvad Browser |
| Super + Alt + L | Lock the screen |
| Super + Shift + / | Show the shortcut list |

[Home Manager](home.nix) sets up the desktop for `konradkon`. Edit the
[Niri shortcuts](.config/niri/config.kdl), [Waybar modules](.config/waybar/config.jsonc)
or [power menu](.config/waybar/power_menu.xml) in `/etc/nixos`. Home Manager
links these files into `~/.config` and backs up conflicting files with the
suffix `.hm-backup`.

## Rebuild safely

Edit your configuration in `/etc/nixos`. Leave `hardware-configuration.nix` next to
the flake. If you use Git there, track every file the flake reads, including
`home.nix` and the files under `.config/`. Keep `system.stateVersion` and
`home.stateVersion` at their original values.

One command applies both the system and Home Manager changes.

```sh
sudo nixos-rebuild switch --flake /etc/nixos#nixos
```

Rebuilding leaves your partitions alone. If you also want to update the pinned
inputs, run `sudo nix flake update` in `/etc/nixos` before rebuilding.

## Power and graphics

Run `system76-power profile` to check the current [power profile](https://github.com/pop-os/system76-power#power-profiles).
You can switch profiles without rebooting.

| What you want | Command |
| --- | --- |
| Longer battery life | `system76-power profile battery` |
| Everyday use | `system76-power profile balanced` |
| Maximum performance | `system76-power profile performance` |

Battery mode can dim the screen and turn off the keyboard backlight.

NixOS sets up [hybrid graphics](https://github.com/pop-os/system76-power#hybrid).
Intel runs the desktop. To use NVIDIA for one app, run `nvidia-offload blender`,
replacing `blender` with the app's command. Run `system76-power graphics` to check
for `hybrid`.

On [supported laptops](https://download.nvidia.com/XFree86/Linux-x86_64/620.73.04/README/dynamicpowermanagement.html),
the NVIDIA GPU can sleep when idle. After a rebuild that changes the driver
settings, reboot once. Close apps using NVIDIA, unplug any displays connected
to it and wait a few seconds. The command below should print `suspended`.

```sh
cat /sys/bus/pci/devices/0000:01:00.0/power/runtime_status
```

## Roll back a change

| Problem | What to do |
| --- | --- |
| The new system won't boot | Open **NixOS generations** in Limine and pick the last version that worked. |
| I want to undo the last switch | Run `sudo nixos-rebuild switch --rollback`. Revert the edit in your configuration before the next rebuild. |
| I lost a file in `/home` | Restore the file from a backup or a snapshot of `@home`. Switching generations won't bring it back. |

[NixOS adds up to 10 generations to Limine](https://github.com/NixOS/nixpkgs/blob/nixos-26.11/nixos/modules/system/boot/loader/limine/limine-install.py).
Weekly garbage collection can remove generations older than 35 days.

Limine won't list Btrfs snapshots automatically. You can take snapshots by hand
with the included `btrfs` tool or schedule them with
[Snapper](https://github.com/NixOS/nixpkgs/blob/nixos-26.11/nixos/modules/services/misc/snapper.nix).

## Disk layout

- The **2 GiB EFI partition** at `/boot` stores Limine, kernels and initrds unencrypted. Check free space with `df -h /boot`.
- Disko gives **90% of the whole disk** to the LUKS2 partition `cryptroot`, rounded down to the nearest MiB. The initrd unlocks it at boot.
- The EFI partition, GPT headers and alignment gaps come out of the remaining 10%. Disko leaves the rest unallocated.

All four subvolumes share one Zstd-compressed Btrfs filesystem.

| Subvolume | Mount | Contents |
| --- | --- | --- |
| `@` | `/` | System files and state |
| `@home` | `/home` | Personal files |
| `@nix` | `/nix` | Nix store and profiles |
| `@log` | `/var/log` | Logs |

A [snapshot of `@`](https://btrfs.readthedocs.io/en/latest/Subvolumes.html) leaves
out the other three subvolumes. Take a separate snapshot of your home directory
if you want to include your personal files.

One [monthly scrub](https://btrfs.readthedocs.io/en/latest/Scrub.html) checks all
four subvolumes. Run `sudo btrfs scrub status /` to see the last result.
Btrfs needs a good copy to repair damaged data, so keep a backup on another device.
