#!/bin/sh
# Rerun the X Layer ML-DSA-65 precompile yes/no control. Read-only: eth_call only, no key leaves the container, no gas.
# Needs Docker and network access to npm and https://rpc.xlayer.tech. Prints the same six lines as output.txt (block number differs).
set -e
cd "$(dirname "$0")"
docker run --rm -v "$PWD":/w -w /w -e HOME=/tmp --user "$(id -u):$(id -g)" \
  node@sha256:4d64b49e6c891c8fc821007cb1cdc6c0db7773110ac2c34bf2e6960adef62ed3 \
  sh -e -c 'npm ci --silent >/dev/null && node test.mjs'
