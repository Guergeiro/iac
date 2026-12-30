{
  flake.nixosModules."tangerine-networking" =
    {
      ...
    }:
    {
      garden.networking.wireguard.server = {
        enable = true;
        networkInterface = "enp1s0";
      };
    };
}
