# Registers this machine with an ECS cluster as an ECS Anywhere (EXTERNAL)
# container instance, using NixOS's native `services.amazon-ssm-agent` and
# `services.ecs-agent` modules instead of AWS's install script — that script
# only knows how to install .deb/.rpm packages and manage them with
# systemctl/sysvinit directly, which doesn't work on NixOS.
#
# This module only wires up the two agents and their required environment;
# the one-time SSM hybrid activation still has to be run by hand after the
# first `nixos-rebuild switch`. See docs/pages/server/ecs-anywhere.md for the
# full runbook (creating the activation, registering, IAM, verification).
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.ecsAnywhere;

  # Task IAM roles work by the agent serving credentials on
  # 127.0.0.1:51679 while the container fetches them from the link-local
  # 169.254.170.2:80. Redirecting one to the other is normally ecs-init's
  # job, and nixpkgs' ecs-agent module is the bare agent without it, so the
  # rules have to be installed here. `-C` before `-A` keeps agent restarts
  # from stacking duplicates.
  credentialsProxyRules = pkgs.writeShellScript "ecs-credentials-proxy-rules" ''
    set -eu
    add() {
      ${pkgs.iptables}/bin/iptables -t nat -C "$@" 2>/dev/null \
        || ${pkgs.iptables}/bin/iptables -t nat -A "$@"
    }
    add PREROUTING -p tcp -d 169.254.170.2 --dport 80 -j DNAT --to-destination 127.0.0.1:51679
    add OUTPUT -p tcp -d 169.254.170.2 --dport 80 -j REDIRECT --to-ports 51679
  '';
in
{
  options.services.ecsAnywhere = {
    enable = lib.mkEnableOption "registering this machine as an ECS Anywhere (EXTERNAL) container instance";

    cluster = lib.mkOption {
      type = lib.types.str;
      description = "Name of the ECS cluster this instance registers with (ECS_CLUSTER).";
    };

    region = lib.mkOption {
      type = lib.types.str;
      description = "AWS region of the ECS cluster and the SSM activation (AWS_DEFAULT_REGION).";
    };
  };

  config = lib.mkIf cfg.enable {
    services.amazon-ssm-agent.enable = true;

    services.ecs-agent = {
      enable = true;
      extra-environment = {
        ECS_CLUSTER = cfg.cluster;
        ECS_EXTERNAL = "true";
        AWS_DEFAULT_REGION = cfg.region;
        # NixOS updates packages by rebuilding the system, not via the
        # agent's own self-update mechanism.
        ECS_UPDATES_ENABLED = "false";
        # Mutable, non-store directory so the agent's container-instance
        # state survives reboots/rebuilds instead of re-registering as a
        # new instance every time.
        ECS_DATADIR = "/var/lib/ecs/data";
        # The agent only advertises the logging drivers listed here, and ECS
        # refuses to place a task whose log driver the instance doesn't
        # advertise. The default is ["json-file","none"], which excludes
        # awslogs — the driver essentially every task definition uses.
        ECS_AVAILABLE_LOGGING_DRIVERS = ''["json-file","awslogs","none"]'';
        # Separate flag, and separate attribute
        # (ecs.capability.execution-role-awslogs): lets a container send its
        # awslogs output using the task's execution role rather than the
        # instance's own credentials. Enabling the driver above is not
        # enough — a task definition with an executionRoleArn and awslogs
        # needs both. ecs-init turns this on for ECS-optimized AMIs.
        ECS_ENABLE_AWSLOGS_EXECUTIONROLE_OVERRIDE = "true";
        # Task IAM roles. Without these the instance doesn't advertise
        # com.amazonaws.ecs.capability.task-iam-role{,-network-host} and any
        # task definition with a taskRoleArn is rejected at placement.
        # -NETWORK_HOST is the `network_mode = host` counterpart.
        ECS_ENABLE_TASK_IAM_ROLE = "true";
        ECS_ENABLE_TASK_IAM_ROLE_NETWORK_HOST = "true";
        # On a hybrid-registered instance, amazon-ssm-agent refreshes
        # temporary credentials into ~/.aws/credentials (default profile)
        # for local processes to pick up — that's how ecs-agent gets ECS
        # Anywhere credentials. Both services run as root with no `User=`,
        # so systemd never sets $HOME for them; without it, the Go AWS SDK
        # (os.UserHomeDir()) can't find that file at all.
        HOME = "/root";
      };
    };

    systemd.services.amazon-ssm-agent.environment.HOME = "/root";

    # $HOME above only gets the agent its *first* set of credentials. Only one
    # provider in the EXTERNAL chain (envCreds -> rotatingSharedCreds ->
    # sharedCreds -> ec2rolecreds) ever re-reads the file as SSM rotates it,
    # and its path is hardcoded to /rotatingcreds/credentials — in AWS's own
    # setup that's ecs-init bind-mounting /root/.aws into the agent's
    # container. Running the agent natively there is nothing to create it, the
    # rotating provider fails, and the chain falls through to `sharedCreds`,
    # whose credentials report CanExpire=false and so are cached for the
    # lifetime of the process. The agent then registers fine and dies ~an hour
    # later with ExpiredTokenException on every call, while systemd still
    # reports it active. Symlink, not a bind mount: SSM replaces the file by
    # rename(2), which a mount of the old inode would not survive.
    systemd.tmpfiles.rules = [
      "d /rotatingcreds 0700 root root -"
      "L+ /rotatingcreds/credentials - - - - /root/.aws/credentials"
    ];

    # ecs-agent needs amazon-ssm-agent to have already written the shared
    # credentials file it reads on startup, so it has to come up after SSM
    # is running, not just after the network. Docker likewise: the upstream
    # module turns `virtualisation.docker.enable` on but only orders itself
    # after network.target, so on a cold boot the agent can start before the
    # daemon it needs is listening.
    systemd.services.ecs-agent = {
      after = [
        "amazon-ssm-agent.service"
        "docker.service"
      ];
      wants = [
        "amazon-ssm-agent.service"
        "docker.service"
      ];
      serviceConfig = {
        ExecStartPre = credentialsProxyRules;
        # The upstream module leaves Restart at the default `no`, so anything
        # that kills the agent — docker not up yet, no credentials file yet,
        # a crash — takes ECS Anywhere down on this host until someone
        # notices and restarts it by hand.
        Restart = "always";
        # Longer than systemd's 10s default start-limit interval, so a
        # genuinely broken agent backs off instead of tripping the rate
        # limiter and giving up for good.
        RestartSec = "10s";
      };
    };

    # Makes a DNAT to a loopback address routable for packets arriving from
    # the docker bridge; without it the PREROUTING rule above silently drops
    # bridge-mode tasks' credential requests. (host-mode tasks take the
    # OUTPUT path and don't need it.)
    boot.kernel.sysctl."net.ipv4.conf.all.route_localnet" = 1;

    # Needed on the host PATH for the one-time
    # `amazon-ssm-agent -register ...` activation step.
    environment.systemPackages = [ pkgs.amazon-ssm-agent ];
  };
}
