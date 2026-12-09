# Plan: consistent Ubuntu mirror for molecule

Tier: standard. Bug fix in the test harness only; no role behaviour changes.

## Reproduction

There is no harness to lock a test against, so the evidence is recorded here and the fix is not test-locked.

- CI run 48317964611 (push to main at `2acf230`), job `molecule (fail2ban, ubuntu2404)`, failed with `404 Not Found [IP: 91.189.92.23 80]` from `security.ubuntu.com` for `libheif*_1.17.6-1ubuntu4.11`. Two earlier runs failed the same way from `archive.ubuntu.com`.
- Launchpad shows the package published to `noble-security` at 2026-12-09 11:09 UTC.
- About 3.5 hours later, every backend IP returned 200 or 404 for that file at random, under both host names. `archive.` and `security.ubuntu.com` resolve to the same pool, so the PR #22 change to `security.ubuntu.com` could not help.
- `apt-get download libheif1` failed 1 time in 6 without retries and 2 times in 6 with `Acquire::Retries=5`, so apt retries don't help either.
- `azure.archive.ubuntu.com` returned 200 for the file 6 times out of 6, and its `noble-security` index lists the same version.

## Tasks

1. Mirror: files `extensions/molecule/inventory/host_vars/ubuntu2404/main.yml`. amd64 uses `azure.archive.ubuntu.com` for both entries, and arm64 keeps `ports.ubuntu.com`. Test: CI `molecule (*, ubuntu2404)` jobs. Done when all four pass.
2. Docs: files `CHANGELOG.md` (replace the PR #22 entry, which named the wrong cause) and `roles/server/defaults/main.yml` (generic wording in the Ubuntu comment).

## Verification

- `YAMLLINT_CONFIG_FILE=.config/yamllint.yml yamllint .`
- `ansible-lint -c .config/ansible-lint.yml`
- `task molecule -- server ubuntu2404`. This runs locally on arm64, so it only proves the template still renders; the amd64 mirror is proven by CI.
- CI: all 12 jobs, since `inventory/` is a harness path.

## Deviations
