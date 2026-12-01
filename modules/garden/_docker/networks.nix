{
  lib,
  config,
  pkgs,
  ...
}:
let
  networks = config.garden.docker.networks;
in
{
  options.garden.docker.networks = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          enable = lib.mkEnableOption "this Docker network";
          subnet = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Subnet for the Docker network (e.g., 172.20.0.0/24).";
          };
        };
      }
    );
    default = { };
    description = "Garden Docker networks.";
  };

  config = {
    systemd.targets =
      lib.mapAttrs
        (name: _: {
          unitConfig = {
            Description = "Root target for ${name} network.";
          };
          wantedBy = [ "multi-user.target" ];
        })
        (
          lib.mapAttrs' (name: cfg: {
            name = "docker-network-${name}-root";
            value = cfg;
          }) networks
        );

    systemd.services = lib.mapAttrs' (
      name: cfg:
      let
        createCmd = lib.concatStringsSep " " (
          [
            "${pkgs.docker}/bin/docker network create"
          ]
          ++ lib.optionals (cfg.subnet != null) [
            "--subnet"
            cfg.subnet
          ]
          ++ [ name ]
        );
      in
      {
        name = "docker-network-${name}";
        value = lib.mkIf cfg.enable {
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStop = "${pkgs.docker}/bin/docker network rm -f ${name}";
          };
          script = ''
            ${pkgs.docker}/bin/docker network inspect ${name} || \
            ${createCmd}
          '';
          after = [
            "docker.service"
            "docker.socket"
          ];
          requires = [
            "docker.service"
          ];
          partOf = [ "docker-network-${name}-root.target" ];
          wantedBy = [ "docker-network-${name}-root.target" ];
        };
      }
    ) networks;
  };
}
