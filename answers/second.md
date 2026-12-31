# The answer for the second versions

Run [52882819349](https://github.com/jameskovalenko/tensor-theorems-in-lean/actions/runs/52882819349), 31 December 2026, 10 minutes. This is what [`Uses.lean`](../Uses.lean) printed after everything had been compiled.

```
5833 files loaded, 5 of them named in second.json
Adelic comparison, finite places of one number field: only the three standard axioms; 14549 declarations in 373 files of the library
Modular spectral flats, every dimension and two errors: only the three standard axioms; 11229 declarations in 264 files of the library
Nonpositive curvature, every modular spectral space: only the three standard axioms; 1768 declarations in 58 files of the library
Crossing decomposition, integer entries: only the three standard axioms; 275 declarations in 9 files of the library

adelic uses flats
flats uses curv
curv uses cross

3 lines from Lean, 3 lines on the site between the same theorems
They agree.
```

The formula for the mean width is not in the graph, so Lean was asked only for its axioms.

```
4808 files loaded, 1 of them named in second.json
Mean width of a shared label, every dimension: only the three standard axioms; 1749 declarations in 59 files of the library

0 lines from Lean, 0 lines on the site between the same theorems
They agree.
```
