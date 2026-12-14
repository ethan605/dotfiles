{ inputs, system, ... }:

let
  _nixpkgs = import inputs.nixpkgs { inherit system; };
in
{
  nixpkgs.overlays = [
    (_final: prev: {
      # Overriden packages (due to instabilities, bugs, etc.)
      mise = prev.mise.overrideAttrs (
        finalAttrs: _: {
          version = "2026.12.7";
          src = prev.fetchFromGitHub {
            owner = "jdx";
            repo = "mise";
            tag = "v${finalAttrs.version}";
            hash = "sha256-8g2nA7dwUeSMsNieGF4nK7xGkWUr+/W87OS6GUowywE=";
          };
          cargoHash = "sha256-8UUc+PhkpYFlM5KDQ6nCePkENkIMVtdsflNq4Btu6rY=";
        }
      );
      orbstack = prev.orbstack.overrideAttrs {
        version = "2.2.5-21124";
        src = prev.fetchurl {
          url = "https://cdn-updates.orbstack.dev/arm64/OrbStack_v2.2.5_21124_arm64.dmg";
          hash = "sha256-8riH0moh4KEhR+sAUpd4J5Syb0Yfd8a5zftX9XatXm0=";
        };
      };

      # Self-host packages
      minimal-functional-fox = prev.callPackage ./modules/packages/minimal-functional-fox.nix { };
      self-host-fonts = prev.callPackage ./modules/packages/self-host-fonts.nix { };
    })
  ];
}
