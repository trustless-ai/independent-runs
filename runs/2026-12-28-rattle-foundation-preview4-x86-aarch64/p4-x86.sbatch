#!/bin/bash
#SBATCH -J p4-rattle-x86
#SBATCH -A f202600071inoviaverticecriativox
#SBATCH -p normal-x86
#SBATCH -N 1
#SBATCH --exclusive
#SBATCH -t 08:00:00
#SBATCH -o /projects/F202600071INOVIAVERTICECRIATIVO/rattle-replay/logs/p4-x86-%j.out
# rattle-foundation v0.1.0-preview.4 (9e578227, released 27 Dec) on x86_64, Tiago's go 27 Dec. Same recipe as rf618 2378811:
# Mathlib 56a00585 built from source, CPython 3.14.2 (forkserver: the #616 fault, fixed by #618 = fd9f8ad1 in the tag).
#   1 AnTT built from source at the tag; its sha256 compared with the release's own x86 Linux binary (found, not expected)
#   2 with the from-source AnTT: run.sh small, base, mathlib, held, library
#   3 with the RELEASE binary (sha checked against the release SHA256SUMS on the login node): held and library again
# Earlier counts (anthropics/rattle and rf618): held 562,741 / 2,923,024 items, roots 0aad476f; mathlib 532,624 / 571,565;
# library 401,565 in 11,162 modules; small 3,877; base 350. Preview 4 changed AnTT and the translator, so counts are
# reported as found. A difference is a finding, not a reason to rerun. Out of memory or time = NOT RUN, said so.
# replay-meter v0 records memory per phase (job cgroup + per process). Nothing is saved but the records.
set -uo pipefail
R=/projects/F202600071INOVIAVERTICECRIATIVO/rattle-replay; TC=nightly-2026-08-15; W=/tmp/p4-$SLURM_JOB_ID; O=$R/runs/p4-rattle-x86-$SLURM_JOB_ID
P4=9e57822798fe1ee3dd8db771fc9cd88ac631c053; MLPIN=56a005855ea17e0b0958f73ec801ae140b0a1679; REL=$R/release/preview4
mkdir -p $O $W; M=$O/meter
trap 'kill $WATCH $MET 2>/dev/null; wait $MET 2>/dev/null; (cd $O && sha256sum $(ls -p | grep -v / | grep -v SHA256SUMS) > SHA256SUMS 2>/dev/null); rm -rf $W' EXIT
log() { echo "$(date -u +%FT%TZ) $*" | tee -a $O/steps.txt; }
ph() { echo "$1" > $M/phase; }
log "job $SLURM_JOB_ID host $(hostname) arch $(uname -m)"; free -g | head -2 >> $O/steps.txt
mkdir -p $M; ph stage; bash $R/scripts/replay-meter.sh $M 5 & MET=$!
( while sleep 30; do a=$(awk '/MemAvailable/{print int($2/1048576)}' /proc/meminfo); echo "$(date -u +%FT%TZ) memavail ${a}G" >> $O/mem.txt
  if [ "$a" -lt 4 ]; then echo "$(date -u +%FT%TZ) MEMORY GUARD: ${a}G, stopping" | tee -a $O/steps.txt; pkill -TERM -u $USER -f 'lake|antt|lean |python3'; fi; done ) & WATCH=$!
module purge >/dev/null 2>&1; module load Clang/18.1.8-GCCcore-13.3.0 Python/3.14.2-GCCcore-15.2.0
PYB=$(command -v python3); log "python: $($PYB -c 'import sys,multiprocessing as m; print(sys.version.split()[0], m.get_start_method())') at $PYB"
(cd $REL && grep -E "[ *]antt-x86_64-linux.tar.gz$" SHA256SUMS | sha256sum -c --quiet - && sha256sum -c --quiet x86_64.bin.sha256) || { log "release package missing or changed (run p4-prep-login.sh)"; exit 2; }
RB=$(dirname $(find $REL/x86_64 -type f -name antt -perm -u+x | head -1)); [ -x $RB/antt-core ] || { log "release package has no antt-core beside antt"; exit 2; }
log "release binary: $RB antt $(sha256sum < $RB/antt | cut -c1-16) antt-core $(sha256sum < $RB/antt-core | cut -c1-16); $($RB/antt --version 2>&1 | head -1)"
rsync -a --exclude='.lake/build' $R/src/mathlib4/ $W/mathlib4/ && cp -a $R/x86_64/elan $W/elan
git clone -q --shared --no-checkout $R/src/rattle-foundation $W/rf && git -C $W/rf -c advice.detachedHead=false checkout -q $P4
test "$(git -C $W/rf rev-parse HEAD)" = $P4 || { log "not at the tag commit"; exit 2; }
log "staged $(du -sh $W | cut -f1); rattle $(git -C $W/rf rev-parse --short=8 HEAD), check.py $(sha256sum < $W/rf/antt/mathlib/tools/check.py | cut -c1-16)"
export ELAN_HOME=$W/elan XDG_CACHE_HOME=$W/xdg-none PATH="$W/elan/bin:$R/x86_64/cargo/bin:$PATH" RUSTUP_HOME=$R/x86_64/rustup CARGO_HOME=$R/x86_64/cargo
unset RUSTFLAGS CARGO_ENCODED_RUSTFLAGS
ph antt-build; b=$SECONDS; ( cd $W/rf/antt && cargo +$TC build --release --locked --offline -p antt -p antt-core ) > $O/antt-build.log 2>&1; s=$?
SB=$W/rf/antt/target/release
log "AnTT from source: exit $s in $(( (SECONDS-b)/60 )) min: antt $(sha256sum < $SB/antt 2>/dev/null | cut -c1-16), antt-core $(sha256sum < $SB/antt-core 2>/dev/null | cut -c1-16)"
[ $s -eq 0 ] || exit 1
for x in antt antt-core; do cmp -s $SB/$x $RB/$x && log "$x: from-source bytes = release bytes" || log "$x: from-source bytes differ from the release binary (different build machine; reported, not judged)"; done
$SB/antt --version >> $O/steps.txt 2>&1
T=$ELAN_HOME/toolchains/leanprover--lean4---v4.35.0
printf '#!/bin/sh\nexec %s -L%s -L%s "$@"\n' "$(command -v clang)" "$T/lib" "$T/lib/lean" > $W/lean-cc.sh; chmod +x $W/lean-cc.sh
export LEAN_CC="$W/lean-cc.sh" LEAN_AR="$(command -v llvm-ar)" LIBRARY_PATH="$T/lib:$T/lib/lean" CC=clang
ulimit -s hard
cd $W/mathlib4; test "$(git rev-parse HEAD)" = $MLPIN || { log "mathlib not at pin"; exit 2; }
lean --version > $O/env.txt 2>&1; $PYB --version >> $O/env.txt 2>&1; clang --version | head -1 >> $O/env.txt
ph mathlib-build; /usr/bin/time -v -o $O/mathlib-build.time lake build Mathlib > $O/mathlib-build.log 2>&1; bs=$?
log "Mathlib from source: exit $bs ($(grep -c 'Built ' $O/mathlib-build.log) jobs, $(grep Elapsed $O/mathlib-build.time | sed 's/.*: //'))"
[ $bs -eq 0 ] || exit 1
mkdir -p $W/bin && ln -sf $PYB $W/bin/python3 && ln -sf $PYB $W/bin/python
run() { # $1 label  $2 target  $3 antt folder (holds target/release/antt*)
  local L=$1 TG=$2 AF=$3 k=$W/work-$1; ph "$L"
  PATH="$W/bin:$PATH" JOBS=32 ANTT=$AF /usr/bin/time -v -o $O/$L.time bash $W/rf/antt/mathlib/tools/run.sh $TG $W/mathlib4 $k > $O/$L.log 2>&1; local s=$?
  log "$L: $TG exit $s, $(grep Elapsed $O/$L.time | sed 's/.*: //'), peak RSS $(awk '/Maximum resident/{printf "%.1f GiB", $NF/1048576}' $O/$L.time), last: $(tail -1 $O/$L.log | cut -c1-220)"
  [ -f $k/tables/roots.txt ] && log "$L: roots $(wc -l < $k/tables/roots.txt) lines, sha256 $(sha256sum < $k/tables/roots.txt | cut -c1-16) (earlier: 0aad476f7afdd4c4)"
  for f in held.txt left-out.tsv unheld.txt; do [ -f $k/$f ] && { mkdir -p $O/$L; cp $k/$f $O/$L/; }; done
  rm -rf $k; }
RA=$W/rel-antt; rsync -a --exclude=target $W/rf/antt/ $RA/ && mkdir -p $RA/target/release && cp $RB/antt $RB/antt-core $RA/target/release/  # same antt folder, release binaries
run s-small small $W/rf/antt
run s-base base $W/rf/antt
run s-mathlib mathlib $W/rf/antt
run s-held held $W/rf/antt
run s-library library $W/rf/antt
run r-held held $RA
run r-library library $RA
ph end; cd $W/rf; git status --porcelain --untracked-files=no > $O/status-after.txt; log "tracked files changed in rattle: $(wc -l < $O/status-after.txt)"
log "p4 x86 done"
