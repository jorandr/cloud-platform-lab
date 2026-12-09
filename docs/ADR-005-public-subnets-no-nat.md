# ADR-005: Public subnets, no NAT gateway

**Status:** accepted · **Date:** 2026-12-09

## Context

Render tasks need outbound access: pull the image from ECR, read takes from S3, write logs to CloudWatch and load web fonts. The textbook layout puts tasks in private subnets and sends that traffic through a NAT gateway.

A NAT gateway costs ~0.05 $/hour whether anything uses it or not, about 32 €/month plus data processing. That is thirty times the budget of the whole lab, for tasks that run a few minutes a week.

## Decision

- Two **public** subnets in two availability zones, routed to an internet gateway (free). No NAT gateway, no private subnets.
- Render tasks get a public IP only while they run, and their security group has **no inbound rules**: nothing on the internet can open a connection to them. Outbound is limited to HTTPS (443).
- The VPC's **default security group is emptied**, so nothing can fall back on its allow-all-between-members rule.
- A **gateway VPC endpoint for S3** (free) keeps takes and renders on AWS's network instead of the internet gateway.

## Consequences

- Security comes from the security group, not from the subnet being private. With no inbound rules the practical exposure is the same for a batch job that serves nothing.
- Each running task uses a public IPv4 address (~0.005 $/hour while it runs): a fraction of a cent per render.
- If the lab ever runs something long-lived or that must not have a public IP, the answer is private subnets plus VPC interface endpoints (ECR, Logs) or a NAT gateway, revisited with real costs.
