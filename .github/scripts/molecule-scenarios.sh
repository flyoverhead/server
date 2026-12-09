#!/usr/bin/env bash
# Usage: molecule-scenarios.sh <event> [base-sha]; prints the scenarios to run as a JSON list.
set -euo pipefail

event=${1:?usage: molecule-scenarios.sh <event> [base-sha]}
base=${2:-}
dir=extensions/molecule
namespace=$(awk '/^namespace:/ {print $2}' galaxy.yml)
name=$(awk '/^name:/ {print $2}' galaxy.yml)

mapfile -t all < <(find "$dir" -mindepth 2 -maxdepth 2 -name molecule.yml -printf '%h\n' | xargs -n1 basename | sort)

json() { printf '%s\n' "$@" | jq -R . | jq -cs 'map(select(length > 0))'; }

if [[ $event != pull_request ]]; then
  json "${all[@]}"
  exit 0
fi

mapfile -t changed < <(git diff --name-only "$base"...HEAD)

for f in "${changed[@]}"; do
  if [[ $f =~ ^($dir/(config\.yml|inventory/|utils/|requirements\.)|requirements\.(txt|yml)$|galaxy\.yml$|\.github/(workflows/ci\.yml|scripts/molecule-)) ]]; then
    json "${all[@]}"
    exit 0
  fi
done

selected=()
for s in "${all[@]}"; do
  for f in "${changed[@]}"; do
    if [[ $f == "$dir/$s/"* ]]; then
      selected+=("$s"); break
    fi
    if [[ $f =~ ^roles/([^/]+)/ ]]; then
      role=${BASH_REMATCH[1]}
      if [[ $role == "$s" ]] || grep -qsE "$namespace\.$name\.$role([^[:alnum:]_]|\$)" "$dir/$s/prepare.yml"; then
        selected+=("$s"); break
      fi
    fi
  done
done

json "${selected[@]+"${selected[@]}"}"
