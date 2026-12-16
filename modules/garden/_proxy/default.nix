{ lib, ... }:
{
  options.garden.services.proxy.enable = lib.mkEnableOption "Enable Traefik with Cloudflare Tunnel";

  imports = [
    ./proxy.nix
    ./cloudflare-tunnel.nix
  ];
}
