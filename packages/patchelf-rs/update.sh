#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

auth=()
[[ -n "${GH_TOKEN:-}" ]] && auth=(--oauth2-bearer "$GH_TOKEN")

release=$(curl --retry 5 --retry-all-errors --retry-delay 10 -fsSL "${auth[@]}" https://api.github.com/repos/asp345/patchelf-rs/releases/latest)
version=$(jq -r .tag_name <<<"$release" | sed 's/^v//')

if [[ "$version" == "$(jq -r .version sources.json)" ]]; then
  exit 0
fi

hashes='{}'
for platform in x86_64 aarch64; do
  name="patchelf-rs-$version-$platform.tar.gz"
  digest=$(jq -r --arg name "$name" '.assets[] | select(.name == $name) | .digest' <<<"$release")
  if [[ "$digest" != sha256:* ]]; then
    echo "missing digest for $name" >&2
    exit 1
  fi
  hash=$(nix hash convert --hash-algo sha256 --to sri "${digest#sha256:}")
  hashes=$(jq --arg platform "$platform" --arg hash "$hash" '.[$platform] = $hash' <<<"$hashes")
done

jq -n --arg version "$version" --argjson hashes "$hashes" '{version: $version, hashes: $hashes}' >sources.json
