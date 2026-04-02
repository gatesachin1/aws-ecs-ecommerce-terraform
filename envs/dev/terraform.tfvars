# ── Environment: dev ────────────────────────────────────────
# Override defaults from variables.tf here.
# Do NOT commit sensitive values — use TF_VAR_* env vars or a
# secrets manager for anything secret.

aws_region         = "us-east-1"
account_id         = "654654392564"
project_name       = "ecommerce"
vpc_cidr           = "10.0.0.0/16"
image_tag          = "latest"
ecs_desired_count  = 2
task_cpu           = "256"
task_memory        = "512"
log_retention_days = 7
