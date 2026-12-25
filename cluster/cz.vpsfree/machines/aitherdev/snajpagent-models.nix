# The gateway and Codex subscription publish different model lists.
# Keep the gateway profile first. Private IRC replies use it on both routes.
let
  common = [
    "low"
    "medium"
    "high"
    "xhigh"
    "max"
  ];
  extended = common ++ [ "ultra" ];
  models =
    gateway:
    [
      {
        model = "gpt-6.3-astra";
        efforts = extended ++ (if gateway then [ "persistent" ] else [ ]);
      }
      {
        model = "gpt-6.2-astra";
        efforts = extended;
      }
      {
        model = "gpt-6.2-sol";
        efforts = extended;
      }
      {
        model = "gpt-6.1-terra";
        efforts = extended;
      }
      {
        model = "gpt-6.1-sol";
        efforts = extended;
      }
      {
        model = "gpt-6-astra";
        efforts = extended;
      }
      {
        model = "gpt-6-sol";
        efforts = extended;
      }
      {
        model = "gpt-6-luna";
        efforts = common;
      }
    ]
    ++ (
      if gateway then
        [
          {
            model = "gpt-5.6-sol";
            efforts = extended;
          }
          {
            model = "gpt-5.6-terra";
            efforts = extended;
          }
        ]
      else
        [ ]
    )
    ++ [
      {
        model = "gpt-5.6-luna";
        efforts = common;
      }
    ];
in
# New workers use the first entry. Keep earlier entries for their workers.
[
  {
    initial = (import ./dev-workspace-site.nix).snajpagentRuntime.new.selectionMenu.initial;
    profiles = [
      {
        provider = "codex-lb";
        models = models true;
      }
      {
        provider = "openai";
        models = models false;
      }
    ];
  }
]
