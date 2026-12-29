{ lib, pkgs, ... }:
let
  composeJson =
    pkgs.runCommand "compose.json"
      {
        nativeBuildInputs = [ pkgs.yq-go ];
      }
      ''
        yq -o=json '.services' ${./compose.yaml} > "$out"
      '';
  services = builtins.fromJSON (builtins.readFile composeJson);
  images = builtins.mapAttrs (_: svc: svc.image) services;
in
{
  config.docker-images = images;
  options.docker-images = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    description = "Pinned Docker/OCI image references.";
  };
}
