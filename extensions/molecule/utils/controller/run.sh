#!/bin/sh
# Runs molecule from a container on the test network: Docker Desktop on macOS
# does not route to container IPs. Usage: run.sh <scenario> [all|<distro>[,<distro>]] [molecule command]
set -eu

scenario=${1:?usage: run.sh <scenario> [all|debian12|debian13|ubuntu2404] [test|converge|verify|destroy]}
distro=${2:-all}
[ "$distro" = all ] && distro=
command=${3:-test}
root=$(git rev-parse --show-toplevel)

docker build -q -f "$root/extensions/molecule/utils/controller/Dockerfile" \
  -t molecule-controller:local "$root/extensions/molecule" >/dev/null
vars="$root/extensions/molecule/inventory/group_vars/molecule.yml"
subnet=$(awk '/^  subnet:/ {print $2}' "$vars")
ip_range=$(awk '/^  ip_range:/ {print $2}' "$vars")
docker network inspect molecule >/dev/null 2>&1 \
  || docker network create --subnet "$subnet" --ip-range "$ip_range" molecule >/dev/null

exec docker run --rm -t --network molecule \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$root:/work" \
  -v molecule-ansible:/root/.ansible \
  -v molecule-ssh:/root/.ssh \
  -e MOLECULE_DISTRO="$distro" \
  molecule-controller:local sh -ec '
    ansible-galaxy collection install -r extensions/molecule/requirements.yml >/dev/null
    ansible-galaxy collection install . --force >/dev/null
    molecule "$1" -s "$0"' "$scenario" "$command"
