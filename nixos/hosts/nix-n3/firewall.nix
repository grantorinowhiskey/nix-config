{ lib, pkgs, ... }:

let
  dockerGuard = pkgs.writeShellScript "nix-n3-docker-guard" ''
    set -eu
    ipt=${pkgs.iptables}/bin/iptables

    # Docker might not have started when the host firewall starts.
    if ! "$ipt" -w -S DOCKER-USER >/dev/null 2>&1; then
      exit 0
    fi

    rule() {
      case "$1" in
        apply)
          shift
          "$ipt" -w -C DOCKER-USER "$@" 2>/dev/null ||
            "$ipt" -w -I DOCKER-USER 1 "$@"
          ;;
        remove)
          shift
          while "$ipt" -w -C DOCKER-USER "$@" 2>/dev/null; do
            "$ipt" -w -D DOCKER-USER "$@"
          done
          ;;
        *) exit 2 ;;
      esac
    }

    # Prevent routed access to the Tailscale-only NPM publication
    # from interfaces other than tailscale0.
    rule "$1" ! -i tailscale0 -p tcp \
      -m conntrack --ctdir ORIGINAL \
      --ctorigdst 100.97.83.10 --ctorigdstport 81 -j DROP

    # Also block LAN clients routing directly to a container on port 81.
    # br-+ matches Docker's user-defined bridge interface names.
    rule "$1" -i br0 -o br-+ -p tcp --dport 81 \
      -m conntrack --ctdir ORIGINAL -j DROP
  '';
in
{
  networking.firewall = {
    enable = true;
    # OpenSSH's existing openFirewall setting supplies TCP 22.
    # Keep these ports for host-side listeners / Docker userland proxy.
    allowedTCPPorts = [ 80 443 8080 ];
    allowedUDPPorts = [ 3478 10001 41641 ];
    allowPing = true;

    extraCommands = lib.mkAfter ''
      ${dockerGuard} apply
    '';
    extraStopCommands = lib.mkBefore ''
      ${dockerGuard} remove
    '';
  };

  # Reapply after Docker starts, including on daemon restart.
  systemd.services.docker.postStart = lib.mkAfter ''
    ${pkgs.iptables}/bin/iptables -w -S DOCKER-USER >/dev/null
    ${dockerGuard} apply
  '';
}
