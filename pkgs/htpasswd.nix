# Only htpasswd binary from apacheHttpd
{ runCommand, apacheHttpd }:
runCommand "htpasswd-${apacheHttpd.version}" {
  meta.mainProgram = "htpasswd";
} ''
  mkdir -p $out/bin
  cp ${apacheHttpd}/bin/htpasswd $out/bin/htpasswd
''
