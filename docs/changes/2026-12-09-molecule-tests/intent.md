# Intent: molecule tests for every role

## Problem

The collection has no integration tests in CI. `ci.yml` runs yamllint, ansible-lint, a
collection build and pytest unit tests over templates and task files, but no role is ever run
against a real system. The only end-to-end harness is a local Vagrant box on VMware Fusion
(`Vagrantfile`, `tests/`), which runs by hand, covers Debian only, and deliberately skips the
sshd port move (`server_ssh_port: 22`). Regressions in `server`, `systemd`, `ohmyzsh` and
`fail2ban` reach real hosts before anything executes them.

## Outcome

- Every role (`fail2ban`, `ohmyzsh`, `server`, `systemd`) has a molecule scenario that runs
  converge, an idempotence pass and verify asserts against Debian 12, Debian 13 and
  Ubuntu 24.04.
- GitHub Actions runs those scenarios on free GitHub-hosted runners: on a pull request only the
  scenarios whose role (or the shared test harness) changed, on push to `main` and weekly all of
  them.
- A second converge that reports `changed` fails the job.
- After the scenarios pass, the README and role `meta/main.yml` list the platforms that are
  actually tested.
- The same pattern is reusable for the other flyoverhead collections and the keenetic role,
  which follow in their own changes.

## Affected

- Repository `flyoverhead/server`: new test harness, `.github/workflows/ci.yml`, README,
  `meta/main.yml` of each role, CHANGELOG.
- Contributors: a new local command to run molecule; the Vagrant harness stays.
- Role behaviour and variables: unchanged, except where a test exposes a real bug (fixed in
  this change only if small, otherwise recorded and split out).

## Constraints

- Free plans and open-source tools only: public repo on GitHub-hosted runners, molecule,
  ansible-core, community.docker, official distro base images.
- Tests must exercise the roles the way production does (SSH bootstrap with stock
  credentials, sshd port move), not bypass them through a `docker` connection.
- Must not run against real hosts.
- Existing `lint` job and its pins stay as they are.

## Open questions

- Which steps cannot run in a container (reboot, networkd takeover, kernel/time services) and
  how they are excluded without changing role defaults — settled in `spec.md`.
- Ubuntu 24.04 is called "untested capability" in `defaults/main.yml`; if the roles fail there
  for real reasons, does Ubuntu get fixed in this change or dropped from the matrix?

## Links

- Molecule collection layout: https://github.com/ansible/molecule/blob/main/docs/getting-started-collections.md
