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
          description = "Docker network ${name}";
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
          wantedBy = [ "multi-user.target" ];
        };
      }
    ) networks;
  };
}
