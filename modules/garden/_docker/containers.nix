{
  lib,
  options,
  config,
  ...
}:
let
  ociContainerSubmodule = options.virtualisation.oci-containers.containers.type.nestedTypes.elemType;

  extendedContainerType = lib.types.submoduleWith {
    modules = (ociContainerSubmodule.getSubModules or [ ]) ++ [
      {
        options.customOptions = {
          startAt = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "systemd OnCalendar schedule to start the container.";
          };
          stopAt = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "systemd OnCalendar schedule to stop the container.";
          };
          dependsOnService = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "List of systemd service names this container depends on.";
          };
        };
      }
    ];
  };
in
{
  options.garden.docker.containers = lib.mkOption {
    type = lib.types.attrsOf extendedContainerType;
    default = { };
    description = "OCI containers extending virtualisation.oci-containers.containers with customOptions.";
  };

  config =
    let
      containers = config.garden.docker.containers;
    in
    {
      virtualisation.oci-containers.containers = lib.mapAttrs (
        _: cfg: removeAttrs cfg [ "customOptions" ]
      ) containers;

      systemd.services = lib.mkMerge [
        (lib.mapAttrs' (name: cfg: {
          name = "docker-${name}";
          value = lib.mkIf (cfg.customOptions.dependsOnService != [ ]) {
            after = map (svc: "${svc}.service") cfg.customOptions.dependsOnService;
            requires = map (svc: "${svc}.service") cfg.customOptions.dependsOnService;
          };
        }) containers)
      ];

      systemd.timers = lib.mkMerge [
        (lib.mapAttrs' (name: cfg: {
          name = "start-docker-${name}";
          value = lib.mkIf (cfg.customOptions.startAt != null) {
            description = "Timer to start ${name} at ${cfg.customOptions.startAt}.";
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnCalendar = cfg.customOptions.startAt;
              Unit = "docker-${name}.service";
              Persistent = true;
            };
          };
        }) containers)

        (lib.mapAttrs' (name: cfg: {
          name = "stop-docker-${name}";
          value = lib.mkIf (cfg.customOptions.stopAt != null) {
            description = "Timer to stop ${name} at ${cfg.customOptions.stopAt}.";
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnCalendar = cfg.customOptions.stopAt;
              Unit = "docker-${name}.service";
              Persistent = true;
            };
          };
        }) containers)
      ];
    };
}
