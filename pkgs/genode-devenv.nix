# Development environment for the Genode OS framework
# (https://genode.org/)

# On NixOS, you need to add "services.envfs.enable = true;" to your
# configuration as some scripts have #!/usr/bin/... shebangs.

{ pkgs ? import <nixpkgs> {} }:
with pkgs;

let
  genode-toolchain = callPackage ./genode-toolchain.nix { };

  # Goa (https://codeberg.org/genodelabs/goa) – nástroj pro vývoj
  # aplikací pro Genode, zabalený tak, aby fungoval na NixOS.
  goa = rec {
    # Kopie v /nix/store není git checkout, takže nefungují příkazy
    # update-goa, versions a --version.
    src = fetchzip {
      url = "https://codeberg.org/genodelabs/goa/archive/af01d1739b79cbbaf7579711d2d678808b5b60d4.tar.gz";
      sha256 = "1mjz35fcipz22vyjx2j6633kka3zjypwzry611qniq84fvqlh1pd";
    };

    # Goa spouští nástroje v sandboxu (bubblewrap), do kterého připojí
    # jen /usr. Proto Goa běží v FHS prostředí s nástroji v /usr/bin. Ty
    # jsou ale symlinky do /nix/store, takže bwrap obalíme, aby
    # /nix/store připojil vždy. Připojujeme i /goarc, protože Goa se
    # v sandboxu volá i rekurzivně (např. při instalaci Mesonu).
    bwrap = writeShellScriptBin "bwrap" ''
      exec ${bubblewrap}/bin/bwrap --ro-bind /nix/store /nix/store --ro-bind-try /goarc /goarc "$@"
    '';

    # Na NixOS jsou /etc/ssl/certs symlinky do /etc/static, které Goa do
    # sandboxu nepřipojí. Curl hledá ca-certificates.crt.
    etc-ssl = runCommand "goa-etc-ssl" { } ''
      mkdir -p $out/certs
      ln -s ${cacert}/etc/ssl/certs/ca-bundle.crt $out/certs/ca-bundle.crt
      ln -s ${cacert}/etc/ssl/certs/ca-bundle.crt $out/certs/ca-certificates.crt
    '';

    # Goa jinak spouští jen nástroje z /usr (privilegovaný goarc)
    goarc = writeText "goarc" ''
      lappend allowed_tools /nix/store
    '';

    fhs = buildFHSEnv {
      name = "goa";
      targetPkgs = p: with p; [
        bwrap
        tcl expect
        git wget curl cacert
        gnumake diffutils findutils gnused gnugrep gawk gnutar gzip bzip2 xz zstd
        coreutils which file patch binutils
        sequoia-sq gnupg
        python3 cmake ninja pkg-config autoconf automake libtool
        SDL2
      ];
      extraBwrapArgs = [
        "--dir /etc/ca-certificates"   # Goa ho připojuje do sandboxu
        "--ro-bind ${etc-ssl} /etc/ssl"
        "--ro-bind ${goarc} /goarc"
      ];
      # Toolchain z Nixu (absolutní cesta, PATH v sandboxu Goa je jen
      # /usr/bin) – Goa jinak stahuje vlastní a připojuje ho přes FUSE.
      profile = ''
        export CROSS_DEV_PREFIX=${genode-toolchain}/opt/genode-toolchain/bin/genode-x86-
      '';
      runScript = "${src}/bin/goa";
    };
  };
in

mkShell {
  packages = [
    genode-toolchain
    goa.fhs

    expect
    rpcsvc-proto

    SDL2
    pkg-config

    tcl
    gptfdisk
    mtools
    e2fsprogs
    e2tools
  ];
  CROSS_DEV_PREFIX = "genode-x86-";
  HOST_INC_DIR = "${glibc.dev}/include ${linuxHeaders}/include ${SDL2.dev}/include";
}
