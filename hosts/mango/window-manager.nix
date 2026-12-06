{
  flake.nixosModules."window-manager" = { ... }: {
    services.xserver = {
      enable = true;
      windowManager.qtile = {
        enable = true;
        extraPackages =
          python3Packages: with python3Packages; [
            qtile-extras
          ];
      };
      desktopManager.runXdgAutostartIfNone = true;
      # Configure keymap in X11
      xkb = {
        layout = "us,us(intl)";
        variant = "";
      };
    };

    services.displayManager.ly.enable = true;
    services.gnome.gnome-keyring.enable = true;
    security.pam.services.ly.enableGnomeKeyring = true;
    programs.xwayland.enable = true;
    environment.pathsToLink = [
      "/share/applications"
      "/share/xdg-desktop-portal"
    ];

    systemd.services.display-manager.environment.XDG_CURRENT_DESKTOP = "X-NIXOS-SYSTEMD-AWARE";
  };
}
