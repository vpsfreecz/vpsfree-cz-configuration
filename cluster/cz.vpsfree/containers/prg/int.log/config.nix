{
  config,
  pkgs,
  lib,
  confLib,
  confData,
  confMachine,
  ...
}:
with lib;
let
  rsyslogTcpPort = confMachine.services.rsyslog-tcp.port;
  rsyslogUdpPort = confMachine.services.rsyslog-udp.port;

  loggedAddresses = filter (a: a.metaConfig.logging.enable) (
    confLib.getAllAddressesOf config.cluster 4
  );

  allMachines = confLib.getClusterMachines config.cluster;

  possibleMachines = filter (m: isNull m.carrier) allMachines;

  loggedMachines = filter (m: m.metaConfig.logging.enable) possibleMachines;

  getAlias = host: "${host.name}${optionalString (!isNull host.location) ".${host.location}"}";

  vpsadminWebuiHosts = [
    "cz.vpsfree/vpsadmin/int.webui1"
    "cz.vpsfree/vpsadmin/int.webui2"
  ];

  syslogExporterHosts = listToAttrs (
    map (
      m:
      nameValuePair m.name {
        alias = getAlias m.metaConfig.host;
        fqdn = m.metaConfig.host.fqdn;
        os = m.metaConfig.spin;
        collectors = optional (elem m.name vpsadminWebuiHosts) "vpsadmin_webui";
      }
    ) loggedMachines
  );

  syslogExporterPort = confMachine.services.syslog-exporter.port;

  monitorings = filter (d: d.metaConfig.monitoring.isMonitor) possibleMachines;

  reloadRsyslog = ''
    kill -HUP `systemctl show --property MainPID --value syslog`
  '';
in
{
  imports = [
    ../../../../../environments/base.nix
    ../../../../../profiles/ct.nix
    ./log-reader.nix
  ];

  networking.firewall = {
    extraCommands = ''
      ### Management networks
      ${concatMapStringsSep "\n" (net: ''
        # Allow access from ${net.location} @ ${net.address}/${toString net.prefix}
        iptables -A nixos-fw -p tcp -s ${net.address}/${toString net.prefix} --dport ${toString rsyslogTcpPort} -j nixos-fw-accept
        iptables -A nixos-fw -p udp -s ${net.address}/${toString net.prefix} --dport ${toString rsyslogUdpPort} -j nixos-fw-accept
      '') confData.vpsadmin.networks.management.ipv4}

      ## DHCP networks
      ${concatMapStringsSep "\n" (net: ''
        # Allow access from ${net.location} @ ${net.address}/${toString net.prefix}
        iptables -A nixos-fw -p tcp -s ${net.address}/${toString net.prefix} --dport ${toString rsyslogTcpPort} -j nixos-fw-accept
        iptables -A nixos-fw -p udp -s ${net.address}/${toString net.prefix} --dport ${toString rsyslogUdpPort} -j nixos-fw-accept
      '') confData.vpsadmin.networks.management.dhcp}

      ### Individual machines
      ${concatMapStringsSep "\n" (a: ''
        # Allow access from ${a.metaConfig.host.fqdn} @ ${a.address}
        iptables -A nixos-fw -p tcp -s ${a.address} --dport ${toString rsyslogTcpPort} -j nixos-fw-accept
        iptables -A nixos-fw -p udp -s ${a.address} --dport ${toString rsyslogUdpPort} -j nixos-fw-accept
      '') loggedAddresses}

      # Prasiatko runs Debian outside confctl and forwards only over TCP.
      iptables -A nixos-fw -p tcp -s 37.205.15.53/32 --dport ${toString rsyslogTcpPort} -j nixos-fw-accept

      ### Syslog-exporter
      ${concatStringsSep "\n" (
        map (d: ''
          # Allow access to syslog-exporter from ${d.metaConfig.host.fqdn}
          iptables -A nixos-fw -p tcp -m tcp -s ${d.metaConfig.addresses.primary.address} --dport ${toString syslogExporterPort} -j nixos-fw-accept
        '') monitorings
      )}
    '';
  };

  services.rsyslogd = {
    enable = true;
    defaultConfig = mkForce ''
      # Legacy defaults apply to the local messages selector. The RainerScript
      # omfile action below needs its own creation properties. The exporter pipe
      # retains its separately managed ownership and permissions.
      $FileOwner root
      $FileGroup log-readers
      $FileCreateMode 0640
      $DirOwner root
      $DirGroup log-readers
      $DirCreateMode 0750
      $Umask 0027

      template(name="remote-log-file" type="string" string="/var/log/remote/%HOSTNAME%/log")

      ruleset(name="remote-file"){
        action(type="omfile" dynaFile="remote-log-file"
          fileOwner="root" fileGroup="log-readers" fileCreateMode="0640"
          dirOwner="root" dirGroup="log-readers" dirCreateMode="0750")
        call remote-pipe
      }

      ruleset(name="remote-pipe") {
        action(type="ompipe" Pipe="${config.services.prometheus.confExporters.syslog.settings.syslog_pipe}")
      }

      module(load="imtcp")
      input(type="imtcp" port="11514" ruleset="remote-file")

      module(load="imudp")
      input(type="imudp" port="11515" ruleset="remote-file")

      *.*             -/var/log/messages
      *.*             |${config.services.prometheus.confExporters.syslog.settings.syslog_pipe}
    '';
  };

  services.prometheus.confExporters.syslog = {
    enable = true;
    port = syslogExporterPort;
    settings = {
      hosts = syslogExporterHosts // {
        "cz.vpsfree/containers/prasiatko" = {
          alias = "prasiatko";
          fqdn = "prasiatko.int.vpsfree.cz";
          os = "debian";
          collectors = [ ];
        };
      };
    };
  };

  services.logrotate = {
    enable = true;
    settings = {
      nodes = {
        files = [
          "/var/log/remote/cz.vpsfree/nodes/*/*/log"

          # This file contains logs sent by svlogd from all nodes. They all
          # appear as if from localhost, the node fqdn is a part of the message...
          "/var/log/remote/localhost/log"
        ];
        frequency = "daily";
        rotate = 180;
        dateext = true;
        notifempty = true;
        nocompress = true;
        create = "0640 root log-readers";
        postrotate = reloadRsyslog;
      };

      machines = {
        files = [
          "/var/log/remote/cz.vpsfree/machines/*/log"
          "/var/log/remote/cz.vpsfree/machines/*/*/log"
        ];
        frequency = "monthly";
        rotate = 13;
        dateext = true;
        notifempty = true;
        nocompress = true;
        create = "0640 root log-readers";
        postrotate = reloadRsyslog;
      };

      containers = {
        files = [
          "/var/log/messages"
          "/var/log/remote/cz.vpsfree/containers/*/log"
          "/var/log/remote/cz.vpsfree/containers/*/*/log"
          "/var/log/remote/cz.vpsfree/vpsadmin/*/log"
        ];
        frequency = "monthly";
        rotate = 13;
        dateext = true;
        notifempty = true;
        nocompress = true;
        create = "0640 root log-readers";
        postrotate = reloadRsyslog;
      };

      others = {
        files = [
          # Mikrotik routers
          "/var/log/remote/MAI-*/log"
        ];
        frequency = "monthly";
        rotate = 13;
        dateext = true;
        notifempty = true;
        nocompress = true;
        create = "0640 root log-readers";
        maxsize = "512M";
        postrotate = reloadRsyslog;
      };
    };
  };

  system.stateVersion = "22.05";
}
