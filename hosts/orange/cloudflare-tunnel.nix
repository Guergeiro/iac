{ inputs, ... }:
let
  inherit (inputs) nix-secrets;
in
{
  flake.nixosModules."orange-cloudflare-tunnel" =
    {
      config,
      hostname,
      ...
    }:
    {
      age.secrets."${hostname}/cloudflare-tunnel.age".file =
        "${nix-secrets}/${hostname}/cloudflare-tunnel.age";

      garden.docker.networks."cloudflare-tunnel" = {
        enable = true;
        subnet = "172.20.0.0/24";
      };

      virtualisation.oci-containers.containers."cloudflare-tunnel" = {
        image = config.docker-images.cloudflared;
        cmd = [
          "tunnel"
          "--no-autoupdate"
          "run"
        ];
        environmentFiles = [
          config.age.secrets."orange/cloudflare-tunnel.age".path
        ];
        networks = [
          "cloudflare-tunnel"
        ];
        extraOptions = [
          "--add-host=host.docker.internal:host-gateway"
        ];
      };
    };
}
