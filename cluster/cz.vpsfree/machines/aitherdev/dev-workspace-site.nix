{
  hostName = "vpsfree-cz.workspace.aitherdev.int.vpsfree.cz";
  wildcardHost = "*.workspace.aitherdev.int.vpsfree.cz";
  aliases = [ "vpsfree-cz-workspace.aitherdev.int.vpsfree.cz" ];
  snajpagentRuntime = {
    enable = true;
    new = {
      # The user profile retains these applications. Authorize only
      # the tested predecessor builds and their detached successor.
      update = {
        target = "/nix/store/380vmhlnchn8yccrsh7c298y1559ggv1-dev-workspace-0.2.0";
        sources = [
          "/nix/store/40q9a05xqbvpgbfgwdc6q550ij9cxvjb-dev-workspace-0.2.0"
          "/nix/store/3kpq3gnycdh5k0r1zm49ka3ljcl0gaia-dev-workspace-0.2.0"
          "/nix/store/d321b6087vp2vsy6ahz0l1qf9rphnr45-dev-workspace-0.2.0"
          "/nix/store/93zs10cj956z5gigm1yri8df1mvbg340-dev-workspace-0.2.0"
          "/nix/store/2n3fyy3g4k3lsp299q1k6iy11jx290zw-dev-workspace-0.2.0"
          "/nix/store/dkkwmcsh9ain01vlxdsy0qi27pn874xf-dev-workspace-0.2.0"
          "/nix/store/2rl1zs8jcnykmrfhlbrm3xswiwsp26id-dev-workspace-0.2.0"
          "/nix/store/33jirlakxr7wb791zx95mij0qz89nhig-dev-workspace-0.2.0"
          "/nix/store/2r7i1sjy1kxjpp5c62l7s24cja6qicpx-dev-workspace-0.2.0"
          "/nix/store/ac6dwbw1yi3sy9f72iqrnmbipmjjggia-dev-workspace-0.2.0"
          "/nix/store/n3qgx5cx4szpx7rg25qc2whwlkbla6bh-dev-workspace-0.2.0"
          "/nix/store/p663rysj7s7b08fvkn3a3q6km4f5hxnm-dev-workspace-0.2.0"
          "/nix/store/gz7qwj308idwk579abg2653832i15a5n-dev-workspace-0.2.0"
          "/nix/store/87bqk5932yicjr4bzgvr0f5ss7ldil86-dev-workspace-0.2.0"
          "/nix/store/w8gclyp3g89l9sizghizbm18jg121kq5-dev-workspace-0.2.0"
          "/nix/store/wy7ps27rpnimcnfir8lc5jk9indsyjnq-dev-workspace-0.2.0"
          "/nix/store/qmw2w3rnaryf5dz61b7r511pybdlnfbg-dev-workspace-0.2.0"
          "/nix/store/x8978284fdln5j3kqhbghqf9sk7arfdv-dev-workspace-0.2.0"
          "/nix/store/a0l5d33q95pk7gv0yrqyr3sj8vg9kr70-dev-workspace-0.2.0"
          "/nix/store/jv39kagl99x28k72yykbw4zwwal0mj0q-dev-workspace-0.2.0"
          "/nix/store/2bkjg9bh9dfzmmins2n0pdiy4dg467mv-dev-workspace-0.2.0"
          "/nix/store/il5nkd6b06ryj5glap69aqfjpqp4qa8n-dev-workspace-0.2.0"
          "/nix/store/wwvmwcp9jkw10pb1fjaxki9mgnm5dlmq-dev-workspace-0.2.0"
          "/nix/store/8zry79r7vcvdn0dgvnc6mcl9m956czrs-dev-workspace-0.2.0"
          "/nix/store/njiv2qhm637mb245lnvrsjgy7dq5myy6-dev-workspace-0.2.0"
          "/nix/store/7s8l0nvxjxpvv0z6l1ml3cpy9nibdzhd-dev-workspace-0.2.0"
          "/nix/store/w8fwxkcqgq4ddf7gsadpf527yfs8lb0s-dev-workspace-0.2.0"
          "/nix/store/py2s5pgb1q10y2w7zbal0z9l2lxhai1a-dev-workspace-0.2.0"
          "/nix/store/33y23l42hg643qa7qjsjlh8hvhakapl2-dev-workspace-0.2.0"
        ];
      };
      workspaceName = "vpsfree-cz";
      workspaceRoot = "/home/aither/workspace/ai/vpsfree.cz";
      gatewayProvider = "codex-lb";
      gatewayTurns = "write";
      goalField = true;
      goalWrite = true;
      goalPolicy = true;
      teamAuthority = {
        registry = "/home/aither/.config/dev-workspaces/registry.json";
        user_state_root = "/home/aither/.local/state/dev-workspaces";
        host_profile = "/home/aither/.local/state/dev-workspaces/profile";
        authority_dir = "/run/user/1000/dev-workspaces/vpsfree-cz/authority";
      };
      selectionMenu = {
        initial = {
          provider = "codex-lb";
          model = "gpt-6.3-astra";
          effort = "low";
        };
        fallback = {
          model = "gpt-6-luna";
          effort = "low";
          daybreak = true;
        };
        profiles = [
          {
            provider = "codex-lb";
            models = [
              {
                model = "gpt-6.3-astra";
                efforts = [
                  "low"
                  "xhigh"
                ];
              }
              {
                model = "gpt-6.2-sol";
                efforts = [
                  "high"
                  "xhigh"
                ];
              }
            ];
          }
          {
            provider = "openai";
            models = [
              {
                model = "gpt-6-luna";
                efforts = [ "low" ];
              }
            ];
          }
        ];
      };
    };
  };
}
