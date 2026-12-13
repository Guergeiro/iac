{ lib, ... }:
{
  config.docker-images = {
    homeassistant = "homeassistant/home-assistant:2026.12.2";
    cloudflared = "cloudflare/cloudflared:2026.12.0";
    postgres = "bitnamilegacy/postgresql:15.10.0";
    traefik = "traefik:v3.8.2";
  };
  options.docker-images = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    description = "Pinned Docker/OCI image references.";
  };
}
