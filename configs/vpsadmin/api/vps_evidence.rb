VpsEvidence.configure do
  signal :rtnl_latency,
         window_seconds: 86_400,
         threshold_seconds: 300,
         repeat_seconds: 86_400,
         freshness_seconds: 30
end
