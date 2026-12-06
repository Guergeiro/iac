{
  flake.nixosModules."displaylink" = { pkgs, config, ... }: {
    environment.systemPackages = with pkgs; [
      displaylink
    ];

    services.xserver.videoDrivers = [
      "displaylink"
      "modesetting"
    ];
    boot = {
      extraModulePackages = [ config.boot.kernelPackages.evdi ];
      # List of modules that are always loaded by the initrd.
      initrd.kernelModules = [
        "evdi"
      ];
    };
  };
}
