# ADR-001: Single region, eu-north-1 (Stockholm)

**Status:** accepted · **Date:** 2026-12-03

## Context

The lab needs one region for everything regional (S3, ECR, ECS Fargate, EventBridge, CloudWatch). The first choice was `eu-west-1` (Ireland): the usual default for Spain, with the broadest service catalogue in the EU.

The account lives in an AWS Organization created by the free-plan sign-up, which attaches an SCP called `AdvancedModeRegionRestriction`. Its `RegionFloor` statement denies every action outside `us-east-1`, `us-west-2` and `eu-north-1` (plus a few global endpoints). Every attempt to use `eu-west-1` failed, starting with `aws login` itself (`Bad request` from `eu-west-1.signin.aws.amazon.com`). The management account was not affected, because SCPs never apply to it, which made the cause look like a login problem at first.

## Decision

Run the whole lab in `eu-north-1`:

- It is the only EU region the SCP allows (GDPR: data stays in the EU).
- It has every service the plan needs, including Fargate Spot.
- It is among the cheapest EU regions.

The region is a single Terraform variable (`var.region`) and the `lab` CLI profile's default, so it is set in one place per tool. Global services (IAM, CloudFront) still go through `us-east-1`, which the SCP allows.

## Consequences

- Latency from Spain is higher than Ireland's, which does not matter for batch video rendering.
- Changing region later means editing the SCP from the management account, not just the variable. That is deliberate: the guardrail lives above the workload account.
- Lesson kept for interviews: choose the region from the organization's policies first, then from latency and cost.
