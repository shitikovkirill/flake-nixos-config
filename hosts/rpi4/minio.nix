{ config, ... }:
let
  domain = "minio-rp.home";
  dataDir = "/ssd/minio/data";
in
{
  # minio is marked insecure in nixpkgs (abandoned upstream, several
  # unpatched CVEs incl. auth-bypass object writes) -- same tradeoff
  # already accepted for minio.home on asus-n56vj (profiles/service/
  # minio.nix). Only reachable here via Caddy on the LAN, not exposed
  # to the internet.
  nixpkgs.config.permittedInsecurePackages = [
    "minio-2025-10-15T17-29-55Z"
  ];

  services.minio = {
    enable = true;
    listenAddress = "127.0.0.1:9000";
    consoleAddress = "127.0.0.1:9001";
    dataDir = [ dataDir ];
    rootCredentialsFile = config.sops.secrets.minio_root_credentials.path;
  };

  systemd.services.minio.environment.MINIO_BROWSER_REDIRECT_URL = "https://ui.${domain}/";

  # /ssd is mounted with `nofail` (storage.nix), so nothing normally blocks
  # minio.service from starting -- and tmpfiles from creating dataDir --
  # before the real disk is mounted over /ssd. That race is what produces
  # the "file access denied" FATAL on boot: minio ends up pointed at a
  # directory created on the wrong filesystem.
  systemd.services.minio.unitConfig.RequiresMountsFor = [ dataDir ];

  systemd.tmpfiles.rules = [
    "d ${dataDir} 0750 minio minio -"
  ];

  # Same pattern as vault.home/sync.home elsewhere on this host: Caddy with
  # a self-signed cert, since there's no public DNS for *.home names to get
  # a real ACME cert against.
  services.caddy.virtualHosts = {
    "${domain}".extraConfig = ''
      tls internal
      reverse_proxy 127.0.0.1:9000
    '';
    "ui.${domain}".extraConfig = ''
      tls internal
      reverse_proxy 127.0.0.1:9001
    '';
  };

  networking.hosts."127.0.0.1" = [
    domain
    "ui.${domain}"
  ];
}
