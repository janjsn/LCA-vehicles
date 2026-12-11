function [embodied, operational, infrastructure, total] = get_annual_midpoint_impacts(state, cat_idx)
% Annual passenger-car environmental flows, in category units per year.
% Manuscript sections 2.1-2.3: first registration is a proxy for production.
% Carculator intensities are per vehicle-kilometre (vkm).
% Manufacturing: new-car intensity * lifetime vkm * new registrations.
% Use and road infrastructure: stock intensity * annual vkm * stock size.
% Maintenance and EoL are excluded, as in Figure 4's three-stage boundary.
% This function does not apply normalization or allocation factors.

vkm_per_year = 12000;
lifetime_km = 200000;

n_cars_total = 0;
n_new_cars = 0;
for at = 1:numel(state.VehicleArchetype)
    archetype = state.VehicleArchetype(at);
    n_cars_total = n_cars_total + sum(archetype.number_of_cars_from_year);
    is_new = archetype.year_cars_produced == state.year;
    n_new_cars = n_new_cars + sum(archetype.number_of_cars_from_year(is_new));
end

embodied = 0;
if n_new_cars > 0
    new = state.Midpoint_impacts_new_cars(cat_idx);
    embodied = (new.value_glider + new.value_powertrain + ...
        new.value_energy_storage) * lifetime_km * n_new_cars;
end

operational = 0;
infrastructure = 0;
if n_cars_total > 0
    stock = state.Midpoint_impacts(cat_idx);
    operational = (stock.value_direct_exhaust + stock.value_energy_chain + ...
        stock.value_direct_non_exhaust) * vkm_per_year * n_cars_total;
    infrastructure = stock.value_road * vkm_per_year * n_cars_total;
end

total = operational + embodied + infrastructure;
end
