# Costs

Running log of what this lab really costs. Budget: **5 $/month**, with alerts at 50 %, 80 %, 100 % and forecast, set in the management account before the first resource existed.

How to read the real figure (management account, Cost Explorer lives in `us-east-1`):

```bash
aws ce get-cost-and-usage --profile mgmt --region us-east-1 \
  --time-period Start=2026-12-01,End=2026-12-08 --granularity MONTHLY \
  --metrics UnblendedCost --group-by Type=DIMENSION,Key=LINKED_ACCOUNT
```

## Week 1 · 1–7 Dec 2026

| Resource | Layer | Why it costs what it costs | Estimate |
| --- | --- | --- | --- |
| S3 state bucket (one 13 KB object, versioned) | 00-bootstrap | Storage is fractions of a cent; a few hundred GET/PUT requests from plans and locks | ~0.00 $ |
| IAM OIDC provider, role, role policy | 00-bootstrap | IAM is free | 0.00 $ |
| GitHub Actions minutes | CI | Public repo: free | 0.00 $ |
| **Total** | | | **0.00 $** |

**Confirmed with Cost Explorer on 2026-12-07** (1–7 Dec, unblended, by account):

| Account | Cost |
| --- | --- |
| 045878925532 · jorge-cloud-lab | -0.0000000001 $ (rounding: fractions of a cent of S3 requests, covered by the free plan) |
| 386105206234 · management | 0 $ |
| 927216138906 · identity delegated admin | 0 $ |

Nothing in the lab runs by the hour yet: no compute, no load balancer, no NAT gateway, no public IPv4. Costs start in week 2, when Fargate renders arrive (expected ~0.35 €/month at 10 renders of ~10 min).

## Week 2 · 7–13 Dec 2026

| Resource | Layer | Why it costs what it costs | Estimate |
| --- | --- | --- | --- |
| VPC, subnets, internet gateway, route table, security groups, S3 gateway endpoint | 10-platform | All free | 0.00 $ |
| uploads and renders buckets | 10-platform | Objects expire after 7 and 30 days | cents |
| ECR image `render:4d6ac9cd9187` (616 MB compressed) | 10-platform | ~0.10 $/GB-month | ~0.06 $/month |
| ECS cluster, task definition, IAM roles, log group | 20-render | Free until a task runs | 0.00 $ |
| First Fargate render (4 vCPU, 8 GB, ARM64) | 20-render | Pending: measured with `make render` | — |

### Render: Mac vs Fargate (to fill after `make render VIDEO=facturas`)

| Where | CPU / memory | Wall time | Cost per render |
| --- | --- | --- | --- |
| Mac, Docker (B1) | 10 CPU / 8 GB | 65 s | 0 € |
| Fargate ARM64 (B4) | 4 vCPU / 8 GB | — | — |

## Cost traps kept out on purpose

- NAT gateway (~32 €/month): public subnets and tight security groups instead.
- EKS control plane (~73 €/month): out of scope.
- Customer-managed KMS keys (~1 $/month each): SSE-S3 is enough (ADR-002).
- Secrets Manager (0.40 $/secret/month): SSM Parameter Store Standard is free.
- CloudWatch Logs without retention: every log group gets `retention_in_days = 7`.
