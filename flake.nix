{
  description = "Nix packages for the GTA VI compatibility layers run through Proton";

  # Only for this flake's own packages: the overlay uses the pkgs of whoever
  # applies it.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      # The packaged releases are Windows x64 builds run through Proton.
      systems = [ "x86_64-linux" ];

      # One folder per project under pkgs/, each holding a package.nix.
      packageNames = lib.attrNames (
        lib.filterAttrs (
          name: type: type == "directory" && builtins.pathExists (./pkgs + "/${name}/package.nix")
        ) (builtins.readDir ./pkgs)
      );

      packagesFor =
        pkgs: lib.genAttrs packageNames (name: pkgs.callPackage (./pkgs + "/${name}/package.nix") { });
    in
    {
      overlays.default = final: _prev: packagesFor final;

      nixosModules.default = import ./modules/nixos.nix;

      homeManagerModules.default = import ./modules/home-manager.nix;

      packages = lib.genAttrs systems (
        system:
        packagesFor (
          import nixpkgs {
            inherit system;
            # The releases bundle or fetch proprietary runtime DLLs.
            config.allowUnfree = true;
          }
        )
      );

      formatter = lib.genAttrs systems (system: nixpkgs.legacyPackages.${system}.nixfmt);
    };
}
