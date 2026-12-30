# NixOS Journey

**[Rebuild](#rebuild-safely)** to apply changes to an existing system.

**[Install from USB](#1-boot-the-minimal-usb)** only if you intend to erase the selected drive.

My System76 laptop has Intel and NVIDIA graphics. This flake installs NixOS 26.11
with Limine and encrypted Btrfs. Choose COSMIC or Niri at login.

- [Niri and Waybar](#niri-and-waybar) · [Power and graphics](#power-and-graphics) · [Steam](#steam) · [Virtual machines](#virtual-machines) · [Kernel and performance](#kernel-and-performance)
- [Personal tools](#personal-tools) · [Fish](#fish) · [Python](#python) · [Rust](#rust-toolchain) · [Helix](#helix) · [SSH with Bitwarden and Pangolin](#ssh-with-bitwarden-and-pangolin)
- [Roll back a change](#roll-back-a-change) · [Btrfs snapshots](#btrfs-snapshots) · [Disk layout](#disk-layout)

## 1. Boot the minimal USB

> [!WARNING]
> Back up the entire drive to another device before you start.

Allow about **5 minutes for setup**. With a prebuilt kernel, installation takes
roughly **30–90 minutes**, depending on your download speed.

1. Plug in the charger.
2. Boot the [NixOS minimal x86_64 ISO](https://nixos.org/download/) in **UEFI mode** with Secure Boot off.

## 2. Get online

The [minimal installer](https://nixos.org/manual/nixos/stable/) includes NetworkManager and Git.

**Ethernet** should connect automatically if your network uses DHCP.

For **Wi-Fi**, run `nmtui` and choose **Activate a connection**. Select your
network, enter the password and quit.

```sh
nmcli device status
```

Continue when your Wi-Fi or Ethernet device shows `connected`.

## 3. Clone and check the laptop

**With `--check`, the [installer](install.sh) stops before partitioning.**
It scans the hardware, evaluates the flake and builds the [Disko script](https://github.com/nix-community/disko/blob/master/docs/quickstart.md)
pinned in the lockfile.

```sh
git clone https://github.com/Psyhackological/nixos-journey.git && cd nixos-journey
lspci | grep -Ei 'VGA|3D|Display'
sudo ./install.sh --check
```

If Nix asks about extra caches and signing keys, accept them only if you trust
the [CachyOS kernel cache](https://github.com/xddxdd/nix-cachyos-kernel/blob/release/docs/binary-cache.md)
and the [community CUDA cache](https://cache.nixos-cuda.org/). Without them,
Nix may spend hours compiling the kernel and Blender locally.

A successful check ends with "No partitions changed."
**Stop if any of these checks fail.**

- [ ] The **model, serial number and size** match the drive I want to erase.
- [ ] The Intel (`00:02.0`) and NVIDIA (`01:00.0`) addresses match [configuration.nix](configuration.nix).
- [ ] My backup is on another device.

If the drive ID differs, run `ls -l /dev/disk/by-id/` and find the whole drive.
Skip entries ending in `-partN`. Update [disko.nix](disko.nix) and repeat the check.

## 4. Install

Stay online while NixOS downloads COSMIC and the [personal tools](#personal-tools).
The first install also builds Pipelight and `labctl` from source.

> [!CAUTION]
> **Confirming the wipe erases every partition on the selected drive.**

```sh
sudo ./install.sh
```

1. Check the drive again. Type `yes` to erase it. Any other answer cancels.
2. Enter a new LUKS passphrase twice on the Polish `pl2` keyboard layout.
   You'll need it at every boot.
3. When the download finishes, set the root password.
4. Set the COSMIC login password for `konradkon`.
5. When you see `Installed`, run `sudo reboot` and remove the USB drive.

If you used Wi-Fi, reconnect in COSMIC. The installer doesn't copy your Wi-Fi password.

<details>
<summary>Download failed after formatting? Retry without wiping the drive again</summary>

Stay in the live USB session. **Skip the disk setup this time.**

1. Reconnect with `nmtui`.
2. Run `findmnt -R /mnt`. Check that `/mnt`, `/mnt/boot`, `/mnt/home`,
   `/mnt/nix` and `/mnt/var/log` are all mounted.
3. Check that `/mnt/etc/nixos/hardware-configuration.nix` exists.

Retry only if all five mounts and the file are present.

```sh
sudo nixos-install --no-update-lock-file --flake path:/mnt/etc/nixos#nixos &&
  sudo nixos-enter --root /mnt -- /nix/var/nix/profiles/system/sw/bin/passwd konradkon
```

</details>

## Niri and Waybar

**COSMIC is the default.** To try Niri, log out and choose **Niri** at login.
Waybar starts only with Niri.

| Shortcut in Niri | Action |
| --- | --- |
| Super + D | Find an app with Fuzzel |
| Super + T | Open Alacritty |
| Super + B | Open Mullvad Browser |
| Super + Alt + L | Lock the screen |
| Super + Shift + / | Show the shortcut list |

To switch back, choose **⏻ → Log out** in Waybar or press **Super + Shift + E**.
Confirm, then choose **COSMIC** at login.

Open X11 apps as usual. [Niri starts `xwayland-satellite` on demand](https://niri-wm.github.io/niri/Xwayland.html)
and sets `DISPLAY` for you.

**Niri locks after 10 minutes of inactivity and before suspend.** Unlock with
your login password. Click Waybar's eye icon to pause idle locking during a
presentation. The screen still locks before suspend.

To change the idle delay, edit `timeout = 600;` in [home.nix](home.nix).
The value is in seconds. COSMIC has its own lock settings.

Edit the [Niri shortcuts](.config/niri/config.kdl), [Waybar modules](.config/waybar/config.jsonc)
or [power menu](.config/waybar/power_menu.xml) in `/etc/nixos`.
[Home Manager](home.nix) links the files into `~/.config` for `konradkon`
and backs up conflicting files with the suffix `.hm-backup`.

## Personal tools

Edit [packages/default.nix](packages/default.nix) to change the tools and
desktop apps [Home Manager](home.nix) installs for `konradkon`. To add a local
package, put its definition in `packages/` and add a `callPackage` entry to
the list. The [installer](install.sh) copies `packages/*.nix` automatically.
[Rebuild](#rebuild-safely) to apply the changes.

- To update [Pipelight](https://github.com/crocuda/pipelight), edit the version,
  commit and source hash in [packages/pipelight.nix](packages/pipelight.nix).
  Nix reads the crate checksums from that commit's `Cargo.lock`.
- For [`labctl` from iximiuz Labs](https://github.com/iximiuz/labctl), edit the
  version and hashes in [packages/labctl.nix](packages/labctl.nix).
- Run `ringboard-egui` to open Ringboard's clipboard history in a Wayland session.

To reuse either package in another configuration, copy its file into a
`packages/` directory beside `home.nix` and add the corresponding entry to
`home.packages`. Nixpkgs supplies the build dependencies through `callPackage`.

```nix
home.packages = [
  (pkgs.callPackage ./packages/labctl.nix { })
  (pkgs.callPackage ./packages/pipelight.nix { })
];
```

<details>
<summary>Moving from uv, Go or Cargo?</summary>

1. Open a new terminal and run `type -a labctl pipelight hx` before removing old copies.
   Your shell runs the first match in `PATH`.
2. Check your configs for chezmoi 2.x and golangci-lint 2.x.
3. Keep `tidal-dl-ng-for-dj` in uv if you use it.

</details>

Edit [home.nix](home.nix) to change these defaults.

- Git opens Helix for commit messages and uses Difftastic for diffs.
  Run `git diff --no-ext-diff` for a plain patch.
- `yt-dlp` saves files to `~/Videos/yt-dlp/<channel>/<title>.<ext>`.
  Use `yt-dlp -P ~/Downloads URL` to pick a different folder for one download.
- mpv starts paused. Press **F5** to speed through silence, **F2** to toggle
  silence skipping and **q** to quit and save your place. **Shift + S** starts
  and stops saving every frame to `~/Pictures/mpv/`.

### Fish

Edit [home/shell.nix](home/shell.nix) to configure Fish, Alacritty and Zellij.
After a [rebuild](#rebuild-safely), open a new terminal. Each interactive Fish
terminal starts a fresh Zellij session with a Starship prompt.

- Press **Tab** to complete commands and arguments. Carapace adds completions
  for supported tools.
- Press **Ctrl + R** to search Atuin history across directories with fuzzy
  matching. **Up Arrow** keeps Fish's usual history navigation.
- Zoxide learns the directories you visit. Use `z journey` to jump back to
  this repo or `zi` to choose a directory with fzf.
- Press **Ctrl + G** to pass shortcuts like **Ctrl + O** through to Helix.
  Press **Ctrl + G** again to unlock Zellij.

### Python

[Nix](packages/default.nix) installs Python 3 and debugpy.
[Home Manager](home/python.nix) configures uv, ty, Ruff and Helix. After a
[rebuild](#rebuild-safely), open a new terminal and run `type -a python3 uv uvx ty ruff`
to check for older tools in `~/.local/bin`.

In an existing [uv project](https://docs.astral.sh/uv/guides/projects/), run
these commands from the project root.

```sh
uv sync
hx --health python
hx .
```

`uv sync` creates or updates `.venv`. Use `uv add` to change dependencies and
`uv run` to run project commands. uv looks for Python on `PATH` because
`python-preference` is set to `only-system`. If a project needs another
version, enter a Nix shell that provides it before syncing.

- **ty** finds the project's `.venv` automatically. **Ruff** applies safe
  fixes, sorts imports and formats on save. The default line length is 100.
  A project's Ruff configuration takes precedence.
- **Debugging** works from the project root. Toggle a breakpoint with
  **Space → G → b**, then press **Esc**. Run `:debug-start venv main.py` for
  `.venv/bin/python` or `:debug-start script main.py` for Nix Python.
  Replace `main.py` with the script's path. Continue with **Space → G → c**.

For a [Nix-only project](https://nix.dev/guides/recipes/python-environment),
add `(pkgs.python3.withPackages (ps: [ ps.requests ps.pytest ]))` to the
development shell's packages and open Helix with `nix develop --command hx .`.
This supplies the dependencies without a separate `.venv`.

### Rust toolchain

Home Manager installs the latest stable [Rust toolchain](home/rust.nix)
available in the [oxalica/rust-overlay](https://github.com/oxalica/rust-overlay)
revision pinned in [flake.lock](flake.lock). It includes rustc, Cargo, Clippy,
rustfmt, LLVM tools, Rust sources and Rust Analyzer for Helix.
You don't need rustup.

[Cargo settings](home/rust.nix) in `~/.cargo/config.toml` select
[mold](https://github.com/rui314/mold) by default for
`x86_64-unknown-linux-gnu` builds.

After a [rebuild](#rebuild-safely), open a new terminal and check the tools.

```sh
type -a rustc cargo rust-analyzer
rustc --version
cargo --version
cargo clippy --version
cargo fmt --version
rust-analyzer --version
mold --version
```

If an older installation in `~/.cargo/bin` appears first, check your shell's
`PATH`. To update Rust independently of Nixpkgs, run
`sudo nix flake update rust-overlay` in `/etc/nixos` and [rebuild](#rebuild-safely).

To confirm which linker Cargo used, run `cargo build` in a binary crate, then
run `readelf -p .comment target/debug/NAME` with the binary's name in place
of `NAME`. Look for `mold` in the output.

### SSH with Bitwarden and Pangolin

[Home Manager](home/ssh.nix) writes `~/.ssh/config` and sets public-key
authentication for all hosts. Keep private host rules in `~/.ssh/config.local`
with permissions `0600`. OpenSSH reads that file first, so you can edit it
without rebuilding. Back it up separately and restore it on each machine.

After a [rebuild](#rebuild-safely), log out and back in. Home Manager starts
Bitwarden Desktop in the background on both COSMIC and Niri. Leave Bitwarden's
own startup option off so it launches only once.

1. Open Bitwarden and choose **Self-hosted**.
2. Enter your Vaultwarden URL and sign in.
3. Go to **Settings → App settings** and turn on [Enable SSH agent](https://bitwarden.com/help/ssh-agent/).
4. Add your keys as **SSH key** items in the vault.
5. Run `ssh-add -l` and check that the fingerprints match your keys.

SSH and Git use `~/.bitwarden-ssh-agent.sock`. Run `ssh-add -L` and save
each matching **public** key line in its own file. Both `github.com` and
`github-personal` use `~/.ssh/github.pub`. Codeberg uses `~/.ssh/codeberg.pub`.
Keep the private keys in Bitwarden. For each private host, use
`IdentitiesOnly yes` and point `IdentityFile` at its matching `.pub` file.

Run `ssh -G github-personal` to check the resolved host, user and key path.
Test authentication with `ssh -T github-personal` or `ssh -T codeberg.org`.

**Connect to a [Pangolin SSH resource](https://docs.pangolin.net/manage/resources/private/ssh)**

1. Sign in with `pangolin login`.
2. Connect with `pangolin up`.
3. Run `pangolin ssh ALIAS` with the resource's alias.

## Helix

Run `hx .` from the root of this repo or from `/etc/nixos`. The
[project settings](.helix/languages.toml) let `nixd` complete NixOS and
Home Manager options from this flake.

Press **Ctrl + O** to inspect the read-only Helix config. Edit
[home/helix.nix](home/helix.nix) for editor settings, keybindings and most
languages, including Go and Bash. [Python](home/python.nix) and
[Rust](home/rust.nix) each configure their own language servers.
[Rebuild](#rebuild-safely) to apply changes.

Open Helix inside the project's development shell when it provides native
libraries or a specific compiler. Otherwise, the [Rust toolchain](#rust-toolchain)
is ready for `hx .` after a rebuild. For Go, run `nix shell nixpkgs#go --command hx .`.

- Saving a Go file fixes imports with `goimports` and formats it with `gofumpt`.
- Rust Analyzer runs Clippy. Tinymist formats Typst files with Typstyle.
- Use `:format` for KDL. Saving alone preserves the alignment in Niri's config.
- For CSV, use `csvlens file.csv` to browse rows and `xan` to query them.

Check language servers and debuggers with `hx --health rust` or `hx --health go`.

To check Nix files without editing them, run these commands from the flake root.

```sh
nixfmt --check ./*.nix ./gaming/*.nix ./home/*.nix ./packages/*.nix
statix check .
deadnix --fail .
nix flake check --no-build --no-update-lock-file
```

Use `nix fmt` to apply formatting.

## Rebuild safely

Rebuilding applies NixOS and Home Manager changes without touching your partitions.

1. Edit the files in `/etc/nixos`. Leave `hardware-configuration.nix` beside the flake.
   Keep the original values of `system.stateVersion` and `home.stateVersion`.
2. Keep [home.nix](home.nix) and the [home/](home/) directory together when
   copying changes. If you use Git in `/etc/nixos`, track every file the flake
   reads, including files under `gaming/`, `home/`, `packages/`, `.config/` and `.helix/`.
3. **Only if you want newer inputs**, run `sudo nix flake update` in `/etc/nixos`.
4. Apply the changes with the command below.

```sh
sudo nixos-rebuild switch --flake /etc/nixos#nixos
```

If Nix reports a missing file such as `home/python.nix`, check the directory
you passed to `--flake`. Restore the missing module from the same revision as
`home.nix`. If the file exists but Git lists it as untracked, run
`git add -- home/python.nix` there and retry the rebuild.

## Kernel and performance

**Reboot after changing the kernel or its boot parameters.** If the new
kernel won't boot, pick the previous generation in [Limine](#roll-back-a-change).

1. Run `uname -r` and look for `-cachyos-lto`.
2. Check that `cat /sys/module/zswap/parameters/enabled` prints `N`.
   Only zram should compress swap.

Both desktops use these [CachyOS settings](https://github.com/CachyOS/CachyOS-Settings).

- [Ananicy](https://github.com/CachyOS/ananicy-rules) adjusts process priorities.
  With native Factorio running, `ps -C factorio -o comm,ni` should show `-5`.
- Compatible Wine and Proton games can use `ntsync`.
- Run `zramctl` to see how much RAM compressed swap uses. Its capacity matches
  installed RAM, and it allocates space as needed.
- Under sustained memory pressure, `systemd-oomd` can stop apps or services.
  Run `oomctl` to see which groups it monitors.
- The [disk rules](configuration.nix) limit pending writes on slow drives,
  especially USB sticks. Always eject them before unplugging.

## Steam

Edit [gaming/steam.nix](gaming/steam.nix), [rebuild](#rebuild-safely), then
fully exit Steam and reopen it. The [nixos-steam module](https://github.com/parzivale/nixos-steam)
backs up each existing file it changes once, adding `.nixos-steam.bak` to its name.

- **GE-Proton** is the Steam Play default. Check Steam's compatibility settings.
  Native Linux builds and game-specific compatibility choices still take precedence.
  Nixpkgs supplies GE-Proton, so no separate download through ProtonUp is needed.
- **NVIDIA** offload applies to native and Proton games through
  `STEAM_GAME_LAUNCH_SHELL`. Start Steam normally. The client can stay on Intel,
  and existing launch options still work. Run `nvidia-smi` while playing to check
  which processes use the NVIDIA GPU.
- **Steam stays in English.** Games get a Polish locale and gettext tries
  Polish, then English (`LANGUAGE=pl:en`). [Steamworks games](https://partner.steamgames.com/doc/api/ISteamApps#GetCurrentGameLanguage)
  may follow Steam's language. For an exception, add a line inside
  `programs.steam.client`, such as `games."620".language = "polish";` for Portal 2.
  Some games have their own language menu.

## Virtual machines

[Rebuild](#rebuild-safely) and reboot once to load Intel KVM and pick up the
`kvm` and `libvirtd` groups. If `/dev/kvm` is missing, check that Intel VT-x
is enabled in the firmware.

**[Virtual Machine Manager](https://virt-manager.org/)** and `virsh` use the
system libvirt connection. Run these checks as `konradkon`. Look for
`qemu:///system` and an active `default` NAT network with autostart enabled.

```sh
virsh uri
virsh net-info default
virsh list --all
```

Open `virt-manager` to create a VM. Libvirt runs QEMU as `qemu-libvirtd`.
Use the system storage pool for disks and installation media. UEFI firmware,
an emulated TPM and VirtioFS are available.

**[Quickemu](https://github.com/quickemu-project/quickemu)** uses the same
QEMU/KVM build directly. Manage its VMs in [Quickgui](https://github.com/quickemu-project/quickgui)
or run these commands in a directory with room for the VM.

```sh
quickget ubuntu 24.04
quickemu --vm ubuntu-24.04.conf --display spice --viewer remote-viewer
```

Quickemu uses its own networking by default. To put a VM on libvirt's
`default` NAT network, add this line to its `.conf` file while it is off.

```sh
network="virbr0,helper=/run/wrappers/bin/qemu-bridge-helper"
```

Quickemu VMs do not appear in `virsh` or virt-manager automatically. To move
a guest, shut it down, copy its disk into the libvirt storage pool and choose
**Import existing disk image** in virt-manager. Match the original BIOS or
UEFI mode. A disk copy alone excludes firmware variables and TPM state.

## Power and graphics

Run `system76-power profile` to see the current [power profile](https://github.com/pop-os/system76-power#power-profiles).
You can switch profiles without rebooting.

| What you want | Command |
| --- | --- |
| Longer battery life | `system76-power profile battery` |
| Everyday use | `system76-power profile balanced` |
| Maximum performance | `system76-power profile performance` |

Battery mode can dim the screen and turn off the keyboard backlight.

With [hybrid graphics](https://github.com/pop-os/system76-power#hybrid), Intel
runs the desktop. Check that `system76-power graphics` prints `hybrid`.

Use `nvidia-offload blender` to run Blender's viewport on NVIDIA. For another
app, replace `blender` with its command. [Cycles rendering](#blender-gpu-rendering)
has its own device settings.

On [supported laptops](https://download.nvidia.com/XFree86/Linux-x86_64/620.73.04/README/dynamicpowermanagement.html),
the NVIDIA GPU can sleep when idle.

1. If you changed the driver settings, reboot once after rebuilding.
2. Close apps using NVIDIA and unplug any displays connected to it.
3. Wait a few seconds, then run the command below. Look for `suspended`.

```sh
cat /sys/bus/pci/devices/0000:01:00.0/power/runtime_status
```

### Blender GPU rendering

The flake installs `pkgsCuda.blender` with CUDA and OptiX support.

1. Open **Edit → Preferences → System → Cycles Render Devices**.
   Choose **OptiX** for an RTX card or **CUDA**, then tick your NVIDIA GPU.
2. For each scene, open **Render Properties**. Set **Render Engine** to
   **Cycles** and **Device** to **GPU Compute**.
3. Press **F12** to render. Run `nvtop` in a terminal to check GPU usage.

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

After a [rebuild](#rebuild-safely), check the timers and list both sets of snapshots.

```sh
systemctl list-timers 'snapper-*'
sudo snapper -c root list
sudo snapper -c home list
```

To take the first pair now, run `sudo systemctl start --wait snapper-timeline.service`.

**Recover a file under a new name**

1. Replace `42` with the snapshot number from the `home` list above.
2. Replace `Documents/notes.txt` with the path to your file.
3. Run the edited command. It saves a separate copy so you can compare versions.

```sh
sudo cp -ip /home/.snapshots/42/snapshot/konradkon/Documents/notes.txt ~/notes.recovered.txt
```

Snapshots stay on the same encrypted drive and don't appear in Limine.
**Keep an external backup in case the drive fails.** Deleted files can still
take up space until cleanup. Check free space with `sudo btrfs filesystem usage /`.

## Disk layout

- The **2 GiB EFI partition** at `/boot` stores Limine, kernels and initrds
  unencrypted. Check free space with `df -h /boot`.
- Disko assigns **90% of the whole disk** to the LUKS2 partition `cryptroot`,
  rounded down to the nearest MiB. The initrd unlocks it at boot.
- The remaining 10% covers the EFI partition, GPT headers and alignment gaps.
  Disko leaves the rest unallocated.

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
