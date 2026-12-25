#!/usr/bin/env bash
# Restore using only the repository nuget.config. User-level feed credentials,
# the global package cache, and the HTTP cache are ignored for the proof restore.
# GitHub Packages auth comes from NUGET_AUTH_TOKEN.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

if [[ -z "${NUGET_AUTH_TOKEN:-}" ]]; then
  echo "NUGET_AUTH_TOKEN must be set for a CI-like restore of the github feed."
  echo "User-level NuGet credentials are not used by this check."
  exit 1
fi

proof_dir="$(mktemp -d)"
trap 'rm -rf "$proof_dir"' EXIT

NUGET_PACKAGES="$proof_dir" dotnet restore StockEngine.slnx \
  --configfile nuget.config \
  --force \
  --no-http-cache

dotnet restore StockEngine.slnx --configfile nuget.config
