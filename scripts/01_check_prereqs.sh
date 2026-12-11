#!/usr/bin/env bash
# Kiem tra dieu kien tien quyet cua AWS Learner Lab truoc khi dung ha tang.
#  - Dang dung dung tai khoan/region?
#  - LabRole va LabInstanceProfile ton tai (KHONG tao IAM role/user moi)?
#  - Dich vu Systems Manager truy cap duoc? Co patch baseline mac dinh cho Linux/Windows?
#  - Chua co EC2 nao dang chay "qua tay" gay ton ngan sach?
# Chay trong AWS CloudShell hoac terminal da cau hinh credentials Learner Lab.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

log "0. Banner bang chung (chup man hinh buoc nay: co Account ID, Region, gio)"
evidence_banner

log "1. Danh tinh dang dung"
ARN="$(aws sts get-caller-identity --query Arn --output text)"
info "ARN: $ARN"
if [[ "$ARN" == *"assumed-role/voclabs"* || "$ARN" == *"LabRole"* || "$ARN" == *"assumed-role"* ]]; then
  pass "Dang dung assumed-role cua Learner Lab (khong phai IAM user)"
else
  warn "ARN khong giong role Learner Lab - kiem tra lai credentials"
fi

log "2. IAM co san: LabRole va LabInstanceProfile"
if aws iam get-role --role-name LabRole --query 'Role.Arn' --output text >/tmp/labrole_arn 2>/dev/null; then
  pass "LabRole ton tai: $(cat /tmp/labrole_arn)"
else
  warn "Khong doc duoc LabRole bang iam:GetRole (Learner Lab co the chan quyen doc) - kiem tra tren Console > IAM > Roles"
fi
if aws iam get-instance-profile --instance-profile-name "$INSTANCE_PROFILE_NAME" \
     --query 'InstanceProfile.Roles[0].RoleName' --output text >/tmp/ip_role 2>/dev/null; then
  pass "Instance profile '$INSTANCE_PROFILE_NAME' ton tai, role di kem: $(cat /tmp/ip_role)"
else
  warn "Khong doc duoc instance profile '$INSTANCE_PROFILE_NAME' - kiem tra tren Console (EC2 > Launch > IAM instance profile)"
fi

log "3. Systems Manager truy cap duoc + patch baseline mac dinh"
if aws ssm describe-patch-baselines --filters Key=OWNER,Values=AWS \
     --query 'BaselineIdentities[?contains(BaselineName, `AmazonLinux2023`) || BaselineName==`AWS-DefaultPatchBaseline`].[BaselineName,OperatingSystem,DefaultBaseline]' \
     --output table; then
  pass "Goi duoc Systems Manager API (xem bang baseline o tren)"
else
  fail "Khong goi duoc Systems Manager API"
fi

log "4. Han muc EC2 dang su dung (rang buoc: toi da 9 instance, 32 vCPU / region)"
RUNNING="$(aws ec2 describe-instances \
  --filters Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query 'length(Reservations[].Instances[])' --output text)"
info "So EC2 hien co (pending/running/stopped) trong $AWS_REGION: $RUNNING"
if [[ "$RUNNING" -le 4 ]]; then
  pass "So instance <= 4 (nam trong gioi han de tai)"
else
  fail "Dang co $RUNNING instance - kiem tra va xoa bot (de tai chi cho toi da 4 EC2 nho)"
fi

summary_and_exit
