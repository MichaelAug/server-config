{
  description = "Home server";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      username = "server";
      serverLanIp = "192.168.0.91";
    in
    {
      nixosConfigurations.server = nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit username serverLanIp;
        };

        modules = builtins.filter (nixpkgs.lib.hasSuffix ".nix") (
          nixpkgs.lib.filesystem.listFilesRecursive ./modules
        );
      };
    };
}
