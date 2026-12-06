{ inputs, self, ... }:
let

  inherit (inputs)
    agenix
    ;
  nameservers = [
    "1.1.1.1"
    "1.0.0.1"
    "2606:4700:4700::1111"
    "2606:4700:4700::1001"
  ];

in
{
  flake.nixosModules."mango-configuration" =
    {
      pkgs,
      config,
      hostname,
      host,
      ...
    }:
    let
      inherit (host) username;
    in
    {
      imports = [
        agenix.nixosModules.default

        self.nixosModules."${hostname}-hardware-configuration"
        self.nixosModules."${hostname}-networking"
        self.nixosModules.window-manager
        self.nixosModules.displaylink
        self.nixosModules.waydroid
        self.nixosModules.workstation
        self.nixosModules.docker
      ];

      age.identityPaths = [
        "${config.users.users.${username}.home}/Documents/guergeiro/iac/nix-secrets/root"
        "${config.users.users.${username}.home}/.ssh/id_ed25519"
      ];

      # Bootloader.
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      networking.hostName = hostname; # Define your hostname.
      # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

      # Configure network proxy if necessary
      # networking.proxy.default = "http://user:password@proxy:port/";
      # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

      networking.resolvconf.dnsExtensionMechanism = false;
      networking.nameservers = nameservers;

      # Enable networking
      networking.networkmanager = {
        enable = true;
        ethernet.macAddress = "permanent";
        wifi.macAddress = "random";
        insertNameservers = nameservers;
      };
      programs.nm-applet.enable = true;
      services.wg-netmanager.enable = true;

      # Enable bluetooth
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
        settings = {
          General = {
            Experimental = true;
          };
        };
      };
      services.blueman.enable = true;

      # Set your time zone.
      time.timeZone = "Europe/Lisbon";

      # Select internationalisation properties.
      i18n.defaultLocale = "en_GB.UTF-8";

      i18n.extraLocaleSettings = {
        LC_ADDRESS = "pt_PT.UTF-8";
        LC_IDENTIFICATION = "pt_PT.UTF-8";
        LC_MEASUREMENT = "pt_PT.UTF-8";
        LC_MONETARY = "pt_PT.UTF-8";
        LC_NAME = "pt_PT.UTF-8";
        LC_NUMERIC = "pt_PT.UTF-8";
        LC_PAPER = "pt_PT.UTF-8";
        LC_TELEPHONE = "pt_PT.UTF-8";
        LC_TIME = "pt_PT.UTF-8";
      };

      services.keyd = {
        enable = true;
        keyboards = {
          default = {
            ids = [ "*" ];
            settings = {
              main = {
                capslock = "timeout(esc, 500, capslock)";

                # It's easier to make Linux behave like macOS
                leftcontrol = "leftalt";
                leftalt = "leftcontrol";
              };

              # Follow macOS style for ç key
              meta = {
                c = "G-,";
              };
            };
          };
        };
      };

      services.pulseaudio.enable = true;

      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="intel_backlight", RUN+="${pkgs.coreutils}/bin/chgrp video /sys/class/backlight/%k/brightness"
        ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="intel_backlight", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys/class/backlight/%k/brightness"
      '';

      services.upower.enable = true;

      services.pipewire = {
        enable = false;
        #  pulse.enable = true;
      };

      services.libinput = {
        enable = true;
        touchpad.naturalScrolling = true;
      };

      services.tlp = {
        enable = true;
        settings = {
          START_CHARGE_THRESH_BAT0 = 40;
          STOP_CHARGE_THRESH_BAT0 = 60;
        };
      };

      programs.dconf.enable = true;

      # Thunar config
      programs.xfconf.enable = true;
      programs.thunar = {
        enable = true;
        plugins = with pkgs; [
          thunar-archive-plugin
          thunar-volman
          thunar-media-tags-plugin
        ];
      };
      services.tumbler.enable = true; # Thumbnail support for images
      # enable usb automount
      services.udisks2.enable = true;
      services.gvfs.enable = true;

      # Define a user account. Don't forget to set a password with ‘passwd’.
      users.users.${username} = {
        isNormalUser = true;
        description = "Breno Salles";
        extraGroups = [
          "networkmanager"
          "wheel"
          "video"
        ];
      };

      # List packages installed in system profile. To search, run:
      # $ nix search wget
      environment.systemPackages = with pkgs; [
        acpi
        brightnessctl

        reaction
      ];

      # Enable the PC/SC smart card daemon.
      services.pcscd.enable = true;

      # Obs stuff
      boot.extraModulePackages = with config.boot.kernelPackages; [
        v4l2loopback
      ];
      boot.extraModprobeConfig = ''
        options v4l2loopback devices=1 video_nr=1 card_label="OBS Cam" exclusive_caps=1
      '';
      security.polkit.enable = true;

      # Some programs need SUID wrappers, can be configured further or are
      # started in user sessions.
      # programs.mtr.enable = true;
      # programs.gnupg.agent = {
      #   enable = true;
      #   enableSSHSupport = true;
      # };

      # List services that you want to enable:

      # Enable the OpenSSH daemon.
      # services.openssh.enable = true;

      # Open ports in the firewall.
      # networking.firewall.allowedTCPPorts = [ ... ];
      # networking.firewall.allowedUDPPorts = [
      #   51820 # WireGuard
      # ];
      # Or disable the firewall altogether.
      # networking.firewall.enable = false;
      networking.firewall = {
        # if packets are still dropped, they will show up in dmesg
        logReversePathDrops = true;
        # wireguard trips rpfilter up
        extraCommands = ''
          ip46tables -t mangle -I nixos-fw-rpfilter -p udp -m udp --sport 51820 -j RETURN
          ip46tables -t mangle -I nixos-fw-rpfilter -p udp -m udp --dport 51820 -j RETURN
        '';
        extraStopCommands = ''
          ip46tables -t mangle -D nixos-fw-rpfilter -p udp -m udp --sport 51820 -j RETURN || true
          ip46tables -t mangle -D nixos-fw-rpfilter -p udp -m udp --dport 51820 -j RETURN || true
        '';
      };

      # This value determines the NixOS release from which the default
      # settings for stateful data, like file locations and database versions
      # on your system were taken. It‘s perfectly fine and recommended to leave
      # this value at the release version of the first install of this system.
      # Before changing this value read the documentation for this option
      # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
      system.stateVersion = "24.11"; # Did you read the comment?
    };
}
