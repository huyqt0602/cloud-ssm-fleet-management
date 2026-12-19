#!/usr/bin/env bash
# TUAN 2 - Dung fleet 4 EC2 vao VPC da co (stack foundation) bang CloudFormation (iac/fleet.yaml):
#   2 x Amazon Linux 2023 (t3.micro) + 2 x Windows Server 2022 (t3.medium), moi loai 1 may / 1 AZ.
#   Gan LabInstanceProfile (IAM co san), IMDSv2 bat buoc, SG 0 inbound, tag Project/Owner/Environment/OS/Role/Patch Group.
#   Sau do cho SSM Agent dang ky: ca 4 may phai o trang thai PingStatus=Online (Windows can ~5-10 phut).
# Chi phi: ~ $0.17/gio khi ca 4 may chay. NHO stop fleet cuoi buoi:  ./scripts/11_fleet_power.sh stop
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

TEMPLATE="$ROOT_DIR/iac/fleet.yaml"
ONLINE_TIMEOUT="${ONLINE_TIMEOUT:-900}"

log "Banner bang chung"
evidence_banner

log "1. Kiem tra dieu kien: stack foundation"
SUBNET_A="$(stack_output PublicSubnetAId 2>/dev/null || echo None)"
SUBNET_B="$(stack_output PublicSubnetBId 2>/dev/null || echo None)"
SG_ID="$(stack_output FleetSecurityGroupId 2>/dev/null || echo None)"
if [[ "$SUBNET_A" != subnet-* || "$SUBNET_B" != subnet-* || "$SG_ID" != sg-* ]]; then
  fail "Chua co stack foundation ($STACK_NAME). Chay ./scripts/02_deploy_foundation.sh truoc."
  exit 1
fi
pass "Foundation san sang: $SUBNET_A, $SUBNET_B, $SG_ID"

FLEET_STATUS="$(aws cloudformation describe-stacks --stack-name "$FLEET_STACK_NAME" --query 'Stacks[0].StackStatus' --output text 2>/dev/null || echo NONE)"
if [[ "$FLEET_STATUS" == "ROLLBACK_COMPLETE" || "$FLEET_STATUS" == "CREATE_FAILED" ]]; then
  fail "Stack $FLEET_STACK_NAME dang o trang thai $FLEET_STATUS (lan tao truoc bi loi)."
  info "Xoa roi chay lai:  aws cloudformation delete-stack --stack-name $FLEET_STACK_NAME"
  info "Xem nguyen nhan:   aws cloudformation describe-stack-events --stack-name $FLEET_STACK_NAME --query \"StackEvents[?contains(ResourceStatus,'FAILED')].[LogicalResourceId,ResourceStatusReason]\" --output text"
  exit 1
fi

OTHER="$(aws ec2 describe-instances \
  --filters "Name=instance-state-name,Values=pending,running" \
  --query "length(Reservations[].Instances[?!(Tags[?Key=='Role' && Value=='fleet-node'])][])" --output text 2>/dev/null || echo 0)"
if [[ "$OTHER" != "0" ]]; then warn "Con $OTHER EC2 khac dang chay (khong thuoc fleet). De tai: toi da 9 instance / 32 vCPU."; fi

log "2. Validate template iac/fleet.yaml"
aws cloudformation validate-template --template-body "file://$TEMPLATE" --query 'Description' --output text >/dev/null
pass "Template hop le"

log "3. Deploy stack: $FLEET_STACK_NAME (co the mat 3-5 phut)"
aws cloudformation deploy \
  --stack-name "$FLEET_STACK_NAME" \
  --template-file "$TEMPLATE" \
  --parameter-overrides \
      OwnerTag="$OWNER_MSSV" \
      ProjectTag="$PROJECT_TAG" \
      EnvironmentTag="$ENVIRONMENT_TAG" \
      NamePrefix="$NAME_PREFIX" \
      PatchGroup="$PATCH_GROUP" \
      InstanceProfileName="$INSTANCE_PROFILE_NAME" \
      SubnetAId="$SUBNET_A" \
      SubnetBId="$SUBNET_B" \
      FleetSecurityGroupId="$SG_ID" \
  --tags Project="$PROJECT_TAG" Owner="$OWNER_MSSV" Environment="$ENVIRONMENT_TAG" \
  --no-fail-on-empty-changeset
pass "Stack $FLEET_STACK_NAME da hoan tat"

log "4. Outputs cua stack"
aws cloudformation describe-stacks --stack-name "$FLEET_STACK_NAME" \
  --query 'Stacks[0].Outputs[].[OutputKey,OutputValue]' --output table

IDS="$(fleet_ids pending,running)"
COUNT="$(wc -w <<<"$IDS" | xargs)"
if [[ "$COUNT" == "4" ]]; then pass "Co 4 EC2 dang chay: $IDS"; else fail "Ky vong 4 EC2 dang chay, thuc te $COUNT ($IDS)"; fi

log "5. Cho EC2 o trang thai running"
# shellcheck disable=SC2086
aws ec2 wait instance-running --instance-ids $IDS
pass "4 EC2 running"
fleet_table "$IDS"

log "6. Cho SSM Agent dang ky (toi da ${ONLINE_TIMEOUT}s; Windows lau hon Linux)"
START=$SECONDS
if wait_ssm_online "$IDS" "$ONLINE_TIMEOUT"; then
  pass "Ca 4 managed node ONLINE tren Systems Manager sau $((SECONDS - START))s"
else
  fail "Chua du 4 node Online. Kiem tra: instance profile, route 0.0.0.0/0 -> IGW, SG egress 443, public IP (xem 07_verify_iam_ssm.sh)"
fi

log "7. Managed node theo Systems Manager"
aws ssm describe-instance-information \
  --filters "Key=InstanceIds,Values=${IDS// /,}" \
  --query 'sort_by(InstanceInformationList,&ComputerName)[].[InstanceId,ComputerName,PingStatus,PlatformType,PlatformName,AgentVersion]' \
  --output table

echo
echo "Buoc tiep theo: ./scripts/07_verify_iam_ssm.sh"
echo "CUOI BUOI LAM VIEC: ./scripts/11_fleet_power.sh stop   (tiet kiem ngan sach Learner Lab)"
summary_and_exit
