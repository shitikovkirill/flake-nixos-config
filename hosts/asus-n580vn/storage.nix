{
  # Second physical disk (1 TB HDD, ST1000LM035) — data storage, kept off the
  # system SSD. nixos-generate-config missed it at install time because it
  # wasn't mounted then.
  fileSystems."/srv/data" = {
    device = "/dev/disk/by-uuid/6f613356-04fc-4959-96d6-f623ee9e6c83";
    fsType = "ext4";
    options = [ "noatime" "nofail" ];
  };
}
