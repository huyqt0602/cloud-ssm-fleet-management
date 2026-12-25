#!/usr/bin/env bash
# TUAN 3 - Kiem tra tong PASS/FAIL.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib3.sh"

log "Banner bang chung"; evidence_banner
require_fleet_online

check() { if [[ "$2" == "$3" ]]; then pass "$1 = $3"; else fail "$1: thuc te='$2', ky vong='$3'"; fi; }

log "1. Stack"
for s in "$CONFIG_STACK" "$PATCH_STACK" "$MONITOR_STACK"; do
  ST="$(aws cloudformation describe-stacks --stack-name "$s" --query 'Stacks[0].StackStatus' --output text 2>/dev/null || echo MISSING)"
  [[ "$ST" =~ ^(CREATE|UPDATE)_COMPLETE$ ]] && pass "$s = $ST" || fail "$s = $ST"
done

log "2. Document + association + compliance"
check "Schema document" "$(aws ssm describe-document --name "$(out_of "$CONFIG_STACK" DocumentName)" --query Document.SchemaVersion --output text)" 2.2
check "So may NON_COMPLIANT (association)" "$(count_noncompliant)" 0
for id in $IDS; do
  N="$(aws ssm list-compliance-items --resource-ids "$id" --resource-types ManagedInstance \
    --filters "Key=ComplianceType,Values=Association,Type=EQUAL" --query "length(ComplianceItems[?Status=='COMPLIANT'])" --output text)"
  [[ "$N" -ge 2 ]] && pass "$id: $N association COMPLIANT" || fail "$id: chi $N association COMPLIANT"
done

log "3. Patch"
check "Baseline gan Patch Group $PATCH_GROUP" "$(aws ssm describe-patch-groups --query "length(Mappings[?PatchGroup=='$PATCH_GROUP'])" --output text)" 2
check "So may co ket qua patch" "$(aws ssm describe-instance-patch-states --instance-ids $IDS --query 'length(InstancePatchStates)' --output text)" 4

log "4. Giam sat"
check "So alarm" "$(aws cloudwatch describe-alarms --alarm-name-prefix "$NAME_PREFIX-" --query 'length(MetricAlarms)' --output text)" 7
aws cloudwatch get-dashboard --dashboard-name "$NAME_PREFIX-fleet" >/dev/null && pass "Dashboard $NAME_PREFIX-fleet ton tai" || fail "Khong co dashboard"
BUCKET="$(stack_output ArtifactBucketName)"
N_S3="$(aws s3api list-objects-v2 --bucket "$BUCKET" --prefix run-command-output/week3/ --max-items 1 --query 'length(Contents || `[]`)' --output text | head -n 1)"
[[ "$N_S3" != "0" && "$N_S3" != "None" ]] && pass "Co output tren S3 (week3)" || fail "Chua co output S3 week3"
summary_and_exit
