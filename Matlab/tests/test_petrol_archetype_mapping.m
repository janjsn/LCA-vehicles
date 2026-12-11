function tests = test_petrol_archetype_mapping
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = path;
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))),'src'));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function testRegistrationFuelMapping(tc)
A = get_vehicle_archetypes();
pt = {A.powertrain};
fuel = {A.powertrain_Rousseau_string};
verifyEqual(tc,numel(A),90);
verifyEqual(tc,[A.id_archetype],1:90);
isPetrol = strcmp(fuel,'01 - Bensin');
verifyEqual(tc,isPetrol,strcmp(pt,'ICEV-p'));
verifyEqual(tc,nnz(isPetrol),10);
verifyTrue(tc,all(strcmp(fuel(strcmp(pt,'ICEV-g')),'N/A')));
verifyEqual(tc,strcmp(fuel,'02 - Diesel'),strcmp(pt,'ICEV-d'));
verifyEqual(tc,strcmp(fuel,'05 - Elektrisk'),strcmp(pt,'BEV'));
verifyEqual(tc,strcmp(fuel,'07 - Bensin hybrid'),ismember(pt,{'HEV-p','PHEV-p'}));
verifyEqual(tc,strcmp(fuel,'08 - Diesel hybrid'),ismember(pt,{'HEV-d','PHEV-d'}));
end
