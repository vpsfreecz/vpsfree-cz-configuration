{ config, ... }:
{
  cluster."cz.vpsfree/machines/build" = rec {
    spin = "nixos";
    machineType = "vm";
    inputs.channels = [
      "nixos-stable"
      "os-staging"
    ];
    host = {
      name = "build";
      domain = "vpsfree.cz";
      target = "172.16.106.5";
    };
    addresses = {
      v4 = [
        {
          address = "172.16.106.5";
          prefix = 24;
        }
      ];
    };
    tags = [
      "build"
      "monitor"
      "pxe-server"
    ];

    services = {
      node-exporter = { };
      ssh-exporter = { };
    };

    carrier = {
      enable = true;

      machines = import ../../../../lib/netboot-machines.nix {
        inherit (config) cluster;

        tags = [
          "pxe"
          "pxe-primary"
        ];

        dynamicTags = [
          "prg"
          "pxe"
        ];

        buildGenerations = {
          min = 8;
          max = 16;
          maxAge = 150 * 24 * 60 * 60;
        };

        hostGenerations = {
          min = 15;
          max = 25;
          maxAge = 240 * 24 * 60 * 60;
        };
      };
    };

    healthChecks = {
      systemd.unitProperties = {
        "netboot-atftpd.service" = [
          {
            property = "ActiveState";
            value = "active";
          }
        ];

        "nginx.service" = [
          {
            property = "ActiveState";
            value = "active";
          }
        ];
      };
    };
  };
}
