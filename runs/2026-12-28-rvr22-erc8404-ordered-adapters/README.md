# RVR #22: ERC-8404 ordered adapters, a derivation frozen before the run

The inputs, predictions and captured outputs behind our review of [pipavlo82/recomputable-verification-receipts#22](https://github.com/pipavlo82/recomputable-verification-receipts/pull/22) ([review](https://github.com/pipavlo82/recomputable-verification-receipts/pull/22#pullrequestreview-6536246812), [follow-up](https://github.com/pipavlo82/recomputable-verification-receipts/pull/22#issuecomment-8164042022)), published at the author's request so the comparison can be replayed independently.

| Pin | Value |
|---|---|
| PR head | `1efb7b40c8283ca3810de03438df1db100c8700e` |
| Procedure | ethereum/ERCs `1325d22d77de61030c2a4b7fe26a7b74c286486a`, `ERCS/erc-8404.md` L402–L468, SHA-256 `a6f18d2dbbb54d6f6e66d3c4d4d28e820c35459e6b47edf8d9c0eee70322ce1f` |
| Profile digest | `5851d0dc41a18c5d6c570f79b5f95bdcfc7632883d65378a38fbac81a529fea1` |
| Runtimes | `python:3.12.10-slim` (Python 3.12.10) with Bun 1.3.14 copied from `oven/bun:1.3.14-debian` (`Dockerfile`); Linux x86-64, Docker, `--network none` |

## What is frozen, and what is not

**Frozen (`frozen/`).** 36 inputs built from `examples/alpha.json` by `build_cases.py`, each with the predicted first terminal decision: `step`, the observation arm, `reason`, `evaluationPerformed`, `rawOriginal`, `originalChecks` and `verificationOutcome`. The predictions were derived from the ERC text, `package/` and `report-contract.json`, before we read the adapters, the tests or any `*.expected.json`. `FROZEN.txt` holds the time and the SHA-256 of `predictions.json` and `build_cases.py`, taken before the first run.

**Limits of that freeze.**
- *Partially blind.* We had already read the PR description, the conformance README (including its three example decisions) and the two-field pointer exchange in the PR thread. We had not read any review of the full PR.
- *The timestamp is our own.* The hashes were not published or externally timestamped before the run, so the order is our statement. The output files' modification times (20:31:46 UTC) are later than `FROZEN.txt` (20:30:51 UTC), and that is all we can show.

**Not frozen (`supplementary/`).** Six further inputs, written after the first run and after reading `supplied`, `availability` and `close` in both adapters, run in 14 invocations:
- S1, S5–S7 from `build_supp.py` (the S2–S4 numbers are unused), and S8 from `build_supp_s8_s9.py`: each verified once by each adapter, 10 invocations, with exit codes in the `.rc` files.
- S9 from `build_supp_s8_s9.py`: each adapter issues a receipt, and each verifies the other's, 4 invocations. `run_supp.sh` did not record their exit codes, so the archive has none for these four outputs.

Their predictions are in `supp-predictions.json` (S1, S5–S7) and `NOTES.txt` (S8, S9), written before each of those runs.

## Results

- **Baseline rerun** (`frozen-outputs/baseline.txt`, stdout of `check.py --legacy --reference erc-8404.md`): PASS.
  - 903 reports, with the checked report set `4e7c42ec…` as in the PR.
  - Both historical checks passed.
- **Frozen cases** (`frozen-outputs/compare.txt`): 34 of 36 match the prediction on every field. Python and Bun stdout are byte-identical on all 36, and every exit code is 0. The two misses:
  - **`E22_original_noncanonical_whitespace`:** we predicted a 4d rejection, and both adapters reproduce. The author confirmed that this is intended: with no raw-byte pin, `resultDigest` is checked against the canonical bytes. It is covered by `tests/extra.py` `original-whitespace`.
  - **`E35_receipt_and_original_agree_on_refuted`:** our error. The original we built was internally consistent (REFUTED with observed ≠ expected), so the adapters' step-10 `IDENTITY_DIVERGED` is right.
- **Supplementary cases:** all as predicted, with Python and Bun byte-identical. The 10 recorded exit codes are 0; the four S9 invocations have no archived exit code (a strict replay, below, requires them to be 0).
  - S1: an original that says REFUTED while observed = expected, with a receipt that agrees with it, gives `4d ORIGINAL_RESULT_INVALID`.
  - S5–S7: a duplicate key, a number or a BOM in the original gives `4d ORIGINAL_INGRESS_INVALID`.
  - S8: a claim naming an absent member gives `5 CLOSURE_INVALID`.
  - S9: three members with the IDs U+FF5E, U+1F600 and `a`. The two runtimes issue byte-identical receipts, and each reproduces the other's receipt at step 10.

The later probes of `codec`, `comparison`, `schema` and `profilespec` reported in the follow-up comment are not part of this folder. They are available on request.

## Replay

```sh
git clone https://github.com/pipavlo82/recomputable-verification-receipts.git repo
git -C repo checkout 1efb7b40c8283ca3810de03438df1db100c8700e
curl -fLsS https://raw.githubusercontent.com/ethereum/ERCs/1325d22d77de61030c2a4b7fe26a7b74c286486a/ERCS/erc-8404.md -o erc-8404.md

# the inputs are deterministic: regenerating them must give the committed files
python3 -I frozen/build_cases.py repo regen && diff -r regen/cases frozen/cases && cmp regen/predictions.json frozen/predictions.json
python3 -I supplementary/build_supp.py repo/conformance/erc8404-1325d22d/examples/alpha.json regen
python3 -I supplementary/build_supp_s8_s9.py repo regen && diff -r regen/supp supplementary/inputs
```

`run.sh` and `run_supp.sh` are the exact scripts we ran inside the container, kept as they were. On their own they don't fail closed: `run_supp.sh` prints `done` and exits 0 even if an input is missing, and records no exit code for S9.

**Strict replay (`replay.sh`, added after review).** It stages `/w/repo` and `/w/derive` from the checkout, `frozen/cases`, `supplementary/inputs` and the ERC text, requires all six supplementary inputs, runs both scripts in the container with `bash -e -o pipefail` (so any non-zero exit, S9's included, stops it), and then compares the baseline and every archived `.out` and `.rc` with the new run, byte for byte:

```sh
docker build -t rvr22-env .
bash replay.sh repo erc-8404.md
# REPLAY OK: baseline and 168 archived files reproduced byte for byte; all commands exited 0
```

We ran it on 30 Dec 2026 (Synology NAS, Docker, offline container): `REPLAY OK`. Two controls, each on a disposable copy of this folder, made it fail: removing the S9 input (exit 1, `missing input S9_astral_ids.candidate`), and changing the archived Bun exit code of `E00_alpha` to 1 (exit 1, `E00_alpha.rc … differ`).

`frozen-outputs/compare.py` compares `out/py` and `out/ts` with `predictions.json` and prints `compare.txt`. It is a summary of the seven predicted fields only: it does not check exit codes, and it does not tell an absent `verificationOutcome` from an explicit `null` (ERC-8404 L436 requires omission). The byte comparison in `replay.sh` covers both. Empty `.err` files were removed.

`SHA256SUMS` lists every file in this folder.

License: CC0-1.0.
