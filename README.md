# AWS ECS E-Commerce Deployment by Sachin Gate 

A fully automated deployment of a small e-commerce web application on **AWS ECS Fargate**, built with a professional Terraform module structure and **AWS CodeBuild** — no Docker required locally.

---

## Live Demo

> **URL:** `http://ecommerce-alb-513589964.us-east-1.elb.amazonaws.com`

---

## Architecture

```
                        ┌─────────────────────────────────────────────────┐
                        │                  AWS (us-east-1)                │
                        │                                                 │
  Browser               │   ┌──────────────────────────────────────────┐  │
    │                   │   │             VPC (10.0.0.0/16)            │  │
    │  HTTP :80         │   │                                          │  │
    ▼                   │   │  ┌─────────────┐   ┌─────────────────┐  │  │
┌────────┐  Internet    │   │  │  Subnet 1   │   │  Subnet 2       │  │  │
│ Client │─────────────►│   │  │  10.0.1.0/24│   │  10.0.2.0/24   │  │  │
└────────┘  Gateway     │   │  │  (us-east-  │   │  (us-east-1b)  │  │  │
                        │   │  │   1a)       │   │                 │  │  │
                        │   │  └──────┬──────┘   └────────┬────────┘  │  │
                        │   │         │                    │           │  │
                        │   │   ┌─────▼────────────────────▼──────┐   │  │
                        │   │   │   Application Load Balancer      │   │  │
                        │   │   │   ecommerce-alb  (port 80)       │   │  │
                        │   │   └─────────────────┬───────────────┘   │  │
                        │   │                     │                    │  │
                        │   │        ┌────────────▼────────────┐       │  │
                        │   │        │  ECS Fargate Service    │       │  │
                        │   │        │  2 Tasks (nginx)        │       │  │
                        │   │        │  ┌──────┐  ┌──────┐    │       │  │
                        │   │        │  │Task 1│  │Task 2│    │       │  │
                        │   │        │  └──────┘  └──────┘    │       │  │
                        │   │        └─────────────────────────┘       │  │
                        │   └──────────────────────────────────────────┘  │
                        │                                                 │
                        │  ┌──────────────┐  ┌─────────────────────────┐ │
                        │  │  ECR         │  │  CodeBuild (CI/CD)       │ │
                        │  │  (image reg) │◄─│  builds image from S3   │ │
                        │  └──────────────┘  └─────────────────────────┘ │
                        └─────────────────────────────────────────────────┘
```

---

## Project Structure

```
.
├── app/
│   └── index.html                  # E-commerce frontend (HTML/CSS/JS)
│
├── modules/                        # Reusable Terraform modules
│   ├── networking/                 # VPC, subnets, IGW, route tables, security groups
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── ecr/                        # ECR repository + lifecycle policy
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── iam/                        # IAM roles for ECS and CodeBuild
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── codebuild/                  # CodeBuild project + S3 source bucket
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── alb/                        # Application Load Balancer, target group, listener
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── ecs/                        # ECS cluster, task definition, Fargate service
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
│
├── envs/                           # Environment-specific root configurations
│   └── dev/                        # ← Terraform working directory
│       ├── main.tf                 # Wires all modules together
│       ├── variables.tf
│       ├── outputs.tf
│       └── terraform.tfvars        # Dev-specific values
│
├── scripts/
│   └── deploy.sh                   # One-command full deploy script
│
├── Dockerfile                      # nginx:alpine serving the app
├── buildspec.yml                   # AWS CodeBuild build specification
└── README.md
```

### Why this structure?

| Practice | Benefit |
|----------|---------|
| **Modules** separate networking, compute, IAM, CI/CD | Each module is independently testable and reusable across environments |
| **`envs/dev/` root config** wires modules together | Adding `envs/prod/` costs 4 files — no module code changes needed |
| **`terraform.tfvars`** per environment | Values differ per env; no code change required |
| **`provider` default_tags** in root only | All resources tagged `Project`, `Environment`, `ManagedBy` automatically |
| **S3 remote backend** (commented, ready to enable) | Team-safe state with locking via DynamoDB |

---

## Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| [Terraform](https://developer.hashicorp.com/terraform/install) | >= 1.0 | Infrastructure provisioning |
| [AWS CLI](https://aws.amazon.com/cli/) | >= 2.0 | Auth + deployment commands |

> **Docker is NOT required locally.** AWS CodeBuild builds and pushes the image.

### AWS Permissions Required

- `AmazonVPCFullAccess`
- `AmazonECS_FullAccess`
- `AmazonEC2ContainerRegistryFullAccess`
- `AWSCodeBuildAdminAccess`
- `ElasticLoadBalancingFullAccess`
- `AmazonS3FullAccess`
- `IAMFullAccess`
- `CloudWatchLogsFullAccess`

---

## Quick Start

### 1. Configure AWS credentials

```bash
aws configure
aws sts get-caller-identity   # verify
```

### 2. Deploy

```bash
bash scripts/deploy.sh        # defaults to dev environment
bash scripts/deploy.sh dev    # explicit
```

The script will:
1. `terraform init && apply` from `envs/dev/`
2. Package `app/`, `Dockerfile`, `buildspec.yml` → `source.zip`
3. Upload to S3 → trigger CodeBuild → wait for ECR push
4. Force ECS service redeployment → wait for stability
5. Print the URL + HTTP health check result

Total time: **~8–12 minutes**

---

## Manual Deployment

```bash
# 1. Init and apply from the dev environment
terraform -chdir=envs/dev init
terraform -chdir=envs/dev apply -auto-approve

# 2. Package source (Windows)
python -c "
import zipfile, os
with zipfile.ZipFile('source.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    [z.write(os.path.join(d,f)) for d,_,fs in os.walk('app') for f in fs]
    z.write('Dockerfile'); z.write('buildspec.yml')
"

# 3. Upload and build
S3=$(terraform -chdir=envs/dev output -raw s3_source_bucket)
CB=$(terraform -chdir=envs/dev output -raw codebuild_project_name)
aws s3 cp source.zip s3://$S3/source.zip
BUILD_ID=$(aws codebuild start-build --project-name $CB --query 'build.id' --output text)

# 4. Watch build
aws codebuild batch-get-builds --ids $BUILD_ID \
  --query 'builds[0].{Status:buildStatus,Phase:currentPhase}' --output table

# 5. Redeploy ECS
CLUSTER=$(terraform -chdir=envs/dev output -raw ecs_cluster_name)
SERVICE=$(terraform -chdir=envs/dev output -raw ecs_service_name)
aws ecs update-service --cluster $CLUSTER --service $SERVICE --force-new-deployment

# 6. Get URL
terraform -chdir=envs/dev output website_url
```

---

## Terraform Outputs

```bash
terraform -chdir=envs/dev output
```

| Output | Description |
|--------|-------------|
| `website_url` | Full HTTP URL to open in a browser |
| `ecr_repository_url` | ECR image repository URL |
| `ecs_cluster_name` | ECS cluster name |
| `ecs_service_name` | ECS service name |
| `codebuild_project_name` | CodeBuild project name |
| `s3_source_bucket` | S3 bucket for build source |

---

## Validating the Deployment

```bash
# Cluster and service status
aws ecs describe-clusters --clusters ecommerce-cluster \
  --query 'clusters[0].{Status:status,RunningTasks:runningTasksCount}'

aws ecs describe-services --cluster ecommerce-cluster --services ecommerce-service \
  --query 'services[0].{Status:status,Running:runningCount,Desired:desiredCount}'

# ALB target health
TG=$(aws elbv2 describe-target-groups --names ecommerce-tg \
  --query 'TargetGroups[0].TargetGroupArn' --output text)
aws elbv2 describe-target-health --target-group-arn $TG \
  --query 'TargetHealthDescriptions[*].{IP:Target.Id,State:TargetHealth.State}'

# HTTP health check
curl -I http://$(terraform -chdir=envs/dev output -raw alb_dns_name)

# ECS task logs
aws logs tail /ecs/ecommerce --follow
```

---

## Configuration

Edit `envs/dev/terraform.tfvars` to change environment settings:

| Variable | Default | Description |
|----------|---------|-------------|
| `aws_region` | `us-east-1` | AWS region |
| `account_id` | — | AWS account ID |
| `project_name` | `ecommerce` | Resource name prefix |
| `vpc_cidr` | `10.0.0.0/16` | VPC CIDR |
| `image_tag` | `latest` | Docker image tag |
| `ecs_desired_count` | `2` | Task replica count |
| `task_cpu` | `256` | Fargate vCPU units |
| `task_memory` | `512` | Fargate memory (MiB) |
| `log_retention_days` | `7` | CloudWatch log retention |

---

## Adding a New Environment (e.g. prod)

```bash
cp -r envs/dev envs/prod
# Edit envs/prod/terraform.tfvars — change project_name, desired_count, etc.
bash scripts/deploy.sh prod
```

---

## Enabling Remote State (Recommended for Teams)

1. Create an S3 bucket and DynamoDB table for state locking.
2. Uncomment the `backend "s3"` block in `envs/dev/main.tf`.
3. Run `terraform -chdir=envs/dev init` to migrate local state to S3.

---

## Updating the Application

```bash
# 1. Edit app/index.html (or add files to app/)
# 2. Re-run the deploy script — it rebuilds and redeploys automatically
bash scripts/deploy.sh dev
```

---

## Teardown

```bash
terraform -chdir=envs/dev destroy -auto-approve
```

> `force_destroy = true` on the S3 bucket ensures it's emptied and deleted automatically.

---

## Resources Created (26 total)

| Module | Resources |
|--------|-----------|
| **networking** | VPC, IGW, 2 Subnets, Route Table, 2 RT Associations, 2 Security Groups |
| **ecr** | ECR Repository, ECR Lifecycle Policy |
| **iam** | 3 IAM Roles, 1 Inline Policy, 1 Managed Policy Attachment |
| **codebuild** | S3 Bucket, S3 Versioning, CodeBuild Project |
| **alb** | ALB, Target Group, Listener |
| **ecs** | ECS Cluster, CloudWatch Log Group, Task Definition, ECS Service |
