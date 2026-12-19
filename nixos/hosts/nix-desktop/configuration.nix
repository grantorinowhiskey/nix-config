{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # zram
  zramSwap.enable = true;

  networking.hostName = "nix-desktop";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Stockholm";
  i18n.defaultLocale = "sv_SE.UTF-8";
  console.keyMap = "sv-latin1";

  users.users.jt = {
    isNormalUser = true;
    description = "Jens";
    extraGroups = [ "networkmanager" "wheel" ];
  };

  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Garbage collection
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  hardware.graphics.enable = true;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  environment.systemPackages = with pkgs; [
    firefox
    ghostty
    git
    home-manager
    obsidian
  ];

  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
  };


  # tailscale
  services.tailscale = {
    enable = true;
  };

  
  # davfs2 for tailscale webdav-share
  services.davfs2 = {
    enable = true;
    settings.globalSection = {
      ask_auth = false;
      use_locks = false;
    };
  };

  # auto-mounting of taildrive
  fileSystems."/mnt/taildrive" = {
    device = "http://100.100.100.100:8080";
    fsType = "davfs";
    options = [
      "noauto"
      "x-systemd.automount"
      "_netdev"
      "nofail"
      "uid=1000"
      "gid=100"
    ];
  };

  
  # Workaround to get fish as the default interactive shell, and still using bash # Trying out with home-manager
  # as the system-shell
  # programs.bash = {
  #   interactiveShellInit = ''
  #     if [[ $(${pkgs.procps}/bin/ps --no-header --pid=$PPID --format=comm) != "fish" && -z ''${BASH_EXECUTION_STRING} ]]
  #     then
  #       shopt -q login_shell && LOGIN_OPTION='--login' || LOGIN_OPTION=""
  #       exec ${pkgs.fish}/bin/fish $LOGIN_OPTION
  #     fi
  #   '';
  # };

  programs.fish.enable = true;
  

  # Preserve the version from the original installation.
  system.stateVersion = "26.11";
}
