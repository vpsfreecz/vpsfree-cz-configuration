{ pkgs, nodeHostKeySpecs }:
let
  netboot = import ../cluster/cz.vpsfree/nodes/common/netboot.nix {
    inherit pkgs;
    inherit (pkgs) lib;
    config = { };
    confMachine = { };
  };
in
pkgs.runCommand "node-secrets-test"
  {
    nativeBuildInputs = with pkgs; [
      openssh
      shellcheck-minimal
      util-linux
    ];
    NODE_HOST_KEY_SPECS = nodeHostKeySpecs;
  }
  ''
    mkdir -p tools/lib
    cp ${../tools/lib/node-secrets.sh} tools/lib/node-secrets.sh
    for cmd in generate-node-secrets install-ssh-host-keys update-node-secrets upload-node-secrets; do
      test -x ${../tools}/"$cmd"
      cp ${../tools}/"$cmd" tools/
    done
    shellcheck -x tools/*-secrets tools/install-ssh-host-keys
    chmod -R u+w tools
    patchShebangs tools
    for file in tools/lib/node-secrets.sh tools/*-secrets; do
      substituteInPlace "$file" --replace-fail /secrets/nodes "$PWD/build"
    done
    substituteInPlace tools/generate-node-secrets \
      --replace-fail 'chgrp nixbld' "chgrp $(id -g)" \
      --replace-fail '-g nixbld' "-g $(id -g)"
    substituteInPlace tools/install-ssh-host-keys \
      --replace-fail /etc/ssh "$PWD/node/etc/ssh" \
      --replace-fail /var/secrets "$PWD/node/var/secrets"
    substitute ${pkgs.writeText "post-boot" netboot.boot.postBootCommands} post-boot \
      --replace-fail /etc/ssh "$PWD/boot/etc/ssh" \
      --replace-fail /var/secrets "$PWD/boot/var/secrets"
    bash ${./node-secrets.sh}
    touch "$out"
  ''
