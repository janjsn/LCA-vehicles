function [results, diagnostics] = decompose_annual_impacts(OS, year0, year1, category_ids, mix_order)
% Exact five-factor Shapley decomposition of annual midpoint flows.
% [T,D] = decompose_annual_impacts(OS,2000,2023,1:19)
% [T,D] = decompose_annual_impacts(OS,2000,2023,[24 25 29:42])
% Optional mix_order: 'powertrain-first' (default) or 'size-first'.
% All output impacts are absolute category units/year, not PB-normalized.
% Manufacturing uses new cars x 200000 lifetime vkm; operation and roads
% use fleet stock x 12000 annual vkm, matching get_annual_midpoint_impacts.
% Maintenance/EoL excluded. This is descriptive attribution, not causality.
% Intensity changes include age/cohort composition within each archetype.
% Counterfactuals with absent groups use the other endpoint's observed
% conditional mix/intensity; no new LCA estimates are generated.

if nargin < 2 || isempty(year0), year0 = 2000; end
if nargin < 3 || isempty(year1), year1 = 2023; end
if nargin < 4 || isempty(category_ids), category_ids = 1:19; end
if nargin < 5 || isempty(mix_order), mix_order = 'powertrain-first'; end
mix_order = validatestring(mix_order, {'powertrain-first','size-first'});
validateattributes(year0, {'numeric'}, {'scalar','integer','finite'});
validateattributes(year1, {'numeric'}, {'scalar','integer','finite','>',year0});
categories = get_midpoint_categories();
validateattributes(category_ids, {'numeric'}, {'vector','integer','positive','<=',numel(categories)});
category_ids = category_ids(:).';
assert(numel(unique(category_ids)) == numel(category_ids), 'Duplicate category IDs.');
years = [OS.State.year];
i0 = find(years == year0);
i1 = find(years == year1);
assert(isscalar(i0) && isscalar(i1), 'Each requested year must occur exactly once.');
states = OS.State([i0 i1]);
A0 = states(1).VehicleArchetype;
A1 = states(2).VehicleArchetype;
powertrains = unique([{A0.powertrain}, {A1.powertrain}], 'stable');
sizes = unique([{A0.size}, {A1.size}], 'stable');
P = numel(powertrains); S = numel(sizes); C = numel(category_ids);
assert(P > 0 && S > 0, 'No archetypes found.');
% Population index 1=new registrations, 2=stock. Phase 1=manufacturing,
% phase 2=operation, phase 3=infrastructure. Final index is endpoint year.
counts = zeros(P,S,2,2);
intensity = zeros(P,S,C,3,2);
distance = [200000,12000,12000];
observed = zeros(C,3,2);
for t = 1:2
    state = states(t);
    archetypes = state.VehicleArchetype;
    seen = false(P,S);
    for a = 1:numel(archetypes)
        ar = archetypes(a);
        p = find(strcmp(powertrains, ar.powertrain));
        s = find(strcmp(sizes, ar.size));
        assert(~seen(p,s), 'Duplicate powertrain-size archetype.');
        seen(p,s) = true;
        n = ar.number_of_cars_from_year(:);
        cohort = ar.year_cars_produced(:);
        assert(numel(n) == numel(cohort) && all(isfinite(n)) && all(n >= 0), ...
            'Invalid cohort counts or count/year length mismatch.');
        assert(all(isfinite(cohort)) && numel(unique(cohort)) == numel(cohort), ...
            'Invalid or duplicate cohort years.');
        assert(~any(n(cohort > state.year) > 0), 'Positive stock in future cohorts.');
        new = cohort == state.year;
        N = sum(n); R = sum(n(new));
        counts(p,s,1,t) = R;
        counts(p,s,2,t) = N;
        if N == 0, continue; end
        for c = 1:C
            id = category_ids(c);
            assert(numel(ar.Midpoint_impacts_SSP2_NPi) >= id && ...
                numel(state.Midpoint_impacts) >= id, ...
                'Requested category is absent from the model.');
            imp = ar.Midpoint_impacts_SSP2_NPi(id);
            assert(imp.id == state.Midpoint_impacts(id).id, 'Category ID mismatch.');
            manufacturing = fieldVector(imp,'value_glider',n) + ...
                fieldVector(imp,'value_powertrain',n) + ...
                fieldVector(imp,'value_energy_storage',n);
            operation = fieldVector(imp,'value_direct_exhaust',n) + ...
                fieldVector(imp,'value_energy_chain',n) + ...
                fieldVector(imp,'value_direct_non_exhaust',n);
            road = fieldVector(imp,'value_road',n);
            if R > 0
                intensity(p,s,c,1,t) = weightedMean(manufacturing,n,new & n>0);
            end
            intensity(p,s,c,2,t) = weightedMean(operation,n,n>0);
            intensity(p,s,c,3,t) = weightedMean(road,n,n>0);
        end
    end
    for c = 1:C
        [emb,ops,road] = get_annual_midpoint_impacts(state,category_ids(c));
        observed(c,:,t) = [emb,ops,road];
    end
end

% Factorization: N * (R/N for manufacturing) * primary mix *
% conditional secondary mix * archetype-specific impact per vkm * distance.
% Five drivers: N, R/N, powertrain, size, within-archetype intensity.
fleet = reshape(sum(sum(counts(:,:,2,:),1),2),1,2);
registrations = reshape(sum(sum(counts(:,:,1,:),1),2),1,2);
assert(all(fleet > 0), 'Fleet size must be positive at both endpoints.');
renewal = registrations ./ fleet;
primary = cell(1,2); conditional = cell(1,2);
for pop = 1:2
    x = reshape(counts(:,:,pop,:),P,S,2);
    if strcmp(mix_order,'size-first'), x = permute(x,[2 1 3]); end
    [primary{pop},conditional{pop}] = factorMix(x);
end

% For absent archetypes the intensity is not identified from that year's
% vehicles. Hold it at the other observed endpoint; both absent stays 0.
population = [1 2 2];
fallback = zeros(3,2);
for phase = 1:3
    pop = population(phase);
    for t = 1:2
        absent = counts(:,:,pop,t)==0 & counts(:,:,pop,3-t)>0;
        fallback(phase,t) = nnz(absent);
        for p = 1:P
            for s = 1:S
                if absent(p,s)
                    intensity(p,s,:,phase,t) = intensity(p,s,:,phase,3-t);
                end
            end
        end
    end
end

% Evaluate all 2^5 subsets. Bits pick year1 instead of year0 for each factor.
K = 5;
V = zeros(C,3,2^K);
for mask = 0:2^K-1
    sel = ones(1,K);
    for d = 1:K, sel(d) = 1 + bitget(mask,d); end
    for phase = 1:3
        pop = population(phase);
        scale = fleet(sel(1)) * distance(phase);
        if phase == 1, scale = scale * renewal(sel(2)); end
        if strcmp(mix_order,'powertrain-first')
            joint = primary{pop}(:,sel(3)) .* conditional{pop}(:,:,sel(4));
        else
            joint = (primary{pop}(:,sel(4)) .* conditional{pop}(:,:,sel(3))).';
        end
        for c = 1:C
            I = intensity(:,:,c,phase,sel(5));
            term = joint .* I;
            V(c,phase,mask+1) = scale * sum(term(:));
        end
    end
end

assertClose(V(:,:,1),observed(:,:,1),'Start-year reconstruction');
assertClose(V(:,:,end),observed(:,:,2),'End-year reconstruction');

% Exact Shapley weights: |S|! (K-|S|-1)! / K!.
phi = zeros(C,3,K);
for d = 1:K
    for mask = 0:2^K-1
        if bitget(mask,d), continue; end
        k = 0;
        for j = 1:K, k = k + bitget(mask,j); end
        w = factorial(k)*factorial(K-k-1)/factorial(K);
        next = bitset(mask,d,1);
        phi(:,:,d) = phi(:,:,d) + w*(V(:,:,next+1)-V(:,:,mask+1));
    end
end
delta = V(:,:,end)-V(:,:,1);
assertClose(sum(phi,3),delta,'Shapley closure',sum(abs(phi),3)+abs(delta));
% Explicitly report three phases plus total; never sum different categories.
phase_names = {'Manufacturing','Operation','Infrastructure','Total'};
nrows = 4*C;
category_id = zeros(nrows,1); category = cell(nrows,1); unit = cell(nrows,1);
phase = cell(nrows,1); start_value = zeros(nrows,1); end_value = start_value;
effects = zeros(nrows,K);
for c = 1:C
    for q = 1:4
        row = (c-1)*4+q;
        category_id(row) = category_ids(c);
        category{row} = categories(category_ids(c)).name;
        unit{row} = [categories(category_ids(c)).unit '/yr'];
        phase{row} = phase_names{q};
        if q < 4
            start_value(row) = V(c,q,1);
            end_value(row) = V(c,q,end);
            effects(row,:) = reshape(phi(c,q,:),1,K);
        else
            start_value(row) = sum(V(c,:,1));
            end_value(row) = sum(V(c,:,end));
            effects(row,:) = reshape(sum(phi(c,:,:),2),1,K);
        end
    end
end
change = end_value-start_value;
residual = change-sum(effects,2);
assertClose(sum(effects,2),change,'Output table closure', ...
    abs(start_value)+abs(end_value)+sum(abs(effects),2));
results = table(category_id,category,unit,phase,start_value,end_value,change, ...
    effects(:,1),effects(:,2),effects(:,3),effects(:,4),effects(:,5),residual, ...
    'VariableNames',{'CategoryID','Category','Unit','Phase','Start','End','Change', ...
    'FleetSize','RenewalRate','PowertrainMix','SizeMix','WithinArchetypeIntensity','Residual'});
diagnostics = struct('years',[year0 year1],'mix_order',mix_order, ...
    'fleet',fleet,'new_registrations',registrations,'renewal_rate',renewal, ...
    'intensity_fallback_counts',fallback,'phase_names',{phase_names(1:3)}, ...
    'observed_flows',observed,'category_ids',category_ids, ...
    'coalitions',2^K,'max_abs_residual',max(abs(residual)));
end

function x = fieldVector(imp,name,n)
x = imp.(name)(:);
assert(numel(x)==numel(n),'Impact vector does not align with cohort counts.');
end

function value = weightedMean(x,n,mask)
assert(any(mask),'Cannot average an empty population.');
assert(all(isfinite(x(mask))),'Non-finite intensity for an occupied cohort.');
value = sum(x(mask).*n(mask))/sum(n(mask));
end

function [primary,conditional] = factorMix(x)
% x(primary group, secondary group, endpoint)
[A,B,~] = size(x);
primary = zeros(A,2);
conditional = zeros(A,B,2);
group = reshape(sum(x,2),A,2);
total = sum(group,1);
for t = 1:2
    if total(t)>0, primary(:,t) = group(:,t)/total(t); end
    for a = 1:A
        if group(a,t)>0, conditional(a,:,t) = x(a,:,t)/group(a,t); end
    end
end
for t = 1:2
    if total(t)==0 && total(3-t)>0, primary(:,t) = primary(:,3-t); end
    for a = 1:A
        if group(a,t)==0 && group(a,3-t)>0
            conditional(a,:,t) = conditional(a,:,3-t);
        end
    end
end
end

function assertClose(actual,expected,label,scale)
if nargin < 4, scale = max(abs(actual),abs(expected)); end
assert(all(isfinite(actual(:))) && all(isfinite(expected(:))), ...
    '%s: non-finite value.',label);
% Use a relative tolerance with a tiny floor; valid also for small categories.
tol = 1e-9*max(scale,realmin);
assert(all(abs(actual(:)-expected(:)) <= tol(:)), ...
    '%s failed; inspect category mapping and cached state averages.',label);
end
