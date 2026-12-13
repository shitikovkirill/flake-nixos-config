{ config, pkgs, ... }:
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

  systemd.services.minio.environment.MINIO_BROWSER_REDIRECT_URL = "http://ui.${domain}/";

  environment.systemPackages = [ pkgs.minio-client ];

  # /ssd is mounted with `nofail` (storage.nix), so nothing normally blocks
  # minio.service from starting -- and tmpfiles from creating dataDir --
  # before the real disk is mounted over /ssd. That race is what produces
  # the "file access denied" FATAL on boot: minio ends up pointed at a
  # directory created on the wrong filesystem.
  systemd.services.minio.unitConfig.RequiresMountsFor = [ dataDir ];

  systemd.tmpfiles.rules = [
    "d ${dataDir} 0750 minio minio -"
  ];

  # Plain HTTP via Caddy -- LAN-only, no public DNS for *.home names to get
  # a real ACME cert against, and no need for a self-signed one to encrypt
  # LAN traffic. A self-signed cert is still used on the https:// host below
  # purely to redirect browsers that default to https over to http.
  services.caddy.virtualHosts = {
    "http://${domain}".extraConfig = ''
      reverse_proxy 127.0.0.1:9000
    '';
    "https://${domain}".extraConfig = ''
      tls internal
      redir http://${domain}{uri}
    '';
    "http://ui.${domain}".extraConfig = ''
      reverse_proxy 127.0.0.1:9001
    '';
    "https://ui.${domain}".extraConfig = ''
      tls internal
      redir http://ui.${domain}{uri}
    '';
  };

  networking.hosts."127.0.0.1" = [
    domain
    "ui.${domain}"
  ];
}
