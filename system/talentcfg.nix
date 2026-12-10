{ config, lib, ... }:

let
  cfg = config.services.talentcfg-client;
in
{
  # The client is always installed, so it is built into the ISO's copy of the system and an
  # offline install does not compile it.
  services.talentcfg-client = {
    enable = lib.mkDefault (cfg.servers != [ ]);
    servers = lib.mkDefault [
      {
        name = "flash";
        url = "https://flash.talent.edu.pl:8125";
        fingerprint = "SHA256:mTPKJpkIRms8boy72VS2/5wN/6Zl/vKTyRE6aeeIi2E";
      }
    ];
  };
  environment.systemPackages = [ cfg.package ];
}
