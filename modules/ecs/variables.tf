variable "project_name" {
  description = "Prefix for all resource names"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "account_id" {
  description = "AWS account ID"
  type        = string
}

variable "ecr_repository_name" {
  description = "ECR repository name (from ecr module)"
  type        = string
}

variable "image_tag" {
  description = "Docker image tag to deploy"
  type        = string
  default     = "latest"
}

variable "subnet_ids" {
  description = "Subnet IDs for ECS tasks (from networking module)"
  type        = list(string)
}

variable "ecs_sg_id" {
  description = "Security group ID for ECS tasks (from networking module)"
  type        = string
}

variable "target_group_arn" {
  description = "ALB target group ARN (from alb module)"
  type        = string
}

variable "alb_listener_arn" {
  description = "ALB listener ARN — used as a depends_on anchor (from alb module)"
  type        = string
}

variable "ecs_execution_role_arn" {
  description = "ECS task execution role ARN (from iam module)"
  type        = string
}

variable "ecs_task_role_arn" {
  description = "ECS task role ARN (from iam module)"
  type        = string
}

variable "desired_count" {
  description = "Number of ECS task replicas to run"
  type        = number
  default     = 2
}

variable "task_cpu" {
  description = "Fargate task CPU units (256 = 0.25 vCPU)"
  type        = string
  default     = "256"
}

variable "task_memory" {
  description = "Fargate task memory in MiB"
  type        = string
  default     = "512"
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 7
}
