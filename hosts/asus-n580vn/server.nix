# Headless/server profile for this machine — no display manager, no audio.
{ ... }:

{
  imports = [
    ../../server/lid-switch.nix
    ../../server/openssh.nix
    ../../server/laptop-aliases.nix
  ];

  services.ecsAnywhere = {
    enable = true;
    cluster = "EDUP-EDUPCluster1A47ED1C-EPVTbhXA48BW";
    region = "eu-central-1";
  };
}
