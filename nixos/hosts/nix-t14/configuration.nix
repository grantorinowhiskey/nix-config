# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ pkgs, ... }:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./backups.nix
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # zram
  zramSwap.enable = true;

  # hostname
  networking.hostName = "nix-t14";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Europe/Stockholm";

  # Select internationalisation properties.
  i18n.defaultLocale = "sv_SE.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "sv_SE.UTF-8";
    LC_IDENTIFICATION = "sv_SE.UTF-8";
    LC_MEASUREMENT = "sv_SE.UTF-8";
    LC_MONETARY = "sv_SE.UTF-8";
    LC_NAME = "sv_SE.UTF-8";
    LC_NUMERIC = "sv_SE.UTF-8";
    LC_PAPER = "sv_SE.UTF-8";
    LC_TELEPHONE = "sv_SE.UTF-8";
    LC_TIME = "sv_SE.UTF-8";
  };

  # Configure console keymap
  console.keyMap = "sv-latin1";

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Hardware accelerated video playback
  # nixpkgs.config.packageOverrides = pkgs: {
  # intel-vaapi-driver = pkgs.intel-vaapi-driver.override { enableHybridCodec = true; };
  # };
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      intel-compute-runtime
      vpl-gpu-rt
    ];
  };
  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "iHD";
  }; # Force intel-media-driver
  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Virtualisation support
  virtualisation.libvirtd.enable = true;

  # Enable common container config files in /etc/containers
  virtualisation.containers.enable = true;
  virtualisation = {
    podman = {
      enable = true;

      # Create a `docker` alias for podman, to use it as a drop-in replacement
      dockerCompat = true;

      # Required for containers under podman-compose to be able to talk to each other.
      defaultNetwork.settings.dns_enabled = true;
    };
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.jt = {
    isNormalUser = true;
    description = "Jens";
    extraGroups = [
      "networkmanager"
      "wheel"
      "libvirtd"
      "dialout"
    ];
    packages = with pkgs; [
      firefox
    ];
  };

  users.extraGroups.vboxusers.members = [ "jt" ];

  # Environment variable for text editor
  # environment.variables = {
  #   EDITOR = "micro";
  # };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Flake support and nix commandand-line tool
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Packages installed in system profile
  environment.systemPackages = with pkgs; [
    # amberol # temporarily disabled, failed build
    bitwarden-cli
    cine
    boxbuddy
    buffer
    celluloid
    disko
    distrobox
    element-desktop
    ff2mpv
    ffmpeg-full
    ghostty
    git
    gnupg1
    gradia
    home-manager
    imagemagick
    impression
    intel-gpu-tools
    keepassxc
    libfido2
    librepods
    lm_sensors
    mission-center
    mpv
    mullvad-vpn
    nh
    nixd
    nixos-generators
    nixos-shell
    obsidian
    papirus-icon-theme
    quickemu
    sops
    spotify
    ssh-to-age
    sshfs
    starship
    # svtplay-dl # disabled because of failed build
    vesktop
    virt-manager
    wget
    wl-clipboard-rs
    yt-dlp
    yubioath-flutter
    zed-editor
  ];

  # fonts
  fonts.packages = with pkgs; [
    nerd-fonts.adwaita-mono
    nerd-fonts.fira-code
    nerd-fonts.fira-mono
    nerd-fonts.hack
    nerd-fonts.jetbrains-mono 
    nerd-fonts.roboto-mono
  ];

  # ghostty as default terminal
  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "ghostty.desktop" ];
  };

  # nautilus integration for ghostty
  programs.nautilus-open-any-terminal = {
    enable = true;
    terminal = "ghostty";
  };

  # nix.nixPath = [ "nixpkgs=${inputs.nixpkgs}" ]; # Recommended for nixd language server. Disabled for now, don't understand.

  # List services that you want to enable:

  # Automatic garbage collection, per recommendations from the wiki
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  services.auto-cpufreq = {
    enable = true;
    settings = {
      charger = {
        governor = "performance";
        turbo = "auto";
      };
      battery = {
        governor = "powersave";
        turbo = "auto";
      };
    };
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



  # Enabling firmware updates
  services.fwupd.enable = true;

  # Flatpak support
  services.flatpak.enable = true;

  # Update system-wide Flatpak applications and runtimes daily.
  systemd.services.flatpak-update = {
    description = "Update system-wide Flatpaks";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.flatpak}/bin/flatpak update --system --noninteractive --assumeyes";
    };
  };

  systemd.timers.flatpak-update = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "15min";
    };
  };

  # Disable power profiles daemon to make sure auto-cpufreq starts at boot
  services.power-profiles-daemon.enable = false;

  # Enable pcscd for yubikey
  services.pcscd.enable = true;

  # tailscale
  services.tailscale = {
    enable = true;
  };

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Enable systemd-resolved
  services.resolved.enable = true;

  # Mullvad
  services.mullvad-vpn.enable = true;

  # locate
  services.locate.enable = true;
  

  # Firewall
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ ]; # 
    allowedUDPPorts = [ ]; # 
  };

  # # Workaround to get fish as the default interactive shell, and still using bash # Trying out with home-manager
  # # as the system-shell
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


  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.11"; # Did you read the comment?
}
