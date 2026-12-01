{ inputs, ... }:
let
  inherit (inputs)
    self
    ;
in
{

  flake.nixosModules."mazaltur" =
    {
      pkgs,
      lib,
      config,
      hostname,
      ...
    }:
    let
      imageName = "homeassistant/home-assistant";
      imageVersion = "2026.11.1";
      image = "${imageName}:${imageVersion}";
    in
    {
      imports = [
        self.nixosModules.garden
      ];
    };
}
