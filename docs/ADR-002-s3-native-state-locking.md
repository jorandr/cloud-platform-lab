# ADR-002: S3 native state locking instead of DynamoDB

**Status:** accepted · **Date:** 2026-12-03

## Context

Terraform state needs remote storage and a lock so two runs (my laptop and GitHub Actions) never write it at the same time. The classic pattern is an S3 bucket plus a DynamoDB table for the lock, and most tutorials still teach it.

## Decision

Store state in a single S3 bucket and lock it with `use_lockfile = true` (Terraform 1.11+). No DynamoDB table.

The bucket is versioned (rollback), encrypted with SSE-S3, blocks all public access, denies non-TLS requests and expires old versions after 30 days. `prevent_destroy` protects it from an accidental `terraform destroy`.

## Consequences

- One resource less to create, secure, pay for and explain.
- DynamoDB locking is deprecated in recent Terraform versions, so this is also the forward-compatible choice.
- Requires Terraform ≥ 1.11 everywhere, including CI (pinned in `versions.tf`).
- SSE-S3 instead of a customer-managed KMS key: saves ~1 $/month; acceptable because the bucket is private and TLS-only, and nothing sensitive is stored in state yet. Revisit if secrets ever land in state.
