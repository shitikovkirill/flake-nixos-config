# Baseline sshd policy for every headless/-server host variant: password
# login allowed for regular users, but root only via key (never password).
# mkDefault so a host can still override either setting from its own config.
{ lib, ... }:

{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = lib.mkDefault true;
      PermitRootLogin = lib.mkDefault "prohibit-password";
    };
  };
}
