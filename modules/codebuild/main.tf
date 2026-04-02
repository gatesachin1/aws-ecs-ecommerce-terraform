# ──────────────────────────────────────────────
#  Module: codebuild
#  Creates: S3 source bucket, CodeBuild project
# ──────────────────────────────────────────────

resource "aws_s3_bucket" "source" {
  bucket        = "${var.project_name}-build-src-${var.account_id}"
  force_destroy = true
  tags          = { Name = "${var.project_name}-build-source" }
}

resource "aws_s3_bucket_versioning" "source" {
  bucket = aws_s3_bucket.source.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_codebuild_project" "this" {
  name          = "${var.project_name}-build"
  description   = "Builds the Docker image and pushes it to ECR"
  build_timeout = 20
  service_role  = var.codebuild_role_arn

  artifacts { type = "NO_ARTIFACTS" }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = true

    environment_variable {
      name  = "ECR_REGISTRY"
      value = "${var.account_id}.dkr.ecr.${var.aws_region}.amazonaws.com"
    }
    environment_variable {
      name  = "ECR_REPOSITORY"
      value = var.ecr_repository_name
    }
    environment_variable {
      name  = "IMAGE_TAG"
      value = var.image_tag
    }
  }

  source {
    type      = "S3"
    location  = "${aws_s3_bucket.source.bucket}/source.zip"
    buildspec = "buildspec.yml"
  }

  logs_config {
    cloudwatch_logs {
      group_name  = "/aws/codebuild/${var.project_name}"
      stream_name = "build"
    }
  }

  tags = { Name = "${var.project_name}-codebuild" }
}
