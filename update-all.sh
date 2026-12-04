#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

push=true
build=true

usage() {
  cat <<'EOF'
Usage: ./update-all.sh [--no-build] [--no-push]

Runs every packages/*/update.sh, builds the changed packages, commits each one
as "<name>: v<version>", and pushes to the upstream branch.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-build) build=false ;;
    --no-push) push=false ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 1 ;;
  esac
  shift
done

if [[ -z "${GH_TOKEN:-}" ]] && command -v gh >/dev/null; then
  GH_TOKEN=$(gh auth token 2>/dev/null || true)
  export GH_TOKEN
fi

for script in packages/*/update.sh; do
  echo "$script"
  "$script"
done

mapfile -t changed < <(git status --porcelain -- packages | cut -d/ -f2 | sort -u)
if [[ ${#changed[@]} -eq 0 ]]; then
  echo "all packages are up to date"
  exit 0
fi

if $build; then
  case "$(uname -m)" in
    x86_64) system=x86_64-linux ;;
    aarch64) system=aarch64-linux ;;
    *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
  esac
  attrs=()
  for name in "${changed[@]}"; do
    attrs+=(".#packages.$system.$name")
  done
  nix build -L --no-link "${attrs[@]}"
fi

for name in "${changed[@]}"; do
  dir="packages/$name"
  version=$(jq -r .version "$dir/sources.json")
  git add "$dir"
  git commit -m "$name: v$version"
done

if $push; then
  upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}')
  git fetch origin
  git rebase "$upstream"
  git push origin HEAD
fi
