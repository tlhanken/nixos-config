{ pkgs, inputs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  artcraftPkgs = inputs.artcraft.packages.${system};
  # Use craft-anything-full (bundled with Ghidra) instead of base craft-anything
  # and drop `default` (which includes base craft-anything) to avoid bin collisions.
  craftApps = builtins.attrValues (builtins.removeAttrs artcraftPkgs [
    "default"
    "craft-anything"
    "printcraft"
  ]);
in
{
  home.packages = craftApps;
}
