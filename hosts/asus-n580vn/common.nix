# Host-level settings shared by every variant of this machine. GUI-only bits
# live in ./desktop.nix.
{ config, pkgs, ... }:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "asus-n580vn";
  networking.networkmanager.enable = true;

  system.stateVersion = "26.05";
  home-manager.users.kirill.home.stateVersion = "26.05";
}
