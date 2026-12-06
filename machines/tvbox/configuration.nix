{
  modulesPath,
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./disk-config.nix
    inputs.disko.nixosModules.disko
  ];

  hardware.facter.reportPath = ./facter.json;

  boot.loader.systemd-boot.enable = true;
  networking.hostName = "tvbox";
  networking.dhcpcd.enable = false;
  networking.resolvconf.enable = false;
  services.openssh.enable = true;
  services.openssh.startWhenNeeded = true; # socket activation; don't delay boot
  systemd.network.wait-online.timeout = 0; # don't wait for being online
  systemd.services.NetworkManager-wait-online.enable = false;

  i18n.defaultLocale = "cs_CZ.UTF-8";
  time.timeZone = "Europe/Prague";

  environment.systemPackages = map lib.lowPrio (with pkgs; [
    curl
    firefox
    gitMinimal
    kitty.terminfo
    kodi-wayland
    libcec
  ]);

  programs.yazi.enable = true;

  documentation.nixos.enable = false;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
    persistent = true;
  };
  systemd.timers.nix-gc.timerConfig.WakeSystem = true;

  # Enable the COSMIC login manager
  services.displayManager.cosmic-greeter.enable = true;

  # Enable the COSMIC desktop environment
  services.desktopManager.cosmic.enable = true;

  users.users.tv = {
    isNormalUser = true;
    extraGroups = [ "audio" "video" "dialout" ];
  };

  services.displayManager.autoLogin = {
    enable = true;
    user = "tv";
  };

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAII1uS4dwnJJtix6/UYXC4z5NGWIC9UqNSojQnL56zEFd wsh@steelpick (passwd)"
  ];

  # Upgrade with comin, but only at night: comin runs only between
  # 03:00 and 04:30 (instead of all the time) and stops itself after
  # deployment, rebooting if the kernel/initrd changed.
  services.comin = {
    enable = true;
    desktop.enable = true;
    remotes = [{
      name = "origin";
      url = "https://github.com/wentasah/nix-conf.git";
      branches.main.name = "stable";
      poller.period = 600;
    }];
    postDeploymentCommand = pkgs.writeShellScript "comin-post-deploy" ''
      case "$COMIN_STATUS" in
        done|failed) ;;
        *) exit 0 ;;
      esac
      booted="$(${pkgs.coreutils}/bin/readlink /run/booted-system/{initrd,kernel,kernel-modules})"
      built="$(${pkgs.coreutils}/bin/readlink /nix/var/nix/profiles/system/{initrd,kernel,kernel-modules})"
      hour=$(${pkgs.coreutils}/bin/date +%-H)
      if [ "$booted" != "$built" ] && [ "$hour" -ge 1 ] && [ "$hour" -lt 6 ]; then
        echo "comin: kernel/initrd changed - rebooting"
        ${config.systemd.package}/bin/systemctl reboot
      else
        ${config.systemd.package}/bin/systemctl stop --no-block comin.service
      fi
    '';
  };
  systemd.services.comin.wantedBy = lib.mkForce [ ];
  systemd.timers.comin = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "03:00";
      Persistent = false; # upgrade only at night
      WakeSystem = true;
    };
  };
  # Fallback stop when there was nothing to deploy
  systemd.services.comin-stop = {
    description = "Stop comin after the nightly upgrade window";
    serviceConfig.Type = "oneshot";
    serviceConfig.ExecStart = "${config.systemd.package}/bin/systemctl stop comin.service";
    startAt = "04:30";
  };
  # Prevent suspend while comin runs
  systemd.services.comin-inhibit-sleep = {
    description = "Inhibit sleep while comin runs";
    wantedBy = [ "comin.service" ];
    bindsTo = [ "comin.service" ];
    after = [ "comin.service" ];
    serviceConfig.ExecStart = ''${config.systemd.package}/bin/systemd-inhibit --what=sleep:idle --why="NixOS upgrade (comin)" ${pkgs.coreutils}/bin/sleep infinity'';
  };

  system.stateVersion = "26.05";
}
