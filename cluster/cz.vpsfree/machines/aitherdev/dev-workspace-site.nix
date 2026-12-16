{
  hostName = "vpsfree-cz.workspace.aitherdev.int.vpsfree.cz";
  wildcardHost = "*.workspace.aitherdev.int.vpsfree.cz";
  aliases = [ "vpsfree-cz-workspace.aitherdev.int.vpsfree.cz" ];
  snajpagentRuntime = {
    enable = true;
    new = {
      workspaceName = "vpsfree-cz";
      workspaceRoot = "/home/aither/workspace/ai/vpsfree.cz";
      gatewayProvider = "codex-lb";
      gatewayTurns = "read";
      teamAuthority = {
        registry = "/home/aither/.config/dev-workspaces/registry.json";
        user_state_root = "/home/aither/.local/state/dev-workspaces";
        host_profile = "/home/aither/.local/state/dev-workspaces/profile";
        authority_dir = "/run/user/1000/dev-workspaces/vpsfree-cz/authority";
      };
    };
  };
}
