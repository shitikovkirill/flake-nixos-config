# Quick Start

## Prerequisites

Enable experimental Nix features:

```bash
mkdir -p ~/.config/nix/
echo "experimental-features = nix-command flakes" > ~/.config/nix/nix.conf
```

## Building the System

Four `nixosConfigurations` are defined. Both `hosts/asus-n56vj/` and
`hosts/asus-n580vn/` have two roles sharing the same hardware: a
`-desktop` GUI workstation and a headless `-server` variant
(`asus-n56vj-server` also runs docker/k3s). Build whichever one a given
machine should currently run as — this is a dry build, it doesn't touch the
running system:

```bash
nix build .#nixosConfigurations.asus-n56vj-desktop.config.system.build.toplevel --no-link
# or asus-n56vj-server / asus-n580vn-desktop / asus-n580vn-server
```

## Applying Changes

Apply the system configuration:

```bash
sudo nixos-rebuild switch --flake .#asus-n56vj-desktop
# or asus-n56vj-server / asus-n580vn-desktop / asus-n580vn-server
```

## Next Steps

- See [Docker Registry](./server/docker-registry.md) for registry setup
- See [Architecture](./architecture.md) for a system overview
