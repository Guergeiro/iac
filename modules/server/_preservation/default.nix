{ ... }:
let
  keys = [
    "ed25519"
    "rsa"
    "ecdsa"
  ];
in
{
  preservation = {
    enable = true;

    preserveAt."/persistent" = {
      directories = [
        "/etc/nixos"
        {
          directory = "/var/lib/nixos";
          inInitrd = true;
        }
        {
          directory = "/var/lib/docker";
          configureParent = true;
        }
      ];

      files = [
        {
          file = "/etc/machine-id";
          inInitrd = true;
        }
      ]
      ++ map (key: {
        file = "/etc/ssh/ssh_host_${key}_key.pub";
        how = "symlink";
        configureParent = true;
      }) keys;

      # Preserve user files
      # users.root = {
      #   directories = [
      #     ".ssh"
      #   ];

      #   files = [

      #   ];
      # };
    };
  };

  # systemd-machine-id-commit.service would fail, but it is not relevant
  # in this specific setup for a persistent machine-id so we disable it
  #
  # see the firstboot example below for an alternative approach
  systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];
}
