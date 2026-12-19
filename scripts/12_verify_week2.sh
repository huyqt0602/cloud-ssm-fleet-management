#!/usr/bin/env bash
# TUAN 2 - Kiem tra tong the (PASS/FAIL) fleet 4 EC2: ton tai, dung cau hinh, du tag, IMDSv2, instance profile,
#   0 inbound, dang ky Systems Manager, rang buoc de tai (<= 9 instance, <= 32 vCPU, EBS gp3 <= 100 GB).
# Chay khi fleet dang RUNNING.  Chup man hinh ket qua lam minh chung.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

expect_eq() { # $1=mo ta  $2=thuc te  $3=ky vong
  if [[ "$2" == "$3" ]]; then pass "$1 = $3"; else fail "$1: thuc te='$2', ky vong='$3'"; fi
}
tag_of() { # $1=resource-id $2=key
  aws ec2 describe-tags --filters "Name=resource-id,Values=$1" "Name=key,Values=$2" --query 'Tags[0].Value' --output text
}

log "Banner bang chung"
evidence_banner

log "1. CloudFormation stack fleet"
STATUS="$(aws cloudformation describe-stacks --stack-name "$FLEET_STACK_NAME" --query 'Stacks[0].StackStatus' --output text 2>/dev/null || echo MISSING)"
case "$STATUS" in
  CREATE_COMPLETE|UPDATE_COMPLETE) pass "Stack $FLEET_STACK_NAME = $STATUS" ;;
  *) fail "Stack $FLEET_STACK_NAME = $STATUS (can chay 06_deploy_fleet.sh)"; summary_and_exit ;;
esac

IDS="$(fleet_ids)"
COUNT="$(wc -w <<<"$IDS" | xargs)"
SG_ID="$(stack_output FleetSecurityGroupId)"
SUBNET_A="$(stack_output PublicSubnetAId)"
SUBNET_B="$(stack_output PublicSubnetBId)"

log "2. So luong va nen tang"
expect_eq "So EC2 fleet" "$COUNT" "4"
expect_eq "So EC2 Linux (tag OS=Linux)" "$(aws ec2 describe-instances --filters "Name=tag:Role,Values=fleet-node" "Name=tag:OS,Values=Linux" "Name=instance-state-name,Values=pending,running,stopping,stopped" --query 'length(Reservations[].Instances[])' --output text)" "2"
expect_eq "So EC2 Windows (tag OS=Windows)" "$(aws ec2 describe-instances --filters "Name=tag:Role,Values=fleet-node" "Name=tag:OS,Values=Windows" "Name=instance-state-name,Values=pending,running,stopping,stopped" --query 'length(Reservations[].Instances[])' --output text)" "2"
expect_eq "So EC2 dang running" "$(wc -w <<<"$(fleet_ids running)" | xargs)" "4"
AZS="$(aws ec2 describe-instances --instance-ids $IDS --query 'Reservations[].Instances[].Placement.AvailabilityZone' --output text | tr '\t' '\n' | sort -u | wc -l | xargs)"
expect_eq "So AZ duoc dung" "$AZS" "2"
fleet_table "$IDS"

log "3. Tung may: tag, IMDSv2, instance profile, Security Group, subnet, EBS"
for id in $IDS; do
  NAME="$(tag_of "$id" Name)"
  echo "  --- $NAME ($id)"
  expect_eq "$NAME tag Project" "$(tag_of "$id" Project)" "$PROJECT_TAG"
  expect_eq "$NAME tag Owner" "$(tag_of "$id" Owner)" "$OWNER_MSSV"
  expect_eq "$NAME tag Environment" "$(tag_of "$id" Environment)" "$ENVIRONMENT_TAG"
  expect_eq "$NAME tag Patch Group" "$(tag_of "$id" 'Patch Group')" "$PATCH_GROUP"
  ROW="$(aws ec2 describe-instances --instance-ids "$id" --query 'Reservations[0].Instances[0].[MetadataOptions.HttpTokens, IamInstanceProfile.Arn, SecurityGroups[0].GroupId, SubnetId]' --output text)"
  expect_eq "$NAME IMDSv2 (HttpTokens)" "$(cut -f1 <<<"$ROW")" "required"
  ARN="$(cut -f2 <<<"$ROW")"
  if [[ "$ARN" == */"$INSTANCE_PROFILE_NAME" ]]; then pass "$NAME instance profile = $INSTANCE_PROFILE_NAME"; else fail "$NAME instance profile = '$ARN'"; fi
  expect_eq "$NAME Security Group" "$(cut -f3 <<<"$ROW")" "$SG_ID"
  SUB="$(cut -f4 <<<"$ROW")"
  if [[ "$SUB" == "$SUBNET_A" || "$SUB" == "$SUBNET_B" ]]; then pass "$NAME nam trong subnet cua stack foundation"; else fail "$NAME subnet la $SUB"; fi
  VOLS="$(aws ec2 describe-volumes --filters "Name=attachment.instance-id,Values=$id" --query 'Volumes[].[VolumeId,VolumeType,Size]' --output text)"
  while read -r vid vtype vsize; do
    [[ -z "$vid" ]] && continue
    if [[ "$vtype" == "gp3" && "$vsize" -le 100 ]]; then pass "$NAME EBS $vid: $vtype ${vsize}GB"; else fail "$NAME EBS $vid: $vtype ${vsize}GB (de tai: gp2/gp3, <= 100 GB)"; fi
    if [[ "$(tag_of "$vid" Project)" == "$PROJECT_TAG" ]]; then pass "$NAME EBS $vid co tag Project"; else warn "$NAME EBS $vid chua co tag Project (CloudFormation khong luon lan tag xuong volume) - gan bang: aws ec2 create-tags"; fi
  done <<<"$VOLS"
done

log "4. Security Group: 0 inbound (khong SSH/RDP)"
expect_eq "So rule inbound cua $SG_ID" "$(aws ec2 describe-security-groups --group-ids "$SG_ID" --query 'length(SecurityGroups[0].IpPermissions)' --output text)" "0"

log "5. Systems Manager"
RUNNING_IDS="$(fleet_ids running)"
if [[ -n "$RUNNING_IDS" ]]; then
  expect_eq "Managed node Online" "$(ssm_online_count "$RUNNING_IDS")" "$(wc -w <<<"$RUNNING_IDS" | xargs)"
else
  warn "Fleet dang stop - bo qua kiem tra Online (chay 11_fleet_power.sh start)"
fi

log "6. Rang buoc de tai"
TOTAL="$(aws ec2 describe-instances --filters "Name=instance-state-name,Values=pending,running,stopping,stopped" --query 'length(Reservations[].Instances[])' --output text)"
if [[ "$TOTAL" -le 9 ]]; then pass "Tong so instance = $TOTAL (<= 9)"; else fail "Tong so instance = $TOTAL (> 9)"; fi
VCPU="$(aws ec2 describe-instances --filters "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query 'Reservations[].Instances[].CpuOptions.[CoreCount,ThreadsPerCore]' --output text | awk '{s+=$1*$2} END {print s+0}')"
if [[ "$VCPU" -le 32 ]]; then pass "Tong vCPU = $VCPU (<= 32)"; else fail "Tong vCPU = $VCPU (> 32)"; fi

log "7. Tai nguyen co tag Project=$PROJECT_TAG (Resource Groups Tagging API)"
aws resourcegroupstaggingapi get-resources --tag-filters "Key=Project,Values=$PROJECT_TAG" \
  --query 'ResourceTagMappingList[].ResourceARN' --output text | tr '\t' '\n' | sed 's/^/    /' | sort | head -40
info "Tong: $(aws resourcegroupstaggingapi get-resources --tag-filters "Key=Project,Values=$PROJECT_TAG" --query 'length(ResourceTagMappingList)' --output text) tai nguyen"

summary_and_exit
