{ inputs, ... }:
{
  flake.nixosModules."tangerine-mazaltur" =
    {
      config,
      lib,
      ...
    }:
    let
      versions = [
        "latest"
        "nightly"
      ];
    in
    {
      age.secrets."gh_read_packages".file = "${inputs.nix-secrets}/tangerine/gh_read_packages.age";

      virtualisation.oci-containers.containers = lib.mkMerge [
        (lib.genAttrs' versions (version: {
          name = "mazaltur-${version}";
          value = {
            image = "ghcr.io/guergeiro/mazaltur-com:${version}";
            login = {
              username = "guergeiro";
              passwordFile = config.age.secrets."gh_read_packages".path;
              registry = "ghcr.io";
            };
            networks = [
              "cloudflare-tunnel"
            ];
          };
        }))
      ];
    };
}
