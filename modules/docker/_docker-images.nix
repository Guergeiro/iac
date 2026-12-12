{ lib, ... }:
{
  config.docker-images = {
    homeassistant = "homeassistant/home-assistant:2026.11.1";
    cloudflared = "cloudflare/cloudflared:2026.11.1";
  };
  options.docker-images = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    description = "Pinned Docker/OCI image references.";
  };
}
