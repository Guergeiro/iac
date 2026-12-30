{ inputs, ... }:
{
  flake.nixosModules."pear-homeassistant" =
    {
      pkgs,
      config,
      host,
      ...
    }:
    let
      envVars = host.environment or { };

      rootDir = "/root/homeassistant";

      haConfig = pkgs.writeText "configuration.yaml" ''
        # Loads default set of integrations. Do not remove.
        default_config:

        homeassistant:
          auth_providers:
            - type: homeassistant
            - type: trusted_networks
              trusted_networks:
                - 127.0.0.1
                - ::1
                - 192.168.1.0/24 # Host network
                - 172.20.0.0/24 # Docker network ipam_config

          allowlist_external_dirs:
            - "/media" # Integration output files
        frontend:
          themes: !include_dir_merge_named themes

        automation: !include automations.yaml
        scene: !include scenes.yaml
        script: !include scripts.yaml
        input_number: !include input_number.yaml
        template: !include templates.yaml
        counter: !include counter.yaml
        camera: !include cameras.yaml
        sensor: !include sensors.yaml
        notify: !include notifications.yaml
        tts: !include tts.yaml
        wake_on_lan:
        backup:

        alexa:
          smart_home:
            endpoint: !secret amazon_endpoint
            client_id: !secret amazon_client_id
            client_secret: !secret amazon_client_secret

        tuya_smart_ir_ac:
          access_id: !secret tuya_access_id
          access_secret: !secret tuya_access_secret
          country: !secret tuya_country
      '';

    in
    {
      age.secrets."homeassistant-secrets" = {
        file = "${inputs.nix-secrets}/pear/homeassistant/secrets.age";
        path = "/persistent/root/homeassistant/config/secrets.yaml";
        symlink = false;
      };

      garden.borgbackup.jobs."homeassistant" = {
        paths = [ "/root/homeassistant" ];
        startAt = "*-*-* 04:42:00";
      };

      garden.docker.networks."homeassistant".enable = true;

      # We should prune old media files from Home Assistant to avoid filling up the disk
      systemd.services."prune-old-media" = {
        description = "Prune old media files from Home Assistant.";
        serviceConfig = {
          Type = "oneshot";
          ProtectHome = false;
        };
        script = ''
          ${pkgs.findutils}/bin/find ${rootDir}/media -type f -mtime +7 -delete
        '';
      };
      systemd.timers."prune-old-media" = {
        description = "Timer to prune old media files from Home Assistant.";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "*-*-* 04:41:00";
          Unit = "prune-old-media.service";
          Persistent = true;
        };
      };

      preservation.preserveAt."/persistent" = {
        directories = [
          rootDir
        ];
      };

      systemd.tmpfiles.rules = map (file: "f ${rootDir}/config/${file} 0640 root root -") [
        "automations.yaml"
        "scenes.yaml"
        "scripts.yaml"
        "input_number.yaml"
        "templates.yaml"
        "counter.yaml"
        "cameras.yaml"
        "sensors.yaml"
        "notifications.yaml"
        "tts.yaml"
      ];
      systemd.services."upsert-homeassistant-config" = {
        description = "Enforce Home Assistant configuration.yaml from Nix store";
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          ${pkgs.coreutils}/bin/mkdir -p ${rootDir}/config
          ${pkgs.coreutils}/bin/cp -f ${haConfig} ${rootDir}/config/configuration.yaml;
          ${pkgs.coreutils}/bin/chmod 0640 ${rootDir}/config/configuration.yaml;
        '';
        after = [ "systemd-tmpfiles-setup.service" ];
        wantedBy = [ "multi-user.target" ];
      };

      networking.firewall.allowedTCPPorts = [ 8123 ];

      garden.docker.containers."homeassistant" = {
        image = config.docker-images.homeassistant;
        volumes =
          (map (folder: "${rootDir}/${folder}:/${folder}") [
            "config"
            "media"
          ])
          ++ [
            "/run/udev:/run/udev:ro"
            "/run/dbus:/run/dbus:ro"
          ];
        environment = {
          DISABLE_JEMALLOC = "true";
        };
        capabilities = {
          NET_ADMIN = true;
          NET_RAW = true;
        };
        extraOptions = [
          "--network=host"
        ];
        labels = {
          "traefik.enable" = "true";
          "traefik.docker.network" = "proxy-network";
          "traefik.http.services.homeassistant.loadbalancer.server.port" = "8123";

          "traefik.http.routers.homeassistant.entrypoints" = "web";
          "traefik.http.routers.homeassistant.rule" = "Host(`homeassistant.${envVars.BASE_DOMAIN}`)";
        };
        customOptions = {
          startAt = "*-*-* 04:55:00";
          stopAt = "*-*-* 04:40:00";
          dependsOnService = [
            "upsert-homeassistant-config"
          ];
        };
      };
    };
}
