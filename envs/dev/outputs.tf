output "website_url" {
  description = "URL to access the e-commerce website"
  value       = "http://${module.alb.dns_name}"
}

output "ecr_repository_url" {
  description = "ECR repository URL for the app image"
  value       = module.ecr.repository_url
}

output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.ecs.cluster_name
}

output "ecs_service_name" {
  description = "ECS service name"
  value       = module.ecs.service_name
}

output "codebuild_project_name" {
  description = "CodeBuild project name"
  value       = module.codebuild.project_name
}

output "s3_source_bucket" {
  description = "S3 bucket used for CodeBuild source artifacts"
  value       = module.codebuild.s3_bucket_name
}
