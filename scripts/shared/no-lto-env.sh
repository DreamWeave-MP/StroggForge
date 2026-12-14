#!/usr/bin/env bash
# Build without cross-language LTO for the rest of the job: rustc emits machine code and lld only
# links, instead of generating every binary's code at link time. For test and check builds whose
# binaries nobody measures or ships.
#
# RUSTFLAGS replaces a repository's [target] rustflags rather than adding to them, so clang and lld
# still link and -Clinker-plugin-lto is dropped. l3i's build script then warns about the unverified
# toolchain instead of refusing it, through L3I_UNVERIFIED_TOOLCHAIN. Apple targets build without
# -Clinker-plugin-lto already, so macOS keeps its environment, and with it the default branch's
# cache partition.
#
# Run it after setup-llvm.sh and before cache-partition.sh, which names the partition from these
# variables. Writes them to GITHUB_ENV.
set -euo pipefail

case "${RUNNER_OS:-$(uname -s)}" in
  Linux)
    vars=("RUSTFLAGS=-Clinker=clang -Clink-arg=-fuse-ld=lld" "L3I_UNVERIFIED_TOOLCHAIN=1")
    ;;
  Windows|MINGW*|MSYS*|CYGWIN*)
    # Doctests link through rustdoc, which reads RUSTDOCFLAGS instead.
    vars=("RUSTFLAGS=-Clinker=lld-link" "RUSTDOCFLAGS=-Clinker=lld-link" "L3I_UNVERIFIED_TOOLCHAIN=1")
    ;;
  *)
    echo "no-lto-env: ${RUNNER_OS:-$(uname -s)} builds without cross-language LTO already"
    exit 0
    ;;
esac

for var in "${vars[@]}"; do
  echo "no-lto-env: $var"
  if [[ -n "${GITHUB_ENV:-}" ]]; then
    echo "$var" >> "$GITHUB_ENV"
  fi
done
