# Headless/server profile for this machine — no display manager, no audio.
{ ... }:

{
  imports = [
    ../../server/lid-switch.nix
    ../../server/openssh.nix
  ];
}
