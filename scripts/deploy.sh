#!/usr/bin/env bash
# ============================================================
#  scripts/deploy.sh — Full ECS deployment for the e-commerce app
#
#  Run from the project root:
#    bash scripts/deploy.sh [dev|prod]   (default: dev)
#
#  Steps:
#    1. terraform init + apply from envs/<ENV>/
#    2. Package source and upload to S3
#    3. Trigger CodeBuild, wait for image push to ECR
#    4. Force ECS service update to pull latest image
#    5. Wait for service stability and print the URL
# ============================================================
set -euo pipefail

# ── Config ───────────────────────────────────────────────────
ENV="${1:-dev}"
REGION="us-east-1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
TF_DIR="$ROOT_DIR/envs/$ENV"

echo "============================================"
echo "  ShopEasy ECS Deployment  [env: $ENV]"
echo "============================================"

# ── Validate ─────────────────────────────────────────────────
if [ ! -d "$TF_DIR" ]; then
  echo "ERROR: Environment directory not found: $TF_DIR"
  exit 1
fi

# ── Step 1: Terraform ────────────────────────────────────────
echo ""
echo "[1/5] Initializing Terraform ($TF_DIR)..."
terraform -chdir="$TF_DIR" init -upgrade

echo ""
echo "[2/5] Applying Terraform..."
terraform -chdir="$TF_DIR" apply -auto-approve

S3_BUCKET=$(terraform -chdir="$TF_DIR" output -raw s3_source_bucket)
CODEBUILD_PROJECT=$(terraform -chdir="$TF_DIR" output -raw codebuild_project_name)
ECS_CLUSTER=$(terraform -chdir="$TF_DIR" output -raw ecs_cluster_name)
ECS_SERVICE=$(terraform -chdir="$TF_DIR" output -raw ecs_service_name)
WEBSITE_URL=$(terraform -chdir="$TF_DIR" output -raw website_url)

echo ""
echo "  S3 Bucket     : $S3_BUCKET"
echo "  CodeBuild     : $CODEBUILD_PROJECT"
echo "  ECS Cluster   : $ECS_CLUSTER / $ECS_SERVICE"

# ── Step 2: Package + upload source ─────────────────────────
echo ""
echo "[3/5] Packaging source code..."
cd "$ROOT_DIR"

python -c "
import zipfile, os
with zipfile.ZipFile('source.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for dirpath, dirs, files in os.walk('app'):
        for f in files:
            z.write(os.path.join(dirpath, f))
    z.write('Dockerfile')
    z.write('buildspec.yml')
print('source.zip created, size:', os.path.getsize('source.zip'), 'bytes')
"

echo "  Uploading to s3://$S3_BUCKET/source.zip..."
aws s3 cp source.zip "s3://$S3_BUCKET/source.zip" --region "$REGION"

# ── Step 3: CodeBuild ────────────────────────────────────────
echo ""
echo "[4/5] Starting CodeBuild..."
BUILD_ID=$(aws codebuild start-build \
  --project-name "$CODEBUILD_PROJECT" \
  --region "$REGION" \
  --query 'build.id' \
  --output text)
echo "  Build ID : $BUILD_ID"
echo "  Waiting for build to complete (~3-5 minutes)..."

while true; do
  BUILD_STATUS=$(aws codebuild batch-get-builds \
    --ids "$BUILD_ID" --region "$REGION" \
    --query 'builds[0].buildStatus' --output text)
  PHASE=$(aws codebuild batch-get-builds \
    --ids "$BUILD_ID" --region "$REGION" \
    --query 'builds[0].currentPhase' --output text 2>/dev/null || echo "?")
  echo "  [$(date +%H:%M:%S)] $BUILD_STATUS | $PHASE"

  [ "$BUILD_STATUS" = "SUCCEEDED" ] && { echo "  Build SUCCEEDED."; break; }
  if [[ "$BUILD_STATUS" =~ ^(FAILED|STOPPED|TIMED_OUT)$ ]]; then
    echo "  ERROR: Build $BUILD_STATUS. Check CodeBuild console."
    exit 1
  fi
  sleep 20
done

# ── Step 4: ECS rollout ──────────────────────────────────────
echo ""
echo "[5/5] Updating ECS service..."
aws ecs update-service \
  --cluster "$ECS_CLUSTER" --service "$ECS_SERVICE" \
  --force-new-deployment --region "$REGION" \
  --query 'service.serviceName' --output text > /dev/null

echo "  Waiting for service to stabilize..."
aws ecs wait services-stable \
  --cluster "$ECS_CLUSTER" --services "$ECS_SERVICE" --region "$REGION"

# ── Done ─────────────────────────────────────────────────────
RUNNING=$(aws ecs describe-services \
  --cluster "$ECS_CLUSTER" --services "$ECS_SERVICE" --region "$REGION" \
  --query 'services[0].runningCount' --output text)
DESIRED=$(aws ecs describe-services \
  --cluster "$ECS_CLUSTER" --services "$ECS_SERVICE" --region "$REGION" \
  --query 'services[0].desiredCount' --output text)

HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 "$WEBSITE_URL" 2>/dev/null || echo "000")

echo ""
echo "============================================"
echo "  Deployment Complete!"
echo "============================================"
echo "  URL          : $WEBSITE_URL"
echo "  ECS Tasks    : $RUNNING/$DESIRED running"
echo "  Health check : HTTP $HTTP_CODE"
echo ""
[ "$HTTP_CODE" != "200" ] && echo "  Note: ALB may still be warming up — retry the URL in ~1 min."

rm -f "$ROOT_DIR/source.zip"
