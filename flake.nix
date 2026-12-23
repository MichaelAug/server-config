{
  description = "Home server";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  inputs.sops-nix = {
    url = "github:Mic92/sops-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    { nixpkgs, sops-nix, ... }:
    let
      username = "server";
      serverLanIp = "192.168.0.91";
    in
    {
      nixosConfigurations.server = nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit username serverLanIp sops-nix;
        };

        modules = builtins.filter (nixpkgs.lib.hasSuffix ".nix") (
          nixpkgs.lib.filesystem.listFilesRecursive ./modules
        );
      };
    };
}
