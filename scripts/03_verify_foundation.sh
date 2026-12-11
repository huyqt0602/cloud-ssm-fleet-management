#!/usr/bin/env bash
# Kiem tra tu dong nen tang Tuan 1: ton tai + dung cau hinh + du 3 tag bat buoc.
# Ket qua PASS/FAIL dung de chup man hinh lam minh chung va dua vao bao cao.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

log "Banner bang chung"
evidence_banner

expect_eq() { # $1=mo ta  $2=thuc te  $3=ky vong
  if [[ "$2" == "$3" ]]; then pass "$1 = $3"; else fail "$1: thuc te='$2', ky vong='$3'"; fi
}

check_ec2_tags() { # $1=ten tai nguyen  $2=resource-id
  local k v exp
  for k in Project Owner Environment; do
    case "$k" in Project) exp="$PROJECT_TAG";; Owner) exp="$OWNER_MSSV";; Environment) exp="$ENVIRONMENT_TAG";; esac
    v="$(aws ec2 describe-tags --filters "Name=resource-id,Values=$2" "Name=key,Values=$k" \
          --query 'Tags[0].Value' --output text)"
    expect_eq "$1 tag $k" "$v" "$exp"
  done
}

log "1. CloudFormation stack"
STATUS="$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --query 'Stacks[0].StackStatus' --output text 2>/dev/null || echo MISSING)"
case "$STATUS" in
  CREATE_COMPLETE|UPDATE_COMPLETE) pass "Stack $STACK_NAME = $STATUS" ;;
  *) fail "Stack $STACK_NAME = $STATUS (can chay 02_deploy_foundation.sh)"; summary_and_exit ;;
esac

VPC_ID="$(stack_output VpcId)"
SUBNET_A="$(stack_output PublicSubnetAId)"
SUBNET_B="$(stack_output PublicSubnetBId)"
SG_ID="$(stack_output FleetSecurityGroupId)"
BUCKET="$(stack_output ArtifactBucketName)"
LG_RC="$(stack_output RunCommandLogGroupName)"
LG_PM="$(stack_output PatchManagerLogGroupName)"
PARAM_PREFIX="$(stack_output ParameterPrefix)"

log "2. VPC / Subnet"
expect_eq "VPC CIDR" "$(aws ec2 describe-vpcs --vpc-ids "$VPC_ID" --query 'Vpcs[0].CidrBlock' --output text)" "10.20.0.0/16"
check_ec2_tags "VPC" "$VPC_ID"
check_ec2_tags "Subnet A" "$SUBNET_A"
check_ec2_tags "Subnet B" "$SUBNET_B"
AZ_A="$(aws ec2 describe-subnets --subnet-ids "$SUBNET_A" --query 'Subnets[0].AvailabilityZone' --output text)"
AZ_B="$(aws ec2 describe-subnets --subnet-ids "$SUBNET_B" --query 'Subnets[0].AvailabilityZone' --output text)"
if [[ "$AZ_A" != "$AZ_B" ]]; then pass "2 subnet nam o 2 AZ khac nhau ($AZ_A, $AZ_B)"; else fail "2 subnet cung AZ"; fi

log "3. Internet Gateway & route"
DEFAULT_ROUTE="$(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$VPC_ID" \
  --query "RouteTables[].Routes[?DestinationCidrBlock=='0.0.0.0/0'].GatewayId | [] | [0]" --output text)"
if [[ "$DEFAULT_ROUTE" == igw-* ]]; then pass "Route 0.0.0.0/0 -> $DEFAULT_ROUTE"; else fail "Khong co route 0.0.0.0/0 -> IGW"; fi
S3EP="$(aws ec2 describe-vpc-endpoints --filters "Name=vpc-id,Values=$VPC_ID" "Name=service-name,Values=com.amazonaws.${AWS_REGION}.s3" \
  --query 'VpcEndpoints[0].VpcEndpointId' --output text)"
if [[ "$S3EP" == vpce-* ]]; then pass "S3 Gateway Endpoint: $S3EP"; else warn "Khong co S3 Gateway Endpoint (chap nhan duoc neu da dat EnableS3GatewayEndpoint=false)"; fi

log "4. Security Group (muc tieu: 0 inbound, khong SSH/RDP)"
expect_eq "So rule inbound" "$(aws ec2 describe-security-groups --group-ids "$SG_ID" --query 'length(SecurityGroups[0].IpPermissions)' --output text)" "0"
check_ec2_tags "Security Group" "$SG_ID"

log "5. S3 bucket: $BUCKET"
expect_eq "Ma hoa mac dinh" "$(aws s3api get-bucket-encryption --bucket "$BUCKET" --query 'ServerSideEncryptionConfiguration.Rules[0].ApplyServerSideEncryptionByDefault.SSEAlgorithm' --output text)" "AES256"
expect_eq "Block Public Access (4 co)" "$(aws s3api get-public-access-block --bucket "$BUCKET" --query 'PublicAccessBlockConfiguration.[BlockPublicAcls,IgnorePublicAcls,BlockPublicPolicy,RestrictPublicBuckets]' --output text | tr '\t' ' ')" "True True True True"
for k in Project Owner Environment; do
  case "$k" in Project) exp="$PROJECT_TAG";; Owner) exp="$OWNER_MSSV";; Environment) exp="$ENVIRONMENT_TAG";; esac
  expect_eq "S3 tag $k" "$(aws s3api get-bucket-tagging --bucket "$BUCKET" --query "TagSet[?Key=='$k'].Value | [0]" --output text)" "$exp"
done
PREFIXES="$(aws s3 ls "s3://$BUCKET/" | awk '{print $2}' | tr '\n' ' ')"
info "Prefix tren bucket: $PREFIXES"
for p in run-command-output/ patch-reports/ ssm-documents/ scripts/ inventory/; do
  [[ "$PREFIXES" == *"$p"* ]] && pass "Prefix $p" || fail "Thieu prefix $p"
done

log "6. CloudWatch Log Groups"
for lg in "$LG_RC" "$LG_PM"; do
  RET="$(aws logs describe-log-groups --log-group-name-prefix "$lg" --query "logGroups[?logGroupName=='$lg'].retentionInDays | [0]" --output text)"
  if [[ "$RET" != "None" && -n "$RET" ]]; then pass "$lg (retention ${RET} ngay)"; else fail "$lg khong co retention / khong ton tai"; fi
done

log "7. Parameter Store ($PARAM_PREFIX)"
COUNT="$(aws ssm get-parameters-by-path --path "$PARAM_PREFIX" --recursive --query 'length(Parameters)' --output text)"
if [[ "$COUNT" -ge 4 ]]; then pass "Co $COUNT parameter duoi $PARAM_PREFIX"; else fail "Chi co $COUNT parameter (can >= 4)"; fi
aws ssm get-parameters-by-path --path "$PARAM_PREFIX" --recursive --query 'Parameters[].[Name,Type,Value]' --output table

log "8. IAM co san (khong tao moi)"
aws iam get-role --role-name LabRole --query 'Role.Arn' --output text >/dev/null 2>&1 \
  && pass "LabRole ton tai" || warn "Khong xac minh duoc LabRole bang CLI (kiem tra tren Console)"
aws iam get-instance-profile --instance-profile-name "$INSTANCE_PROFILE_NAME" --query 'InstanceProfile.InstanceProfileName' --output text >/dev/null 2>&1 \
  && pass "$INSTANCE_PROFILE_NAME ton tai" || warn "Khong xac minh duoc $INSTANCE_PROFILE_NAME bang CLI (kiem tra tren Console)"

log "9. Tat ca tai nguyen mang tag Project=$PROJECT_TAG (Resource Groups Tagging API)"
aws resourcegroupstaggingapi get-resources --tag-filters "Key=Project,Values=$PROJECT_TAG" \
  --query 'ResourceTagMappingList[].ResourceARN' --output text | tr '\t' '\n' | sed 's/^/    /' \
  || warn "Khong goi duoc Tagging API"

summary_and_exit
