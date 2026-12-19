{ pkgs, config, ... }:
{
  imports = [
  ];

  options = {
  };

  config = {
    programs.gamemode.enable = true; # for performance mode

    nixpkgs.overlays = [
      (final: prev: {
        steam = prev.steam.override {
          extraArgs = "-system-composer";
        };
      })
    ];

    programs.steam = {
      enable = true; # install steam
      remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
      dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    };

    environment.systemPackages = with pkgs; [
      heroic # install heroic launcher # Insecure version of electron 2025-05-21, resorting to flatpak.
      protonplus # GUI for installing custom Proton versions like GE_Proton
      mangohud
    ];
  };
}
