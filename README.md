# `flyoverhead.server`

[![Version](https://img.shields.io/badge/version-4.1.0-blue)](galaxy.yml)
[![ansible-core](https://img.shields.io/badge/ansible--core-%E2%89%A52.16-black?logo=ansible&logoColor=white)](https://docs.ansible.com/ansible-core/devel/index.html)
[![License](https://img.shields.io/badge/license-GPL--3.0--only-green)](https://www.gnu.org/licenses/gpl-3.0)
[![Platform](https://img.shields.io/badge/platform-Debian%2012%20%7C%2013%20%7C%20Ubuntu%2024.04-A81D33?logo=debian&logoColor=white)](#-supported-os)
[![Roles](https://img.shields.io/badge/roles-4-orange)](#-roles)

Remote server configuration: the base Debian/Ubuntu setup, systemd networking and
firewalling, a zsh login shell and fail2ban.

These roles configure a machine you already have. Provisioning it — creating
the VPS at a provider — is out of scope.

## 🚀 Quick Start

### Requirements

- `ansible-core >=2.16`

- Collections: `ansible.posix >=1.5.4`, `community.general >=8.0.0`

- `jmespath` on the controller (the `systemd` role uses the `json_query` filter)

- Outbound access to `github.com`: the `server` role's `uv` install pulls a
  pinned release tarball from `github.com/astral-sh/uv` on every fresh host

- Task `>=3.20` and Docker for the molecule tests; Vagrant and a VMware Fusion
  provider for the Vagrant harness

### Installation

Installing the collection dependencies:

```bash
ansible-galaxy collection install -r requirements.yml
uv pip install --python "$HOME/.venv/bin/python" -r requirements.txt
```

Installing the collection itself:

```bash
ansible-galaxy collection install git+https://github.com/flyoverhead/server.git
```

### Roles usage

Full documentation and usage examples of role `<role>` can be found in
`roles/<role>/README.md`.

Run `flyoverhead.server.server` first, on every host. It creates the login user
and sudo rights the later roles connect with, and settles the sshd port that
`systemd` opens in firewalld and `fail2ban` watches. Then `systemd`, because
`fail2ban` bans through firewalld rich rules and cannot start without it.
`ohmyzsh` is independent and can go anywhere.

### Example Playbook

```yaml
---
- hosts: all
  gather_facts: true
  vars:
    ansible_port: 33731
    default_user: root
    default_password: '{{ vault_image_root_password }}'
  roles:
    - flyoverhead.server.server
    - flyoverhead.server.systemd
    - flyoverhead.server.ohmyzsh
    - flyoverhead.server.fail2ban
```

`ansible_port` must not be 22. The `server` role finds the host on 22 and moves
sshd to `ansible_port`; see [roles/server/README.md](roles/server/README.md).

Two variables are deliberately unprefixed — `default_user` and
`default_password` — because a sibling role outside this collection reads the
same names. They are the stock credentials of the untouched image, used only to
bootstrap the first run.

## 🖥 Supported OS

| OS | Status |
| :--- | :--- |
| Debian 12 "Bookworm" (AArch64, x86_64) | Tested (molecule) |
| Debian 13 "Trixie" (AArch64, x86_64) | Tested (molecule) |
| Ubuntu 24.04 "Noble" (AArch64, x86_64) | Tested (molecule); replace `server_default_apt_sources` with the Ubuntu archive |

x86_64 runs in CI on every change; AArch64 was run locally. Everything is
apt-based and Debian-family only. The `systemd` role installs
`libnss-resolve` instead of `systemd-resolved` below Debian 12, but nothing
older is tested.

## 📦 Roles

| Name | Description |
| :--- | :--- |
| [`server`](roles/server/README.md) | Login user, sudo, authorized keys, sshd port, apt sources, hostname, timezone, base packages |
| [`systemd`](roles/systemd/README.md) | firewalld on nftables, systemd-networkd, systemd-resolved, systemd-timesyncd |
| [`ohmyzsh`](roles/ohmyzsh/README.md) | Oh My Zsh, starship prompt, plugins |
| [`fail2ban`](roles/fail2ban/README.md) | fail2ban with an `[sshd]` jail and optional Telegram notifications |

## ⚠️ Gotchas

Three things here rewrite state rather than adding to it. All are documented per
role, collected once here:

- **`server` resets `/etc/ssh/sshd_config` to the Debian stock file** from
  `/usr/share/openssh/sshd_config` and puts its own settings in
  `sshd_config.d/00-server.conf`: `Port`, `PermitRootLogin no`,
  `PubkeyAuthentication yes`, `PasswordAuthentication no`,
  `KbdInteractiveAuthentication no`. Local edits to the main file are lost (a
  timestamped backup is kept); customise sshd with a later drop-in instead.
  sshd keeps the first value it reads, so `00-` wins over cloud-init's
  `50-cloud-init.conf` and any other drop-in. **Password login is off** — the
  controller key in `server_user.authorized_ssh_keys` must work before the run.
- **`server` empties `/etc/apt/sources.list`** to a comment (the previous
  content is kept as a timestamped backup) and writes every repository as a
  deb822 drop-in under `sources.list.d`, one file per merged
  `server_*_apt_sources` entry. An entry overwrites an image-shipped file of
  the same name; anything not named by an entry or by
  `server_apt_disable_sources` is left alone.
- **`systemd` with a non-empty `systemd_networkd` takes networking over.** It
  deletes every top-level `.link`/`.netdev`/`.network` file under
  `/etc/systemd/network` it did not just write, appends the default-route
  interface with its current address and prefix if the list omits it,
  overwrites `/etc/network/interfaces`, masks the legacy `networking` service
  and, on the first takeover, reboots. The default is `[]`, which skips all of
  it.

## 🧪 Testing

### Molecule

Every role has a molecule scenario under `extensions/molecule/<role>/`, run in
CI on Debian 12, Debian 13 and Ubuntu 24.04. Each run builds a systemd
container per distribution from the official image and drives it over SSH the
way a fresh VPS is driven: first contact as `root` with a password, the
`server` role creates the login user, moves sshd to port 2222 and switches to
key-only login. Scenarios that depend on other roles run them in `prepare.yml`.
The sequence is converge, idempotence (any `changed` fails), verify.

```bash
task molecule -- server                 # all three distributions
task molecule -- systemd debian13       # one distribution
task molecule -- fail2ban debian12,ubuntu2404 converge   # any molecule command
```

`task molecule` runs molecule in a controller container on the test network,
because Docker Desktop on macOS does not route to container IPs; it needs only
Docker. On Linux, `MOLECULE_DISTRO=debian13 molecule test -s server` works
directly after installing `sshpass` (the first contact logs in with a password),
`pip install -r extensions/molecule/requirements.txt`,
`ansible-galaxy collection install -r extensions/molecule/requirements.yml`
and `ansible-galaxy collection install .`.

CI runs the scenarios whose role, or a role their `prepare.yml` runs, changed
in a pull request; push to `main`, the Monday schedule and a manual run test
everything. Not covered in containers: the networkd takeover
(`systemd_networkd`), `server_upgrade`, and timesyncd actually running
(`ConditionVirtualization=!container`; only its config is checked).

### Vagrant

```bash
task deploy      # vagrant up, then run tests/playbook.yml against it
task provision   # re-run the playbook
task destroy
```

The harness leaves sshd on port 22 so `vagrant ssh` keeps working, so the sshd
port migration in `server/tasks/ssh.yml` is covered by molecule only.
`tests/group_vars/systemd.yml` likewise ships `systemd_networkd: []`, with the
networkd definition commented out, for the reason given in that file.

## 📄 License

GPL-3.0-only, except the `fail2ban` role, which began as a fork of
[`robertdebock.fail2ban`](https://github.com/robertdebock/ansible-role-fail2ban)
and keeps its original Apache-2.0 licence.
