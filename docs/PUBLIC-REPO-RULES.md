# What never goes into this repo

This repository is public: it is part of a portfolio. Anything pushed here should be treated as published, forever (forks, caches and clones keep it even after a revert).

## Never commit

| What | Why | Where it lives instead |
| --- | --- | --- |
| Raw video takes, voice-over audio, rendered reels | Personal footage, large files, and the brand's unpublished content | S3 (`uploads/`, `renders/`), never git |
| Terraform state and plans (`*.tfstate`, `*.tfplan`) | Can contain resource details and secrets | The state bucket; plans are deleted after `apply` |
| Credentials of any kind: access keys, tokens, `.env`, private keys | Anyone could use them | Nowhere: CI uses OIDC, local work uses `aws login` |
| Real `*.tfvars` values | May hold account-specific or personal data | Local only; commit `*.tfvars.example` with placeholders |
| Client data: names, phone numbers, addresses, conversations | Not mine to publish (GDPR) | Not in this lab at all |
| Anything from my employer: code, hostnames, IPs, ticket keys, internal names | Confidential | Not in this lab at all |

## What is fine to publish

- Account ID, role and bucket names, ARNs: they are identifiers, not secrets. Without credentials they grant nothing.
- The Remotion template and brand colors used by the render pipeline.
- Costs, ADRs and architecture diagrams.

## Enforced by

- `.gitignore`: state, plans, tfvars, env files, keys and media files.
- No long-lived AWS credentials exist to leak: the account has no IAM users.
- Before every push: `git diff --cached --stat` and a look at anything unexpected.
