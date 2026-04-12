# aws-ecs-ecommerce-terraform
> **Sachin Gate** · AWS & DevOps Engineer · [GitHub](https://github.com/gatesachin1) · [LinkedIn](https://www.linkedin.com/in/sachin-gate/)

---

## Overview
Full **e-commerce web application** deployed on **AWS ECS Fargate** using modular Terraform. Includes CodeBuild CI/CD, ECR for container images, ALB for load balancing, and a full networking stack.

## Architecture
```
root/
├── Dockerfile
├── buildspec.yml         # CodeBuild spec
├── scripts/deploy.sh
├── app/index.html
└── modules/
    ├── networking/       # VPC, subnets, security groups
    ├── alb/              # Application Load Balancer
    ├── ecr/              # Elastic Container Registry
    ├── ecs/              # ECS cluster, task definitions, services
    ├── codebuild/        # CI/CD pipeline
    └── iam/              # IAM roles and policies
```

## Usage
```bash
git clone https://github.com/gatesachin1/aws-ecs-ecommerce-terraform
cd aws-ecs-ecommerce-terraform/envs/dev
terraform init
terraform plan
terraform apply
```

## Tech Stack
![AWS](https://img.shields.io/badge/AWS-232F3E?style=flat&logo=amazon-aws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=flat&logo=terraform&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat&logo=docker&logoColor=white)
![ECS](https://img.shields.io/badge/Amazon_ECS-FF9900?style=flat&logo=amazon-aws&logoColor=white)
