# Plan: molecule tests for every role

Tier: feature. Spec: `spec.md` in this folder.

## Tasks

1. Test image: files `extensions/molecule/utils/image/{Dockerfile,entrypoint.sh}`; test
   `docker build` for the three bases, run one container, `systemctl is-system-running` reaches
   `running|degraded`, `hostnamectl hostname x` succeeds, `ssh root@<ip>` with the password works
   from a container on the same network; done when all three bases pass.
2. Local controller: files `extensions/molecule/utils/controller/Dockerfile`, `Taskfile.yml`
   (task `molecule`); test `task molecule -- --version` prints molecule and ansible-core;
   done when the controller reaches the Docker socket and the `molecule` network.
3. Harness skeleton: files `extensions/molecule/{config.yml,requirements.yml}`,
   `inventory/hosts.yml`, `inventory/group_vars/molecule.yml`,
   `inventory/host_vars/ubuntu2404/main.yml`, `utils/playbooks/{create,destroy}.yml`,
   `.gitignore` (runtime host_vars), `galaxy.yml` (`build_ignore: extensions`); test
   `molecule create -s server` then `molecule destroy -s server` with and without
   `MOLECULE_DISTRO`; done when only the limited hosts are created and removed, and the
   generated key and runtime `ansible_host` files exist.
4. `server` scenario: files `extensions/molecule/server/{molecule.yml,converge.yml,verify.yml}`;
   test `task molecule -- server debian13`; done when converge, idempotence (0 changed) and
   verify pass, including the port move to 2222 and key-only login.
5. `server` on `debian12` and `ubuntu2404`: test `task molecule -- server <distro>`; done when
   both pass, or an Ubuntu failure is fixed (small) or the distro is dropped with a recorded
   reason.
6. `systemd` scenario: files `extensions/molecule/systemd/*`; test
   `task molecule -- systemd debian13`; done when idempotence is 0 changed and verify passes.
7. `ohmyzsh` scenario: files `extensions/molecule/ohmyzsh/*`; test
   `task molecule -- ohmyzsh debian13`; done when green.
8. `fail2ban` scenario: files `extensions/molecule/fail2ban/*`; test
   `task molecule -- fail2ban debian13`; done when green.
9. CI: file `.github/workflows/ci.yml` (`changes` and `molecule` jobs, `schedule`,
   `workflow_dispatch`); test `yamllint` / `ansible-lint` on the workflow and a dry run of the
   `changes` script locally against sample diffs (role change, harness change, docs-only);
   done when the scenario lists match the spec mapping.
10. Docs: files `README.md` (Testing section, `task molecule`), `CHANGELOG.md` section
    `## 2026-12-09`; done when written. Platform badge and `roles/*/meta/main.yml` Ubuntu entry
    only after task 11 shows Ubuntu green.
11. CI run: push the branch and open the PR (on explicit yes); done when all 12 matrix jobs pass
    on GitHub. Then the README badge and `meta/main.yml` platforms are updated in a follow-up
    commit on the same PR.

## Verification

```bash
yamllint .                                  # YAMLLINT_CONFIG_FILE=.config/yamllint.yml in CI
ansible-lint
ansible-galaxy collection build --output-path /tmp/build && tar -tzf /tmp/build/*.tar.gz | grep -c extensions   # expect 0
python3 -m pytest -q tests/unit
for s in server systemd ohmyzsh fail2ban; do task molecule -- "$s" debian13 test; done
task molecule -- server debian12,ubuntu2404 test
```

Then the GitHub Actions run of the PR: 12/12 `molecule` jobs green.

## Deviations

- 2026-12-09: containers run with `--cgroupns private`, not host: three host-cgroupns systemd
  containers took Docker Desktop down during the spike.
- 2026-12-09: the test image masks `systemd-binfmt` and the binfmt_misc mounts; a privileged
  container's systemd unregistered the Docker VM's binfmt handlers (Rosetta) on stop.
- 2026-12-09: no shared `prerequisites.yml`; each scenario's `prepare.yml` runs the roles it
  depends on directly.
- 2026-12-09: static IPs in the inventory replace runtime `host_vars` files, so `create.yml`
  writes nothing back and no `.gitignore` entry is needed.
- 2026-12-09: `run.sh` takes `<scenario> [all|<distro>[,<distro>]] [command]`.
- 2026-12-09: the `system | reboot` handler of `systemd` is not exercised: nft is the default on
  all three platforms, so `install | activate nftables` never notifies. Agreed with the user not
  to force legacy iptables in prepare; removing the dead task is a follow-up change.
- 2026-12-09: the `lint` job also installs `extensions/molecule/requirements.yml`, so
  ansible-lint resolves the `community.docker` modules in the create/destroy playbooks.
- 2026-12-09: scenario selection is `.github/scripts/molecule-scenarios.sh`, which reads each
  scenario's `prepare.yml` for role dependencies instead of a hardcoded map.
- 2026-12-09: `galaxy.yml` also ignores `.github`; the built collection shipped `ci.yml` before.
- 2026-12-09: real bug found by the `ohmyzsh` scenario fixed in this change (agreed with the
  user): `starship` has no apt package on Debian 12 or Ubuntu 24.04; installed from its pinned
  GitHub release instead. The powerlevel10k cleanup task was removed at the user's request.
- 2026-12-09: test credentials are `test-login-pw` / `test-root-pw`, not `molecule`: Ansible
  masks every occurrence of a password value in its output, and `molecule` is in every path.
- 2026-12-09: containers start with hostname `molecule-<host>` so the `server` role has to
  change it; the apt sources, `/etc/hosts` and resolv.conf stub asserts read content.
- 2026-12-09: `ohmyzsh_starship_target` maps `ansible_facts.architecture` to the release
  triple (armv7l uses `arm-unknown-linux-musleabihf`).
