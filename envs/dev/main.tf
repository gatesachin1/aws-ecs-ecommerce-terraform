terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Uncomment to store state remotely (recommended for teams):
  # backend "s3" {
  #   bucket         = "my-terraform-state-bucket"
  #   key            = "ecommerce/dev/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "terraform-state-lock"
  #   encrypt        = true
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "dev"
      ManagedBy   = "terraform"
    }
  }
}

# ── Networking ───────────────────────────────────────────────
module "networking" {
  source       = "../../modules/networking"
  project_name = var.project_name
  vpc_cidr     = var.vpc_cidr

  public_subnets = {
    "1" = { cidr = "10.0.1.0/24", az = "${var.aws_region}a" }
    "2" = { cidr = "10.0.2.0/24", az = "${var.aws_region}b" }
  }
}

# ── ECR ──────────────────────────────────────────────────────
module "ecr" {
  source       = "../../modules/ecr"
  project_name = var.project_name
}

# ── IAM ──────────────────────────────────────────────────────
module "iam" {
  source       = "../../modules/iam"
  project_name = var.project_name
}

# ── CodeBuild (CI/CD image build pipeline) ───────────────────
module "codebuild" {
  source              = "../../modules/codebuild"
  project_name        = var.project_name
  account_id          = var.account_id
  aws_region          = var.aws_region
  ecr_repository_name = module.ecr.repository_name
  codebuild_role_arn  = module.iam.codebuild_role_arn
  image_tag           = var.image_tag
}

# ── ALB ──────────────────────────────────────────────────────
module "alb" {
  source       = "../../modules/alb"
  project_name = var.project_name
  vpc_id       = module.networking.vpc_id
  subnet_ids   = module.networking.public_subnet_ids
  alb_sg_id    = module.networking.alb_sg_id
}

# ── ECS ──────────────────────────────────────────────────────
module "ecs" {
  source                 = "../../modules/ecs"
  project_name           = var.project_name
  aws_region             = var.aws_region
  account_id             = var.account_id
  ecr_repository_name    = module.ecr.repository_name
  image_tag              = var.image_tag
  subnet_ids             = module.networking.public_subnet_ids
  ecs_sg_id              = module.networking.ecs_sg_id
  target_group_arn       = module.alb.target_group_arn
  alb_listener_arn       = module.alb.listener_arn
  ecs_execution_role_arn = module.iam.ecs_execution_role_arn
  ecs_task_role_arn      = module.iam.ecs_task_role_arn
  desired_count          = var.ecs_desired_count
  task_cpu               = var.task_cpu
  task_memory            = var.task_memory
  log_retention_days     = var.log_retention_days
}
