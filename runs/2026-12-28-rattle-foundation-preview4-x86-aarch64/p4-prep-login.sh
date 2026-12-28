#!/bin/bash
# LOGIN NODE (network), light. rattle-foundation v0.1.0-preview.4 (released 27 Dec 14:24Z): the tag's commit, x86 crates
# prefetched (--locked) for AnTT and Mathlib's translator, and the release's x86 Linux AnTT package checked against the
# release's own SHA256SUMS. Nothing is built or run here except git, cargo fetch, curl and sha256sum.
set -euo pipefail
R=/projects/F202600071INOVIAVERTICECRIATIVO/rattle-replay; TC=nightly-2026-08-15; TAG=v0.1.0-preview.4
P4=9e57822798fe1ee3dd8db771fc9cd88ac631c053; REL=$R/release/preview4
export RUSTUP_HOME=$R/x86_64/rustup CARGO_HOME=$R/x86_64/cargo PATH=$R/x86_64/cargo/bin:$PATH
cd $R/src/rattle-foundation; git fetch -q --tags origin
test "$(git rev-parse "$TAG^{commit}")" = $P4 || { echo "tag does not name $P4"; exit 1; }
git show $P4:antt/rust-toolchain.toml | grep -q "channel = \"$TC\"" || { echo "toolchain pin changed"; exit 1; }
git show $P4:antt/mathlib/NOTICE.md | grep -q 56a005855ea17e0b0958f73ec801ae140b0a1679 || { echo "Mathlib pin changed"; exit 1; }
git merge-base --is-ancestor fd9f8ad11 $P4 && echo "#618's fix (squashed fd9f8ad1) is in the tag"
W=$R/src/rf-p4; rm -rf $W; git clone -q --shared --no-checkout $R/src/rattle-foundation $W; git -C $W -c advice.detachedHead=false checkout -q $P4
(cd $W/antt && cargo +$TC fetch --locked -q) && (cd $W/antt/mathlib/tools/translate && cargo +$TC fetch --locked -q) && echo "x86 crates fetched"
mkdir -p $REL; cd $REL
for f in SHA256SUMS antt-x86_64-linux.tar.gz; do curl -fsSL --retry 3 -o $f https://github.com/rattle-foundation/rattle/releases/download/$TAG/$f; done
grep -E "[ *]antt-x86_64-linux.tar.gz$" SHA256SUMS | sha256sum -c - && echo "release package matches the release's SHA256SUMS"
mkdir -p x86_64 && tar -xzf antt-x86_64-linux.tar.gz -C x86_64 && find x86_64 -type f -perm -u+x | xargs sha256sum | tee x86_64.bin.sha256
sha256sum SHA256SUMS antt-x86_64-linux.tar.gz > downloaded.sha256; date -u +%FT%TZ > downloaded.at
