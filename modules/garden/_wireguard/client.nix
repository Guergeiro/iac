{
  inputs,
  lib,
  hostname,
  config,
  ...
}:
let
  inherit (inputs) nix-secrets;
  peerIds = import ./peers.nix;
  peerId = peerIds.${hostname} or null;
in
{
  options.garden.networking.wireguard.client.enable = lib.mkEnableOption "Enable WireGuard client";
  options.garden.networking.wireguard.client.serverHostname = lib.mkOption {
    type = lib.types.str;
    description = "Hostname of the WireGuard server to connect to.";
  };

  config =
    let
      cfg = config.garden.networking.wireguard;
      clientCfg = config.garden.networking.wireguard.client;

      ipv4Base = lib.concatStringsSep "." (lib.take 3 (lib.splitString "." cfg.wireguardIpv4.address));
      ipv6Base = lib.concatStringsSep ":" (lib.take 3 (lib.splitString ":" cfg.wireguardIpv6.address));
    in
    lib.mkIf (clientCfg.enable && peerId != null) {
      age.secrets = lib.genAttrs [ "wg_key" ] (name: {
        file = "${nix-secrets}/${hostname}/${name}.age";
      });

      networking.wg-quick.interfaces.${cfg.wgInterface} = {
        address = [
          "${ipv4Base}.${toString peerId}/${toString cfg.wireguardIpv4.prefixLength}"
          "${ipv6Base}::${toString peerId}/${toString cfg.wireguardIpv6.prefixLength}"
        ];
        privateKeyFile = config.age.secrets.wg_key.path;

        peers = [
          {
            publicKey = builtins.readFile "${nix-secrets}/tangerine/wg_key.pub";
            endpoint = "${clientCfg.serverHostname}:${toString cfg.wgPort}";
            persistentKeepalive = 25;
            allowedIPs = [
              "${ipv4Base}.0/${toString cfg.wireguardIpv4.prefixLength}"
              "${ipv6Base}::/${toString cfg.wireguardIpv6.prefixLength}"
              # Uncomment the following lines to route all traffic through the VPN
              # "0.0.0.0/0"
              # "::/0"
            ];
          }
        ];
      };
    };
}
