{
  sops.secrets.minio_root_credentials = {
    sopsFile = ./minio.env;
    format = "dotenv";
    owner = "minio";
    group = "minio";
    mode = "0400";
  };
}
