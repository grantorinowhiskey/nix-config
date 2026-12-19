{ pkgs, libinputNixpkgs, ... }:

let
  # libinput 1.33.0 aborts niri via an assertion in tp_tap_handle_state
  # (libinput bug). Pin to the 1.31.3 package from the older nixpkgs revision.
  pinnedLibinput = libinputNixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.libinput;
in
{
  nixpkgs.overlays = [
    (final: prev: {
      libinput = pinnedLibinput;
    })
  ];

  programs.niri.enable = true;

  services.displayManager = {
    defaultSession = "niri";
    dux-greeter = {
      enable = true;
      compositor = {
        name = "niri";
        customConfig = ''
          hotkey-overlay {
              skip-at-startup
          }
          output "eDP-1" {
              scale 1
          }
          cursor {
              xcursor-theme "Adwaita"
              xcursor-size 24
          }
          input {
              keyboard {
                  xkb {
                      layout "se"
                  }
              }
          }
        '';
      };
      configHome = "/home/jt";
    };
  };

  # System keyboard layout, including the login screen.
  services.xserver.xkb.layout = "se";

  programs.dux-shell = {
    enable = true;
    plugins = {
      dankscale.enable = true; # tailscale plugin
    };
  };

  programs.dux-files.enable = true;

  # Search functionality within dank launcher
  programs.dux-search.enable = true;

  # Desktop services previously enabled by the GNOME module.
  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.gvfs.enable = true;
  services.udisks2.enable = true;
  security.rtkit.enable = true;

  security.polkit.enable = true;
  services.gnome.gnome-keyring.enable = true;

  environment.sessionVariables = {
    XCURSOR_THEME = "Adwaita";
    XCURSOR_SIZE = "24";
  };

  environment.systemPackages = with pkgs; [
    adw-gtk3
    adwaita-icon-theme
    loupe
    papers
    snapshot
    xwayland-satellite
  ];

  # To get rid of annoying pop-up when launching the shell
  i18n.inputMethod.enable = false;
}
