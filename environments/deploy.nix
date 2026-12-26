{
  config,
  lib,
  pkgs,
  confMachine,
  ...
}:

let
  customVim = pkgs.vim-full.customize {
    name = "myvim";
    vimrcConfig.packages.myplugins = with pkgs.vimPlugins; {
      start = [
        vim-nix
        vim-sensible
      ]; # load plugin on startup
    };
  };

  alerters = [
    "https://alerts1.prg.vpsfree.cz"
    "https://alerts2.prg.vpsfree.cz"
  ];

  httpConfigFile = pkgs.writeText "am-http-config.yml" (
    builtins.toJSON {
      basic_auth = {
        username = "build";
        password_file = "/secrets/alertmanager-http-password";
      };
    }
  );
in
{
  nix.settings = {
    sandbox = true;
    extra-sandbox-paths = [
      "/nix/var/cache/ccache"
      "/secrets/nodes/images"
      "/srv/iso-images"
    ];
    cores = 0;
    substituters = [ "https://cache.vpsadminos.org" ];
    trusted-public-keys = [ "cache.vpsadminos.org:wpIJlNZQIhS+0gFf1U3MC9sLZdLW3sh5qakOWGDoDrE=" ];
    fallback = true;
    connect-timeout = 10;
    gc-keep-outputs = true;
    gc-keep-derivations = true;
  };

  environment.enableDebugInfo = true;

  environment.shellAliases = {
    gg = "git grep -i";
    vim = lib.mkForce "myvim";
  };

  environment.etc = {
    "amtool/config.yml".text = builtins.toJSON {
      "alertmanager.url" = builtins.elemAt alerters 0;
      "author" = confMachine.host.fqdn;
      "require-comment" = false;
      "http.config.file" = httpConfigFile;
    };
  };

  environment.systemPackages = with pkgs; [
    prometheus-alertmanager
    asciinema
    screen
    git
    nix-prefetch-scripts
    customVim
  ];
}
