{
  config,
  lib,
  pkgs,
  confData,
  confMachine,
  confLib,
  flakeInputs,
  inputsInfo,
  ...
}:
let
  vpsadminInput = inputsInfo.vpsadmin.input;
  rabbitmqs =
    map
      (
        name:
        confLib.findMetaConfig {
          cluster = config.cluster;
          name = "cz.vpsfree/vpsadmin/int.${name}";
        }
      )
      [
        "rabbitmq1"
        "rabbitmq2"
        "rabbitmq3"
      ];

  proxyPrg = confLib.findMetaConfig {
    cluster = config.cluster;
    name = "cz.vpsfree/containers/prg/proxy";
  };
in
{
  imports = [
    flakeInputs.${vpsadminInput}.nixosModules.vpsadminos-modules
    ../../../../environments/base.nix
    ../../../../configs/node
    ../../../../configs/munin-node.nix
    ../../vpsadmin/common/settings.nix
  ];

  users.users.root.initialHashedPassword = "$y$j9T$wSFP/NufsKCLNwpCjiMGQ/$PCUdKaiPwWlLp1wi8Tbz3MRhHBHLytShkdfH/orQz1C";

  boot.kernelModules = [
    "ipmi_si"
    "ipmi_devintf"
  ];

  boot.extraModulePackages = lib.optional (lib.versionOlder config.boot.kernelPackages.kernel.version "5.6") config.boot.kernelPackages.wireguard;

  boot.kernelParams = [
    "slub_nomerge"
    "preempt=full"
    "intel_iommu=on"
    "amd_iommu=on"
    "iommu.passthrough=0"
    "iommu.strict=1"
    "cgroup_favordynmods=false"
  ];

  boot.kernel.sysctl = {
    "kernel.hung_task_warnings" = -1;
    "kernel.printk" = 0;
    "net.ipv4.neigh.default.gc_thresh3" = 16384;
    "net.ipv6.neigh.default.gc_thresh3" = 16384;
  };

  boot.extraModprobeConfig = ''
    options ixgbe allow_unsupported_sfp=1
    # Mitigate CVE-2026-31431 by refusing algif_aead module loads.
    install algif_aead ${pkgs.coreutils}/bin/false
  '';

  boot.zfs.moduleParams.zfs."zfs_bclone_enabled" = lib.mkDefault 0;

  environment.interactiveShellInit = ''
    alias arcstat='arcstat -f time,hits,miss,mtxmis,grow,need,c,size,free'
  '';

  environment.systemPackages = with pkgs; [
    bpftrace
    dmidecode
    # Constantly broken
    # ipmicfg
    lm_sensors
    pciutils
    smartmontools
    usbutils
    iotop
    ledmon
    git
    ethtool
    kexec-tools

    # debug stuff
    # config.boot.kernelPackages.bcc
    dool
    strace

    wireguard-tools
  ];

  # to be able to include ipmicfg
  nixpkgs.config.allowUnfree = true;

  os.channel-registration.enable = false;

  networking = {
    firewall.checkReversePath = false;

    firewall.protectedRules =
      let
        nodeCfg = confMachine;
        managementNetworks = map (
          net: "${net.address}/${toString net.prefix}"
        ) confData.vpsadmin.networks.management.ipv4;
      in
      [
        {
          protocol = "tcp";
          ports = [ config.services.goresheat.port ];
          allowedIPv4Ranges = [
            "172.16.107.0/24"
            proxyPrg.addresses.primary.address
          ];
          comment = "goresheat";
        }
        {
          protocol = "tcp";
          portRanges = [
            {
              from = 10000;
              to = 20000;
            }
          ];
          allowedIPv4Ranges = managementNetworks;
          comment = "vpsadmin-send-recv";
        }
      ]
      ++ lib.optional (lib.hasAttr "vpsadmin-console" nodeCfg.services) {
        protocol = "tcp";
        ports = [ nodeCfg.services.vpsadmin-console.port ];
        allowedIPv4Ranges = [ "172.16.9.140" ];
        comment = "vpsadmin-console";
      };
  };

  services.zfs.autoScrub.enable = false;

  services.nfs.server = {
    enable = true;
    nfsd.port = 2049;
    mountdPort = 20048;
    statdPort = 662;
    lockdPort = 32769;
  };

  osctld.settings = {
    debug = true;
    send_receive = {
      send_mbuffer = {
        block_size = "128k";
        buffer_size = "512M";
        start_writing_at = 5;
      };
      receive_mbuffer = {
        block_size = "128k";
        buffer_size = "1024M";
        start_writing_at = 80;
      };
    };
  };

  osctl.oomd = lib.mkIf (confMachine.node.role == "hypervisor") {
    enable = true;
    settings = {
      verbose = true;
      interval = 5;
      load_enable = true;
      load_multiplier = 2.0;
      restart_after_seconds = 90;
      stop_after_seconds = 600;
      restart_unknown_expiry_seconds = 30;
      rtnl_diagnostics.enable = true;
      rtnl_watchdog = {
        enable = false;
        latency_threshold_ms = 1000;
        sustain_seconds = 30;
        pending_seconds = 30;
      };
    };
  };

  # Workaround for a bug in kernel which causes node_exporter to get stuck
  # while reading power info from /sys.
  #
  # This is known to happen on node21.prg and node22.prg.
  #
  # /proc/pid/stack reads as:
  # [<0>] show_power+0x34/0x100 [acpi_power_meter]
  # [<0>] dev_attr_show+0x19/0x40
  # [<0>] sysfs_kf_seq_show+0xbe/0x160
  # [<0>] seq_read_iter+0x11c/0x4b0
  # [<0>] new_sync_read+0x115/0x1a0
  # [<0>] vfs_read+0x14b/0x1a0
  # [<0>] ksys_read+0x5f/0xe0
  # [<0>] do_syscall_64+0x33/0x40
  # [<0>] entry_SYSCALL_64_after_hwframe+0x44/0xa9
  #
  # Related to these paths:
  #   /sys/class/hwmon/hwmon9
  #   /sys/bus/acpi/drivers/power_meter
  #   /sys/devices/LNXSYSTM:00/LNXSYBUS:00/ACPI000D:00
  #
  services.prometheus.exporters.node.disabledCollectors = [ "hwmon" ];

  services.goresheat = {
    enable = true;
    port = confMachine.services.goresheat.port;
    url = "https://goresheat.vpsfree.cz/${confMachine.host.fqdn}";
  };

  services.openssh = {
    openFirewall = false;
    extraConfig = ''
      Match Address 172.16.0.0/12
        PasswordAuthentication yes
        PermitRootLogin yes
    '';
  };

  osctl.exportfs.enable = true;

  vpsadmin.nodectld = {
    enable = true;
    settings = {
      vpsadmin = {
        transaction_public_key = pkgs.writeText "transaction.key" ''
          -----BEGIN PUBLIC KEY-----
          MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA3NbZREAR9D/24C4NK99s
          ZXfOXWXRRhwo2PFAqAeCrKD5ptZqgr4MBXPCvIhS+FgEMl5EEHqroanSYiT1M+X0
          Kn+2qXJuff+ePe3iiihjxhLxn0WxC5HI5aEigOhSfKNWnH71brMZwN6CIhrb0muh
          dEQ6CjpdRXAbP497HcnCoZ5GmWLxKrIw526aoimU3M+MoSnDvZ5eAxuXHnEVpvXc
          guSgWMYhcMTJnWUnyZR4RwmUEFSiWQ1TvjsxG94zCfr/sUtC3DrOJYqC3YPGnIhJ
          VEu0Ub2NW/uSKVhtlGGCXqhW8HCtd9+VXrpna2x6GZlLvcEMfNuMD6UJqmsfI18W
          HwIDAQAB
          -----END PUBLIC KEY-----
        '';
      };
    };
  };

  system.secretsDir = "/secrets/nodes/images/${confMachine.host.fqdn}/secrets";

  system.storeOverlaySize = "10G";

  services.irqbalance.enable = true;

  services.rtnl-watchdog.enable = true;

  services.haveged.enable = true;

  services.ebpf-livepatch.enable = true;
}
