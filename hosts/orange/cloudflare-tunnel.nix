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
    let
      imageName = "cloudflare/cloudflared";
      imageVersion = "2026.11.1";
      image = "${imageName}:${imageVersion}";
      imageFile = null;
    in
    {
      age.secrets."${hostname}/cloudflare-tunnel.age".file =
        "${nix-secrets}/${hostname}/cloudflare-tunnel.age";

      garden.docker.networks."cloudflare-tunnel" = {
        enable = true;
        subnet = "172.20.0.0/24";
      };

      virtualisation.oci-containers.containers."cloudflare-tunnel" = {
        image = image;
        imageFile = imageFile;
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
