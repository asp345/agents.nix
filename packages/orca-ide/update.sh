#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

auth=()
[[ -n "${GH_TOKEN:-}" ]] && auth=(--oauth2-bearer "$GH_TOKEN")

releases=$(curl --retry 5 --retry-all-errors --retry-delay 10 -fsSL "${auth[@]}" 'https://api.github.com/repos/stablyai/orca/releases?per_page=30')
release=$(jq '
  [.[] | select(.draft == false and .prerelease == false and (.tag_name | test("^v[0-9]+\\.[0-9]+\\.[0-9]+$")))
    | . as $release
    | (.tag_name | ltrimstr("v")) as $version
    | select(($release.assets | map(select((.digest // "") | startswith("sha256:")) | .name)) as $names
        | ($names | index("orca-ide_" + $version + "_amd64.deb")) != null
        and ($names | index("orca-ide_" + $version + "_arm64.deb")) != null)]
  | max_by(.tag_name | ltrimstr("v") | split(".") | map(tonumber))' <<<"$releases")

if [[ "$release" == null ]]; then
  echo 'no complete Orca desktop release yet' >&2
  exit 0
fi

version=$(jq -r '.tag_name | ltrimstr("v")' <<<"$release")
if [[ -f sources.json && "$version" == "$(jq -r .version sources.json)" ]]; then
  exit 0
fi

hashes='{}'
for arch in amd64 arm64; do
  digest=$(jq -r --arg name "orca-ide_${version}_${arch}.deb" '.assets[] | select(.name == $name) | .digest' <<<"$release")
  hash=$(nix hash convert --hash-algo sha256 --to sri "${digest#sha256:}")
  hashes=$(jq --arg arch "$arch" --arg hash "$hash" '.[$arch] = $hash' <<<"$hashes")
done

jq -n --arg version "$version" --argjson hashes "$hashes" '{version: $version, hashes: $hashes}' >sources.json
