{
  config,
  inputs,
  lib,
  pkgs,
  vars,
  ...
}:
{
  services.tailscale.enable = true;
  system.autoUpgrade = {
    enable = false;
    dates = "hourly";
    flake = "github:adavida/nas";
    randomizedDelaySec = "5min";
    allowReboot = true;
    upgrade = false;
    persistent = true;
    runGarbageCollection = true;
  };

  systemd.services.nixos-upgrade = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
  };

  nix = {
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    package = pkgs.nix;
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  time.timeZone = "Europe/Paris";

  i18n.defaultLocale = "fr_FR.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "fr_FR.UTF-8";
    LC_IDENTIFICATION = "fr_FR.UTF-8";
    LC_MEASUREMENT = "fr_FR.UTF-8";
    LC_MONETARY = "fr_FR.UTF-8";
    LC_NAME = "fr_FR.UTF-8";
    LC_NUMERIC = "fr_FR.UTF-8";
    LC_PAPER = "fr_FR.UTF-8";
    LC_TELEPHONE = "fr_FR.UTF-8";
    LC_TIME = "fr_FR.UTF-8";
  };

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  users.users = {
    david = {
      isNormalUser = true;
      description = "david";
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
      packages = with pkgs; [ ];
    };
    borg = {
      isNormalUser = true;
      description = "borg";
      extraGroups = [ ];
      openssh.authorizedKeys.keys = [
        (builtins.readFile ./secrets/ssh_borg_key)
      ];
      packages = with pkgs; [ ];
      uid = 1002;
    };
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # upstream fix "python3.pkgs.openexr: fix build" (2026-12-12), pas encore sur nixos-26.11 :
  # strippe les version pins des build-deps dans pyproject.toml, sinon pypa-build
  # échoue sur openexr (build>=1.6.1 / scikit-build-core>=1.1.1 introuvables).
  # À retirer dès que le cherry-pick arrive sur nixos-26.11 + nix flake update.
  nixpkgs.overlays = [
    (
      final: prev:
      let
        fixOpenexr =
          py:
          py.override {
            packageOverrides = self: super: {
              openexr = super.openexr.overridePythonAttrs (_old: {
                postPatch = ''
                  sed -i 's/==[^"]*"/"/g' pyproject.toml
                '';
              });
            };
          };
      in
      {
        python314 = fixOpenexr prev.python314;
        python315 = fixOpenexr prev.python315;
      }
    )
  ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment = {
    systemPackages = with pkgs; [
      vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
      git

      bat
      borgbackup
      dig
      gnumake
      hddtemp
      openssl
      ripgrep
      tree

    ];
    variables = {
      BASE_DN = vars.base_dn;
    };
  };
  services.openssh = {
    ports = [ 220 ];
    enable = true;
    settings = {
      PermitRootLogin = lib.mkDefault "no";
      PasswordAuthentication = lib.mkDefault false;
      KbdInteractiveAuthentication = lib.mkDefault false;
      MaxAuthTries = lib.mkDefault 3;
      LoginGraceTime = lib.mkDefault 30;
    };
  };

  services.fail2ban = {
    enable = true;
    maxretry = 3;
    bantime = "1h";
    bantime-increment.enable = true;
    jails.sshd.settings = {
      enabled = true;
      mode = "aggressive";
      port = "220,222";
      maxretry = 3;
      findtime = "10m";
      bantime = "1h";
    };
  };

  security.pki.certificates = [ vars.ca ];

  system.stateVersion = "26.05"; # Did you read the comment?

}
