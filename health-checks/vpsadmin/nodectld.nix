{
  machineCommands = [
    {
      description = "Check that nodectld answers its local control socket";
      # Confctl retries failed checks but cannot interrupt a hung RPC.
      command = [
        "/run/current-system/sw/bin/timeout"
        "--kill-after=1s"
        "5s"
        "/run/current-system/sw/bin/nodectl"
        "ping"
      ];
      standardOutput.match = "pong\n";
    }
  ];
}
