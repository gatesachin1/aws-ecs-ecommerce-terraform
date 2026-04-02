output "project_name" {
  description = "CodeBuild project name"
  value       = aws_codebuild_project.this.name
}

output "s3_bucket_name" {
  description = "S3 bucket name used for build source artifacts"
  value       = aws_s3_bucket.source.bucket
}
