#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
BOOTSTRAP_DIR="${REPO_ROOT}/terraform/bootstrap"
PROD_DIR="${REPO_ROOT}/terraform/environments/prod"

echo "==> Checking prerequisites (aws, terraform)..."
command -v aws >/dev/null 2>&1 || { echo "ERROR: aws CLI is required."; exit 1; }
command -v terraform >/dev/null 2>&1 || { echo "ERROR: terraform CLI is required."; exit 1; }

echo "==> Verifying AWS identity (AWS Academy Learner Lab)..."
aws sts get-caller-identity

echo "==> Bootstrapping Terraform Remote State (S3 + DynamoDB in us-east-1)..."
cd "${BOOTSTRAP_DIR}"
terraform init
terraform plan -out=bootstrap.tfplan
terraform apply -auto-approve bootstrap.tfplan
rm -f bootstrap.tfplan

STATE_BUCKET="$(terraform output -raw state_bucket_name)"
LOCK_TABLE="$(terraform output -raw dynamodb_lock_table_name)"

echo ""
echo "==========================================================================="
echo "Terraform Remote Backend is ready!"
echo "  S3 Bucket      : ${STATE_BUCKET}"
echo "  DynamoDB Table : ${LOCK_TABLE}"
echo ""
echo "Next step: Initialize & apply production infrastructure:"
echo "  cd ${PROD_DIR}"
echo "  terraform init"
echo "  terraform apply"
echo "==========================================================================="
