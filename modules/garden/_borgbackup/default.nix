{
  inputs,
  lib,
  pkgs,
  config,
  host,
  ...
}:
let
  sshCommand = "${pkgs.openssh}/bin/ssh -i ${config.age.secrets.ssh_host_ed25519_key.path} -o 'StrictHostKeyChecking=no'";
  inherit (host) backups;
in
{
  options.garden.borgbackup.jobs = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule (
        { name, ... }:
        {
          options = {
            backupDir = lib.mkOption {
              type = lib.types.str;
              default = "/home/backups/${config.networking.hostName}/${name}";
              description = "Directory on the remote storagebox to store backups.";
            };
            paths = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              description = ''
                Path(s) to back up.
              '';
              example = [ "/home/user" ];
            };
            startAt = lib.mkOption {
              type = with lib.types; either str (listOf str);
              default = "*-*-* 04:40:00";
              description = ''
                When or how often the backup should run.
                Must be in the format described in
                {manpage}`systemd.time(7)`.
                If you do not want the backup to start
                automatically, use `[ ]`.
              '';
            };
            preHook = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
              description = "List of commands to run before the backup job.";
            };
          };
        }
      )
    );
    default = { };
    description = "BorgBackup jobs with default options.";
  };

  config.age.secrets."backups_passphrase".file = "${inputs.nix-secrets}/backups_passphrase.age";

  config.services.borgbackup.jobs = lib.mapAttrs' (name: cfg: {
    name = name;
    value = {
      prune.keep = {
        # Keeps gfs 7 daily, 4 weekly, 3 monthly
        daily = 7;
        weekly = 4;
        monthly = 3;
      };
      extraArgs = [
        "--remote-path=borg-1.4"
      ];
      extraCreateArgs = [
        "--stats"
      ];
      inhibitsSleep = true;
      encryption = {
        mode = "repokey";
        passCommand = "${pkgs.coreutils}/bin/cat ${config.age.secrets.backups_passphrase.path}";
      };
      environment = {
        BORG_RSH = "${sshCommand}";
      };
      paths = cfg.paths;
      doInit = true;
      startAt = cfg.startAt;
      persistentTimer = true;
      preHook = lib.concatStringsSep "\n" (
        [
          ''
            ${sshCommand} -p23 ${backups.storagebox} "mkdir -p ${cfg.backupDir}"
          ''
        ]
        ++ cfg.preHook
      );
      repo = "ssh://${backups.storagebox}:23${cfg.backupDir}";
    };
  }) config.garden.borgbackup.jobs;
}
