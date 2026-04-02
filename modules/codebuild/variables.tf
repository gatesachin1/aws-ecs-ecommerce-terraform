variable "project_name" {
  description = "Prefix for all resource names"
  type        = string
}

variable "account_id" {
  description = "AWS account ID"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "ecr_repository_name" {
  description = "Name of the ECR repository (from ecr module output)"
  type        = string
}

variable "codebuild_role_arn" {
  description = "IAM role ARN for CodeBuild (from iam module output)"
  type        = string
}

variable "image_tag" {
  description = "Docker image tag to build and push"
  type        = string
  default     = "latest"
}
