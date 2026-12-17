{ workspaceName, selectionMenu }:
let
  profiles = selectionMenu.profiles;
  gateway = builtins.head profiles;
  subscription = builtins.elemAt profiles 1;
  sol = {
    model = "gpt-6-sol";
    efforts = [
      "high"
      "xhigh"
    ];
  };
in
{
  schema = 1;
  workspace_name = workspaceName;
  selection_menu = {
    initial = {
      provider = "openai";
      model = "gpt-6-luna";
      effort = "low";
    };
    profiles = [
      (gateway // { models = gateway.models ++ [ sol ]; })
      (
        subscription
        // {
          models = subscription.models ++ [
            sol
            {
              model = "gpt-6.2-sol";
              efforts = [
                "high"
                "xhigh"
              ];
            }
            {
              model = "gpt-6.3-astra";
              efforts = [ "xhigh" ];
            }
          ];
        }
      )
    ];
  };
  gateway_selection_menu = {
    inherit (selectionMenu) initial;
    profiles = [
      gateway
      (
        subscription
        // {
          models = subscription.models ++ [
            (
              sol
              // {
                efforts = [
                  "low"
                  "high"
                  "xhigh"
                ];
              }
            )
          ];
        }
      )
    ];
  };
  fallback = {
    daybreak = true;
    effort = "original";
    model = sol.model;
  };
}
