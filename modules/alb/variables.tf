variable "project_name" {
  description = "Prefix for all resource names"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID (from networking module)"
  type        = string
}

variable "subnet_ids" {
  description = "List of public subnet IDs for the ALB (from networking module)"
  type        = list(string)
}

variable "alb_sg_id" {
  description = "Security group ID to attach to the ALB (from networking module)"
  type        = string
}
