# Plan: molecule scenario selection fails on git errors

Tier: standard. Found while reviewing the same script in the docker collection.

## Problem

`.github/scripts/molecule-scenarios.sh` read `find` and `git diff` through
`mapfile < <(...)`. `set -euo pipefail` does not see a failure inside a process
substitution. Reproduced with the script from `main` in `debian:13`:

```
$ molecule-scenarios.sh pull_request deadbeef
fatal: ambiguous argument 'deadbeef...HEAD': unknown revision or path not in the working tree.
[]
rc=0
$ molecule-scenarios.sh pull_request ""
[]
rc=0
```

`[]` makes CI skip the molecule job, so the PR shows green with no tests run.

## Tasks

1. `.github/scripts/molecule-scenarios.sh`: capture `find` and `git diff` into
   variables first, then `mapfile <<<`; fail when `pull_request` has no base.
   Done when: bad base exits 128, empty base exits 1, other cases unchanged.
2. `CHANGELOG.md`: Fixed entry under `2026-12-09`.

## Verification

- `shellcheck .github/scripts/molecule-scenarios.sh`
- Dry run in `debian:13` (GNU find, git, jq):

  | Case | Result |
  |---|---|
  | push | all 4 scenarios |
  | PR base `c39c117~1` (harness change) | all 4 |
  | PR base `HEAD` (no change) | `[]` |
  | empty base | exit 1 |
  | bad base | exit 128 |
- CI on the PR: `changes` selects all 4 scenarios (the script is a harness
  path), so all 12 molecule jobs run.

## Deviations

None.
