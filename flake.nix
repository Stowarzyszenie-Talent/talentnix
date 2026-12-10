{
  inputs.nixpkgs = {
    url = "github:NixOS/nixpkgs/release-25.11";
  };
  inputs.home-manager = {
    url = "github:nix-community/home-manager/release-25.11";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.talentcfg-client = {
    url = "git+https://git.kuraczyk.net/st/talentcfg-client.git?ref=main";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.crane.follows = "crane";
  };
  # crane 0.24 dropped support for nixpkgs-25.11; move this together with nixpkgs.
  inputs.crane.url = "github:ipetkov/crane/v0.23.4";

  outputs = { self, nixpkgs, home-manager, talentcfg-client, ... }: {
    nixosModules.default = {
      imports = [
        home-manager.nixosModules.home-manager
        talentcfg-client.nixosModules.default
        ./system/talentcfg.nix
        ./system/options.nix
        ./system/configuration.nix
        ./system/home.nix
      ];
    };
    nixosConfigurations.installer-x86_64-linux = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = {
        inherit nixpkgs home-manager talentcfg-client;
        talentnix = self;
      };
      modules = [
        ./installer/iso.nix
      ];
    };
    packages.x86_64-linux.installer-iso = self.nixosConfigurations.installer-x86_64-linux.config.system.build.isoImage;
    packages.x86_64-linux.netboot = with self.nixosConfigurations.installer-x86_64-linux.config.system.build; self.nixosConfigurations.installer-x86_64-linux.pkgs.symlinkJoin {
      name = "netboot";
      paths = [
        netbootRamdisk
        kernel
        netbootIpxeScript
      ];
      #postBuild = ''
      #  mkdir -p $out/nix-support
      #  echo "file ${kernelTarget} ${build.kernel}/${kernelTarget}" >> $out/nix-support/hydra-build-products
      #  echo "file initrd ${build.netbootRamdisk}/initrd" >> $out/nix-support/hydra-build-products
      #  echo "file ipxe ${build.netbootIpxeScript}/netboot.ipxe" >> $out/nix-support/hydra-build-products
      #'';
      #preferLocalBuild = true;
    };

  };
}
