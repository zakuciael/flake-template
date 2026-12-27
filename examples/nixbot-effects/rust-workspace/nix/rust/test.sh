#!/usr/bin/env bash
set -euo pipefail

# New binaries may have no tests yet.
cargo nextest run --workspace --locked --no-tests=warn

# Nextest skips doctests. Cargo rejects --doc in binary-only workspaces.
doctests=$(cargo metadata --format-version 1 --no-deps --locked | jq 'any(.packages[].targets[]; .doctest)')
if [[ $doctests == true ]]; then
    cargo test --workspace --locked --doc
fi
