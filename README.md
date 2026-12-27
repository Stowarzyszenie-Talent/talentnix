# Talentnix

This repo contains a nix flake with:

- a NixOS module for the "Talentop"s (Talent's laptops used e.g. on camps)
- an installer for the aforementioned system

### Building the ISO

Prerequisites:

- nix with the `nix-command` and `flakes` experimental features
- an internet connection for downloading roughly 1.5GB (usually only for the first build)

Steps:

1. `nix build .#installer-iso` in the repo root
2. The ISO is in result/iso

### Installation

1. Get the ISO
2. Flash it to a pendrive (`dd if=iso.iso of=/dev/sdX` should do the trick)
3. Boot the pendrive. If you don't have ethernet, set wifi up in another tty.
4. Follow the on-screen instructions
     - the hostname ought to be `talentop-XXX` where XXX is the code from a sticker
     - pay attention to the prompt about clearing the user's home
     - if prompted, enter the GRUB password and the Linux root password from the `talentopy/root-install` entry in TalentPass

Installation replaces the disk's partition table. The installer uses `systemd-repart` (`installer/repart.d`) to size `/`, `/home`, `/worker` and swap according to the disk capacity, with at least 24 GiB for `/`. The BIOS boot and EFI partitions have fixed sizes. If the machine has a single disk of at least 300 GiB, the installer uses it without asking for the device path; otherwise it lists the SATA/SCSI, NVMe and virtio disks of at least 300 GiB and asks which one to use. Smaller disks and other devices are neither listed nor accepted.

The installer reads per-host settings from `/config/<MAC>` and the hostname from `/hostname/<MAC>` under the Flash base URL. The base is `https://flash.talent.edu.pl/talentnix` on `master` and `https://flash.talent.edu.pl/oinix` on `oi`.

To fetch password hashes automatically, set `SET_GRUB_PWD=true` with `GRUB_PWD_FILE`, and `SET_ROOT_PWD=true` with `ROOT_PWD_FILE`, in the per-host configuration. Both files must be served over HTTPS and contain one line. The GRUB file takes a `grub-mkpasswd-pbkdf2` hash, and the root file takes a yescrypt or SHA-512 crypt hash. The installer prompts for a password if automatic fetching is disabled, the URL is missing, the download fails, or the hash is invalid. Both hashes are stored under `/var/lib/talentnix` on the installed system.

### talentcfg-client

Each talentop's `/etc/nixos/flake.nix` adds the [talentcfg client](https://git.kuraczyk.net/st/talentcfg-client) as its own `talentcfg` input and configures the service there (see `installer/template/flake.nix`). The ISO carries the client already built from this repo's `talentcfg-client` input, so installing does not compile it. To ship a new client version on the ISO, run `nix flake update talentcfg-client` here and build a new ISO.

### Hibernation

A talentop hibernates to its swap partition, which the installer makes 32 GiB on every disk it accepts. It can be started from the "Log Out" window or with `systemctl hibernate`, and happens on its own when the battery is critically low. Closing the lid still suspends.

Resuming is not a boot: the home folder is not cleared, even if it is set to be cleared on every boot. A talentop that gets this configuration through an update has to be rebooted once before it can hibernate in BIOS mode.

### Updating

If the nixos release in this repo was changed, then it is preferable to
reinstall from a new ISO in order to avoid large downloads.

Otherwise:

1. Get an internet connection on the talentop
2. `su` to root and `cd /etc/nixos`
3. Run `nix flake lock --update-input talentnix` and `nixos-rebuild switch`
