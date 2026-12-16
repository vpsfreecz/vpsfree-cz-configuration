{
  hostName = "vpsfree-cz.workspace.aitherdev.int.vpsfree.cz";
  wildcardHost = "*.workspace.aitherdev.int.vpsfree.cz";
  aliases = [ "vpsfree-cz-workspace.aitherdev.int.vpsfree.cz" ];
  # Wire this declaration in config.nix with the reviewed devWorkspace channel input.
  snajpagentRuntime = {
    enable = false;
    new = {
      workspaceName = "vpsfree-cz";
      workspaceRoot = "/home/aither/workspace/ai/vpsfree.cz";
      gatewayProvider = "codex-lb";
      teamAuthority = {
        registry = "/home/aither/.config/dev-workspaces/registry.json";
        user_state_root = "/home/aither/.local/state/dev-workspaces";
        host_profile = "/home/aither/.local/state/dev-workspaces/profile";
        authority_dir = "/run/user/1000/dev-workspaces/vpsfree-cz/authority";
      };
    };
  };
}
