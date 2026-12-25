#!/usr/bin/env bash
# TUAN 3 - Patch Manager.
#   ./scripts/15_patch.sh deploy          tao patch baseline + gan Patch Group
#   ./scripts/15_patch.sh scan            quet (khong cai) tren 4 may
#   ./scripts/15_patch.sh install canary  cai co kiem soat tren al2023-01 va win2022-01
#   ./scripts/15_patch.sh install rest    sau khi canary on: cai tren al2023-02 va win2022-02
#   ./scripts/15_patch.sh report          bang compliance + luu bao cao len S3
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib3.sh"

ACTION="${1:-}"
log "Banner bang chung"; evidence_banner

id_of() { aws ec2 describe-instances --filters "Name=tag:Name,Values=$1" "Name=tag:Owner,Values=$OWNER_MSSV" \
  "Name=instance-state-name,Values=running" --query 'Reservations[0].Instances[0].InstanceId' --output text; }

report() {
  require_fleet_online
  log "Trang thai va theo tung may"
  aws ssm describe-instance-patch-states --instance-ids $IDS \
    --query 'InstancePatchStates[].[InstanceId,PatchGroup,BaselineId,Operation,InstalledCount,MissingCount,FailedCount,InstalledPendingRebootCount,OperationEndTime]' \
    --output table
  for id in $IDS; do
    log "Ban va con thieu / loi / cho reboot: $id"
    aws ssm describe-instance-patches --instance-id "$id" --filters Key=State,Values=Missing,Failed,InstalledPendingReboot \
      --max-results 15 --query 'Patches[].[KBId,Title,Severity,State]' --output table
  done
  log "Patch compliance"
  aws ssm list-resource-compliance-summaries --filters "Key=ComplianceType,Values=Patch,Type=EQUAL" \
    --query 'ResourceComplianceSummaryItems[].[ResourceId,Status,OverallSeverity,CompliantSummary.CompliantCount,NonCompliantSummary.NonCompliantCount]' \
    --output table
  local f; f="patch-states-$(date +%Y%m%d-%H%M%S).json"
  aws ssm describe-instance-patch-states --instance-ids $IDS --output json >"/tmp/$f"
  aws s3 cp "/tmp/$f" "s3://$(stack_output ArtifactBucketName)/patch-reports/week3/$f"
  pass "Da luu bao cao len S3 patch-reports/week3/$f"
}

run_patch() { # $1=Scan|Install  $2=RebootOption  cac tham so con lai: doi tuong --targets/--instance-ids
  local op="$1" reboot="$2"; shift 2
  aws ssm send-command --document-name AWS-RunPatchBaseline "$@" \
    --parameters "Operation=$op,RebootOption=$reboot" --comment "Tuan 3 - patch $op" \
    --max-concurrency 1 --max-errors 0 \
    --output-s3-bucket-name "$(stack_output ArtifactBucketName)" --output-s3-key-prefix "patch-reports/week3/$op" \
    --cloud-watch-output-config "CloudWatchOutputEnabled=true,CloudWatchLogGroupName=$(stack_output PatchManagerLogGroupName)" \
    --query Command.CommandId --output text
}

case "$ACTION" in
  deploy)
    deploy_stack "$PATCH_STACK" iac/patch.yaml PatchGroup="$PATCH_GROUP"
    aws ssm describe-patch-groups --query "Mappings[?PatchGroup=='$PATCH_GROUP'].[PatchGroup,BaselineIdentity.BaselineName,BaselineIdentity.OperatingSystem]" --output table
    ;;
  scan)
    require_fleet_online
    CID="$(run_patch Scan NoReboot --targets "[{\"Key\":\"tag:Patch Group\",\"Values\":[\"$PATCH_GROUP\"]}]")"
    info "CommandId: $CID"
    wait_command "$CID" 4 2400 || warn "Chua xong sau 40 phut"
    show_invocations "$CID"
    report
    ;;
  install)
    require_fleet_online
    case "${2:-}" in
      canary) T1="$(id_of "$NAME_PREFIX-al2023-01")"; T2="$(id_of "$NAME_PREFIX-win2022-01")" ;;
      rest)   T1="$(id_of "$NAME_PREFIX-al2023-02")"; T2="$(id_of "$NAME_PREFIX-win2022-02")" ;;
      *) echo "Cach dung: $0 install canary|rest"; exit 1 ;;
    esac
    echo "Se CAI ban va (co the reboot) len: $T1 $T2. Windows co the mat hon 1 gio."
    read -r -p "Go YES de tiep tuc: " ans; [[ "$ans" == "YES" ]] || exit 0
    CID="$(run_patch Install RebootIfNeeded --instance-ids "$T1" "$T2")"
    info "CommandId: $CID  (luu lai; xem tren Console > Run Command)"
    wait_command "$CID" 2 7200 || warn "Chua xong sau 2 gio"
    show_invocations "$CID"
    if [[ "$(aws ssm list-command-invocations --command-id "$CID" --query "length(CommandInvocations[?Status=='Success'])" --output text)" == "2" ]]; then
      pass "Install $2: 2/2 Success"; else fail "Install $2 chua thanh cong - DUNG, xem log truoc khi cai tiep"; fi
    report
    ;;
  report) report ;;
  *) echo "Cach dung: $0 deploy|scan|install canary|install rest|report"; exit 1 ;;
esac
summary_and_exit
