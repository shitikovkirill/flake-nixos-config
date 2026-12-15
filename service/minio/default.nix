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

  # Object storage: nginx must not second-guess the body size. Applied
  # per-vhost rather than through services.nginx.clientMaxBodySize so the 10m
  # default still protects anything else sharing this nginx. Minio enforces its
  # own limits (5 GiB per PUT) behind it.
  clientMaxBodySize = "client_max_body_size 0;";

  debugHeaders = optionalString cfg.debug ''
    add_header X-Debug-Upstream $upstream_status always;
    add_header X-Debug-Backend $upstream_addr always;
  '';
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

      debug = mkOption {
        default = false;
        type = types.bool;
        description = ''
          Add X-Debug-Upstream and X-Debug-Backend response headers to the
          nginx vhosts, carrying `$upstream_status` and `$upstream_addr` so a
          failing nginx -> minio hop can be read straight off the response.

          Off by default: the headers go to every client and spell out the
          internal upstream address.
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

      # Needed for `proxy_set_header Host $host;` above all else: the console
      # checks the websocket Origin against the request Host (gorilla
      # Upgrader.CheckOrigin), and nginx's default `Host: $proxy_host` makes
      # that 127.0.0.1:9001 while the browser sends
      # Origin: http://ui.${cfg.domain} -- so /ws/objectManager answers 403 and
      # the object browser reconnect-loops. The X-Forwarded-* headers that come
      # with this also give minio the real client IP instead of 127.0.0.1.
      recommendedProxySettings = true;

      virtualHosts = {
        "${cfg.domain}" = {
          enableACME = cfg.https;
          forceSSL = cfg.https;
          extraConfig = clientMaxBodySize;
          locations = {
            "/" = {
              proxyPass = proxy_pass;
              extraConfig = debugHeaders;
            };
          };
        };
        "ui.${cfg.domain}" = {
          enableACME = cfg.https;
          forceSSL = cfg.https;
          # The console's object browser uploads through this vhost, so it
          # needs the same body-size exemption as the S3 API above.
          extraConfig = clientMaxBodySize;
          locations = {
            "/" = {
              proxyPass = proxy_pass_console;
              proxyWebsockets = true;
              extraConfig = debugHeaders;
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
