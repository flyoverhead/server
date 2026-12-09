# Plan: drop the systemd role's iptables-nft alternatives task

Tier: standard. One task inside one role; no variable, default or handler changes.

The `install | activate nftables` task switches iptables, ip6tables, arptables and ebtables to their `-nft` alternatives and notifies `system | reboot`.
- `iptables-nft` is already the default alternative on Debian 12, Debian 13 and Ubuntu 24.04, so on every supported platform the task reports ok and the reboot never fires.
- The molecule `systemd` scenario showed this on all three distros: its verify asserts the `iptables-nft` value without the task ever changing anything.
- firewalld's own backend comes from `FirewallBackend` in `firewalld.conf` and does not depend on the alternatives.
- The `system | reboot` handler stays, because the networkd takeover still notifies it.

Caveat: a host whose admin switched iptables to legacy by hand is no longer switched back by this role.

## Tasks

1. Remove the task: files `roles/systemd/tasks/install.yml`; test `task molecule -- systemd all test`; done when the task is gone and the scenario passes converge, idempotence and verify on debian12, debian13 and ubuntu2404. The verify keeps asserting `iptables-nft`, which is now the distro default.
2. Docs: files `roles/systemd/README.md` (drop the "Switching iptables to the nftables backend also queues a reboot" bullet), `CHANGELOG.md` (a `Removed` entry under `## 2026-12-09`); done when no remaining doc mentions the alternatives switch: `grep -rn 'alternatives' roles/systemd README.md CHANGELOG.md` returns only the new CHANGELOG line.

## Verification

- `YAMLLINT_CONFIG_FILE=.config/yamllint.yml yamllint .`
- `ansible-lint -c .config/ansible-lint.yml`
- `task test` (pytest tests/unit)
- `task molecule -- systemd all test`, and `task molecule -- fail2ban all test`, because `fail2ban`'s `prepare.yml` runs the `systemd` role.
- In CI, the PR's `changes` job selects `systemd` and `fail2ban`, and their 6 jobs must pass.

## Deviations

- 2026-12-09: Added on request, so this PR can merge with a green pipeline. The Ubuntu molecule `host_vars` takes `-security` from `security.ubuntu.com` (`extensions/molecule/inventory/host_vars/ubuntu2404/main.yml`, `extensions/molecule/server/verify.yml`, the comment in `roles/server/defaults/main.yml`, CHANGELOG Fixed). The reason: `archive.ubuntu.com` servers 404'd on a fresh `noble-security` package (`libheif 1.17.6-1ubuntu4.11`) twice in CI. A probe found 2 of 13 backends still missing it. This is a harness path, so CI runs all 12 jobs.
