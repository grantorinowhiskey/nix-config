{ ... }: {
  nix.settings = {
    substituters = [
      "https://grantorinowhiskey-nix-config.cachix.org"
    ];
    trusted-public-keys = [
      "grantorinowhiskey-nix-config.cachix.org-1:Bqit2VpOm5CO0PeS5yEre/HQ/X5Yg863nQt7F/q5Hms="
    ];
  };
}
