{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/release-25.11";
  inputs.home-manager = {
    url = "github:nix-community/home-manager/release-25.11";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.talentnix = {
    url = "github:Stowarzyszenie-Talent/talentnix";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.talentcfg = {
    url = "git+https://git.kuraczyk.net/st/talentcfg-client.git?ref=main";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, home-manager, talentnix, talentcfg, ... }: {
    nixosConfigurations."&hostname&" = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./hardware-configuration.nix
        ({ lib, ... }: {
          networking.hostName = "&hostname&";
          boot.loader.grub.devices = [ "&install_device&" ];
          boot.loader.grub.users.root.hashedPassword = lib.mkForce null;
          boot.loader.grub.users.root.hashedPasswordFile = "/var/lib/talentnix/grubPassword";
          users.users.root.hashedPasswordFile = lib.mkForce "/var/lib/talentnix/rootPassword";
          system.stateVersion = "&_stateVersion&";
          talent.wifiLock = "&wifiLock&";
        })
        talentnix.nixosModules.default
        talentcfg.nixosModules.default
        {
          services.talentcfg-client = {
            enable = true;
            servers = [
              {
                name = "remote01";
                url = "https://flash.talent.edu.pl:8125";
                fingerprint = "SHA256:mTPKJpkIRms8boy72VS2/5wN/6Zl/vKTyRE6aeeIi2E";
              }
            ];
          };
        }
      ];
    };
  };
}
