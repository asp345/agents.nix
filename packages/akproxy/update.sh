#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

auth=()
[[ -n "${GH_TOKEN:-}" ]] && auth=(--oauth2-bearer "$GH_TOKEN")

release=$(curl --retry 5 --retry-all-errors --retry-delay 10 -fsSL "${auth[@]}" https://api.github.com/repos/aghub-app/akproxy/releases/latest)
version=$(jq -r .tag_name <<<"$release" | sed 's/^v//')

if [[ "$version" == "$(jq -r .version sources.json)" ]]; then
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl --retry 5 --retry-all-errors --retry-delay 10 -fsSL \
  "https://github.com/aghub-app/akproxy/archive/refs/tags/v$version.tar.gz" \
  -o "$tmp/akproxy.tar.gz"
tar -xzf "$tmp/akproxy.tar.gz" -C "$tmp"
srcHash=$(nix hash path --type sha256 --sri "$tmp/akproxy-$version")

case "$(uname -m)" in
  x86_64) system=x86_64-linux ;;
  aarch64) system=aarch64-linux ;;
  *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac
repo=$(cd ../.. && pwd)
orig=$(<sources.json)

restore() {
  printf '%s\n' "$orig" >sources.json
}

prefetch_hash() {
  local attr="$1"
  local output hash
  output=$(nix build --no-link "path:$repo#packages.$system.akproxy.$attr" 2>&1 || true)
  hash=$(sed -n 's/^.*got: *\(sha256-[A-Za-z0-9+/=]*\).*$/\1/p' <<<"$output" | head -n1)
  if [[ -z "$hash" ]]; then
    printf '%s\n' "$output" >&2
    return 1
  fi
  printf '%s\n' "$hash"
}

jq -n --arg version "$version" --arg srcHash "$srcHash" \
  '{version: $version, srcHash: $srcHash, pnpmDepsHash: "", vendorHash: ""}' >sources.json

if ! pnpmDepsHash=$(prefetch_hash pnpmDeps); then
  restore
  exit 1
fi
if ! vendorHash=$(prefetch_hash goModules); then
  restore
  exit 1
fi

jq -n --arg version "$version" --arg srcHash "$srcHash" \
  --arg pnpmDepsHash "$pnpmDepsHash" --arg vendorHash "$vendorHash" \
  '{version: $version, srcHash: $srcHash, pnpmDepsHash: $pnpmDepsHash, vendorHash: $vendorHash}' >sources.json
