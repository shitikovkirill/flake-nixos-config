# Baseline sshd policy for every headless/-server host variant: password
# login allowed for regular users, but root only via key (never password).
{ ... }:

{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = true;
      PermitRootLogin = "prohibit-password";
    };
  };
}
