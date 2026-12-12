# ADR-006: Render task with two least-privilege roles and the image tag in git

**Status:** accepted · **Date:** 2026-12-12

## Context

A Fargate task needs AWS permissions twice, for two different actors: ECS has to pull the image from ECR and send logs to CloudWatch before the container starts, and the render code inside the container has to read the takes and write the finished reel. The task definition also has to say which image to run.

## Decision

**Two roles, each limited to one job.**

| Role | Used by | Can do | Cannot do |
| --- | --- | --- | --- |
| `render-execution` | ECS, to start the task | Pull the `render` image, write to `/ecs/render` | Touch any bucket |
| `render-task` | The render code | List and read `uploads`, write to `renders` | Read or delete reels, pull images, read logs |

Both trust only `ecs-tasks.amazonaws.com` with `aws:SourceAccount` pinned to the lab account, so another account's ECS cannot use them (confused deputy). The only `"*"` is `ecr:GetAuthorizationToken`, which AWS does not allow scoping.

**The image tag lives in git.** `var.image_tag` defaults to the short commit of the template repo the image was built from. Tags in ECR are immutable, so a tag always means one image. Moving renders to a new template version is a PR that changes one line, and its plan shows the new task definition revision.

## Consequences

- If the render code is ever compromised, it can read takes and drop files into `renders`, nothing else.
- Every image change goes through review and leaves a task definition revision behind, so any reel can be traced to the exact code that rendered it.
- Building and pushing the image is still manual (`docker push`); `image.yml` in CI will need read access to the private template repo.
