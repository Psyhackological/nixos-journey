# NixOS Journey

[Install from USB](#1-boot-the-minimal-usb) · [Niri and Waybar](#niri-and-waybar) · [Tools](#personal-tools) · [Helix](#helix) · [Rebuild](#rebuild-safely) · [Performance](#kernel-and-performance) · [Power and graphics](#power-and-graphics) · [Roll back](#roll-back-a-change) · [Snapshots](#btrfs-snapshots) · [Disk layout](#disk-layout)

My System76 laptop has Intel and NVIDIA graphics. This flake sets up NixOS 26.11
with Limine and encrypted Btrfs. Choose COSMIC or Niri at login.

## 1. Boot the minimal USB

> [!WARNING]
> This is a fresh install. Back up the entire drive to another device before you start.

Plug in the charger and boot the [NixOS minimal x86_64 ISO](https://nixos.org/download/)
in **UEFI mode** with Secure Boot off.

Allow about 5 minutes for setup. With a prebuilt kernel, the install takes
roughly 30–90 minutes, depending on your download speed.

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

Nix may ask about `cache.lantian.pub` and its signing key. Accept both only if
you trust the [kernel maintainer's binary cache](https://github.com/xddxdd/nix-cachyos-kernel/blob/release/docs/binary-cache.md).
Declining can add hours to the install while Nix compiles the kernel.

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

Stay online. NixOS downloads COSMIC and the [personal tools](#personal-tools).
The first install also builds Pipelight and `labctl` from source.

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
login screen. Waybar starts with Niri. To switch back, choose **⏻ → Log out**
in Waybar or press **Super + Shift + E**. Confirm and choose **COSMIC** at login.

Open X11 apps as usual. [Niri starts `xwayland-satellite` on demand](https://niri-wm.github.io/niri/Xwayland.html)
and sets `DISPLAY` for you.

| Shortcut in Niri | Action |
| --- | --- |
| Super + D | Find an app with Fuzzel |
| Super + T | Open Alacritty |
| Super + B | Open Mullvad Browser |
| Super + Alt + L | Lock the screen |
| Super + Shift + / | Show the shortcut list |

**Niri locks before suspend and after 10 minutes of inactivity.** Unlock with
your login password. Waybar's eye icon pauses idle locking for presentations.
The screen still locks before suspend.

To change the delay, edit `timeout = 600;` in [home.nix](home.nix). The value
is in seconds. COSMIC uses its own lock settings.

[Home Manager](home.nix) sets up the desktop for `konradkon`. Edit the
[Niri shortcuts](.config/niri/config.kdl), [Waybar modules](.config/waybar/config.jsonc)
or [power menu](.config/waybar/power_menu.xml) in `/etc/nixos`. Home Manager
links these files into `~/.config` and backs up conflicting files with the
suffix `.hm-backup`.

## Personal tools

Home Manager installs the [Python, Go and Rust tools](packages.nix) for
`konradkon`. A [rebuild](#rebuild-safely) applies changes to the list.

- `sudo nix flake update pipelight` in `/etc/nixos` updates just
  [Pipelight](https://github.com/crocuda/pipelight).
- [`labctl` for iximiuz Labs](https://github.com/iximiuz/labctl) has its own
  version and hashes in [extra-packages.nix](extra-packages.nix).
- Ringboard saves clipboard history in Wayland sessions. Open it with `ringboard-egui`.

**Moving from uv, Go or Cargo?** Check `type -a labctl pipelight hx` in a new
terminal before removing old copies. Your shell runs the first match in `PATH`.
Check your configs for chezmoi 2.x and golangci-lint 2.x. Keep
`tidal-dl-ng-for-dj` in uv if you use it.

Edit [home.nix](home.nix) to change how these apps work.

- Run `zellij` in Alacritty. Press **Ctrl + G** to pass shortcuts like Helix's
  **Ctrl + O** through to the editor. Press **Ctrl + G** again to unlock Zellij.
- Git opens Helix for commit messages and uses Difftastic for diffs.
  Run `git diff --no-ext-diff` for a plain patch.
- `yt-dlp` saves downloads to `~/Videos/yt-dlp/<channel>/<title>.<ext>`.
  Use `yt-dlp -P ~/Downloads URL` to change the folder for one download.
- mpv starts paused. Press **F5** to speed through silence, **F2** to toggle
  silence skipping and **q** to quit and save your place. **Shift + S** starts
  and stops saving every frame to `~/Pictures/mpv/`.

## Helix

Run `hx .` from the root of this repo or from `/etc/nixos`. The
[project settings](.helix/languages.toml) let `nixd` complete NixOS and
Home Manager options from this flake. Press **Ctrl + O** to inspect the
read-only config. To change it, edit [home.nix](home.nix) and [rebuild](#rebuild-safely).

For Go and Rust, start Helix inside the project's development shell so it can
find the compilers and run commands like `cargo asm`. If the project has no
shell, run this from its root.

```sh
nix shell nixpkgs#go nixpkgs#cargo nixpkgs#rustc nixpkgs#gcc --command hx .
```

- Go fixes imports with `goimports` and formats with `gofumpt` on save.
- Rust Analyzer runs Clippy. Tinymist formats Typst files with Typstyle.
- Use `:format` for KDL. Saving alone preserves the alignment in Niri's config.
- For CSV, use `csvlens file.csv` to browse rows and `xan` to query them.

Run `hx --health rust` or `hx --health go` to check language servers and debuggers.
To check the Nix files without editing them, run the following from the flake
root. Use `nix fmt` to apply formatting.

```sh
nixfmt --check ./*.nix
statix check .
deadnix --fail .
nix flake check --no-build --no-update-lock-file
```

## Rebuild safely

Edit your configuration in `/etc/nixos`. Leave `hardware-configuration.nix` next to
the flake. If you use Git there, track every file the flake reads, including
`home.nix`, `packages.nix`, `extra-packages.nix` and the files under `.config/`.
Keep `system.stateVersion` and `home.stateVersion` at their original values.

One command applies both the system and Home Manager changes.

```sh
sudo nixos-rebuild switch --flake /etc/nixos#nixos
```

Rebuilding leaves your partitions alone. If you also want to update the pinned
inputs, run `sudo nix flake update` in `/etc/nixos` before rebuilding.

## Kernel and performance

**Reboot after changing the kernel or its boot parameters.** Run `uname -r`
and look for `-cachyos-lto`. Check that `cat /sys/module/zswap/parameters/enabled`
prints `N` so only zram compresses swap.
If the new kernel won't boot, pick the previous generation in [Limine](#roll-back-a-change).

Both desktops use these [CachyOS settings](https://github.com/CachyOS/CachyOS-Settings).

- [Ananicy](https://github.com/CachyOS/ananicy-rules) adjusts process priorities.
  With native Factorio running, `ps -C factorio -o comm,ni` should show `-5`.
- `ntsync` is available to compatible Wine and Proton games. Steam keeps its
  usual compatibility tools.
- `zramctl` shows how much RAM compressed swap uses. Its capacity matches
  installed RAM and it allocates space as needed.
- Under sustained memory pressure, `systemd-oomd` can stop apps or services.
  Run `oomctl` to see which groups it monitors.
- The [disk rules](configuration.nix) limit pending writes on slow drives,
  especially USB sticks. Always eject them before unplugging.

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
| I lost a file in `/home` | [Recover it from a snapshot](#btrfs-snapshots) or use your external backup. Switching generations won't bring it back. |

[NixOS adds up to 10 generations to Limine](https://github.com/NixOS/nixpkgs/blob/nixos-26.11/nixos/modules/system/boot/loader/limine/limine-install.py).
Weekly garbage collection can remove generations older than 35 days.

## Btrfs snapshots

[Snapper](https://manpages.opensuse.org/Tumbleweed/snapper/snapper-configs.5.en.html)
takes separate snapshots of `/` and `/home` every hour. If the laptop was off
when a snapshot was due, Snapper takes one at the next boot.

Hourly cleanup keeps **12 hourly, 7 daily and 4 weekly** snapshots per
subvolume. A single snapshot can count toward several limits.

After a [rebuild](#rebuild-safely), check the timers and list the snapshots.

```sh
systemctl list-timers 'snapper-*'
sudo snapper -c root list
sudo snapper -c home list
```

To take the first pair right away, run `sudo systemctl start --wait snapper-timeline.service`.

**Recover a file** by replacing `42` with the snapshot number from the `home`
list and `Documents/notes.txt` with the path you need. This copies the file
under a new name so you can compare versions.

```sh
sudo cp -ip /home/.snapshots/42/snapshot/konradkon/Documents/notes.txt ~/notes.recovered.txt
```

Snapshots stay on the same encrypted drive and don't appear in Limine.
They can keep deleted files on disk until cleanup. Check free space with
`sudo btrfs filesystem usage /` and keep an external backup in case the drive fails.

## Disk layout

- The **2 GiB EFI partition** at `/boot` stores Limine, kernels and initrds unencrypted. Check free space with `df -h /boot`.
- Disko gives **90% of the whole disk** to the LUKS2 partition `cryptroot`, rounded down to the nearest MiB. The initrd unlocks it at boot.
- The EFI partition, GPT headers and alignment gaps come out of the remaining 10%. Disko leaves the rest unallocated.

The four mounted subvolumes share one Zstd-compressed Btrfs filesystem.

| Subvolume | Mount | Contents |
| --- | --- | --- |
| `@` | `/` | System files and state |
| `@home` | `/home` | Personal files |
| `@nix` | `/nix` | Nix store and profiles |
| `@log` | `/var/log` | Logs |

A [snapshot of `@`](https://btrfs.readthedocs.io/en/latest/Subvolumes.html) leaves
out the other three subvolumes. Snapper covers `@home` separately and skips
`@nix` and `@log`.

One [monthly scrub](https://btrfs.readthedocs.io/en/latest/Scrub.html) checks all
subvolumes and snapshots. Run `sudo btrfs scrub status /` to see the last result.
