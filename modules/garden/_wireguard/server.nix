{
  inputs,
  pkgs,
  lib,
  hostname,
  config,
  ...
}:
let
  inherit (inputs) nix-secrets;
  peerIds = import ./peers.nix;
in
{
  options.garden.networking.wireguard.server.enable = lib.mkEnableOption "Enable WireGuard server";
  options.garden.networking.wireguard.server.networkInterface = lib.mkOption {
    type = lib.types.str;
    description = "Network interface for the WireGuard server.";
  };

  config =
    let
      cfg = config.garden.networking.wireguard;
      serverCfg = config.garden.networking.wireguard.server;

      allowedPeers = builtins.attrNames peerIds;

      ipv4Base = lib.concatStringsSep "." (lib.take 3 (lib.splitString "." cfg.wireguardIpv4.address));
      ipv6Base = lib.concatStringsSep ":" (lib.take 3 (lib.splitString ":" cfg.wireguardIpv6.address));
    in
    lib.mkIf (serverCfg.enable) {
      age.secrets = lib.genAttrs [ "wg_key" ] (name: {
        file = "${nix-secrets}/${hostname}/${name}.age";
      });

      networking.interfaces.${serverCfg.networkInterface}.ipv6.addresses = [
        {
          address = "2a01:4f9:c012:5531::1";
          prefixLength = 64;
        }
      ];

      networking.defaultGateway6 = {
        address = "fe80::1";
        interface = serverCfg.networkInterface;
      };

      # enable NAT
      networking.nat.enable = true;
      networking.nat.enableIPv6 = true;
      networking.nat.externalInterface = serverCfg.networkInterface;
      networking.nat.internalInterfaces = [ cfg.wgInterface ];
      networking.firewall = {
        allowedUDPPorts = [ cfg.wgPort ];
      };

      networking.wg-quick.interfaces.${cfg.wgInterface} = {
        address = [
          "${ipv4Base}.1/${toString cfg.wireguardIpv4.prefixLength}"
          "${ipv6Base}::1/${toString cfg.wireguardIpv6.prefixLength}"
        ];

        listenPort = cfg.wgPort;

        postUp = ''
          ${pkgs.iptables}/bin/iptables -A FORWARD -i ${cfg.wgInterface} -j ACCEPT
          ${pkgs.iptables}/bin/iptables -t nat -A POSTROUTING -s ${ipv4Base}.0/${toString cfg.wireguardIpv4.prefixLength} -o ${serverCfg.networkInterface} -j MASQUERADE
          ${pkgs.iptables}/bin/ip6tables -A FORWARD -i ${cfg.wgInterface} -j ACCEPT
          ${pkgs.iptables}/bin/ip6tables -t nat -A POSTROUTING -s ${ipv6Base}::/${toString cfg.wireguardIpv6.prefixLength} -o ${serverCfg.networkInterface} -j MASQUERADE
        '';
        # Undo the above
        postDown = ''
          ${pkgs.iptables}/bin/iptables -D FORWARD -i ${cfg.wgInterface} -j ACCEPT
          ${pkgs.iptables}/bin/iptables -t nat -D POSTROUTING -s ${ipv4Base}.0/${toString cfg.wireguardIpv4.prefixLength} -o ${serverCfg.networkInterface} -j MASQUERADE
          ${pkgs.iptables}/bin/ip6tables -D FORWARD -i ${cfg.wgInterface} -j ACCEPT
          ${pkgs.iptables}/bin/ip6tables -t nat -D POSTROUTING -s ${ipv6Base}::/${toString cfg.wireguardIpv6.prefixLength} -o ${serverCfg.networkInterface} -j MASQUERADE
        '';

        privateKeyFile = config.age.secrets.wg_key.path;

        peers = map (peer: {
          publicKey = builtins.readFile "${nix-secrets}/${peer}/wg_key.pub";
          allowedIPs = [
            "${ipv4Base}.${toString peerIds.${peer}}/32"
            "${ipv6Base}::${toString peerIds.${peer}}/128"
          ];
        }) allowedPeers;
      };
    };
}
