# ecs-terraform

A small, production-shaped AWS setup written in Terraform: a VPC across three availability zones, an
Application Load Balancer protected by a WAF, an autoscaled ECS Fargate service in private subnets,
a runtime secret, and a keyless CI role (GitHub OIDC).


## Architecture

```mermaid
flowchart TB
  user(("Internet"))
  gh["GitHub Actions"]
  subgraph VPC["VPC 10.0.0.0/16, 3 availability zones"]
    igw["Internet gateway"]
    subgraph PUB["Public subnets"]
      alb["ALB (HTTP :80)"]
      nat["NAT gateway + Elastic IP"]
    end
    subgraph PRIV["Private subnets"]
      task["ECS Fargate service, 1 to 3 tasks"]
    end
    s3ep["S3 gateway endpoint"]
  end
  waf["WAF web ACL (AWS managed rules)"]
  ecr[("ECR repository")]
  sm[("Secrets Manager")]
  s3[("S3")]
  user --> igw --> alb --> task
  waf -. "attached to" .-> alb
  task --> nat --> igw
  nat -. "image pull" .-> ecr
  task --> s3ep --> s3
  task -. "reads secret at runtime" .-> sm
  gh -- "OIDC role: push images" --> ecr
```

Only the ALB is reachable from the internet. Tasks run in private subnets with no public IP, accept traffic
only from the ALB's security group, and reach the internet through a NAT gateway.

## Layout

Each root has its own state file (all in one S3 bucket, one key per root).

```mermaid
flowchart LR
  boot["bootstrap/<br/>state bucket"]
  acc["accounts/dev/<br/>VPC, ECR, secret, GitHub OIDC role"]
  env["environments/dev/<br/>ALB, NAT, ECS cluster, WAF"]
  mod["modules/app/<br/>task, service, autoscaling, IAM"]
  boot -. "stores state for" .-> acc
  boot -. "stores state for" .-> env
  acc -. "found by Name tag" .-> env
  mod -- "called by" --> env
```

| Root | What it holds | Changes | Cost while idle | Destroy after a session? |
|---|---|---|---|---|
| `bootstrap/` | S3 bucket for Terraform state | Almost never | Pennies | Never (`prevent_destroy`) |
| `accounts/dev/` | VPC, subnets, S3 endpoint, ECR, secret, GitHub OIDC role | Rarely | Near zero | No |
| `environments/dev/` | ALB, NAT gateway, ECS cluster, WAF, app module call | Often | Hourly | **Yes** |
| `modules/app/` | Task definition, service, target group, autoscaling, IAM roles | When the pattern changes | none | not applied by itself |

`environments/dev` finds the VPC, subnets, route table, ECR repository and secret by their `Name` tags and
names, so it never reads another root's state. `accounts/dev` must be applied first.

## Prerequisites

- Terraform 1.10 or newer (the S3 backend uses native locking, `use_lockfile`)
- AWS CLI v2 and credentials for an AWS account
- Docker, to push the first image
- A GitHub repository, if you want the CI role (set in `accounts/dev/github.auto.tfvars`)

```bash
export AWS_PROFILE=<your-profile>
aws sts get-caller-identity       # check which account you are about to change
```

## Quick start

1. **State bucket.** The three `backend "s3"` blocks name the bucket
   `ecs-terraform-<account-id>-tfstate`; replace the account ID with yours. On a new account, apply
   `bootstrap/` with its `backend` block commented out, then uncomment it and run
   `terraform init -migrate-state`.
2. **Foundation.** In `accounts/dev/`: copy `github.auto.tfvars.example` to `github.auto.tfvars` (git-ignored) and set
   `github_repository = "<owner>@<owner-id>/<repo>@<repo-id>"` (GitHub's immutable subject format, used by repositories
   created after 2026-07-15; older repositories use `"<owner>/<repo>"`), then `terraform init && terraform apply`. Set the secret value
   outside Terraform:
   `aws secretsmanager put-secret-value --secret-id ecs-terraform/dev/app --secret-string '{"example":"placeholder"}'`
3. **First image.** The service expects tag `0.1.0` in ECR (tags are immutable):
   ```bash
   REPO=$(terraform -chdir=accounts/dev output -raw ecr_repository_url)
   aws ecr get-login-password --region eu-west-1 | docker login --username AWS --password-stdin ${REPO%%/*}
   docker pull --platform linux/amd64 nginx:stable
   docker tag nginx:stable $REPO:0.1.0
   docker push $REPO:0.1.0
   ```
4. **Environment.** In `environments/dev/`: `terraform init && terraform apply`.
5. **Check it.**
   ```bash
   ALB=$(terraform output -raw alb_dns_name)
   curl -i http://$ALB                              # 200, the nginx page
   curl -i -H "Host: other.example" http://$ALB     # 404, no listener rule matches
   curl -i -G --data-urlencode 'x=<script>alert(1)</script>' http://$ALB/   # 403, blocked by the WAF
   ```
6. **Tear down** the costly layer when you stop: `terraform destroy` in `environments/dev/`.

## Cost

Rough figures (estimates, check the AWS pricing pages). The NAT gateway, ALB and Fargate task bill by the hour
while `environments/dev` exists; the WAF and secret add small monthly charges. Left running around the clock the
environment costs tens of dollars a month, which is why it is destroyed after each session. The other roots are
close to free.

## Design decisions

- **Separate roots by lifetime**, so a mistake in the ALB or service cannot touch the network and the costly layer can be
  destroyed without losing the foundation.
- **Lookups by tag** between roots instead of `terraform_remote_state`, keeping the states independent. The `Name` tags are
  the contract.
- **NAT gateway** instead of interface endpoints for ECR and logs, for simplicity. One NAT serves all private subnets;
  production would use one per AZ. The S3 gateway endpoint keeps S3 traffic off the NAT.
- **Listener rule and target group live inside the app module**, because the service must wait for the rule and a rule outside
  the module would create a circular dependency.
- **`ignore_changes` on `desired_count`**, so the autoscaler is not reset by every apply.
- **Task role and execution role are separate**: ECS uses the execution role to pull the image and write logs; the application
  uses the task role, which can only read its own secret.
- **GitHub OIDC** instead of stored access keys; the role trusts only the `main` branch of one repository and can only push to
  one ECR repository.

## Security notes

- State lives in a private, versioned, encrypted S3 bucket and is never committed. Credentials are never committed.
- Secret values are set outside Terraform so they do not end up in state.
- The WAF runs in block mode with AWS managed rule groups.

## Known limitations

- HTTP only: no domain is owned, so the DNS and TLS code in `dns_tls.tf` (both layers) is commented out for reference.
- Single NAT gateway, so an AZ outage would cut outbound access for all tasks.
- A manual workflow (`oidc-smoke-test`) verifies the OIDC role; there is no deploy pipeline yet.
- No alarms or dashboards, and ALB deletion protection is off (dev only).
- Only a `dev` environment exists. `prod` would be a separate AWS account with its own `bootstrap/`, `accounts/prod/` and
  `environments/prod/`, and a different VPC CIDR.
