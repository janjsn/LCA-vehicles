function tests = test_annual_midpoint_impacts
% Run from Matlab: runtests('tests/test_annual_midpoint_impacts.m')
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
    testCase.TestData.originalPath = path;
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end

function teardownOnce(testCase)
    path(testCase.TestData.originalPath);
end

function testUsesNewCarsAndLifetimeOnlyOnce(testCase)
    state = exampleState();
    [emb, ops, road, total] = get_annual_midpoint_impacts(state, 1);
    % 10 new vehicles; 100 in the fleet. Production intensities differ.
    verifyEqual(testCase, emb, 6 * 200000 * 10);
    verifyEqual(testCase, ops, 9 * 12000 * 100);
    verifyEqual(testCase, road, 4 * 12000 * 100);
    verifyEqual(testCase, total, 27600000);
    % The old dimensionally invalid result was 1 * 200000 * 12000 * 100.
    verifyNotEqual(testCase, emb, 200000 * 12000 * 100);
end

function testOverviewEqualsDecomposition(testCase)
    state = exampleState();
    [emb, ops, road, total] = get_annual_midpoint_impacts(state, 1);
    for capacity = [1e5, 1e6, 1e8]
        verifyEqual(testCase, total / capacity, ...
            ops / capacity + emb / capacity + road / capacity, 'RelTol', 1e-12);
    end
end

function testZeroRegistrations(testCase)
    state = exampleState();
    state.VehicleArchetype(1).number_of_cars_from_year = [60, 0];
    state.VehicleArchetype(2).number_of_cars_from_year = [30, 0];
    state.Midpoint_impacts_new_cars(1).value_glider = NaN;
    [emb, ops, road, total] = get_annual_midpoint_impacts(state, 1);
    verifyEqual(testCase, emb, 0);
    verifyEqual(testCase, total, ops + road);
end

function testZeroFleet(testCase)
    state = exampleState();
    state.VehicleArchetype(1).number_of_cars_from_year = [0, 0];
    state.VehicleArchetype(2).number_of_cars_from_year = [0, 0];
    state.Midpoint_impacts(1).value_direct_exhaust = NaN;
    state.Midpoint_impacts_new_cars(1).value_glider = NaN;
    [emb, ops, road, total] = get_annual_midpoint_impacts(state, 1);
    verifyEqual(testCase, [emb, ops, road, total], [0, 0, 0, 0]);
end

function state = exampleState()
    state.year = 2023;
    state.VehicleArchetype(1) = struct('year_cars_produced', [2022, 2023], ...
        'number_of_cars_from_year', [60, 4]);
    state.VehicleArchetype(2) = struct('year_cars_produced', [2022, 2023], ...
        'number_of_cars_from_year', [30, 6]);
    state.Midpoint_impacts = struct('value_glider', 1, 'value_powertrain', 0, ...
        'value_energy_storage', 0, 'value_direct_exhaust', 2, ...
        'value_energy_chain', 3, 'value_direct_non_exhaust', 4, ...
        'value_road', 4, 'value_maintenance', 99, 'value_EoL', 99);
    state.Midpoint_impacts_new_cars = state.Midpoint_impacts;
    state.Midpoint_impacts_new_cars.value_glider = 2;
    state.Midpoint_impacts_new_cars.value_powertrain = 1;
    state.Midpoint_impacts_new_cars.value_energy_storage = 3;
end
