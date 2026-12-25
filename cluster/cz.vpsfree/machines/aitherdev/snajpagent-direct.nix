{
  workspaceName,
  selectionMenu,
  rolePresets ? false,
}:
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
  # Direct workers use the same model and effort for private IRC replies.
  daybreakModels =
    if !rolePresets then
      [ ]
    else
      [
        (sol // { model = "gpt-6.1-sol"; })
        {
          model = "gpt-6-astra";
          efforts = [ "xhigh" ];
        }
      ];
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
      (gateway // { models = gateway.models ++ [ sol ] ++ daybreakModels; })
      (
        subscription
        // {
          models =
            subscription.models
            ++ [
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
            ]
            ++ daybreakModels;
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
