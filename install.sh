#!/usr/bin/env bash
set -euo pipefail

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

[[ $# == 0 || ($# == 1 && $1 == --check) ]] || die 'Usage: sudo ./install.sh [--check]'
[[ $EUID == 0 ]] || die 'Run with sudo from the NixOS installer.'
grep -qx 'VARIANT_ID=installer' /etc/os-release || die 'Boot the NixOS minimal installer first.'
mountpoint -q /sys/firmware/efi/efivars || die 'Boot the installer in UEFI mode.'
secure_boot=/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c
if [[ -f $secure_boot ]]; then
  flag=$(od -An -tu1 -j4 -N1 "$secure_boot")
  [[ $flag =~ ^[[:space:]]*0$ ]] || die 'Disable Secure Boot for this Limine configuration.'
fi

echo '1/4  Checking the configuration against the detected hardware'
cd -- "$(dirname -- "$0")"
export NIX_CONFIG="${NIX_CONFIG:-}
extra-experimental-features = nix-command flakes"

# Nix skips untracked files in a Git checkout. Put the flake and the new
# hardware scan together in a temporary directory.
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp --parents flake.nix flake.lock configuration.nix disko.nix home.nix \
  gaming/*.nix home/*.nix packages/*.nix .helix/languages.toml \
  .config/niri/config.kdl .config/waybar/config.jsonc .config/waybar/power_menu.xml "$work/"
nixos-generate-config --show-hardware-config --no-filesystems >"$work/hardware-configuration.nix"
config="path:$work#nixosConfigurations.nixos.config"
nix eval --no-update-lock-file --raw "$config.system.build.toplevel.drvPath" >/dev/null
disk=$(nix eval --no-update-lock-file --raw "$config.disko.devices.disk.main.device")
[[ -b $disk && $(lsblk -dnro TYPE "$disk") == disk ]] || die "No whole disk at $disk. Check disko.nix."

mounts=$(lsblk -nro MOUNTPOINTS "$disk")
[[ -z $mounts && ! -e /dev/mapper/cryptroot ]] || die 'The target disk or cryptroot is in use.'
# Disko uses /dev/disk/by-partlabel. A duplicate label could point to another drive.
target_name=$(lsblk -dnro KNAME "$disk")
lsblk -nro PARTLABEL,PKNAME | while read -r label parent; do
  case "$label" in
    disk-main-ESP | disk-main-root)
      [[ $parent == "$target_name" ]] || die "Another drive has a $label partition. Disconnect it first."
      ;;
  esac
done
if findmnt -rn -o TARGET | grep -E '^/mnt(/|$)' >/dev/null; then
  die 'There are already mounts under /mnt. Check for an unfinished install.'
fi
bytes=$(blockdev --getsize64 "$disk")
# The remaining 10% needs room for the 2 GiB ESP and 2 MiB for GPT and alignment.
((bytes / 10 >= 2050 * 1024 * 1024)) || die 'Disk too small for 90% root and a 2 GiB ESP.'

echo '2/4  Building the pinned Disko installer'
disko=$(nix build --no-update-lock-file --no-link --print-out-paths "$config.system.build.destroyFormatMount")
lsblk -o NAME,MODEL,SERIAL,SIZE,TYPE,FSTYPE,MOUNTPOINTS "$disk"
if [[ ${1:-} == --check ]]; then
  echo "Checks passed for $disk. No partitions changed."
  exit 0
fi

[[ -t 0 ]] || die 'Run interactively on the installer console.'
echo '3/4  Check the model, serial and size above before typing yes.'
echo "Disko will erase ALL partitions on $disk and ask for a new LUKS passphrase."
loadkeys pl2
"$disko/bin/disko-destroy-format-mount"

for target in /mnt /mnt/boot /mnt/home /mnt/nix /mnt/var/log; do
  mountpoint -q "$target" || die "Expected mount is missing at $target."
done
findmnt -R /mnt
install -d /mnt/etc/nixos
cp -R "$work/." /mnt/etc/nixos/

echo '4/4  Installing NixOS. Set the root password when prompted.'
nixos-install --no-update-lock-file --flake path:/mnt/etc/nixos#nixos
echo 'Set the COSMIC login password for konradkon.'
nixos-enter --root /mnt -- /nix/var/nix/profiles/system/sw/bin/passwd konradkon
echo 'Installed. Reboot and remove the USB drive.'
