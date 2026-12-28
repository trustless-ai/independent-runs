# rattle-foundation/rattle v0.1.0-preview.4 on x86_64 and aarch64: AnTT's Mathlib checks, all pass

**What this does not establish.** That AnTT's kernel or Mathlib's translation are correct, or anything about the Rattle compiler, `cargo rattle` or the machine-code proofs: only that AnTT, built from the tag's source, re-ran its own five Mathlib checks to the same verdicts and counts on two architectures. The release's own x86_64 binary was not run (below).

**Subject.** [rattle-foundation/rattle `v0.1.0-preview.4`](https://github.com/rattle-foundation/rattle/releases/tag/v0.1.0-preview.4), commit `9e57822798fe1ee3dd8db771fc9cd88ac631c053`, released 27 Dec 2026. Its notes say nothing was run on ARM, and `docs/platforms.md` lists Linux ARM64 as tier 2 (CI builds AnTT there; no checks run).

| `antt/mathlib/tools/run.sh` target | x86_64 (AMD EPYC, job 2382677) | aarch64 (Fujitsu A64FX, 32 GB, jobs 2382678 + 2382679) |
|---|---|---|
| small | PASSED 3,877 of 3,877 | PASSED 3,877 of 3,877 |
| base | PASSED 350 of 350 | PASSED 350 of 350 |
| mathlib | PASSED 532,624 of 532,624 | PASSED 532,624 of 532,624 |
| held | PASSED 562,741 of 562,741, each kernel 2,923,024 items, roots sha256 `0aad476f…` | the same, roots `0aad476f…` |
| library | PASSED 401,565 declarations in 11,162 modules | the same |

The counts equal our earlier runs of anthropics/rattle `3237c149`, rattle-arm #5 and rattle-foundation #618 ([lean-proof-replays](https://huggingface.co/datasets/Vertice-Criativo/lean-proof-replays)).

**How.**
- AnTT (`antt`, `antt-core`) built from the tag with `cargo build --release --locked` (nightly-2026-08-15), on each architecture. The release has no Linux ARM package; our aarch64 binaries, their sha256 (`aarch64-antt-SHA256SUMS`), build log, and AnTT's LICENSE and NOTICE are in the dataset (`builds/rattle-preview4-9e578227/aarch64/`).
- Mathlib `56a00585` (the tag's pin) from source on x86_64; on aarch64 our earlier source build, accepted unchanged by `lake build --no-build`.
- CPython 3.14.2 with the fork server: the setup where the unfixed `check.py` wrote self-imports (rattle-foundation#616, CPython gh-143706). The fix (#618, squashed `fd9f8ad1`) is in the tag; `held` passed on both.
- No file of the rattle checkout changed. Memory and phases on aarch64 recorded with `replay-meter.sh` (now trustless-ai/recompute-kit#117): page size 64 KiB, `held` peak 24.9 GiB, oom_kill 0 → 0.

**Not run.** The release's `antt-x86_64-linux.tar.gz` matched its SHA256SUMS but needs glibc 2.34; these nodes have 2.28 (RHEL 8), which the package README and `docs/platforms.md` state. Its two runs stopped at start-up.

**Files.** `x86_64-steps.txt`, `aarch64-steps.txt` (each job's log of steps), the job scripts, `aarch64-antt-SHA256SUMS`. Full records, logs and the meter output: [`evidence/rattle-foundation-preview4-9e578227-x86_64/`](https://huggingface.co/datasets/Vertice-Criativo/lean-proof-replays/tree/main/evidence/rattle-foundation-preview4-9e578227-x86_64) and [`-aarch64/`](https://huggingface.co/datasets/Vertice-Criativo/lean-proof-replays/tree/main/evidence/rattle-foundation-preview4-9e578227-aarch64) (commit `0fad7258`).

Compute for this work was provided on Deucalion (CNCA/FCCN) under project 2026.00071.INOVIA.VERTICECRIATIVO, awarded by FCT through the BSC AI Factory.
