#!/usr/bin/env bash
# (TUY CHON) Smoke test ~5 phut: chung minh nen tang hoat dong end-to-end.
#   Khoi chay 1 EC2 Amazon Linux 2023 (t3.micro) vao subnet cua stack, gan LabInstanceProfile,
#   cho SSM Agent dang ky (PingStatus=Online), chay thu 1 lenh qua Run Command (KHONG SSH),
#   ghi output ve S3 + CloudWatch, roi TU DONG terminate instance (ke ca khi script loi / Ctrl+C).
# Chi phi: ~ $0.01. Instance duoc gan day du tag Project/Owner/Environment.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

INSTANCE_TYPE="${SMOKE_INSTANCE_TYPE:-t3.micro}"
AMI="resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
TIMEOUT_SECONDS=420
INSTANCE_ID=""

cleanup() {
  if [[ -n "$INSTANCE_ID" ]]; then
    echo
    log "Don dep: terminate $INSTANCE_ID"
    aws ec2 terminate-instances --instance-ids "$INSTANCE_ID" >/dev/null || true
    aws ec2 wait instance-terminated --instance-ids "$INSTANCE_ID" || true
    info "Da terminate $INSTANCE_ID"
  fi
}
trap cleanup EXIT

log "Banner bang chung"
evidence_banner

SUBNET_ID="$(stack_output PublicSubnetAId)"
SG_ID="$(stack_output FleetSecurityGroupId)"
BUCKET="$(stack_output ArtifactBucketName)"
LOG_GROUP="$(stack_output RunCommandLogGroupName)"
[[ "$SUBNET_ID" == subnet-* ]] || { echo "[LOI] Chua co stack foundation. Chay 02_deploy_foundation.sh truoc."; exit 1; }

log "1. Khoi chay EC2 ($INSTANCE_TYPE, AL2023, IMDSv2 bat buoc, EBS 8GB gp3)"
INSTANCE_ID="$(aws ec2 run-instances \
  --image-id "$AMI" \
  --instance-type "$INSTANCE_TYPE" \
  --subnet-id "$SUBNET_ID" \
  --security-group-ids "$SG_ID" \
  --iam-instance-profile "Name=$INSTANCE_PROFILE_NAME" \
  --metadata-options HttpTokens=required,HttpEndpoint=enabled \
  --block-device-mappings 'DeviceName=/dev/xvda,Ebs={VolumeSize=8,VolumeType=gp3,DeleteOnTermination=true}' \
  --tag-specifications \
      "ResourceType=instance,Tags=[$(ec2_tag_list "${NAME_PREFIX}-smoke-test")]" \
      "ResourceType=volume,Tags=[$(ec2_tag_list "${NAME_PREFIX}-smoke-test-vol")]" \
  --query 'Instances[0].InstanceId' --output text)"
pass "Da khoi chay $INSTANCE_ID"
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID"
pass "Instance o trang thai running"

log "2. Cho SSM Agent dang ky (toi da ${TIMEOUT_SECONDS}s)"
START=$SECONDS
PING="None"
while (( SECONDS - START < TIMEOUT_SECONDS )); do
  PING="$(aws ssm describe-instance-information \
    --filters "Key=InstanceIds,Values=$INSTANCE_ID" \
    --query 'InstanceInformationList[0].PingStatus' --output text 2>/dev/null || echo None)"
  [[ "$PING" == "Online" ]] && break
  info "PingStatus=$PING ... cho 15s"
  sleep 15
done
if [[ "$PING" == "Online" ]]; then
  pass "Managed node ONLINE tren Systems Manager sau $((SECONDS - START))s"
else
  fail "Instance khong len Online. Kiem tra: instance profile, route 0.0.0.0/0 -> IGW, SG egress 443, public IP"
  exit 1
fi

log "3. Run Command (khong SSH): hostname + OS + whoami"
CMD_ID="$(aws ssm send-command \
  --document-name AWS-RunShellScript \
  --instance-ids "$INSTANCE_ID" \
  --comment "Tuan 1 smoke test" \
  --parameters 'commands=["hostname","grep PRETTY_NAME /etc/os-release","whoami","date -u"]' \
  --output-s3-bucket-name "$BUCKET" \
  --output-s3-key-prefix "run-command-output/smoke-test" \
  --cloud-watch-output-config "CloudWatchOutputEnabled=true,CloudWatchLogGroupName=$LOG_GROUP" \
  --query 'Command.CommandId' --output text)"
info "CommandId: $CMD_ID"
aws ssm wait command-executed --command-id "$CMD_ID" --instance-id "$INSTANCE_ID"
STATUS="$(aws ssm get-command-invocation --command-id "$CMD_ID" --instance-id "$INSTANCE_ID" --query Status --output text)"
echo "----- Output cua Run Command -----"
aws ssm get-command-invocation --command-id "$CMD_ID" --instance-id "$INSTANCE_ID" \
  --query 'StandardOutputContent' --output text
echo "----------------------------------"
[[ "$STATUS" == "Success" ]] && pass "Run Command Status=Success" || fail "Run Command Status=$STATUS"

log "4. Output da duoc ghi ve S3 chua?"
sleep 5
if aws s3 ls "s3://$BUCKET/run-command-output/smoke-test/" --recursive | head -5; then
  pass "Co object output tren S3"
else
  warn "Chua thay output tren S3 (co the tre vai giay, hoac LabRole khong cho ghi)"
fi

summary_and_exit
