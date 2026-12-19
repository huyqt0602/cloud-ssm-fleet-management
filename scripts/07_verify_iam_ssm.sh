#!/usr/bin/env bash
# TUAN 2 - Kiem tra ket noi IAM Role / Instance Profile <-> Systems Manager (chi DOC, khong sua IAM).
#   Learner Lab khong cho tao IAM => "cau hinh" = GAN LabInstanceProfile (da lam trong iac/fleet.yaml) va KIEM TRA:
#   1) instance profile -> LabRole   2) trust policy cho phep ec2.amazonaws.com
#   3) LabRole co quyen ssm / ssmmessages / ec2messages (mo phong chinh sach)
#   4) 4 EC2 deu gan instance profile + IMDSv2   5) 4 EC2 da dang ky vao Systems Manager (Online)
#   6) dieu kien mang: public IP, route ra IGW, SG cho phep outbound 443
# Mot so lenh IAM co the bi Learner Lab chan -> in WARN (khong tinh la FAIL); bang chung chinh la muc 4 va 5.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

log "Banner bang chung"
evidence_banner

IDS="$(fleet_ids pending,running)"
if [[ -z "$IDS" ]]; then fail "Khong co EC2 fleet dang chay. Chay ./scripts/06_deploy_fleet.sh truoc."; exit 1; fi
info "Fleet: $IDS"

log "1. Instance profile $INSTANCE_PROFILE_NAME -> role"
ROLE="$(aws iam get-instance-profile --instance-profile-name "$INSTANCE_PROFILE_NAME" \
  --query 'InstanceProfile.Roles[0].RoleName' --output text 2>/dev/null || true)"
if [[ "$ROLE" == "$LAB_ROLE_NAME" ]]; then
  pass "Instance profile $INSTANCE_PROFILE_NAME chua role $ROLE"
elif [[ -n "$ROLE" && "$ROLE" != "None" ]]; then
  warn "Instance profile chua role '$ROLE' (khac $LAB_ROLE_NAME) - van dung duoc neu role co quyen SSM"
else
  warn "Khong doc duoc instance profile bang CLI (Learner Lab co the chan iam:GetInstanceProfile) - xem muc 4"
fi

log "2. Trust policy cua $LAB_ROLE_NAME (cho phep EC2 assume role)"
TRUST="$(aws iam get-role --role-name "$LAB_ROLE_NAME" \
  --query 'Role.AssumeRolePolicyDocument.Statement[].Principal.Service' --output text 2>/dev/null || true)"
if [[ "$TRUST" == *ec2.amazonaws.com* ]]; then
  pass "Trust policy co ec2.amazonaws.com"
else
  warn "Khong xac nhan duoc trust policy (gia tri doc duoc: '${TRUST:-<rong>}')"
fi

log "3. Quyen cua $LAB_ROLE_NAME cho Systems Manager"
ROLE_ARN="$(aws iam get-role --role-name "$LAB_ROLE_NAME" --query 'Role.Arn' --output text 2>/dev/null || true)"
ATTACHED="$(aws iam list-attached-role-policies --role-name "$LAB_ROLE_NAME" --query 'AttachedPolicies[].PolicyName' --output text 2>/dev/null || true)"
INLINE="$(aws iam list-role-policies --role-name "$LAB_ROLE_NAME" --query 'PolicyNames' --output text 2>/dev/null || true)"
info "Managed policy gan vao role : ${ATTACHED:-<khong doc duoc / khong co>}"
info "Inline policy cua role      : ${INLINE:-<khong doc duoc / khong co>}"
if [[ "$ATTACHED" == *AmazonSSMManagedInstanceCore* ]]; then pass "Co managed policy AmazonSSMManagedInstanceCore"; fi

ACTIONS=(ssm:UpdateInstanceInformation ssm:ListInstanceAssociations ssmmessages:CreateControlChannel ssmmessages:CreateDataChannel
         ssmmessages:OpenControlChannel ssmmessages:OpenDataChannel ec2messages:GetMessages ec2messages:AcknowledgeMessage ec2messages:SendReply)
SIM=""
if [[ -n "$ROLE_ARN" && "$ROLE_ARN" != "None" ]]; then
  SIM="$(aws iam simulate-principal-policy --policy-source-arn "$ROLE_ARN" --action-names "${ACTIONS[@]}" \
    --query 'EvaluationResults[].[EvalActionName,EvalDecision]' --output text 2>/dev/null || true)"
fi
if [[ -n "$SIM" ]]; then
  while read -r action decision; do
    [[ -z "$action" ]] && continue
    if [[ "$decision" == "allowed" ]]; then pass "$action = allowed"; else fail "$action = $decision"; fi
  done <<<"$SIM"
else
  warn "Khong mo phong duoc chinh sach (iam:SimulatePrincipalPolicy bi chan). Chung minh quyen bang muc 5: node Online + Run Command thanh cong."
fi

log "4. Tung EC2: instance profile + IMDSv2"
for id in $IDS; do
  ROW="$(aws ec2 describe-instances --instance-ids "$id" \
    --query "Reservations[0].Instances[0].[Tags[?Key=='Name']|[0].Value, IamInstanceProfile.Arn, MetadataOptions.HttpTokens]" --output text)"
  NAME="$(cut -f1 <<<"$ROW")"; ARN="$(cut -f2 <<<"$ROW")"; TOKENS="$(cut -f3 <<<"$ROW")"
  if [[ "$ARN" == */"$INSTANCE_PROFILE_NAME" ]]; then pass "$NAME ($id): instance profile = $INSTANCE_PROFILE_NAME"; else fail "$NAME ($id): instance profile = '$ARN'"; fi
  if [[ "$TOKENS" == "required" ]]; then pass "$NAME: IMDSv2 bat buoc (HttpTokens=required)"; else fail "$NAME: HttpTokens=$TOKENS"; fi
done

log "5. Dang ky vao Systems Manager (managed node)"
aws ssm describe-instance-information --filters "Key=InstanceIds,Values=${IDS// /,}" \
  --query 'sort_by(InstanceInformationList,&ComputerName)[].[InstanceId,ComputerName,PingStatus,IamRole,PlatformType,AgentVersion]' --output table
ONLINE="$(ssm_online_count "$IDS")"
WANT="$(wc -w <<<"$IDS" | xargs)"
if [[ "$ONLINE" == "$WANT" ]]; then pass "$ONLINE/$WANT may Online tren Systems Manager => IAM role da hoat dong"; else fail "Chi $ONLINE/$WANT may Online"; fi

log "6. Dieu kien mang de SSM Agent ket noi RA (HTTPS 443)"
SG_ID="$(stack_output FleetSecurityGroupId)"
EGRESS_443='length(SecurityGroups[0].IpPermissionsEgress[?FromPort==`443`])'
if [[ "$(aws ec2 describe-security-groups --group-ids "$SG_ID" --query "$EGRESS_443" --output text)" -ge 1 ]]; then
  pass "Security Group $SG_ID cho phep outbound TCP 443"
else
  fail "Security Group $SG_ID khong co outbound 443"
fi
NO_PUBLIC="$(aws ec2 describe-instances --instance-ids $IDS \
  --query 'length(Reservations[].Instances[?PublicIpAddress==null][])' --output text)"
if [[ "$NO_PUBLIC" == "0" ]]; then pass "Ca fleet co public IP (di ra Internet Gateway)"; else fail "$NO_PUBLIC may khong co public IP"; fi

echo
echo "Chup them tren Console: EC2 -> chon 1 instance -> tab Security -> muc 'IAM Role' (LabRole)."
summary_and_exit
