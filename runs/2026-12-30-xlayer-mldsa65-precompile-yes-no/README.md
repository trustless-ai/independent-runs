# X Layer mainnet ML-DSA-65 precompile: yes/no control (30 Dec 2026)

**Question.** Does X Layer's ML-DSA-65 verification precompile, live on mainnet, accept a valid signature made by an independent FIPS 204 implementation? Does it reject a signature, message or public key with one byte changed?

**Answer at mainnet block 79,897,978.** Yes. It returned true for the valid signature (twice) and false for all four tampered cases.

| Case | Precompile output |
|---|---|
| valid `pk ‖ sig ‖ msg` | `0x…01` |
| signature byte 100 flipped | `0x…00` |
| message byte 0 flipped | `0x…00` |
| public-key byte 50 flipped | `0x…00` |
| another key's public key | `0x…00` |
| valid, again | `0x…01` |

## What was run

- **Chain:** X Layer mainnet, chain id 196, RPC `https://rpc.xlayer.tech`. Read-only `eth_call`: no transaction, no gas, no funded account.
- **Precompile:** `0x786c617965720000000000000000000000000100`, from okx/xlayer-reth [v0.0.8.2](https://github.com/okx/xlayer-reth/releases/tag/v0.0.8.2). That release is a hard fork scheduled at mainnet block 79,227,000.
  - Input is `pk(1952) ‖ sig(3309) ‖ msg`; output is one 32-byte word. This is the encoding in okx/xlayer-sdk `pqc/rust/ml-dsa/README.md`: pure FIPS 204 `ML-DSA.Verify`, empty context.
- **Signer:** [`@noble/post-quantum`](https://github.com/paulmillr/noble-post-quantum) 0.5.4, pinned in `package-lock.json`. It's a different implementation from the chain's `libcrux-ml-dsa` 0.0.12. Each run uses a fresh random key that never leaves the container.
- **Where:** Docker on a NAS, image `node:22-alpine` = `node@sha256:4d64b49e6c891c8fc821007cb1cdc6c0db7773110ac2c34bf2e6960adef62ed3` (Node 22.22.2).
- **Files:**
  - `run.sh` and `test.mjs`, as they ran. `run.sh` installed with `npm i`, which wrote the lockfile included here.
  - `output.txt`, the output of that run.
  - `replay.sh`, which reruns with `npm ci` from the lockfile and the pinned image digest. Tested from a fresh folder: same six results at block 79,898,008.

## Earlier control (same evening, not scripted here)

An all-zero input of 5,293 bytes returned a 32-byte zero word at both `…0100` (ML-DSA-65) and `…0101` (SLH-DSA-SHA2-128s). The neighbouring address `…0102` returned empty (`0x`), so both precompiles answer on mainnet.

## Not covered

- **SLH-DSA-SHA2-128s** (`…0101`) with a valid signature.
- **NIST ACVP ML-DSA-65 sigVer vectors.** Only one key and one message per run.
- **Gas actually charged.** The SDK gives `9000 + 6 × ceil(len(msg)/32)`, marked "not final". Not measured here.
- **Messages longer than 64 bytes**, and non-empty context strings.
- Whether **OKX Wallet** or any account type uses this precompile. This checks only the precompile.

## Rerun

```
sh replay.sh
```
Expect the same six lines as `output.txt`; the block number will differ.

License: CC0-1.0.
