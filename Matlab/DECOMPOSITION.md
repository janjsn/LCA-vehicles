# Shapley decomposition of annual environmental flows

This optional analysis uses the populated OS object; it does not modify
the existing model or plots. From the Matlab directory:

```matlab
addpath(genpath(pwd));
testResults = runtests('tests/test_decompose_annual_impacts.m');
assert(all([testResults.Passed]));
[T,D] = decompose_annual_impacts(OS,2000,2023,1:19);
writetable(T,'Output/decomposition_ReCiPe_2000_2023.csv');
% Sensitivity to the conditional factorization of correlated mixes:
T_alt = decompose_annual_impacts(OS,2000,2023,1:19,'size-first');
% EF (when populated and validated; exclude climate subcategories):
T_EF = decompose_annual_impacts(OS,2000,2023,[24 25 29:42]);
```

## Accounting and drivers

Manufacturing = fleet size x registrations per stock vehicle x new-car
archetype mix x manufacturing intensity per vkm x 200000 lifetime vkm.
Operation and road infrastructure = fleet size x stock archetype mix x
stock-weighted intensity per vkm x 12000 annual vkm. The three components
match the corrected AESA accounting boundary (no maintenance/EoL).

The five factors are fleet size, renewal rate (new registrations / stock),
powertrain mix, size mix, and within-archetype intensity. The intensity
factor includes changes in vintage/age distribution of operating vehicles
within each powertrain-size cell as well as changes in LCA intensities.
It is not an independently identified technology effect. The size classes
are the original model's weight-derived classes, not independent measurements
of physical size. Powertrain mix includes diesel/HEV/PHEV changes, not
only electrification. Activity is constant in the model; no mileage
effect is estimated.

Default joint shares factor as P(powertrain) P(size|powertrain), separately
for stock and registrations. The alternative factorization P(size)
P(powertrain|size) is a sensitivity check; neither removes all dependence
between these drivers. If a primary group is absent at one endpoint,
its conditional distribution is taken from the other endpoint. If an
archetype is unoccupied at one endpoint, its intensity is held at the
other observed endpoint; this assigns entry/exit to mix rather than
inventing an unavailable intensity. Such substitutions are counted in D.
Groups absent at both endpoints have zero weight. No causal effect of a
policy is identified by this decomposition.

All 32 coalitions are evaluated; exact Shapley weights allocate interaction
effects. The function asserts that the two observed endpoints reconstruct
the existing shared annual-flow totals and that driver contributions sum
to the observed change, by phase and in total. Output has one row per
category and phase, plus the total; never add rows of different categories.
The units are absolute impact units/year. To express contributions as a
share of a carrying capacity, divide by a single fixed, matching capacity.
Do not interpret a percentage of a change with a near-zero denominator.

The unit tests cover pure growth, renewal, intensity, interacting factors,
absent groups and zero registrations. These tests must be executed in
MATLAB; no MATLAB runtime was available when the function was added.
