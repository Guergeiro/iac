{
  flake.nixosModules."orange-networking" =
    {
      host,
      ...
    }:
    let
      envVars = host.environment or { };
    in
    {
      garden.networking.wireguard.client = {
        enable = true;
        serverHostname = envVars.TANGERINE_DOMAIN;
      };

      garden.services.proxy.enable = true;
    };
}
