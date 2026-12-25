#!/usr/bin/env bash
# Don dep Tuan 1-2: xoa stack fleet (4 EC2), terminate EC2 con sot (gan tag Project), lam rong S3 bucket, xoa stack foundation.
# Dung khi ket thuc dot (hoac khi can lam lai tu dau). KHONG chay giua cac tuan neu muon giu ha tang.
# Cach dung:  ./scripts/05_cleanup_foundation.sh          (hoi xac nhan)
#             ./scripts/05_cleanup_foundation.sh --yes    (khong hoi)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if [[ "${1:-}" != "--yes" ]]; then
  read -r -p "Xoa TOAN BO tai nguyen tag Project=$PROJECT_TAG (stack $STACK_NAME + S3 + EC2)? [y/N] " ans
  [[ "$ans" == "y" || "$ans" == "Y" ]] || { echo "Huy."; exit 0; }
fi

log "Banner bang chung"
evidence_banner

log "0a. Xoa cac stack Tuan 3 (monitoring, patch, config)"
for s in ssmfleet-monitoring ssmfleet-patch ssmfleet-config; do
  if aws cloudformation describe-stacks --stack-name "$s" >/dev/null 2>&1; then
    aws cloudformation delete-stack --stack-name "$s"
    aws cloudformation wait stack-delete-complete --stack-name "$s"
    pass "Da xoa stack $s"
  fi
done

log "0. Xoa stack fleet (4 EC2): $FLEET_STACK_NAME"
if aws cloudformation describe-stacks --stack-name "$FLEET_STACK_NAME" >/dev/null 2>&1; then
  aws cloudformation delete-stack --stack-name "$FLEET_STACK_NAME"
  aws cloudformation wait stack-delete-complete --stack-name "$FLEET_STACK_NAME"
  pass "Stack $FLEET_STACK_NAME da bi xoa (4 EC2 da terminate)"
else
  info "Khong co stack fleet"
fi

log "1. Terminate EC2 con lai (tag Project=$PROJECT_TAG, Owner=$OWNER_MSSV)"
IDS="$(aws ec2 describe-instances \
  --filters "Name=tag:Project,Values=$PROJECT_TAG" "Name=tag:Owner,Values=$OWNER_MSSV" \
            "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query 'Reservations[].Instances[].InstanceId' --output text)"
if [[ -n "$IDS" ]]; then
  info "Terminate: $IDS"
  # shellcheck disable=SC2086
  aws ec2 terminate-instances --instance-ids $IDS >/dev/null
  # shellcheck disable=SC2086
  aws ec2 wait instance-terminated --instance-ids $IDS
  pass "Da terminate EC2"
else
  pass "Khong con EC2 nao"
fi

log "2. Lam rong S3 bucket (CloudFormation khong xoa duoc bucket con du lieu)"
BUCKET="$(stack_output ArtifactBucketName 2>/dev/null || echo None)"
if [[ "$BUCKET" != "None" && -n "$BUCKET" ]]; then
  aws s3 rm "s3://$BUCKET" --recursive >/dev/null
  pass "Da lam rong s3://$BUCKET"
else
  info "Khong tim thay bucket tu stack (co the da xoa)"
fi

log "3. Xoa CloudFormation stack: $STACK_NAME"
aws cloudformation delete-stack --stack-name "$STACK_NAME"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME"
pass "Stack $STACK_NAME da bi xoa"

log "4. Xac nhan khong con tai nguyen tag Project=$PROJECT_TAG"
LEFT="$(aws resourcegroupstaggingapi get-resources --tag-filters "Key=Project,Values=$PROJECT_TAG" \
  --query 'length(ResourceTagMappingList)' --output text)"
if [[ "$LEFT" == "0" ]]; then pass "0 tai nguyen con lai"; else warn "Con $LEFT tai nguyen (co the Tagging API cap nhat tre vai phut) - kiem tra lai bang tay"; fi

echo
echo "Nho chup man hinh: CloudFormation (Stacks rong), S3 (khong con bucket), EC2 (0 instance) va Billing."
summary_and_exit
