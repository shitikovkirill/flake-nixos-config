{
  config,
  lib,
  pkgs,
  ...
}:

let
  hostName = "rpi4";
in
{
  imports = [
    ../../system
    ../../development/nix
    ../../development/common/bash.nix
    ../../development/common/git
    ../../development/common/direnv
    ../../development/common/h
  ];
  # ---------- Boot ----------
  boot.loader.grub.enable = false;
  boot.loader.generic-extlinux-compatible.enable = true;
  boot.loader.generic-extlinux-compatible.configurationLimit = 10;

  boot.kernelPackages = pkgs.linuxPackages;

  hardware.enableRedistributableFirmware = true;

  fileSystems."/".options = [ "noatime" ];

  networking.hostName = hostName;

  # ---------- Locale ----------
  i18n.defaultLocale = "en_US.UTF-8";

  security.sudo.wheelNeedsPassword = true;

  # ---------- SSH ----------
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = true;
      KbdInteractiveAuthentication = false;
    };
  };

  # ---------- Nix ----------
  nix.settings = {
    trusted-users = [
      "root"
      "kirill"
    ];
    auto-optimise-store = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # ---------- Resource tuning for a small board ----------
  zramSwap.enable = true;
  services.journald.extraConfig = ''
    SystemMaxUse=200M
  '';

  # ---------- Packages ----------
  environment.systemPackages = with pkgs; [
    htop
    curl
  ];

  system.stateVersion = "25.11";
}
