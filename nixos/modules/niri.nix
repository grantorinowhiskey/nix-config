{ pkgs, ... }:

{
  programs.niri.enable = true;

  programs.dux-shell = {
    enable = true;
    plugins = {
      dankscale.enable = true; # tailscale plugin
    };
  };

  programs.dux-files.enable = true;

  # Search functionality within dank launcher
  programs.dux-search.enable = true;

  # Other necessities
  security.polkit.enable = true; # polkit
  services.gnome.gnome-keyring.enable = true; # secret service

  # programs.waybar.enable = true; # top bar - disabled because of double waybars

  environment.systemPackages = with pkgs; [
    xwayland-satellite
  ];

  # To get rid of annoying pop-up when launching the shell
  i18n.inputMethod.enable = false;


}
