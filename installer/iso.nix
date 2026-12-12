{ config, pkgs, lib, modulesPath, nixpkgs, talentnix, home-manager, talentcfg-client, ... }:

let
  partialSystem =
    (nixpkgs.lib.nixosSystem {
      inherit (pkgs);
      system = pkgs.stdenv.hostPlatform.system;
      modules = [
        talentnix.nixosModules.default
        {
          boot.loader.grub.devices = [ "/driveless-shelter" ];
          environment.systemPackages = with pkgs; [ grub2 ];
          fileSystems."/" = { device = "/driveless-shelter"; fsType = "ext4"; };
          system.stateVersion = config.system.nixos.release;
        }
      ];
    }).config.system.build.toplevel;
  templatePath = builtins.path { path = ./template; name = "talentnix-template"; };
  thisPath = builtins.path { path = ./..; name = "talentnix-this"; };
  # The host flake's talentcfg input (./template): the installer locks it to these sources, so
  # it builds the same client as the one below, which the ISO carries built.
  talentcfgClient = talentcfg-client.outPath;
  crane = talentcfg-client.inputs.crane.outPath;
  talentcfgPackage = talentcfg-client.packages.${pkgs.stdenv.hostPlatform.system}.default;
  storeContents = [
    partialSystem
    # replaceVars is so bad.
    templatePath thisPath
    talentcfgClient crane talentcfgPackage
  ];
in
{
  imports = [
    (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")
    (modulesPath + "/installer/netboot/netboot-minimal.nix")
  ];

  system.nixos.distroName = "TalentNix";
  system.nixos.distroId = "talentnix";
  isoImage.squashfsCompression = "zstd -Xcompression-level 9";
  netboot.squashfsCompression = "zstd -Xcompression-level 9";
  image.baseName = lib.mkForce "talentnix-installer";

  # This sets up the nix store on the iso to contain most of the packages required for installation so that one can be performed without an internet connection (although this may not always hold true)
  isoImage.storeContents = storeContents;
  netboot.storeContents = storeContents;

  programs.neovim.enable = true;

  programs.bash.loginShellInit = ''
    if [[ $(tty) == /dev/tty1 ]]; then
      talentnix-install || {
        echo -e "\x1b[31;1mInstallation failed!\x1b[0m"
        read -r
        exit 1
      }
      exit
    fi
  '';

  environment.systemPackages =
    let
      path = with pkgs; [
        bash
        nixos-install-tools
        coreutils
        findutils
        dosfstools
        e2fsprogs
        grub2
        mkpasswd
        systemd
        util-linux
        stdenvNoCC
      ];
      script = pkgs.replaceVars ./install {
        template = templatePath;
        repartDefinitions = "${./repart.d}";
        this = thisPath;
        inherit nixpkgs partialSystem talentcfgClient crane talentcfgPackage;
        hm = home-manager;
        stateVersion = config.system.nixos.release;
      };
      installer = pkgs.runCommand "talentnix-installer"
        {
          nativeBuildInputs = with pkgs; [ makeWrapper ];
        } ''
        mkdir -p $out/bin
        cp ${script} $out/bin/talentnix-install
        chmod +x $out/bin/talentnix-install
        wrapProgram $out/bin/talentnix-install \
          --prefix PATH : ${lib.makeBinPath path}
      '';
    in
    with pkgs; [
      git
      htop
      installer
    ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
}
