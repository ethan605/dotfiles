{ inputs, system, ... }:

let
  # pkgs-26-05 = import inputs.nixpkgs-26-05 { inherit system; };
  mise-20261202 = import inputs.mise-20261202 { inherit system; };
  orbstack-225 = import inputs.orbstack-225 {
    inherit system;
    config.allowUnfree = true;
  };
in
{
  nixpkgs.overlays = [
    (_final: prev: {
      # Overriden packages (due to instabilities, bugs, etc.)
      # rio = pkgs-26-05.rio;
      mise = mise-20261202.mise;
      orbstack = orbstack-225.orbstack;

      # Self-host packages
      minimal-functional-fox = prev.callPackage ./modules/packages/minimal-functional-fox.nix { };
      self-host-fonts = prev.callPackage ./modules/packages/self-host-fonts.nix { };
    })
  ];
}
