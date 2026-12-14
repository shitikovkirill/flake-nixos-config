# Headless server: closing the lid must never suspend the machine, or
# everything deployed on it goes unreachable until someone physically opens
# it back up. NixOS's default HandleLidSwitch is "suspend" regardless of
# power source/docked state, which is fine for a -desktop variant but wrong
# here. mkDefault so a host can still override this from its own config.
{ lib, ... }:
{
  services.logind.settings.Login = {
    HandleLidSwitch = lib.mkDefault "ignore";
    HandleLidSwitchExternalPower = lib.mkDefault "ignore";
    HandleLidSwitchDocked = lib.mkDefault "ignore";
  };
}
