{ pkgs }:
let
  # The build machine and both node channels use the same OpenSSH defaults.
  defaults = import (pkgs.path + "/nixos/lib/eval-config.nix") {
    inherit pkgs;
    system = pkgs.stdenv.hostPlatform.system;
    modules = [ ];
  };
  hostKeys = defaults.options.services.openssh.hostKeys.default;
  keySpec =
    key:
    assert key.path == "/etc/ssh/ssh_host_${builtins.replaceStrings [ "-" ] [ "_" ] key.type}_key";
    "${key.type}:${toString (key.bits or "")}";
in
assert hostKeys != [ ];
builtins.concatStringsSep "\n" (map keySpec hostKeys)
