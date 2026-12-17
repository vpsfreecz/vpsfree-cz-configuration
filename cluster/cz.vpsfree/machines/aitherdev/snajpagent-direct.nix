{ workspaceName, selectionMenu }:
let
  profiles = selectionMenu.profiles;
  subscription = builtins.elemAt profiles 1;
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
      (builtins.head profiles)
      (
        subscription
        // {
          models = subscription.models ++ [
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
}
