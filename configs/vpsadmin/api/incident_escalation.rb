IncidentEscalation.configure do
  rule :oomd do
    labels en: 'VPS memory-pressure incidents', cs: 'Incidenty přetížení paměti VPS'
    limits warning: 3, stop: 10
    templates warning: :vps_memory_pressure_warning,
              stopped: :vps_memory_pressure_stopped
    applies_if do |ctx|
      !ctx.source[:key].nil? && !ctx.source[:node_id].nil? &&
        ctx.source[:node_id] == ctx.vps[:node_id] &&
        ((ctx.report[:codename] == 'oomd' && ctx.source[:kind] == 'node_vps_event' &&
          %w[restart stop].include?(ctx.source[:action])) ||
         (ctx.report[:codename] == 'rtnl_latency' && ctx.source[:kind] == 'node_oomd_evidence' &&
          ctx.source[:action] == 'none'))
    end
  end
end
