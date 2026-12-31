# The tensor theorems of OpenAI's Lean library, compiled

OpenAI's repository [openai/math](https://github.com/openai/math) contains Lean proofs of several famous conjectures, and five of them are compiled here, together with the theorems of arithmetic tensor geometry that they use. Lean then says which proof uses which theorem, and the answer is compared with the [dependency graph](https://arithmetictensorgeometry.org/dependencies#lean) of the guide at arithmetictensorgeometry.org, which was drawn by reading the source files.

This is an independent project and has no connection to OpenAI. The repository holds only the scripts, and OpenAI's files are fetched from their source during the run.

## Result

On 31 December 2026 all files compiled, and every proof rests only on Lean's three standard axioms. Between the five proofs and the eight theorems Lean finds twelve uses, and between the second versions three. They are the same that the graph shows. The full answers are in [`answers/first.md`](answers/first.md) and [`answers/second.md`](answers/second.md).

## What is compiled

| | Files of the library | Lines |
|---|---|---|
| The eight tensor theorems | 1,363 | 256,894 |
| The same with the proofs of the extended Riemann hypothesis and of the abc, Vojta, Beal and Leopoldt conjectures | 3,418 | 626,533 |
| The second versions of five tensor theorems, which belong to the proof of the full Birch and Swinnerton-Dyer conjecture | 379 | 90,918 |

All files are those of [one fixed version](https://github.com/openai/math/tree/0364b3e06d1c3b91010358658966a9ae79491f15/lean), and none of them is changed. They need no package besides Mathlib, so `lakefile.toml` names Mathlib alone, while OpenAI's own build file asks for 59 packages. The proofs of Schanuel's conjecture, of the Birch and Swinnerton-Dyer rank and of the full Birch and Swinnerton-Dyer conjecture are left out because they need many more, 5,985, 14,695 and 12,858 files.

## What Lean is asked

[`Uses.lean`](Uses.lean) loads the compiled files and follows every proof down to the axioms. It reports which axioms a proof rests on and which of the theorems in [`targets.json`](targets.json) it goes through, and it stops with an error when a proof needs more than Lean's three standard axioms or when the lines differ from those of the graph. The second versions are listed in [`second.json`](second.json) and have a run of their own. The answer is on the page of each run under [Actions](../../actions).

A run cannot tell whether a formal statement says the same as the one in the paper. In the graph every name leads to its statement in the library, so a reader can compare them.

## Run it yourself

With [Lean's version manager](https://github.com/leanprover/elan) and Python installed:

```
bash fetch.sh
lake exe cache get
lake build $(python3 files.py --targets cross)
bash ask.sh cross cross
```

This compiles the crossing decomposition, 14 files of the library. The other names are the keys in `targets.json`. After `export TARGETS=second.json` the same commands work for the second versions.
