{
  inputs,
  hostname,
  config,
  lib,
  ...
}:
let
  inherit (inputs) nix-secrets;
in
lib.mkIf (config.garden.services.proxy.enable) {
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
    environment = lib.optionalAttrs config.garden.services.proxy.forceIPv4 {
      TUNNEL_EDGE_IP_VERSION = "4";
    };
    environmentFiles = [
      config.age.secrets."${hostname}/cloudflare-tunnel.age".path
    ];
    networks = [
      "cloudflare-tunnel"
    ];
  };
}
