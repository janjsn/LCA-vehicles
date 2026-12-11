# Petrol inventory correction

Carculator uses ICEV-p for petrol (gasoline) and ICEV-g for compressed
natural gas (CNG); see https://carculator.readthedocs.io/en/latest/usage.html.
The previous mapping assigned registration fuel "01 - Bensin" to ICEV-g.
The corrected mapping assigns it to ICEV-p and leaves ICEV-g unmapped
("N/A"). Existing archetype IDs, size classes and other fuel mappings
are unchanged. Figure S1's gasoline grouping is corrected as well.

All previously generated impact results, including decomposition and AESA
results, need regeneration with the corrected mapping. Existing outputs are
not updated by this commit. The missing EF midpoint input CSV remains a
blocker for running main.m from a fresh checkout. Material-contribution
exports from external inventory analyses must be checked separately for
their underlying fuel inventory; this patch does not alter those data.

Regression test (run from Matlab directory):
```matlab
r = runtests('tests/test_petrol_archetype_mapping.m');
assert(all([r.Passed]));
```
MATLAB was not available when the patch was made.
