function tests = test_regionalized_epc_and_operational
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
    testCase.TestData.originalPath = path;
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end

function teardownOnce(testCase)
    path(testCase.TestData.originalPath);
end

function testRegionalCategorySelection(testCase)
    f = get_normalization_factors_EF_UE();
    cats = get_midpoint_categories();
    verifyEqual(testCase, numel(f.included_ids), 14);
    verifyEqual(testCase, f.included_ids, [24 25 29 31 32 33 34 35 36 38 39 40 41 42]);
    verifyEqual(testCase, cats(38).name, 'material resources: metals/minerals EF');
    verifyEqual(testCase, cats(30).name, 'energy resources: non-renewable EF');
    verifyEqual(testCase, cats(37).name, 'land use EF');
    verifyTrue(testCase, all(f.PB_norway_UE(f.included_ids) > 0));
end

function testActualReferenceCapacities(testCase)
    f = get_normalization_factors_EF_UE();
    ids = f.included_ids;
    verifyEqual(testCase, f.eu_ids, [24 31 32 33 41]);
    verifyEqual(testCase, f.PB_reference(f.eu_ids), [6.59e10 3.50e8 2.294e10 4.27e11 4.35e10]);
    verifyEqual(testCase, f.reference_population(f.eu_ids), repmat(f.pop_europe, 1, 5));
    verifyEqual(testCase, f.PB_reference(38), 1.07e8);
    verifyEqual(testCase, f.reference_population(38), f.pop_world);
    verifyEqual(testCase, f.reference_source{38}, 'Global (Lund et al. 2025)');
    verifyEqual(testCase, f.PB_norway_UE(ids), ...
        f.PB_reference(ids) .* f.pop_norway ./ f.reference_population(ids), 'RelTol', 1e-12);
end

function testOperationalIncludesEnergyAndNonExhaust(testCase)
    impact = struct('value_direct_exhaust', 0, 'value_energy_chain', 7, ...
        'value_direct_non_exhaust', 2, 'value_road', 100, 'value_glider', 100);
    verifyEqual(testCase, get_operational_impact_per_vkm(impact), 9);
    impact.value_direct_exhaust = 3;
    verifyEqual(testCase, get_operational_impact_per_vkm(impact), 12);
end
