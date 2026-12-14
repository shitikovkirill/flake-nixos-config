# Host-level settings shared by every variant of this machine. GUI-only bits
# live in ./desktop.nix.
{ config, pkgs, ... }:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "asus-n580vn";
  networking.networkmanager.enable = true;

  # Keep image layers and volumes on the 1 TB data HDD instead of the system
  # SSD. Covers the daemon's data-root (/srv/data/docker/data) and its
  # generated TLS material (/srv/data/docker/certs). The ordering against
  # srv-data.mount lives in ./storage.nix, next to the mount itself.
  services.dockerHost.home = "/srv/data/docker";

  system.stateVersion = "26.05";
  home-manager.users.kirill.home.stateVersion = "26.05";
}
