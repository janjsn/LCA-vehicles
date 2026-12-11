function value = get_operational_impact_per_vkm(impact)
% Common operational contribution for a midpoint or endpoint impact record.
% Excludes manufacturing, maintenance, end-of-life and road infrastructure.
value = impact.value_direct_exhaust + impact.value_energy_chain + ...
    impact.value_direct_non_exhaust;
end
