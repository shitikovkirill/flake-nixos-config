{
  # Second physical disk (1 TB HDD, ST1000LM035) — data storage, kept off the
  # system SSD. nixos-generate-config missed it at install time because it
  # wasn't mounted then.
  fileSystems."/srv/data" = {
    device = "/dev/disk/by-uuid/6f613356-04fc-4959-96d6-f623ee9e6c83";
    fsType = "ext4";
    options = [
      "noatime"
      "nofail"
    ];
  };

  # services.dockerHost.home points at this disk (see ./common.nix), so both
  # the daemon and the cert generator must wait for it. `nofail` above keeps
  # a missing HDD from blocking boot — without `requires` here that same
  # `nofail` would instead let docker quietly populate an empty /srv/data
  # directory on the root filesystem and diverge from the real data-root.
  systemd.services.docker = {
    after = [ "srv-data.mount" ];
    requires = [ "srv-data.mount" ];
  };

  systemd.services.docker-tls-certs = {
    after = [ "srv-data.mount" ];
    requires = [ "srv-data.mount" ];
  };
}
