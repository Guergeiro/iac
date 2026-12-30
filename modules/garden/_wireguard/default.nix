{ lib, ... }:
{
  options.garden.networking.wireguard.wgInterface = lib.mkOption {
    type = lib.types.str;
    default = "wg0";
    description = "Wireguard interface name.";
  };
  options.garden.networking.wireguard.wgPort = lib.mkOption {
    type = lib.types.int;
    default = 51820;
    description = "Wireguard UDP port.";
  };
  options.garden.networking.wireguard.wireguardIpv4 = {
    address = lib.mkOption {
      type = lib.types.str;
      default = "10.100.0.0";
      description = "IPv4 address for the WireGuard server.";
    };
    prefixLength = lib.mkOption {
      type = lib.types.int;
      default = 24;
      description = "Prefix length for the WireGuard IPv4 address.";
    };
  };
  options.garden.networking.wireguard.wireguardIpv6 = {
    address = lib.mkOption {
      type = lib.types.str;
      default = "fdba:af61:93e3::0";
      description = "IPv6 address for the WireGuard server.";
    };
    prefixLength = lib.mkOption {
      type = lib.types.int;
      default = 64;
      description = "Prefix length for the WireGuard IPv6 address.";
    };
  };

  imports = [
    ./server.nix
    ./client.nix
  ];
}
