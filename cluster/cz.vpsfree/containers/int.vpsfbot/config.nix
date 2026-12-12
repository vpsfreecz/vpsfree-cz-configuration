{
  config,
  pkgs,
  lib,
  confLib,
  confMachine,
  ...
}:
with lib;
let
  proxyPrg = confLib.findMetaConfig {
    cluster = config.cluster;
    name = "cz.vpsfree/containers/prg/proxy";
  };

  mailingLists = [
    "community"
    "news"
    "outage"
  ];

  getUid =
    instance:
    let
      name = config.services.vpsfree-irc-bot.instances.${instance}.user;
    in
    config.users.users.${name}.uid;

  getGid =
    instance:
    let
      name = config.services.vpsfree-irc-bot.instances.${instance}.group;
    in
    config.users.groups.${name}.gid;

  botUser = config.services.vpsfree-irc-bot.instances.libera.user;
  botGroup = config.services.vpsfree-irc-bot.instances.libera.user;
  botUid = getUid "libera";
  botGid = getGid "libera";

  archiveDir = "/var/vpsfbot-archive";

  matterbridgeConfig = "/private/matterbridge/config.toml";

  matterbridgeTemplate = pkgs.writeText "matterbridge-config-template.toml" ''
    [general]
    MediaDownloadPath="/var/www/matterbridge.vpsfree.cz/download"
    MediaServerDownload="https://matterbridge.vpsfree.cz/download"

    [irc.myirc]
    Server="irc.libera.chat:6667"
    Nick="vpsfbr0"
    RemoteNickFormat="[{PROTOCOL}] <{NICK}> "
    Password="#IRC_PASSWORD#"

    [matrix.mymatrix]
    Server="https://matrix.org"
    Login="vpsfbr0"
    Password="#MATRIX_PASSWORD#"
    RemoteNickFormat="[{PROTOCOL}] <{NICK}> "
    NoHomeServerSuffix=false

    [[gateway]]
    name="gateway1"
    enable=true

      [[gateway.inout]]
      account="irc.myirc"
      channel="#vpsfree"

      [[gateway.inout]]
      account="matrix.mymatrix"
      channel="#vpsfree:matrix.org"

    [[gateway]]
    name="gateway2"
    enable=true

      [[gateway.inout]]
      account="irc.myirc"
      channel="#vpsadminos"

      [[gateway.inout]]
      account="matrix.mymatrix"
      channel="#vpsadminos:matrix.org"
  '';

in
{
  imports = [
    ../../../../environments/base.nix
    ../../../../profiles/ct.nix
  ];

  networking.firewall.extraCommands = ''
    # Allow access from im.vpsfree.cz
    iptables -A nixos-fw -p tcp --dport 80 -s 37.205.9.40 -j nixos-fw-accept

    # Allow access from proxy.prg
    iptables -A nixos-fw -p tcp --dport 80 -s ${proxyPrg.addresses.primary.address} -j nixos-fw-accept
    iptables -A nixos-fw -p tcp --dport 8000 -s ${proxyPrg.addresses.primary.address} -j nixos-fw-accept
    iptables -A nixos-fw -p tcp --dport 8001 -s ${proxyPrg.addresses.primary.address} -j nixos-fw-accept
  '';

  systemd.tmpfiles.rules = [
    "d '${archiveDir}' 0750 ${botUser} ${config.services.nginx.group} - -"
  ];

  services.vpsfree-irc-bot = {
    enable = true;
    instances.libera = {
      extraConfigFiles = [ "/private/vpsfbot/libera.yml" ];

      settings = {
        server = {
          label = "irc.libera.chat";
          host = "irc.libera.chat";
        };

        channels = [
          "#vpsfree"
          "#vpsadminos"
        ];

        nick = "vpsfbot";

        archive_url = "https://im.vpsfree.cz/archive/";
        archive_dst = archiveDir;

        dokuwiki = [
          {
            url = "https://kb.vpsfree.cz";
            namespace_slash = true;
            rewrite = 1;
            prefix = "[KB]";
            exclude_pages = [
              "drafts:*"
            ];
            channels = [
              "#vpsfree"
            ];
          }
          {
            url = "https://kb.vpsfree.org";
            namespace_slash = true;
            rewrite = 1;
            prefix = "[KB]";
            exclude_pages = [
              "drafts:*"
            ];
            channels = [
              "#vpsfree"
            ];
          }
        ];

        blog = {
          url = "https://blog.vpsfree.cz/feed/";
          channels = [
            "#vpsfree"
          ];
        };

        outage_reports = {
          channels = [
            "#vpsfree"
          ];
        };

        security_advisories = {
          mode = "summary";
          summary_interval = 3600;
          channels = [
            "#vpsfree"
          ];
        };

        web_event_log = {
          channels = [
            "#vpsfree"
          ];
        };

        discourse_webhook = {
          host = "0.0.0.0";
          port = 8001;
          channels = [ "#vpsfree" ];
        };

        github_webhook = {
          host = "0.0.0.0";
          port = 8000;
          channels = {
            "#vpsfree" = {
              repositories = [
                "vpsfreecz/oficialni-dokumenty"
                "vpsfreecz/vpsfree-client"
                "vpsfreecz/vpsfree-cz-configuration"
                "vpsfreecz/vpsfree-notification-templates"
                "vpsfreecz/web"
              ];
              event_types = [
                "push"
                "issues"
                "pull_request"
              ];
              default_branch_only = true;
              ignored_users = [ "github-actions[bot]" ];
              ignore_pushes_modifying_only."*/*" = "flake.lock";
            };
            "#vpsadminos" = [
              "vpsfreecz/confctl"
              "vpsfreecz/haveapi"
              "vpsfreecz/htop"
              "vpsfreecz/linux"
              "vpsfreecz/lxc"
              "vpsfreecz/lxcfs"
              "vpsfreecz/nixos-modules"
              "vpsfreecz/ruby-lxc"
              "vpsfreecz/ssh-exporter"
              "vpsfreecz/syslog-exporter"
              "vpsfreecz/terraform-provider-vpsadmin"
              "vpsfreecz/vpsadmin"
              "vpsfreecz/vpsadmin-go-client"
              "vpsfreecz/vpsadmin-webui"
              "vpsfreecz/vpsadminos"
              "vpsfreecz/vpsadminos-image-build-scripts"
              "vpsfreecz/vpsadminos-org-configuration"
              "vpsfreecz/vpsf-status"
              "vpsfreecz/vpsfree-kb-contracts"
              "vpsfreecz/zfs"
            ];
          };
        };
      };
    };
  };

  services.matterbridge = {
    enable = true;
    configPath = matterbridgeConfig;
  };

  systemd.services.matterbridge.preStart = ''
    cp ${matterbridgeTemplate} ${matterbridgeConfig}
    chmod u+w ${matterbridgeConfig}

    IRC_PASSWORD=$(head -n1 /private/matterbridge/irc.passwd)
    sed -e "s,#IRC_PASSWORD#,$IRC_PASSWORD,g" -i ${matterbridgeConfig}

    MATRIX_PASSWORD=$(head -n1 /private/matterbridge/matrix.passwd)
    sed -e "s,#MATRIX_PASSWORD#,$MATRIX_PASSWORD,g" -i ${matterbridgeConfig}
  '';

  services.nginx = {
    enable = true;

    virtualHosts = {
      "vpsfbot.vpsfree.cz" = {
        serverAliases = [ "im.vpsfree.cz" ];
        locations."/archive" = {
          root = pkgs.runCommand "vpsfbot-archive-root" { } ''
            mkdir $out
            ln -s ${archiveDir}/html $out/archive
          '';
          extraConfig = ''
            autoindex on;
          '';
        };
      };

      "matterbridge.vpsfree.cz" = {
        locations."/download".root = "/var/www/matterbridge.vpsfree.cz";
      };
    };
  };

  system.stateVersion = "22.05";
}
