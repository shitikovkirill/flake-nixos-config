# asus-n580vn

ASUS VivoBook Pro N580VN-FY062

Reinstalled from scratch under NixOS 26.05 (fresh partitions, no more
Manjaro dual-boot — see below), systemd-boot. Two roles: `asus-n580vn-desktop`
(KDE Plasma, Bluetooth) and `asus-n580vn-server` (headless, openssh).

Previously dual-booted a Manjaro install (`/dev/sdb3`) via GRUB + os-prober;
that disk was wiped during the reinstall, so this host is NixOS-only now.

See [Architecture](../../docs/pages/architecture.md) for how this fits into
the rest of the repo, and
[Development Environment](../../docs/pages/development/development.md) for
the profile list this host imports in `flake.nix`.
