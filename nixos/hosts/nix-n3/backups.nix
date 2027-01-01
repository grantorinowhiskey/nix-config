{
  config,
  pkgs,
  ...
}:

let
  sourceDirectory = "/tank/backups/Anteckningar";
  mountDirectory = "/run/anteckningar-rsync-net/crypt";
  binDirectory = "/run/anteckningar-rsync-net/bin";
  gocryptfsConfig = "/var/lib/anteckningar-rsync-net/gocryptfs.conf";
  remote = "zh5530@zh5530.rsync.net:backups/Anteckningar-crypt/";

  bilderSourceDirectory = "/tank/bilder";
  bilderMountDirectory = "/run/bilder-rsync-net/crypt";
  bilderBinDirectory = "/run/bilder-rsync-net/bin";
  bilderGocryptfsConfig = "/var/lib/bilder-rsync-net/gocryptfs.conf";
  bilderRemote = "zh5530@zh5530.rsync.net:backups/bilder-crypt/";
in
{
  # Skapar NixOS privilegierade wrappers för fusermount och fusermount3.
  programs.fuse.enable = true;

  sops.secrets.anteckningar-gocryptfs-pass = {
    owner = "backups";
    group = "users";
    mode = "0400";
  };

  sops.secrets.bilder-gocryptfs-pass = {
    owner = "backups";
    group = "users";
    mode = "0400";
  };

  systemd.services.anteckningar-rsync-net = {
    description = "Krypterad backup av Anteckningar till rsync.net";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];

    path = with pkgs; [
      coreutils
      gocryptfs
      openssh
      rsync
      util-linux
    ];

    script = ''
      set -eu

      # Gocryptfs letar efter namnet fusermount3 och faller annars tillbaka
      # till /bin/fusermount, en sökväg som inte finns på NixOS.
      if [ -x /run/wrappers/bin/fusermount3 ]; then
        fuseWrapper=/run/wrappers/bin/fusermount3
      elif [ -x /run/wrappers/bin/fusermount ]; then
        fuseWrapper=/run/wrappers/bin/fusermount
      else
        echo "Någon privilegierad fusermount-wrapper hittades inte." >&2
        exit 1
      fi

      ln -sf "$fuseWrapper" ${binDirectory}/fusermount3
      export PATH="${binDirectory}:/run/wrappers/bin:$PATH"

      if [ ! -f ${gocryptfsConfig} ]; then
        echo "Gocryptfs är inte initierat. Se instruktionerna i backups.nix." >&2
        exit 1
      fi

      cleanup() {
        if mountpoint -q ${mountDirectory}; then
          fusermount3 -u ${mountDirectory}
        fi
      }
      trap cleanup EXIT

      gocryptfs \
        -reverse \
        -passfile ${config.sops.secrets.anteckningar-gocryptfs-pass.path} \
        -config ${gocryptfsConfig} \
        ${sourceDirectory} \
        ${mountDirectory}

        rsync \
          --archive \
          --human-readable \
          --partial \
          --itemize-changes \
          --delete-delay \
          --max-delete=1000 \
          --filter="protect /gocryptfs.conf" \
          -e "ssh -o BatchMode=yes -o ConnectTimeout=30" \
          ${mountDirectory}/ \
          ${remote}

      # Konfigurationen innehåller huvudnyckeln krypterad med lösenordet
      # och måste finnas med för att backupen ska kunna återställas.
      rsync \
        --archive \
        -e "ssh -o BatchMode=yes -o ConnectTimeout=30" \
        ${gocryptfsConfig} \
        ${remote}gocryptfs.conf
    '';

    serviceConfig = {
      Type = "oneshot";
      User = "backups";
      Group = "users";
      UMask = "0077";

      RuntimeDirectory = [
        "anteckningar-rsync-net/bin"
        "anteckningar-rsync-net/crypt"
      ];
      RuntimeDirectoryMode = "0700";
      StateDirectory = "anteckningar-rsync-net";
      StateDirectoryMode = "0700";

      DeviceAllow = "/dev/fuse rw";
    };
  };

  systemd.timers.anteckningar-rsync-net = {
    description = "Kör krypterad backup av Anteckningar varje natt";
    wantedBy = [ "timers.target" ];

    timerConfig = {
      OnCalendar = "*-*-* 03:30:00";
      Persistent = true;
      Unit = "anteckningar-rsync-net.service";
    };
  };

  systemd.services.bilder-rsync-net = {
    description = "Krypterad backup av bilder till rsync.net";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];

    path = with pkgs; [
      coreutils
      gocryptfs
      openssh
      rsync
      util-linux
    ];

    script = ''
      set -eu

      # Gocryptfs letar efter namnet fusermount3 och faller annars tillbaka
      # till /bin/fusermount, en sökväg som inte finns på NixOS.
      if [ -x /run/wrappers/bin/fusermount3 ]; then
        fuseWrapper=/run/wrappers/bin/fusermount3
      elif [ -x /run/wrappers/bin/fusermount ]; then
        fuseWrapper=/run/wrappers/bin/fusermount
      else
        echo "Någon privilegierad fusermount-wrapper hittades inte." >&2
        exit 1
      fi

      ln -sf "$fuseWrapper" ${bilderBinDirectory}/fusermount3
      export PATH="${bilderBinDirectory}:/run/wrappers/bin:$PATH"

      if [ ! -f ${bilderGocryptfsConfig} ]; then
        echo "Gocryptfs är inte initierat för bilder. Se instruktionerna i backups.nix." >&2
        exit 1
      fi

      cleanup() {
        if mountpoint -q ${bilderMountDirectory}; then
          fusermount3 -u ${bilderMountDirectory}
        fi
      }
      trap cleanup EXIT

      gocryptfs \
        -reverse \
        -passfile ${config.sops.secrets.bilder-gocryptfs-pass.path} \
        -config ${bilderGocryptfsConfig} \
        ${bilderSourceDirectory} \
        ${bilderMountDirectory}

      rsync \
        --archive \
        --human-readable \
        --partial \
        --itemize-changes \
        --delete-delay \
        --max-delete=1000 \
        --exclude=/thumbs/ \
        --exclude=/encoded-video/ \
        --filter="protect /gocryptfs.conf" \
        -e "ssh -o BatchMode=yes -o ConnectTimeout=30" \
        ${bilderMountDirectory}/ \
        ${bilderRemote}

      # Konfigurationen innehåller huvudnyckeln krypterad med lösenordet
      # och måste finnas med för att backupen ska kunna återställas.
      rsync \
        --archive \
        -e "ssh -o BatchMode=yes -o ConnectTimeout=30" \
        ${bilderGocryptfsConfig} \
        ${bilderRemote}gocryptfs.conf
    '';

    serviceConfig = {
      Type = "oneshot";
      User = "backups";
      Group = "users";
      UMask = "0077";

      RuntimeDirectory = [
        "bilder-rsync-net/bin"
        "bilder-rsync-net/crypt"
      ];
      RuntimeDirectoryMode = "0700";
      StateDirectory = "bilder-rsync-net";
      StateDirectoryMode = "0700";

      DeviceAllow = "/dev/fuse rw";
    };
  };

  systemd.timers.bilder-rsync-net = {
    description = "Kör krypterad backup av bilder varje natt";
    wantedBy = [ "timers.target" ];

    timerConfig = {
      OnCalendar = "*-*-* 04:00:00";
      Persistent = true;
      Unit = "bilder-rsync-net.service";
    };
  };

  # Snapshot-hantering med Sanoid
  services.sanoid = {
    enable = true;
    templates.backup = {
      hourly = 12;
      daily = 30;
      monthly = 6;
      yearly = 0;
      autoprune = true;
      autosnap = true;
    };
    datasets."tank/backups" = {
      useTemplate = [ "backup" ];
    };
    datasets."tank/bilder" = {
      useTemplate = [ "backup" ];
    };
  };
}
