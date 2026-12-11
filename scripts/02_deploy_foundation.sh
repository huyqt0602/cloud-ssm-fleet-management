#!/usr/bin/env bash
# Trien khai nen tang Tuan 1 bang CloudFormation (IaC):
#   VPC, 2 subnet, IGW, route table, Security Group (0 inbound), S3 Gateway Endpoint,
#   S3 artifact bucket, CloudWatch Log Groups, Parameter Store co ban.
# Tag Project/Owner/Environment duoc gan (a) trong template va (b) o muc stack (--tags).
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

TEMPLATE="$ROOT_DIR/iac/foundation.yaml"

log "Banner bang chung"
evidence_banner

log "1. Validate template"
aws cloudformation validate-template --template-body "file://$TEMPLATE" --query 'Description' --output text >/dev/null
pass "Template hop le"

log "2. Deploy stack: $STACK_NAME"
aws cloudformation deploy \
  --stack-name "$STACK_NAME" \
  --template-file "$TEMPLATE" \
  --parameter-overrides \
      OwnerTag="$OWNER_MSSV" \
      ProjectTag="$PROJECT_TAG" \
      EnvironmentTag="$ENVIRONMENT_TAG" \
      NamePrefix="$NAME_PREFIX" \
  --tags Project="$PROJECT_TAG" Owner="$OWNER_MSSV" Environment="$ENVIRONMENT_TAG" \
  --no-fail-on-empty-changeset
pass "Stack da o trang thai hoan tat"

log "3. Tao cac 'thu muc' (prefix) tren S3 bucket"
BUCKET="$(stack_output ArtifactBucketName)"
TAGGING="Project=${PROJECT_TAG}&Owner=${OWNER_MSSV}&Environment=${ENVIRONMENT_TAG}"
for prefix in run-command-output/ patch-reports/ ssm-documents/ scripts/ inventory/; do
  aws s3api put-object --bucket "$BUCKET" --key "$prefix" --tagging "$TAGGING" >/dev/null
  info "s3://$BUCKET/$prefix"
done
pass "Da tao 5 prefix"

log "4. Outputs cua stack"
aws cloudformation describe-stacks --stack-name "$STACK_NAME" \
  --query 'Stacks[0].Outputs[].[OutputKey,OutputValue]' --output table

echo
echo "Buoc tiep theo: ./scripts/03_verify_foundation.sh"
summary_and_exit
