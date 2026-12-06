{ inputs, ... }:
let
  inherit (inputs) nix-secrets self;
in
{
  flake.nixosModules."tangerine-mazaltur" =
    {
      config,
      lib,
      hostname,
      ...
    }:
    let
      versions = [
        "latest"
        "nightly"
      ];
    in
    {
      imports = [
        self.nixosModules.garden
      ];

      garden.docker.networks."cloudflare-tunnel".enable = true;

      age.secrets."gh_read_packages".file = "${inputs.nix-secrets}/tangerine/gh_read_packages.age";
      # age.secrets."${hostname}/cloudflare-tunnel.age".file =
      #   "${nix-secrets}/${hostname}/cloudflare-tunnel.age";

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
        # {
        #   cloudflare-tunnel = {
        #     image = "cloudflare/cloudflared:2026.11.1";
        #     cmd = [
        #       "tunnel"
        #       "--no-autoupdate"
        #       "run"
        #     ];
        #     environmentFiles = [
        #       config.age.secrets."orange/cloudflare-tunnel.age".path
        #     ];
        #     networks = [
        #       "cloudflare-tunnel"
        #     ];
        #     extraOptions = [
        #       "--add-host=host.docker.internal:host-gateway"
        #     ];
        #   };
        # }
      ];
    };
}
