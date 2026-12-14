{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.services.minioService;

  proxy_pass = "http://127.0.0.1${config.services.minio.listenAddress}";
  proxy_pass_console = "http://127.0.0.1${config.services.minio.consoleAddress}";

  scheme = if cfg.https then "https" else "http";
in
{

  options = {
    services.minioService = {
      enable = mkOption {
        default = false;
        type = types.bool;
        description = ''
          Enable minio service.
        '';
      };

      https = mkOption {
        default = false;
        type = types.bool;
        description = ''
          Enable https.
        '';
      };

      domain = mkOption {
        type = types.str;
        description = ''
          Service domain.
        '';
      };

      dataDir = mkOption {
        type = types.str;
        default = "/var/lib/minio/data";
        example = "/mnt/storage/minio/data";
        description = "Directory for MinIO object storage data.";
      };

      rootCredentialsFile = mkOption {
        type = types.nullOr types.path;
        default = null;
        example = "/run/secrets/minio_root_credentials";
        description = ''
          EnvironmentFile holding MINIO_ROOT_USER and MINIO_ROOT_PASSWORD,
          kept outside the world-readable nix store — e.g. a sops-nix secret
          under /run/secrets.

          Left null, MinIO falls back to its built-in minioadmin:minioadmin
          credentials, which is only acceptable for a LAN-only instance
          nobody else can reach.
        '';
      };
    };
  };

  config = mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = [
      80 # HTTP
      443 # HTTPs
    ];

    services.nginx = {
      enable = true;
      recommendedGzipSettings = true;

      virtualHosts = {
        "${cfg.domain}" = {
          enableACME = cfg.https;
          forceSSL = cfg.https;
          locations = {
            "/" = {
              proxyPass = proxy_pass;
            };
          };
        };
        "ui.${cfg.domain}" = {
          enableACME = cfg.https;
          forceSSL = cfg.https;
          locations = {
            "/" = {
              proxyPass = proxy_pass_console;
              proxyWebsockets = true;
              extraConfig = ''
                add_header X-Debug-Upstream $upstream_status always;
                add_header X-Debug-Backend $upstream_addr always;
              '';
            };
          };
        };
      };
    };

    services.minio = {
      enable = true;
      rootCredentialsFile = cfg.rootCredentialsFile;
      dataDir = [ cfg.dataDir ];
    };

    # Set as a plain unit environment rather than folded into
    # rootCredentialsFile: that option is passed to systemd as
    # EnvironmentFile=, so a real credentials file would otherwise have to
    # carry this unrelated setting too.
    systemd.services.minio.environment.MINIO_BROWSER_REDIRECT_URL = "${scheme}://ui.${cfg.domain}/";

    environment.systemPackages = [ pkgs.minio-client ];

    # Create minio data directory
    systemd.tmpfiles.rules = [
      "d ${cfg.dataDir} 0755 minio minio -"
    ];

    systemd.services.minio.serviceConfig.ProtectHome = lib.mkIf (lib.hasPrefix "/home/" cfg.dataDir) (
      lib.mkForce false
    );
  };
}
