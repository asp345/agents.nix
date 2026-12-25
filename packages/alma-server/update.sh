#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

auth=()
[[ -n "${GH_TOKEN:-}" ]] && auth=(--oauth2-bearer "$GH_TOKEN")

releases=$(curl --retry 5 --retry-all-errors --retry-delay 10 -fsSL "${auth[@]}" "https://api.github.com/repos/yetone/alma-releases/releases?per_page=30")
release=$(jq -r '
  [.[] | select(.draft == false and .prerelease == false and (.tag_name | test("^v[0-9]+\\.[0-9]+\\.[0-9]+$")))
    | . as $r
    | ($r.tag_name | ltrimstr("v")) as $v
    | select(($r.assets | map(select((.digest // "") | startswith("sha256:")) | .name)) as $names
        | ($names | index("alma-server-" + $v + "-linux-x64.tar.gz")) != null
        and ($names | index("alma-server-" + $v + "-linux-arm64.tar.gz")) != null)]
  | max_by(.tag_name | ltrimstr("v") | split(".") | map(tonumber))' <<<"$releases")

if [[ "$release" == null ]]; then
  echo "no complete release yet" >&2
  exit 0
fi

version=$(jq -r '.tag_name | ltrimstr("v")' <<<"$release")

if [[ "$version" == "$(jq -r .version sources.json)" ]]; then
  exit 0
fi

hashes='{}'
for platform in linux-x64 linux-arm64; do
  digest=$(jq -r --arg name "alma-server-$version-$platform.tar.gz" '.assets[] | select(.name == $name) | .digest' <<<"$release")
  if [[ "$digest" != sha256:* ]]; then
    echo "missing digest for alma-server-$version-$platform.tar.gz" >&2
    exit 1
  fi
  hash=$(nix hash convert --hash-algo sha256 --to sri "${digest#sha256:}")
  hashes=$(jq --arg platform "$platform" --arg hash "$hash" '.[$platform] = $hash' <<<"$hashes")
done

jq -n --arg version "$version" --argjson hashes "$hashes" '{version: $version, hashes: $hashes}' >sources.json
