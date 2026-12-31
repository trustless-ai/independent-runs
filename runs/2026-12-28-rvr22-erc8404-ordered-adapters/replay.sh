#!/bin/bash
# Strict replay (added 30 Dec 2026 after review; run.sh and run_supp.sh are kept exactly as they were run).
# Stages /w/repo and /w/derive, runs both scripts in the container with `bash -e -o pipefail`,
# then compares every new output and exit code with the archive in this folder.
# Exit 0 only if all six supplementary inputs are present, every command exits 0, and every
# archived .out/.rc file and the baseline are reproduced byte for byte.
# Usage: replay.sh <checkout of RVR at 1efb7b40> <erc-8404.md at 1325d22d>   (needs the rvr22-env image)
set -euo pipefail
H=$(cd "$(dirname "$0")" && pwd); R=${1:?checkout}; E=${2:?erc-8404.md}; D=${DOCKER:-docker}
test "$(git -C "$R" rev-parse HEAD)" = 1efb7b40c8283ca3810de03438df1db100c8700e
echo "a6f18d2dbbb54d6f6e66d3c4d4d28e820c35459e6b47edf8d9c0eee70322ce1f  $E" | sha256sum -c --quiet
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp -r "$R" "$W/repo"; mkdir -p "$W/derive/out"
cp -r "$H/frozen/cases" "$W/derive/cases"; cp -r "$H/supplementary/inputs" "$W/derive/supp"
cp "$E" "$W/derive/erc-8404.md"; cp "$H/run.sh" "$H/run_supp.sh" "$W/derive/"
# run_supp.sh does not check its inputs: require all six here
for n in S1_inconsistent_original_receipt_agrees S5_original_duplicate_key S6_original_number S7_original_bom \
         S8_claim_names_absent_member S9_astral_ids.candidate; do test -s "$W/derive/supp/$n.json" || { echo "missing input $n"; exit 1; }; done
chmod -R a+rwX "$W"   # disposable staging folder; lets the container user write on any host
$D run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$W:/w" rvr22-env bash -e -o pipefail /w/derive/run.sh > "$W/run.log"
$D run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$W:/w" rvr22-env bash -e -o pipefail /w/derive/run_supp.sh > "$W/run_supp.log"
cmp "$W/derive/out/baseline.txt" "$H/frozen-outputs/baseline.txt"
n=0
for a in "$H"/frozen-outputs/py/* "$H"/frozen-outputs/ts/*; do
  rt=$(basename "$(dirname "$a")"); cmp "$a" "$W/derive/out/$rt/$(basename "$a")"; n=$((n+1)); done
for a in "$H"/supplementary/outputs/*; do cmp "$a" "$W/derive/supp-out/$(basename "$a")"; n=$((n+1)); done
echo "REPLAY OK: baseline and $n archived files reproduced byte for byte; all commands exited 0"
