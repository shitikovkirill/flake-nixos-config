{ pkgs, ... }:
{
  nixpkgs.config.allowUnfree = true;

  time.timeZone = "Europe/Prague";
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Available on every host (desktop + server + rpi4) since this module
  # is in flake.nix's sharedModules.
  environment.systemPackages = [ pkgs.gotop ];

  imports = [
    ./dev-server-config.nix
    ./users
    ./data
    ./aliases.nix
  ];
}
