{ inputs, system, ... }:

let
  # https://github.com/NixOS/nixpkgs/pull/599762
  mise-20261202 = import inputs.mise-20261202 { inherit system; };

  # https://github.com/NixOS/nixpkgs/pull/579823
  orbstack-225 = import inputs.orbstack-225 {
    inherit system;
    config.allowUnfree = true;
  };
in
{
  nixpkgs.overlays = [
    (_final: prev: {
      # Overriden packages (due to instabilities, bugs, etc.)
      mise = mise-20261202.mise;
      orbstack = orbstack-225.orbstack;

      # Self-host packages
      minimal-functional-fox = prev.callPackage ./modules/packages/minimal-functional-fox.nix { };
      self-host-fonts = prev.callPackage ./modules/packages/self-host-fonts.nix { };
    })
  ];
}
