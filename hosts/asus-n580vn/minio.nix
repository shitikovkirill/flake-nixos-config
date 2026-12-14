{ config, ... }:
let
  domain = "minio-big.home";
  dataDir = "/srv/data/minio";
in
{
  imports = [ ../../service/minio ];

  # minio is marked insecure in nixpkgs (abandoned upstream, several
  # unpatched CVEs incl. auth-bypass object writes) -- same tradeoff already
  # accepted for minio.home on asus-n56vj and minio-rp.home on rpi4. Reachable
  # only on the LAN through nginx, never exposed to the internet.
  nixpkgs.config.permittedInsecurePackages = [
    "minio-2025-10-15T17-29-55Z"
  ];

  services.minioService = {
    enable = true;
    https = false;
    inherit domain dataDir;
    # Decrypted by the host's own ssh key at activation; the plaintext never
    # reaches /nix/store. Declared in secrets/asus-n580vn/minio.nix.
    rootCredentialsFile = config.sops.secrets.minio_root_credentials.path;
  };

  # /srv/data is mounted with `nofail` (./storage.nix), so nothing would
  # otherwise stop minio.service from starting -- and tmpfiles from creating
  # dataDir -- before the 1 TB HDD is actually mounted, leaving minio pointed
  # at a directory on the root filesystem. This is the same race that
  # produced the boot-time FATAL on rpi4 (hosts/rpi4/minio.nix).
  systemd.services.minio.unitConfig.RequiresMountsFor = [ dataDir ];

  networking.hosts."127.0.0.1" = [
    domain
    "ui.${domain}"
  ];
}
