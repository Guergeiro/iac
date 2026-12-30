{
  flake.nixosModules."pear-networking" =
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

      # Enable bluetooth
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
        settings = {
          General = {
            Experimental = true;
          };
        };
      };

      garden.services.proxy = {
        enable = true;
        forceIPv4 = true;
      };
    };
}
