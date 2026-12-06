# ADR-003: GitHub Actions reaches AWS through OIDC, scoped to one repo

**Status:** accepted · **Date:** 2026-12-05

## Context

CI needs AWS credentials to run `terraform plan`. The usual shortcut is an IAM user with an access key stored as a GitHub secret: it never expires, has to be rotated by hand, and anyone who leaks it has standing access to the account.

## Decision

GitHub Actions authenticates with OIDC. Each run gets a token signed by GitHub, exchanges it with STS (`AssumeRoleWithWebIdentity`) for credentials that last at most one hour, and no secret is ever stored in GitHub. The account has no IAM users and no access keys.

The role's trust policy pins both claims with `StringEquals`:

- `aud` = `sts.amazonaws.com`
- `sub` = `repo:jorandr@74513985/cloud-platform-lab@1479511163:ref:refs/heads/main` or `…:pull_request`

The `sub` uses GitHub's immutable-ID format (`owner@owner_id/repo@repo_id`). The first version of this policy used plain names (`repo:jorandr/cloud-platform-lab:…`) and every run failed with `Not authorized to perform sts:AssumeRoleWithWebIdentity`; decoding the token's claims in the workflow showed the real `sub`. The IDs are an improvement, not a nuisance: if the repo were ever deleted or renamed and someone recreated `jorandr/cloud-platform-lab`, the new repo would get a different ID and could not inherit this trust (repojacking).

Permissions are written by hand and only cover what `plan` needs on this layer: read the state bucket's configuration, read/write the state object and its `.tflock` (plan takes the lock), and read the OIDC provider and the role itself.

## The mistake this avoids

A wildcard in `sub` (`repo:*`, or `StringLike` with `repo:jorandr/*` on a shared org) lets workflows from other repositories assume the role. With `repo:*`, any public repository on GitHub could request credentials for this account. The provider only proves the token came from GitHub; the `sub` condition is what proves it came from *this* repo.

## Consequences

- Zero long-lived credentials to rotate or leak.
- Forks cannot assume the role: their `sub` names a different repo.
- The policy has to grow by hand as new layers land (ECR, ECS…). That is deliberate: each addition is a visible diff in a PR.
- Apply (as opposed to plan) will get its own role, limited to `main`, when `apply.yml` arrives.
