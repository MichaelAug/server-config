{
  description = "Home server";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      username = "server";
    in
    {
      nixosConfigurations.server = nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit username;
        };

        modules = builtins.filter (nixpkgs.lib.hasSuffix ".nix") (
          nixpkgs.lib.filesystem.listFilesRecursive ./modules
        );
      };
    };
}
