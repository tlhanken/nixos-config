{ lib, config, ... }:
{
  age.identityPaths = ["/etc/ssh/ssh_host_ed25519_key"];
  # Secrets
  age.secrets = {
    # nix_store_signing_key.file = ./encrypted/nix_store_signing_key.age;
    github-token = {
      file = ./secret_files/encrypted/github-token.age;
      mode = "0440";
      group = "users";
    };
    tailscale_key.file = ./secret_files/encrypted/tailscale_key.age;
    ai-api-keys = {
      file = ./secret_files/encrypted/ai-api-keys.age;
      mode = "0440";
      group = "users";
    };
  } // (lib.optionalAttrs (builtins.pathExists ./secret_files/encrypted/gods-eye-view-secrets.age) {
    gods-eye-view-secrets = {
      file = ./secret_files/encrypted/gods-eye-view-secrets.age;
      mode = "0440";
      group = "users";
    };
  }) // (lib.optionalAttrs (config.services.nextcloud.enable && builtins.pathExists ./secret_files/encrypted/nextcloud-admin-pass.age) {
    nextcloud-admin-pass = {
      file = ./secret_files/encrypted/nextcloud-admin-pass.age;
      owner = "nextcloud";
      group = "nextcloud";
      mode = "0400";
    };
  }) // (lib.optionalAttrs (config.services.code-server.enable && builtins.pathExists ./secret_files/encrypted/code-server-env.age) {
    code-server-env = {
      file = ./secret_files/encrypted/code-server-env.age;
      owner = "tlhanken";
      group = "users";
      mode = "0400";
    };
  });
}