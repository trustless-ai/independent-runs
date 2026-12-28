#!/bin/bash
#SBATCH -J p4-rattle-arm
#SBATCH -A f202600071inoviaverticecriativoa
#SBATCH -p normal-arm
#SBATCH -N 1 --exclusive
#SBATCH -t 12:00:00
#SBATCH -o /projects/F202600071INOVIAVERTICECRIATIVO/rattle-replay/logs/p4-arm-%j.out
# rattle-foundation v0.1.0-preview.4 (9e578227) on A64FX (32 GB), step 2 (Tiago's go 27 Dec). The release says nothing
# was run on ARM. AnTT = built from the tag here (p4-antt-arm). Mathlib 56a00585 = R1's from-source aarch64 build, restored
# to R1's own path /tmp/r1-2368781 and checked (lake build --no-build + olean list sha, R1: 1c7c29859c2a0275); rebuilt
# from source if Lake refuses it. CPython 3.14.2 forkserver (R1's python-build-standalone): the #616 fault, fixed in the tag.
# run.sh small, base, mathlib, held, library, JOBS=4 as R1 (held peak 23.9 GiB of ~27 usable). Earlier aarch64 counts:
# held 562,741 / 2,923,024, roots 0aad476f; mathlib 532,624 / 571,565; library 401,565 in 11,162 modules; small 3,877; base 350.
# Reported as found; a difference is a finding, not a reason to rerun. OOM or time = NOT RUN, said so.
# replay-meter v0 records memory per phase. Nothing is saved but the records.
set -uo pipefail
R=/projects/F202600071INOVIAVERTICECRIATIVO/rattle-replay; A=$R/aarch64; PY=$A/python-r1
P4=9e57822798fe1ee3dd8db771fc9cd88ac631c053; MLPIN=56a005855ea17e0b0958f73ec801ae140b0a1679
PYB=$(grep 'cpython-3.14.2-' $PY/pythons.txt)/bin/python3.14
W=/tmp/r1-2368781; O=$R/runs/p4-rattle-arm-$SLURM_JOB_ID; mkdir -p $O; M=$O/meter; mkdir -p $M
[ -e $W ] && { echo "$W exists on this node, stopping"; exit 2; }
mkdir -p $W
trap 'kill $WATCH $MET 2>/dev/null; wait $MET 2>/dev/null; (cd $O && sha256sum $(ls -p | grep -v / | grep -v SHA256SUMS) > SHA256SUMS 2>/dev/null); rm -rf $W' EXIT
log() { echo "$(date -u +%FT%TZ) $*" | tee -a $O/steps.txt; }
ph() { echo "$1" > $M/phase; }
log "job $SLURM_JOB_ID host $(hostname) arch $(uname -m)"; free -g | head -2 >> $O/steps.txt
ph stage; bash $R/scripts/replay-meter.sh $M 5 & MET=$!
( while sleep 30; do a=$(awk '/MemAvailable/{print int($2/1048576)}' /proc/meminfo); echo "$(date -u +%FT%TZ) memavail ${a}G" >> $O/mem.txt
  if [ "$a" -lt 2 ]; then echo "$(date -u +%FT%TZ) MEMORY GUARD: ${a}G, stopping" | tee -a $O/steps.txt; pkill -TERM -u $USER -f 'lake|antt|lean |python3|tr run'; fi; done ) & WATCH=$!
[ -x $PYB ] || { log "missing python $PYB"; exit 2; }
(cd $A/antt-bin-p4 && sha256sum -c --quiet SHA256SUMS) && test "$(cat $A/antt-bin-p4/COMMIT)" = $P4 || { log "preview 4 AnTT missing or changed (run p4-antt-arm first)"; exit 2; }
log "antt (preview 4 @${P4:0:8}, built on A64FX): $(cut -c1-16 $A/antt-bin-p4/SHA256SUMS | tr '\n' ' '); python $($PYB -c 'import sys,multiprocessing as m; print(sys.version.split()[0], m.get_start_method())')"
S0=$SECONDS; cp -a $A/elan $W/elan && rsync -a $A/mathlib4-src-r1/ $W/mathlib4/; log "restored Mathlib tree + elan in $(( (SECONDS-S0)/60 )) min"
export ELAN_HOME=$W/elan XDG_CACHE_HOME=$W/xdg-none PATH="$W/elan/bin:$A/cargo/bin:$PATH" RUSTUP_HOME=$A/rustup CARGO_HOME=$A/cargo
unset RUSTFLAGS CARGO_ENCODED_RUSTFLAGS
T=$ELAN_HOME/toolchains/leanprover--lean4---v4.35.0
module purge >/dev/null 2>&1; module load GCC/15.2.0
C=$(command -v gcc); printf '#!/bin/sh\nexec %s -L%s -L%s "$@"\n' "$C" "$T/lib" "$T/lib/lean" > $W/lean-cc.sh; chmod +x $W/lean-cc.sh
export LEAN_CC=$W/lean-cc.sh LEAN_AR="$(command -v ar)" LIBRARY_PATH="$T/lib:$T/lib/lean" CC=$(basename $C)
ulimit -s hard
cd $W/mathlib4; test "$(git rev-parse HEAD)" = $MLPIN || { log "mathlib not at pin"; exit 2; }
lean --version > $O/env.txt 2>&1; $PYB --version >> $O/env.txt 2>&1; gcc --version | head -1 >> $O/env.txt
ph mathlib-check
if lake build Mathlib --no-build > $O/nobuild.log 2>&1; then log "Lake accepts R1's restored build (no rebuild)"
else log "Lake does not accept the restored build; building from source (R1: 4:06)"; ph mathlib-build
  LEAN_NUM_THREADS=8 /usr/bin/time -v -o $O/build.time lake build Mathlib > $O/build.log 2>&1 || { log "Mathlib build failed"; exit 1; }
  log "Mathlib from source: $(grep Elapsed $O/build.time | sed 's/.*: //')"; fi
( find .lake/build .lake/packages/*/.lake/build -type f \( -name '*.olean' -o -name '*.olean.server' -o -name '*.olean.private' -o -name '*.ilean' \) -print0 | xargs -0 -P 16 -n 200 sha256sum | LC_ALL=C sort -k2 ) > $O/olean.sha256
log "compiled files: $(wc -l < $O/olean.sha256), list sha256 $(sha256sum < $O/olean.sha256 | cut -c1-16) (R1: 1c7c29859c2a0275)"
git clone -q --shared --no-checkout $R/src/rattle-foundation $W/rf && git -C $W/rf -c advice.detachedHead=false checkout -q $P4
test "$(git -C $W/rf rev-parse HEAD)" = $P4 || { log "not at the tag commit"; exit 2; }
mkdir -p $W/rf/antt/target/release && cp $A/antt-bin-p4/{antt,antt-core} $W/rf/antt/target/release/
log "rattle $(git -C $W/rf rev-parse --short=8 HEAD), check.py $(sha256sum < $W/rf/antt/mathlib/tools/check.py | cut -c1-16)"
mkdir -p $W/bin && ln -sf $PYB $W/bin/python3 && ln -sf $PYB $W/bin/python
run() { local L=$1 TG=$2 k=$W/work-$1; ph "$L"
  PATH="$W/bin:$PATH" JOBS=4 ANTT=$W/rf/antt /usr/bin/time -v -o $O/$L.time bash $W/rf/antt/mathlib/tools/run.sh $TG $W/mathlib4 $k > $O/$L.log 2>&1; local s=$?
  log "$L: $TG exit $s, $(grep Elapsed $O/$L.time | sed 's/.*: //'), peak RSS $(awk '/Maximum resident/{printf "%.1f GiB", $NF/1048576}' $O/$L.time), last: $(tail -1 $O/$L.log | cut -c1-220)"
  [ -f $k/tables/roots.txt ] && log "$L: roots $(wc -l < $k/tables/roots.txt) lines, sha256 $(sha256sum < $k/tables/roots.txt | cut -c1-16) (earlier: 0aad476f7afdd4c4)"
  for f in held.txt left-out.tsv unheld.txt; do [ -f $k/$f ] && { mkdir -p $O/$L; cp $k/$f $O/$L/; }; done
  rm -rf $k; }
run a-small small
run a-base base
run a-mathlib mathlib
run a-held held
run a-library library
ph end; cd $W/rf; git status --porcelain --untracked-files=no > $O/status-after.txt; log "tracked files changed in rattle: $(wc -l < $O/status-after.txt)"
log "p4 arm done"
