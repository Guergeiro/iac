# This file is the entrypoint for other flakes.
# I use it to namespace my modules to not collide with upstream module options.

# Of course, heavily inspired by the great isabelroses/dotfiles, so it's obvious
# that the name `garden` was "inspired" from her (and I also didn't want to use
# AI compensate for my lack of imagination). Luckily, it kinda fits because my
# hosts are fruits.
{
  flake.nixosModules.garden = {
    imports = [
      ./_borgbackup/default.nix
      ./_docker/default.nix
      ./_proxy/default.nix
      ./_wireguard/default.nix
    ];
  };
}
