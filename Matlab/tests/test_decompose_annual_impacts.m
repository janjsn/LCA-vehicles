function tests = test_decompose_annual_impacts
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = path;
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))),'src'));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function testPureFleetGrowth(tc)
% All intensities and mixes unchanged; fleet and registrations double.
OS.State(1) = fixture(2000,[8 2; 0 0],[2 0; 0 0],1);
OS.State(2) = fixture(2023,[16 4; 0 0],[4 0; 0 0],1);
[T,D] = decompose_annual_impacts(OS,2000,2023,2);
verifyEqual(tc,T.FleetSize,T.Change,'RelTol',1e-12);
verifyEqual(tc,T{:,{'RenewalRate','PowertrainMix','SizeMix','WithinArchetypeIntensity'}},zeros(4,4),'AbsTol',1e-8);
verifyEqual(tc,D.coalitions,32);
end

function testPureRenewal(tc)
OS.State(1) = fixture(2000,[8 2; 0 0],[2 0; 0 0],1);
OS.State(2) = fixture(2023,[8 2; 0 0],[4 0; 0 0],1);
T = decompose_annual_impacts(OS,2000,2023,2);
verifyEqual(tc,T.RenewalRate,T.Change,'AbsTol',1e-8);
verifyEqual(tc,T.Change(2:3),[0;0],'AbsTol',1e-8);
end

function testPureIntensity(tc)
OS.State(1) = fixture(2000,[8 2; 0 0],[2 0; 0 0],1);
OS.State(2) = fixture(2023,[8 2; 0 0],[2 0; 0 0],2);
T = decompose_annual_impacts(OS,2000,2023,2);
verifyEqual(tc,T.WithinArchetypeIntensity,T.Change,'RelTol',1e-12);
end

function testInteractionAndAbsentGroups(tc)
OS.State(1) = fixture(2000,[8 2; 0 0],[2 0; 0 0],1);
OS.State(2) = fixture(2023,[4 3; 6 7],[1 2; 3 1],0.8);
for order = {'powertrain-first','size-first'}
    [T,D] = decompose_annual_impacts(OS,2000,2023,2,order{1});
    verifyEqual(tc,sum(T{:,8:12},2),T.Change,'RelTol',1e-10);
    verifyEqual(tc,T.Change(4),sum(T.Change(1:3)),'RelTol',1e-10);
    verifyGreaterThan(tc,sum(D.intensity_fallback_counts(:)),0);
    verifyEqual(tc,T.RenewalRate(2:3),[0;0],'AbsTol',1e-8);
end
end

function testZeroRegistrations(tc)
OS.State(1) = fixture(2000,[8 2; 0 0],[0 0; 0 0],1);
OS.State(2) = fixture(2023,[4 3; 6 7],[1 2; 3 1],1);
T = decompose_annual_impacts(OS,2000,2023,2);
verifyEqual(tc,T.Start(1),0);
verifyEqual(tc,T.Change,sum(T{:,8:12},2),'RelTol',1e-10);
end

function state = fixture(year,stock,new,tech)
% Two powertrains, two sizes, two cohorts. Aggregate by direct sums.
state.year = year;
state.VehicleArchetype = struct([]);
totalStock = sum(stock(:)); totalNew = sum(new(:));
fields = {'value_glider','value_powertrain','value_energy_storage', ...
    'value_direct_exhaust','value_energy_chain','value_direct_non_exhaust','value_road'};
base = [2 1 3 5 2 1 4];
for f=1:numel(fields)
    avg.(fields{f}) = 0;
    avgNew.(fields{f}) = 0;
end
avg.id=2; avgNew.id=2;
a=0; pnames={'ICEV-g','BEV'}; snames={'Small','Large'};
for p=1:2
    for s=1:2
        a=a+1;
        ar.powertrain=pnames{p}; ar.size=snames{s};
        ar.year_cars_produced=[year-1 year];
        ar.number_of_cars_from_year=[stock(p,s)-new(p,s),new(p,s)];
        imp.id=2;
        for f=1:numel(fields)
            v=base(f)*(p+s)*tech;
            imp.(fields{f})=[v v];
            avg.(fields{f})=avg.(fields{f})+v*stock(p,s)/totalStock;
            if totalNew>0, avgNew.(fields{f})=avgNew.(fields{f})+v*new(p,s)/totalNew; end
        end
        ar.Midpoint_impacts_SSP2_NPi=[imp imp];
        state.VehicleArchetype(a)=ar;
    end
end
state.Midpoint_impacts=[avg avg];
state.Midpoint_impacts_new_cars=[avgNew avgNew];
end
