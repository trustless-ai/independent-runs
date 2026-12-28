#!/bin/bash
#SBATCH -J p4-antt-arm
#SBATCH -A f202600071inoviaverticecriativoa
#SBATCH -p dev-arm
#SBATCH -N 1 --exclusive
#SBATCH -t 02:00:00
#SBATCH -o /projects/F202600071INOVIAVERTICECRIATIVO/rattle-replay/logs/p4-antt-arm-%j.out
# rattle-foundation v0.1.0-preview.4 (9e578227), step 1 on A64FX (Tiago's go 27 Dec): build AnTT from the tag's source,
# as rarm5-antt (nightly-2026-08-15, GCC 15.2, fetch --locked on dev-arm, build --release --locked --offline -p antt -p antt-core),
# and fetch Mathlib's translator crates for step 2. The release has no Linux ARM package. No proofs run.
set -uo pipefail
R=/projects/F202600071INOVIAVERTICECRIATIVO/rattle-replay; TC=nightly-2026-08-15
P4=9e57822798fe1ee3dd8db771fc9cd88ac631c053; OUT=$R/aarch64/antt-bin-p4
export RUSTUP_HOME=$R/aarch64/rustup CARGO_HOME=$R/aarch64/cargo PATH=$R/aarch64/cargo/bin:$PATH
unset RUSTFLAGS CARGO_ENCODED_RUSTFLAGS
module load GCC/15.2.0 2>/dev/null; export CC=gcc; hostname; uname -m; gcc --version | head -1
W=/tmp/p4-antt-$SLURM_JOB_ID; mkdir -p $W; git clone -q --shared --no-checkout $R/src/rattle-foundation $W/rf; cd $W/rf
git -c advice.detachedHead=false checkout --quiet $P4 && test "$(git rev-parse HEAD)" = $P4 || { echo "not at the tag commit"; exit 2; }
( cd antt && cargo +$TC fetch --locked && cd mathlib/tools/translate && cargo +$TC fetch --locked ) || { echo "FETCH FAILED"; exit 1; }
S0=$(date +%s); ( cd antt && cargo +$TC build --release --locked --offline -p antt -p antt-core ) > $R/logs/p4-antt-build-$SLURM_JOB_ID.log 2>&1; rc=$?
echo "build exit $rc, $(( $(date +%s)-S0 )) s"; tail -3 $R/logs/p4-antt-build-$SLURM_JOB_ID.log
if [ $rc -eq 0 ]; then mkdir -p $OUT; cp antt/target/release/{antt,antt-core} $OUT/; echo $P4 > $OUT/COMMIT
  (cd $OUT && sha256sum antt antt-core | tee SHA256SUMS); $OUT/antt --version; fi
rm -rf $W; echo P4-ANTT-DONE; exit $rc
