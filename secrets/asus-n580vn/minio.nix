{
  # Whole-file secret: for `format = "dotenv"` sops-nix ignores `key` and
  # makes the entire decrypted file the secret, so /run/secrets/
  # minio_root_credentials comes out as a ready EnvironmentFile holding
  # MINIO_ROOT_USER and MINIO_ROOT_PASSWORD -- exactly what
  # services.minio.rootCredentialsFile expects. Same shape as
  # secrets/rpi4/minio.nix.
  sops.secrets.minio_root_credentials = {
    sopsFile = ./minio.env;
    format = "dotenv";
    owner = "minio";
    group = "minio";
    mode = "0400";
  };
}
