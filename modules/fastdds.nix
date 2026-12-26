{ config, pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    #fastdds # broken <2026-12-26 Sat>
    #fastcdr # broken <2026-12-26 Sat>
    foonathan-memory
    fastddsgen
  ];

  # Without this cmake cannot find fastcdr includes
  environment.pathsToLink = [ "/include" ];
}
