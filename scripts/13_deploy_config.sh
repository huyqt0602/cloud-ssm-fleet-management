#!/usr/bin/env bash
# TUAN 3 - Custom SSM Document (schema 2.2) + 2 State Manager association (Enforce, Audit).
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib3.sh"

log "Banner bang chung"; evidence_banner
require_fleet_online

log "1. Gia tri mong muon trong Parameter Store"
aws ssm get-parameters --names "/$NAME_PREFIX/dev/app/motd" "/$NAME_PREFIX/dev/app/log-level" \
  --query 'Parameters[].[Name,Value,Version]' --output table

log "2. Deploy iac/config-standard.yaml"
deploy_stack "$CONFIG_STACK" iac/config-standard.yaml ArtifactBucketName="$(stack_output ArtifactBucketName)"

DOC="$(out_of "$CONFIG_STACK" DocumentName)"
log "3. SSM Document $DOC"
aws ssm describe-document --name "$DOC" \
  --query 'Document.[Name,SchemaVersion,Status,DocumentVersion,join(`,`,PlatformTypes)]' --output table
[[ "$(aws ssm describe-document --name "$DOC" --query 'Document.SchemaVersion' --output text)" == "2.2" ]] \
  && pass "Document schema 2.2" || fail "Schema khong phai 2.2"

log "4. State Manager association (theo lich + theo tag)"
for key in EnforceAssociationId AuditAssociationId; do
  aws ssm describe-association --association-id "$(out_of "$CONFIG_STACK" $key)" \
    --query 'AssociationDescription.[AssociationName,AssociationId,ScheduleExpression,Targets[0].Key,Targets[0].Values[0],Overview.Status]' \
    --output table
done
pass "Da tao 2 association"
echo
echo "Cho 2-3 phut roi chay: ./scripts/14_compliance_demo.sh"
summary_and_exit
