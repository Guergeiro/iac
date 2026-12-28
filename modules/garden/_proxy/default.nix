{ lib, ... }:
{
  options.garden.services.proxy.enable = lib.mkEnableOption "Enable Traefik with Cloudflare Tunnel";
  options.garden.services.proxy.forceIPv4 = lib.mkEnableOption "Force IPv4 for Cloudflare Tunnel";

  imports = [
    ./proxy.nix
    ./cloudflare-tunnel.nix
  ];
}
