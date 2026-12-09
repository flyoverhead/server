# Plan: drop the Vagrant harness

Tier: standard. Development tooling and docs only; no role, variable or default changes.

The molecule scenarios (PR #21) cover all four roles on Debian 12, Debian 13 and Ubuntu 24.04, both in CI and locally. The Vagrant harness duplicates that on one Debian 12 VMware Fusion VM: it runs by hand, it leaves sshd on port 22, and it also ships `systemd_networkd: []`.

What we lose:
- A run on a real VM. That is the only place timesyncd actually started, since its unit is skipped in containers (`ConditionVirtualization=!container`), so after this change only its config is checked.
- An arm64 run outside CI's x86_64 runners. The box was `bento/debian-12-arm64`; arm64 remains covered by local `task molecule` runs on Apple Silicon.

## Tasks

1. Remove the harness: files `Vagrantfile`, `tests/ansible.cfg`, `tests/inventory.yml`, `tests/playbook.yml`, `tests/group_vars/`, `tests/host_vars/`; test `git grep -n -i vagrant -- ':!docs' ':!CHANGELOG.md'`; done when it prints nothing. `tests/unit/` stays: CI and `task test` run it, and nothing in it reads the removed files.
2. Taskfile: files `Taskfile.yml`. Drop `deploy`, `destroy`, `provision`, `reload` and `play`, keeping `test` and `molecule`. Done when `task --list-all` shows only `test` and `molecule`.
3. Packaging and ignores: files `galaxy.yml` (drop the `.vagrant` and `Vagrantfile` entries from `build_ignore`, keep `tests`) and `.gitignore` (drop `.vagrant`). Done when `ansible-galaxy collection build` produces a tarball with no `tests/` and no `extensions/`.
4. Docs: files `README.md` (remove the Requirements Vagrant clause and the `### Vagrant` section; note under Molecule that timesyncd is checked only by its config), `CHANGELOG.md` (a `Removed` entry under `## 2026-12-09`). The historical CHANGELOG entries and `docs/changes/` stay as they are.

## Verification

- `YAMLLINT_CONFIG_FILE=.config/yamllint.yml yamllint .`
- `ansible-lint -c .config/ansible-lint.yml`
- `task test`
- `task --list-all`
- `ansible-galaxy collection build --output-path <scratch>`, then `tar tzf` to check its contents.
- No local molecule run: no role or molecule file changes. In CI, `galaxy.yml` counts as a harness path, so the PR runs all 12 molecule jobs.

## Deviations
