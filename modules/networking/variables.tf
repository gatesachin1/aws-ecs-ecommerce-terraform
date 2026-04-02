variable "project_name" {
  description = "Prefix for all resource names"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "Map of public subnets to create. Key is a short label (e.g. '1', '2')."
  type = map(object({
    cidr = string
    az   = string
  }))
}
