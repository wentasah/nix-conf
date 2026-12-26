{ config, pkgs, lib, jail, inputs, ... }:
# Home manager configuration common to all my desktops. Graphical tools, etc.
{
  imports = [
    ./xkb-wsh-home.nix
    ./audio.nix
    ./thumbnailers.nix
  ];
  home.sessionVariables = {
    BROWSER = "firefox";  # For https://alexdav.id/projects/jail-nix/combinators/#open-urls-in-browser
  };
  home.packages = with pkgs; let
    discord' = jail "discord" pkgs.discord (perm: with perm; [
      (dbus {
        talk = [
          "org.kde.StatusNotifierWatcher"
        ];
      })

      open-urls-in-browser
      (add-pkg-deps [ (pkgs.writeShellApplication { name = "xdg-open"; text = ''"$BROWSER" "$1"''; }) ])

      gpu
      gui
      network
      notifications
      (readwrite (noescape "~/.config/discord"))
      (readwrite (noescape "~/download"))
      (readwrite (noescape "~/students"))
      xwayland
    ]);
    firefox' = wrapFirefox firefox-unwrapped {
      nativeMessagingHosts = [ keepassxc ];
    };
    xdot' = xdot.overrideAttrs (old: {
      version = "1.6-unstable-2026-03-19wsh";
      src = fetchFromGitHub {
        owner = "jrfonseca";
        repo = "xdot.py";
        hash = "sha256-nZjH+uZFMw9iPPnyPEqciSOABby4+QI5f8ROOqsOak4=";
        rev = "d2066a4bba06a66ae1c764a864e1fb9ffe76e953";
        # date = "2026-03-19T08:59:49Z";
      };
    });
    # Opens msteams: links (e.g. "Open in Teams app") in a Chromium app window.
    teams-chromium = writeShellApplication {
      name = "teams-chromium";
      text = ''
        # msteams:/l/meetup-join/... -> https://teams.microsoft.com/l/meetup-join/...
        url=''${1:-}
        path=''${url#msteams:}
        case "$path" in
          //*) path=''${path#//}; path=/''${path#*/} ;; # msteams://host/path
        esac
        exec ${lib.getExe chromium} --app="https://teams.microsoft.com$path"
      '';
    };
    msteams = makeDesktopItem {
      name = "teams-chromium";
      exec = "${lib.getExe teams-chromium} %u";
      icon = "teams-for-linux";
      desktopName = "Microsoft Teams (Chromium App)";
      categories = [
        "Network"
        "InstantMessaging"
        "Chat"
      ];
      mimeTypes = [ "x-scheme-handler/msteams" ];
    };
  in [
    appimage-run
    arandr
    audacity
    #blender
    ((blender.withPackages (p: [ p.pyclothoids p.scenariogeneration ])).overrideAttrs { pname = "blender"; })
    carla
    claude-code
    copilot-language-server
    discord'
    dragon-drop
    drawio
    faust
    fido2-manage
    file-roller
    firefox'
    (flameshot.override { enableWlrSupport = true; })
    freecad
    gh-gfm-preview
    ghostty
    gimp
    gnuplot_qt
    gtkterm
    handbrake
    hotspot
    inkscape
    inlyne
    inputs.quiz.packages.${pkgs.stdenv.hostPlatform.system}.quiz
    kdePackages.kdenlive
    kdePackages.okular
    kdiff3
    keepassxc
    kernelshark
    kicad-small
    kitty
    kooha
    krita
    libreoffice libreoffice.unwrapped.jdk
    libtracefs # package maintained by me - let's have its documentation etc.
    libtracefs.devman
    meld
    mission-center
    msteams
    musescore
    okteta
    opencode-desktop
    pavucontrol
    pdfpc
    pinta
    pix
    ptyxis
    qimgv
    qpwgraph
    #rquickshare # broken <2026-12-26 Sat>
    rustdesk-flutter
    screenkey
    shotcut
    signal-desktop
    sioyek
    smplayer mpv mplayer
    solvespace
    sqlitebrowser
    star-history
    thunderbird
    video-trimmer
    vlc
    wmctrl
    xclip
    xdot'
    xdotool
    xournalpp
    yubioath-flutter
    zulip
    #zulip-term # broken <2025-06-21 Sat>
  ];

  home.pointerCursor = {
    enable = true;
    gtk.enable = true;          # needs home.gtk.enable to be true
    name = "Quintom_Ink";
    package = pkgs.quintom-cursor-theme;
    size = 24;
  };

  programs.foot = {
    enable = true;
    settings.main.include = [
      # white background
      #"${pkgs.foot.themes}/share/foot/themes/modus-operandi"
      "${pkgs.foot.themes}/share/foot/themes/selenized-white"
      #"${pkgs.foot.themes}/share/foot/themes/tempus-past"
    ];
    #settings.main.font = "JetBrainsMono Nerd Font:size=9";
  };
}
